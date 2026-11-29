Statut : validé (2026-11-29) — réponses aux 3 questions validées (sons libres CC0 à valider au téléchargement, déclencheurs proposés, lots 1 et 2 d abord)

# Cadrage — Rennes vivante, PNJ crédibles et trois moments de campagne

Branche prévue : `feat/vie-de-quartier`, partie de `main` (`d2e7820`).

## 0. État de départ (comparaison faite avant tout code)

- **Ta version = `main` local (`d2e7820`).** La copie de travail est propre (seuls `export_presets.cfg` et `games.zip` ne sont pas suivis). Aucune autre branche locale n'a de commit absent de `main`, aucun remisage.
- **Forgejo n'a que `68c72c1`** : il manque 35 commits, dont `npc_motion.gd`, `npc_look.gd`, les 8 modèles de foule et les 13 personnages nommés. Le push bute toujours sur la limite de taille du proxy (HTTP 413). Le travail se fera sur la version locale.
- **Ce qui fonctionne déjà et sera gardé :**
  - `npc_motion.gd` déduit l'animation du déplacement réel : attente, marche, petite course, course, cadence calée sur la vitesse au sol. Il gère aussi l'orientation visuelle lissée (tête et épaules d'abord), les regards, les acquiescements, les gestes de bras et les accessoires.
  - `npc_look.gd` oriente la colonne et la tête.
  - Gestes disponibles : `g_beckon`, `g_wave`, `g_phone`, `g_notebook`, `g_take`, `g_hand_out`, `g_count_money`, `g_shrug`, `g_cross_arms`, `ual_interact`, `ual_pickup`, `ual_sit_idle`, `ual_sit_talk`, `ual_talk`.
  - Accessoires : `carnet.glb` (carnet de Malo), `telephone.glb`, balcon de Yanis à deux chaises (`balcon_yanis.glb`).
  - `MapPlan` : grille praticable mesurée sur les vraies collisions avec A*, qui contourne déjà les personnes immobiles (sert au tracé de la carte).
- **Ce qui rend Rennes morte (constaté dans le code) :**
  - **Gares n'a aucun passant.** Il n'y a que les clients plantés à leur place et deux agents.
  - Les passants des autres quartiers (`_crowd`) sont **immobiles** : ils alternent attente et « parle ».
  - Les patrouilles vont et viennent sur une **ligne droite** (`rennes.update`), avec un **demi-tour instantané** et un arrêt sec quand le joueur est devant.
  - **Quatre écritures possibles de la position d'un PNJ**, sans arbitre central : la ronde (`rennes.update`), la colère et la poursuite (`main._update_npcs`), les à-coups de coup reçu et le retour au calme (tweens de `world.gd`), et le pas de côté devant une porte (lot précédent). Elles s'évitent au cas par cas (drapeaux `hostile`, `hold`, `is_staggered`).
  - Marché (12 h – 17 h) et concert (dès 17 h) **s'allument et s'éteignent d'un coup** (`_update_cdg`), sans transition.
  - L'épilogue se joue en **cartes plein écran** : on lit les gestes de Yanis au lieu de les voir.
  - **Aucun fichier audio dans le projet.** Tous les sons sont synthétisés (`audio_gen.gd` : clic, sirène, mouette…). Pas de voix, pas de musique de concert, pas de foule.

## 1. Objectif

Qu'une minute passée immobile dans la rue raconte quelque chose, et que la campagne offre trois moments vécus en personne (drôle, action, triste) dont on se souvient jusqu'aux fins.

## 2. Périmètre, par lots (chaque lot : commit, tests, captures, validation avant le suivant)

**Lot 1 — Socle « vie de rue » (indispensable à tout le reste)**
- Un seul pilote par PNJ (`street_life.gd`) avec un état : routine, conversation avec le joueur, scène, colère ou poursuite, arrestation. Lui seul écrit la position ; une scène ou une interaction prend la main puis la rend.
- Destinations réelles : porte d'immeuble, comptoir, banc, quai, arrêt, étal, panneau des départs, bouche de métro. Chacune a une place où s'arrêter et une action visible une fois arrivé (geste, assise, attente, entrée et disparition par une porte ou l'escalier du métro).
- Emplois du temps décalés et habitudes variées : pressé, flâneur qui hésite devant une vitrine, commerçant qui travaille, client.
- Déplacement : chemin sur la grille praticable de chaque quartier (y compris les décors construits au lancement). Démarrage et accélération, freinage avant l'arrêt, fin du pas. Virages en courbe, le haut du corps d'abord.
- Croisement dans un passage étroit : l'un attend et laisse passer. S'il reste bloqué, il cherche un autre chemin, sans vibrer sur place.
- Si le joueur lui parle : le PNJ finit son pas, se tourne vers lui, puis reprend une activité cohérente. Une porte verrouillée reste un obstacle.
- Patrouilles refaites sur ce socle : ronde à plusieurs points, demi-tour en courbe.
- Niveau de détail selon la distance : animation complète et évitement près du joueur, déplacement simplifié loin, gel hors du quartier courant.

**Lot 2 — La minute à Gares** (studio → rue → métro)
- Au moins trois vignettes lisibles sans prénom :
  1. une passante sort d'un immeuble, lève les yeux vers le panneau des départs, accélère et descend l'escalier du métro ;
  2. un client tient la porte d'un commerce à la personne qui sort, entre, attend son tour au comptoir, puis repart ;
  3. deux connaissances se reconnaissent : l'une ralentit, l'autre fait deux pas. Elles échangent quelques répliques, puis repartent chacune de son côté. En s'approchant au milieu de la conversation, on en entend la suite, en sous-titres localisés.
- Les départs de trains rythment la rue : flux vers la gare avant un départ.

**Lot 3 — Les autres quartiers**
- **Charles-de-Gaulle :** le marché se replie étal par étal, Nino transporte du matériel, les premiers spectateurs arrivent.
- **République :** des gens attendent sous l'abribus et se lèvent à l'arrivée du bus.
- **Sainte-Anne :** une terrasse se remplit à plusieurs, puis se vide table par table.
- Événements de quartier qui se déroulent même si le joueur les ignore, avec des périodes calmes et des anecdotes qui ne se répètent pas à chaque passage.

**Lot 4 — Le carnet de Malo (moment drôle)**
- À Gares, après une des premières rencontres, une rafale emporte une page. Le papier glisse sur le trottoir et on peut le rattraper. On lit la page (« Banc devant la gare : 2/5. Mouillé des deux côtés. »).
- Si on la rapporte, Malo garde son sérieux puis rit. Si on passe son chemin, il va la chercher lui-même.
- Il rappelle ce souvenir plus tard en une phrase. Le carnet garde le même aspect et le même bruit de fermeture jusqu'à la dernière scène.

**Lot 5 — Le concert de Charles-de-Gaulle (moment d'action)**
- On découvre le concert en passant, ou on reçoit une invitation de Nino.
- Pendant la dernière chanson, la sono se coupe et la foule continue le refrain. Nino appelle le joueur depuis le bord de la scène.
- Version « aider » : chercher l'enceinte de secours au stand, traverser la place (un passage se libère), relancer le final, et les gens se retournent.
- Version « rester dans le public » : le morceau finit avec les voix du quartier.
- Le lendemain, un habitant rappelle la version qui a eu lieu.

**Lot 6 — L'appel remis à demain (moment triste)**
- Un soir important pour le loyer, Yanis propose un appel. Trois issues :
  - **décrocher** ;
  - **« Je te rappelle après »** puis rappeler avant le coucher : il montre la deuxième chaise qu'il vient d'installer sur son balcon ;
  - **oublier** : un vocal au réveil, avec la chaise qui racle le sol et sa phrase. On peut ensuite rappeler et renouer.
- Le souvenir est enregistré. À Montpellier, devant le balcon, Yanis dit « Tu la vois mieux, en vrai ? », avec un vrai temps de silence.
- Les conditions des trois fins restent celles d'aujourd'hui.

**Lot 7 — Les scènes finales en personne**
- `_epi_meal()` et `_epi_third()` jouées dans le décor plutôt qu'en cartes. Yanis tire une chaise, cale le téléphone, lance le retardateur, court, rate le premier cadrage. La photo obtenue apparaît vraiment.
- Le carnet de Malo, s'il intervient, a le même aspect et le même bruit qu'à Rennes.
- Fin heureuse : on a le temps de retrouver la photo et de profiter des retrouvailles. Fins tragiques : visages, silence, souvenirs de la campagne, la chaise vide.
- Les sous-titres et les dialogues utiles sont gardés.

**Lot 8 — Sons localisés, sauvegardes, essais et vidéos**
- Sons placés dans l'espace et calés sur l'action visible : rideau de commerce, roulettes de caisse, conversation qui s'éloigne, applaudissements qui partent du premier rang (dépend de la question 1).
- Événements commencés, terminés ou ignorés enregistrés dans l'emplacement de sauvegarde. Ni dormir, ni recharger, ni changer de quartier, ni quitter une interaction ne doit doubler une récompense, rejouer une scène unique ou rendre un personnage de mission indisponible.
- Les cinq essais de ta demande, automatisés quand c'est possible.
- Deux vidéos enregistrées par le mode « Movie Maker » de Godot : une minute non coupée à Gares, caméra presque immobile, et un extrait du concert en mouvement.
- Un guide : où et quand aller pour voir chaque scène.

## 3. Hors périmètre
- Nouveaux quartiers, nouveaux modèles de personnages, nouvelles animations (je compose avec les clips et gestes existants).
- Changement des conditions des trois fins et de l'économie.
- Mesure sur ta GTX 1050 : je ne dispose que de l'Iris Xe. Je mesure ici et je te fournis un mode de mesure à lancer chez toi.

## 4. Contraintes
- Godot 4.7.2, rendu Compatibility. Préréglage « moyen » fluide sur GTX 1050 (cible : 60 images/s sur la sortie de métro la plus fréquentée). Pas de régression sur la suite de tests (68 modes aujourd'hui).
- Les systèmes existants sont réutilisés et complétés (`npc_motion`, `npc_look`, `MapPlan`, missions, appels de Yanis, souvenirs `camp.memories`), sans refonte de ce qui marche.

## 5. Critères d'acceptation
- Immobile une minute à Gares après la sortie du studio : au moins trois comportements compréhensibles sans prénom. On peut suivre un même passant de son départ à son activité finale.
- Un piéton bloqué attend ou contourne sans vibrer. Deux PNJ se laissent passer à une porte. Une patrouille tourne en courbe.
- Charles-de-Gaulle : transition marché → concert visible. Les deux versions du concert sont jouables et rappelées le lendemain.
- Appel de Yanis : les trois issues jouables, souvenir conservé après sauvegarde et rechargement, phrase à Montpellier.
- Les trois fins jouables, gestes visibles à l'écran, photo affichée.
- Aucune récompense doublée, aucune scène unique rejouée, aucun PNJ de mission bloqué, après sommeil, rechargement ou changement de quartier.
- Performances mesurées sur la place la plus fréquentée, machine indiquée. Suite complète verte.

## 6. Risques
- **Audio :** sans fichiers son, voix, foule qui chante, vocal de Yanis et musique de concert ne peuvent pas être crédibles en synthèse (question 1).
- **Animations :** pas de clip « monter un escalier » ni « tirer une chaise ». Je compose avec la marche, `ual_interact`, `g_take` et des déplacements d'objets. À juger sur vidéo.
- **Performances :** dizaines d'agents animés. Le niveau de détail selon la distance est indispensable, et la seule mesure sur GTX 1050 viendra de toi.
- **Volume :** c'est le plus gros chantier du projet. D'où les lots validés un par un.

## 7. Plan et estimation (fourchette)

| Lot | Contenu | Jours |
|---|---|---|
| 1 | Socle vie de rue, patrouilles, niveau de détail | 3 à 5 |
| 2 | Minute à Gares | 1,5 à 2,5 |
| 3 | Autres quartiers | 2 à 3 |
| 4 | Carnet de Malo | 1 à 1,5 |
| 5 | Concert | 2 à 3 |
| 6 | Appel de Yanis | 1 à 1,5 |
| 7 | Scènes finales | 2 à 3 |
| 8 | Sons, sauvegardes, essais, vidéos, guide | 1,5 à 2,5 |
| | **Total** | **14 à 22** |

## 8. Questions à trancher
1. **Sons.** Le projet n'a aucun fichier audio. Pour la foule qui chante, le vocal de Yanis, la chaise qui racle, les applaudissements et la musique du concert, je propose des sons sous licence libre (CC0) que tu télécharges ou dont tu valides le téléchargement. La voix de Yanis resterait en sous-titres. Autre possibilité : tout en synthèse avec des sous-titres, nettement moins vivant.
2. **Quand se déclenchent les moments ?**
   - Malo : le lendemain de sa première rencontre, à Gares, en fin de matinée.
   - Concert : premier soir de concert après avoir rencontré Nino (acte 2), invitation la veille.
   - Appel : la veille du prélèvement du loyer, à partir de 20 h.
3. **Ordre de livraison :** lot 1 et lot 2 d'abord, avec une vidéo de la minute à Gares à valider, puis le reste ?
