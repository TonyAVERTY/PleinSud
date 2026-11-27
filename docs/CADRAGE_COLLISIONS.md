Statut : validé (2026-11-27)

# Cadrage — Collisions, hitboxes et interactions

Chantier distinct des précédents. Le gameplay (quêtes, répliques, règles) ne change pas.

## 1. Objectif
Que les collisions cessent de gêner le jeu : le joueur ne se coince pas, ne traverse rien, ne tombe pas hors du monde, et ne peut interagir qu'avec ce qu'il voit et atteint vraiment.

## 2. État des lieux (relevé dans le code, à confirmer par des tests)
- Le décor est généré par `world.gd` et `rennes.gd` : chaque boîte solide reçoit son propre `StaticBody3D` + `BoxShape3D` (pas de collision importée depuis des modèles). Les 18 PNJ glTF ont un cylindre de collision statique séparé ; le modèle animé n'en a pas.
- Le joueur est un `CharacterBody3D` (capsule) : vitesse posée directement, `move_and_slide`, sprint à 6,8 m/s (risque de traversée à bas FPS, à mesurer).
- **Interaction : pas de lancer de rayon.** `_look_thing` et `_look_target` comparent la direction du regard à des points (produit scalaire) et une distance en plan : rien n'arrête la détection → on peut probablement parler à un PNJ à travers un mur ou une porte fermée. À confirmer.
- Porte du studio : collision commutée par `collision_layer` ; fenêtres du studio : vitre fine avec collision (déjà testée) ; façades creusées récemment (pleines autour des ouvertures).
- Voiture du joueur, vans de police et marchands : volumes visibles sans collision (à vérifier).
- Métro : téléportation entre quartiers (pas de géométrie continue) : risque d'apparition dans un obstacle ou avant que le sol existe.

## 3. Périmètre
| Priorité | Contenu |
|---|---|
| Must | Outil de diagnostic : mode de test qui affiche les formes de collision, balaye le monde (grille de sondes verticales et horizontales), détecte trous, marches, formes dupliquées/décalées, passages trop étroits |
| Must | Joueur : tester et corriger le mouvement (mur en diagonale, portes, trottoirs/marches, angles étroits, caméra dans les parois en vue 3e personne, sprint à faible FPS) sans réduire globalement la capsule |
| Must | Interaction : le rayon vise le buste du PNJ et est arrêté par les murs/portes fermées (verre : voit mais ne laisse pas prendre) ; cible choisie = celle regardée, sans clignotement au bord ; objets tenus/vue main n'interceptent rien |
| Must | Zones (missions, dialogues, métro) : déclenchement unique, joueur libre de ses mouvements |
| Must | Apparitions et transitions : nouvelle partie, sorties de métro, retour au studio, chargement des 3 emplacements ; position valide sinon point libre proche, même zone |
| Should | Décor : fenêtres, portes (aller-retour, ouvertures répétées), seuils studio/rue, quais, escaliers s'il y en a ; mobilier volumineux ; détails décoratifs sans collision ; objets mobiles (porte, voiture) dont la collision suit |
| Should | PNJ : corps de collision cohérent avec le modèle animé ; gestes sans poussée ; PNJ qui pivote sans enfermer le joueur |
| Could | Réduction du nombre de corps statiques (fusion des boîtes voisines) si le budget GTX 1050 l'exige |
| Won't | Refonte visuelle, nouvelles mécaniques (pas d'accroupissement s'il n'existe pas), changement des quêtes |

## 4. Contraintes
- Pas de correction globale (capsule réduite, marges augmentées) sans mesure ; une marche qui bloque : mesurer l'obstacle d'abord.
- Formes simples pour le volume, collisions détaillées seulement pour la géométrie statique qui l'exige. Budget GTX 1050.
- Sauvegardes existantes compatibles ; essais sur copie (bac à sable de test déjà utilisé par les autotests).
- Environnement : Godot en fenêtre réelle ou headless ; pas d'outil d'enregistrement vidéo. Les tests physiques se font par code (balayages et simulations de mouvement) ; le ressenti reste à valider par toi.

## 5. Livrables et critères d'acceptation
1. Rapport d'audit reproductible (`--autotest=collisions`) : liste des défauts avec lieu, geste, résultat, cause.
2. Corrections avec test automatique pour chaque défaut bloquant (le test échoue avant, passe après).
3. Parcours de référence rejoué par script : studio → tour du lit → fenêtre → porte → rue → trottoir → façade → métro → Malo (face, côté, derrière un mur). Aucun blocage, aucune traversée, interaction impossible à travers un mur.
4. Sprint contre mur et vitre à 30, 60 et 144 FPS simulés : jamais de traversée.
5. Bilan : tableau problème / cause / correction / où vérifier ; fichiers modifiés ; parcours de 2 minutes pour toi ; liste de ce qui est testé en vrai, seulement vérifié dans le code, ou encore reproductible ; export Windows reconstruit.

## 6. Risques et hypothèses
- Certains défauts ne se voient qu'à l'œil (accrochage léger, tremblement de caméra) : mes balayages les détectent mal ; je les chercherai par simulation de mouvements en diagonale et te demanderai confirmation.
- Les affichages de formes de collision de Godot ne se capturent que dans une fenêtre réelle ; je produirai des captures, pas de vidéo.
- Corriger l'interaction (rayon avec occlusion) peut changer des comportements actuellement « permissifs » (ex. parler à un PNJ derrière une vitre) : je les signalerai.

## 7. Jalons et estimation (jours, fourchette)
| Jalon | Contenu | Estimation |
|---|---|---|
| 1 | Outil d'audit, parcours scripté, rapport des défauts | 1–1,5 j |
| 2 | Joueur : mouvement, caméra, sprint/FPS, seuils et portes | 1–2 j |
| 3 | Interaction : rayon, occlusion, choix de cible, zones à déclenchement unique | 1–1,5 j |
| 4 | Décor, mobilier, objets mobiles, PNJ | 1–2 j |
| 5 | Apparitions, métro, sauvegardes ; bilan, parcours de 2 minutes, export | 0,5–1 j |
Total : 4,5–8 jours.

## 8. À faire valider
Validé par Tony le 2026-11-27 (« Oui, validé »).
