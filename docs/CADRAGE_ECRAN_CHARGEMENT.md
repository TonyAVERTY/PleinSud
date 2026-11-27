Statut : validé (2026-11-27), titre affiché : PLEIN SUD

# Cadrage — Écran de chargement et image de démarrage

Chantier distinct de la refonte graphique (branche `feat/refonte-graphique-2`). Le gameplay ne change pas.

## 1. Objectif
Au lancement, plus de logo « Godot » ni de gel : une image de démarrage du jeu, puis un écran de chargement dans l'univers de Rennes la nuit, qui affiche une vraie progression et ne disparaît qu'une fois le jeu prêt à tourner sans à-coup.

## 2. État des lieux (mesuré le 2026-11-27, machine de test, mode headless)
- `project.godot` ne définit aucun `application/boot_splash/*` : Godot affiche son logo par défaut.
- Scène de départ : `menu.tscn`. Son `_ready` construit tout le décor (`world.build()`) pour le fond animé, en une seule fois.
- Chargement des 19 modèles de personnages (`assets/characters/*.glb`, ~98 Mo) : **~2 s**, aujourd'hui faits au fil de `world.build()` sur le fil principal.
- Construction du décor une fois les modèles en mémoire : **~0,75 s** (procédurale, 5 quartiers + fusion des décors).
- Non mesurable en headless : compilation des shaders au premier affichage (rendu Compatibility, pas d'ubershader) — c'est la cause probable des saccades quand on découvre un quartier ou un PNJ.
- Menu → partie : `main.tscn` reconstruit un deuxième décor complet (~0,75 s de gel + mise en place de l'interface).

## 3. Périmètre
| Priorité | Contenu |
|---|---|
| Must | Image de démarrage (`boot_splash`) au style du jeu, qui remplace le logo Godot, même fond que l'écran de chargement pour un passage sans saut |
| Must | Nouvelle scène de départ `chargement.tscn` : écran 2D léger affiché dès la première image |
| Must | Chargement des modèles et textures en arrière-plan (`ResourceLoader.load_threaded_request`), gardés en mémoire pour que le décor les retrouve sans relecture |
| Must | Construction du décor étalée sur plusieurs images (par étapes : rue, studio, chaque quartier, PNJ, fusion), barre qui avance à chaque étape réelle |
| Must | Préchauffage : quelques images rendues derrière l'écran, caméra promenée dans chaque quartier et devant les PNJ, pour compiler les shaders avant de rendre la main |
| Must | Le même écran couvre le passage menu → partie (Charger / Nouvelle partie) |
| Should | Habillage : nuit, pluie qui tombe, halo de lampadaire au sodium ; la progression prend la forme de la ligne a du métro (Gares → Charles-de-Gaulle → République → Sainte-Anne), les stations s'allument au fil du chargement ; une courte phrase d'ambiance sans spoiler sous la ligne |
| Should | Fondu de sortie vers le menu ou la partie |
| Could | Mode de test `--autotest=chargement` qui vérifie la séquence (étapes, sortie, aucune erreur) |
| Won't | Chargement des quartiers à la demande, refonte des menus, changement du titre du jeu, vidéo d'intro, musique dédiée |

## 4. Hors périmètre
- Optimisation de la construction elle-même (`world.gd`/`rennes.gd` ne sont touchés que pour pouvoir construire par étapes, pour limiter les conflits avec la refonte graphique en cours).
- Mesure sur la GTX 1050 : je n'ai pas cette carte, je mesure sur la machine de test et je l'indique.

## 5. Livraison
- `scenes/chargement.tscn`, `scripts/chargement.gd`, image `assets/ui/demarrage.png` (+ sa source de génération).
- `project.godot` : scène de départ et `boot_splash`.
- Petites retouches : `world.gd` (construction par étapes, l'ancien `build()` reste identique pour les tests), `menu.gd` et `main.gd` (reprendre un décor déjà construit s'il existe, passer par l'écran de chargement pour lancer la partie).
- `docs/JOURNAL.md` mis à jour, branche `feat/ecran-chargement` partie de `main`.

## 6. Critères d'acceptation
1. Lancement normal : plus aucun logo Godot ; l'image du jeu apparaît puis l'écran de chargement prend le relais sans écran noir ni saut.
2. La barre avance par étapes réelles (modèles, décor, préchauffage) et l'écran reste animé (pluie) pendant le chargement, sans figer plus de ~0,3 s d'affilée.
3. Arrivée sur le menu puis dans la partie sans gel visible au premier mouvement de caméra.
4. Les tests existants (`runfull.sh`, 35 modes + menu1, persist, clicks) restent verts.
5. Lancement direct `scenes/main.tscn` (tests) inchangé.

## 7. Risques
- Conflits de fusion avec `feat/refonte-graphique-2` sur `world.gd` (retouche limitée à `build()`).
- Le préchauffage ne compile que ce qui est vu : un objet jamais montré pendant le chargement peut encore provoquer une petite saccade.
- Le lancement global sera un peu plus long (le préchauffage ajoute 1 à 2 s), en échange de l'absence de gel en jeu.

## 8. Questions
- Titre affiché sur l'écran et l'image de démarrage : « PLEIN SUD » (réponse de Tony : le jeu s'appelle Plein Sud).
