# Plan : fusionner Démarrer et le panneau central de Smooth

## But (pour l'IA qui reprend)
Projet : https://github.com/fursonek/smooth (Rust, Windows 11, GPL-3.0), base = tag `v0.6.0`.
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
   - `WIDTH = 640` (pub), `BOTH = WIDTH + home::W`.
   - `fused(st, ctx)` : vrai sans recherche et si l'écran a la place pour `BOTH`.
   - `size` : largeur `BOTH` si `fused`, hauteur = la plus grande des deux colonnes.
   - `draw` : sans recherche et si la place suffit, couper `home::W` à droite et y dessiner Home.
   - Pendant une recherche : résultats comme avant, sans la colonne Home.
3. `views/mod.rs` : `What::Start` s'abonne aussi aux sujets de Home ; sa clé inclut `st.tab`.
4. `app.rs`
   - Rafraîchissement chaque seconde pour `Home | Start`.
   - `prepare(What::Start)` met aussi à jour `st.day` et `st.now`.
   - (Le cas « Start ancré aux apps quand floating panels » est conservé, comme de base, pour que la recherche
     ouverte par la touche Windows s'ancre sur le bouton Démarrer.)
5. `overlay.rs`
   - `floating_from(st, ctx, what, from)` : pour `What::Start` quand `fused`, l'ancre devient le milieu de l'écran
     (`layout::popover` centre alors le panneau sur l'écran) ; tout le reste garde son ancre d'origine.
   - `grown_island(st, ctx, what)` : pour `What::Start` quand `fused`, renvoie `None` → le panneau flotte centré même
     avec `floating_panels = false` (valeur par défaut d'une config neuve, cas du portable). `rect_of` utilise
     `layout::popover` centré pour Start fusionné quel que soit le réglage. Recherche et Home seule : comportement de base.
6. `views/bar.rs` : **non modifié par la fusion** (identique à l'amont) : la pilule, la musique et le bloc date/heure ouvrent
   toujours Home seule ; seul le bouton Démarrer (grille ⊞, déjà `Act::Toggle(What::Start)` de base) ouvre Start,
   donc désormais le panneau fusionné. Le glisser d'un fichier sur le bloc ouvre toujours Home seul.

## Compiler et essayer (PC Windows de Kam)
Le clone `smooth/` existe déjà ici (branche `fusion`, outillage dans `AGENTS.md`) :

    powershell -NoProfile -ExecutionPolicy Bypass -File tools\maj-fusion.ps1 -Finalize -Tag v0.6.0
    smooth\target\release\smooth.exe --try

Sinon, sur une autre machine : Rust + Visual Studio Build Tools avec C++, puis

    git clone https://github.com/fursonek/smooth
    cd smooth
    git checkout v0.6.0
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
