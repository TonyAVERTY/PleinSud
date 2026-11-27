Statut : validé (2026-11-27)

# Cadrage — Onze évolutions de jeu (clientèle, économie, manette, accroupi, boutique, découvert, Auto…)

## 1. Base de travail
- La version lancée depuis le menu est celle de la branche `feat/integration-chargement-design` (elle contient `main`, l'écran de chargement, le système de design et la refonte graphique). Je crée une branche de travail à partir d'elle et je ne touche pas aux fichiers `.import` modifiés par l'autre travail en cours.
- Chaque étape est jouable, testée (modes `--autotest=…`) et commitée avant la suivante. Aucun push.

## 2. État des lieux vérifié dans le code (avant toute modification)
| Sujet | Constat |
|---|---|
| Manette | Aucun code manette dans le projet (rien sur `InputEventJoypad…`). Les commandes sont dans `settings.gd` (`ACTIONS`, panneau Commandes de `settings_panel.gd`). |
| Prix de la weed | Prix unitaires par client : Loïc 30 €, Inconnu 35 €, Malo 25 €, Nora 45 €, Théo 50 €, multipliés par qualité, variétés et acte (`balance.gd`, `variants.gd`). Aucun prix de 10 € par unité nulle part. |
| Économie | Loyer 430 € à la fin du jour 5, départ à −50 €, récolte de départ 10 unités, 8 unités par plant (2 jours). **À 10 €/unité, le loyer n'est pas atteignable** avec les volumes actuels (max ≈ 130–260 € en 5 jours) : voir question 1. |
| Graines | Pas de stock de graines : les variétés sont des « ingrédients » achetés par le téléphone (12–18 €) et le replantage coûte 20 € de terreau. Il n'existe pas de boutique de graines à République : il faut la créer. Le lot « brume » est l'ancien identifiant interne, migré vers « Weed ». |
| Noms des PNJ | Aucun nom n'est affiché près du viseur ; seule l'invite « Parler… » existe. |
| Curseur dans les dialogues | Souris recapturée/recentrée à la fermeture et au rafraîchissement des dialogues (`_set_mouse`, `show_dialog`) : à reproduire et corriger. |
| Accroupi | N'existe pas. La perception de la police est une distance + « porte fermée » (`_wall_blocks`) : **aucune ligne de vue réelle**, ni posture. |
| Porte verrouillée | L'état ouvert/verrouillé existe, mais mon code d'enfoncement de porte (`_update_npcs`, `breach`) la déverrouille et l'ouvre : à retirer pour une porte verrouillée. |
| Boutique de vêtements | N'existe pas. Les devantures sont générées par `shops_plan` (cafés). Le joueur n'a ni garde-robe ni modèle équipable ; ses mains visibles en jeu sont des volumes modélisés dans la branche courante. |
| Fenêtre du bureau | La fenêtre en face du bureau est celle du fond du studio : son vitrage est un panneau bleu émissif **opaque** (la refonte précédente n'a traité que les fenêtres côté rue). Défaut confirmé à la lecture, à vérifier en jeu. |
| Découvert | Plusieurs achats refusent dès `money < prix` (`campaign.gd` : replantage, nourrice, voiture, téléphone chiffré…). Pas de fin de partie par la dette. |
| Qualité graphique | 3 préréglages (Faible/Moyen/Élevé : MSAA, ombres, brume, lueur, pluie), cible FPS et VSync dans les réglages. Mode de mesure de performance existant (`--autotest=perf`). |

## 3. Périmètre et priorités (MoSCoW)
| Priorité | Contenu | Estimation |
|---|---|---|
| Must | **9. Découvert −200 €** : solde en centimes entiers, règle centralisée, fin de partie « abandon », bilan sauvegardé une seule fois par emplacement | 1–1,5 j |
| Must | **6. Porte verrouillée infranchissable** par les policiers et les événements scénarisés ; état sauvegardé ; cycle complet testé | 0,5–1 j |
| Must | **8. Verre partout** (fenêtre du bureau d'abord), matériau de verre partagé, jour/nuit, captures bureau/rue | 1 j |
| Must | **2. Prix et graines** : table centrale des prix, 10 €/u pour la Weed classique, variétés avec achat/vente distincts, graines en inventaire, boutique de graines à République, parcours graine → plant → lot → vente, migration « brume » | 2–3 j |
| Must | **1. Clientèle qui grandit** : contacts, recommandations, SMS d'arrivée, commandes actives vs clients connus, plusieurs chemins, sauvegarde et migration, loyer des 5 premiers jours atteignable | 2–3 j |
| Must | **4. Prénoms près du viseur + curseur stable** dans les dialogues | 1–2 j |
| Must | **5. Accroupi, ligne de vue des policiers, « Poursuivi / Recherché / semé »** | 2–3 j |
| Must | **3. Manette complète** (DualShock/DualSense/Xbox/générique) : actions Input Map, onglet Manette, glyphes selon le périphérique, navigation dans tous les écrans, clavier virtuel, branchement à chaud | 3–5 j |
| Should | **7. Magasin de vêtements** à Sainte-Anne : devanture, intérieur, vendeur, cabine, catalogue 5 € → 10 000 €, garde-robe sauvegardée, bras/manches visibles | 4–6 j |
| Should | **10. Bouton Auto** de qualité graphique avec calibration dans une scène de jeu | 2–3 j |
| Could | Variantes de modèles de vêtements au-delà du catalogue minimal ; recommandations supplémentaires | — |
| Won't | Nouvelles quêtes sans rapport, changement du moteur de rendu, assets payants | — |

Total : **19 à 30 jours** de travail, à valider jalon par jalon.

## 4. Ordre proposé (jalons jouables)
1. Découvert, porte verrouillée, verre du bureau (rapides et indépendants).
2. Prix et graines, puis clientèle (l'économie doit être rééquilibrée ensemble).
3. Prénoms, curseur, accroupi et perception.
4. Manette (touche tous les écrans : après la stabilisation de l'interface).
5. Magasin de vêtements, puis Auto.
6. Parcours combinés de vérification (section 11 de la demande), bilan et export Windows.

## 5. Contraintes
- Budget 0 €. Aucun asset payant ; vêtements créés dans Blender (script existant) à partir de ressources CC0 déjà utilisées.
- GTX 1050, rendu Compatibility, 30 FPS stables en 1080p Moyen : coûts à mesurer (mesure sur ma machine, GPU Intel Iris Xe, pas sur la GTX 1050).
- Sauvegardes : les anciennes parties gardent clients, lots (dont « brume ») et argent ; nouveaux champs avec valeurs par défaut.
- Manettes : je n'ai pas de manette physique. Les entrées sont simulées par événements ; **l'essai sur ta manette réelle reste à ta charge** et sera listé dans le bilan.
- Pas de vidéo possible : captures et mesures chiffrées.

## 6. Critères d'acceptation (par sujet)
1. Clientèle : 5 contacts au départ ; arrivées échelonnées avec origine lisible (SMS) ; plusieurs chemins (Malo dégradé ne bloque pas) ; sauvegarde/chargement/migration testés ; loyer jour 5 atteignable (simulation chiffrée).
2. Prix : 1 u = 10 €, 3 u = 30 € crédités ; prix de chaque variété affiché avant la vente et identique partout ; graine consommée une seule fois ; message exact sans graines + bouton « Voir sur la carte ».
3. Manette : parcours du premier écran à « Quitter » sans clavier ni souris (entrées simulées) ; remappage, conflits, valeurs par défaut, zones mortes, glyphes ; reconnexion.
4. Prénoms : même cible que « [E] Parler » ; disparaît derrière un mur ; trois réponses de suite avec Malo sans téléportation du curseur.
5. Accroupi : hauteur, capsule et vitesse adaptées, redressement refusé sous un obstacle bas ; disparition de la vue d'un policier derrière un comptoir opaque suffisamment haut ; « Recherché » puis « Vous les avez semés » après un délai réglable ; pression policière de l'histoire inchangée.
6. Porte : fermée à clé, aucun policier ne passe ; cycle fermer → verrouiller → tentative → sauvegarder → recharger → déverrouiller → ouvrir.
7. Boutique : catalogue de 5 € à 10 000 €, essayage annulable, achat, équipement, rechargement ; tenue visible aux bras.
8. Verre : fenêtre du bureau transparente, légère teinte et reflets ; captures jour/nuit depuis le bureau et la rue.
9. Découvert : −199, −200 et juste sous −200 € testés ; fin de partie une seule fois ; autres emplacements intacts ; −50 € de départ inchangé.
10. Auto : calibration dans une scène représentative, cible 30 puis 60 FPS, limiteur neutralisé pendant la mesure, retour aux réglages précédents ; matériel et résultats affichés.

## 7. Risques et décisions à prendre
- **Économie à 10 €/u** (voir question 1 ci-dessous) : sans rééquilibrage, la campagne devient impossible dès le jour 5.
- La manette touche toute l'interface (dont les écrans de la branche de design en cours) : risque de conflits avec ce travail parallèle ; j'avance après avoir lu l'état réel de ces écrans.
- Le magasin et les tenues demandent des modèles de vêtements : je pars de ce que le pack CC0 permet (hauts, pantalons, chaussures, accessoires) ; au-delà de 10 000 € « deluxe », l'aspect reste modeste.
- Les mesures Auto sur ma machine ne valent pas celles de ta GTX 1050.

## 8. À faire valider
Validé par Tony le 2026-11-27 (« Oui, validé »).
Décision d'économie : le loyer reste à 430 €. La clientèle de départ passe à **5 clients** (au lieu de 2) puis grandit vite par le bouche-à-oreille. L'achat de graines et les volumes sont réglés par simulation pour que 430 € soient atteignables au jour 5 à 10 € l'unité.
