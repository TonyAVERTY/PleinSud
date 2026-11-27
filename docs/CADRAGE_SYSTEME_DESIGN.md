Statut : validé (2026-11-27, « Validé, vas-y »)

# Cadrage : application du système de design « Plein Sud » (Sodium v0.2)

Source : `Plein Sud — Système de design.zip` fourni par Tony le 2026-11-27. Il contient la planche de style, les maquettes HUD, Menus et Téléphone, ainsi que les jetons Godot `plein_sud_tokens.gd`. La direction retenue est 1a « Sodium ». Le style « Courrier » (1c) est réservé aux documents dans le jeu, et « Ligne » (1b) n'est pas retenu.
Branche `feat/systeme-design`, partie de `feat/ecran-chargement` (la maquette redessine aussi l'écran de chargement et l'image de démarrage).

## 1. Objectif
Que toute l'interface du jeu suive une seule charte, celle de la maquette : couleurs, polices, espacements, états (survol, focus, désactivé), mouvements. Le jeu doit avoir l'air d'un seul produit, du démarrage jusqu'au téléphone.

## 2. État des lieux
- `scripts/style.gd` porte déjà la charte « anthracite + sodium », mais avec les anciennes valeurs (panneau à 84 %, texte discret à 2,3:1 en plein jour) et sans police dédiée (police par défaut de Godot).
- Les écrans sont construits en code. Environ 170 couleurs et tailles sont écrites en dur dans `ui.gd` (HUD, téléphone, dialogue, cartes, métro, bilan), `menu.gd`, `pause_menu.gd`, `settings_panel.gd`, `hearts.gd` et `chargement.gd`.
- Les trois polices de la maquette (Barlow Condensed, Atkinson Hyperlegible, IBM Plex Mono, licence OFL) ne sont ni dans le zip ni dans le projet.

## 3. Périmètre
| Priorité | Contenu |
|---|---|
| Must | Jetons : `plein_sud_tokens.gd` repris dans le projet. `style.gd` devient la seule porte d'entrée, avec les noms actuels gardés en alias pour ne pas tout casser d'un coup |
| Must | Polices : les 3 familles OFL dans `assets/fonts/` avec leur licence ; thème Godot (signalétique en capitales pour les titres de 24 px et plus, texte courant en Atkinson, heures, montants et touches en mono) ; taille minimale de 15 px |
| Must | Thème commun : boutons principal, secondaire et ligne de menu dans tous leurs états ; focus en double anneau (2 px noir puis 3 px sodium) ; panneaux à 92 % avec ombre ; champs, curseurs, cases ; invites de touche (E, Échap, Tab…) |
| Must | Écrans existants restylés selon les maquettes, sans en changer le fonctionnement : menu principal, chargement et nouvelle partie, pause, paramètres, HUD (objectif, solde, jour, heure et quartier, notification, interaction, barre d'objets, santé, endurance), dialogue (zone du visage protégée), cartes de récit, téléphone (onglets, alerte loyer), bilan |
| Must | Écran de chargement (4g) et image de démarrage (4h) alignés sur la maquette |
| Must | Texte posé sur la 3D sans panneau : contour noir 72 %, épaisseur 4 |
| Should | Mouvements : transitions de 120 à 320 ms en courbe cubique, panneaux qui glissent de 8 px en fondu ; message éphémère de 3 s ; notification de 6 s ou jusqu'à Tab |
| Should | Navigation clavier et manette : focus initial sur chaque écran, voisins de focus explicites, cibles d'au moins 48 px de haut ; dans le téléphone, Q et E changent d'onglet |
| Should | Icônes Tabler (licence MIT), uniquement là où la maquette en met, toujours avec un libellé |
| Could | Documents « Courrier » (avis d'échéance du loyer) au style papier 1c, seulement là où le jeu affiche déjà un courrier |
| Won't | Nouvelles fonctions vues sur les maquettes mais absentes du jeu : bouton « Continuer · Jour 12 » si le menu ne l'a pas, temps joué, batterie du téléphone, fond d'écran perso, FPS à l'écran. Pas de changement des textes de dialogue ni du gameplay |

## 4. Hors périmètre
- Le décor 3D (refonte graphique en cours sur `feat/refonte-graphique-2`).
- Le nom technique `config/name` (dossier des sauvegardes) : le titre affiché devient « Plein Sud » partout, mais le dossier des sauvegardes ne bouge pas.

## 5. Livraison
- `scripts/style.gd` (jetons et thème), `assets/fonts/` (+ licences OFL, `docs/CREDITS_ASSETS.md`), éventuellement `assets/icons/`.
- Retouches de `ui.gd`, `menu.gd`, `pause_menu.gd`, `settings_panel.gd`, `hearts.gd`, `chargement.gd`, et nouvelle image de démarrage.
- Captures avant/après de chaque écran dans `docs/captures/`, entrée dans `docs/JOURNAL.md`.
- Commits atomiques par écran.

## 6. Critères d'acceptation
1. Plus aucune couleur, taille de police ou marge écrite en dur dans les scripts d'interface : tout passe par `style.gd` (sauf exceptions notées dans le journal).
2. Chaque écran listé est comparé à sa maquette par une capture côte à côte ; les écarts restants sont listés.
3. Contraste AA respecté (texte discret à 4,7:1 minimum sur panneau) ; aucun texte sous 15 px ; focus visible au clavier sur tous les menus.
4. Les 36 suites de tests (`runfull.sh` + `chargement`) restent vertes ; `clicks` (fenêtre réelle) passe.
5. Pas de baisse de FPS mesurable sur le pire quartier (mode `perf`).

## 7. Risques
- Volume : environ 2 500 lignes d'interface à reprendre, ce qui demandera plusieurs passes (un commit par écran).
- Des tests qui lisent des textes ou des tailles (`menu1`, `clicks`, `settings`) devront peut-être être ajustés.
- Ces polices sont plus larges ou plus étroites que l'actuelle : des textes longs peuvent déborder. Il faudra vérifier écran par écran.
- Faible risque de conflit avec la refonte graphique, qui touche le décor et pas l'interface.

## 8. Questions pour Tony
1. **Téléchargement des polices** : je dois télécharger Barlow Condensed, Atkinson Hyperlegible et IBM Plex Mono depuis le dépôt officiel Google Fonts (github.com/google/fonts, licence OFL, ~1 Mo au total) et les icônes Tabler (MIT) si on les garde. D'accord ?
2. **Menu principal** : la maquette montre « Continuer · Jour 12 » en tête et une liste « Sauvegardes ». On l'ajoute (petite fonction : reprendre la dernière partie jouée) ou on garde les boutons actuels restylés ?
3. **Écran de chargement** : la maquette 4g attend « Continuer · ENTRÉE » à 100 %. On attend la touche (le joueur peut lire l'astuce) ou on enchaîne directement comme aujourd'hui ?
