<#
  Suivi des mises a jour du depot distant fursonek/smooth pour notre fusion
  (Demarrer + Home dans un seul panneau).

  Usage :
    powershell -ExecutionPolicy Bypass -File tools\maj-fusion.ps1
        Diagnostic seulement : fetch, derniere version distante, changelog,
        impact sur notre fusion, simulation de rebase. Ne modifie rien.

    powershell -ExecutionPolicy Bypass -File tools\maj-fusion.ps1 -Apply
        Rebascage de la branche `fusion` sur le nouveau tag. Si tout est propre :
        base + fusion.patch mis a jour, tests et compilation release lances.
        Si conflit : le rebase reste en cours pour que l'IA/humain l'adapte,
        puis on termine par -Finalize.

    powershell -ExecutionPolicy Bypass -File tools\maj-fusion.ps1 -Finalize [-Tag vX.Y.Z]
        Apres resolution manuelle d'un conflit : met a jour upstream-base.txt,
        regenere fusion.patch, relance tests + compilation release.

  Options :
    -SkipBuild   ne pas lancer cargo.
    -Repo <path> chemin du clone smooth (defaut : ..\smooth).
    -Publish     apres un -Apply / -Finalize reussi (ou seul) : commit et push du depot
                 du projet vers GitHub (origin = justbbcr/smooth-fusion). Le workflow
                 GitHub Actions "fusion-release" compile, teste et publie smooth.exe
                 dans Releases automatiquement.
  Sorties : 0 = OK / rien de neuf, 2 = conflit a resoudre, 3 = build/tests KO, 4 = publication KO.
  Tout est en ASCII pour Windows PowerShell 5.1.
#>
param(
    [switch]$Apply,
    [switch]$Finalize,
    [switch]$Publish,
    [string]$Tag = '',
    [switch]$SkipBuild,
    [string]$Repo = ''
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Repo) { $Repo = Join-Path $root 'smooth' }
$Repo = (Resolve-Path $Repo).Path
$baseFile = Join-Path $root 'upstream-base.txt'
$patchFile = Join-Path $root 'fusion.patch'
$updatesDir = Join-Path $root 'updates'
$pendingFile = Join-Path $updatesDir 'pending-update.txt'
New-Item -ItemType Directory -Force -Path $updatesDir | Out-Null

function Say([string]$msg) { Write-Output $msg }
# Note : ecrit directement a la console, pour ne pas polluer la valeur de retour des fonctions.
function Note([string]$msg) { Write-Host $msg }

function GitText {
    param([string[]]$GitArgs)
    # PowerShell 5.1 transforme le stderr natif (git fetch, progress) en erreur
    # terminante quand ErrorActionPreference vaut Stop : on le neutralise ici.
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = & git -C $Repo @GitArgs 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $old
    }
    $text = (($out | ForEach-Object { "$_" }) -join "`n")
    if ($null -eq $text) { $text = '' }
    return [pscustomobject]@{ Code = $code; Text = $text.Trim() }
}

function GitOutputFile {
    param([string]$OutFile, [string[]]$GitArgs)
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $all = @('-C', $Repo) + $GitArgs + @("--output=$OutFile")
        & git @all 2>&1 | Out-Null
        return $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $old
    }
}

