# Plan : fusionner Démarrer et le panneau central de Smooth

## But (pour l'IA qui reprend)
Projet : https://github.com/fursonek/smooth (Rust, Windows 11, GPL-3.0), base = tag `v0.7.2`.
Demande de Kam (précisée le 26/12/2026) : **seul le menu Démarrer porte la fusion**. Un clic sur le bouton
Démarrer (la grille ⊞ de la barre) ou la touche Windows ouvre UN SEUL grand panneau **centré à l'écran** :
à gauche le menu Démarrer (recherche, Pinned, Recent, All apps), à droite le panneau Home
(salutation, heure, timer, Stash / To do / Notifications, calendrier).
L'île Home (pilule « Good afternoon » / musique, et le bloc date/heure) garde son comportement de base : elle
ouvre Home seule. Les raccourcis épinglés dans Démarrer restent ceux de la barre des tâches de base. La barre
elle-même ne change pas. Répondre à Kam en français, avec des mots simples.

## État
- [x] Modification écrite : `fusion.patch` (5 fichiers : app.rs, overlay.rs, home.rs, mod.rs, start.rs).
- [x] `cargo check -p smooth-shell` pour x86_64-pc-windows-gnu : OK, sans erreur.
- [x] Compilation complète du .exe et tests (`cargo test`) sur Windows (26/12/2026 : 172 tests OK, exe 2,66 Mo).
- [x] Rendu hors écran : `--render start` (deux colonnes), `--render home` (une colonne, comme de base),
      `--render search` (résultats seuls).
- [x] Test unitaire `overlay::tests::fused_start_opens_centered` : panneau fusionné centré, Home seul ancré sur
      sa pilule, recherche ancrée sur le bouton Démarrer.
- [x] Essai réel `--try` de la 1re version (clic sur la pilule → panneau fusionné, second clic → fermeture).
- [x] Essai réel version 2 en mode complet (26/12, v0.5.0) : touche Windows → panneau fusionné centré ; taper « no »
      → résultats seuls ; effacer → deux colonnes ; touche Windows → fermeture.
- [x] **Mise à jour upstream v0.5.0 → v0.6.0 appliquée le 26/12/2026 vers 21:35** (veille automatique) : rebase propre,
      seule adaptation = champ `language: "en"` dans notre test `fused_start_opens_centered` (l'ancien champ `polish`
      a disparu). 274 tests OK, exe 3,16 Mo. Essai réel v0.6.0 en mode complet OK : interface en français
      automatiquement, touche Windows → panneau fusionné centré, « no » → résultats seuls, effacer → deux colonnes,
      touche Windows → fermeture.
