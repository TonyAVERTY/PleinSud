Statut : validé (2026-11-27)

# Cadrage — Déplacements et animations des PNJ

Suite de la refonte graphique ([CADRAGE_REFONTE_GRAPHIQUE.md](CADRAGE_REFONTE_GRAPHIQUE.md)). Le gameplay (répliques, objectifs, quêtes, sauvegardes) ne change pas.

## 1. Objectif
Pouvoir couper les dialogues et comprendre ce qu'un PNJ fait rien qu'en le regardant. Aujourd'hui : un cycle de marche à vitesse fixe, des rotations instantanées, une attente unique (Idle), un seul geste de parole (Talk), et des actions racontées par du texte.

## 2. État des lieux (vérifié dans le code)
- Les 18 modèles (`assets/characters/`) partagent un même squelette de type UE (`pelvis`, `spine_01-03`, `clavicle`, `upperarm`, `lowerarm`, `hand`, doigts, `neck_01`, `head`, `thigh`, `calf`, `foot`, `ball`) et trois animations : Idle, Walk, Talk (`tools/blender/charlib.py`).
- `World.update_npc_anims` choisit Idle / Walk / Talk selon la vitesse réelle et le dialogue de Malo ; la vitesse de lecture de Walk est bornée mais approximative. Pas de fondu d'accélération, pas d'arrêt progressif, pas de virage.
- `Main._process` fait tourner les clients nommés vers le joueur par interpolation d'angle (corps entier d'un bloc) ; les amis, policiers et passants ne se tournent pas.
- Actions racontées par du texte (relevées dans `main.gd`, `campaign.gd`) : Malo ouvre son carnet, rature, note, coche, ferme son carnet (rencontre, remboursement, réparation, bilan) ; Malo compte les billets ; Malo hoche la tête, sourit à peine, regarde longtemps, ne suit pas ; Yanis compte à voix haute et se serre contre toi (photo) ; Yanis sourit ; couteau et pistolet sortis. La vente (`try_sell`) n'a aucune animation.
- Les exemples de la demande (téléphone de Malo, sachet, signe de suivre) n'existent pas tels quels : ils serviront à créer ces gestes là où une action équivalente existe, sans inventer de nouvelles quêtes.

## 3. Périmètre
| Priorité | Contenu |
|---|---|
| Must | Marche humaine : accélération, décélération et arrêt, vitesse d'animation = vitesse réelle (pas de glissement), virage progressif tête → épaules → corps avec limite, pivot sur les pieds quand le joueur parle de côté |
| Must | Attente vivante : respiration, appuis, regards, démarrés à des moments différents par PNJ ; profils « écoute », « attend », « flâne » |
| Must | Interaction complète avec Malo : il finit son geste, se tourne, écoute, échange (carnet, billets), reprend son activité ; transitions fondues |
| Must | Gestes de conversation : acquiescer, hésiter, détourner le regard, plus des moments de calme, choisis selon la réplique |
| Must | Remise d'un objet (vente) : regard, main tendue, saisie, bras ramené, objet qui change de main au contact ; interruption propre si le joueur s'éloigne ; jamais de double vente (2e pression sur E, pause, rechargement) |
| Must | Retirer de l'affichage ordinaire la narration qui fait doublon avec le geste joué ; garder répliques, sous-titres, objectifs, invites « [E] Parler » |
| Should | Mêmes comportements pour les autres clients (Loïc, l'Inconnu, Nora, Théo), amis (Inès, Nino, Yanis) et policiers |
| Should | Passants : attendre le métro, flâner, regarder autour ; adaptés à la situation |
| Could | Signe de la main / « suis-moi » là où une action équivalente existe ; téléphone pour les PNJ qui en ont un |
| Won't | Nouvelles quêtes, nouvelles répliques, changement des règles de vente ou de la sauvegarde |

## 4. Contraintes
- Budget 0 €. Animations créées pour le projet (script Blender, comme Idle/Walk/Talk) ou animations libres de droits utilisables dans un jeu commercial, avec source et licence notées dans `docs/CREDITS_ASSETS.md`.
- GTX 1050, rendu Compatibility, 1080p Moyen : coût CPU des animations et du code PNJ à surveiller (mesure avec `--autotest=perf`).
- Sauvegardes et interactions existantes inchangées ; tests automatiques existants verts.

## 5. Livrables et critères d'acceptation
1. Un parcours joué (fenêtre réelle) montre : démarrage et arrêt progressifs d'un PNJ, un virage, un pivot quand on lui parle de côté, sans pied qui glisse ni rotation instantanée.
2. Interaction Malo complète rejouable : approche → il finit son geste → se tourne → écoute → échange avec carnet visible dans sa main → reprise d'activité. Captures de chaque étape et courte vidéo si les outils le permettent.
3. Vente : l'objet passe d'une main à l'autre au contact ; s'éloigner avant la remise interrompt sans débiter ; E deux fois, pause ou rechargement ne doublent jamais la vente (tests automatiques ajoutés).
4. Liste précise « texte → geste animé » : quelles actions, quels PNJ, où les voir.
5. Tests automatiques : machine d'états des PNJ, interruption, idempotence de la vente ; suite existante verte ; mesure de performance avant/après.
6. Ce qui n'a pas pu être vérifié visuellement est listé explicitement.

## 6. Risques et hypothèses
- Mes animations sont écrites en code, sans capture de mouvement : le rendu sera propre mais simple. Un retour de ta part sur vidéo est nécessaire pour juger la « justesse » des gestes.
- Objets en main (carnet, sachet, téléphone) : fixés à l'os de la main ; ils doivent rester cohérents avec les poses de doigts (pas de saisie réaliste par doigt, seulement une pose de prise).
- Pivot sur les pieds : sans cycle de pas de rotation dédié, un petit pas de côté simulé est nécessaire ; sinon les pieds glissent.
- Les anciens corps en formes simples ne sont plus utilisés : aucune adaptation nécessaire.

## 7. Jalons et estimation (jours, fourchette)
| Jalon | Contenu | Estimation |
|---|---|---|
| 1 | Contrôleur de mouvement (accélération, arrêt, vitesse d'animation, virage, pivot) + attentes variées, sur tous les modèles | 1,5–2,5 j |
| 2 | Bibliothèque de gestes (carnet, billets, tendre/recevoir, acquiescer, hésiter, détourner le regard, signe, arme) + accessoires en main | 2–3 j |
| 3 | Interaction Malo complète + machine d'états d'interaction (interruption, idempotence) | 1–2 j |
| 4 | Autres clients, amis, policiers, passants ; retrait de la narration redondante | 1,5–2,5 j |
| 5 | Optimisation, tests, captures et vidéo | 1–1,5 j |
Total : 7–11,5 jours.

## 8. À faire valider
Validé par Tony le 2026-11-27 (« Oui, validé »). Décision : gestes complétés par un pack d'animations CC0 (téléchargement autorisé : Quaternius ou équivalent), adaptés à notre squelette.
