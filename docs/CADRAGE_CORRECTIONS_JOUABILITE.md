Statut : validé (2026-11-28)

# Cadrage — corrections de jouabilité (caméra, menus, parcours de découverte)

Branche : `fix/jouabilite-camera-menus`, partie de `feat/evolutions-jeu-2` (jalons 1 à 5 non encore fusionnés dans `main`).

## 1. Contexte et objectif

Tony observe parfois un bug d'affichage quand il tourne la caméra, et demande une passe de finition : un jeu agréable à contrôler, des règles du monde cohérentes et compréhensibles, et des sauvegardes fiables. Le but est de corriger les défauts établis, par petites corrections vérifiées, sans changer l'identité du jeu.

## 2. Diagnostic déjà fait (avant tout code)

Mesures faites en rendu réel (fenêtre 1280×720, Intel Iris Xe, renderer Compatibility) avec deux modes de sonde ajoutés à `scripts/autotest.gd` :
- `--autotest=sonde_camera` : mesures et captures dans la rue, contre un mur, dans l'encadrement de porte et dans un coin du studio, en vue intérieure et dans les deux vues extérieures ;
- `--autotest=sonde_yeux` : hauteur de la caméra image par image pendant la marche et la course.

### A. Bug reproduit : saccades de la caméra en mouvement (cause du symptôme « affichage qui accroche en tournant »)

La physique tourne à 60 Hz sans interpolation. Le joueur, donc la caméra qui lui est attachée, n'avance qu'à chaque pas de physique, alors que la rotation à la souris est appliquée à chaque image.

Mesure en marchant ou en courant tout en tournant à 1,2 rad/s :

| Limite d'images | Images où la caméra n'avance pas | Variation de vitesse d'une image à l'autre |
|---|---|---|
| 60 (réglage par défaut) | marche 1/180, course 22/180, accroupi 13/180 | 16 à 44 % |
| 144 (≈ 96 i/s mesurées) | 77 à 88 sur 180 | 91 à 109 % |
| illimitée (≈ 98 i/s) | 58 à 85 sur 180 | 75 à 104 % |

À l'arrêt, aucun défaut : 0 image figée, saut vertical de 1 mm au plus. Le décor défile donc par à-coups pendant que la vue tourne en continu, et l'effet empire au-dessus de 60 images par seconde. À 60, le limiteur et la physique ne sont pas calés, d'où les images doublées en course.

### B. Bug reproduit : caméra basse et qui tangue fort en marchant et en courant

