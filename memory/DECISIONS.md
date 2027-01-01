# Décisions (append-only)

## 2026-12-26 — Branche `fusion` + `fusion.patch` généré
La modification vit comme commit sur la branche `fusion` (dans le clone `smooth/`) par-dessus le tag noté dans
`upstream-base.txt`. `fusion.patch` est régénéré par `git diff <base>..fusion` : identique au patch d'origine.
Avantage : rebaser sur les futures versions devient mécanique.

## 2026-12-26 — Compilation sans admin : Rust GNU + MinGW portable
Pas de Visual Studio Build Tools ni de droits admin sur le PC. rustup installé dans le profil utilisateur avec l'hôte
`x86_64-pc-windows-gnu` (Rust 1.101.0), et MinGW portable winlibs extrait dans `%TEMP%\opencode\mingw\mingw64\bin`
pour `dlltool.exe` et `windres.exe`. `winresource` échoue (warning `no icon`) mais Smooth fonctionne : DPI géré au
démarrage. On garde cette méthode tant que Kam n'installe pas VS Build Tools.

## 2026-12-26 — Workflow de mise à jour upstream
`tools/maj-fusion.ps1` fait le mécanique (fetch, rapport changelog/impact, simulation merge-tree, rebase, patch,
tests, build) ; l'IA fait le sémantique (comprendre le changement, vérifier que la fusion garde son sens, résoudre les
conflits, tester). Procédure détaillée dans `AGENTS.md`. Script validé en simulation dans `%TEMP%\opencode\sim`
(v0.6.1 propre, v0.6.2 en conflit puis résolu + finalize).

## 2026-12-26 — Veille automatique quotidienne
Automatisation OpenCode « Veille version Smooth (fusion) » (id `aut_2b2cea71d001W4Dpj1ZUDp7CD6`) : d'abord prévue
en cron quotidien 18:00 Europe/Paris, passée le 26/12/2026 à `every 1 hour` (tourne seulement quand le PC et OpenCode
sont allumés ; rattrape donc un allumage après 18 h en moins d'une heure). Code sans modèle qui
interroge `https://api.github.com/repos/fursonek/smooth/releases/latest`, compare au dernier tag vu (état initial
`v0.5.0`) et n'envoie un message à la session que lorsqu'un tag plus récent sort. Aucun bruit les jours sans release,
aucun coût de modèle pour la vérification.

## 2026-12-26 — Fusion réservée au menu Démarrer, panneau centré
Retour de Kam après essai : la fusion ne doit s'appliquer qu'au menu Démarrer ; l'île Home (« Good afternoon » /
musique / date) doit refaire comme de base, et le panneau fusionné doit s'ouvrir centré.
- `views/bar.rs` remis à l'identique de la v0.5.0 (les 4 `What::Home` → `What::Start` sont annulés) : la pilule et le
  bloc date/heure rouvrent Home seule ; seul le bouton Démarrer (grille ⊞) ouvre Start.
- `overlay.rs` : `floating_from()` remplace l'ancre par le milieu de l'écran quand `What::Start` est fusionné
  (`views::start::fused`), sinon ancre d'origine. La recherche garde l'ancre du bouton Démarrer.
- `app.rs` : le cas de base « Start ancré aux apps quand floating panels » est conservé.
- Les raccourcis épinglés de Start restent ceux de la barre des tâches de base (`start_pins`/`taskbar_pins`) :
  rien changé, c'était déjà le cas.

## 2026-12-26 21:35 — Mise à jour upstream v0.6.0 appliquée
- Rebase propre de la branche `fusion` sur `v0.6.0` ; une seule adaptation : notre test `fused_start_opens_centered`
  utilise `language: "en"` au lieu de `polish: false` (nouveau champ `SystemLook` en 0.6.0). La logique de fusion
  (Start seul fusionné + centré via `views::start::fused` et `overlay::floating_from`, Home inchangé) reste valable.
