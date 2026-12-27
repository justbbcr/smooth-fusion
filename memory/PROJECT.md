# Projet — Fusion Smooth (Démarrer + Home)

## But (précisé par Kam le 26/12/2026)
Sur Smooth 0.5.0 (shell Windows 11 en Rust, GPL-3.0, https://github.com/fursonek/smooth), réunir en **un seul panneau**
ce qui était séparé :
- à gauche : le menu Démarrer (recherche, Pinned, Recent, All apps, compte) ;
- à droite : le panneau Home (salutation, heure, musique, minuteur, Stash / To do / Notifications, calendrier, agenda).

**Seul le menu Démarrer porte la fusion** : un clic sur le bouton Démarrer (la grille ⊞ de la barre) ou la touche
Windows ouvre le panneau fusionné, **centré horizontalement à l'écran** ; un second clic le ferme. L'île Home
(pilule « Good afternoon » / musique, et le bloc date/heure) garde son comportement de base : elle ouvre Home seule.
Quand on tape une recherche, seuls les résultats s'affichent (pas de colonne Home). Les raccourcis épinglés dans
Démarrer restent ceux de la barre des tâches de base. La barre elle-même ne change pas.

## Fichiers modifiés (branche `fusion` dans `smooth/`)
1. `crates/shell/src/views/home.rs` : `W` public ; `draw_in(ui, area, scroll)` ; `body_in(ui, area, max)`.
2. `crates/shell/src/views/start.rs` : `WIDTH = 640` (pub), `BOTH = WIDTH + home::W`, `fused(st, ctx)` ; `size`
   élargit à `BOTH` si `fused` ; `draw` coupe `home::W` à droite et dessine Home sans recherche.
3. `crates/shell/src/views/mod.rs` : `What::Start` s'abonne à tous les sujets de Home ; clé inclut `st.tab`.
4. `crates/shell/src/app.rs` : rafraîchissement chaque seconde pour `Home | Start` ; `prepare(What::Start)` met à jour
   `st.day`/`st.now` (l'ancrage Start → Apps de base est conservé).
5. `crates/shell/src/overlay.rs` : `floating_from()` centre horizontalement le panneau Start fusionné sur l'écran ;
   `grown_island()` fait flotter Start fusionné même quand `floating_panels = false` (config neuve / portable), et
   `rect_of` passe alors par `layout::popover` centré. Home seule et la recherche gardent leur ancre d'origine.
6. `crates/shell/src/views/bar.rs` : **non modifié** (la 1re version le changeait, c'est annulé) : la pilule et le
   bloc date/heure ouvrent Home seule ; le bouton Démarrer ouvrait déjà `What::Start`.
7. **Veille prolongée** (ajout du 27/12/2026) : `crates/platform/src/util.rs` (`session::hibernate()` →
   `SetSuspendState(true, false, false)`, même schéma que `sleep`) ; `crates/shell/src/state.rs` (`Session::Hibernate`) ;
   `crates/shell/src/acts.rs` ; `crates/shell/src/views/menu.rs` (entrée « Veille prolongée » dans le menu Power,
   icône `g::NIGHT`) ; `crates/shell/src/search.rs` (commande « Hibernate ») ; `crates/core/src/lang/*.txt` (clé
   `Hibernate = …` dans les 15 langues, « Veille prolongée » en français ; le test `catalogs_are_whole` exige la même
   clé partout).

`fusion.patch` = `git diff <upstream-base>..fusion` (base à jour : `v0.6.0` depuis le 26/12/2026 21:35 ; l'interface
est traduite automatiquement en français par Smooth 0.6.0, sans rien changer à la fusion).

## Dépôt public et Releases (depuis le 27/12/2026)
- Dépôt : https://github.com/justbbcr/smooth-fusion (public, branche `main`, ce dossier est le dépôt git ; `smooth/`,
  `tools/mingw/`, `tools/gh/`, `updates/`, `.opencode/` ignorés).
- Release auto : `.github/workflows/fusion-release.yml` — sur changement de `fusion.patch` ou `upstream-base.txt` sur
  `main` (ou lancement manuel), GitHub Actions (windows-latest, MSVC) clone `fursonek/smooth` au tag de
  `upstream-base.txt`, applique `fusion.patch`, teste, compile et publie une Release `fusion-v<version>` avec
  `smooth.exe` et `fusion.patch`. Téléchargement direct permanent :
  https://github.com/justbbcr/smooth-fusion/releases/latest/download/smooth.exe
- Publication locale : `tools\maj-fusion.ps1 -Publish` (ou `-Finalize … -Publish` / `-Apply -Publish`) commit et pousse
  `main` ; `gh` portable dans `tools\gh\bin\gh.exe` (compte `justbbcr`).

## Suivi des mises à jour upstream
- `upstream-base.txt` : tag de base courant.
- `tools/maj-fusion.ps1` : diagnostic / `-Apply` / `-Finalize` (fetch, rapport, rebase, patch, tests, build).
- `updates/` : rapports `vX-rapport.md` et logs de build.
- Automatisation OpenCode quotidienne « Veille version Smooth (fusion) » : vérifie `releases/latest` sur GitHub et
  envoie un message à la session quand un nouveau tag apparaît (voir `DECISIONS.md`).
- Commande OpenCode `/maj-fusion` (`.opencode/commands/maj-fusion.md` à la racine du dossier de travail).
