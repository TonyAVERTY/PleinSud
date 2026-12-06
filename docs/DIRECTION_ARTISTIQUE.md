# Direction artistique — Plein Sud (cartoon 3D)

Statut : lot 1 (fondations). Référence d'inspiration : le cartoon 3D lisible et chaleureux de *Schedule I*. On s'inspire de ses
principes (formes simples et douces, grosses têtes, couleurs franches mais pas criardes, éclairage clair) sans copier ses ressources
ni ses personnages. Le gameplay ne change pas.

## Principes
1. **Lisibilité d'abord** : chaque objet se reconnaît à sa silhouette (un lampadaire, un banc, une boîte aux lettres jaune).
2. **Formes douces** : chanfreins sur toutes les arêtes visibles, volumes arrondis, rien de coupant.
3. **Couleurs franches, jamais saturées à fond** : pastels chauds pour les façades, tons profonds pour les menuiseries.
4. **Lumière claire** : jour lumineux par défaut, soir doré, nuit bleue avec fenêtres et lampadaires chauds. Pas de brume épaisse.
5. **Pas de rendu photographique** : ombres colorées (jamais noires), peu de reflets, rugosité haute.
6. **Chaque élément visible est modélisé** : les primitives restent pour les collisions et les volumes cachés.

## Palette (`scripts/art_style.gd`, constante `PALETTE`)
| Famille | Valeurs |
|---|---|
| Façades | crème `#F1E1C0`, pêche `#EDB48A`, moutarde `#E6B94E`, terracotta `#D77A52`, sauge `#A3BE9A`, ciel `#93BCD9`, rose poudré `#E5A9A7`, ivoire, brique, pierre |
| Menuiseries et volets | sarcelle `#2F7F86`, marine `#2D4170`, bordeaux `#8C3140`, sapin `#3D6B50`, anthracite, blanc cassé |
| Toits | ardoise `#4B5B75`, tuile `#BB5A3C`, zinc |
| Rue | bitume `#6C6B73`, trottoir `#C0B9AB`, bordure, marquage, mobilier vert sapin, métal noir |
| Végétation | feuille `#5FA55B`, sombre, claire, tronc, fleurs rose, jaune, rouge |
| Peaux, cheveux | cinq teintes de peau, cheveux noir, châtain, blond, roux, gris (+ bleu, rose) |

## Matériaux
- **Un seul shader** pour tout : `shaders/toon.gdshader` (éclairage « à paliers doux » : ombre colorée, passage progressif vers la
  lumière, léger liseré). Compatible GL Compatibility (aucune fonction Forward+).
- **Contour** : `shaders/outline.gdshader` (coque inversée, posée en `next_pass`), seulement sur les personnages et quelques gros objets.
  Jamais sur les yeux, la bouche, les lunettes.
- **Végétation** : le même shader avec `sway` (balancement du feuillage).
- **Verre** : `StandardMaterial3D` transparent (`ArtStyle.glass()`), exclu du rendu cartoon.
- **Matériaux partagés** : `ArtStyle.toon(couleur, options)` renvoie la même ressource pour les mêmes réglages.
- **Modèles importés** : `ArtStyle.toonify(noeud, roles, contour, ...)` remplace chaque matériau par le matériau cartoon de même couleur.
  Les modèles de la bibliothèque portent des **noms de rôles** (`Mur`, `Cadre`, `Volet`, `Toit`, `Metal`, `Bois`, `Pierre`, `Verre`,
  `Interieur`, `Lumiere`, `Feuille…`) : on repeint un bâtiment en passant un dictionnaire rôle → couleur de la palette.

## Lumière (`ArtStyle.PROFILES`, `make_environment`, `apply_profile`)
| Profil | Soleil | Ambiance | Ciel | Fenêtres | Lampadaires |
|---|---|---|---|---|---|
| jour | blanc chaud, 0,95 | bleu clair, 0,58 | bleu franc | éteintes | éteints |
| soir | orange, 0,85 | lilas, 0,55 | bleu → pêche | allumées | allumés doux |
| nuit | bleu pâle, 0,2 | bleu, 0,3 | bleu nuit, étoiles | allumées | allumés |
Pas de SSAO, de SSR ni d'éclairage global (indisponibles en Compatibility) : l'ambiance vient des couleurs d'ombre, des ombres douces du
soleil et des lumières ponctuelles.

## Standards de modélisation (`tools/blender/art/`)
- Unités : mètres. Repère du jeu pour les décors (X droite, Y haut, Z vers la rue) ; Blender (Z haut, avant = -Y) pour les personnages.
- Bibliothèque de façades (`build_facade_kit.py`) : modules de **3 m** de large, étage 3,10 m, rez-de-chaussée 3,40 m, mur de 0,30 m,
  façade vers +Z. Un module = un fichier `assets/art/fac_*.glb`.
- Mobilier et végétation (`build_rue_kit.py`) : origine au pied de l'objet, un fichier `assets/art/rue_*.glb`.
- Personnages (`build_perso.py`) : **même squelette** que `assets/characters/crowd_0.glb`, donc les 74 animations, les regards et les gestes
  existants fonctionnent sans changement. Tête agrandie en bloc (`head=1.3`), mains en moufle, visage (yeux, sourcils, nez, bouche, oreilles),
  cheveux et vêtements paramétrables. Budget visé : 6 000 à 10 000 triangles par personnage (aujourd'hui 9 500 à 11 700).
- Pas de texture dans les modèles : la couleur vient de la palette. Textures de sol seulement (`assets/textures/sols/`).
- Chaque modèle est regroupé par matériau avant l'export (moins d'appels de rendu).

## Scène de démonstration
`scenes/demo_art.tscn` : une portion de la rue de Gares (cinq bâtiments, mobilier, platanes, voiture, trois personnages). Indépendante du jeu.
```
godot --path . scenes/demo_art.tscn                     # libre
godot --path . scenes/demo_art.tscn -- --shots-dir=DIR  # cinq vues en jour, soir et nuit (option --only=rue,facade --profiles=jour,nuit)
python3 tools/tests/run_all.py demo_art                 # vérifie que tout se construit
```

## Limites connues du lot 1
- La voiture de la démo est l'ancien modèle repassé au rendu cartoon : le modèle cartoon dédié vient au lot 4.
- Les pignons des bâtiments et les côtés sont des volumes simples (le lot 2 les traite).
- Les personnages gardent 9 500 à 11 700 triangles : à alléger au lot 5 (variantes de morphologie, un maillage de base).
- Performance non mesurée sur la carte cible (voir le lot 8) ; le rendu des captures est logiciel.

## Bilan de la refonte (lot 8)
- Performance : 689 appels de rendu rue de Gares contre 1 346 avec l'ancien décor (`--autotest=perf --art=0|1`).
- Nuit : les matériaux lumineux (`Art.glow_mats`) montent de 0,12 à 1,6 avec la nuit.
- Reste à faire : corps du joueur, mobilier d'intérieur remodélisé, contours de façade, marquages au sol, feuillage de nuit.
