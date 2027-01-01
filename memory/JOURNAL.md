# Journal (append-only)

## 2026-12-26 — Essai de la fusion fournie par Kam
- Décompression de `files.zip` (`PLAN_fusion_smooth.md`, `fusion.patch`) dans `smooth-fusion/`.
- Installation de Rust 1.101.0 via rustup (hôte GNU, profil minimal) ; MinGW portable winlibs pour `dlltool`/`windres`.
- Clone de `fursonek/smooth`, checkout `v0.5.0`, application propre de `fusion.patch`.
- `cargo check`, `cargo test --workspace --locked` (171 OK) et `cargo build --release --locked -p smooth-shell` OK.
- Rendu hors écran `--render start` : deux colonnes correctes ; `--render search` : résultats seuls.
- Ancien Smooth arrêté (`--quit`), nouvelle version lancée en `--try` : clic sur le bloc central → panneau fusionné
  avec les vraies données de Kam ; second clic → fermeture. Recherche clavier non envoyée (focus passé sur OpenCode,
  Kam utilisait le PC).
- Commit de la fusion sur la branche `fusion` ; `fusion.patch` régénéré à l'identique.

## 2026-12-26 — Demande de Kam : gérer les mises à jour du dépôt distant
- Création de `tools/maj-fusion.ps1` (diagnostic, `-Apply`, `-Finalize`, `-SkipBuild`) + `upstream-base.txt`.
- Rapport type `updates/vX-rapport.md` : log, fichiers changés, impact sur nos 5 fichiers, diff amont, notes, simulation.
- Testé en simulation : v0.6.1 propre → rebase auto + patch ; v0.6.2 en conflit sur `start.rs` → pause rebase,
  résolution, `--continue`, `-Finalize` → base v0.6.2 + patch à jour.
- Rédaction de `AGENTS.md`, `memory/`, commande `/maj-fusion`, veille automatique quotidienne.

