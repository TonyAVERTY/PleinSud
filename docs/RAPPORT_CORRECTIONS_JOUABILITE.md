# Rapport — corrections de jouabilité (caméra, menus, parcours, finition)

Branche `fix/jouabilite-camera-menus` (partie de `feat/evolutions-jeu-2`). Cadrage : `docs/CADRAGE_CORRECTIONS_JOUABILITE.md`, validé le 2026-11-28. Lots 1 à 5 terminés le 2026-11-29.

Mesures en rendu réel : fenêtre 1280×720, Intel Iris Xe, renderer Compatibility, cadence imposée (`--fixed-fps`) quand c'est précisé. Les priorités vont de P1 (gêne le jeu ou bloque la progression) à P3 (finition).

## 1. Bugs reproduits en jeu et corrigés

| # | Symptôme | Prio | Reproduction | Cause | Fichiers modifiés | Résultat du test |
|---|---|---|---|---|---|---|
| 1 | La vue « accroche » en tournant pendant qu'on marche ou court (le décor avance par à-coups) | P1 | Marcher ou courir en tournant la souris, à 144 images/s ou sans limite | La caméra n'avançait qu'au pas de physique (60 Hz) alors que la rotation était appliquée à chaque image | `scripts/player.gd` | À 144 images/s imposées : images figées 105/180 → 0/180. Test `camera` (lissage entre deux pas de physique) |
| 2 | Caméra trop basse et qui tangue fort en marchant ou en courant | P1 | Marcher ou courir en première personne, regarder l'horizon | La caméra suivait l'os des yeux de l'animation de course, tête penchée : 20 à 45 cm trop bas, sauts de 15 cm | `scripts/player.gd`, `scripts/settings.gd`, `scripts/settings_panel.gd` | Écart aux yeux debout < 3 cm, ≤ 1 cm d'une image à l'autre. Balancement de ±1,2 cm, désactivable (Paramètres → Interface et souris → Caméra). Test `camera` |
| 3 | En vue de dos ou de face, la caméra passe dans les murs (on voit à travers) | P1 | Vue extérieure (F5) contre un mur, dans un encadrement de porte ou un coin, puis tourner vite | Un simple rayon, recalculé seulement au pas de physique | `scripts/player.gd` | Aux 4 endroits sondés, rotation à 1 et 9 rad/s : 1 à 25 images fautives sur 120 → 0. Test `camera` (1 440 images) |
| 4 | Nuque ou bonnet plein écran en vue extérieure dans une pièce étroite | P2 | Vue extérieure dans le studio, dos au mur | La caméra se plaquait contre la tête | `scripts/player.gd` | Corps masqué quand la caméra est à moins de 75 cm de la tête. Test `camera` |
| 5 | On peut bouger et regarder alors que la carte agrandie, le métro, une carte de récit ou un dialogue est encore affiché | P1 | Ouvrir le métro, mettre en pause puis reprendre ; ou ouvrir puis fermer le téléphone par-dessus une carte de récit | Pause, téléphone et fins de séquence rendaient la main sans regarder les autres menus ouverts | `scripts/main.gd` | Un seul calcul (`_release_controls`) rend la main quand tout est fermé ; T ne s'ouvre plus par-dessus un dialogue, une carte de récit, le métro ou la carte agrandie. Test `menus` |
| 6 | Une carte de récit seule ne rendait pas la main en se fermant | P2 | Recevoir une carte de récit hors séquence, cliquer « Continuer » | Aucun retour de la main après le dernier bouton | `scripts/main.gd` | Test `menus` |
| 7 | Rayures qui scintillent sur les murs de la laverie (signalé par Tony), et sur les sols et plafonds des boutiques et du studio | P2 | Regarder l'intérieur de la laverie par la vitrine en tournant | Z-fighting : la coque du bâtiment avait ses faces exactement sur celles du modèle | `scripts/world.gd` | Coque décalée de 2 cm, modèles levés de 1 cm. Sonde `sonde_zfight` (surfaces planes seulement) et captures `shots_interieurs` |
| 8 | Arrêté ou poursuivi par la police dès la première sortie, coincé dans la porte de la laverie | P1 | Nouvelle partie, lire les messages, récolter la plante, puis sortir vers la laverie (mission de Maryse) | Après la récolte, la weed tombait dans la case tenue, vide au départ : elle se retrouvait en main sans que le joueur l'ait choisie, et la patrouille la repère en main | `scripts/main.gd` | La récolte va dans le sac et la main reste vide ; le message de récolte le dit. Tests `parcours1` et `survival` |
| 9 | Deux consignes à la fois pendant une mission : le HUD dit « accepte une demande », la carte « Mission : entre dans la laverie » | P2 | Après la récolte, pendant la mission de la laverie | La ligne d'objectif ignorait les missions | `scripts/main.gd` | La ligne d'objectif affiche l'étape de la mission en cours (décision de Tony), après les urgences. Test `parcours1` (HUD = carte à chaque étape) |
| 10 | La pluie tombe dans le studio, la laverie et les boutiques | P2 | Entrer dans la laverie ou le studio, regarder la pièce | Émetteur de pluie de 52 × 10 m qui suit le joueur et traverse les toits ; pas de collision de particules en rendu Compatibility | `scripts/world.gd` | Gouttes masquées dans l'emprise des bâtiments et des pièces visitables, toujours visibles dans la rue et par les fenêtres. Test `pluie`, captures avant/après `shots_pluie` |
| 11 | Dans le téléphone, une demande affiche « viens {seul\|seule} » au lieu de l'accord | P2 | Ouvrir le téléphone, passer à l'onglet Demandes | Les accords n'étaient appliqués qu'à l'ouverture du téléphone, pas au changement d'onglet | `scripts/ui.gd` | Accords appliqués à chaque construction du téléphone. Sonde `sonde_hud` (aucun accord non résolu à l'écran) |

## 2. Vérifié sans défaut

- **Parcours continu** (`parcours0` → `parcours1` → `parcours2`). Création depuis le menu, messages d'accueil, appel de Yanis (prénom dit, téléphone bloqué pendant l'appel), volets, récolte, laverie à pied en suivant le tracé de la carte, machine payée puis Maryse, retour au lit, attente de la nuit, première nuit, métro conseillé jusqu'à République, comptoir de la graineterie, métro retour, bac du studio, deuxième nuit, rechargement.
  - Chaque étape se valide une seule fois.
  - Le HUD, la carte et le téléphone donnent la même étape.
  - Le repère est retiré en fin de mission ; la mission suivante arrive au réveil.
  - Le ticket de métro est payé une fois.
