# État au 2026-12-26 21:40

- Base upstream : **`v0.6.0`** (sortie le 26/12/2026 ; détectée par la veille automatique à 21:20).
- Branche `fusion` dans `smooth/` : commit unique `2c49b34 Fusion : Demarrer et Home dans un seul panneau` rebasé sur
  `v0.6.0` (`f8599a8`). `fusion.patch` régénéré (5 fichiers : app.rs, overlay.rs, home.rs, mod.rs, start.rs ;
  bar.rs intact). Seule adaptation au rebase : dans notre test `overlay::tests::fused_start_opens_centered`,
  `SystemLook { polish: false }` → `language: "en"` (v0.6.0 a remplacé `polish` par `language`).
- Tests : `cargo test --workspace --locked` → **OK, 274 passés, 0 échec** (`updates/build/tests.log`).
- Build : **OK**, `smooth\target\release\smooth.exe` = 3,16 Mo, 26/12/2026 21:33:29.
- Rendus v0.6.0 : `apercus/v0.6.0-start.png` (deux colonnes), `v0.6.0-home.png` (une colonne), `v0.6.0-search.png`.
- Essai réel v0.6.0 en mode complet (21:35) : Windows + Smooth sont maintenant **en français** tout seuls (v0.6.0 gère
  16 langues) : « Bonjour, Kam », « Épinglées », « Récents », « Réserve / À faire / Notifications », « Capture d'écran »…
  - touche Windows → panneau fusionné ouvert, **centré** sur l'écran où est le pointeur (écran gauche 1920 : bord
    gauche ~415, droit ~1505 → centre 960) ; deux colonnes correctes.
  - frappe « no » → résultats seuls (Notes, Notion, Node.js, Novabench 5, Node.js command prompt, Samsung Notes,
    Bloc-notes ; textes en français « Application », « Ouvrir », « Exécuter en tant qu'administrateur »…).
  - 2 retours arrière → les deux colonnes reviennent ; touche Windows → fermeture.
  - 1er essai de touche Win injectée sans effet juste après le lancement (pointeur déplacé entre-temps sur l'écran
    gauche par Kam) ; 2e essai OK. Rien d'inquiétant.
- État laissé : Smooth modifié v0.6.0 **en mode complet** (PIDs 12256 + 12412), `updates = false` et `win_key = true`
  dans `%LOCALAPPDATA%\Smooth\config.toml`.
- Environnement (changé pendant cette mise à jour) :
  - `%TEMP%\opencode\mingw` avait été vidé → MinGW portable ré-extrait dans **`tools\mingw\mingw64\bin`** (durable).
  - Seul `bin/` extrait → les pilotes `gcc/g++/c++/cpp` ont été déplacés dans `tools\mingw\mingw64\bin-disabled` pour
    que rustc linke avec son `rust-lld` + CRT intégré (sinon erreurs `crt2.o`/`-lkernel32` introuvables).
  - Disque C: presque plein → `smooth\target` est une **jonction** vers `E:\smooth-fusion-build\target` (E: ~30 Go
    libres ; C: ~10 Go libres après nettoyage).
  - Bug cosmétique corrigé dans `maj-fusion.ps1` (messages `-Tag` sans le tag).
- Veille automatique : `aut_2b2cea71d001W4Dpj1ZUDp7CD6`, état `lastTag: v0.6.0`, prochaine vérif 22:19 (toutes les heures).

## 2026-12-27 00:30 — Dépôt GitHub public + release automatique
- Compte GitHub connecté via `gh` (device flow) : `justbbcr`. `gh` portable : `tools\gh\bin\gh.exe`, `gh auth setup-git` fait.
- Dépôt public créé : https://github.com/justbbcr/smooth-fusion (ce dossier est le dépôt git, branche `main`, remote
  `origin`). `.gitignore` exclut `smooth/`, `tools/mingw/`, `tools/gh/`, `updates/`, `.opencode/`.
- Workflow `.github/workflows/fusion-release.yml` poussé (1er run `52031658853` : **succès**, 00:34) : clone upstream
  au tag de `upstream-base.txt`, applique `fusion.patch`, `cargo test`, build release MSVC (icône + manifeste), Release
  **« Smooth 0.6.0 — Fusion »** (`fusion-v0.6.0`, latest) publiée avec `smooth.exe` (3,96 Mo, ProductVersion 0.6.0) et
  `fusion.patch`. Lien de téléchargement permanent vérifié (téléchargé 3,96 Mo) :
  https://github.com/justbbcr/smooth-fusion/releases/latest/download/smooth.exe
  Page Releases : https://github.com/justbbcr/smooth-fusion/releases