## 2026-12-26 (16:00) — Retour de Kam : fusion seulement pour Démarrer, panneau centré, Home inchangé
- `bar.rs` remis comme en v0.5.0 ; `start.rs` gagne `fused()` + `WIDTH` pub ; `overlay.rs` gagne `floating_from()`
  (ancre au centre de l'écran pour Start fusionné) ; `app.rs` garde l'ancrage Start → Apps de base.
- Test unitaire `fused_start_opens_centered` ajouté (passe). `-Finalize` : tests OK, build OK (exe 2,66 Mo, 16:02).
- Bug corrigé dans `tools/maj-fusion.ps1` : les lignes `Say` de `Invoke-Build` étaient capturées par le `if`, ce qui
  masquait l'échec « Accès refusé » quand smooth.exe tournait encore ; passé en `Note` (Write-Host) + booléen testé.
- Rendus mis à jour (`start`, `home`, `search`) dans `apercus/`. Nouvelle instance `--try` lancée (PID 13596) ;
  clic réel pas encore refait (barre cachée derrière OpenCode/Firefox au moment du test).

## 2026-12-26 (16:15) — Essai réel en mode complet (sans --try)
- Instance `--try` arrêtée, exe lancé en mode complet : barre des tâches Windows masquée (tray invisible).
- Touche Windows simulée : le panneau fusionné s'ouvre **centré** sur l'écran (secondaire), focus pris par Smooth.
- Saisie « no » : résultats seuls ; effacement (2 retours arrière) : les deux colonnes reviennent ; Win : fermeture.
- 1er essai de touche Win sans scan code extended : non détecté par le hook de Smooth ; avec scan code
  (`MapVirtualKey`) + drapeau extended (KEYEVENTF_EXTENDEDKEY) : OK.
- Laissé Smooth modifié en mode complet pour Kam.

## 2026-12-26 (16:18) — Kam adopte la version modifiée
- `updates = false` dans `%LOCALAPPDATA%\Smooth\config.toml` (Smooth arrêté, fichier modifié, relancé) pour éviter
  qu'une mise à jour officielle écrase la version fusionnée.
- Smooth modifié relancé en mode complet (PIDs 5652 + 19872).

## 2026-12-26 (21:20-21:40) — Veille automatique : Smooth v0.6.0 détectée et fusion mise à jour
- Message automatique reçu (tag `v0.6.0`). Diagnostic : 4 fichiers communs (app.rs, overlay.rs, home.rs, mod.rs),
  start.rs non touché en amont ; merge-tree propre. Rapport : `updates/v0.6.0-rapport.md`.
- `-Apply` : rebase propre. Échecs de build successifs, sans rapport avec le code :
  1. `%TEMP%\opencode\mingw` avait disparu (dlltool introuvable) ;
  2. disque C: plein (2,6 Go libres) → suppression de l'ancien `target\debug`, puis jonction `smooth\target` vers
     `E:\smooth-fusion-build\target` ;
  3. MinGW ré-extrait dans `tools\mingw\mingw64\bin` (seulement `bin/`) → gcc pilote utilisé par rustc mais sans ses
     bibliothèques → déplacement des pilotes gcc dans `bin-disabled` → rustc linke avec rust-lld + CRT intégré.
- Vraie erreur de code : notre test `fused_start_opens_centered` utilisait `polish: false` (supprimé en 0.6.0) →
  remplacé par `language: "en"`. Commit amendé (`2c49b34`), `-Finalize` : **274 tests OK**, build OK (3,16 Mo).
- Rendus v0.6.0 vérifiés (start deux colonnes, home une colonne, search résultats seuls).
- Essai réel en mode complet : interface passée en français toute seule (0.6.0) ; touche Windows → panneau fusionné
  centré ; « no » → résultats seuls ; effacer → deux colonnes ; touche Windows → fermeture. Smooth relancé en mode
  complet (PIDs 12256 + 12412). Mémoire mise à jour.

## 2026-12-27 (00:30) — Dépôt GitHub public et Releases automatiques pour Kam
- Demande de Kam : un dépôt GitHub qui se met à jour à chaque mise à jour de la fusion, avec le `.exe` téléchargeable
  directement dans Releases depuis son PC portable (sans compiler).
- `gh` portable téléchargé dans `tools\gh`, connexion device flow (`justbbcr`, puis scope `workflow`).
- Dépôt public créé : `justbbcr/smooth-fusion` ; `git init` du dossier, README, LICENSE (GPL-3.0), `.gitignore`,
  `.gitattributes` (LF), workflow `.github/workflows/fusion-release.yml`, premier commit et push `main`.
- Workflow run 52031658853 : **succès** (tests, compilation release MSVC, release publiée à 00:34) → Release
  « Smooth 0.6.0 — Fusion » (`fusion-v0.6.0`) avec `smooth.exe` (3,96 Mo) et `fusion.patch`. Lien permanent
  `https://github.com/justbbcr/smooth-fusion/releases/latest/download/smooth.exe` testé (téléchargement OK, version
  0.6.0 dans les propriétés du fichier). Switch `-Publish` ajouté à `maj-fusion.ps1` (messages OK), AGENTS.md et
  mémoire mis à jour et poussés sans relancer de build (le workflow ne se déclenche que sur fusion.patch /
  upstream-base.txt).

## 2026-12-27 (13:25) — Installation de la fusion sur le PC de Kam
- Kam signale que « la fusion n'est pas installée ici » : en effet, l'ancien Smooth officiel 0.5.0
  (`Downloads\smooth.exe`) tournait depuis 13:11 (lancé par explorer, aucune trace de démarrage auto).
- Téléchargement de l'exe de la Release `fusion-v0.6.0` et lancement avec `--install` → installé dans
  `%LOCALAPPDATA%\Programs\Smooth\smooth.exe` (raccourci + entrée Applications installées).
- Windows Defender a supprimé l'exe (faux positif) ; Kam l'a restauré depuis l'historique des menaces. Explication donnée :
  ajouter une exclusion de dossier (pas désactiver Defender).
- Copie installée relancée à 13:25:26, 2 processus actifs depuis `Programs\Smooth`, barre des tâches masquée, aucun crash.
  AGENTS.md et mémoire mis à jour (copie installée, note Defender, étape 6 de mise à jour de la copie installée).
- 13:30 : suppression de l'ancien `Downloads\smooth.exe` et ajout de l'exclusion Defender
  `C:\Users\kamiz\AppData\Local\Programs\Smooth` (fenêtre UAC acceptée par Kam, commande élevée code 0, vérifié dans
  `Get-MpPreference`). Defender n'est pas désactivé.

## 2026-12-27 (13:40) — Repo prêt pour reprise OpenCode + fix centrage portable
- Kam demande de remplir le dépôt (mémoire, etc.) pour reprendre sur OpenCode depuis le portable, et signale que sur
  le portable le panneau fusionné n'est pas centré.
- Diagnostic : config neuve = `floating_panels = false` → panneau accroché à la pilule, décalé. Fix `grown_island` +
  `rect_of` dans `overlay.rs` (la fusion flotte centrée même sans panneaux flottants) ; test 1366×768 ajouté.
- `-Finalize` OK (275 tests, build OK), patch régénéré, `.opencode/commands/maj-fusion.md` versionné, README/AGENTS
  complétés (reprise sur autre machine). Publication (`-Publish`) → workflow run 52109008166 **succès** → Release
  `fusion-v0.6.0-r2` (exe sha `D317C5D0B4DC…`, 3,96 Mo). Copie installée de ce PC mise à jour via `--install` depuis r2.
- Test réel du fix : `floating_panels = false` temporaire → touche Windows → panneau fusionné centré (415..1506 sur
  1920) ; puis `floating_panels = true` restauré et Smooth relancé (PIDs 2664 + 19300).

## 2026-12-27 (22:45) — Installation sur le portable (laptop de Kam, utilisateur Babacar)
- Dossier `smooth` cloné depuis `justbbcr/smooth-fusion` (il était vide) : dépôt public à jour (`48b2b59`, r2).
- Sur le portable, l'ancien Smooth était `C:\Users\Babacar\Downloads\smooth.exe` (Release `fusion-v0.6.0` sans le fix
  de centrage, sha `7307A71A…`), lancé en mode complet et relancé au démarrage par HKCU Run « Smooth » ; aucune copie
  dans `Programs\Smooth`, ni raccourci, ni entrée Applications installées.
