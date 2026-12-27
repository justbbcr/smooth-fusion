---
description: Met à jour la fusion Smooth sur la dernière version du dépôt distant (analyse, adaptation, tests, build)
---

Le dépôt distant de Smooth a peut-être une nouvelle version. Applique la procédure « Mise à jour du dépôt distant » décrite dans `smooth-fusion/AGENTS.md` (dossier `C:\Users\kamiz\Documents\random pc\smooth-fusion`) :

1. Lis `smooth-fusion/AGENTS.md` et, si besoin, `smooth-fusion/memory/INDEX.md` et `ETAT.md`.
2. Lance le diagnostic : `powershell -NoProfile -ExecutionPolicy Bypass -File smooth-fusion\tools\maj-fusion.ps1`.
3. S'il n'y a rien de neuf (`NO_UPDATE`), dis-le simplement à Kam et arrête-toi.
4. Sinon lis le rapport `smooth-fusion\updates\vX-rapport.md`, analyse ce qui a changé en amont et l'impact sur notre fusion (Démarrer + Home dans un seul panneau), applique le rebase (`-Apply`), adapte le code si nécessaire (conflits ou sens de la fusion), relance tests + build, vérifie les rendus (`--render start` et `--render search`), puis mets à jour `PLAN_fusion_smooth.md` et `memory/` (ETAT, JOURNAL).
5. Réponds à Kam en français simple : ce qui a changé en amont, ce que tu as adapté, résultat des tests/build, limites éventuelles.

Ne fais jamais de `git push`. $ARGUMENTS