- MinGW déplacé dans `tools\mingw\mingw64\bin` (extraction de `mingw64/bin/*` seulement) ; pilotes gcc déplacés dans
  `bin-disabled` pour forcer le linkage rust-lld + CRT intégré (pas de place pour le reste de la toolchain).
- `smooth\target` déplacé sur E: via jonction (`E:\smooth-fusion-build\target`) car C: n'a presque plus d'espace
  (C: était à 2,6 Go libres, les builds debug échouaient en « Espace insuffisant »).

## 2026-12-27 — Dépôt GitHub public `justbbcr/smooth-fusion` + release automatique
- Le dossier `smooth-fusion/` devient le dépôt git public (branche `main`) ; le clone upstream `smooth/` reste ignoré.
- La compilation/publication est déléguée à GitHub Actions (`fusion-release.yml`) : déclenché par les changements de
  `fusion.patch`/`upstream-base.txt` sur `main`, il clone upstream au tag de base, applique le patch, teste, compile
  (MSVC, donc icône + manifeste) et crée la Release avec `smooth.exe` + `fusion.patch`. Lien permanent :
  `https://github.com/justbbcr/smooth-fusion/releases/latest/download/smooth.exe`.
- On ne réécrit jamais une release : si le tag `fusion-v<version>` existe déjà, le workflow crée `fusion-v<version>-r<run>`.
- `tools\maj-fusion.ps1 -Publish` fait le commit + push local ; pas de force push, l'historique de `main` ne fait
  qu'avancer (les réécritures de la branche `fusion` restent locales dans le clone `smooth/`).

## 2026-12-27 13:40 — Centrage garanti même sans panneaux flottants ; une seule release
- Cause du décalage sur le portable : config neuve → `floating_panels = false` (défaut) → le panneau fusionné
  grandissait depuis la pilule au lieu de flotter centré. Pas de release « laptop » séparée : le code gère les deux cas.
- `overlay::grown_island` (None pour Start fusionné) + branche `layout::popover` centrée dans `rect_of` quel que soit
  `floating_panels`. Home seule et recherche restent comme d'origine.
- `.opencode/commands/maj-fusion.md` est versionné dans le dépôt public pour retrouver `/maj-fusion` après un clone ;
  `AGENTS.md` contient la procédure « Reprendre sur une autre machine avec OpenCode » (recréer `smooth/` depuis
  `fusion.patch` + `upstream-base.txt`).


## 2026-12-29 — Mise à jour v0.7.0 : Hibernate natif, fusion adaptée aux tailles/positions de Start
- Hibernate est fourni par l'amont depuis v0.7.0 : on retire nos ajouts r3 au lieu de les maintenir en double.
- Start v0.7 a des tailles (Small/Normal/Large) et des positions (Pill/Button/Middle) : la fusion prend la largeur de
  Start (selon la taille) + `home::W`, et reste centrée au-dessus de la barre (`layout::popover`) quel que soit
  `floating_panels`. Choisir `start_at = Middle` désactive la fusion (Start amont seul, centré) pour ne pas perturber
  le placement natif ; une recherche garde Start seul comme avant.
- Sur ce PC (jonction `smooth\target` → E:), forcer `CARGO_TARGET_DIR` vers le chemin réel E: pour que le test amont
  `stats::tests::this_process_is_found_with_what_it_uses` passe (sinon faux échec lié à `current_exe()`).


## 2026-12-29 — v0.7.1 : mise à jour de routine
- Version corrective sans impact sur la fusion (aucun fichier commun) : simple rebase, aucun changement de conception.


## 2027-01-01 — v0.7.2 : Home flottant centré par l'amont, Stash hors liste défilante
- On conserve la nouvelle logique amont `popover_middle` pour Home flottant ; notre branche Start fusionné centré reste
  prioritaire pour Start. Les tests amont et les nôtres cohabitent.
- Les boutons du Stash étant désormais dessinés par `draw_in` (hors zone qui défile), le mode fusion sans défilement
  calcule simplement le nombre de lignes qui tiennent dans `list.h`.
