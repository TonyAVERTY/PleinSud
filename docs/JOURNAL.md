# Journal — Kerdalu / Brume

## 2026-11-26 — Prototype v0.1
- Brief écrit à partir de la demande de Tony (`docs/BRIEF.md`).
- Projet Godot 4 / GL Compatibility créé : scène de départ `scenes/main.tscn`, décor construit en code (`scripts/world.gd`).
- Entrées : ZQSD (touches logiques, indépendant de la disposition), Tab, E, Échap.
- Décision : une seule offre acceptable, verrou `sold` posé avant le crédit pour garantir une seule transaction.
- Décision : images optionnelles chargées depuis `assets/` ; sans elles, visuels temporaires (texte 3D, pastilles).
- Test automatique des deux fins : `scripts/autotest.gd` (voir README).
- À faire : produire les 3 images, test à la main par Tony, dépôt Forgejo.

## 2026-11-26 — Menu principal, sauvegardes, paramètres, HUD (v0.2)
- Brief : demande écrite de Tony (menu 3 emplacements, pause, paramètres 4 onglets, HUD), pas de dérogation.
- Scène de démarrage = `scenes/menu.tscn`. Deux autoloads : `GameSettings` (réglages, `user://settings.cfg`) et `SaveManager` (`user://saves/slot_N.json`).
- Charte commune dans `scripts/style.gd` (anthracite translucide, texte clair, accent jaune sodium) : HUD, téléphone, menus.
- Sauvegarde : écriture atomique (.tmp puis renommage) avec relecture ; erreurs renvoyées en texte français. Données : position/orientation, crédits, stock, offre acceptée, vente faite, message lu, fin de soirée, temps de jeu.
- Cohérence au chargement : une vente terminée force stock = 0 et ne peut pas être refaite.
- Touches : actions remappables stockées par code de touche logique (ZQSD par défaut) ; Échap reste fixe (pause / fermeture).
- Audio : bus « Musique » et « Effets » créés au lancement ; sons générés en code (aucun fichier externe).
- Qualité (Compatibility) : Faible / Moyen / Élevé = MSAA, ombres du soleil, ombres des lampadaires, taille d'atlas d'ombres, brume.
- Tests automatiques dans `scripts/autotest.gd` (bac à sable `user://_test_*`, voir README).
- À faire : vérifications visuelles et manuelles par Tony, dépôt Forgejo, images 2D.

## 2026-11-26 — Images, menu, saut, FPS (v0.3)
- Images intégrées (JPG redimensionnés) : `assets/portraits/loic.jpg`, `assets/portraits/inconnu.jpg`, `assets/textures/enseigne_ker_ecume.jpg`.
- Menu principal : fond 3D (la rue de nuit, caméra lente), étirement « expand » pour supprimer les bandes de la fenêtre.
- Saut : action « Sauter » (Espace par défaut, remappable), désactivée téléphone ouvert ou en pause.
- Stats de rendu : FPS, temps d'image et appels de rendu en bas à gauche, option « Afficher les FPS » (activée par défaut) dans Interface et souris.
- À faire : retouche du décor 3D (matériaux, éclairage, façades), dépôt Forgejo.

## 2026-11-26 — Décor 3D, inventaire, vues, coups (v0.4)
- Décor : shader de surfaces procédurales (`shaders/surface.gdshader` : granite, enduit, bitume mouillé, dalles, ardoise, parquet), toits d'ardoise, fenêtres à volets, portes, cheminées, pluie (GPU), lune et étoiles, lueur sur les lumières, flaques, mobilier du studio. Pluie et lueur dépendent du préréglage graphique.
- Inventaire : 9 emplacements (`scripts/inventory.gd`), touches 1 à 9 (touches physiques, OK en AZERTY) et molette ; la vente consomme une Brume de l'inventaire et est refusée sans Brume. Sauvegardé avec la partie (anciennes sauvegardes converties).
- Objet de la case sélectionnée tenu dans la main gauche (vue 1re personne et modèle 3e personne).
- F5 : 1re personne, vue de dos, vue de face (caméra bloquée par les murs). Interaction toujours calculée depuis la tête.
- Clic gauche : coup de poing, réaction des PNJ (recul, secousse, phrase, bruit). Sans conséquence sur la vente.
- FOV réglable (60 à 110) dans Interface et souris ; action « Changer de vue » remappable.
- Piège évité : `tween.set_parallel(true)` puis `chain()` ne déplaçait rien ; utiliser `parallel()`.

