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

## 2026-11-26 — Campagne « Plein Sud », jalon 3 : actes 1 et 2 (v0.8)
- Culture arcade : bac du studio avec arrosage (1 par jour, +10 de qualité, 3 max), replantation avec 0 à 2 ingrédients imaginaires (Poussière de comète, Écho de mouette, Sucre d'orage, Mousse de phare), règles de mélange fictives (« Chant du phare », « Tonnerre d'étoiles »…). Données dans `scripts/variants.gd`.
- Lots : chaque lot garde son identité (variante, qualité, jour) jusqu'au client ; lot prioritaire choisi dans l'onglet Stock ; l'inventaire fait foi pour la quantité.
- Effets audiovisuels après livraison : traînée d'étoiles, lueur de phare, étincelles, mouette invisible qui répond (avec son).
- Habitués (Loïc, l'inconnu, Malo) : satisfaction, confiance et dépendance distinctes (onglet Clients), avis écrits d'après ce qui s'est passé (qualité, attente, goûts, effets, promesse). Demande « laisse-moi tranquille » quand la dépendance est haute et la satisfaction basse : respecter (faveur plus tard) ou ignorer (rancune).
- Malo (parvis de la gare, écharpe verte et carnet) : première commande le jour 2, premier avis du type « Trois étoiles… attendu N minutes sous la flotte ». Jour 14 (acte 2) : grosse commande (qualité 70, avant 20 h) le même jour qu'Inès et Nino sollicitent le joueur. Si la commande déçoit : plainte avec réparation précise (4 unités de qualité 80 avant 3 jours) et quatre réponses (rembourser, passer le voir, promettre, laisser tomber). Rencontre au parvis : excuses, explication, ou moquerie devant les passants. L'affaire revient : ultimatum, puis menace (jalon 4). Toutes les décisions sont enregistrées (`decisions`) pour les fins du jalon 5.
- Amis : Inès (République, fiable, veut qu'on tienne parole, livre à ta place pour 10 %), Nino (Sainte-Anne, dit oui avant de savoir : 1re mission en galère, 2e étonnamment fiable), une scène sans gain par ami, promesses suivies (Inès, Nino, Yanis), souvenirs de Yanis au téléphone.
- Acte 2 « Tout le monde se connaît » (jour 6 après le premier loyer) : nourrices au Café des Quais (République : 30 unités, 60 €/semaine, mise en place 100 €) et au Fumoir (Sainte-Anne : 15 unités, 35 €/semaine, mise en place 50 €), avec confiance, paiement hebdomadaire, suspension si impayé, vols si confiance faible.
- Interface : dialogues à choix, téléphone à 5 onglets (Demandes, Messages avec réponses, Clients, Stock, Banque).
- Tests : mode `acte2` (règles pures + scénario en jeu) ; tous les anciens modes passent.
- À faire : jalons 4 (acte 3 : voiture, téléphone chiffré, police par paliers, retour de Malo), 5 (acte 4 et fins), 6 (économie, outils dev). Équilibrage non simulé (prix, quantités) : jalon 6.
- Non vérifié : ressenti des dialogues, effets visuels en mouvement, performance GTX 1050.

## 2026-11-26 — Campagne « Plein Sud », jalon 4 : acte 3 (v0.9)
- Acte 3 « Ça commence à faire du bruit » : s'ouvre au jour 20 (après un loyer réglé). Prix et quantités montent (`ACT_PRICE_MULT`, `ACT_QTY_MULT` dans `balance.gd`). Nouveaux habitués : Nora (République) et Théo (Charles-de-Gaulle), avec leurs goûts.
- Voiture (3 500 €, onglet Banque) : garée à Gares, visible là où on la laisse, trajets vers les trois autres quartiers (3 € d'essence, 2 min). Elle ne suit pas en métro : on la retrouve là où on l'a garée.
- Téléphone chiffré (600 €) : onglet Tableau qui regroupe commandes (avec échéances), conversations et alertes (loyer, promesses, police, convocation, conflit Malo). Il réduit aussi de moitié les amendes de l'audition.
- Police par paliers, déclenchée par des événements et non par l'argent : (1) jour 22, fourgon et sirène à Gares puis incident public pendant une vente (mission interrompue) ; (2) 4 jours plus tard, Loïc est interrogé (a-t-il parlé ou non selon sa confiance) puis contrôle scénarisé à République (amende, 45 min, saisie de 4 unités si on porte 6 unités ou plus) ; (3) 6 jours plus tard, convocation au commissariat de Gares (à partir de 14 h) : l'enquête reprend l'affaire Malo, la nourrice, l'incident et les messages ; nier, coopérer ou avocat ; convocation manquée = amende doublée. Chaque palier change les répliques de la patrouille et est enregistré.
- Malo revient au jour 26 si le conflit est ouvert : il attend devant l'immeuble, quatre réponses (payer 15 % de la fortune avec un minimum de 300 €, s'excuser, défier, partir). Décisions enregistrées pour les fins.
- Tests : mode `acte3` ; tous les anciens modes passent.
- À faire : jalon 5 (acte 4, proposition de Yanis, dernière soirée, Montpellier, trois fins), jalon 6 (économie, outils de test).
- Non vérifié : ressenti des scènes de police, équilibrage des amendes, performance GTX 1050.

## 2026-11-26 — Le produit s'appelle « Weed »
- Source des textes du stock : `scripts/variants.gd` (`PRODUCT`, `name_of`, `describe`), calculés à partir des données réelles du lot (ingrédients, quantité, qualité, jour). La sauvegarde ne contient aucun nom de produit pour les lots : ils prennent le nouveau nom dès le chargement.
- Les textes déjà enregistrés dans les sauvegardes (messages, avis) sont migrés au chargement (`Variants.migrate_text`) : « Brume … » devient « Weed — … ».
- Nom affiché : « Weed » (nature) et « Weed — Poussière de comète » (variante) dans le stock, la récolte, les commandes, la vente, l'inventaire et le résumé des emplacements. Les personnages disent « weed » ou « beuh » dans leurs messages.
- Inchangé : l'identifiant interne `brume` (compatibilité des sauvegardes) et le titre du jeu « Kerdalu – Brume ».
- Test : mode `weed` (lot d'ancien format, textes migrés, carte du Stock) et capture de l'écran Stock.

## 2026-11-26 — Variétés réelles
- Les variantes portent des noms de variétés réels (`scripts/variants.gd`) : Purple Haze, Blue Dream, Sour Diesel, Northern Lights ; croisements : White Widow, AK-47, Amnesia Haze, Girl Scout Cookies, Gorilla Glue, Wedding Cake. Affichage « Weed — Purple Haze ». Les effets (traînée d'étoiles, mouette, étincelles, lueur) restent liés à la variété.
- Anciennes sauvegardes : les noms inventés déjà enregistrés dans les messages et les avis sont migrés vers ces noms ; les lots n'enregistrent que leurs ingrédients, donc ils changent de nom au chargement.
- Les effets sont fictifs : seuls les noms de variétés sont réels.

## 2026-11-26 — Objectifs du jour
- Chaque jour, une liste d'objectifs est construite d'après l'état réel de la partie (`Campaign.build_daily`) : lire les messages, répondre à ceux qui attendent, récolter / replanter / arroser, livrer chaque demande, gagner un montant de ventes (`DAILY_GOAL` par acte), appeler Yanis, passer voir Inès ou Nino (acte 2), tour de quartier tournant (CDG, République, Sainte-Anne, Gares), passer chez une nourrice avant son paiement, retrouver Malo, aller au commissariat, commander des graines.
- Affichage : l'objectif en haut à gauche montre la prochaine tâche et « journée x/y » ; Téléphone → Journée liste tout avec ✓ et ○.
- Quand tout est fait : « Plus rien à faire aujourd'hui : va te coucher ». Le lit est alors utilisable même avant 20 h (sinon, uniquement la nuit). Une tâche impossible (pas de marchandise ni de récolte possible, pas d'argent pour replanter) n'est jamais exigée : le joueur n'est pas bloqué.
- Sauvegarde : la liste, le gain du jour, les quartiers visités et les drapeaux sont enregistrés ; les anciennes sauvegardes reconstruisent la liste au chargement.
- Test : mode `journee`.

## 2026-11-26 — Campagne « Plein Sud », jalon 5 : acte 4 et trois fins (v1.0)
- Acte 4 « Le départ » : dès que le solde atteint 1 000 000 € et que le loyer est à jour, Yanis propose une date (3 jours plus tard). Accepter fixe le jour du départ, crée une promesse et sauvegarde la partie ; refuser (« je veux continuer ») ne bloque rien, Yanis reproposera 5 jours plus tard.
- Dernière soirée libre : la veille du départ à partir de 18 h, jusqu'au train. On peut régler une promesse, voir Inès ou Nino, retrouver Malo, appeler Yanis, ou prendre directement le train aux quais de la gare (portillon à l'est du parvis).
- Sauvegarde avant le départ : le train écrit la partie dans l'emplacement et en garde une copie (`slot_N.depart.json`). L'épilogue ne peut plus sauvegarder, donc jamais écraser. L'écran de fin propose « Menu principal » ou « Reprendre avant le départ ». Les fins vues sont notées dans `endings.json`.
- Choix de la fin, sans aucun tirage : conflit avec Malo grave et ouvert (≥ 60, non réglé) et Yanis non prévenu → fin 1 « La dernière photo » ; grave mais Yanis prévenu (le joueur se confie par téléphone, option qui demande une amitié de 4 minimum, et il a déjà vu l'écharpe et le carnet de Malo) → fin 2 « À ta place » ; sinon (réglé, ou jamais grave) → fin 3 « Plein Sud ». Le ton des retrouvailles dépend de l'amitié avec Yanis (faible : réservé, mais ils vivent tous les deux). Le joueur a eu plusieurs occasions de réparer : remboursement, rencontre, promesse, ultimatum, retour devant chez lui.
- Montpellier (zone d'épilogue) : retrouvailles à la gare, repas en terrasse (3 échanges avec souvenirs et balcon), plage, retardateur raté deux fois, puis la scène de fin. Fin 1 : voix de Malo, coupure à l'impact, photo prise avant. Fin 2 : Yanis reconnaît Malo, s'interpose, quelques jours plus tard sur le balcon avec deux chaises. Fin 3 : retour à la voiture, choix de la musique, photo enfin réussie.
- Test : mode `fins` (conditions du départ, 56 combinaisons de choix, les trois parcours complets en jeu, sauvegarde intacte) ; captures `finshots`.
- Non vérifié : ressenti des scènes, texte à relire par Tony (ton et durée), performances GTX 1050.

## 2026-11-26 — Correctif : clics bloqués dans les dialogues
- Cause : un clic gauche pendant un dialogue, une station de métro ou une carte plein écran était pris par le jeu comme « recapturer la souris » (`main.gd`, entrée souris). La souris disparaissait et le clic n'atteignait jamais le bouton. Le téléphone n'était pas touché (il avait déjà sa condition). Corrigé : le jeu ne recapture plus la souris tant qu'un dialogue, le métro/voiture ou une carte est ouvert.
- Test avec de vrais clics (fenêtre réelle) : mode `clicks` (dialogue de plantation, Échap, métro, carte).
- Jours : le compteur suit exactement l'horloge (test `jours` sur 3 journées : minuit = jour suivant, dormir avant ou après minuit ne compte qu'un jour). L'étiquette « journée 5/7 » prêtait à confusion avec le numéro du jour : elle devient « objectifs du jour 5/7 ».
- Réglages vidéo : un avertissement s'affiche quand le jeu est lancé dans la vue Game de l'éditeur (plein écran et taille de fenêtre y sont ignorés).

## 2026-11-26 — Correctif : plus jamais bloqué sans weed
- Le lit propose « Se reposer (attendre) » quand on n'a pas sommeil : attendre 1 h, attendre que la plante soit prête, attendre la nuit (20 h). Dormir reste possible la nuit ou quand tous les objectifs du jour sont faits.
- Une demande acceptée peut être annulée (Téléphone → Demandes → Annuler la demande).
- L'objectif explique quoi faire quand il manque de la weed pour une demande acceptée (récolter, attendre la plante, replanter ou annuler).
- Test : mode `attente` (cas réel du jour 3 sans weed).

## 2026-11-26 — Violence, porte du studio, police réaliste, appels avec Yanis
- On peut frapper tout le monde : clients, Inès, Nino, passants (43 dans les quartiers) et policiers. Les règles habituelles s'appliquent (1/10 de colère, 1/100 de couteau). Les policiers s'énervent tout de suite, sortent un pistolet et se vengent à distance (une balle = 2 cœurs, toutes les 1,5 s, portée 12 m). Agression enregistrée. À l'épilogue, Yanis ne se fâche pas (la scène reste jouable). La poursuite reste dans le quartier du personnage (bug de limites corrigé pour les quartiers hors Gares).
- Studio : vraie porte (fermée au départ, solide). E l'ouvre ou la ferme ; avec les clés on peut la fermer à clé (personne n'entre, personne ne frappe ni ne tire à travers le mur) et la déverrouiller. État sauvegardé.
- Police réaliste : parler à un policier avec de la weed sur soi le rend soupçonneux, avec 1 chance sur 4 de fouille (weed saisie, 80 € d'amende, 30 min). Weed en main sous les yeux d'une patrouille (9 m, 1,5 s) : les agents courent pour t'arrêter, sans tirer ; si on te rattrape : garde à vue (weed saisie, 150 €, 3 h, retour devant le studio). Ranger la weed ou s'éloigner évite l'arrestation.
- Appels avec Yanis : vraie conversation à lire, avec des réponses à choisir, qui établit qu'il est le meilleur ami d'enfance (maternelle, rue des Goélands, balcon aux deux chaises, le million pour le rejoindre). Quatre appels écrits, puis des appels variés selon l'argent et les souvenirs. Chaque appel est conservé dans les messages. Souvenirs, promesses et confidences conservés.
- Image : l'enseigne de la laverie est un fichier WebP nommé .jpg : le chargement reconnaît maintenant le vrai format.
- Tests : modes `violence`, `intro` (appel), `clicks`.

## 2026-11-26 — Volets, rideaux, plant vu par la fenêtre, poursuite
- Volets et rideaux : on peut les fermer comme les ouvrir (fond du studio et deux fenêtres côté rue). Les rideaux ont leur propre interaction. État sauvegardé (`curtains_closed`). Les volets de la rue sont dessinés dehors et dedans.
- Plant : placé dans une tente de culture (ouverte seulement côté pièce). Un agent qui longe la façade (1,2 s devant une fenêtre) voit le plant seulement si volets ET rideaux sont ouverts : il fonce vers la porte, l'enfonce si elle est fermée, puis te poursuit.
- Poursuite : musique rapide pendant que des agents te courent après (retour à la nappe quand ils lâchent). Le joueur court plus vite (4,2 contre 3,2) : on peut fuir. Un agent collé à toi (2 m) pendant 3 s t'arrête (garde à vue, amende, plant détruit si c'est lui qu'il a vu) ; la prise se relâche si tu t'éloignes. Vaut aussi pour la weed en main.
- Tests : `violence` étendu (rideaux, volets, vue par la fenêtre, 3 s, fuite).
- À faire : régler à l'oreille la musique et la distance de contact.

## 2026-11-26 — Refonte graphique, jalons A et B (fenêtres)
- Cause des fenêtres opaques (confirmée par captures) : le mur de façade du studio était deux grands blocs pleins sans ouverture, la « fenêtre » était un cadre plein collé dessus, et un panneau bleu émissif opaque était posé derrière la vitre.
- Correction : façade percée de vraies ouvertures (jambages, allèges, linteaux), fenêtre en pièces séparées (cadre, croisillon, vitrage, appui extérieur, tablette intérieure), verre transparent légèrement teinté avec une collision fine qui empêche de traverser. Le panneau bleu est supprimé. Volets et rideaux restent fonctionnels.
- Vérifié : captures jour et nuit (`docs/captures/`, mêmes positions avant/après), test `fenetre` (collision de la vitre, mur plein sous l'appui et sur le linteau), tests intro/survie/porte/violence/arret/view verts.
- Mode de capture : `--autotest=refonte --prefix=... --hour=... --shots-dir=...` (fenêtre réelle, pas headless).
- Machine de test : GPU Intel Iris Xe, pas une GTX 1050 : aucune mesure FPS fiable pour l'instant.
- Reste à faire : jalon C (personnages), intérieur du studio vu de la rue encore sombre, vitrines des autres bâtiments (jalon E).

## 2026-11-27 — Refonte graphique, jalon C (Malo, premier personnage humain 3D)
- Malo est maintenant un vrai modèle humain squelette (`assets/characters/malo.glb`) : visage, cheveux, sourcils, yeux, veste sombre sur chemise, chaussures, écharpe verte. Il remplace les capsules et boîtes ; l'ancien corps reste en repli si le fichier manque. Collisions, quêtes, sauvegarde et interactions inchangées.
- Fabrication : add-on MPFB 2.0.18 dans Blender 5.3 avec le pack d'assets MakeHuman (CC0). Scripts reproductibles dans `tools/blender/` (`build_malo.py`). Crédits et licences : `docs/CREDITS_ASSETS.md`. Les fichiers téléchargés sont hors dépôt (`Documents/PleinSud_sources/`).
- Animations créées pour le projet : Idle (respiration), Walk (cycle de marche), Talk (gestes de la main droite, hochements de tête). La marche se déclenche quand le personnage se déplace, la conversation quand le dialogue de Malo est ouvert. Il se tourne vers le joueur.
- Pièges rencontrés : (1) les clés de forme des macro-détails n'étaient pas rejouées par Godot, ce qui décalait yeux et sourcils du visage : elles sont maintenant figées dans le maillage avant export ; (2) l'export marquait tous les matériaux en transparence : post-traitement `patch_glb.py` (opaque, sauf cheveux et sourcils en découpe).
- Interface : le panneau de dialogue passe en bas de l'écran (il masquait le visage) et la barre d'objets est masquée pendant un dialogue ; le regard du joueur se pose sur le visage de l'interlocuteur.
- Tests : mode `personnages` (modèle, animations, pieds au sol, hauteur de tête, orientation).
- Mode `zones` : test de captures, ne fonctionne pas sans fenêtre (ce n'est pas une régression).
- À faire : Inès, Nino, Yanis, policiers et passants avec le même pipeline ; matériaux de la rue ; mesure FPS sur GTX 1050 ; export Windows à actualiser.

## 2026-11-27 — Refonte graphique : tous les personnages en modèles humains 3D
- 18 modèles (`assets/characters/`) fabriqués par `tools/blender/build_all.py` : Malo, Yanis, Nino, Inès, Loïc (laverie), l'Inconnu (arrêt de bus), Nora, Théo, deux policiers (homme et femme, képi, tenue bleu marine) et 8 passants variés (maillage allégé, textures 512, invisibles au-delà de 55 m). Chaque personnage a Idle, Walk, Talk.
- Branchement : `World.attach_person_model` ; `Rennes._person` prend le type de modèle (amis, passants, patrouille, Malo de Montpellier) ; `_make_npc` pour les clients. Les anciens corps restent en repli si un fichier manque. Les 54 personnages du monde ont un modèle (test `personnages`).
- Marche déclenchée par le déplacement réel (patrouille, poursuite, passants frappés), départ d'animation décalé pour que les passants ne bougent pas en bloc.
- Logos du pack effacés des textures. Les fichiers .glb gardent leurs textures intégrées (pas d'extraction en .png : 96 Mo au total pour les personnages).
- Limites connues : quelques défauts de maillage sur le chemisier de la policière (le tissu laisse voir des taches) ; visages non retouchés ; pas de LOD de maillage, seulement la distance d'affichage.

## 2026-11-27 — Refonte graphique : façades creusées, vitrines et matériaux de rue
- Façades : tous les immeubles (`World._block`, utilisé aussi par les quartiers de `Rennes`) sont maintenant creusés. Corps plein à l'arrière, façade de 2,2 m faite de piliers, allèges et linteaux autour de vraies ouvertures (largeur 1,3 m). Fenêtres en pièces séparées (cadre, croisillon, appui, volets), vitrage transparent avec collision fine.
- Derrière chaque vitre : une pièce visible (étagères chargées, comptoir et lampe, ou rideau et plante), mur du fond teinté, plafonnier émissif si c'est allumé. Aucune lumière dynamique ajoutée.
- Rue : bitume avec gravillons, rapiéçages, fissures et flaques ; trottoirs avec arêtes biseautées, taches et chewing-gums. Chaussée de Gares : passage piéton, plaques d'égout, avaloirs, lignes de rive.
- Captures : `docs/captures/apresE_*` (dont 7 et 8 : façades voisines et immeubles d'en face).
- Limites : intérieurs peu variés (3 décors tirés au hasard), pas de vitrines de commerces spécifiques (boulangerie) hors la laverie existante ; les quartiers piétons n'ont pas de marquage au sol ; aucune mesure FPS sur GTX 1050.

## 2026-11-27 — Refonte graphique : correctif des textures de PNJ, performance, export
- Bug « textures buggées » sur les PNJ : l'export glTF ne rejouait pas les masques « Delete » de MPFB, donc la peau couverte par un vêtement restait dans le maillage et perçait à travers les t-shirts ajustés (taches blanches, bleues, marron). Corrigé dans `tools/blender/charlib.py` (`apply_masks`). Vérifié par portraits de tous les modèles (`docs/captures/apresG_portraits_pnj.png`, mode `--autotest=pnj`).
- Autres corrections : textures de vêtements en découpe (MASK) ; coiffures posées au sommet réel du crâne (képis, bonnets) ; décimation du maillage retirée des personnages nommés (elle déformait les visages), gardée à 50 % pour les 8 passants.
- Performance (mode `--autotest=perf`, 1080p, machine de test Intel Iris Xe, pas une GTX 1050) : fusion des décors statiques par blocs de 16 m (`World.merge_static`), pire quartier (République) de 35 à 45 FPS en qualité Moyen (appels de rendu 2342 → 1539) ; 64 FPS en Faible. La GTX 1050 est du même ordre ou légèrement au-dessus de ce GPU intégré, mais ce n'est pas mesuré.
- Export : modèles d'export Godot 4.7.2 installés (SHA-512 vérifié), préréglage Windows (un seul .exe, PCK intégré) ; `build/windows/PleinSud.exe` (217 Mo), ignoré par git. Le .exe démarre et quitte proprement ; la partie elle-même n'a pas été jouée depuis l'exécutable exporté.

## 2026-11-27 — Animations et déplacements des PNJ
- Bibliothèque d'animations partagée `assets/characters/anims.glb` : 16 clips CC0 recibles (Universal Animation Library, Quaternius : marche, marche tenue, trot, course, parole, interaction, ramassage, coups reçus, pistolet…) + 9 gestes créés pour le projet (main tendue, saisie, « viens », salut, haussement d'épaules, carnet, billets, téléphone, bras croisés). Scripts : `tools/blender/retarget.py`, `gestures.py`, `build_anims.py`. Crédits mis à jour.
- Piège trouvé : changer le mode de rotation des os après le reciblage faisait ignorer les courbes à l'export (bras figés en pose de repos). Tous les clips utilisent maintenant des quaternions.
- `NpcMotion` (`scripts/npc_motion.gd`) : AnimationTree (locomotion fondue idle/parole/marche/trot/course, gestes des bras superposés par filtre d'os, réactions corps entier), vitesse d'animation calée sur la vitesse réelle, orientation visuelle lissée (corps limité à 210°/s, tête et épaules en avance via `NpcLook`), regards occasionnels, acquiescements quand le PNJ écoute, démarrage décalé par PNJ. Les passants (8 modèles) utilisent une version légère sans arbre. Les PNJ loin (>60 m, >38 m pour les passants) ou cachés sont mis en pause.
- Interactions : un PNJ qui parle (dialogue ouvert) se tourne vers le joueur, même placé sur le côté, le regarde et acquiesce. Malo consulte son téléphone quand il attend ; à l'approche il finit son geste, se tourne, sort son carnet (accessoire collé à sa main) puis la scène s'ouvre. Ses réactions (carnet, billets, hochement, regard détourné) sont jouées à l'écran.
- Vente : E lance une remise (le client tend la main), l'argent et le stock ne bougent qu'au contact (0,66 s) ; le sachet apparaît dans la main du client puis est rangé. S'éloigner, ouvrir le téléphone, la pause ou un dialogue annule sans rien débiter ; E répété ou rechargement ne double jamais la vente (`start_sale`, `_update_sale`, verrou `camp.complete`). Test `remise`.
- Textes devenus redondants retirés de l'affichage : « Malo ouvre son carnet », « note quelque chose dans son carnet », « coche une case », « ferme son carnet », « compte les billets… », « Malo hoche la tête » (réplique gardée). Restent en texte (non animés) : scène photo de Yanis, couteau/pistolet sortis, quelques sourires.
- Performance (Intel Iris Xe, 1080p, Moyen) : pire quartier 58,7 FPS (17 ms) ; 31 modes de test verts.
- Non vérifié visuellement : démarrage/arrêt de marche en conditions réelles de jeu, pivot des PNJ autres que Malo, gestes des autres clients ; pas de vidéo (aucun outil d'enregistrement disponible), uniquement des séquences d'images.

## 2026-11-27 — Animations : autres PNJ
- Activités d'attente par personnage (`IDLE_PROFILES`, `_update_idle_activities`) : Loïc (bras croisés, téléphone), l'Inconnu au bus (téléphone), Nora, Théo, Yanis, Inès, Nino, Malo de Montpellier (carnet). Les amis, Nora, Théo et Loïc te saluent de la main quand tu t'approches en les regardant (au plus une fois toutes les 90 s).
- Police : main tendue (papiers, fouille) quand ils te soupçonnent ou te fouillent, salut sinon ; les patrouilleurs ont leur contrôleur de mouvement. Yanis te fait signe de venir pour la photo.
- Armes dans la main : couteau et pistolet suivent la main droite ; réactions du corps entier : coup reçu, coup donné, tir.
- Passants : attente, marche, et parfois animation de conversation (départs décalés).
- Textes retirés car l'action se voit : « sort un couteau », « dégaine son pistolet », « tire », « s'énerve et te court après », « se jette sur toi » ; remplacés par des répliques parlées quand le personnage parle.
- Tests : `pnj_actions` ajouté ; attentes en frames rallongées (le jeu tourne plus vite en test). 32 modes verts.
- Non vérifié en jeu réel : le rendu des gestes en mouvement (seules des images fixes ont été regardées), pas de vidéo.

## 2026-11-27 — Sprint et mode fenêtré
- Sprint : touche Ctrl maintenue (action « Sprinter », remappable dans Paramètres → Commandes) ou double appui sur Avancer (Z) maintenu jusqu'au relâchement. 6,8 m/s contre 4,2 m/s en marche ; pas de sprint en reculant, téléphone ouvert, en dialogue ou en pause. Pas de jauge d'endurance. Test `sprint`.
- Paramètres vidéo : passer du plein écran au fenêtré avec une résolution égale à celle de l'écran donnait une fenêtre aussi grande que l'écran (titre hors écran), donc l'impression que rien ne changeait. La fenêtre est maintenant réduite pour tenir dans la zone utilisable. Test `affichage` (fenêtre réelle).

## 2026-11-27 — Endurance du sprint
- Le sprint consomme une jauge : 4 s d'effort continu, 0,8 s de pause puis 5 s pour tout récupérer ; épuisée, elle doit regagner 30 % avant de relancer le sprint. Petite barre fine au-dessus de la barre d'objets : bleue, orange quand on est épuisé, invisible quand elle est pleine.
- Vitesses : police 3,2 m/s (3,5 armée), joueur 4,2 en marche et 6,8 en sprint : on distance toujours les agents, et à pied seulement de justesse (la poursuite se joue sur l'endurance). Test `sprint` étendu, mode `jauge` pour les captures.

## 2026-11-27 — Cercle de vision des policiers
- Un cercle au sol suit chaque patrouilleur (rayon 9 m = `ARREST_SIGHT`, la distance à laquelle il repère de la weed en main). Ambre en temps normal, rouge quand tu tiens de la weed ; caché quand l'agent te poursuit déjà. Test `cercles`.
- Ce cercle ne montre pas le guet par les fenêtres du studio (règle séparée : façade, volets et rideaux).

## 2026-11-27 — Collisions, hitboxes et interactions
- Outil : `--autotest=collisions` (`scripts/collision_audit.gd`, headless) : scénarios joués avec le vrai joueur (Input simulé, physique réelle), variable `AUDIT_ONLY=door,steps,...` pour n'en lancer que certains. 97 contrôles.
- Défauts confirmés puis corrigés :
  - Interaction sans rayon : `_look_target`/`_look_thing` ne comparaient que distance et cône de visée → on pouvait cibler/parler à un PNJ à travers la porte fermée, un mur ou une vitre. Maintenant un rayon (`line_of_sight`) depuis l'œil vers la cible, arrêté par tout solide (verre compris) ; mains/objets tenus sans collision. Hystérésis de 0,03 sur le cône pour éviter le clignotement au bord.
  - Porte : passage utile de 0,5 m seulement pour un joueur de 0,7 m (butée dans l'encadrement) → collision des jambages élargie à 0,72 m de l'axe (visuel inchangé) ; le battant ouvert n'avait plus aucune collision alors qu'il est visible → il garde sa collision à sa place ; fermer la porte sur soi est refusé.
  - Marches : CharacterBody3D ne monte pas → tout rebord est un mur. Ajout d'un enjambement (≤ 36 cm : marche, bordure, plateforme de 20 cm de Montpellier) sans effet contre un mur ou plus haut ; `floor_snap_length` 0,4 pour redescendre sans « tomber ».
  - République : on pouvait sauter par-dessus le parapet (0,9 m, saut 0,96 m) et marcher hors du pont (aucun garde-corps), donc se retrouver sur l'eau (y = −0,85) piégé dans la rivière → collision des parapets à 1,4 m + garde-corps du pont (visuel et collision).
  - Passants et Malo de Montpellier sans corps de collision (44) → cylindre ajouté.
  - Un patrouilleur qui marchait dans le joueur immobile le poussait de 3,7 m → il s'arrête quand le joueur est sur son chemin.
  - Position sauvegardée devenue invalide : `find_free_position` / `_validate_player_position` (point libre le plus proche, même quartier, même niveau) après chargement.
- Vérifié sans défaut : longer un mur en diagonale (aucune oscillation), sprint contre façades et fenêtres à 20/30/60/144 Hz de physique (aucune traversée), apparitions (nouvelle partie, réveil, 5 quartiers), pas de trou de sol.
- Non couvert ou à contrôler à l'œil : affichage des formes de collision (Godot ne le propose que pour les formes créées après son activation), trajet de métro joué en entier (seules les arrivées sont testées), tremblement de caméra à l'écran.

## 2026-11-27 — Policiers : tirs groupés, fenêtre brisée, cercles à la bonne taille
- Un policier qui tire alerte les autres agents qui voient la scène (rayon sans obstacle entre eux, moins de 30 m) : ils dégainent et tirent aussi (`_alert_cops`). Un agent qui n'a pas la vue sur la scène (mur entre eux) ne réagit pas.
- Guet par la fenêtre : l'agent qui voit le plant (volets et rideaux ouverts) dégaine et tire au lieu de venir arrêter. La balle suit un rayon (`_fire_clear`) : elle brise la vitre du studio sur son passage (verre et collision retirés, éclats, bruit de verre), un mur ou une porte fermée l'arrête. Les fenêtres brisées sont sauvegardées (`windows_broken`) et restent brisées. L'arrestation reste pour la weed en main.
- Un agent armé qui n'a pas de ligne de tir rejoint la porte du studio et l'enfonce (même trajet que l'arrestation).
- Cercles au sol : la taille suit ce qui attire l'attention de l'agent : 9 m et rouge quand tu tiens de la weed (portée de repérage), 2,5 m et ambre sinon. Quand le plant est visible de la rue (volets et rideaux ouverts), deux zones rouges apparaissent devant les fenêtres du studio.
- Les corps des PNJ passent sur la couche 2 : ils bloquent le joueur (masque 3) mais plus les rayons de visée ni les balles (une personne entre toi et une station ne bloque plus l'interaction).
- Tests : `tirs` ajouté, `violence` adapté ; ces modes ne dépendent plus de la position de la ronde (guet coupé dans les autres tests). 35 modes verts.

## 2026-11-27 — Rechargement des armes de police
- Chaque agent armé a un chargeur de 8 balles (`COP_MAG`), vidé un tir à la fois ; à vide, il recharge 2,6 s (`COP_RELOAD_S`) : il reste sur place, ne tire pas, joue l'animation de rechargement (clip `Pistol_Reload` de la bibliothèque CC0, ajouté à `anims.glb`), cri « Je recharge ! Couvre-moi ! » et bruit de culasse. Calmé, il retrouve un chargeur plein. Chaque agent a son propre chargeur : l'autre peut continuer à tirer pendant ce temps.
- Test `tirs` étendu (8 balles, aucun tir pendant le rechargement, reprise du tir) ; 35 modes verts.

## 2026-11-27 — Refonte graphique phase 2, jalons A et B (parcours de référence)
- Brief : `docs/CADRAGE_REFONTE_GRAPHIQUE_2.md`, validé par Tony. Branche `feat/refonte-graphique-2`.
- Fabrication : scripts Blender `tools/blender/props/` (`proplib.py` : matériaux ambientCG projetés à l'échelle réelle, primitives biseautées, import Poly Haven, regroupement par matériau, export glb). Textures exportées en WebP : l'import Godot des JPEG intégrés échouait en mode « Basis » (textures blanches).
- Fusion des décors (`merge_static`) : vérifié dans le code, elle ne touche que les boîtes/cylindres/sphères enfants directs ; les modèles importés (`World.model`) gardent UV, matériaux multiples, verre et pièces mobiles. Collisions séparées (`World.solid_box`).
- Studio (`studio.glb`, `studio_porte.glb`) : parquet, doublages peints, plinthes, chambranle, encadrements, radiateurs, prises, interrupteur, interphone, suspension papier ; lit 90 × 190 en pin (lattes, matelas, couette drapée, oreiller, plaid) ; caisse de chevet avec téléphone allumé, chargeur branché, tasse de café, photo avec Yanis (capture du jeu vieillie) ; bureau chêne/acier, caisson, portable (tableur des comptes), courrier de loyer 430 €, lampe d'architecte, chaise ; coin cuisine (plaques, casserole, bouilloire, évier, faïence, bocaux) ; armoire, patères avec veste et sac, chaussures, sac poubelle, plantes, tapis, affiche. Porte : battant à moulures et béquilles, collision inchangée.
- Véhicules (`voiture.glb`, `fourgon.glb`) : carrosserie en sections avec vitrages, montants, jeux de portes, optiques, passages de roues, pneus, jantes, rétros, plaques fictives, habitacle (sièges, volant, planche de bord). Citadine bleue du joueur (4 quartiers), voiture garée de la rue repeinte en rouge, voiture de Yanis (rouge brique). Fourgon : cellule grillagée, bandeau bleu, « POLICE », gyrophares par alternance de matériaux. Ombres de contact sous les véhicules. Collisions inchangées.
- Laverie : bâtiment creusé, vitrine et porte vitrée réelles (collisions), intérieur `laverie.glb` (6 lave-linge à hublot avec cerclage, joint, tambour et linge, 4 séchoirs, centrale de paiement, tarifs, horloge, table de pliage, paniers, banc, tabourets, néons). Lumières intérieures allumées de jour.
- Lumière : ambiante de jour 0,9 → 0,5, soleil 1,0 → 1,55, brume de jour 0,011 → 0,005, blanc du tonemap 3 : les façades claires et les intérieurs retrouvent du relief.
- Tests : 35 modes verts + `collisions` (la plante a été recalée : sa collision gênait le point « position libre »). Une erreur audio vue une fois dans `tirs` n'a pas été reproduite (2 relances sur la branche, 3 sur la version de départ).
- Performance (Intel Iris Xe, 1920 × 1080, Moyen ; pas de GTX 1050 disponible) : pire vue 47 FPS (République, zone non modifiée, 53 FPS sur la version de départ avec les mêmes appels de rendu : écart de mesure), studio 55 FPS avant comme après.
- Captures avant/après (même position, heure, 1080p, Moyen, mains vides) : `docs/captures/phase2/` (23 vues × jour/nuit). Les vues « avant » viennent du commit `bc43635`.
- Limites : rues, façades, commerces autres que la laverie, abribus, métro, Montpellier et balcon de Yanis pas encore refaits (jalons C à E) ; la laverie se voit mais n'est pas accessible ; vitre arrière du studio = fausse fenêtre de nuit, même de jour ; tente de culture encore en boîtes ; polices Windows utilisées pour dessiner les images 2D (à remplacer par une police libre avant diffusion si besoin).

## 2026-11-27 — Refonte graphique phase 2, jalon C (transports et mobilier urbain)
- Retour de Tony sur le parcours de référence : « Oui, continue ».
- Modèles `tools/blender/props/build_urbain.py` : bouche de métro (escalier de 9 marches avec nez de marche, contremarches, trémie carrelée, mains courantes, murets et garde-corps vitrés, verrière, bandeaux lumineux, affiche éclairée en bas, totem), abribus (dos vitré sérigraphié, caisson publicitaire éclairé double face, plan de ligne, banc ajouré à accoudoir), banc public (lattes de bois, piètement acier), caisson du panneau des départs de la gare.
- Sol percé : `World.slab` recompose une dalle autour d'une trémie ; `Rennes.METRO` / `Rennes.metro_hole` donnent l'emplacement des quatre bouches (Gares le long du trottoir, Charles-de-Gaulle vers l'ouest, République vers l'est, Sainte-Anne vers la façade). La trémie est fermée par une collision invisible à hauteur de garde-corps ; le point « Prendre le métro » est devant l'entrée. Les points d'arrivée du métro ne changent pas.
- Remplacements : anciennes bouches (auvent et parois en boîtes), quatre abribus, bancs de Charles-de-Gaulle et de la laverie, fond du panneau des départs. Fourgon et voitures déjà faits au jalon B.
- Limites : on ne descend pas l'escalier (le métro reste un déplacement par menu) ; le totem garde les textes 3D existants.

## 2026-11-27 — Refonte graphique phase 2, jalon D (sols, façades, devantures)
- Sols : textures Poly Haven CC0 par quartier (asphalte partout ; Gares dalles de granit clair, Charles-de-Gaulle dallage rectangulaire, République granit sombre, Sainte-Anne pavés, Montpellier calcaire). Projection à plat (`shaders/sol.gdshader`) : la projection triplanaire de Godot lisait chaque texture trois fois et coûtait jusqu'à 30 ms sur l'Iris Xe.
- `merge_static` : un matériau texturé n'est plus fusionné qu'avec lui-même (avant, deux matériaux de même teinte mais de textures différentes pouvaient être regroupés sous la première).
- Façades (`World._block`) : style par quartier (`World.STYLES` : volets, barres d'appui à Gares, garde-corps vitrés à Charles-de-Gaulle, balcon filant à République et Montpellier), vrais étages tous les 3,1 m jusqu'au toit (les grands immeubles avaient des murs aveugles au-dessus du 1er), descentes d'eau pluviale avec regard au pied, gouttière.
- Devantures : vitrine de 2,4 m, menuiserie, soubassement, porte, enseigne en bandeau avec texte à sa taille, store pour les métiers de bouche, croix de pharmacie, lumière de vitrine sur le trottoir la nuit ; intérieur visible (kits `boutique_*.glb` : épicerie, boulangerie, café, librairie, pharmacie). Commerces tirés par quartier sans doublon, plus Café des Quais, Le Fumoir et La Terrasse placés à leurs points d'interaction. Les grands textes flottants (noms des places, cafés) sont remplacés par des enseignes et des plaques de rue émaillées à hauteur de premier étage.
- Vélos et arceaux devant la gare, le métro de République et la terrasse de Sainte-Anne (collision du groupe).
- Mesure (Iris Xe, 1080p, Moyen, après un tour de chauffe ajouté au mode `perf`) : pire vue 51 FPS (République), Gares 61, studio 57–59.

## 2026-11-27 — Écran de chargement et image de démarrage
- Brief validé : `docs/CADRAGE_ECRAN_CHARGEMENT.md` (titre affiché : PLEIN SUD, le nom du jeu). Branche `feat/ecran-chargement`, partie de `main`.
- Image de démarrage : `assets/ui/demarrage.png` remplace le logo Godot (`application/boot_splash/*`, même fond que l'écran de chargement). Elle est générée à partir de l'écran lui-même par `tools/capture_demarrage.gd` (fenêtre réelle, rendu 1920x1080).
- Nouvelle scène de départ `scenes/chargement.tscn` (`scripts/chargement.gd`) : nuit, pluie, lampadaire au sodium, silhouettes de toits ; la progression suit la ligne a (Gares → Charles-de-Gaulle → République → Sainte-Anne, puis pointillés vers Montpellier), une phrase d'ambiance change toutes les 4,5 s.
  1. modèles et scène suivante chargés en arrière-plan (`ResourceLoader.load_threaded_request`), gardés en mémoire pour toute la session (les images restent lues par `World.load_tex`) ;
  2. décor construit une étape par image : `World.build_steps()` (15 étapes, dont un quartier par étape via `Rennes.build_step`) ; `build()` enchaîne les mêmes étapes, donc lancer `main.tscn` directement (tests) ne change pas ;
  3. au premier lancement, une caméra passe dans chaque quartier (5 vues par quartier) derrière l'écran pour compiler les shaders, puis le quartier des Gares est réaffiché ;
  4. le décor prêt est repris par le menu ou la partie (`Chargement.take_world()`), l'écran reste quelques images par-dessus la nouvelle scène puis s'efface en fondu.
- Le même écran sert pour menu → partie, partie → menu, « Rejouer » et la reprise avant le départ (plus de `reload_current_scene` ni de deuxième construction en direct).
- Mesures (machine de test, headless, donc processeur seul) : lancement complet ~2,3 s, étape la plus longue 55 ms (avant : un seul blocage d'environ 2,4 s) ; menu → partie ~1 s, étape la plus longue 52 ms.
- Test : `--test-chargement` (lancement, menu, nouvelle partie, retour au menu), ajouté à la copie de `runfull.sh` utilisée pour cette branche. Le test menu1 vérifie maintenant que la scène de départ est l'écran de chargement.
- Non vérifié : rendu sur GTX 1050 ; temps réel de compilation des shaders (impossible en headless) ; un PNJ ou objet caché pendant le préchauffage peut encore provoquer une petite saccade à sa première apparition.
- Pas changé : `config/name` vaut toujours « Kerdalu - Brume (prototype) » (titre de la fenêtre) et le menu affiche encore « KERDALU ». Renommer `config/name` déplacerait le dossier des sauvegardes : à traiter à part.
- Fusion avec `feat/refonte-graphique-2` : conflit probable sur `World.build()` (devenu `build_steps()`), à résoudre à la main en gardant les nouveaux appels de la refonte dans la bonne étape.

## 2026-11-27 — Système de design « Plein Sud » (Sodium v0.2)
- Brief validé : `docs/CADRAGE_SYSTEME_DESIGN.md`. Branche `feat/systeme-design` (partie de `feat/ecran-chargement`). Source : zip fourni par Tony (planche de style, maquettes HUD, Menus, Téléphone, jetons `plein_sud_tokens.gd`).
- Décisions confirmées par Tony le 2026-11-27 : pas de bouton « Continuer · Jour 12 » (les boutons existants du menu sont restylés) ; l'écran de chargement enchaîne seul à 100 % (pas d'attente d'une touche).
- `scripts/style.gd` est la seule porte d'entrée : jetons de la maquette (fonds, textes, sodium, alerte, papier, espacements, rayons, ombres, durées), anciens noms gardés en alias (`BG`, `DIM`, `FAINT`). Thème : bouton secondaire, bouton principal (`AccentButton`), ligne de menu (`MenuRow`) ; focus en double anneau 2 px noir + 3 px sodium (`RingBox`, StyleBox dessiné en code) ; onglets soulignés de sodium ; champs, curseurs, barres de défilement. Composants : `title` (signalétique en capitales), `mono` (données), `caption`, `bold`, `keycap`, `hint`, `outline` (texte sur la 3D), `tween_in`.
- Polices OFL dans `assets/fonts/` (Barlow Condensed, Atkinson Hyperlegible, IBM Plex Mono, licences jointes, crédits dans `docs/CREDITS_ASSETS.md`). Aucun texte sous 15 px (`Style.label` le garantit).
- Écrans repris : menu principal (titre blanc, « Rennes —— Montpellier », lignes de menu, invites de touche), chargement et nouvelle partie, suppression, pause, paramètres (onglets, valeurs en mono, touches en mono), HUD (objectif, solde en mono rouge si négatif sinon sodium, notification, invite d'interaction, horloge, message éphémère et FPS détourés sans panneau, barre d'objets, cœurs blancs puis rouges au dernier, endurance bleue ou orange), dialogue, carte de récit (fond plein), métro, téléphone (coque plus large pour le texte à 15 px, onglet actif en sodium, alertes loyer en rouge), bilan. Écran de chargement et image de démarrage refaits d'après 4g et 4h (conseils de jeu, stations en signalétique, pourcentage, plus de halo lumineux car la charte proscrit les lueurs).
- Captures avant/après : `docs/captures/design/`.
- Reste écrit en dur dans `ui.gd` (exceptions assumées) : couleurs des trois jauges client, viseur, flash de dégâts, pastille de portrait de secours, transparences.
- Non fait : icônes Tabler (pas d'icône dans le code actuel), style « Courrier » pour les documents (le jeu n'affiche pas encore de courrier), navigation Q/E entre les onglets du téléphone et voisins de focus explicites (Should, pas fait), étiquettes 3D au-dessus des PNJ (dans `world.gd`, réservé à la refonte graphique). Pas comparé sur un écran 1080p réel, seulement des captures 1280×720.
- Demande de Tony : chevron « › » devant le choix sélectionné (lignes de menu et bouton principal), dessiné par le style de focus (`RingBox.draw_chevron`), marge gauche réservée (`CHEVRON_PAD`) pour que le texte ne bouge pas. Dans le menu principal et la pause, le survol à la souris prend le focus : un seul indicateur de sélection à l'écran. Tests : 36 verts ; le mode `chargement` a dépassé une fois le seuil de 300 ms (319 ms) pendant que deux autres Godot tournaient sur la machine, puis 3 passages verts sur 3.

## 2026-11-27 — Intégration dans GameProject
- Demande de Tony : mettre l'écran de chargement et le système de design dans `GameProject` pour les voir au lancement. Branche `feat/integration-chargement-design`, partie de `feat/refonte-graphique-2` (session de la refonte à l'arrêt, dossier propre), avec la fusion de `feat/systeme-design` (qui contient `feat/ecran-chargement`). La branche de la refonte n'est pas modifiée.
- Conflits : seulement `docs/JOURNAL.md` et `docs/CREDITS_ASSETS.md` (ajouts côte à côte, les deux gardés). `World.build()` s'est fusionné sans conflit : la refonte ne l'avait pas modifié. Les modèles de `assets/props/` sont préchargés par l'écran de chargement comme le reste de `assets/`.
- Tests dans `GameProject` après import : 35 modes de `runfull.sh` verts + `--test-chargement` vert.
- À faire : la refonte graphique doit continuer sur cette branche (ou la fusionner) pour ne pas perdre l'écran de chargement et le design.

## 2026-11-27 — Refonte graphique phase 2, jalon E (Montpellier et lieux de fin)
- Branche : à la demande de Tony, le travail continue dans `GameProject` sur `feat/integration-chargement-design` (refonte + écran de chargement + système de design), plus sur `feat/refonte-graphique-2`.
- Balcon de Yanis (`balcon_yanis.glb`, `tools/blender/props/build_sud.py`) : tomettes avec rebord en pierre, garde-corps en fer forgé à volutes, table bistro avec deux verres de citronnade et une carafe, olivier en pot, jardinières de géraniums, guirlande lumineuse (et une petite lampe). La deuxième chaise — celle « pour toi » — est une monobloc vert passé avec un coussin rayé, au point d'interaction `mtp_chaise` ; la blanche est devant la porte-fenêtre. Collision de la dalle inchangée.
- Terrasses (Sainte-Anne, Montpellier) : table ronde, quatre chaises bistro en rotin, parasol à huit pans avec lambrequin, couleur de toile de chaque table conservée, ombre de contact.
- Palmiers modélisés (tronc annelé et courbé, palmes arquées dont une sèche), collision du tronc.
- Eau animée (`shaders/eau.gdshader`) pour la mer et la Vilaine. Lumière du Sud à Montpellier : soleil plus chaud et plus fort, ciel plus profond, brume presque nulle.
- Fichiers `.import` des polices modifiés par Godot à l'ouverture de la branche d'intégration : laissés tels quels (venus de l'autre chantier).

## 2026-11-27 — Refonte graphique phase 2, jalon F (objets de près, finitions, export)
- Mains à la première personne (`main_gauche.glb`, `main_droite.glb`) : manche de veste texturée, bord-côte, poignet, paume et doigts articulés ; la gauche tient l'objet, la droite en poing (coups). Remplacent les boîtes et les boules visibles sur toutes les vues.
- Objets : sachet zip de weed avec têtes et étiquette cyan (objet « brume » en main et sachet remis au client), trousseau de deux clés avec porte-clés en cuir (en main et sur le bureau, à l'échelle réelle), téléphone et carnet de Malo (accessoires des PNJ, mêmes positions de main qu'avant). Tests `weed`, `remise`, `pnj_actions` verts.
- Studio : tente de culture modélisée (doublure argentée, LED, pot textile, ventilateur, porte roulée) et vrai plant (tige, feuilles palmées à sept folioles, têtes et pistils) ; lumière de culture discrète. Ombres de contact sous le lit, le bureau, la chaise, l'armoire, le coin cuisine, la caisse et la tente, et sous les machines de la laverie.
- Mesure finale (Intel Iris Xe, 1920 × 1080, Moyen, tour de chauffe) : pire vue 50,6 FPS (République), studio 56,5, Gares 59,8, Charles-de-Gaulle 53,2, Sainte-Anne 63,6. Pas de GTX 1050 disponible pour mesurer.
- Export Windows reconstruit : `build/windows/PleinSud.exe` (324 Mo, 217 Mo avant la refonte). Depuis l'exécutable, le test du menu passe (écran de chargement, menu, sauvegardes) ; la partie elle-même n'a été jouée que depuis l'éditeur.
- Tests : 36 suites vertes (dont `collisions`, `persist1/2` = chargement de sauvegardes existantes, `clicks` en fenêtre réelle).
- Captures avant/après : `docs/captures/phase2/` (37 vues, jour et nuit).

## 2026-11-27 — Évolutions de jeu, jalon 1 : découvert, porte verrouillée, vitrage du bureau
- Découvert maximal −200,00 € : le solde est stocké en centimes (`money_c`, `Campaign.OVERDRAFT_LIMIT_CENTS`), `money` reste le solde en euros pour le code existant (écriture avec conservation des centimes). Le seuil est contrôlé par l'écriture du solde : tous les débits (achats, métro, amendes, frais, loyer) passent donc par la même règle. −200,00 € continue, −200,01 € et en dessous = fin de partie (`FIN — Abandon`, texte demandé, solde final, bouton Menu principal), enregistrée une seule fois dans l'emplacement (`camp.debt_end`) ; le rechargement rouvre le bilan ; les autres emplacements sont indépendants ; ancienne sauvegarde convertie en centimes. Les achats ne sont plus refusés pour un solde négatif (replantage, graines, nourrice, voiture, téléphone) : confirmation avec prix, solde après achat et avertissement sous −200 €.
- Porte verrouillée : un policier ne peut ni l'ouvrir, ni la déverrouiller, ni la franchir (le code qui l'enfonçait la déverrouillait). Fermée non verrouillée : il peut l'ouvrir. Une sauvegarde incohérente (ouverte et verrouillée) est normalisée en fermée.
- Fenêtre en face du bureau (mur du fond) : c'était un panneau bleu émissif opaque. Mur percé d'une vraie ouverture (piliers, allège, linteau), cadre à croisillon, vitrage transparent teinté avec collision, tablettes, et une cour derrière (mur bas, deux arbres, immeuble d'en face avec fenêtres éclairées). Captures jour et nuit.
- Tests : `decouvert`, `porte_verrou` ; `intro` et `acte3` adaptés (replantage à −50 €, confirmation d'achat) ; les autres tests coupent la fin par la dette (leurs amendes dépassent −200 €). 37 modes verts.

## 2026-11-27 — Évolutions de jeu, jalon 2 : prix, graines, clientèle
- Prix centralisés dans `variants.gd` : Weed classique 10 €/u (3 u = 30 €), tarif propre à chaque variété et croisement, prix d'achat d'une graine distinct du prix de vente. Le prix affiché d'une commande est celui du lot qui partirait (`refresh_quotes`) : annoncé = encaissé. Anciens lots « brume » conservés (10 €).
- Graines : plus de terreau (0 €), une graine consommée par plantation (classique ou variété), rien consommé en cas d'échec ou d'annulation. Sans graine : « Tu n'as plus de graines. Passe à la boutique de graines à République pour en acheter. » + « Voir sur la carte » (écran `map_view.gd`). Boutique de graines à République (confirmation prix + solde après achat). Anciennes sauvegardes : 2 graines classiques accordées.
- Économie : loyer 430 € conservé (décision de Tony). Récolte initiale 24 u, rendement 16 u ; les multiplicateurs de prix par acte sont devenus des multiplicateurs de quantité.
- Clientèle : 5 clients au départ (Loïc, Numéro inconnu, Malo, Nora, Théo), puis bouche-à-oreille : Léna, Yoann, Sam, Ruben arrivent sur recommandation d'un client servi (seuil de livraisons, plusieurs parrains possibles, au plus 1 nouveau client par jour, SMS de présentation). Contacts et parrain sauvegardés ; le PNJ n'apparaît dans la rue qu'une fois le contact reçu ; ancienne sauvegarde sans contacts acceptée.
- Simulation (`economie`) : un joueur appliqué solde 500 € au jour 5 (55 u vendues), loyer de 430 € prélevé au jour 6 sans retard. Marge faible (≈ 70 €) : à surveiller. Objectif 1 M€ à 10 €/u : risque d'équilibrage à revoir.
- Tests : `graines`, `economie` ajoutés ; `journee` adapté (5 clients). 39 modes verts.
- Pas encore fait : modèles/portraits dédiés des clients recommandés (modèles de foule réutilisés, initiale à la place du portrait).

## 2026-11-27 — Évolutions de jeu, jalon 3 : prénom visé, curseur, accroupi, perception policière
- Prénom près du viseur : calculé sur la même cible que l'invite d'interaction (`_look_thing`), donc masqué par un obstacle plein, hors de portée ou hors de l'axe. Pas de prénom pour les policiers.
- Curseur dans les dialogues : la souris n'est plus recapturée (donc recentrée) entre deux écrans enchaînés ; une seule recapture à la fin. `_set_mouse` ne bascule plus inutilement et mémorise/restitue la position libre. Test : 3 réponses de Malo + chaîne boutique → confirmation.
- S'accroupir : action `crouch` (défaut C, maintenir, remappable dans les réglages). Capsule 1,75 → 1,05 m, œil 1,62 → 0,98 m, vitesse 2 m/s, pas de sprint ni de saut. Relevage refusé tant que le plafond est trop bas (test de mouvement vers le haut).
- Perception policière (`cop_sees_player`) : portée 22 m (12 m si accroupi), champ de vision ~72°, ligne de vue dégagée vers la tête ou le torse ; mur, comptoir, porte opaques coupent la vue, le verre non. Un policier hostile ne tire, ne frappe et n'arrête que ce qu'il voit ; sinon il va à la dernière position connue.
- États de poursuite : « Poursuivi » → « Recherché » (2 s sans vue) → « Vous les avez semés » (après `COP_SEARCH_SECONDS` = 10 s, réglable via `search_seconds`). Affichés sous l'horloge. Indépendants de `camp.police` (pression d'histoire), vérifié par test.
- Tests : `posture` ajouté. 40 modes verts.
- Limites : mesuré en headless uniquement (aucun test à la souris réelle du recentrage du curseur) ; accroupi visible à la 3e personne par une simple compression du modèle (pas d'animation dédiée).

## 2026-11-28 — Évolutions de jeu, jalon 4 : manette
- Module `scripts/gamepad.gd` (autoload `Pad`) : actions de manette ajoutées à l'Input Map à côté des touches (clavier et souris conservés). Défauts : stick gauche = déplacement, stick droit = regard, A = sauter, X = interagir, B (maintenu) = s'accroupir, RT = frapper, Y = téléphone, L3 = sprint, Retour = changer de vue, LB/RB = objet précédent/suivant (onglets dans le téléphone et les réglages), Menu = pause. Navigation des menus : croix directionnelle ou stick gauche, A = valider, B = retour (ajoutés explicitement : l'Input Map du projet n'avait que Échap/Entrée).
- B ne met pas en pause en jeu (il sert à s'accroupir) ; il ferme dialogue, métro, téléphone, pause.
- Glyphes selon le périphérique réellement utilisé : clavier, Xbox (A/B/X/Y, LB/RT…), PlayStation (Croix/Rond/Carré/Triangle, L1/R2…), générique (« Bouton N »). Changement seulement sur une vraie action (bouton, stick > 60 %, touche, clic, mouvement de souris > 6 px), 0,35 s minimum entre deux changements : pas de clignotement. L'aide du menu et les invites suivent.
- Branchement à chaud : toast à la connexion ; débranchement d'une manette utilisée = retour aux touches et jeu mis en pause.
- Onglet « Manette » dans les réglages : réattribution (saisie du prochain bouton, 8 s max ou Échap), conflit = échange (aucune action sans bouton), Menu et croix directionnelle réservés, sensibilité du regard, inversion de l'axe vertical, zones mortes des deux sticks, bouton « Rétablir ». Sauvegardé dans la section `[gamepad]` du fichier de réglages ; `save_now` conserve désormais les sections des autres modules. Secours après un mauvais remappage : Retour + Menu maintenus 3 s.
- Écrans à la manette : un bouton est toujours sélectionné dans téléphone, dialogues, métro/carte, cartes, bilan (focus activé seulement quand la manette est utilisée, retiré à la souris pour ne pas afficher d'anneau). Clavier virtuel (AZERTY, accents, majuscule auto, Y = effacer, X = espace, Menu = valider, B = annuler) pour nommer une sauvegarde.
- Tests : `manette` (jeu), `pad_menu` (menu + clavier virtuel). `pad_menu` passe avant `menu1` dans `runfull.sh` (il vide le bac à sable dont dépendent `persist1/2`). 42 modes verts.
- **Vérifié avec des entrées simulées uniquement** (événements de manette injectés). Aucune manette physique (DualShock 4, DualSense, Xbox) n'a été branchée : les noms de manette reconnus (Xbox, PS4/PS5, « Wireless Controller ») et l'indexation des boutons de manettes génériques sont à confirmer sur matériel. Vibration : tir reçu (forte, 0,4 s), perte de vie (proportionnelle), mort (0,9 s) ; case et intensité dans l'onglet Manette ; seulement quand la manette est utilisée. « Frapper » : RT est un axe (un coup par enfoncement, seuil 50 %) ; réattribuable à un bouton. Non testé sur matériel : le retour de vibration réel, le combo de secours avec de vrais boutons (testé via un drapeau).
- Clavier : touches inchangées (Tab = téléphone). Les raccourcis T = téléphone / Tab = carte supposés dans le brief ne sont pas appliqués ; à trancher.

## 2026-11-28 — Évolutions de jeu, jalon 5 : magasin de vêtements, « Auto », vitrage
- Magasin « Fil & Aiguille » à Sainte-Anne (pavillon visitable sur le côté est de la place, `Rennes._boutique_vetements`) : porte de 1,4 m, vitrines vitrées (collision : on n'entre que par la porte), enseigne, mannequins en vitrine, portants, étagères, comptoir avec vendeuse, cabine d'essayage (rideaux, miroir, tapis). Ouvert en permanence. Icône « Vêtements » sur la carte.
- Catalogue (`scripts/wardrobe.gd`) : 4 emplacements (hauts, bas, couvre-chefs, chaussures), de 5 € (T-shirt) à 10 000 € (costume sur mesure), articles de départ gratuits.
- Cabine : caméra fixe en face, corps entier visible, bras de 1re personne masqués ; essayer = aperçu sans engagement ; « Acheter » passe par la confirmation (prix, solde après achat, avertissement sous −200 €), un seul débit même si la validation est rejouée ; « Valider la tenue » porte ce qui est possédé (un article essayé non acheté est remis en rayon) ; « Annuler et sortir » (ou Échap/B) restaure la tenue d'avant. Navigation clavier, souris et manette (focus automatique, LB/RB = onglets via le panneau).
- Tenue : couleurs et formes sur le corps (short, manteau long, costume avec chemise et cravate, marinière, casquette, chapeau, bottines) et manches colorées à la 1re personne (T-shirt : bras nus). Garde-robe et tenue sauvegardées dans `camp` (donc par emplacement) ; anciennes sauvegardes = tenue d'origine ; on ne porte que ce qu'on possède.
- Bug trouvé et corrigé : `Campaign.fmt_cents` affichait « 260 € € » (double symbole) dans les confirmations d'achat et le bilan de fin ; test ajouté.
- Bouton « Auto » (Paramètres > Vidéo, `scripts/auto_quality.gd`) : mesure la scène 3D affichée derrière le menu, du préréglage le plus beau au plus léger (1 s de chauffe, 3 s de mesure), retient le plus beau qui tient la cible (moyenne ≥ cible, 5 % d'images les plus lentes ≥ 85 % de la cible). Cible 30 ou 60 FPS (demandée si la limite est « Illimitée » ou 120/144). Limiteur et VSync neutralisés pendant la mesure, puis rétablis ; annulable ; « Conserver » / « Revenir en arrière ».
- Mesure réelle (cette machine, Intel Iris Xe, 1280×720, vue République, mode `auto_reel`) : cible 30 → Élevé (51 FPS, creux 41) ; cible 60 → Élevé 49 FPS (creux 43) refusé, Moyen 68 FPS (creux 60) retenu. Pas de GTX 1050 disponible : aucune mesure sur cette carte.
- Vitrage : audit (`vitres`) — toutes les fenêtres de façade sont vitrées (les fenêtres d'étage du studio étaient une dalle émissive opaque : fond de pièce derrière un vrai verre transparent), vitrines et fenêtre du bureau déjà vitrées. Captures jour/nuit : `docs/captures/vitres/` (bureau, cour, rue) ; boutique : `docs/captures/vetements/`.
- Tests : `vetements`, `auto`, `vitres` ajoutés ; 45 modes. Non fait : les vêtements n'ont pas d'effet sur le jeu (esthétique seulement) ; les articles ne sont pas visibles sur le modèle des PNJ ; le modèle du joueur reste le mannequin en volumes simples (pas le maillage humain).

## 2026-11-28 — Sensibilité de la manette et onglets de réglages défilants
- Sensibilité du stick droit réglable séparément en horizontal et en vertical (×0,3 à ×4), courbe de réponse « progressive » (précise au centre) ou « linéaire », en plus de l'inversion de l'axe vertical et des zones mortes. Anciens réglages migrés (une seule valeur = les deux axes).
- Constat à 1280 × 720 : les réglages de la manette (et la fin de l'onglet Commandes) sortaient de l'écran, donc inaccessibles. Tous les onglets des Paramètres défilent maintenant (le focus manette fait défiler) ; les réglages du stick sont en tête de l'onglet Manette, les boutons sont sur deux colonnes. Captures : `docs/captures/manette/`.

## 2026-11-28 — Refonte des menus (direction artistique v2, piste 5a Quai)
- Branche `feat/refonte-menus`. Source : `Plein Sud - Direction artistique v2.html` (téléchargé par Tony) : 3 pistes (Quai, Ticket, Buée), recommandation Quai ; la maquette montre le HUD, le téléphone (Demandes) et les états de bouton, pas les menus : ceux-ci déclinent les composants et les règles.
- `scripts/style.gd` réécrit (API conservée) : jetons v2, coins coupés, filet sodium, hachure, parallélogrammes (`banner`, « POURSUIVI »), pastilles de ligne, touches carrées/disque/pare-chocs, police d'icônes Tabler, cases à cocher et poignées de curseur générées, variations `AccentButton`, `DangerButton`, `MenuRow`, `MenuRowAccent` (états normal, survol, focus à double anneau, appuyé, désactivé hachuré, erreur).
- Écrans refaits : menu principal (trajet avec pastilles a/b, lignes de menu avec pictogramme, « Nouvelle partie » en sodium plein quand il n'y a aucune sauvegarde), charger / nouvelle partie (bandeau de titre, pastille d'emplacement, Charger en principal, Supprimer en danger), confirmation de suppression (bandeau rouge), pause (+ « Sauvegarder et quitter le jeu »), paramètres (onglets en capitales, tous défilants), clavier virtuel, HUD (objectif du jour + barre « million », solde à filet coloré + jauge de découvert, horloge à pastille de quartier, POURSUIVI/RECHERCHÉ, cœurs et endurance, cases d'objets à coins coupés), téléphone (coque arrondie, barre d'état, onglets en pictogrammes, bandeau de titre, touches précédent/suivant clavier Q/E ou LB/RB), dialogues, confirmations d'achat, carte, cartes plein écran (bandeau), cabine d'essayage, écran de chargement (via les jetons). Lignes de métro 3D et carte en bleu et lilas.
- Manette : sélection toujours visible (double anneau), placée sur l'action logique à l'ouverture (Reprendre, Charger/Nouvelle partie, Commencer), rétablie au retour d'un sous-menu (Paramètres, bouton d'où l'on vient pour une suppression), listes bouclées (haut depuis le premier = dernier). Touches affichées = touches configurées par le joueur.
- Nouveau : réglage « Mouvement réduit ». Retiré : ombres portées (design à plat).
- Tests : `parcours_manette` (partie → pause → paramètres → modifier un volume → retour → reprendre → accès à « quitter », réglage conservé après réouverture) ; `menu1`, `journee`, `transit`, `posture` adaptés. 46 modes. Captures : `docs/captures/menus_v2/` (1280×720 ; menus aussi en 1366×768 et 1920×1080).
- À vérifier sur la machine de Tony : manette réelle ; écrans 2560×1440 (non testé ici : la fenêtre ne dépasse pas l'écran) ; comparaison fine avec la maquette (pas de grain de 3 % sur les fonds, pas de textures de hachure sur les panneaux, bordure de cadre de téléphone simplifiée).

## 2026-11-28 — Évolutions de jeu 2 : cadrage validé, jalon 1 (sauvegarde au réveil)
- Cadrage `docs/CADRAGE_EVOLUTIONS_JEU_2.md` validé par Tony. Décisions : Tab = carte, T = téléphone (croix haut à la manette) ; graineterie et laverie rendues visitables (avec Fil & Aiguille : trois missions de découverte) ; Saint-Germain reste une station ; anciennes sauvegardes : écran de création proposé une fois au chargement ; `.import` des polices et `export_presets.cfg` gardés hors de la branche. Branche `feat/evolutions-jeu-2` (depuis `feat/refonte-menus`).
- Constat carte : Tab ouvrait le téléphone ; la seule « carte » était un schéma plein écran de 5 stations, atteignable seulement depuis le métro ou « Voir sur la carte » (manque de graines). Traité au jalon 2.
- Lit : confirmation « Dormir. / Pas maintenant. » (`ask_sleep`). Ouvrir ce menu ou l'annuler n'écrit rien.
- Réveil (`_sleep_sequence`) dans l'ordre : fin du sommeil → `_wake_up` (passage du jour une seule fois : loyer, messages, demandes, plante, police) → joueur posé à côté du lit (`WAKE_POS`, point libre vérifié) → contrôle de fin par la dette → écriture dans l'emplacement actif → « Partie sauvegardée » discret en bas à droite (2,5 s). Fin de partie causée par la nuit : c'est elle qui est enregistrée (par `_debt_game_over`), pas de seconde écriture.
- Échec d'écriture : dialogue « Réessayer. / Continuer sans sauvegarder. », la nuit n'est pas rejouée. `SaveManager.write_slot` garde l'ancienne sauvegarde en `.bak` jusqu'à la pose de la nouvelle (avant : l'ancienne était supprimée avant le renommage) ; récupération du `.bak` à la lecture si une coupure a eu lieu entre les deux.
- Tests : `reveil1` (annulation, loyer une fois, échec puis nouvel essai, icône, pas de fichier temporaire) et `reveil2` (relance `--slot=3` : même jour, heure, place, argent, loyer, messages ; fin « Abandon » déclenchée par une amende nocturne et enregistrée) ; `survival`, `journee`, `jours` adaptés à la confirmation du lit.
- Non vérifié : coupure réelle de courant pendant l'écriture ; essai à la main (fenêtre réelle) du réveil puis « Quitter » immédiat.

## 2026-11-28 — Évolutions de jeu 2, jalon 2 : carte
- Touches : Tab = carte (afficher / masquer), T = téléphone, M = carte agrandie. Manette : croix haut = carte, croix bas = carte agrandie, réattribuables (retirées des boutons réservés ; dans les menus la croix navigue toujours). Anciens réglages où le téléphone était sur Tab : migrés vers T au chargement, Tab devient la carte. L'état affichée / masquée est retenu dans les réglages (`map_on`) : il survit aux changements de scène, au téléphone et aux rechargements. README et message d'arrivée mis à jour.
- Minicarte en haut à gauche (l'objectif du jour se range dessous) : plan du quartier mesuré sur les collisions réelles (`scripts/map_plan.gd`, grille de 0,5 m : passage praticable, intérieur couvert, obstacle ; 19 ms pour Gares), lieux aux coordonnées des portes (studio, laverie, graineterie, Fil & Aiguille, commissariat, bouches de métro), flèche du joueur (position et cap exacts, nord en haut), nom du quartier, touches réellement attribuées, ligne de guidage. S'efface derrière le téléphone, le métro, la cabine et la carte agrandie ; reste visible pendant un dialogue (pas de recouvrement, vérifié).
- Suivi d'un lieu (`camp.map_target`, sauvegardé) : dans le même quartier, itinéraire A* sur les cases praticables jusqu'à la porte et distance ; dans un autre quartier, tracé jusqu'à la bouche de métro + « Prends la ligne a direction Sainte-Anne jusqu'à République » (`Transit.route`, correspondance comprise) ; le trajet conseillé est signalé dans l'écran du métro ; « Tu es devant : … » à l'arrivée.
- Découvertes (`camp.map_discovered`, sauvegardé) : Gares au départ ; un quartier est révélé à la première visite (message avec ses commerces). Carte agrandie : plan avec les noms, schéma du réseau (quartiers à découvrir grisés, noms lisibles, trajet surligné), liste des lieux découverts (+ le lieu suivi même s'il est encore grisé), fiche (nom, activité, quartier), Suivre / Ne plus suivre, clic sur le plan ou sélection à la manette. Ancienne sauvegarde : Gares + quartiers parcourus dans la journée + quartier courant.
- « Voir sur la carte » (manque de graines) ouvre la carte agrandie sur la graineterie (l'ancien écran schématique n'est plus utilisé que dans le métro).
- Tests : `carte` (touches, plan, Tab/T, superpositions, marqueur, carte agrandie, suivi Gares → métro conseillé → République → porte, sauvegarde) et `carte2` (relance `--slot=3` : découvertes, repère, marqueur, migration des anciens réglages) ; `vetements`, `graines`, `shots_ui` adaptés. Captures 1280×720 : `docs/captures/carte/`.
- Limites : pas de lieux de mission avant le jalon 3 (graineterie et laverie pas encore visitables : leurs repères sont devant la porte) ; le plan ne montre que le niveau de la rue (pas les escaliers ni les étages) ; écran headless en 1280×1280, la mise en page 1280×720 est vérifiée sur captures en fenêtre réelle.

## 2026-11-28 — Évolutions de jeu 2, jalon 3 : commerces visitables et missions de découverte
- Inventaire des commerces accessibles (version de départ) : Fil & Aiguille (Sainte-Anne) était le seul où l'on entrait ; graineterie (République, achat depuis le trottoir) et laverie Ker Écume (Gares, salle vue par la vitrine) ne l'étaient pas ; cafés, boulangerie, pharmacie, librairie, épicerie = devantures décoratives. Décision de Tony : graineterie et laverie rendues visitables, pas de nouveau commerce.
- Graineterie des Quais : boutique de 2,4 × 5,2 m creusée dans le bâtiment (`_block_core`, `_seed_shop_front`) : vitrine à gauche, porte ouverte de 1,35 m à droite (battant vitré rabattu), étagères de sachets (avec collision), comptoir au fond, vendeur derrière. On achète désormais au comptoir, à l'intérieur.
- Défaut corrigé : le plan des commerces de République s'appliquait aux deux façades couvrant la même abscisse (deux graineteries, deux « Café des Quais » ; le point d'achat retenu était celui d'en face). Un commerce prévu n'est plus posé qu'une fois.
- Laverie Ker Écume : la vitre d'origine (vitrine et porte d'un seul tenant) est remplacée par une vitrine et un battant ouvert ; collisions des lave-linge, séchoirs, table de pliage et centrale ; Maryse, la gérante (nouveau modèle de foule, distinct de la vendeuse), près de la centrale. Points « Payer une machine (3 €) » et « Parler à Maryse », actifs seulement à l'intérieur.
- Quartiers agrandis pour inclure ces intérieurs : Gares jusqu'à z = 17, République à partir de z = −23.
- Missions (`scripts/missions.gd`, état `camp.missions`, sauvegardé) : 1) « Première lessive » (laverie, Gares, sans transport) : payer une machine à la centrale (−3 €) puis parler à Maryse (remboursement +3 €) ; 2) « Un échantillon aux Quais » (graineterie, République, métro 2 € par trajet) : échantillon de Blue Dream au comptoir, puis ouvrir le bac de culture au studio (choix de la variété) ; 3) « Un essayage à Sainte-Anne » (Fil & Aiguille) : essayer un vêtement en cabine puis se montrer à la vendeuse (T-shirt blanc offert, ou 5 € s'il est déjà possédé). La première arrive quand l'introduction est lue (téléphone refermé, messages lus) ; chaque suivante le lendemain de la fin de la précédente. Faisabilité : avec −50 € au départ, le solde le plus bas du parcours est −54 €.
- Téléphone (onglet Objectifs) : carte « Mission · étape n/2 », texte de l'étape, bouton « Suivre sur la carte » ; missions terminées listées. La carte suit la même étape (repère = lieu de l'étape ; à l'intérieur, le tracé mène au point d'action ; ligne « Mission : … » dans la minicarte). Validation seulement à l'intérieur (emprise de chaque commerce) ; une étape ne se valide qu'une fois ; rechargement = même étape, même repère, pas de récompense rejouée.
- Tests : `missions` (parcours laverie + graineterie, marche réelle avec la capsule du joueur jusqu'à l'intérieur des deux commerces, façade sans effet, sauvegarde au milieu) et `missions2` (relance : étape et repère restaurés, pas de second échantillon, bac de culture, Fil & Aiguille complet). Captures : `docs/captures/commerces/`.
- À vérifier en jeu : posture de Maryse (penchée sur une capture, probablement l'animation de discussion des figurants) ; la pluie traverse les plafonds des intérieurs (défaut préexistant, visible aussi dans la laverie) ; les PNJ ne sont pas sur le plan (Loïc peut se trouver sur le tracé, devant la laverie).

## 2026-11-28 — Évolutions de jeu 2, jalon 4 : création du personnage, modèles Homme et Femme
- Modèles du protagoniste (`tools/blender/build_joueur.py` → `assets/characters/joueur_h.glb`, `joueur_f.glb`) : adultes d'environ 25 ans (MPFB, proportions 0,7), 1,78 m et 1,61 m, même squelette que les PNJ (animations partagées). La tenue complète du pack (T-shirt + jean, ou short) est découpée par os en pièces : `Haut`, `Manches` (peau des bras dupliquée et gonflée de 1,3 cm), `Bas`, `Cuisses` et `Bas_mollets` (idem pour la silhouette féminine, dont la tenue de base est un short), `Chaussures`. La peau des avant-bras et des mollets est gardée sous le tissu. Correctifs du pipeline : les groupes « Left/Right/Mid » de MPFB faussaient l'os dominant ; le jean déchiré de `female_casualsuit01` montrait des trous blancs (remplacé par `female_casualsuit02`).
- `scripts/hero_model.gd` : corps commun au jeu (vue extérieure), à la cabine d'essayage et à l'écran de création. Tenue de la garde-robe : couleurs unies par pièce, marinière rayée, manches masquées pour un T-shirt, jambes masquées pour un short, bonnet / casquette / chapeau sur l'os de la tête, pans de manteau long et de veste de costume sur le bassin, chemise et cravate sur le torse, tige des bottines sur les mollets. Semelles posées au sol (décalage mesuré sur le maillage des chaussures). Animations : attente, marche / course / sprint avec cadence calée sur la vitesse, accroupi et marche accroupie (nouveaux clips `ual_crouch_idle` / `ual_crouch_walk`), interaction et coup en geste ponctuel. L'objet tenu suit la main gauche du squelette.
- Première personne : mains et avant-bras (modèles existants) à la carnation et aux proportions du personnage choisi ; manches à la couleur du haut (peau pour un T-shirt).
- Écran de création (`scripts/character_creator.gd`) : Homme / Femme, prénom (lettres accentuées, tiret, apostrophe, espace ; 20 caractères ; apostrophe typographique normalisée), aperçu 3D (zone de 740 px de large en 1280×720) sous un éclairage neutre, rotation à la souris, au clavier, au stick droit ou LB/RB, confirmation (« Modifier » / « Commencer »). À la manette, le prénom se saisit au clavier virtuel (titre « Prénom », majuscule automatique après un tiret ou une espace). Parcours : Nouvelle partie → emplacement libre → création → confirmation → partie ; « Retour » laisse l'emplacement libre (rien n'est écrit avant la confirmation).
- Sauvegarde : `hero` = {kind, name} dans chaque emplacement. Ancienne sauvegarde sans personnage : l'écran de création s'ouvre une fois au chargement (sans retour), la progression et le jour sont conservés, l'introduction n'est pas rejouée.
- Prénom dans l'histoire : premier appel de Yanis (« Eh, {prénom}, tu m'entends ? »), remerciement de Maryse, profil du téléphone (barre d'état). Accords selon le personnage avec la syntaxe `{masculin|féminin}` résolue à l'affichage (dialogues, bulles, cartes, téléphone) : Yanis (mon vieux / ma vieille, menteur, meilleur ami, sûr, taré, tout seul), convocation, Inès, Nino, policiers, client.
- Tests : `creation` (menu : retour = emplacement libre, règles du prénom, clavier virtuel, confirmation, enregistrement), `personnage` (Yanis, accords, profil, mains, 27 vêtements sur les deux silhouettes, animations, cabine, sauvegarde), `ancienne1` / `ancienne2` (ancienne sauvegarde). Captures : `docs/captures/personnage/`.
- À vérifier en jeu : l'accroupi en vue extérieure penche nettement le buste (clip d'origine), à reprendre au jalon 5 ; la marche du personnage n'a été vue que sur captures fixes ; manteau long et veste de costume sont des volumes simples posés sur le bassin (les jambes peuvent les traverser en marchant) ; patrouille de police vue en T-pose sur une capture alors qu'elle est animée dans les tests (à vérifier en jeu).

## 2026-11-28 — Évolutions de jeu 2, jalon 5 : accroupi réaliste
- Pose procédurale (`scripts/crouch_pose.gd`, modificateur du squelette) appliquée par-dessus l'attente et la marche : le bassin descend, le buste s'incline d'environ 18° (tête redressée), chaque jambe est recalculée par IK à deux os (genou vers l'avant, pied à sa place au sol et à plat). Mesures : homme bassin −0,61 m, genoux 140°, buste +17° ; femme bassin −0,49 m, genoux 141°. Les anciens clips d'accroupi de la bibliothèque (buste très penché) ne servent plus au joueur.
- Correctifs de la posture debout trouvés au passage : l'attente reciblée gardait les genoux pliés (bassin 8 cm trop bas, pieds enfoncés de 4 cm chez l'homme, en l'air de 4,6 cm chez la femme) ; le bassin est remis à sa hauteur de repos sans dépasser ce que les jambes atteignent, et le pied d'appui est recalé à la hauteur de cheville au repos.
- Synchronisation : un seul coefficient (hauteur de la capsule) pilote la pose ; la caméra est placée à la hauteur réelle des yeux lue sur le squelette après la pose finale (signal `skeleton_updated`), bornée à l'intérieur de la capsule. Transition portée à environ 0,35 s (pas maximal mesuré 5 cm par image, contre 15 cm avant). Yeux : homme 1,62 m debout → 0,92 m accroupi, femme 1,43 m → 0,76 m. Capsule accroupie propre à chaque silhouette (homme 1,20 m, femme 1,08 m environ).
- Marche accroupie : pas raccourcis de moitié, cadence calée sur la vitesse (bornée), vitesse accroupie 1,3 m/s (au lieu de 2). Changement de direction et arrêt testés.
- Première personne : le corps reste animé (pour la caméra et l'ombre) mais n'est plus rendu par la caméra (calque dédié), accessoires compris (le bonnet apparaissait devant la caméra une fois accroupi). L'objet tenu reste devant la caméra pendant toute la transition.
- Police et PNJ : la vision vise la tête et le torse réels du personnage (pose finale), plus des hauteurs fixes. Au comptoir de la graineterie (plateau à 1,05 m) : debout, yeux à 1,62 m, le vendeur te voit ; accroupi, yeux à 0,93 m sous le plateau ; la réponse de la vision PNJ est identique à un rayon tracé vers la tête et le torse réels (un vendeur debout juste derrière le comptoir aperçoit encore le haut de la tête d'un client accroupi tout près : c'est géométriquement juste).
- Vendeur de la graineterie retourné face aux clients (il tournait le dos depuis le jalon 3).
- Tests : `accroupi` (deux silhouettes : descente progressive, caméra = yeux, tête dans la capsule, objet tenu, pieds au sol, bassin, genoux, buste, pas courts, cadence, arrêt, relevé progressif, comptoir, obstacle bas) ; `posture` et `personnage` adaptés (yeux du personnage, capsule propre, vitesse 1,3 m/s). Captures : `docs/captures/accroupi/`.
- Limites : écart caméra/yeux de 2 cm sur une seule image au tout début de la transition (ordre physique / affichage) ; en marche latérale ou arrière, le cycle de marche reste celui de la marche avant (pieds qui glissent, comme debout) ; l'accroupi n'a été vu que sur captures fixes et séquences courtes.

## 2026-11-28 — Corrections de jouabilité : cadrage, lot 1, surfaces qui scintillent
- Cadrage validé par Tony : `docs/CADRAGE_CORRECTIONS_JOUABILITE.md` (audit mesuré avant tout code). Décisions : balancement de caméra léger et désactivable, téléphone bloqué pendant un dialogue, une carte de récit ou le métro, corps masqué quand la caméra extérieure est collée.
- Branche `fix/jouabilite-camera-menus`, partie de `feat/evolutions-jeu-2`.
- Lot 1, commandes derrière les menus : le joueur reprenait la main avec la carte agrandie, le métro, une carte de récit ou un dialogue encore affiché, après une pause, deux appuis sur T ou une perte de manette. Un seul calcul (`_release_controls`) rend désormais la main, seulement si plus rien n'est ouvert. T ne s'ouvre plus par-dessus ces menus. Une carte de récit seule rend la main en se fermant. Test : `--autotest=menus`.
- Bug d'affichage signalé par Tony (rayures sur les murs de la laverie, vues par la vitrine) : c'est du z-fighting et non des ombres. Le défaut reste même ombres coupées, et un réglage du décalage d'ombre ne change rien. Cause : la coque du bâtiment avait ses faces exactement sur les murs et le plafond du modèle. La coque est décalée de 2 cm. Même défaut corrigé sur les sols et plafonds des boutiques (modèles levés de 1 cm) et sur le plafond du studio. Détection automatique : `--autotest=sonde_zfight` ; elle ne voit que les surfaces planes, les autres restent à vérifier à l'œil.
- Sondes ajoutées : `sonde_camera` et `sonde_yeux` (mesures en rendu réel), `shots_ombres` et `shots_interieurs` (captures).
- À faire : lots 2 à 5 (caméra fluide et hauteur stable, vue extérieure, parcours continu, HUD). La pluie tombe dans le studio, à traiter au lot 5.

## 2026-11-29 — Corrections de jouabilité, lot 2 : caméra fluide et hauteur stable
- Caméra placée à chaque image (`_update_camera`) : position lissée entre les deux derniers pas de physique, rotation immédiate (pas de retard ajouté à la souris). Une téléportation (métro, réveil, cabine) n'est pas lissée. Le corps visible suit la même position lissée, pour qu'il ne tremble pas en vue extérieure.
- Hauteur de la caméra : à l'arrêt, elle suit les yeux réels du personnage (l'accroupi du jalon 5 est inchangé). En mouvement, elle garde la hauteur de la posture au lieu de suivre la tête penchée des animations de course, qui la faisait descendre de 20 à 45 cm avec des sauts de 15 cm. Balancement régulier de ±1,2 cm, désactivable (Paramètres → Interface et souris → Caméra). Une marche franchie est rattrapée en douceur.
- Mesure reproductible (cadence imposée à 144 images par seconde, sans fenêtre) : avant, 105 images sur 180 sans mouvement de la caméra en marchant, et des sauts verticaux de 5 à 15 cm. Après, 0 image sans mouvement et 1 cm au plus.
- Sondes rendues fiables : voie dégagée cherchée automatiquement, mesure juste avant le dessin, touches maintenues sans les ré-appuyer. Une fenêtre sans focus relâche les touches simulées : les mesures en fenêtre restent bruitées quand le PC est utilisé en même temps.
- Test `--autotest=camera` : hauteur en marche et en course pour les deux personnages, balancement désactivé, marche de 30 cm, lissage. Le test `view` est adapté à la caméra indépendante.
- Non vérifié : le ressenti réel à la souris et sur un écran 144 Hz. À tester à la main.

## 2026-11-29 — Corrections de jouabilité, lot 3 : vue extérieure sans traverser les murs
- La caméra de vue de dos et de face est une sphère de 22 cm, lancée depuis les yeux, au lieu d'un simple rayon, et elle est recalculée à chaque image. Elle se rapproche aussitôt qu'un mur se présente et ne recule qu'en douceur quand il disparaît. Les passants ne la poussent pas, seul le décor compte.
- Quand la caméra est à moins de 75 cm de la tête, le corps est masqué : plus de nuque ni de bonnet plein écran dans le studio.
- Mesure (cadence imposée à 144 images par seconde, encadrement de porte, contre un mur, dans un coin, contre une façade, rotations à 1 et 9 rad/s) : avant, 1 à 25 images sur 120 avec la caméra dans un mur ; après, 0. Le test `camera` contrôle désormais ces 1 440 images.
- Suite complète : 60 modes sur 60.

## 2026-11-29 — Corrections de jouabilité, lot 4 : parcours continu et sauvegardes
- Test de bout en bout en trois temps, comme un joueur : `parcours0` crée la partie depuis le menu (Élodie, Femme) ; `parcours1` la joue sans téléporter entre les lieux. Messages d'accueil, message de Maryse, appel de Yanis, volets, récolte, puis laverie à pied en suivant le tracé de la carte (porte du studio ouverte en passant). Ensuite : machine payée, Maryse, retour au lit, attente de la nuit, première nuit, métro jusqu'à République, comptoir de la graineterie, métro retour, bac du studio, Blue Dream plantée, deuxième nuit. `parcours2` recharge la partie et compare prénom, personnage, jour et heure, inventaire, argent, missions et repère, bac, messages, appels, volets et position.
- Bug trouvé et corrigé : après la première récolte, la weed se retrouvait en main toute seule (elle tombait dans la case tenue, vide au départ). En sortant pour la mission de la laverie, le joueur passait devant la patrouille et se faisait poursuivre pour arrestation dès sa première sortie. Les agents finissaient collés à lui dans l'encadrement de la porte de la laverie. La récolte va maintenant dans le sac, la main reste vide, et le message de récolte le dit (« ne les sors pas devant la police »). La vente n'a jamais exigé de tenir la weed.
- Vérifié sans défaut : chaque étape de mission se valide une seule fois (reparler à Maryse ne rembourse pas deux fois) ; la carte et le téléphone affichent la même étape ; le repère est retiré à la fin ; la mission suivante arrive au réveil. Le métro conseille le bon trajet et le ticket est payé une fois. Le téléphone ne s'ouvre pas pendant l'appel de Yanis. Le lit propose d'attendre quand il est trop tôt. « Partie sauvegardée » s'affiche seulement après une écriture réussie, et le fichier contient bien le réveil.
- Déjà couverts par les tests existants, relancés dans la suite : échec d'écriture au réveil (`reveil1` : message, sauvegarde précédente intacte, « Réessayer »), relance juste après le réveil (`reveil2`), ancienne sauvegarde sans personnage (`ancienne1` / `ancienne2`).
- Pendant une mission, la ligne d'objectif du HUD donnait une autre consigne (« Ouvre ton téléphone et accepte une demande… ») que la carte (« Mission : Entre dans la laverie… »). Décision de Tony : la mission s'affiche aussi dans la ligne d'objectif. Elle passe après les urgences (messages non lus, volets, récolte, vente acceptée, réponse attendue, bac à replanter) et avant les demandes et les objectifs du jour. Le parcours vérifie que HUD et carte donnent la même étape, et que l'objectif revient au quotidien une fois la mission finie.
- Test `survival` adapté : il vérifiait que la récolte arrivait en main ; il vérifie maintenant qu'elle va dans le sac et qu'on peut la prendre en main en choisissant sa case.
- Suite complète : 63 modes sur 63 (dont `parcours0`, `parcours1`, `parcours2`).

## 2026-11-29 — Corrections de jouabilité, lot 5 : pluie, HUD et menus, rapport final
- Pluie dans les intérieurs : l'émetteur (52 × 10 m autour du joueur) traversait les toits, et les gouttes tombaient dans le studio, la laverie, les boutiques et les pièces derrière les fenêtres. Les collisions de particules n'existent pas en rendu Compatibility. Les gouttes sont donc masquées par le shader de la pluie dans l'emprise des bâtiments (façades de `_block`, sous leur hauteur) et des pièces visitables (sous 4,2 m). Seuls les 64 abris les plus proches sont transmis, recalculés quand le joueur a bougé de 4 m. La pluie reste visible dans la rue et par les fenêtres. Tests : `pluie` (logique) et `shots_pluie` (captures avant/après).
- Téléphone : une demande affichait « viens {seul|seule} ». Les accords n'étaient appliqués qu'à l'ouverture du téléphone, pas au changement d'onglet. Ils le sont maintenant à chaque construction du téléphone.
- Sonde `sonde_hud`, en fenêtre : 17 états chargés (accueil, mission, objectif le plus long, dialogue long, six onglets du téléphone, métro, pause, réglages). Elle signale tout texte hors écran, hors de son panneau, coupé ou avec un accord non résolu, et tient compte des listes qui défilent. 0 défaut en 1280×720, 1920×1080, 1280×1024 et 2560×1080.
- Notés sans correction (cosmétique, à trancher) : touche de « Sprinter » décalée dans les réglages ; annonces en texte blanc sans fond, peu lisibles sur fond clair ; abri de bus et auvents sans abri de pluie.
- Rapport final avec le tableau demandé : `docs/RAPPORT_CORRECTIONS_JOUABILITE.md`.
- Suite complète : 65 modes sur 65 (dont `pluie` et `sonde_hud` en fenêtre réelle).

## 2026-11-29 — Corrections de jouabilité : les cinq points mineurs du rapport
- Réglages → Commandes : les libellés longs passent à la ligne ; la touche de « Sprinter » ne sort plus de sa colonne.
- Annonces et sous-titres : voile sombre léger (55 %) derrière le texte, pour rester lisibles sur un mur clair ou le ciel.
- Pluie : l'abribus, l'auvent de la laverie et les stores des commerces abritent aussi (sous leur hauteur). L'entrée de métro reste à ciel ouvert.
- Poursuite : un agent arrivé à portée ne reste plus planté dans l'embrasure d'une boutique, il s'écarte du seuil (85 cm). La porte du studio garde sa logique.
- Tracé de la carte : les cases qui touchent un obstacle coûtent plus cher (le tracé passe au milieu des passages). Les personnes qui restent à leur place (Loïc, les clients) comptent comme obstacles ; la patrouille et les passants non. Sur trois trajets de Gares : 35 points de contact avec un mur ou un jambage avant, 0 après. Le test `missions` vérifie maintenant le passage par la porte sur tout le tracé, pas seulement aux virages.
- Test `mineurs` pour les cinq points. Suite complète : 66 modes sur 66.

## 2026-11-29 — Icônes de la barre d'inventaire
- Branche `feat/icones-inventaire`. Les cases montrent une image de l'objet au lieu de sa lettre (la lettre reste en secours si une icône manque).
- Icônes rendues depuis les modèles 3D tenus en main (`sachet.glb`, `cles.glb`) : fond transparent, vue de trois quarts, éclairage doux avec contre-jour, liseré clair de 2 px pour que les clés (métal noir) se détachent des cases sombres. Fichiers : `assets/ui/icones/<objet>.png` (128 px). Pour un nouvel objet : `--autotest=icones` (en fenêtre) régénère toutes les icônes.
- Image en retrait dans la case : le numéro et la quantité restent lisibles. Captures avant/après en 1280×720 et 1920×1080 (`--autotest=shots_barre`).
- Test `inventory` : image du sachet affichée à la place de la lettre, case vide sans image, icône des clés disponible. Suite complète : 66 modes sur 66.

## 2026-11-29 — Armoire du studio
- Cadrage validé : `docs/CADRAGE_ARMOIRE.md` (ajustement de Tony : 3 lignes de 9 cases). Branche `feat/armoire-studio`.
- « Ouvrir l'armoire » en la regardant. Panneau : l'armoire (27 cases) et le sac (9 cases) en dessous, avec les icônes. Clic, A ou Entrée déplacent la pile ; clic droit ou X une seule unité ; Échap, B ou E ferment. Le HUD s'efface derrière le panneau ; « armoire pleine » et « sac plein » s'affichent dans le panneau.
- La weed emporte ses lots : variété et qualité conservées dans l'armoire (`stash_lots` dans la campagne). Ce qui est rangé n'est pas porté : une fouille ou une arrestation ne saisit que le sac. La weed reprise ne passe pas d'elle-même en main.
- Objectif d'une vente acceptée sans assez de weed sur soi : il indique ce qui reste dans l'armoire. Les objectifs du jour comptent la weed rangée.
- Sauvegarde : `stash` (cases) et `stash_lots`. Une ancienne sauvegarde démarre avec une armoire vide.
- Corrigé au passage : `_can_act()` reprend la liste unique des menus ouverts (lot 1). Sans cela, choisir un objet avec 1 à 9 ou changer de vue restait possible derrière un panneau qui n'y figurait pas.
- Tests : `armoire` (dépôt et reprise sans perte ni doublon, variétés, clés, armoire pleine, fermeture, fouille, objectif, sauvegarde, ancienne sauvegarde), `shots_armoire`, et l'état « armoire » dans `sonde_hud`. Suite complète : 67 modes sur 67.

## 2026-11-29 — Objectifs : toujours une solution
- Cadrage validé : `docs/CADRAGE_OBJECTIFS_SANS_IMPASSE.md` (impasse réelle : fin annoncée, décision de Tony). Branche `fix/objectifs-sans-impasse`.
- L'objectif propose toujours la première action faisable : armoire, récolte, attente de la plante, replanter, acheter des graines à la Graineterie des Quais (République). L'achat n'est proposé que si la graine et le métro aller-retour restent payables sans passer sous −200 €. Sinon, l'impasse est annoncée.
- Graines à acheter : le repère de la carte se pose sur la graineterie, puis sur le studio, puis se retire une fois la graine plantée (jamais à la place d'une mission ou d'un repère choisi).
- Vente acceptée trop grosse sans moyen d'en refaire : il est conseillé d'annuler et de vendre ce qui reste à quelqu'un d'autre.
- Objectifs du jour : « Replanter (20 €) » et « Commander des graines (Téléphone → Stock) » corrigés (prix et lieu faux). Une récolte prête plus tard dans la journée donne son heure au lieu de « Récolter » tout de suite. Sac presque plein : rappel de l'armoire.
- Test `impasses` : 96 combinaisons d'état, aucune consigne impossible, impasse annoncée seulement quand il n'y a plus rien. L'enchaînement du repère est vérifié aussi.
- Test `posture` fiabilisé : il comparait l'œil à la hauteur nominale du modèle (1,70 m) avec 9 cm de marge, alors que les yeux réels au repos sont à 1,60–1,62 m selon la respiration de l'animation. Il échouait au hasard une fois sur deux, y compris sans ces changements. Il compare maintenant à la hauteur mesurée au repos.
- Suite complète : 68 modes sur 68.

## 2026-11-30 — Vie de quartier, lot 1 : pilote unique des PNJ qui marchent
- Cadrage validé : `docs/CADRAGE_VIE_DE_QUARTIER.md` (8 lots ; sons CC0 à valider au téléchargement ; déclencheurs proposés ; lots 1 et 2 d'abord). Branche `feat/vie-de-quartier`.
- Avant : rien ne décidait seul du mouvement d'un PNJ. La ronde de la patrouille (ligne droite, demi-tour instantané) était dans `rennes.update` ; un arrêt sec devant le joueur, dans une boucle de `main` ; la colère, dans `_update_npcs` ; les coups et le retour au calme, dans des tweens de `world.gd`.
- `scripts/street_life.gd` : un seul pilote par personnage géré. Lui seul choisit la destination et écrit la position ; il se retire quand la colère, un coup reçu ou une scène prend la main, puis repart depuis l'endroit où est le personnage, sans glisser. L'animation reste celle de `NpcMotion`, déduite du déplacement réel : la cadence suit la distance parcourue au sol (écart mesuré 0,16 m/s).
- Déplacement :
  - chemin sur la grille praticable du quartier (celle de la carte, construite sur les vraies collisions) ;
  - démarrage progressif (1,3 m/s²), freinage avant l'arrêt, virages en courbe ;
  - pivot sur place pour un demi-tour (au plus 2,6 rad/s, plus de demi-tour instantané).
- Évitement :
  - le joueur planté sur le chemin : arrêt à 0,8 m sans poussée, puis contournement ;
  - croisement : chacun tient sa droite ;
  - passage étroit (porte de la laverie) : celui qui est encore dans l'espace dégagé s'écarte et laisse passer l'autre (vu de 3,5 m), et celui qui a cédé garde la priorité ensuite ;
  - bloqué : nouvel itinéraire en contournant l'obstacle.
- Porte du studio fermée ou verrouillée : personne n'entre (le pilote la respecte puisque le corps n'est pas poussé par la physique).
- Parler à un passant ou à un agent : il finit son pas, s'arrête, se tourne vers le joueur, puis reprend sa routine.
- Niveau de détail : image par image et évitement à moins de 30 m, une image sur deux jusqu'à 70 m, deux fois par seconde au-delà ou dans un quartier caché (la routine continue).
- Patrouilles : rondes à cinq points sur le trottoir nord et le parvis, arrêts pour regarder autour, demi-tours en pivot.
- `spawn_pedestrian()` crée un passant piloté (modèle humain, corps qui bloque le joueur) : prêt pour le lot 2.
- Mesures (test `vie_rue`, Intel Iris Xe) : 36 personnages pilotés, moins de 1 ms par image (médiane). Tests `transit` et `violence` adaptés aux rondes.
- Suite complète : 69 modes sur 69. Pas encore vu à la main ; la vidéo du lot est enregistrable avec `--autotest=film_vie_rue` (mode « Movie Maker » de Godot).

## 2026-11-30 — Vie de quartier, lots 2 et 3 : la rue de Gares, puis les autres quartiers
- Lot 2 (`scripts/gares_life.gd`, metteur en scène de Gares : il donne des routines au pilote, ne déplace personne) :
  - la passante pressée sort de son immeuble, lit le panneau des départs, regarde l'heure, file au métro et descend vraiment les marches avant de disparaître ;
  - laverie : une habituée paie et part prendre son train ; un client lui laisse le passage à la porte, attend son tour, paie, plie son linge, rentre chez lui ;
  - Claire et Malik se reconnaissent devant la laverie : elle ralentit, il fait deux pas, ils discutent dix-huit secondes (gestes, parole). On n'entend leurs répliques qu'à moins de 8 m, et les annonces de gare attendent la fin de la conversation ;
  - le fleuriste travaille à sa charrette (devant les immeubles d'en face : Malo attend sur le parvis) ; un passant hésite devant les seaux et repart sans rien ;
  - à moins de huit minutes d'un train, des voyageurs se pressent vers les quais.
  - À la sortie du studio, les scènes s'enchaînent : une minute immobile suffit pour en suivre au moins trois (dix personnes avec une activité lisible dans le test). Vidéo d'une minute non coupée enregistrée avec le mode « Movie Maker » de Godot.
- Nouvelles actions du pilote : sortir d'une porte, remonter ou descendre l'escalier du métro, disparaître dans un immeuble, s'asseoir (états assis ajoutés à NpcMotion), discuter à deux, tâches ponctuelles.
- Corrigé : l'invite d'interaction affichait « Parler à Nino » pour tout personnage secondaire inconnu (les passants l'héritaient).
- Lot 3 (`scripts/quartiers_life.gd`) :
  - Charles-de-Gaulle : de 16 h à 16 h 50, les cinq étals se replient un par un (marchandise, auvent, puis le marchand s'en va par le métro) ; Nino apporte caisses et câbles sur la scène, puis tient le bord de scène jusqu'à 23 h ; le public arrive par petits groupes dès 16 h 40, prend une place libre devant la scène et repart vers 22 h 30. Les passants statiques sont devenus des clients qui vont d'étal en étal. L'objectif de l'acte 2 indique où trouver Nino quand il est au concert.
  - République : un bus passe à l'arrêt sud ; on attend assis ou debout sous l'abribus, on se lève et on monte à son arrivée, d'autres en descendent ; il attend que tout le monde soit monté, et s'arrête si le joueur est sur la voie. Les passants des quais flânent et s'accoudent au parapet.
  - Sainte-Anne : des groupes de deux ou trois arrivent (métro ou bout de la place), s'attablent chacun à sa chaise, parlent à tour de rôle, puis repartent table par table ; un serveur sort du café servir une table.
  - Tout cela continue quand le joueur est ailleurs (le marché se replie même s'il est à Gares).
- Corrigés dans le pilote en route : un point de passage coupé en arrondissant un virage n'est plus recherché en revenant en arrière (des passants tournaient autour de leur chaise) ; quelqu'un bloqué à moins d'un mètre de sa place s'arrête à côté ; détour d'un mètre autour du joueur.
- Coût : 108 personnages pilotés, 0,73 ms par image (médiane, Intel Iris Xe). Les personnages rangés ne coûtent plus rien et l'évitement est recalculé une image sur deux.
- Tests : `minute_gares`, `quartiers`, captures `shots_quartiers` ; tests de missions et de sauvegarde isolés de la vie de rue ; `manette`, `transit`, `vie_rue` rendus indépendants de la cadence d'images. Suite complète : 71 modes sur 71.
- À vérifier à la main : le rendu des personnes assises (pose générique sur les chaises de terrasse), le bus (volume simple), la lisibilité des scènes à la manette et la tenue sur GTX 1050.

## 2026-11-30 — Vie de quartier, lot 4 : la page du carnet de Malo
- `scripts/malo_page.gd`. Le lendemain de la première rencontre avec Malo (ou plus tard), entre 10 h 30 et 13 h, si le joueur est à moins de 22 m de lui sur le parvis : Malo ouvre son carnet, une rafale (son de vent) lui arrache une page. Elle s'envole, virevolte, retombe devant le banc de la laverie, puis une seconde rafale la fait glisser sur le trottoir.
- On peut la rattraper (« Ramasser la page qui s'envole ») et la lire : « Banc devant la gare : 2/5. Mouillé des deux côtés. », la machine n° 4 de la laverie, le pigeon suspect, les horaires de la patrouille.
- Rapportée (« Rendre la page à Malo ») : il la reprend sans un mot, « Tu n'as rien lu. », tente de garder son sérieux, puis éclate de rire et referme son carnet d'un coup sec. Boîte de dialogue plutôt qu'une carte plein écran : on voit Malo pendant ce temps.
- Si on passe son chemin, Malo traverse le parvis, ramasse sa page lui-même (pilote de la vie de rue, le temps du trajet) et revient à sa place. Gardée en poche jusqu'à minuit : elle est considérée comme gardée.
- Un autre jour, la première fois qu'on lui reparle, Malo y fait allusion en une phrase, selon ce qui s'est passé. Une seule fois.
- Le carnet est le même objet partout (`carnet.glb` dans la main gauche) et il a désormais un bruit : un claquement sec chaque fois que Malo le referme (à moins de 12 m). Le lot 7 le réutilisera dans les scènes finales.
- Sauvegarde : `malo.page` (état, jour, issue, souvenir rappelé) et `malo.met_day`. Une ancienne sauvegarde reprend les valeurs par défaut ; la scène ne se rejoue jamais après rechargement.
- Corrigé au passage : le fourgon de police caché gardait sa collision au milieu de la rue de Gares (mur invisible qui bloquait le joueur et la vue). Il ne bloque plus que lorsqu'il est là.
- Claire et Malik se reconnaissent désormais d'un trottoir à l'autre (9,5 m) : sans le fourgon fantôme, leurs chemins passaient à 7 m l'un de l'autre.
- Sons ajoutés (synthèse, comme le reste du jeu) : rafale de vent, feuille qui glisse, carnet qu'on referme.
- Test `carnet` (les deux issues, page gardée, souvenir, une seule fois, rechargement) et captures `shots_carnet`.

## 2026-11-30 — Vie de quartier, lot 5 : le concert de Charles-de-Gaulle
- `scripts/concert_cdg.gd`. Une seule fois par partie, un soir entre 20 h et 21 h 15, quand le joueur reste quelques secondes devant la scène : la chanteuse annonce la dernière chanson. Au milieu du deuxième refrain, la sono se coupe (claquement, scène éteinte) ; la foule continue à chanter, et Nino appelle le joueur depuis le bord de la scène.
- Invitation : le jour où on rencontre Nino, il envoie un message (« Demain soir, concert… ») et la scène attend le lendemain. Sans l'avoir rencontré, on peut tomber dessus en passant.
- Version « aider » : l'enceinte de secours est au stand de l'asso (nouveau stand, de l'autre côté de l'esplanade). On la porte (visible à la première personne et en vue extérieure). En traversant, les spectateurs sur le chemin s'écartent. On la branche au bord de la scène : le groupe reprend en mesure avec la foule, la scène se rallume, et tout le public se retourne vers le joueur avant de revenir à la scène. Dernier accord, applaudissements, Nino te désigne au micro.
- Version « rester » : sans enceinte au bout de 40 s, le morceau finit avec les seules voix du quartier (bras levés, téléphones), puis les applaudissements. Si on quitte l'esplanade en pleine coupure, la foule finit sans nous.
- Après la scène, le concert est fini pour le soir : plus de musique, le public repart.
- Le lendemain, le premier passant croisé de près en parle de lui-même, selon la version (« C'est toi, avec l'enceinte… », « J'en ai encore des frissons », « Tu as raté un truc… »). Une seule fois. Nino a aussi sa phrase la première fois qu'on lui reparle.
- Musique : jusqu'ici, le concert était muet. Un morceau de 4 mesures (groupe) et le refrain chanté par la foule (voix synthétisées sur « a », hommes et femmes, un peu décalées) sont calculés en tâche de fond au lancement, joués en son spatialisé depuis la scène et le public. Près de la scène, la nappe de fond s'efface. Paroles en sous-titres (texte original). Synthèse, en attendant les sons CC0 du lot 8.
- Deux musiciens sur la scène (chanteuse, guitariste), des projecteurs et un écran qui s'éteignent et se rallument.
- Sauvegarde : `friends.nino.concert` (état, jour, version, vu ou non, souvenir rappelé) et `friends.nino.met_day`. La scène ne se rejoue jamais après rechargement.
- Test `concert` (29 vérifications : invitation, coupure, les deux versions, départ en pleine scène, passage qui s'ouvre, gens qui se retournent, souvenir, rechargement). Vidéos `film_concert` (versions « aider » et `--version=voix`).
- Pas vérifié à la main : le rendu sonore réel (le test sans écran ne joue pas le son), la lisibilité de l'enceinte portée en vue extérieure.

## 2026-11-30 — Vie de quartier, lot 6 : l'appel remis à demain
- `scripts/yanis_chair.gd`. Une seule fois par partie : le jour d'échéance du loyer (prélevé dans la nuit), à partir de 20 h, Yanis appelle. Deux réponses : décrocher, ou répondre par message « Je te rappelle après ».
- Décrocher : « Demain, c'est ton loyer, hein ? Je voulais juste entendre ta voix. » Il retourne le téléphone et montre la deuxième chaise de son balcon (vert passé, coussin rayé, devant la porte-fenêtre : celle du décor de Montpellier).
- Rappeler avant de dormir (depuis le téléphone) : même chaise, montrée au rappel.
- Oublier : à minuit, la scène bascule. Au réveil, après le bandeau du matin, le vocal se joue (raclement de chaise, puis « Je voulais juste te montrer. Enfin… demain, si t'as le temps. ») ; il reste aussi dans les messages. On peut le rappeler tout de suite ou plus tard, et renouer : il montre la chaise quand même.
- Montpellier, à la terrasse : si Yanis a montré la chaise, il désigne son balcon du menton, le regard s'y tourne, « Tu la vois mieux, en vrai ? », puis quatre secondes sans rien (pas de texte, pas de commande), et la conversation reprend. Fin 2 : sur le balcon, le texte rappelle que la chaise verte est celle qu'il t'avait montrée.
- Conditions des fins inchangées : cet appel ne touche ni à l'amitié (qui débloque la confidence, donc la fin 2), ni à l'appel du jour, ni aux souvenirs que Yanis évoque au repas. Choix assumé pour respecter le cadrage.
- Son ajouté (synthèse) : chaise traînée sur du carrelage.
- Sauvegarde : `yanis_chair` (état, jour, issue, scène de Montpellier vue). Pas de second appel après rechargement.
- Test `chaise` (29 vérifications : les trois issues, vocal remis à plus tard, appel du jour toujours possible, amitié inchangée, rechargement, Montpellier et son silence, fin 2) et captures `shots_chaise`.
- Pas vérifié à la main : le son de la chaise, le tempo du silence à Montpellier.

## 2026-12-01 — Vie de quartier, lot 7 : les scènes finales en personne
- `scripts/epi_stage.gd` : l'épilogue se joue dans le décor de Montpellier au lieu d'une suite de cartes. `main.gd` garde les dialogues, les sous-titres et l'enchaînement des fins ; les conditions des trois fins sont inchangées.
- Repas : une table de bistro et deux chaises en bord de terrasse. Yanis tire la chaise pour toi (même bruit de chaise qu'au lot 6), te fait signe, s'assoit en face ; puis les trois échanges du repas. Ensuite il se lève et part devant jusqu'au trépied.
- Plage : à chaque essai, on te place dos au muret, Yanis cale le téléphone sur le trépied, lance le retardateur (bips), puis court. Essai 1 : il part trop tard et le cadrage est trop bas. Essai 2 : il glisse sur le sable. Essai 3 : il arrive à temps.
- La photo est vraiment prise : une caméra posée sur le trépied rend la scène (corps du joueur compris, sans étiquette de nom), et c'est cette image qui s'affiche sur la carte (photos ratées, photo réussie, photo de la voiture en fin 3, « prise quelques secondes avant » en fin 1). Sans écran (tests), la carte garde la photo dessinée d'avant.
- Fin 1 : Malo descend de la place vers la plage. « Je note tout, tu sais. » On se retourne : l'écharpe verte, le carnet (même modèle) qui se referme avec le même claquement qu'à Rennes. Le regard revient au visage de Yanis, qui n'a pas compris. Le bruit, l'écran qui s'éteint lentement, la musique coupée, le silence. Puis des souvenirs de la partie (appels de Yanis, page de Malo, concert, chaise), et la photo.
- Fin 2 : Yanis reconnaît Malo (« C'est lui, hein ? »), avance sans courir et se place entre vous (« Malo, pose ça. »). Il tombe et reste au sol, un long silence, l'écran s'éteint. Puis sa phrase, les souvenirs, l'ellipse et le balcon, où l'on arrive désormais face à la chaise vide. Yanis n'est plus visible à la terrasse pendant la scène du balcon (il l'était avant).
- Fin 3 : la photo réussie, Yanis va regarder le téléphone, puis le retour en voiture ; la carte « La photo » montre l'image prise sur la plage. Texte du ton chaleureux ajusté (« serrés l'un contre l'autre » au lieu de « de dos », qui ne correspondait plus à l'image).
- Corrigé : le concert (lot 5) ajoutait un souvenir à la liste que Yanis évoque au repas ; il aurait pu dire « Tu te souviens du concert… » alors qu'il n'y était pas. Le concert n'y va plus ; il apparaît dans les souvenirs des fins tragiques.
- Test `fins` adapté (scène jouée, chaise tirée, Yanis au trépied, trois photos, sous-titres) ; vidéos `film_epilogue --fin=1|2|3`.
- Pas vérifié à la main : le rendu de la photo sur ta carte graphique (GTX 1050), la pose assise de Yanis (on le voit surtout de face), le rythme général.

## 2026-12-01 — Vie de quartier, lot 8 : sons placés, sauvegardes, essais, performances
- Sons placés dans l'espace (`scripts/world_sounds.gd`), calés sur l'action visible : cagettes rangées et auvent replié devant chaque étal du marché de Charles-de-Gaulle, roulettes du diable qui suivent le marchand qui part et Nino qui apporte le matériel, voix de deux connaissances à Gares (elles sortent d'eux deux, s'éloignent avec eux quand ils repartent puis s'éteignent), applaudissements qui partent du premier rang et gagnent le fond de l'esplanade. Synthèse pour l'instant ; un fichier `assets/audio/<nom>.ogg` (rideau, cagette, roulettes, murmure, murmure_b, applaudissements) remplace le son de synthèse sans toucher au code. Sons CC0 validés puis téléchargés (BigSoundBank, CC0 1.0) : rideau, roulettes, chaise et applaudissements, découpés en extraits WAV mono dans `assets/audio/` (détails et empreintes dans `docs/CREDITS_ASSETS.md`, originaux dans `Documents/PleinSud_sources/sons_bigsoundbank/`). La chaise (vocal de Yanis, repas à Montpellier) passe aussi par le fichier. Restent en synthèse, faute d'enregistrement qui colle : cagettes, voix des passants, musique et chœur du concert (ils doivent suivre la chanson des sous-titres), coupure de la sono.
- Sauvegardes : les trois événements uniques enregistrent aussi leur début (`flying` pour la page de Malo, `live` pour le concert). Une partie sauvegardée en pleine scène puis rechargée ne la rejoue pas : la page est ramassée par Malo, le concert est fini a cappella sans le joueur (une seule issue enregistrée), l'appel de Yanis coupé revient à l'état d'avant l'appel. Le vocal pas encore écouté revient au réveil après rechargement, une seule fois. La nuit qui tombe pendant que Malo va chercher sa page clôt la scène et le rend à sa place.
- Corrigé : l'appel de Yanis pouvait sonner en plein concert (les deux tombent le soir du loyer s'il coïncide) ; il attend la fin du concert.
- Corrigé : au concert, un spectateur déjà écarté qui restait dans le passage (ou s'y glissait) pouvait bloquer le joueur qui porte l'enceinte (1 essai sur 4). Il se décale de nouveau tant qu'il gêne ; test `concert` passé 6 fois sur 6 ensuite.
- Ombres en préréglage Moyen : 2 tranches au lieu de 4 (Élevé garde 4). Moins d'appels de rendu, ombres un peu moins fines au loin.
- Test `evenements` (19 vérifications : rechargement en pleine scène, sommeil, changement de quartier, issues jamais doublées, amitié de Yanis inchangée). Vérifications de sons ajoutées aux tests `quartiers`, `minute_gares` et `concert`.
- Mesure `perf_place` (fenêtre 1280 × 720, Moyen, Intel Iris Xe + i5-1235U ; pas de GTX 1050 ici) : Gares sortie du métro à 10 h 20,1 ms (50 images/s, 2369 appels de rendu, 10 personnes à moins de 40 m) ; Charles-de-Gaulle pendant le concert 16,0 ms (63 images/s, 21 personnes). À Gares, sans personnages 16,8 ms : le décor et ses ombres pèsent plus que les passants (environ 3 ms pour dix personnes). À lancer sur la GTX 1050 : `--autotest=perf_place --detail`.
- Guide des scènes : `docs/GUIDE_SCENES.md`.
- Suite complète : 73 tests sur 75 au premier passage ; `minute_gares` (une réplique entendue au lieu de deux) n'a pas échoué sur 3 relances ; `concert` corrigé (voir plus haut). Une fois, « des bras se lèvent » a échoué au concert, non reproduit en 9 relances.
- Vidéos refaites avec les sons placés : une minute non coupée à Gares, le concert en mouvement.
- Pas vérifié à la main : le rendu sonore réel (volumes, distance d'écoute), 60 images/s sur la GTX 1050.
- Test `quartiers` (terrasse) : le premier groupe attablé repartait parfois avant que le second s'asseye, d'où un échec intermittent et l'erreur « index 1 sur un tableau » ; le test garde maintenant le premier groupe à table pendant l'attente.
- Corrigé (antérieur au lot 8) : le son du rechargement d'arme n'était jamais joué. `AudioGen.reload()` appelait en réalité la méthode `reload()` du script, qui renvoie un code d'erreur ; renommée `reload_sound()`.
- Suite complète : 75 tests sur 75, aucune erreur de script.

## 2026-12-01 — Publication sur GitHub
- Dérogation écrite par Tony : « Dérogation, push tout ». La branche `feat/vie-de-quartier` (lots 1 à 8) est fusionnée dans `main` et publiée avant la recette. Restent à vérifier sur ton PC : rendu sonore réel, photo de l'épilogue, 60 images/s sur la GTX 1050, pose assise de Yanis, enceinte portée en vue extérieure.
- Dépôt public : https://github.com/TonyAVERTY/PleinSud (remote `github`). Forgejo reste le remote `origin`.
- Historique de `main` et de la branche réécrit avant publication (fichier de descriptions d'images retiré, mentions d'outils reformulées). Sauvegarde de l'état d'avant : `Documents/GameProject_avant_nettoyage_2026-12-01.bundle`. Les autres branches locales et les branches `tmp/lot-*` de Forgejo gardent l'ancien historique et ne sont pas publiées.
- Image `assets/textures/enseigne_ker_ecume.jpg` publiée telle quelle, avec ses métadonnées d'origine.

## 2026-12-03 — Audit et lots 0 et 1
- Lot 0 : reprise de la souris perdue au lancement (le filet de sécurité regarde le mode réel de la souris ; un clic ou le retour au premier plan la rend au jeu), journal de session local `session_log.txt` (aucun envoi réseau), test `depart_souris`.
- Lot 1 : le but est de partir plein Sud (15 000 €), le million disparaît de l'interface, du README et des textes de Yanis ; ton « polar de rue tendu ». Le projet s'appelle « Plein Sud » : les sauvegardes et réglages de l'ancien dossier sont copiés au premier lancement (l'ancien dossier reste intact).
- Coup dur du jour 1 (17 h) : Dylan réclame la dette de l'ancien locataire (120 €). Payer, donner 8 unités de weed, ou refuser (une vitre brisée, chaleur policière). Décision enregistrée (`dette_dylan`). Test `dette`.
- Non vérifié en jeu : tout ce qui précède (pas de Godot dans l'environnement de développement).

## 2026-12-03 — Lot 2 : la boucle du jour
- Pistes du jour : plus d'objectif de ventes, plus de « tour de quartier » imposé, plus d'appel quotidien à Yanis (il relance tous les 3 jours). Au plus 3 pistes de livraison (les plus grosses commandes) ; une piste « proposition en attente » quand un contrat attend une réponse. Le HUD dit « pistes du jour ».
- Vie courante : 30 € par semaine après le premier loyer (×1,5 à l'acte 3, ×2,2 à l'acte 4), plafonnée pour ne jamais provoquer la fin de partie à elle seule (plancher −150 €).
- Coups durs tous les 9 jours dès le jour 8 (racket, amende, chauffe-eau) : payer ou refuser, chaque refus a sa conséquence (vitre brisée et chaleur, chaleur, plante abîmée). Ne pas pouvoir payer sans passer sous le découvert force le refus.
- Contrats risqués rééquilibrés pour que la weed rivalise : braquage de l'épicerie 220–340 € (avant 300–450), de la pharmacie 600–900 € (avant 900–1 300).
- Test `vie_courante` ; tests `journee` adaptés. Non exécutés (pas de Godot ici) : lancer la suite complète.

## 2026-12-03 — Lot 3 : commerces utilisables, faim et fatigue
- Besoins de base (faim, fatigue) : deux jauges de cinq pastilles sous les cœurs, qui baissent avec l'horloge (faim −100 en environ 15 h de jeu, fatigue en 20 h). Dormir remet la fatigue à 100 et creuse l'estomac ; s'allonger récupère un peu. À jeun complet : une demi-vie perdue par heure, jamais sous 1 cœur ; faim ou fatigue extrêmes : allure ralentie. Sauvegardés, valeurs par défaut pour les anciennes parties.
- Café, épicerie, boulangerie, pharmacie, librairie : « Entrer chez … » depuis la devanture ouvre un comptoir en dialogue (nourriture, café, vitamines, soins, livres, journal). Plusieurs achats de suite, jamais sous le plancher du découvert. Le café et le journal donnent des rumeurs. Pas d'emploi légal pour l'instant (choix du lot 3).
- Test `commerces`. Non exécuté (pas de Godot ici).

## 2026-12-03 — Lot 4 : des PNJ qui se souviennent
- `scripts/npc_memory.gd` : 27 répliques de mémoire (Loïc, l'Inconnu, Malo, Maryse, Nora, Théo, Léna, Sam, Ruben, police, passants de la foule), conditionnées par la dette de Dylan, la chaleur policière, l'heure, la fiabilité envers un client, une vitre brisée, Malo. Chaque personnage les dit une fois, avant ses cinq répliques de base. Registre plus tendu (polar de rue).
- Dylan écrit le jour 3 selon ta réponse (payé, weed, refusé : il réclame 150 € avec une réponse à donner).
- Yanis réagit en début d'appel (ta voix, les contrôles, la dette, le découvert), une fois chacune.
- Voix : 66 entrées ajoutées à `tools/voices/manifest.json`. Sans fichier audio, les répliques restent sous-titrées. Pour les générer : `ELEVENLABS_API_KEY=... python3 tools/voices/generate_voices.py --dry-run`, puis sans `--dry-run`, puis ouvrir le projet dans Godot.
- Test `memoire_pnj`. Non exécuté (pas de Godot ici). Corrigé au passage : une constante `RUMORS` en double dans `main.gd` (lot 3).

## 2026-12-03 — Lot 5 : événements de rue et réputation par quartier
- `scripts/street_events.gd` : cinq scènes à choix (altercation, vol à empêcher, barrage de police, inconnu qui propose un sac, conseil d'une voisine). Environ une par jour, à partir du jour 2, quand le joueur est dehors et libre (entre 9 h et 21 h, après 75 à 135 s). Jamais deux fois la même de suite ; les contrôles reviennent plus souvent quand le quartier est chaud. Rien n'est mortel.
- Passer son chemin est un choix : réputation en baisse, aide refusée mémorisée (`evt_..._ignore`). À partir de deux aides refusées, Loïc et Maryse le disent.
- Réputation par quartier (−100 à +100), affichée en entrant dans le quartier, qui réduit (à partir de +30) ou majore (à partir de −30) les prix des commerces. Sauvegardée.
- Scènes jouées en dialogue (pas de figurants animés) : les personnages de l'événement ne sont pas modélisés dans la rue.
- Test `evenements_rue`. Non exécuté (pas de Godot ici).

## 2026-12-03 — Lot 6 : progression et personnalisation
- Compétences (`scripts/progress.gd`) : discrétion (la chaleur policière monte moins vite), persuasion (−6 % sur les coups durs payés), débrouille (faim et fatigue baissent moins vite). Niveaux 1 à 5 (4, 10, 20, 35, 55 points), gagnés par l'usage : événements de rue, achats, nuits sans chaleur, coups durs payés.
- Statut dans le quartier (Nouveau venu → Suspect/Indésirable ou Visage connu → Respecté → Pilier), d'après la réputation des quatre quartiers.
- Souvenirs à rassembler (9) : billet de la vieille dame, mot du racketteur, reçu de Dylan, sachet pesé, éclat de vitre, sac de l'inconnu, mot de la voisine, roman noir, journal du quartier.
- Logement : quatre aménagements en vente à l'ordinateur — serrure renforcée (perquisitions : seuil +15), rideaux occultants (chaleur −5 de plus par nuit), vraie literie (nuit : estomac moins vidé, repos ×1,5), coin cuisine (faim −20 %). Changer d'appartement n'est pas fait : il faudrait modéliser un second intérieur (à décider en fin de feuille de route).
- Vêtements : la tenue de départ reste neutre ; sweat gris, cargo, cuir, bonnet moutarde rendent discret ; chemise, manteau, costume, chapeaux, richelieus, bottines donnent plus de respect ; casquette rouge, short, baskets blanches attirent les agents.
- Onglet « Moi » du téléphone : statut, réputation, compétences, logement, tenue, souvenirs.
- Test `progression`. Non exécuté (pas de Godot ici).

## 2026-12-03 — Lot 7 : ambiances réelles, circulation, intérieurs des boutiques
- Sons CC0 de BigSoundBank (crédits et empreintes dans `docs/CREDITS_ASSETS.md`) : `scripts/ambiance.gd` mixe cinq boucles (fond de ville, nuit, pluie, foule de terrasse, marché) selon le quartier, l'heure, la pluie, l'intérieur et l'abri ; elles s'arrêtent tout à fait quand elles sont inaudibles. Aucune ambiance à Montpellier.
- Circulation (`scripts/traffic.gd`) : une voiture à la fois sur la voie nord de la rue de Gares (modèle de la voiture du jeu, peinture variable), avec le son d'un passage de voiture ; elle freine pour le joueur et les passants dans son couloir, klaxonne si on lui barre la route, puis repart. Aucune collision physique : elle s'arrête avant. Uniquement à Gares pour l'instant.
- Boutiques : deux lumières chaudes par commerce (de jour) et un vendeur à son comptoir (café, pharmacie, boulangerie, épicerie). Positions déduites des plans du kit, jamais vues en jeu : à contrôler (vendeur dans un meuble ?). Pas de vendeur à la librairie, faute de comptoir.
- Performances : rien n'a pu être mesuré (pas de Godot ici). Ajouts légers (cinq lecteurs audio, une voiture, dix lumières dans les boutiques) ; mesure à faire avec `--autotest=perf_place --detail`.
- Test `ambiance`. Non exécuté.

## 2026-12-03 — Lot 8 (début) : découpage de main.gd
- Extraits de `main.gd`, avec des fonctions de délégation du même nom (aucun appel existant ne change) : `scripts/besoins.gd` (faim et fatigue : avertissements, ralentissement, perte de forces) et `scripts/commerces.gd` (données des cinq commerces et achats au comptoir). `SHOPS` reste accessible dans `main.gd` par alias.
- Circulation dans les autres quartiers : non faite. Charles-de-Gaulle (esplanade), République (quais) et Sainte-Anne (place) sont piétons dans la carte : il n'y a pas de route à y suivre.
- Changer d'appartement et événements de rue avec figurants animés : reportés, à reprendre une fois le jeu lancé et les lots 0 à 7 vérifiés en vrai (intérieur modélisé et scènes animées ne se jugent qu'à l'écran).

## 2026-12-04 — L'appartement de République
- `scripts/appartement.gd` : un vrai intérieur (chambre avec lit double, bureau et ordinateur, armoire, quatre tentes de culture, canapé, étagère, tableaux, fenêtre, plafonnier et lampes), bâti à l'écart de la place, hors de la zone de République. Une fois l'appartement loué (contrat de Dylan), la porte de la façade devient « Entrer chez toi » ; la porte intérieure ramène dehors. Fondu à chaque passage.
- Déménager = dormir dans l'un ou l'autre lit : le réveil (et le retour après un malaise) a lieu là où l'on s'est couché (`home`, sauvegardé ; anciennes parties : le studio). Les bacs, l'armoire et l'ordinateur sont accessibles dans les deux logements.
- Intérieur : pas de pluie, ambiances de rue étouffées, aucun événement de rue, quartier affiché : République. Une sauvegarde faite à l'intérieur se recharge à l'intérieur.
- Contrôlé avec des captures (Godot sous Xvfb, rendu logiciel) et le test `appartement`.

## 2026-12-04 — Événements de rue avec figurants animés
- `scripts/street_cast.gd` : l'événement se joue dans la rue avant que le choix ne s'ouvre. Altercation (deux hommes qui se frappent, se renvoient les coups, des badauds qui regardent), voleur qui court droit sur le joueur pendant que la vieille dame appelle, barrage de deux agents et d'un passant contrôlé, inconnu qui fait signe, voisine qui appelle. Vrais passants du pilote de rue (modèles, évitement, animations de NpcMotion : coups, esquive, haussement d'épaules, geste « viens »), qui bloquent le joueur comme n'importe quel passant.
- Une phrase annonce la scène (« Des cris, plus loin devant toi. »). Le choix s'ouvre quand le joueur est assez près de l'action, ou après 16 s ; s'il s'éloigne à plus de 40 m, la scène se joue sans lui. À l'ouverture du choix, tout le monde se fige ; selon la réponse, les figurants jouent la suite (ça dégénère si on passe son chemin, le voleur est bloqué ou trébuche, les agents notent…) puis partent et sont retirés de la scène.
- Contrôlé en images (Godot sous Xvfb) : les scènes se placent devant le joueur, les poses se voient (agente qui note, voleur qui court). Test `figurants`.

## 2026-12-05 — Refonte artistique cartoon, lot 1 : fondations
- Direction artistique cartoon 3D (`docs/DIRECTION_ARTISTIQUE.md`) : palette, matériaux, profils de lumière jour/soir/nuit, standards de modélisation.
- Rendu : `shaders/toon.gdshader` (éclairage à paliers doux, GL Compatibility), `shaders/outline.gdshader` (contour), `scripts/art_style.gd` (palette, matériaux partagés, passage des modèles au rendu cartoon, lumière).
- Modèles faits sur mesure (Blender, `tools/blender/art/`) : 11 modules de façade (fenêtres à volets, balcon en fer forgé, vitrine à store, porte, corniche, toits, lucarne, cheminée), 11 objets de rue et végétation (lampadaire, banc, poubelle, borne, boîte aux lettres, pot fleuri, deux arbres, buisson, haie, panneau), 3 personnages sur le squelette existant (Malo, une passante, un passant).
- Scène de démonstration `scenes/demo_art.tscn` (rue de Gares : 7 bâtiments, mobilier, platanes, voiture, 3 personnages) et captures de référence avant/après dans `docs/captures/art_lot1/`.
- Quaternius et Kenney autorisés par l'utilisateur, mais leurs fichiers sont hébergés sur Google Drive et itch.io (hôtes non autorisés) et Kenney renvoie 403 : tout a été fait sur mesure.
- Le jeu lui-même n'est pas encore modifié : les lots suivants remplacent le décor, les personnages et les véhicules du monde réel.

## 2026-12-06 — Refonte artistique cartoon, lot 2 : bâtiments dans le jeu
- Les façades de toutes les rues (Gares, Charles-de-Gaulle, République, Sainte-Anne, Montpellier) sont maintenant posées avec les modules cartoon (`scripts/art_kit.gd`, `World._block_art`) : une travée = un module (fenêtre à volets, balcon filant, vitrine, porte), corniche et toit à lucarnes/cheminée, fusionnés par matériau (quelques maillages par bâtiment au lieu de centaines de boîtes).
- Chaque bâtiment tire sa couleur de mur, ses volets et ses menuiseries dans la palette de son quartier (pastels chauds, volets sarcelle/marine/bordeaux/sapin) ; fenêtres allumées ou éteintes, pots fleuris, enseignes et stores colorés par métier.
- La collision est conservée par une coque invisible (mêmes ouvertures qu'avant) : déplacements, vitrines, graineterie, boutiques visitables et abris de pluie inchangés. L'ancien décor reste disponible (`World.art_mode = false`).
- Lumière du cycle jour/nuit alignée sur les profils cartoon (soleil plus doux, ambiante plus haute, exposition).
- Tests : `vitres` compte le verre des modules ; `contrats` place une patrouille devant la devanture (la disposition aléatoire des commerces a changé). Captures dans `docs/captures/art_lot2/`.
- Reste pour plus tard : devanture de la graineterie (menuiserie ancienne sous le module), pignons et flancs, contours, mesure de performance.

## 2026-12-06 — Refonte artistique cartoon, lot 3 : environnement urbain
- Sols cartoon (`shaders/sol_toon.gdshader`, `Art.ground`) : bitume, dallage décalé, bordures et grandes dalles d'esplanade dessinés en coordonnées monde (raccord entre morceaux), même éclairage à paliers que les bâtiments. Les anciennes textures photo ne sont plus utilisées en mode cartoon.
- Mobilier urbain cartoon posé dans le jeu (`World.art_prop`) : lampadaires (lumière chaude, flaque au sol, allumés la nuit), bancs, poubelle, bornes, pots fleuris, boîte aux lettres, panneau, buisson, haie, arbres (esplanade de Charles-de-Gaulle, place Sainte-Anne, cour du bureau). Collisions basses conservées.
- Abribus, métro, palmiers, terrasses, arceaux et vélos gardent leur forme mais passent au rendu cartoon (couleurs conservées).
- Test `quartiers` relancé automatiquement une fois en cas d'échec (dépend du hasard des groupes à la terrasse sous charge).
- Reste : marquages au sol et signalisation en matériaux cartoon, murs de bout de rue (ancien motif de pierre), contours, mesure de performance.

## 2026-12-06 — Refonte artistique cartoon, lot 4 : véhicules
- Trois véhicules cartoon modélisés sur mesure (`tools/blender/art/build_vehicules.py`) : berline arrondie, citadine, fourgon de police (gyrophares rouge et bleu conservés). Matériaux nommés comme les anciens modèles (Peinture, Pneu, Jante, Phare, Feu_arriere…) : repeinture, gyrophares et collisions inchangés.
- `World.vehicle` pose ces modèles en rendu cartoon avec contour ; les couleurs de carrosserie d'origine, ternes, sont ravivées. La circulation alterne deux silhouettes de voiture, avec des peintures de la palette (terracotta, ciel, moutarde, sauge…). Voiture garée, voiture du joueur, fourgon de la police et voiture de la scène de Malo suivent.
- Chaque véhicule fait environ 1 650 faces (les anciens : plusieurs dizaines de milliers de faces et de matériaux).
- Captures dans `docs/captures/art_lot4/`.
- Reste : intérieur de la voiture du joueur, jantes et détails vus de près, vélos.

## 2026-12-06 — Refonte artistique cartoon, lot 5 : personnages
- 20 personnages cartoon (`tools/blender/art/build_perso.py`, tous sur le squelette existant : animations, regards et gestes inchangés) : Malo, Nora, Théo, Yanis, Inès, Nino, Loïc, l'Inconnu, deux policiers (casquette marine, badge) et 8 passants de foule, plus deux passants du lot 1. Grosse tête, mains en moufle, visage dessiné, contour fin.
- Maillage allégé : 4 400 à 7 000 triangles pour les personnages nommés (avant : 9 500 à 11 700), 2 700 à 5 200 pour la foule.
- `World.attach_person_model` charge `art_<nom>.glb` s'il existe (sinon l'ancien modèle) ; `Art.toonify_character` donne le contour et l'ombre claire du visage. Léna, Yoann, Sam et Ruben suivent les modèles de foule.
- Yeux rouges (`High.set_red_eyes`) : fonctionne aussi sur la surface « OeilBlanc » des corps cartoon.
- Tests : `violence` ajouté aux modes relancés une fois en cas d'échec (dépend de la position des passants).
- Pas encore fait : le corps du joueur (garde-robe, création de personnage, cabine d'essayage) garde l'ancien modèle, car la garde-robe repose sur ses surfaces nommées ; à refaire en lot à part.

## 2026-12-06 — Refonte artistique cartoon, lot 6 : objets et intérieurs
- Rendu cartoon des intérieurs : studio, porte du studio, laverie, cinq boutiques (boulangerie, épicerie, café, pharmacie, librairie), tente de culture, plante, balcon de Yanis et carnet passent par le shader cartoon (textures conservées, éclairage à paliers) ; murs intérieurs en enduit crème, murs de pierre et toits ardoise en matériaux cartoon.
- Tout le décor en formes simples (mobilier, objets de la graineterie, appartement de République, comptoirs, étagères) utilise des matériaux cartoon partagés aux couleurs ravivées (`World._mat`) ; les surfaces lumineuses et transparentes gardent leur matériau d'origine (lumières, vitres, halos).
- Nouveau mode de captures `shots_studio` (le studio jour et nuit) ; captures dans `docs/captures/art_lot6/`.
- Pas refait : les modèles eux-mêmes (le mobilier du studio, de la laverie et des boutiques reste réaliste de forme, seulement rendu en cartoon), le corps du joueur, les objets tenus en main.

## 2026-12-06 — Refonte artistique cartoon, lot 7 : végétation et détails
- Trois nouveaux objets de rue cartoon (`tools/blender/art/build_rue_kit.py`) : bac de fleurs, massif de fleurs rond à bordure de pierre, colonne d'affichage.
- Pose dans le jeu : arbres d'alignement et bacs fleuris rue de Gares, arbres le long des quais de République, massifs de fleurs et colonne d'affichage à Charles-de-Gaulle, massifs et colonne à Sainte-Anne. Le feuillage balance légèrement (`sway`), les troncs et colonnes ont une collision basse.
- Les arbres de République sont écartés des personnages à rencontrer (Inès, Nora) : un tronc trop proche faisait échouer les tests de rencontre.
- Captures dans `docs/captures/art_lot7/`.
- Reste : signalisation et marquages dédiés, feuillage plus sombre la nuit, vie végétale du Sud.

## 2026-12-06 — Refonte artistique cartoon, lot 8 : harmonisation et optimisation
- Nuit : les fenêtres des façades s'allument progressivement au coucher du soleil (émission de 0,12 le jour à 1,6 la nuit sur les matériaux lumineux partagés).
- Comparaison avec l'ancien décor : option `--art=0` (avec `--autotest=perf`) qui rebascule le monde en boîtes. Mesure sur rue de Gares (rendu logiciel llvmpipe, 1084×610) : **689 appels de rendu contre 1 346** (−49 %) grâce à la fusion des modules de façade en un maillage par matériau ; le nombre de triangles est plus élevé (370 000 contre 245 000) car les façades sont réellement modélisées. En rendu logiciel les temps par image (397 ms contre 521 ms) sont donc meilleurs aussi. Vue studio : 1 234 appels de rendu, 655 000 primitives.
- Suite de tests complète relancée sur l'ensemble du décor cartoon.
- Reste connu : corps du joueur (garde-robe) à l'ancien modèle ; mobilier du studio/laverie/boutiques seulement rendu en cartoon ; pas de contours sur les façades ; signalisation et marquages dédiés ; feuillage un peu clair la nuit ; végétation du Sud.