function Invoke-Native {
    param([string]$File, [string[]]$Arguments, [string]$Log, [string]$WorkDir)
    $quoted = @()
    foreach ($a in $Arguments) {
        if ($a -match '[\s"]') { $quoted += ('"' + ($a -replace '"', '\"') + '"') } else { $quoted += $a }
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $File
    $psi.Arguments = ($quoted -join ' ')
    $psi.WorkingDirectory = $WorkDir
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $p = New-Object System.Diagnostics.Process
    $p.StartInfo = $psi
    [void]$p.Start()
    $outTask = $p.StandardOutput.ReadToEndAsync()
    $errTask = $p.StandardError.ReadToEndAsync()
    $p.WaitForExit()
    $text = $outTask.Result + $errTask.Result
    if ($Log) { [System.IO.File]::WriteAllText($Log, $text) }
    return [pscustomobject]@{ Code = $p.ExitCode; Text = $text }
}

function Get-LatestTag {
    $r = GitText @('tag', '--list', 'v*', '--sort=-v:refname')
    if ($r.Code -ne 0) { throw "git tag a echoue : $($r.Text)" }
    foreach ($line in ($r.Text -split "`n")) {
        $t = $line.Trim()
        if ($t -match '^v\d+\.\d+\.\d+$') { return $t }
    }
    return ''
}

function ConvertTo-Version([string]$v) {
    if ($v -notmatch '^v?(\d+)\.(\d+)\.(\d+)$') { return $null }
    return @([int]$Matches[1], [int]$Matches[2], [int]$Matches[3])
}

function Test-Newer([string]$a, [string]$b) {
    $va = ConvertTo-Version $a
    $vb = ConvertTo-Version $b
    if ($null -eq $va -or $null -eq $vb) { return $false }
    for ($i = 0; $i -lt 3; $i++) {
        if ($va[$i] -ne $vb[$i]) { return ($va[$i] -gt $vb[$i]) }
    }
    return $false
}

function Test-RebaseInProgress {
    $g1 = GitText @('rev-parse', '--git-path', 'rebase-merge')
    $g2 = GitText @('rev-parse', '--git-path', 'rebase-apply')
    $p1 = Join-Path $Repo $g1.Text
    $p2 = Join-Path $Repo $g2.Text
    return ((Test-Path $p1) -or (Test-Path $p2))
}

function Get-Conflicts {
    $r = GitText @('diff', '--name-only', '--diff-filter=U')
    if ($r.Code -ne 0 -or -not $r.Text) { return @() }
    return @($r.Text -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

function Update-Patch([string]$baseTag) {
    $code = GitOutputFile $patchFile @('diff', "$baseTag..fusion")
    if ($code -ne 0) { throw "Impossible de regenerer fusion.patch (git diff code $code)" }
    [System.IO.File]::WriteAllText($baseFile, $baseTag + "`n", (New-Object System.Text.ASCIIEncoding))
    Say "PATCH: fusion.patch regenere depuis $baseTag..fusion ; base = $baseTag"
}

function Invoke-Build {
    $cargoBin = Join-Path $env:USERPROFILE '.cargo\bin'
    $cargo = Join-Path $cargoBin 'cargo.exe'
    if (-not (Test-Path $cargo)) {
        Note "BUILD: SKIP (cargo introuvable dans $cargoBin ; installer Rust via https://rustup.rs)"
        return $false
    }
    $mingw = ''
    foreach ($c in @((Join-Path $root 'tools\mingw\mingw64\bin'), (Join-Path $env:TEMP 'opencode\mingw\mingw64\bin'))) {
        if (Test-Path (Join-Path $c 'dlltool.exe')) { $mingw = $c; break }
    }
    if ($mingw) {
        $env:Path = "$cargoBin;$mingw;$env:Path"
    } else {
        $env:Path = "$cargoBin;$env:Path"
        Note "BUILD: attention, dlltool.exe/windres.exe introuvables (MinGW portable absent de tools\mingw\mingw64\bin). La compilation GNU peut echouer."
    }
    $logs = Join-Path $updatesDir 'build'
    New-Item -ItemType Directory -Force -Path $logs | Out-Null

    # Si target est une jonction vers un autre disque (C: presque plein sur ce PC), compiler via le vrai chemin :
    # sinon current_exe() renvoie le chemin de la jonction et un test de smooth-platform echoue a tort.
    $realTarget = 'E:\smooth-fusion-build\target'
    if ((Test-Path $realTarget) -and (Test-Path (Join-Path $Repo 'target'))) { $env:CARGO_TARGET_DIR = $realTarget }

    Note "TESTS: cargo test --workspace --locked ..."
    $t = Invoke-Native $cargo @('test', '--workspace', '--locked') (Join-Path $logs 'tests.log') $Repo
    if ($t.Code -ne 0) {
        Note "TESTS: ECHEC (code $($t.Code)) ; journal : $(Join-Path $logs 'tests.log')"
        Note (($t.Text -split "`n") | Select-Object -Last 30 | Out-String)
        return $false
    }
    Note "TESTS: OK"

    Note "BUILD: cargo build --release --locked -p smooth-shell ..."
    $b = Invoke-Native $cargo @('build', '--release', '--locked', '-p', 'smooth-shell') (Join-Path $logs 'build.log') $Repo
    if ($b.Code -ne 0) {
        Note "BUILD: ECHEC (code $($b.Code)) ; journal : $(Join-Path $logs 'build.log')"
        Note (($b.Text -split "`n") | Select-Object -Last 30 | Out-String)
        return $false
    }
    $exe = Join-Path $Repo 'target\release\smooth.exe'
    $info = ''
    if (Test-Path $exe) {
        $f = Get-Item $exe
        $info = " ($([math]::Round($f.Length / 1MB, 2)) Mo, $($f.LastWriteTime))"
    }
    Note "BUILD: OK -> $exe$info"
    return $true
}

function Write-Report {
    param([string]$BaseTag, [string]$NewTag, [string[]]$OurFiles, [string[]]$Overlap, [string[]]$ConflictFiles, [bool]$CleanMerge)
    $sb = New-Object System.Text.StringBuilder
    $nl = "`n"
    [void]$sb.AppendLine("# Rapport de mise a jour upstream : $BaseTag -> $NewTag")
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("Genere le $(Get-Date -Format 'yyyy-MM-dd HH:mm') par tools/maj-fusion.ps1.")
    [void]$sb.AppendLine("")

    [void]$sb.AppendLine("## 1. Ce qui a change en amont (git log $BaseTag..$NewTag)")
    [void]$sb.AppendLine('```')
    [void]$sb.AppendLine((GitText @('log', '--oneline', '--no-decorate', "$BaseTag..$NewTag")).Text)
    [void]$sb.AppendLine('```')
    [void]$sb.AppendLine("")

    [void]$sb.AppendLine("## 2. Fichiers touches en amont")
    [void]$sb.AppendLine('```')
    [void]$sb.AppendLine((GitText @('diff', '--name-status', "$BaseTag..$NewTag")).Text)
    [void]$sb.AppendLine('```')
    [void]$sb.AppendLine("")

    [void]$sb.AppendLine("## 3. Fichiers touches par notre fusion")
    [void]$sb.AppendLine('```')
    [void]$sb.AppendLine(($OurFiles -join "`n"))
    [void]$sb.AppendLine('```')
    [void]$sb.AppendLine("")

    [void]$sb.AppendLine("## 4. Impact direct sur notre fusion")
    if ($Overlap.Count -eq 0) {
        [void]$sb.AppendLine("Aucun fichier modifie par notre fusion n'a ete modifie en amont. Le rebase a de bonnes chances d'etre propre.")
    } else {
        [void]$sb.AppendLine("ATTENTION : ces fichiers sont touches a la fois par la mise a jour et par notre fusion :")
        foreach ($f in $Overlap) { [void]$sb.AppendLine("- ``$f``") }
    }
    [void]$sb.AppendLine("")

    [void]$sb.AppendLine("## 5. Diff amont des fichiers que notre fusion modifie")
    if ($Overlap.Count -eq 0) {
        [void]$sb.AppendLine("(aucun)")
    } else {
        [void]$sb.AppendLine('```diff')
        $d = GitText (@('diff', "$BaseTag..$NewTag", '--') + $Overlap)
        [void]$sb.AppendLine($d.Text)
        [void]$sb.AppendLine('```')
    }
    [void]$sb.AppendLine("")

    [void]$sb.AppendLine("## 6. Simulation du rebase (git merge-tree $NewTag fusion)")
    if ($CleanMerge) {
        [void]$sb.AppendLine("PROPRE : le merge se fait sans conflit textuel.")
    } else {
        [void]$sb.AppendLine("CONFLIT textuel sur : " + ($ConflictFiles -join ', '))
        [void]$sb.AppendLine("")
        [void]$sb.AppendLine("Rappel : un merge propre ne garantit pas que le sens de la fusion est intact ; lire les sections 1, 2 et 5.")
    }
    [void]$sb.AppendLine("")

    [void]$sb.AppendLine("## 7. Notes de version (diff de CHANGELOG.md)")
    $cl = GitText @('diff', "$BaseTag..$NewTag", '--', 'CHANGELOG.md')
    if ($cl.Text) { [void]$sb.AppendLine($cl.Text) } else { [void]$sb.AppendLine("(pas de changement de CHANGELOG.md)") }
    [void]$sb.AppendLine("")

    $other = GitText @('diff', '--name-status', "$BaseTag..$NewTag", '--', 'Cargo.toml', 'Cargo.lock')
    [void]$sb.AppendLine("## 8. Cargo.toml / Cargo.lock")
    [void]$sb.AppendLine('```')
    [void]$sb.AppendLine($other.Text)
    [void]$sb.AppendLine('```')

    $out = Join-Path $updatesDir "$NewTag-rapport.md"
    [System.IO.File]::WriteAllText($out, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
    return $out
}

function Publish-Fusion([string]$baseTag) {
    # Commit + push du depot du projet (racine) vers GitHub. Le push declenche le workflow
    # fusion-release qui compile, teste et cree la Release avec smooth.exe.
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        if (-not (Test-Path (Join-Path $root '.git'))) {
            Note 'PUBLISH: pas de depot git a la racine du projet (git init + remote origin).'
            return $false
        }
        # Le helper de credentials de gh doit etre trouvable pour git push.
        $ghBin = Join-Path $root 'tools\gh\bin'
        if (Test-Path (Join-Path $ghBin 'gh.exe')) { $env:Path = "$ghBin;$env:Path" }
        & git -C $root add -A 2>&1 | Out-Null
        $st = (& git -C $root status --porcelain 2>&1 | Out-String).Trim()
        if ($st) {
            & git -C $root commit -m "Fusion Smooth $baseTag" 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) { Note 'PUBLISH: git commit a echoue.'; return $false }
        }
        $br = (& git -C $root rev-parse --abbrev-ref HEAD 2>&1 | Out-String).Trim()
        $remotes = (& git -C $root remote 2>&1 | Out-String).Trim()
        if ($remotes -notmatch '(^|\s)origin(\s|$)') { Note 'PUBLISH: pas de remote origin dans le depot du projet.'; return $false }
        & git -C $root push origin $br 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { Note 'PUBLISH: git push a echoue (verifier gh auth status / gh auth setup-git).'; return $false }
        $url = (& git -C $root remote get-url origin 2>&1 | Out-String).Trim()
        $url = ($url -replace '^git@github\.com:', 'https://github.com/') -replace '\.git$', ''
        Note "PUBLISH: OK -> $url/actions (le workflow fusion-release compile, teste et publie la Release)"
        Note "PUBLISH: telechargement direct quand c'est pret : $url/releases/latest/download/smooth.exe"
        return $true
    } finally {
        $ErrorActionPreference = $old
    }
}

# ------------------------------- debut -------------------------------

$gitCheck = GitText @('rev-parse', '--is-inside-work-tree')
if ($gitCheck.Code -ne 0 -or $gitCheck.Text -ne 'true') {
    Say "ERREUR: $Repo n'est pas un depot git."
    exit 1
}

if ($Publish -and -not $Apply -and -not $Finalize) {
    $b = (Get-Content $baseFile -TotalCount 1).Trim()
    if (Publish-Fusion $b) { exit 0 } else { exit 4 }
}

if ($Finalize) {
    if (Test-RebaseInProgress) {
        Say "ERREUR: un rebase est encore en cours. Terminer avec git rebase --continue (ou --abort) puis relancer -Finalize."
        exit 1
    }
    $branch = (GitText @('rev-parse', '--abbrev-ref', 'HEAD')).Text
    if ($branch -ne 'fusion') { Say "ERREUR: branche courante = $branch (attendu : fusion)."; exit 1 }
    $dirty = (GitText @('status', '--porcelain')).Text
    if ($dirty) { Say "ERREUR: modifications non validees :`n$dirty"; exit 1 }
    $newTag = $Tag.Trim()
    if (-not $newTag -and (Test-Path $pendingFile)) { $newTag = (Get-Content $pendingFile -TotalCount 1).Trim() }
    if ($newTag -notmatch '^v\d+\.\d+\.\d+$') { Say "ERREUR: tag cible invalide ('$newTag'). Utiliser -Tag vX.Y.Z."; exit 1 }
    $exists = GitText @('rev-parse', '-q', '--verify', "refs/tags/$newTag")
    if ($exists.Code -ne 0) { Say "ERREUR: le tag $newTag n'existe pas dans le depot."; exit 1 }
    Update-Patch $newTag
    if (Test-Path $pendingFile) { Remove-Item -Force $pendingFile }
    if (-not $SkipBuild) {
        $ok = Invoke-Build
        if (-not $ok) {
            Say 'FINALIZE: patch mis a jour mais build/tests en echec.'
            Say ('Si smooth.exe tourne encore (acces refuse), le fermer avec smooth.exe --quit puis relancer : -Finalize -Tag ' + $newTag)
            exit 3
        }
    }
    Say "FINALIZE: OK (base = $newTag)"
    if ($Publish) {
        if (-not (Publish-Fusion $newTag)) { exit 4 }
    }
    exit 0
}

if (Test-RebaseInProgress) {
    $c = Get-Conflicts
    Say "ERREUR: un rebase est deja en cours dans $Repo. Fichiers en conflit : $($c -join ', ')"
    Say "Resoudre, git add, git rebase --continue, puis relancer ce script avec -Finalize."
    exit 2
}

$branch = (GitText @('rev-parse', '--abbrev-ref', 'HEAD')).Text
if ($branch -ne 'fusion') {
    Say "ERREUR: branche courante = $branch (attendu : fusion). Faire : git -C smooth switch fusion"
    exit 1
}
$dirty = (GitText @('status', '--porcelain')).Text
if ($dirty) {
    Say "ERREUR: le depot a des modifications non validees :"
    Say $dirty
    Say "Committer ou remiser avant de continuer."
    exit 1
}

$fetch = GitText @('fetch', '--tags', '--prune', 'origin')
if ($fetch.Code -ne 0) {
    Say "ERREUR: git fetch origin a echoue :"
    Say $fetch.Text
    exit 1
}

$base = (Get-Content $baseFile -TotalCount 1).Trim()
$latest = Get-LatestTag
if (-not $latest) { Say 'ERREUR: aucun tag vX.Y.Z trouve.'; exit 1 }

Say "Base de notre fusion : $base"
Say "Derniere version distante : $latest"

$mainAhead = GitText @('rev-list', '--count', "$latest..origin/main")
if ($mainAhead.Code -eq 0 -and $mainAhead.Text -and [int]$mainAhead.Text -gt 0) {
    Say "Info: origin/main a $($mainAhead.Text) commit(s) d'avance sur $latest (pas encore de tag, non pris en compte)."
}

if (-not (Test-Newer $latest $base)) {
    Say "NO_UPDATE: rien de neuf (base = $base, distante = $latest)."
    exit 0
}

Say "UPDATE: nouvelle version distante $latest (notre base : $base)"

$ourRaw = (GitText @('diff', '--name-only', "$base..fusion")).Text
$ourFiles = @()
if ($ourRaw) { $ourFiles = @($ourRaw -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }

$overlap = @()
foreach ($f in $ourFiles) {
    $chg = GitText @('diff', '--name-only', "$base..$latest", '--', $f)
    if ($chg.Code -eq 0 -and $chg.Text) { $overlap += $f }
}

$mt = GitText @('merge-tree', '--write-tree', '--name-only', '--no-messages', $latest, 'fusion')
$clean = ($mt.Code -eq 0)
$conflictFiles = @()
if (-not $clean) {
    $lines = @($mt.Text -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if ($lines.Count -gt 1) { $conflictFiles = @($lines | Select-Object -Skip 1) }
    if ($conflictFiles.Count -eq 0) { $conflictFiles = @('(inconnus)') }
}

$report = Write-Report -BaseTag $base -NewTag $latest -OurFiles $ourFiles -Overlap $overlap -ConflictFiles $conflictFiles -CleanMerge $clean

Say "RAPPORT: $report"
if ($overlap.Count -gt 0) { Say ("IMPACT: fichiers communs = " + ($overlap -join ', ')) } else { Say 'IMPACT: aucun fichier de notre fusion touche en amont' }
if ($clean) { Say 'REBASE: CLEAN (aucun conflit textuel)' } else { Say ("REBASE: CONFLICT sur " + ($conflictFiles -join ', ')) }

if (-not $Apply) {
    Say 'Mode diagnostic : rien modifie. Pour appliquer : -Apply'
    exit 0
}

Say "APPLY: rebase de la branche fusion sur $latest ..."
$rb = Invoke-Native 'git' @('-C', $Repo, 'rebase', '--onto', $latest, $base, 'fusion') '' $null
if ($rb.Code -ne 0) {
    $c = Get-Conflicts
    [System.IO.File]::WriteAllText($pendingFile, $latest + "`n", (New-Object System.Text.ASCIIEncoding))
    Say "CONFLIT: le rebase est en pause. Fichiers a adapter : $($c -join ', ')"
    Say "Le rapport complet est dans : $report"
    Say "Apres adaptation : git -C smooth add <fichiers> ; git -C smooth rebase --continue ; puis relancer avec -Finalize"
    exit 2
}

Update-Patch $latest
if (-not $SkipBuild) {
    $ok = Invoke-Build
    if (-not $ok) {
        Say ('APPLY: rebase propre mais build/tests en echec. Corriger puis relancer -Finalize -Tag ' + $latest)
        exit 3
    }
}
Say "APPLY: OK, la fusion est a jour sur $latest"
if ($Publish) {
    if (-not (Publish-Fusion $latest)) { exit 4 }
}
exit 0