- [x] **Mise à jour upstream v0.6.0 → v0.7.0 appliquée le 29/12/2026** : rebase avec conflits résolus. Hibernate est
      devenu natif en amont (nos ajouts r3 sont retirés) ; Start a été réécrit (tailles, dossiers, liste A–Z, positions
      d'ouverture) → fusion ré-adaptée : largeur = taille de Start + Home, `fused()` faux si `start_at = Middle`,
      panneau flottant centré quel que soit `floating_panels`. 776 tests OK, build local OK (3,96 Mo), rendus v0.7.0 OK.
- [x] **Mise à jour upstream v0.7.0 → v0.7.1 appliquée le 29/12/2026** : rebase propre, aucun fichier de la fusion touché
      en amont (correctifs notifications/Electron seulement). 777 tests OK, build local OK, rendus OK.
- [x] **Mise à jour upstream v0.7.1 → v0.7.2 appliquée le 01/01/2027** (160+ correctifs, touche nos 5 fichiers) : conflits
      résolus sur `overlay.rs` (on garde `popover_middle` amont pour Home flottant + notre branche Start fusionné centré ;
      tests amont + nos tests) et `home.rs` (les boutons Stash sont désormais dessinés par `draw_in` hors liste →
      `fit = list.h / row_height` sans `extra`). 914 tests locaux OK (hors 1 test DirectComposition sensible à la session),
      build local OK (4,04 Mo), rendus OK.

## Suivi des mises à jour upstream
Voir `AGENTS.md` (procédure complète) et `memory/INDEX.md`. En bref :
`tools/maj-fusion.ps1` (diagnostic), `-Apply` (rebase + patch + tests + build), `-Finalize` (après résolution d'un
conflit). Branche `fusion` dans `smooth/`, base dans `upstream-base.txt`. Commande OpenCode `/maj-fusion` et veille
automatique quotidienne.

## Changements (dossier crates/shell/src)
1. `views/home.rs`
   - `W` devient `pub`.
   - `draw` appelle `draw_in(ui, area, true)` ; `draw_in(ui, area, false)` sert à la colonne de droite.
   - `body` appelle `body_in(ui, area, max)`. Avec `scroll == false`, on dessine seulement les
     lignes qui tiennent, car un panneau n'a qu'une seule zone qui défile (la liste d'apps).
2. `views/start.rs`
   - `base_width()` = `2*PAD + colonnes*COLUMN` selon la taille choisie (Small/Normal/Large) ; `joined_width()` = largeur Start + `home::W`.
   - `fused(st, ctx)` : vrai sans recherche, si `start_at != Middle` et si `joined_width() <= ctx.w - 24`.
   - `rest` : si `fused`, largeur = `joined_width()`, hauteur = max(hauteur Start, `home::size().1`).
   - `draw` : si `fused`, couper `home::W` à droite et y dessiner Home (`draw_in(..., false)`) ; le reste (pins, dossiers, liste A–Z, footer) suit Start v0.7.
   - Pendant une recherche ou en `StartAt::Middle` : Start seul, comportement amont.
3. `views/mod.rs` : `What::Start` s'abonne aussi aux sujets de Home ; sa clé inclut `st.tab`.
4. `app.rs`
   - `music_card()` inclut `What::Start` (la carte musique du panneau fusionné se rafraîchit chaque seconde).
   - `prepare(What::Start)` met aussi à jour `st.day` et `st.now`.
5. `overlay.rs`
   - `floating_from(st, ctx, what, from)` : pour `What::Start` quand `fused`, ancre au centre de l'écran.
   - `grown_island(st, ctx, what)` : `None` pour Start fusionné → flotte centré même sans panneaux flottants ; utilisé dans `refresh` (`owner`).
   - `place_of` : branche `What::Start` fusionné → `layout::popover` centré ; le reste garde la logique amont (`floats`, `centred`, `StartFolder`…).
6. `views/bar.rs` : **non modifié par la fusion** (identique à l'amont) : la pilule, la musique et le bloc date/heure ouvrent
   toujours Home seule ; seul le bouton Démarrer (grille ⊞, déjà `Act::Toggle(What::Start)` de base) ouvre Start,
   donc désormais le panneau fusionné. Le glisser d'un fichier sur le bloc ouvre toujours Home seul.
7. Depuis v0.7.0, « Veille prolongée » (Hibernate) est natif en amont : nos ajouts r3 (util.rs, state.rs, acts.rs,
   search.rs, menu.rs, 15 langues) ne font plus partie du patch.

## Compiler et essayer (PC Windows de Kam)
Le clone `smooth/` existe déjà ici (branche `fusion`, outillage dans `AGENTS.md`) :

    powershell -NoProfile -ExecutionPolicy Bypass -File tools\maj-fusion.ps1 -Finalize -Tag v0.7.0
    smooth\target\release\smooth.exe --try

Sinon, sur une autre machine : Rust + Visual Studio Build Tools avec C++, puis

    git clone https://github.com/fursonek/smooth
    cd smooth
    git checkout v0.7.0
    git apply chemin\vers\fusion.patch
    cargo test --workspace --locked
    cargo build --release --locked -p smooth-shell
    smooth --quit            (l'ancienne copie)
    target\release\smooth.exe --try

Si `smooth` n'est pas reconnu, quitter Smooth avec le chemin complet de l'ancien `smooth.exe`.

## À tester
- Bouton Démarrer (grille ⊞) : panneau fusionné (deux colonnes) centré à l'écran ; second clic : fermeture.
- Pilule « Good afternoon » / musique : Home seule, comme de base, à sa place habituelle.
- Touche Windows, puis taper : les résultats s'affichent ; effacer : les deux colonnes reviennent.
- Ajouter une tâche (To do), un événement, changer d'onglet, changer de mois.
- Timer en cours : il avance chaque seconde.
- Petit écran (moins de 1120 points de large) : Démarrer seul s'affiche, comme avant.
- Écran peu haut : vérifier que le calendrier n'est pas coupé.

## Attention
- Couper la recherche de mises à jour (Settings > About), sinon une mise à jour officielle
  remplace la version modifiée.
- Defender a déjà bloqué la 0.5.0 officielle ; il peut aussi bloquer une version compilée soi-même.
  Ne pas désactiver Defender.
