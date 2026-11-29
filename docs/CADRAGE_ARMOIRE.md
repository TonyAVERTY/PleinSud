Statut : validé (2026-11-29), avec l'ajustement de Tony : 3 lignes de 9 cases

# Cadrage — armoire du studio (rangement)

Branche : `feat/armoire-studio`, partie de `feat/icones-inventaire`.

## 1. Contexte et objectif
Une fouille ou une arrestation saisit toute la weed portée sur soi. Le joueur doit pouvoir laisser ses affaires au studio, dans l'armoire qui existe déjà (modèle et collision, sans interaction), pour ne pas sortir avec tout son stock.

## 2. Périmètre
- « Ouvrir l'armoire » en la regardant (ligne de vue vérifiée comme pour les autres objets).
- Panneau : l'armoire en 3 lignes de 9 cases (27), le sac en dessous (9 cases), avec les icônes des objets.
  - Clic, A ou Entrée : déplace la pile entière.
  - Clic droit, X (clavier ou manette) : déplace une seule unité.
  - Échap, B ou E : ferme le panneau.
- Objets concernés : tous ceux de l'inventaire (weed, clés). Une pile fait au plus 10 unités de weed, comme dans le sac.
- Chaque lot de weed garde sa variété et sa qualité, dans l'armoire comme dans le sac.
- Ce qui est rangé n'est pas porté : ni saisi en cas de fouille ou d'arrestation, ni repéré par une patrouille.
- La weed reprise ne passe pas d'elle-même en main.
- Objectif d'une vente acceptée sans assez de weed sur soi : il indique ce qui reste dans l'armoire.
- Objectifs du jour : la weed rangée compte comme disponible.
- Sauvegarde du contenu de l'armoire. Une ancienne sauvegarde démarre avec une armoire vide.
- Les commandes sont coupées tant que le panneau est ouvert, et T ne s'ouvre pas par-dessus.

## 3. Hors périmètre
Perquisition du studio (l'armoire reste sûre), autres meubles, nouveaux objets, glisser-déposer entre cases.

## 4. Critères d'acceptation
- Déposer puis reprendre ne perd ni ne duplique rien, variétés et qualités comprises.
- Une fouille ne saisit que ce qui est porté.
- Le contenu revient tel quel après un rechargement.
- Armoire pleine ou sac plein : rien n'est perdu, un message le dit.
- Pas de commandes actives derrière le panneau.
- Captures en 1280×720 et 1920×1080, sans texte qui déborde (`sonde_hud`).
- Suite complète verte.
