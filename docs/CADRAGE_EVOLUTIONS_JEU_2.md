Statut : validé (2026-11-28)

# Cadrage — Évolutions de jeu 2 : sauvegarde au réveil, création de personnage, accroupi, carte et missions de commerces

Projet : Plein Sud (Godot 4.7, rendu Compatibility). Base : branche `feat/refonte-menus` (commit fa5445e).

## 0. Constat sur la version actuelle (avant tout code)

Parcours lu dans le code réellement chargé : `scenes/chargement.tscn` → `menu.tscn` → `main.tscn` (`scripts/main.gd`, quartiers construits par `scripts/rennes.gd` + `scripts/world.gd`, interface `scripts/ui.gd`).

**Pourquoi tu n'as pas de carte en jouant :**
- **Tab ouvre le téléphone**, pas une carte : `scripts/settings.gd:21` (`toggle_phone` = `KEY_TAB`) et `project.godot` (même touche). Aucune action « carte » n'existe dans l'Input Map, ni au clavier ni à la manette (`scripts/gamepad.gd`). Le jalon 4 l'avait noté : « T = téléphone / Tab = carte supposés dans le brief ne sont pas appliqués ; à trancher ».
- La seule « carte » (`scripts/map_view.gd`, ouverte par `open_map()` dans `main.gd:3040`) est un **écran plein, bloquant** (contrôles coupés), atteignable uniquement par le bouton « Voir sur la carte » quand on n'a plus de graines, ou depuis le métro. Ce n'est pas une minicarte.
- Même ouverte, elle n'aide pas à se repérer : c'est un **schéma de 5 pastilles** (stations reliées par les lignes a/b) avec deux étiquettes codées en dur (« Graines », « Vêtements »). Pas de rues, pas de position ni d'orientation du joueur dans le quartier, pas de portes de commerces, pas de découverte, pas d'itinéraire.

**Autres constats utiles :**
- Sommeil (`main.gd:1791` `sleep()` → `_sleep_sequence()` → `_wake_up()`) : aucune écriture de sauvegarde. La sauvegarde existe (`save_game()` `main.gd:542`, `SaveManager.write_slot` avec fichier `.tmp` puis remplacement) : base réutilisable pour une écriture atomique.
- Protagoniste (`scripts/player.gd`) : **mannequin en boîtes et sphères** (torse, jambes, tête-boule), bras de 1re personne en boîtes. Accroupi = capsule 1,75 → 1,05 m, œil 1,62 → 0,98 m, et en vue extérieure une simple compression du modèle (journal, jalon 3). Les PNJ, eux, ont des maillages humains générés par `tools/blender/*.py` avec `assets/characters/anims.glb`.
- Aucun écran de création de personnage ni prénom du joueur.

**Commerces réellement présents dans la version actuelle :**