- Téléchargé la Release `fusion-v0.6.0-r2` (sha `D317C5D0…`, vérifié), passé `updates = false` dans
  `%LOCALAPPDATA%\Smooth\config.toml`, arrêté l'ancien (`--quit`), lancé `--install` → copie installée dans
  `%LOCALAPPDATA%\Programs\Smooth\smooth.exe` (2 processus, fenêtre « Smooth » OK, pas de crash.txt), raccourci
  `Smooth.lnk`, entrée Applications installées « Smooth 0.6.0 », Run « Smooth » pointant vers la copie installée.
- Ancien `Downloads\smooth.exe` supprimé. Defender : actif, aucune menace signalée pour Smooth pour l'instant
  (exclusion du dossier non vérifiable sans admin ; à ajouter via UAC si Defender supprime l'exe).

## 2026-12-27 (23:15) — Bouton « Veille prolongée » (Hibernate) sur demande de Kam → Release r3
- Clone de travail `smooth/` recréé sur le portable (v0.6.0 + `fusion.patch`, branche `fusion`). Pas de Rust ni MinGW
  ici : tests et compilation délégués à GitHub Actions.
- Code : `Session::Hibernate` (`state.rs`), `util::session::hibernate()` (`SetSuspendState(true, false, false)` dans
  `util.rs`), bras dans `acts.rs`, entrée dans `Menu::Power` (`views/menu.rs`, icône `g::NIGHT`) et dans les commandes
  de recherche (`search.rs`, tableau 14). Traductions `Hibernate = …` dans les 15 langues (`fr` : Veille prolongée) —
  obligatoire, `catalogs_are_whole` compare les clés de toutes les langues.
- `fusion.patch` régénéré par `git diff v0.6.0..fusion` (25 fichiers, 24 116 octets, sha256 `BC3C8911…`), vérifié
  `git apply` sur un clone neuf v0.6.0. Commit `18f70a9` poussé sur `main` → workflow run `#3` (52178967557) succès
  (tests + build MSVC) → Release `fusion-v0.6.0-r3` (`smooth.exe` sha256 `24BFE5D1…`, 4,15 Mo).
- Portable : ancien Smooth arrêté (`--quit`), r3 installée par `--install` depuis la release → `Programs\Smooth\smooth.exe`
  (hash r3, 2 processus, pas de crash). `powercfg /a` : veille prolongée disponible.


## 2026-12-29 (14:45) — Veille automatique : Smooth v0.7.0 adaptée
- Message de veille (v0.7.0). Diagnostic : conflits sur 10 fichiers, notamment à cause d'Hibernate désormais natif et
  de la réécriture de Start (tailles, dossiers, positions). Rapport `updates/v0.7.0-rapport.md`.
- `-Apply` : rebase en pause. Fichiers Hibernate pris côté amont (`checkout --ours` puis `add`). Fusion ré-appliquée à
  la main sur v0.7.0 dans start.rs, home.rs, overlay.rs, app.rs, mod.rs (voir ETAT). Premier `-Finalize` : une erreur
  de test (`layout::MARGIN` privé → 8.0) puis faux échec `stats::tests::this_process_is_found_with_what_it_uses` dû à
  la jonction E: → `CARGO_TARGET_DIR` réel dans `maj-fusion.ps1`. `-Finalize` final : **776 tests OK**, build local
  OK (3,96 Mo), rendus v0.7.0 OK. Docs/PLAN/AGENTS/README mis à jour. Publication en cours.
- Publication : commit `fa8e9ab` → workflow run `52532684475` **succès** → Release `fusion-v0.7.0` (latest, exe 3,81 Mo
  sha `E29551518650…`). Copie installée du PC fixe mise à jour via `--install` ; essai réel Win → panneau fusionné
  centré v0.7.0 en français, deux colonnes OK. Le portable peut reprendre le même lien de téléchargement.


## 2026-12-29 (17:25) — Veille automatique : Smooth v0.7.1
- Diagnostic : aucun fichier commun, merge propre. Rapport `updates/v0.7.1-rapport.md` (v0.7.1 corrige les
  notifications en retard dans la pilule et le clic des notifications Electron/Discord).
- `-Apply` : rebase propre sur v0.7.1, patch régénéré (identique), 777 tests OK, build local OK. Docs/mémoire mises à
  jour, puis publication et installation sur le PC.
- Publication : commit `8a704bf` → workflow run `52563035266` **succès** → Release `fusion-v0.7.1` (latest, exe 3,81 Mo
  sha `FE06E72A9868…`). Copie installée du PC fixe mise à jour via `--install` (processus 6520 + 11060).


## 2027-01-01 (22:30) — Veille automatique : Smooth v0.7.2
- Diagnostic : conflits sur overlay.rs et home.rs. Rapport `updates/v0.7.2-rapport.md`.
- Fusion ré-appliquée : overlay (popover_middle amont + notre branche fusion + tests amont et nôtres), home (boutons Stash
  hors liste → fit sans extra). Rebase `b18cf0d` sur v0.7.2, patch régénéré. Tests locaux : 914 OK sauf le test
  DirectComposition `what_got_stuck_on_its_way_is_put_in_place` (environnement de session), build release local OK
  (4,04 Mo), rendus OK. Docs/mémoire mises à jour, publication et installation sur le PC.
- Publication : commit `52a9897` → workflow run `53202647285` **succès** → Release `fusion-v0.7.2` (latest, exe 3,88 Mo
  sha `4B94B92E3A9E…`). Copie installée du PC fixe mise à jour via `--install` (processus 4628 + 9508). Le test
  DirectComposition qui échouait en local passe dans GitHub Actions (confirme l'origine environnementale).
