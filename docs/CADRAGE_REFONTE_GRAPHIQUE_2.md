Statut : validé (2026-11-27)

# Cadrage — Refonte graphique, phase 2 : objets, véhicules, commerces, quartiers

Suite de [CADRAGE_REFONTE_GRAPHIQUE.md](CADRAGE_REFONTE_GRAPHIQUE.md) (validé le 2026-11-26 : fenêtres, personnages, façades creusées, matériaux de rue). Le gameplay, les interactions, les animations, les collisions et les sauvegardes ne changent pas.

## 1. Contexte et objectif
- Problème : à hauteur de joueur, le décor reste fait de boîtes et de cylindres générés en code (`world.gd`, `rennes.gd`). La voiture du joueur, le fourgon de police, la voiture de Yanis, le mobilier du studio, les terrasses, les abribus et les accès de métro sont des assemblages de primitives. Les intérieurs derrière les fenêtres sont tirés parmi 3 décors. Les façades se répètent.
- Résultat attendu : en se promenant librement (s'approcher d'un meuble, tourner autour de sa voiture, regarder à travers une vitrine, entrer dans un bâtiment), Tony reconnaît les matériaux, l'usage du lieu et de vrais objets 3D.

## 2. Cible
Joueurs PC Windows, GTX 1050, rendu Compatibility, 1080p préréglage Moyen, 30 FPS stables. Jeu commercial : licences à redistribution commerciale obligatoires.

## 3. État des lieux (relevé dans le code)
- Lieux : studio (Gares), rue des Goélands, laverie Ker Écume, abribus, Gares (parvis, métro), Charles-de-Gaulle (esplanade, concert), République (quais, Café des Quais, commissariat), Sainte-Anne (Le Fumoir · terrasse), Montpellier (place Saint-Roch, La Terrasse, plage, balcon de Yanis).
- **Logements accessibles : seul le studio.** Pas de planque dans le code. L'« appartement de Yanis » n'existe que sous forme de balcon (dalle + garde-corps + 2 chaises en boîtes, spot `mtp_chaise`). Aucun intérieur de commerce n'est accessible à part la laverie (à confirmer en jeu).
- Véhicules : `_player_car` (une par quartier, affichée par `set_car`), `_van` (fourgon de police, gyrophares animés par `van_lights`, `set_van`), voiture de Yanis à Montpellier. Aucun ne roule : seuls les gyrophares sont animés.
- Optimisation : `merge_static` fusionne les décors statiques par blocs de 16 m. À vérifier : ce que deviennent les UV, les matériaux multiples, le verre (transparence) et les pièces mobiles d'un modèle importé dans cette fusion.
- Outils : Blender 5.3 installé, pipeline Blender → glTF déjà en place pour les personnages (`tools/blender/`).
- Mesure FPS : ma machine de test est un Intel Iris Xe, pas une GTX 1050.

## 4. Périmètre (MoSCoW)

