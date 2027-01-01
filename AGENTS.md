# AGENTS.md — Fusion Smooth (Démarrer + Home)

Ce dossier contient notre version modifiée de [Smooth](https://github.com/fursonek/smooth) (Rust, Windows 11, GPL-3.0) :
le **bouton Démarrer** (la grille ⊞ de la barre) ou la **touche Windows** ouvre **un seul panneau fusionné**, centré à
l'écran, avec le menu Démarrer à gauche et le panneau Home à droite. L'île Home (pilule « Good afternoon » / musique,
et le bloc date/heure) garde son comportement d'origine : elle ouvre **Home seule**. Les raccourcis épinglés dans
Démarrer restent ceux de la barre des tâches de base (`start_pins` / `taskbar_pins`).

Répondre à Kam **en français, avec des mots simples**.

## Dépôt public et Releases

- Ce dossier (`smooth-fusion/`) est un dépôt git public : **https://github.com/justbbcr/smooth-fusion**, branche `main`,
  remote `origin` (git). Il contient `fusion.patch`, `upstream-base.txt`, le README, les outils et le workflow.
  - `smooth/`, `tools/mingw/`, `tools/gh/`, `updates/`, `.opencode/` sont ignorés par git (`.gitignore`).
- **Release automatique** : `.github/workflows/fusion-release.yml` se déclenche quand `fusion.patch` ou
  `upstream-base.txt` changent sur `main` (ou à la main). GitHub Actions (windows-latest) clone `fursonek/smooth` au tag
  de `upstream-base.txt`, applique `fusion.patch`, lance `cargo test`, compile l'exe, et crée une Release
  `fusion-v<version>` avec `smooth.exe` et `fusion.patch`. Lien de téléchargement permanent pour Kam :
  **https://github.com/justbbcr/smooth-fusion/releases/latest/download/smooth.exe**
- `gh` CLI portable : `tools\gh\bin\gh.exe` (compte `justbbcr`, déjà connecté). Pour un push manuel :
  `$env:Path = "$PWD\tools\gh\bin;$env:Path"`.
- **Publier après chaque mise à jour** : `powershell -NoProfile -ExecutionPolicy Bypass -File tools\maj-fusion.ps1 -Publish`
  (ou ajouter `-Publish` à `-Finalize` / `-Apply`) → commit + `git push origin main` → le workflow construit et publie
  la nouvelle release tout seul. Vérifier ensuite avec `gh run list --repo justbbcr/smooth-fusion` et prévenir Kam.
  Ne jamais faire de `git push --force`.

## Reprendre sur une autre machine avec OpenCode

1. Cloner le dépôt public : `git clone https://github.com/justbbcr/smooth-fusion`, puis ouvrir OpenCode dans le dossier
   cloné (l'agent lit `AGENTS.md` et `memory/INDEX.md` tout seul ; la commande `/maj-fusion` est dans
   `.opencode/commands/maj-fusion.md`).
2. Recréer le clone de travail `smooth/` (ignoré par git), sur la base notée dans `upstream-base.txt` :

   ```powershell
   git clone https://github.com/fursonek/smooth smooth
   git -C smooth switch -c fusion (Get-Content upstream-base.txt)
   git -C smooth apply ..\fusion.patch
   git -C smooth add -A
   git -C smooth commit -m "Fusion : Demarrer et Home dans un seul panneau"
   ```

   Vérifier : `git -C smooth diff (Get-Content upstream-base.txt)..fusion` doit être identique à `fusion.patch`.
3. Outils : `gh` (GitHub CLI) connecté (`gh auth login`, `gh auth setup-git` ; pour pousser un changement de workflow :
   `gh auth refresh -s workflow`) ; pour un build local, Rust + MinGW portable dans `tools\mingw\mingw64\bin` (ou VS
   Build Tools). Sans build local possible, GitHub Actions compile et teste à chaque push sur `main` (suivre avec
   `gh run list` / `gh run watch`).
4. Le reste est identique : suivre « Procédure : mise à jour du dépôt distant ».

## Arborescence

- `smooth/` : clone git de `https://github.com/fursonek/smooth`.
  - Branche `fusion` = `upstream-base.txt` + 1 commit (ou plus) contenant notre fusion.
  - `origin` sert **uniquement à lire** (fetch). Ne jamais push, ne jamais réécrire l'historique autrement qu'en
    rebasant localement la branche `fusion`.
- `upstream-base.txt` : tag upstream sur lequel la branche `fusion` est rebasée (aujourd'hui `v0.7.2`).
- `fusion.patch` : `git diff <base>..fusion`, régénéré par le script. C'est le patch à partager.
- `tools/maj-fusion.ps1` : outil de veille / rebase / build (voir plus bas).
- `updates/` : rapports de mise à jour (`vX-rapport.md`) et journaux de build (`build/`).
- `apercus/` : captures de rendu hors écran (`--render`).
- `PLAN_fusion_smooth.md` : description de la fusion (handoff d'origine).
- `memory/` : mémoire du projet. **Si tu as besoin de l'état exact, des décisions ou de l'historique : lis
  `memory/INDEX.md`.**

## Environnement de compilation sur ce PC

Pas de droits admin, pas de Visual Studio Build Tools : on compile avec la cible GNU.

- Rust : installé par rustup dans le profil utilisateur, hôte `x86_64-pc-windows-gnu` (`%USERPROFILE%\.cargo\bin`).
- MinGW portable (winlibs) : maintenant dans **`tools\mingw\mingw64\bin`** (dans ce dossier, durable ; `%TEMP%` avait
  été vidé). Seuls `dlltool.exe`, `ar.exe`, `windres.exe`… servent ; **les pilotes `gcc.exe`, `g++.exe`, `c++.exe`,
  `cpp.exe` ont été déplacés dans `tools\mingw\mingw64\bin-disabled` exprès** : sinon rustc essaie de linker avec gcc,
  qui réclame ses bibliothèques absentes (on n'a extrait que `bin/`). Sans gcc dans le PATH, rustc linke très bien
  avec son `rust-lld` + le CRT intégré (`rust-mingw`). Ne pas remettre ces exe dans `bin`.
  Si `tools\mingw` disparaît : prendre le zip `winlibs-x86_64-posix-seh-gcc-16.2.0-mingw-w64ucrt-14.0.0-r3.zip` sur
  https://github.com/brechtsanders/winlibs_mingw/releases, extraire seulement les entrées `mingw64/bin/*` dans
  `tools\mingw\`, puis déplacer les `gcc*`/`g++*`/`c++*`/`cpp*` dans `bin-disabled`.
- **Disque C: presque plein** (≈3 Go libres sur 464) : le dossier de build `smooth\target` est une **jonction** vers
  `E:\smooth-fusion-build\target` (E: a ~30 Go libres). Ne pas supprimer la jonction avec `Remove-Item -Recurse` ;
  pour nettoyer, supprimer le contenu côté E:. Les chemins `smooth\target\release\smooth.exe` restent valables.
- `tools/maj-fusion.ps1` ajoute tout seul le dossier cargo et `tools\mingw\mingw64\bin` au `PATH` pour ses builds.
  Pour compiler à la main :

```powershell
$env:Path = "$env:USERPROFILE\.cargo\bin;$PWD\tools\mingw\mingw64\bin;$env:Path"
cargo test --workspace --locked --manifest-path smooth\Cargo.toml
cargo build --release --locked -p smooth-shell --manifest-path smooth\Cargo.toml
```

- `winresource` échoue en cible GNU (il lance `windres` depuis la racine du disque) → warning `smooth-shell: no icon`,
  **sans gravité** : l'exe n'a ni icône ni manifeste intégrés, mais Smooth appelle `SetProcessDpiAwarenessContext` au
  démarrage et fonctionne. Ne pas perdre de temps dessus.

## Essayer / lancer

- **Copie installée sur ce PC** (depuis le 27/12/2026) : `%LOCALAPPDATA%\Programs\Smooth\smooth.exe` (exe de la Release
  `fusion-v0.6.0`, installé par `--install` ; raccourci menu Démarrer + entrée « Smooth » dans Applications installées).
  Config partagée : `%LOCALAPPDATA%\Smooth\config.toml` (`updates = false`). L'ancien Smooth officiel
  `C:\Users\kamiz\Downloads\smooth.exe` (0.5.0) n'est plus lancé.
- **Defender** : faux positif connu (comme l'officiel 0.5.0) — Defender supprime parfois `smooth.exe`. Ne pas désactiver
  Defender : restaurer depuis *Historique des menaces* et ajouter une exclusion de dossier
  (`%LOCALAPPDATA%\Programs\Smooth`, et le dossier de l'exe sur le portable).
- Arrêter la copie en cours : `smooth.exe --quit` (attendre 1–2 s). Si la barre des tâches semble cassée :
  `smooth.exe --restore`.
- Essai sans risque : `smooth\..\target\release\smooth.exe --try` (à côté de la barre Windows, ne prend aucune touche).
  En `--try`, le bloc central s'ouvre au clic ; la touche Windows n'est PAS interceptée (c'est normal).
- Mode complet (remplace la barre des tâches, prend Win/Alt+Tab) : lancer l'exe **sans** `--try`. Demander l'accord de
  Kam si une session est en cours à l'écran.
- Aperçu hors écran : `Start-Process -Wait -FilePath target\release\smooth.exe -ArgumentList '--render','start','out.png'`
  (l'exe est en sous-système Windows : sans `-Wait`, PowerShell ne l'attend pas ; `start` doit montrer deux colonnes,
  `search` seulement les résultats).
- Quand Kam utilise la version modifiée : les mises à jour auto de Smooth sont coupées (`updates = false` dans
  `%LOCALAPPDATA%\Smooth\config.toml`, fait le 26/12/2026) pour qu'une version officielle ne remplace pas la nôtre.
  Ne pas désactiver Defender.
- Smooth tourne souvent en **mode complet** (sans `--try`) : avant un build (`-Apply` / `-Finalize`), le fermer avec
  `smooth\target\release\smooth.exe --quit` (sinon `Accès refusé` sur l'exe), puis après un build réussi le relancer
  sans `--try` (Start-Process) pour que Kam retrouve sa barre.

## Procédure : mise à jour du dépôt distant

À appliquer **à chaque nouvelle version upstream** (la veille automatique vérifie toutes les heures quand le PC et
OpenCode tournent et envoie un message quand un nouveau tag sort ; on peut aussi le faire à la demande avec la commande
OpenCode `/maj-fusion`).

1. **Diagnostic** (ne modifie rien) :

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools\maj-fusion.ps1
   ```

   - `NO_UPDATE` → rien à faire, s'arrêter là.
   - Sinon lire `updates\vX.Y.Z-rapport.md` : commits, fichiers changés en amont, fichiers de notre fusion touchés,
     diff amont des fichiers concernés, notes de version, simulation de rebase.

2. **Comprendre l'impact** : comparer avec les fichiers de la fusion (`app.rs`, `overlay.rs`, `home.rs`, `mod.rs`,
   `start.rs` ; `bar.rs` n'est plus modifié) et avec ce qui touche Start/Home/panneaux flottants même ailleurs
   (chercher dans le diff upstream : `Start`, `Home`, `home::W`, `floating_panels`, `What::Home`, `What::Start`,
   `size(`, `body(`, `popover`). Se demander : la fusion veut-elle toujours dire la même chose ? (bouton Démarrer +
   touche Windows → panneau fusionné centré ; pilule/date → Home seule ; largeur des colonnes, onglets, minuteur,
   calendrier, recherche…)

3. **Appliquer le rebase** :

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File tools\maj-fusion.ps1 -Apply
   ```

   - `REBASE: CLEAN` : rebase automatique sur le nouveau tag, `upstream-base.txt` et `fusion.patch` mis à jour, puis
     `cargo test --workspace --locked` et `cargo build --release --locked -p smooth-shell`. Vérifier quand même le sens
     (étape 2) ; si une adaptation est utile, modifier le code, puis committer sur `fusion` (ou `git commit --amend`)
     et régénérer le patch avec `-Finalize -Tag <nouveau tag> -SkipBuild` (ou relancer `-Finalize`).
   - `REBASE: CONFLICT` (code de sortie 2) : le rebase est **en pause** dans `smooth/`, la cible est notée dans
     `updates/pending-update.txt`. Résoudre chaque conflit en gardant les deux intentions (fusion + amont), vérifier les
     alentours, puis :

     ```powershell
     git -C smooth add <fichiers résolus>
     git -C smooth rebase --continue
     powershell -NoProfile -ExecutionPolicy Bypass -File tools\maj-fusion.ps1 -Finalize
     ```

     `-Finalize` met à jour `upstream-base.txt`, `fusion.patch`, relance tests + build. En cas de doute :
     `git -C smooth rebase --abort` remet tout comme avant.

4. **Vérifier le résultat** : build OK, tests OK (dont `overlay::tests::fused_start_opens_centered`), aperçu
   `--render start` (deux colonnes : Démarrer à gauche, Home à droite), `--render home` (une seule colonne, comme de
   base) et `--render search` (résultats seuls). Si possible essai réel `--try` sur le PC de Kam : bouton Démarrer →
   panneau fusionné centré ; second clic → fermeture ; pilule Home → Home seule.
5. **Mettre à jour la mémoire** : `PLAN_fusion_smooth.md` (état), `memory/ETAT.md`, `memory/JOURNAL.md` (ajout en fin,
   ne pas réécrire le passé), `memory/DECISIONS.md` si un choix nouveau. Puis **publier** :
   `powershell -NoProfile -ExecutionPolicy Bypass -File tools\maj-fusion.ps1 -Publish` (commit + push `main` → le
   workflow `fusion-release` compile avec MSVC, teste et crée la Release avec `smooth.exe` ; vérifier le run avec
   `gh run list --repo justbbcr/smooth-fusion` puis `gh release view --repo justbbcr/smooth-fusion`). Résumer à Kam en
   français simple (ce qui a changé en amont, ce que tu as adapté, si le build/essai est OK, la nouvelle release et le
   lien de téléchargement `https://github.com/justbbcr/smooth-fusion/releases/latest/download/smooth.exe`).
6. **Mettre à jour la copie installée de ce PC** une fois la Release publiée : télécharger
   `releases/latest/download/smooth.exe` dans un dossier temporaire et le lancer avec `--install` (il arrête l'ancienne
   copie installée, se copie dans `%LOCALAPPDATA%\Programs\Smooth\smooth.exe`, met à jour le raccourci et l'entrée
   Applications installées, puis se relance). Vérifier que le processus tourne bien depuis `Programs\Smooth`.

## Pièges connus

- Écran < 1120 points de large : Démarrer seul s'affiche (limite connue). Écran peu haut : la liste Home ne défile pas,
  seuls les éléments qui tiennent sont dessinés.
- Depuis v0.7.0 : Hibernate (« Veille prolongée ») est **natif en amont** (ne pas le ré-ajouter). Start a des tailles
  (`search.start_size` Small/Normal/Large) et des positions (`search.start_at` Pill/Button/Middle) : la fusion s'adapte
  à la taille (largeur Start + Home) ; elle est **désactivée si `start_at = Middle`** (Start amont seul au milieu) et si
  l'écran est trop étroit. Si une prochaine version touche `floats`/`place_of`/`StartFolder`/`StartAt`, regarder en
  priorité `overlay.rs`, `start.rs`, `home.rs`.
- Sur ce PC, `smooth\target` est une jonction vers E: ; lancer les tests via le chemin de la jonction fait échouer à
  tort `stats::tests::this_process_is_found_with_what_it_uses` (`current_exe()` renvoie C: alors que Windows voit E:).
  `tools/maj-fusion.ps1` règle `CARGO_TARGET_DIR=E:\smooth-fusion-build\target` pour l'éviter.
- **Panneaux flottants désactivés** (`floating_panels = false`, valeur par défaut d'une config neuve, ex. sur le
  portable de Kam) : le panneau Start fusionné **flotte quand même et reste centré** sur l'écran
  (`overlay::grown_island` renvoie `None` pour Start fusionné, `rect_of` utilise `layout::popover` centré). Sinon, avec
  une config neuve, la pilule grandissait vers la gauche et le panneau était décalé. Home seule et la recherche gardent
  le comportement d'origine (accrochés à la pilule / au bouton Démarrer). Une seule release sert donc portable et fixe.
- Le glisser d'un fichier sur le bloc ouvre encore Home seul (volontaire). La pilule Home et le bloc date/heure
  n'ouvrent jamais la fusion, seulement Home (comportement de base voulu par Kam).
- En `--try`, la barre peut être cachée derrière une fenêtre toujours-au-dessus (OpenCode, navigateur) : ne pas cliquer
  à l'aveugle à ces endroits, vérifier avec `WindowFromPoint` avant de simuler un clic.
- `cargo` n'est pas dans le `PATH` global des shells : toujours préfixer le `PATH` (voir plus haut) ou passer par le script.
- PowerShell 5.1 : les scripts restent en ASCII (accents interdits dans les `.ps1`), et `git` sur stderr doit être appelé
  avec `$ErrorActionPreference = 'Continue'` (déjà géré dans `maj-fusion.ps1`).
