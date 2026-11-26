Statut : brouillon

# Cadrage — Refonte graphique « Plein Sud »

Chantier distinct du cadrage initial ([CADRAGE.md](CADRAGE.md), validé). Le gameplay ne change pas.

## 1. Contexte et objectif
- Problème : fenêtres opaques, personnages en formes géométriques, ville qui fait « prototype ».
- Résultat attendu : une capture ou une vidéo du parcours de référence donne envie de jouer. Critère principal de Tony : reconnaître la rue depuis la fenêtre du studio, retrouver cette fenêtre depuis le trottoir, et avoir une vraie personne devant soi quand Malo parle.

## 2. Cibles
Joueurs PC (Windows, GTX 1050, rendu Compatibility, 1080p, préréglage moyen). Jeu distribué commercialement : licences à redistribution obligatoire.

## 3. Périmètre
État des lieux (vérifié) : tout le décor est généré en code (`world.gd`, `rennes.gd`, boîtes/cylindres/sphères), 604 Ko d'assets (2 portraits, 1 enseigne), aucun modèle 3D importé. Blender 5.3 est installé.

**Parcours de référence** : réveil au studio → regarder dehors → rue → fenêtre vue du trottoir → Malo → conversation → métro.

| Priorité | Contenu |
|---|---|
| Must | Fenêtres traversables du regard (vraie ouverture dans le mur, encadrement/appui/vitrage séparés, verre transparent, collision conservée) : studio d'abord, puis vitrines accessibles |
| Must | Remplacer les corps de PNJ par des modèles humains squelettés (Malo en premier), animations attente/marche/arrêt/regard vers le joueur/conversation, collisions invisibles conservées |
| Must | Studio du joueur (lit, fenêtre, porte, culture, objets interactifs reconnaissables) + éclairage jour/soir cohérent |
| Must | Matériaux de base (chaussée, trottoir avec bordure, murs, bois, sols), façades avec volumes (retraits, seuils, enseignes) sur le parcours |
| Must | Perf : 30 FPS stables 1080p préréglage moyen sur GTX 1050 |
| Should | Identité des 4 secteurs (Gares, Charles de Gaulle, République, Sainte-Anne), personnages importants distincts (Inès, Nino, Yanis, policiers), passants variés |
| Should | Captures avant/après, crédits et licences (`docs/CREDITS_ASSETS.md`) |
| Could | Affiches et devantures 2D (visuels locaux en attendant), export Windows actualisé |
| Won't (cette phase) | Modifier le gameplay, quêtes, sauvegarde (compatibilité à préserver) ; assets payants |

## 4. Contraintes
- Budget 0 €. Licences autorisant la redistribution commerciale (CC0 en priorité), source + licence + crédits conservés par pack.
- Godot 4, Compatibility : peu de lumières dynamiques, ombres limitées, textures modérées, LOD.
- Sauvegardes existantes et interactions PNJ inchangées.

## 5. Livrables et critères d'acceptation
1. Fenêtre du studio : depuis le lit, on voit la rue ; décalage latéral = parallaxe naturelle ; depuis le trottoir on distingue l'intérieur ; impossible de traverser ; OK jour et nuit (pas de blanc, pas de clignotement). Vérifié par captures et test automatique de collision.
2. Malo et les PNJ importants : modèle humain squelette, 4 animations minimum, pieds au sol, orientation vers le joueur à la distance d'interaction avec HUD/dialogue affichés.
3. Parcours de référence rejouable avec HUD ; sauvegarde existante chargée ; tests auto existants (`violence`, `intro`, `survie`, etc.) toujours verts.
4. Mesure FPS documentée (machine, conditions). Si ma machine n'est pas une GTX 1050, je le dis et je donne la mesure telle quelle.
5. Captures avant/après (mêmes positions), liste des changements visibles, chemin de la version à lancer.

## 6. Risques et hypothèses
- **Semi-réalisme vs gratuit** : peu de modèles humains réalistes, squelettés et librement redistribuables. Voir question 1.
- Les animations de dialogue (gestes) sont rares dans les packs gratuits : repli sur attente + rotation de buste/tête.
- Ma qualité de modélisation Blender (façades, mobilier) est correcte mais pas celle d'un artiste ; je ne peux pas juger le rendu à l'œil aussi bien que toi. Je te demanderai des retours sur captures.
- Le décor étant généré en code, remplacer par des scènes importées touche beaucoup de lignes de `world.gd` / `rennes.gd` : risque de régressions, d'où les tests existants comme filet.
- Mesure FPS sur ma machine ≠ GTX 1050.

## 7. Jalons et estimation (jours de travail, fourchette)
| Jalon | Contenu | Estimation |
|---|---|---|
| A | Audit du parcours + 3 captures « avant » + choix et import des assets (licences) | 0,5–1 j |
| B | Fenêtre du studio + intérieur studio + éclairage jour/soir | 1–2 j |
| C | Malo + système de personnages animés (remplace `_person`) + PNJ importants | 3–5 j |
| D | Rue de Gares : chaussée, trottoirs, façade du studio vue du trottoir, matériaux | 1–2 j |
| E | Autres quartiers, vitrines, passants, policiers | 3–6 j |
| F | Optimisation GTX 1050, captures après, crédits, export | 1–2 j |
Total : 9,5–18 jours. Chaque jalon est validé par toi sur captures avant de passer au suivant.

## 8. Décisions prises (lot 1) et points restants
- Style : semi-réaliste via MakeHuman + Blender (plus long : estimation jalon C à 3–5 j, total 9,5–18 j).
- Téléchargements : autorisés depuis Quaternius, KayKit, Poly Haven, ambientCG (CC0). MakeHuman (makehumancommunity.org) n'est pas dans cette liste : à confirmer.
- Premier lot : jalons A, B, C à la suite, avec point sur captures après chacun.
- Reste à valider : la présente version du brief (« validé » écrit par Tony), et l'accord sur MakeHuman.