| Priorité | Contenu |
|---|---|
| Must | **Lot 1, parcours de référence** : lit du studio → fenêtre → rue → voiture → laverie → conversation avec Malo. Sert à régler échelle et niveau de détail, validé sur captures avant la suite |
| Must | Studio : lit (cadre, matelas, oreiller, couette en volume), bureau, chaise, rangements, coin cuisine ; plinthes, encadrements, poignées, prises, appuis, rideaux ; objets d'histoire (chargeur près du téléphone, tasse utilisée, courrier de loyer, photo avec Yanis). Passages et zones d'interaction conservés |
| Must | Voiture du joueur : citadine générique crédible à Rennes, **sans marque ni logo** (forme inspirée d'une citadine 5 portes courante). Passages de roues, pneus, jantes, optiques, rétros, vitrages transparents, habitacle (sièges, volant, tableau de bord). Achat, apparition, interaction et rechargement vérifiés |
| Must | Fourgon de police : silhouette propre, aménagement visible, gyrophares rebranchés sur l'animation existante |
| Must | Laverie Ker Écume : machines à hublot avec joint, paniers, assises, comptoir, affichages, éclairage intérieur, vitrine discrète lisible jour et nuit |
| Must | Matériaux : vérifier/adapter `surf` et `merge_static` pour les modèles importés (UV, matériaux multiples, verre exclu de la fusion, pièces mobiles hors fusion) ; matériaux récurrents partagés |
| Must | Sols : asphalte, bordures, dalles, pavés, passages piétons distincts, échelle des motifs vérifiée à hauteur de joueur |
| Must | Perf : 30 FPS visés 1080p Moyen ; LOD / distance d'affichage sur les modèles ; ombres suivant les options graphiques |
| Should | Quartiers : vocabulaire propre (Gares contemporain, CDG esplanade, République quais/garde-corps, Sainte-Anne ancien irrégulier, Montpellier lumière et végétation du Sud) ; modules de façade variés ; détails urbains justifiés (descentes d'eau, grilles, vélos) |
| Should | Abribus, accès de métro reconnaissables par l'architecture, bancs, panneaux de départ |
| Should | Commerces vus de la rue (Café des Quais, Le Fumoir, La Terrasse, commerces des façades) : premiers mètres d'intérieur visibles avec parallaxe ; devantures variées (entrée, soubassement, profondeur, typographie, usure) ; enseignes sur supports physiques ; textes 3D flottants recalés |
| Should | Balcon de Yanis : deux chaises pliantes reconnaissables, la deuxième mise en valeur (rôle dans la fin 2) ; voiture de Yanis distincte de celle du joueur |
| Should | Objets en gros plan : téléphone, clés, objets en main, plants et lots de weed ; positions vérifiées pendant prise/remise |
| Should | Personnages : rendu en conversation avec Malo (yeux, peau, cheveux, ombres du visage), passants, policiers, Yanis dans leur décor final ; réglage lumière/exposition (façades claires surexposées, intérieurs uniformes, ombres de contact sous meubles et véhicules) |
| Should | Captures avant/après comparables, crédits, export Windows reconstruit |
| Could | Intérieurs supplémentaires accessibles (voir question 2) |
| Won't | Modifier gameplay, quêtes, dialogues, sauvegarde ; véhicules qui roulent ; assets payants ; marques réelles de voitures ou d'enseignes |

## 5. Contraintes
- Budget 0 €. Sources autorisées en phase 1 : Poly Haven, ambientCG, Quaternius, KayKit (CC0), MakeHuman (CC0). Poly Haven a du mobilier réaliste CC0 ; je n'y connais pas de voiture réaliste CC0 adaptée : la voiture et le fourgon seront modélisés dans Blender.
- Chaque pack : source, licence, empreinte, crédits dans `docs/CREDITS_ASSETS.md` ; sources brutes hors dépôt (`Documents/PleinSud_sources/`).
- Godot 4.7, Compatibility : peu de lumières dynamiques, textures 1K max sur les objets courants, 2K pour quelques gros plans.
- Taille : les .glb gardent leurs textures intégrées (phase 1 : 98 Mo de personnages). Budget proposé pour cette phase : +150 Mo maximum.
- Git : branche `feat/refonte-graphique-2`, commits atomiques par lieu, rien sur main.

## 6. Livrables et critères d'acceptation
1. **Lot 1** : depuis le lit on voit la lumière de la fenêtre, la porte et le téléphone ; depuis la rue on retrouve la fenêtre et une pièce habitée ; on tourne autour de la voiture (roues posées au sol, habitacle visible à travers les vitres, peinture ≠ caoutchouc) ; on reconnaît la laverie depuis le trottoir, de jour et de nuit ; la conversation avec Malo est lisible (visage éclairé).
2. Aucun doublon visuel ou physique : chaque ancien assemblage remplacé est retiré, sa collision remplacée par une collision équivalente (test `collisions` vert, 97 contrôles).
3. Fusion statique : un modèle importé garde UV, matériaux, verre transparent et pièces mobiles (test dédié).
4. Les 35 modes de test existants restent verts ; une sauvegarde existante se charge ; réimport des modèles sans perte de ressources.
5. Partie lancée depuis le menu, chargée, lieux visités : portes, fenêtres, marches, passages entre meubles, véhicules, PNJ.
6. Captures avant/après (même position, heure, résolution 1920×1080, préréglage Moyen) : studio depuis l'entrée, voiture à hauteur de joueur (profil + trois quarts), laverie derrière la vitrine, un intérieur de commerce, une rue par quartier. Captures prises dans le jeu en fonctionnement.
7. Mesure FPS documentée avec le matériel réel (Iris Xe, et je le dis) ; résumé des modèles créés/importés, lieux refaits, limites ; chemin de l'exécutable si l'export est reconstruit.

## 7. Risques et hypothèses
- **Volume** : la demande couvre tout le jeu. C'est un chantier de plusieurs semaines ; d'où le découpage en lots validés sur captures.
- Qualité de modélisation : je modélise correctement en Blender par script, mais pas au niveau d'un artiste 3D, surtout pour une carrosserie. Je ne juge pas le rendu à l'œil aussi bien que toi : tes retours sur captures sont nécessaires à chaque lot.
- Voitures réalistes gratuites et redistribuables : rares, et souvent avec marques déposées. Hypothèse : modélisation maison, sans logo.
- La GTX 1050 n'est pas mesurable ici. Garde-fou : viser ≥ 45 FPS sur l'Iris Xe en Moyen.
- `merge_static` peut casser verre et matériaux des modèles importés : à traiter au lot 1 avant de multiplier les modèles.
- Les objets sont posés en code : changer leur emprise touche les collisions et les points d'interaction (`spots`) ; test `collisions` comme filet.
- Affiches et devantures : visuels locaux en attendant.
- Fichiers non suivis à la racine (`Game.zip`, `export_presets.cfg`) : je n'y touche pas sans ton avis.

## 8. Jalons et estimation (jours de travail, fourchette)
| Jalon | Contenu | Estimation |
|---|---|---|
| A | Lancement de la version actuelle, captures « avant » de toutes les vues du §6, inventaire des commerces/logements en jeu, test de `merge_static` avec un modèle importé | 1–1,5 j |
| B | Lot 1 : studio complet, fenêtre vue des deux côtés, voiture du joueur, laverie, lumière et conversation Malo | 5–8 j |
| C | Fourgon, voiture de Yanis, abribus, métro, bancs, panneaux | 2–4 j |
| D | Sols et façades par quartier (5 zones), détails urbains, devantures et intérieurs visibles des commerces | 6–10 j |
| E | Montpellier et fins : balcon de Yanis, chaises, terrasse, végétation, lumière du Sud | 2–3 j |
| F | Objets en gros plan, personnages en situation, lumière/ombres, scintillement | 2–3 j |
| G | Optimisation, tests complets, captures après, crédits, export | 1,5–2 j |
Total : 19,5–31,5 jours. Point sur captures après A, après B, puis après chaque jalon.

## 9. Points à valider
1. Ce brief et le découpage : je fais A puis B, et je m'arrête pour tes retours sur captures avant C.
2. Intérieurs : le jeu n'a qu'un logement accessible (le studio) et pas de planque. Pour l'appartement de Yanis : (a) je soigne le balcon et la portion d'intérieur visible par la porte-fenêtre (recommandé, aucun ajout de gameplay), ou (b) je crée un intérieur accessible (nouvelle zone, hors phase 1).
3. Commerces : seule la laverie semble accessible. Je traite les autres (Café des Quais, Le Fumoir, La Terrasse) en « vue depuis la rue » (sol, parois, éclairage, premiers mètres). D'accord, ou faut-il en ouvrir un ?
4. Voiture : citadine générique sans marque, couleur bleue actuelle conservée ?
5. Sources de téléchargement : mêmes sites qu'en phase 1 (Poly Haven, ambientCG, Quaternius, KayKit). Faut-il en autoriser d'autres (ex. Sketchfab filtré CC0/CC-BY, avec crédit visible obligatoire pour CC-BY) ?
6. Budget taille : +150 Mo acceptable ?

## 10. Décisions
- Brief validé par Tony le 2026-11-27 (« Oui, valide ») avec les recommandations des points 1 à 6 : lots A puis B avant point d'étape ; balcon de Yanis + intérieur visible (pas de nouvelle zone) ; commerces autres que la laverie en vue depuis la rue ; citadine générique bleue sans marque ; mêmes sources qu'en phase 1 (pas de Sketchfab) ; +150 Mo maximum.