| Commerce | Quartier | Visitable aujourd'hui ? | Service existant |
|---|---|---|---|
| Fil & Aiguille (vêtements) | Sainte-Anne | **Oui** (porte, intérieur, vendeuse, cabine) | Achat, essayage |
| Graineterie des Quais | République | **Non** : on achète depuis le trottoir (point d'interaction devant la façade, `world.gd:1260`) | Achat de graines |
| Laverie Ker Écume | Gares | **Non** : salle vue par la vitrine (`world.gd:1495`) ; Loïc attend devant | Lieu du client Loïc |
| La Terrasse, Café des Quais, Le Fumoir (cafés) | Gares / République / Sainte-Anne | Non : devanture décorative (premiers mètres d'intérieur) | Aucun |
| Boulangerie, pharmacie, librairie, épicerie (façades générées) | Divers | Non : décor | Aucun |

Garage, atelier de téléphonie et armurerie sportive **n'existent pas**. Saint-Germain est une station sans quartier jouable ; Montpellier est un quartier de fin d'histoire.

Conséquence : « valider à l'intérieur, pas devant la façade » impose de **rendre visitables** les commerces qui recevront une mission. C'est le plus gros poste du lot 4.

## 1. Contexte et objectif
Le joueur se perd (pas de carte utilisable), perd sa progression s'il oublie de sauvegarder, ne s'identifie pas à un mannequin sans visage, et l'accroupi ne se voit pas. Résultat attendu : quatre améliorations jouables, au clavier, à la souris et à la manette, sans casser les trois emplacements ni les anciennes sauvegardes.

## 2. Utilisateurs
Joueurs PC (Windows), clavier/souris ou manette, écran à partir de 1280×720.

## 3. Périmètre (MoSCoW)

| Priorité | Contenu | Estimation |
|---|---|---|
| Must | **A. Sauvegarde au réveil** : ordre fin du sommeil → conséquences de la nuit appliquées une fois (cultures, messages, loyer, missions, fins) → joueur à côté du lit → écriture atomique → « Partie sauvegardée » ; échec = ancienne sauvegarde intacte + « Réessayer » ; rien si on annule ou si on ouvre seulement le menu du lit | 1–1,5 j |
| Must | **B. Carte** : Tab = carte (T = téléphone), action manette réattribuable avec glyphe réel ; minicarte en haut à gauche non bloquante + carte agrandie ; plan du quartier (rues/passages praticables tirés du rectangle marchable et des façades), position + orientation, nom du quartier, stations, portes des commerces aux vraies coordonnées ; Gares découvert, autres grisés (noms et stations lisibles), découverte à la première visite, mémorisée par emplacement ; sélection d'un commerce (nom, activité, suivre) ; itinéraire inter-quartiers (station à prendre, correspondance) puis repère jusqu'à la porte ; cohabitation HUD / dialogues / téléphone en 1280×720 | 4–6 j |
| Must | **C. Missions de découverte** (laverie, graineterie, Fil & Aiguille) : une mission par commerce visitable, introduites progressivement, la première faisable à −50 € transport compris ; même étape dans le téléphone et sur la carte ; validation après l'action à l'intérieur ; étape et repère restaurés au rechargement sans redonner la récompense ; réutilisation des demandes existantes | 3–4 j |
| Must | **D. Commerces visitables** pour porter ces missions : graineterie et laverie (porte, intérieur praticable, comptoir, gérant) | 3–4 j |
| Must | **E. Création de personnage** : Nouvelle partie → emplacement libre → écran Homme/Femme + Prénom (accents, tirets, apostrophes, clavier virtuel à la manette) avec aperçu 3D rotatif, éclairage neutre → confirmation → intro Yanis ; retour = emplacement laissé libre ; prénom et apparence sauvegardés ; prénom utilisé dans quelques répliques et le profil du téléphone ; anciennes sauvegardes chargées sans refaire l'intro (apparence par défaut, prénom à saisir une fois ou par défaut : voir question 4) | 2–3 j |
| Must | **F. Deux modèles adultes du protagoniste** (homme, femme) remplaçant le mannequin : proportions, visage, mains, vêtements en volume, chaussures au sol ; animations marche/interaction/accroupi ; 1re personne (mains, avant-bras, manches, téléphone main gauche) et cabine cohérentes ; vêtements de `wardrobe.gd` adaptés aux deux silhouettes | 5–8 j |
| Must | **G. Accroupi crédible** sur les deux modèles : genoux pliés, bassin bas, buste incliné, pieds au sol, pas courts à cadence liée à la vitesse ; transitions dans les deux sens et en changeant de direction ; caméra 1re personne descendue progressivement à la vraie hauteur des yeux, synchronisée avec pose et capsule ; maintien sous obstacle bas ; vérification derrière un comptoir avec `cop_sees_player` | 2–3 j |
| Should | Captures en jeu (deux personnages, accroupi, carte avec itinéraire) | 0,5 j |
| Won't | Nouveaux quartiers (Saint-Germain jouable), système de quêtes générique au-delà des missions de découverte, assets payants, modèles des PNJ retouchés | — |

**Total : 19,5 à 29 jours**, à livrer jalon par jalon.

## 4. Contraintes
- Godot 4.7.2, rendu Compatibility, cible GTX 1050 / Intel Iris Xe (budget : les deux modèles ne doivent pas faire baisser la mesure « Auto » actuelle).
- Modèles produits par le pipeline existant `tools/blender/` (assets libres, crédits dans `docs/CREDITS_ASSETS.md`) ; pas d'asset payant.
- Format de sauvegarde rétrocompatible (champs ajoutés avec valeurs par défaut), trois emplacements conservés.
- Aucune donnée personnelle hors du poste : le prénom reste dans le fichier de sauvegarde local.

## 5. Livrables et critères d'acceptation
1. Dormir (confirmer) → réveil à 07:00 du bon jour, à côté du lit, contrôles actifs → « Partie sauvegardée » ; quitter juste après, relancer, charger : même jour, heure, position, argent, plante, messages, mission. Annuler / ouvrir le menu du lit : fichier inchangé (horodatage vérifié). Écriture forcée en échec : fichier précédent intact, bouton Réessayer. Loyer ou fin déclenchés la nuit : c'est l'état final qui est écrit.
2. En jeu, Tab affiche/masque la minicarte en haut à gauche, T ouvre le téléphone, la touche manette affichée est celle attribuée. Le marqueur suit position et cap en tournant, après un trajet en métro et après rechargement. Grisés / découverts conformes, mémorisés par emplacement. Un commerce sélectionné donne : station à prendre (si autre quartier), puis repère vers la porte.
3. Chaque commerce visitable a une mission ; validation impossible depuis la façade ; rechargement = même étape, pas de double récompense ; la première se termine avec −50 € de départ, transport compris.
4. Création complète au clavier, à la souris et à la manette ; prénoms « Élodie », « Jean-Pierre », « N'Golo » acceptés ; retour = emplacement libre ; Yanis dit le prénom au premier appel.
5. Les deux modèles visibles et cohérents en 3e personne, 1re personne, cabine ; accroupi conforme au point G ; capture de chaque cas.
6. Tous les modes de test existants (46) verts + nouveaux tests ; build Windows exporté.

## 6. Risques et hypothèses
- **Modèles humains (risque principal)** : la qualité « crédible » dépend du pipeline Blender et des bases libres disponibles ; je ferai des captures de validation avant d'intégrer partout.
- Rendre des commerces visitables modifie collisions et façades : risque de régressions (audit `collision_audit.gd` à relancer).
- Changer Tab → carte modifie une habitude et des textes (toasts, tutoriel) : tous à mettre à jour ; les joueurs ayant réattribué leurs touches gardent leur choix.
- Tests surtout en headless avec entrées simulées ; manette physique non disponible ici (comme aux jalons précédents).

## 7. Jalons
1. A — Sauvegarde au réveil (rapide, indépendant).
2. B — Carte + touches (règle le blocage principal).
3. D + C — Commerces visitables et missions.
4. F + E — Modèles puis écran de création (l'aperçu a besoin des modèles).
5. G — Accroupi sur les deux modèles.
6. Parcours continu de vérification, captures, journal, export.

Branche proposée : `feat/evolutions-jeu-2`, créée depuis `feat/refonte-menus` (pas encore fusionnée dans `main`).

## 8. Décisions de Tony (2026-11-28)
1. Touches : Tab = carte, T = téléphone par défaut (les réglages déjà personnalisés restent). Manette : croix directionnelle haut = carte, réattribuable.
2. Commerces des missions : **graineterie (République) et laverie (Gares)** rendues visitables, plus Fil & Aiguille (déjà visitable). Pas de nouveau commerce, pas de café visitable. Donc trois missions de découverte : laverie (Gares, faisable à −50 €, la première), graineterie (République, métro), Fil & Aiguille (Sainte-Anne, métro, essai en cabine puis vendeuse).
3. Saint-Germain reste une simple station (pas de quartier).
4. Anciennes sauvegardes : au premier chargement, l'écran de création est proposé une fois (apparence + prénom), sans refaire l'introduction ni perdre la progression.
5. Les `.import` des polices et `export_presets.cfg` (modifications locales) restent hors de la branche.