## 2026-11-26 — Objets, sommeil, vie, combats (v0.5)
- Départ les mains vides : la Brume et les clés sont à ramasser sur la table du studio ([E] « Ramasser »). Objets ramassés sauvegardés (`picked`), anciennes sauvegardes converties.
- Sommeil : lit du studio, uniquement la nuit (20 h à 6 h). Passe la nuit (fondu), jour +1, réveil à 07:00, vie pleine, lumière du jour. Horloge : 1 minute de jeu = 1 seconde réelle, lumière jour/nuit selon l'heure.
- Vie : 10 cœurs, par demi-cœur, barre au-dessus de l'inventaire, flash rouge quand on est touché. Sauvegardée.
- Combats : coup de poing sur un PNJ = 1 chance sur 10 qu'il s'énerve (il poursuit et frappe, 0,5 cœur par coup), 1 chance sur 100 qu'il sorte un couteau (alors 2 cœurs par coup). Il se calme après 25 s ou si on s'éloigne à plus de 20 m. Vente impossible pendant la colère.
- Mort : on perd 10 % de l'argent (au moins 1 crédit si on en a), puis réveil dans le studio le lendemain matin, vie pleine.
- Décision : le couteau est interprété comme « le PNJ devient armé et ses coups valent 2 cœurs ».

## 2026-11-26 — Campagne « Plein Sud », jalon 1 : ouverture (v0.6)
- Cadrage validé (docs/CADRAGE.md, docs/BRIEF_PLEIN_SUD.md). Précision : loyer mensuel (430 €, fin du jour 5 puis tous les 30 jours) ; objectif principal : 1 000 000 € pour partir dans le Sud.
- Données d'équilibrage dans `scripts/balance.gd`, règles dans `scripts/campaign.gd` (sans dépendance à la scène).
- Réveil dans le lit à 07:30, solde −50 €, deux notifications (banque, Yanis) lisibles dans l'ordre libre, volets à ouvrir, ordinateur (comptes), bac de culture (première récolte de 10 unités, replantation 20 €, 2 jours de pousse).
- Objectif de loyer calculé depuis le solde réel (480 € au départ, dépenses comprises). Demandes quotidiennes de Loïc et de l'inconnu (2 unités chacun, 60 € et 70 €).
- Loyer manqué : retard, 40 € de frais, 3 jours de délai ; deuxième échec : Yanis avance la somme (dette + amitié −2), pas de game over. Prélèvements idempotents.
- Téléphone : onglets Demandes, Messages, Banque ; appel à Yanis (1 par jour). Sauvegarde : bloc `camp` avec valeurs par défaut pour les anciennes sauvegardes.
- Ancienne soirée unique (bilan, fin) retirée ; tests réécrits (intro, rent, sale, persist…).
- À faire : jalon 2 (Rennes, métro, bus STAR à vérifier en ligne), puis jalons 3 à 6.

## 2026-11-26 — Campagne « Plein Sud », jalon 2 : Rennes (v0.7)
- Quatre quartiers : Gares (rue du studio + parvis, panneau des départs, annonces de gare 5 min avant un départ, patrouille de deux agents dès le jour 1), Charles-de-Gaulle (esplanade ; marché de 12 h à 17 h, concert le soir), République (quais, pont sur la Vilaine, foule, arrêts de bus), Sainte-Anne (place, façades à colombages, terrasses, église fictive). Commerces fictifs (Café des Quais, Le Fumoir). Zones affichées une à une (`scripts/rennes.gd`).
- Métro (`scripts/transit.gd`) : ligne a Gares → CDG → République → Sainte-Anne, ligne b Gares → Saint-Germain → Sainte-Anne, dans les deux sens ; Saint-Germain est annoncé sans descente ; correspondances à Gares et Sainte-Anne. Ticket 2 € (le ticket STAR coûte environ 1,70 €, non confirmé), 3 min de jeu par station, fondu, arrivée à pied devant la station. Le solde peut passer sous zéro.
- Bus : seuls des relevés publics sont affichés (République : lignes de nuit N1 à N5 ; Charles-de-Gaulle : lignes 55, 56, 59). Je n'ai pas pu confirmer de liaison entre ces quartiers sur un plan STAR : aucune liaison en bus n'est jouable pour l'instant (`BUS_LINKS` vide, moteur prêt, activé seulement pour une liaison `verified`). À faire : Tony fournit le plan STAR ou valide des liaisons.
- Patrouille : dialogue neutre au jour 1, compteur `police_seen` sauvegardé (paliers de pression au jalon 4).
- Sauvegarde : le quartier est déduit de la position (position invalide → retour au studio).
- Tests : mode `transit` (tracés, deux sens, ticket, temps, quartiers, sauvegarde, patrouille, minuit en métro) ; mode `zones` pour les captures. Tous les anciens modes passent.
- Non vérifié : performances sur la GTX 1050, ressenti de marche, sons d'ambiance (non ajoutés).