- **Sauvegardes.** « Partie sauvegardée » s'affiche seulement après une écriture réussie. Le rechargement restaure prénom, personnage, jour et heure, inventaire, argent, missions et repère, bac, messages, appels, volets et position. Échec d'écriture (`reveil1`) : message, sauvegarde précédente intacte, « Réessayer ». Ancienne sauvegarde sans personnage (`ancienne1` / `ancienne2`) : création proposée une fois, progression gardée.
- **HUD et menus** (`sonde_hud`, 17 états : accueil, mission, objectif le plus long, dialogue long à trois réponses, six onglets du téléphone, métro, pause, cinq onglets de réglages) en 1280×720, 1920×1080, 1280×1024 et 2560×1080. Aucun texte hors écran, hors de son panneau ou coupé ; les listes longues défilent.
- **Première personne près des murs** : 0 image dans un mur. **Interactions à travers un mur** : refusées (ligne de vue vérifiée), devant la vitrine de la laverie comme de la graineterie.

## 3. Problèmes établis par lecture du code ou sur capture, non corrigés

| Symptôme | Prio | Où | Pourquoi pas corrigé |
|---|---|---|---|
| Réglages → Commandes : la touche de « Sprinter (ou double appui sur Avancer) » sort de sa colonne (libellé trop long) | P3 | `scripts/settings_panel.gd` | Cosmétique, à trancher : raccourcir le libellé ou élargir la colonne |
| Les annonces et sous-titres (texte blanc sans fond) se lisent mal sur fond clair (intérieur de la laverie, ciel) | P3 | `scripts/ui.gd` (toast) | Choix graphique : ajouter un fond léger ou une ombre portée au texte |
| L'abri de bus, les auvents et l'entrée de métro ne protègent pas de la pluie | P3 | `scripts/world.gd` | Seuls les bâtiments et pièces fermées sont déclarés ; à ajouter si ça se voit en jeu |
| Une patrouille en poursuite peut boucher une porte étroite (porte de la laverie : 1,30 m ; un agent : 60 cm) | P3 | `scripts/main.gd` (`_update_npcs`) | Comportement de poursuite voulu ; ne se produit plus au début de partie depuis la correction n° 8 |
| Le tracé de la carte frôle le jambage de la porte du studio dans les virages | P3 | `scripts/map_plan.gd` | Le joueur glisse le long sans être bloqué ; seul un suivi très serré du tracé accroche |

## 4. Hypothèses non vérifiées

- Scintillement des ombres de la lune en tournant.
- Objets importés qui apparaissent ou disparaissent selon la distance (portées de 32 à 90 m).
- Images par seconde basses dans la laverie en qualité haute (10 à 14 images/s mesurées sur les captures, avec la machine occupée par d'autres tâches) : à mesurer machine au repos.
- Ressenti sur un écran 144 Hz avec synchro verticale (mes mesures sont sans synchro, cadence imposée).

## 5. Vérifications qui demandent Godot avec affichage, à la main

1. Ressenti de la caméra à la souris, en marche, course et accroupi, à 60 Hz et 144 Hz ; confort du balancement, avec et sans.
2. Vue de dos et de face dans le studio, l'escalier de métro et les encadrements de porte : la caméra ne doit ni traverser ni sauter ; le masquage du corps ne doit pas surprendre.
3. Manette physique : menus, téléphone, métro, création du personnage, rendu de la main.
4. Pluie : l'impression d'ensemble par les fenêtres du studio et la vitrine de la laverie ; pas de goutte coupée net au ras d'une façade.
5. Lisibilité des annonces et du HUD en jeu, de jour comme de nuit.
6. Le début de partie joué d'une traite, sans aide, par quelqu'un qui ne connaît pas le jeu.
7. Ombres, objets lointains et images par seconde dans la laverie.

## 6. Tests ajoutés

`menus`, `camera`, `parcours0` / `parcours1` / `parcours2`, `pluie`, `sonde_hud` (en fenêtre), plus les sondes et captures `sonde_camera`, `sonde_yeux`, `sonde_zfight`, `shots_ombres`, `shots_interieurs`, `shots_pluie`. Tests adaptés : `view` (caméra indépendante), `survival` (récolte dans le sac).

Suite complète au 2026-11-29 : 65 modes sur 65 (57 au départ, tous restés verts).