En première personne, la caméra suit l'os des yeux de l'animation.
- Hauteur : debout, les yeux sont à 1,62 m. Pendant la marche (qui joue l'animation de petite course `ual_jog`) et la course, la caméra descend entre 1,18 et 1,43 m, soit 20 à 45 cm trop bas.
- Mouvement : elle oscille de façon irrégulière, avec jusqu'à 15 cm de saut entre deux images, car l'animation penche fortement la tête en avant.

Ce tangage, combiné aux saccades du point A, explique l'impression de « bug d'affichage » en mouvement.

### C. Bug reproduit : vue extérieure qui passe dans les murs

La caméra de vue de dos ou de face est replacée par un simple rayon, seulement au pas de physique.
- En rotation rapide (9 rad/s), la caméra se retrouve derrière un mur sur 7 à 16 images sur 120, à tous les endroits testés.
- Même en rotation lente, son plan de coupe touche le mur jusqu'à 14 images sur 120 (vue de face, contre le mur du studio). On voit alors à travers.
- Dans les pièces étroites, la caméra se plaque contre la nuque : le bonnet remplit l'écran (captures de la sonde).

### D. Bug reproduit : commandes actives derrière un menu

Dans ces cas, le joueur peut se déplacer et regarder pendant que la carte agrandie, le menu du métro ou une carte de récit est encore à l'écran :
- on met le jeu en pause (Échap, bouton Menu, perte de la manette), puis on reprend ;
- on ouvre et referme le téléphone (T).

Cause : `close_pause()` et `toggle_phone()` réactivent les commandes sans tenir compte des autres menus ouverts. Plusieurs fins de séquence remettent aussi `controls_enabled = true` sans condition.

### E. Vérifié sans défaut trouvé

- Première personne près des murs, dans l'encadrement et dans un coin : 0 image avec la caméra dans un mur, en rotation lente comme rapide.
- Interactions à travers un mur : chaque interaction vérifie la ligne de vue par un rayon (`line_of_sight`).
- Suite de tests existante : voir le résultat de référence au § 9.

### F. Hypothèses non vérifiées

- Scintillement des ombres de la lune en tournant. Non mesuré : il faut un test à l'œil dans Godot avec affichage.
- Objets qui disparaissent selon la distance (portées de visibilité de 32 à 90 m sur les modèles importés). Ce n'est pas lié à l'angle de vue ; à confirmer à l'œil.
- Écran 144 Hz avec synchro verticale. Ma mesure est faite sans synchro, et la machine de test plafonne vers 100 images par seconde.

## 3. Périmètre (MoSCoW)

**Must**
1. **Caméra fluide.** Interpolation physique activée, et caméra recalculée à chaque image (position interpolée, rotation immédiate, sans retard ajouté à la souris).
2. **Hauteur de caméra stable.** Pendant la marche, la course et l'accroupi, la caméra suit la posture (debout ou accroupi, transition sans saut, comme au jalon 5) et non le balancement de tête de l'animation. Un balancement léger et régulier reste possible (voir question 1).
3. **Vue extérieure sans traverser les murs.** Collision de la caméra par une sphère et non un rayon, recalculée à chaque image. Le corps est masqué quand la caméra est collée à la tête.
4. **Commandes derrière les menus.** Un seul calcul décide si le joueur a la main, à partir de tous les menus ouverts : pause, téléphone, carte agrandie, métro, carte de récit, dialogue, cabine, création. Il est appelé à chaque ouverture ou fermeture.
5. **Parcours de découverte joué d'une traite.** Un test continu de bout en bout : création du personnage → appel de Yanis → notifications → mission laverie → métro → graineterie → retour au studio → dormir → quitter → recharger. Il vérifie à chaque étape l'objectif affiché, la cible de la carte, la validation unique et la sauvegarde. Je corrige ce qu'il révèle.

**Should**
6. **Sauvegardes.** Revérifier, dans ce même test continu, le prénom, le personnage, le jour, l'heure, l'inventaire, les missions, l'échec d'écriture et la reprise d'une ancienne sauvegarde.
7. **Affichage du HUD et des menus.** Captures à 1280×720 et 1920×1080, en vue normale, carte ouverte, téléphone ouvert, dialogue et métro, pour chercher les textes qui débordent et les indications qui clignotent. Corrections au cas par cas.
8. **Sondes conservées.** `sonde_camera` devient un test avec des seuils chiffrés (voir § 5), relancé après chaque lot.

**Could**
9. **Escaliers, pentes et passages étroits.** Passage dédié avec mesures (montée, pas de blocage, caméra sans saut), sur les bouches de métro et les seuils.
10. **Animation de déplacement.** Utiliser la vraie marche (`ual_walk`) à 4,2 m/s si la petite course ne correspond pas à la vitesse affichée.

**Hors périmètre**
- **Horaires d'ouverture des commerces et emplois du temps des PNJ.** Ils n'existent pas aujourd'hui : les commerces sont toujours ouverts. Je garde cette simplification et ne la signale que si elle crée une incohérence visible, par exemple une mission ou une phrase qui parle d'horaire.
- Nouveau contenu (lieux, missions, PNJ).
- Test sur une vraie manette et sur un écran 144 Hz : c'est à faire par toi.
- L'envoi vers Forgejo : sujet séparé, bloqué par la limite du proxy et ton accès.

## 4. Contraintes

- Godot 4.7.2 avec le renderer Compatibility ; ne pas dégrader les performances (machine de test : Iris Xe).
- Réutiliser les systèmes existants (`player.gd`, `hero_model.gd`, `main.gd`, `ui.gd`) ; pas de refonte.
- Les 57 tests existants restent verts, en adaptant ceux qui mesurent la caméra (`accroupi`, `view`, `posture`).

## 5. Critères d'acceptation (mesurés par `sonde_camera`)

- **Fluidité.** En marche, course et accroupi, à 60, 144 et sans limite : au plus 2 images figées sur 180, et variation de vitesse de la caméra sous 15 %.
- **Hauteur debout.** En marche et en course, la caméra reste à moins de 3 cm de la hauteur des yeux debout, avec au plus 1 cm d'écart entre deux images.
- **Accroupi.** Les critères du jalon 5 restent valides : descente progressive, caméra qui reste dans la capsule, maintien sous un obstacle bas.
- **Vue extérieure.** Aux quatre endroits sondés, en rotation à 1 et à 9 rad/s : 0 image avec la caméra derrière ou dans un mur.
- **Menus.** Pour la carte agrandie, le métro, la carte de récit et le dialogue, combinés à la pause, au téléphone et à la perte de manette : le joueur n'a jamais la main tant qu'un menu est affiché, et la retrouve dès que tout est fermé.
- **Parcours continu.** Il passe sans aide ; chaque objectif n'est validé qu'une fois ; le rechargement restaure exactement l'état du réveil.
- **Non-régression.** Suite complète verte.

## 6. Risques

- **Interpolation physique.** Les téléportations (métro, réveil, cabine) doivent réinitialiser l'interpolation, sinon la caméra « glisse » d'un lieu à l'autre. Il faut un appel `reset_physics_interpolation()` à chaque saut de position.
- **Tests existants.** Certains lisent la position de la caméra et peuvent bouger avec l'interpolation : à adapter sans affaiblir ce qu'ils vérifient.
- **Ressenti.** Supprimer le tangage change le ressenti : une option permettra de le régler (question 1).

## 7. Plan par lots (estimation de 2,5 à 4 jours)

1. Commandes derrière les menus, plus test (0,5 j).
2. Caméra fluide (interpolation, caméra à chaque image) et hauteur stable, plus sonde chiffrée (1 à 1,5 j).
3. Vue extérieure avec collision par sphère (0,5 j).
4. Parcours continu de bout en bout et sauvegardes, avec les corrections qu'il révèle (0,5 à 1 j).
5. Passe sur le HUD et les menus (captures), puis tableau final et journal (0,5 j).

Chaque lot fait l'objet d'un commit, après la suite complète.

## 8. Questions à valider

1. **Balancement de la caméra en marchant.** Je le supprime, ou je garde un balancement léger et régulier (environ 2 cm, désactivable dans les paramètres) ? Je recommande le balancement léger désactivable.
2. **Téléphone pendant une carte de récit, un dialogue ou le métro.** Je propose d'interdire T tant que l'un d'eux est affiché, comme c'est déjà le cas pour la carte agrandie.
3. **Vue extérieure dans une pièce étroite.** Quand la caméra n'a pas la place de reculer, je masque le corps pour ne pas avoir la nuque plein écran. Tu préfères plutôt une caméra décalée à l'épaule ?

## 9. Résultat de référence de la suite (avant correction)

Suite complète du 2026-11-28 : 57 modes sur 57 verts, en mode headless. Les bugs A à D passent donc à travers la suite actuelle : ils ne se voient qu'en rendu réel ou dans des enchaînements de menus que les tests ne couvrent pas.
