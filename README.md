# Smooth Fusion — Démarrer + Home dans un seul panneau

Version modifiée de [Smooth](https://github.com/fursonek/smooth) (shell Windows 11 en Rust, GPL-3.0) :
le **bouton Démarrer** de la barre (la grille ⊞) ou la **touche Windows** ouvre **un seul panneau centré**, avec le
menu Démarrer à gauche et le panneau Home à droite (bonjour, musique, minuteur, réserve, à faire, notifications,
calendrier, agenda). La pilule Home (« Bonjour » / musique) et le bloc date/heure gardent leur comportement d'origine :
ils ouvrent Home seule. Le reste de Smooth est inchangé.

## ⬇️ Télécharger

### **[Télécharger smooth.exe (dernière version)](../../releases/latest/download/smooth.exe)**

Le fichier s'appelle toujours `smooth.exe` : un clic et c'est téléchargé (ce lien pointe toujours sur la dernière
version). Toutes les versions sont dans **[Releases](../../releases/latest)**.

Aperçu : [panneau fusionné](apercus/v0.7.0-start.png) · [Home seule](apercus/v0.7.0-home.png) · [recherche](apercus/v0.7.0-search.png)

## Installer / lancer

1. Fermer Smooth s'il tourne : `smooth.exe --quit` (ou clic droit sur la barre → Quitter).
2. Lancer `smooth.exe` : mode complet, il remplace la barre des tâches Windows et prend la touche Windows.
   - Pour tester sans rien remplacer : `smooth.exe --try`.
   - En cas de pépin, la barre des tâches Windows revient toute seule ; sinon `smooth.exe --restore`.
3. Dans Smooth : *Settings → About* → couper les mises à jour automatiques (sinon une version officielle
   écraserait celle-ci).

Fonctionne avec la config par défaut (panneaux flottants désactivés, comme sur un PC portable neuf) : le panneau
fusionné flotte et reste centré. Si l'interface n'est pas centrée chez toi, télécharge la dernière version.

## Mises à jour

Quand l'auteur de Smooth sort une nouvelle version, la fusion est adaptée, testée puis publiée ici automatiquement.
Le dépôt se met à jour à chaque fois : `fusion.patch` et `upstream-base.txt` sont modifiés → GitHub Actions compile la
version fusionnée, lance les tests et crée une nouvelle Release avec `smooth.exe` (et `fusion.patch`).

- `fusion.patch` : notre modification, à appliquer sur Smooth au tag indiqué dans `upstream-base.txt` (GPL-3.0, voir `LICENSE`).
- `PLAN_fusion_smooth.md` : description de la fusion · `AGENTS.md` et `memory/` : notes de maintenance.
- `tools/maj-fusion.ps1` : outil local de diagnostic / rebase / tests / build / publication.
- `.opencode/commands/maj-fusion.md` : commande OpenCode `/maj-fusion`.

## Reprendre le projet avec OpenCode

Clone le dépôt et ouvre OpenCode dedans : `AGENTS.md` (procédure complète) et `memory/INDEX.md` (mémoire du projet)
servent de point de départ à l'agent. La section « Reprendre sur une autre machine » d'`AGENTS.md` explique comment
recréer le clone de travail `smooth/` et relancer la maintenance (mise à jour upstream, tests, publication).