- `tools\maj-fusion.ps1` : nouveau switch `-Publish` (commit + push `main` ; déclenche le workflow). À utiliser à
  chaque mise à jour après `-Finalize`/`-Apply` (ou `-Publish` seul).
- README public rédigé (bouton de téléchargement, mode d'emploi, fonctionnement de la mise à jour).

## 2026-12-27 13:25 — Copie installée sur ce PC
- Au démarrage de Windows (13:11), c'est l'ancien officiel `C:\Users\kamiz\Downloads\smooth.exe` (0.5.0) qui tournait
  (lancé par explorer.exe à 13:11:53, ~50 s après le bureau) : aucune entrée de démarrage automatique trouvée (ni Run
  HKCU/HKLM, ni dossier Démarrage, ni tâche planifiée) — probablement relancé à la main ou rouvert par Windows.
- Fusion installée proprement : exe de la Release `fusion-v0.6.0` (3,96 Mo) lancé avec `--install` → copie dans
  `%LOCALAPPDATA%\Programs\Smooth\smooth.exe`, raccourci menu Démarrer `Smooth.lnk`, entrée Applications installées
  « Smooth 0.6.0 » (UninstallString `...\smooth.exe --uninstall`).
- **Defender a supprimé l'exe installé (faux positif, comme l'officiel 0.5.0) ; Kam l'a restauré depuis l'historique.**
  Exclusion de dossier recommandée (non ajoutée par l'IA : nécessite UAC) : `%LOCALAPPDATA%\Programs\Smooth`.
- Copie installée relancée à 13:25:26 : 2 processus `Programs\Smooth\smooth.exe` (PIDs 3512 + 3908), barre des tâches
  masquée, pas de crash.txt.
- 13:30 : `C:\Users\kamiz\Downloads\smooth.exe` (ancien officiel 0.5.0) **supprimé**. Exclusion Defender ajoutée via UAC :
  `C:\Users\kamiz\AppData\Local\Programs\Smooth` figure dans `(Get-MpPreference).ExclusionPath` (Defender reste actif).

## 2026-12-27 13:40 — Fix centrage sur portable (panneaux flottants désactivés) + mémoire dans le dépôt
- Kam : la fusion n'est pas centrée sur le portable. Cause : une config neuve a `floating_panels = false` (défaut) ;
  le panneau fusionné grandissait depuis l'île pilule (`layout::grow`, hold 0.5) et se retrouvait décalé / collé à gauche.
  Le fix de centrage ne s'appliquait que si `floating_panels = true`. Pas besoin de release séparée portable/desktop.
- Correction (`overlay.rs`) : `grown_island(st, ctx, w)` → `None` pour `What::Start` fusionné (le panneau flotte même
  sans panneaux flottants) ; `rect_of` utilise `layout::popover` centré pour `Start` fusionné quel que soit le réglage.
  Home seule et la recherche (non fusionnée) gardent le comportement d'origine.
- Nouveau test `overlay::tests::fused_start_is_centered_even_without_floating_panels` (écran 1366×768, Home accrochée à
  la pilule, Start fusionné flottant centré, recherche accrochée, écran 1000 trop étroit → accroché).
- `-Finalize` : **275 tests OK**, build OK (exe 3,16 Mo, 13:31). Patch régénéré (même base `v0.6.0`).
- Dépôt : `.opencode/commands/maj-fusion.md` désormais versionné (`.gitignore` ne l'ignore plus) ; README + AGENTS.md
  complétés (section « Reprendre sur une autre machine avec OpenCode », note centrage).
- Workflow run `52109008166` : **succès** → Release **`fusion-v0.6.0-r2`** (latest) publiée à 12:36 UTC avec le patch
  corrigé (`smooth.exe` sha256 `D317C5D0B4DC…`, 3,96 Mo) ; `fusion.patch` et `fusion-v0.6.0` (ancienne) toujours là.
- Copie installée de ce PC mise à jour via `--install` depuis la release r2 (exe 3,96 Mo, 13:36:37, même sha).
- **Test réel du cas portable** sur ce PC : `floating_panels = false` temporairement dans la config, lancement de la
  copie installée, touche Windows → panneau fusionné **centré** (bords ~415..1506 sur écran 1920 → centre 960), deux
  colonnes, barre en place. `floating_panels = true` restauré ensuite (config de Kam inchangée), Smooth relancé en mode
  complet (PIDs 2664 + 19300 à 13:39:26).
- `AGENTS.md` / `README.md` : sections « Reprendre sur une autre machine avec OpenCode » ; `.opencode/commands/maj-fusion.md`
  versionné dans le dépôt public.

## 2026-12-27 22:45 — Portable (laptop, utilisateur Babacar)
- Fusion `fusion-v0.6.0-r2` (sha `D317C5D0…`) installée dans `%LOCALAPPDATA%\Programs\Smooth\smooth.exe` (2 processus,
  mode complet), raccourci menu Démarrer + entrée Applications installées + Run « Smooth » → copie installée.
- Ancien `C:\Users\Babacar\Downloads\smooth.exe` (`fusion-v0.6.0`) supprimé.
- Config `%LOCALAPPDATA%\Smooth\config.toml` : `updates = false`, `floating_panels = false` (défaut portable ; le fix
  r2 centre le panneau fusionné dans ce cas).
- Pas encore de clone de travail `smooth/`, ni `tools\gh`, ni `tools\mingw` sur le portable.

## 2026-12-27 23:15 — Bouton « Veille prolongée » (Hibernate) + Release r3
- Ajouté à la fusion : « Veille prolongée » dans le menu Power (bouton Power du menu Démarrer, réglages rapides, clic
  droit sur la barre) entre « Veille » et « Se déconnecter », et commande « Hibernate » dans la recherche.
  `util::session::hibernate()` appelle `SetSuspendState(true, false, false)` (comme `sleep`, privilège arrêt activé).
- 15 fichiers de langue complétés (fr : `Hibernate = Veille prolongée`) ; `fusion.patch` régénéré (25 fichiers,
  sha256 `BC3C8911…`), appliqué proprement sur un clone neuf v0.6.0.
- Publication : commit `18f70a9` sur `main` → workflow run `#3` (52178967557) **succès** (tests + build MSVC) → Release
  **`fusion-v0.6.0-r3`** (`smooth.exe` sha256 `24BFE5D1…`, 4 151 296 octets ; `fusion.patch` sha256 `BC3C8911…`).
- Portable : r3 installée via `--install` depuis la release (`Programs\Smooth\smooth.exe`, 2 processus, pas de crash) ;
  `powercfg /a` confirme « Mettre en veille prolongée » disponible.
- Clone de travail `smooth/` recréé sur le portable (v0.6.0 + fusion, branche `fusion`, 2 commits) ; pas de Rust/MinGW
  sur le portable (tests et build par GitHub Actions).


## 2026-12-29 14:45 — Mise à jour upstream v0.6.0 → v0.7.0 (veille automatique)
- Diagnostic : v0.7.0 (très grosse version : 40 langues, Start réécrit, Hibernate natif, barres verticales, etc.) ;
  conflits sur fr/it, util.rs, search.rs, menu.rs, app.rs, overlay.rs, home.rs, mod.rs, start.rs.
- Résolution : Hibernate étant **natif en amont**, nos ajouts r3 (util.rs, state.rs, acts.rs, search.rs, menu.rs, 15
  langues) sont abandonnés (fichiers pris côté v0.7.0). Fusion ré-adaptée sur 5 fichiers :
  - `start.rs` : `base_width()`/`joined_width()`, `fused()` (recherche exclue, `start_at != Middle`, place suffisante),
    `rest()` largeur/hauteur fusionnées, `draw()` coupe `home::W` et appelle `home::draw_in(ui, side, false)`.
  - `home.rs` : `pub W`, `draw`→`draw_in(ui, area, scroll)`, `body`→`body_in(ui, area, max)` ; boucles Stash/Todo/
    Lyrics/Notes limitées par `max` (Notes : `note_rows().take(max)`), `fit` dans `draw_in` quand `scroll == false`.
  - `overlay.rs` : `grown_island` + `floating_from` (centre écran `ctx.w/2, ctx.h/2`) ; `place_of` branche Start
    fusionné → `layout::popover` centré ; `refresh` `owner` utilise `grown_island`.
  - `app.rs` : `music_card()` inclut `What::Start` ; `prepare(Start)` met à jour `day`/`now`.
  - `mod.rs` : topics Start = sujets Home (avec SOUND) ; clé Start inclut `st.tab`.
- `-Finalize -Tag v0.7.0` : **776 tests OK**, build local OK (exe GNU 3,96 Mo, 14:38). Base `v0.7.0`, commit fusion
  `8eec200`. Rendus `apercus/v0.7.0-{start,home,search}.png` OK (deux colonnes / une colonne / résultats).
- Outillage : `maj-fusion.ps1` règle `CARGO_TARGET_DIR=E:\smooth-fusion-build\target` quand la jonction existe (sinon
  le test amont `stats::tests::this_process_is_found_with_what_it_uses` échoue à tort : `current_exe()` renvoie le
  chemin C: de la jonction alors que Windows voit E:). Prochaine étape : publier (`-Publish`) → workflow → Release r4
  attendue (`fusion-v0.7.0` ou `-rN`), puis installer sur ce PC.
- Publication : workflow run `52532684475` **succès** (29/12 13:44 UTC) → Release **`fusion-v0.7.0`** (latest) avec
  `smooth.exe` (3,81 Mo, sha256 `E29551518650…`, ProductVersion 0.7.0) et `fusion.patch` (sha `F851160105BE…`).
- Copie installée de ce PC mise à jour via `--install` depuis la Release r0.7.0 (exe 3,81 Mo, 14:44:45, même sha,
  processus 4772 + 14940 depuis 14:44:48). Au premier lancement : fenêtre « nouveautés 0.7.0 » (fermée). Essai réel :
  touche Windows → panneau fusionné **centré** (bords ~408..1508 sur 1920), deux colonnes, nouveaux éléments v0.7 OK
  (icônes Épinglées, carte musique avec points de lecteurs, onglets, notifications groupées). Config inchangée
  (`updates = false`, `floating_panels = true`, `start_at` par défaut = Pill).


## 2026-12-29 17:25 — Mise à jour upstream v0.7.0 → v0.7.1 (veille automatique)
- v0.7.1 = petite version corrective (notifications affichées tout de suite dans la pilule, clic sur notification
  Discord/Electron vers la bonne conversation). Aucun de nos 5 fichiers touché en amont → rebase propre, aucun conflit.
- `-Apply` : base `v0.7.1`, commit fusion `e016ca0`, `fusion.patch` inchangé (mêmes hunks), **777 tests OK**, build local
  OK (3,96 Mo, 17:23). Rendus `start` (deux colonnes), `home` (identique v0.7.0), `search` OK.
- Publication à suivre (`-Publish`) → Release attendue `fusion-v0.7.1`, puis `--install` sur ce PC.
- Publication : workflow run `52563035266` **succès** (29/12 16:31 UTC) → Release **`fusion-v0.7.1`** (latest) avec
  `smooth.exe` (3,81 Mo, sha256 `FE06E72A9868…`, ProductVersion 0.7.1). Copie installée de ce PC mise à jour via
  `--install` (même sha, 17:31:29) ; 2 processus actifs (6520 + 11060 depuis 17:31:32). Le portable peut reprendre le
  même lien de téléchargement.


## 2027-01-01 22:30 — Mise à jour upstream v0.7.1 → v0.7.2 (veille automatique)
- v0.7.2 = 160+ correctifs (fenêtres/barre, Start/recherche, son/écran, pilule/presse-papiers, langues) ; touche nos 5
  fichiers, conflits sur `overlay.rs` et `home.rs` uniquement.
- Résolution :
  - `overlay.rs` : branche amont `What::Home if floating_panels && !edge.upright() => layout::popover_middle(...)`
    conservée, notre branche Start fusionné centré conservée aussi ; conflit de tests résolu en gardant le nouveau test
    amont `centered_start_resize_keeps_its_top_center_anchored` + nos 2 tests. `popover_anchor` amont repris tel quel.
  - `home.rs` : v0.7.2 sort les boutons « Tout afficher / Tout effacer » du Stash de la liste défilante (dessinés dans
    `draw_in`, `list.cut_bottom(28)` + 6 supprimés avant). En mode fusion (`scroll == false`) : `fit = (list.h / row_height).floor()`
    sans `extra`. `body_in` (take(max)) conservé.
  - `app.rs`, `mod.rs`, `start.rs` : fusion automatique propre.
- Rebase → commit `b18cf0d` sur v0.7.2 (`ab01cff`) ; `-Finalize` : patch régénéré (base `v0.7.2`).
- Tests locaux : **914 OK** avec `--skip what_got_stuck_on_its_way_is_put_in_place` ; ce test DirectComposition
  (`surface::tests::what_got_stuck_on_its_way_is_put_in_place`, nouveau en 0.7.2) échoue dans la session locale
  (animations composites non traitées ici, sans rapport avec la fusion) — à confirmer dans GitHub Actions.
- Build local OK (4,04 Mo, 22:30) ; rendus `start`/`home`/`search` OK. Publication à suivre (`-Publish`) → Release
  attendue `fusion-v0.7.2`.
- Publication : workflow run `53202647285` **succès** (01/01 21:38 UTC ; les tests GitHub Actions passent, y compris
  `what_got_stuck_on_its_way_is_put_in_place` → l'échec local était bien lié à la session) → Release **`fusion-v0.7.2`**
  (latest) avec `smooth.exe` (3,88 Mo, sha256 `4B94B92E3A9E…`, ProductVersion 0.7.2). Copie installée de ce PC mise à
  jour via `--install` (même sha, 22:40:34) ; 2 processus actifs (4628 + 9508 depuis 22:40:37). Portable : même lien.
