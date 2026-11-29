Statut : validé (2026-11-29), décision de Tony pour l'impasse réelle : fin annoncée (pas de dépannage)

# Cadrage — objectifs : toujours une solution

Branche : `fix/objectifs-sans-impasse`, partie de `feat/armoire-studio`.

## 1. Objectif
L'objectif affiché donne toujours une action faisable. Exemple : plus de graines alors qu'il faut faire pousser pour vendre → aller acheter des graines à la Graineterie des Quais, à République.

## 2. Problèmes relevés (lecture du code)
1. Bac vide et plus de graines : l'objectif disait « Replante le bac du studio », ce qui était impossible.
2. Vente acceptée sans weed, bac vide, plus de graines : « replante le bac, ou annule la demande ».
3. Objectif du jour « Replanter le bac du studio (20 €) » : prix faux (seule la graine coûte, 6 € la classique).
4. Objectif du jour « Commander des graines… (Téléphone → Stock) » : faux, les graines s'achètent seulement à la graineterie.
5. Sac plein à la récolte : rien n'explique comment faire de la place.
6. Impasse réelle : ni weed, ni graine, et le découvert ne permet plus d'acheter une graine ni de payer le métro.

## 3. Périmètre
- Ordre des solutions : reprendre de la weed dans l'armoire, récolter, attendre la plante, replanter, acheter des graines (graine classique et métro aller-retour payables sans passer sous −200 €).
- Graines à acheter : repère posé sur la graineterie, puis sur le studio une fois la graine achetée, retiré une fois plantée. Il ne remplace ni une mission ni un repère choisi par le joueur.
- Vente acceptée trop grosse pour ce qui reste, sans moyen d'en refaire : annuler la demande et vendre le reste à quelqu'un d'autre.
- Impasse réelle : l'objectif l'annonce clairement (pas de dépannage).
- Textes des objectifs du jour corrigés. Récolte prête plus tard dans la journée : l'heure est donnée. Sac presque plein : rappel de l'armoire.

## 4. Hors périmètre
Équilibrage des prix, nouvelles sources de revenus, dépannage par Yanis.

## 5. Critères d'acceptation
- Sur toutes les combinaisons (graines, bac, sac, armoire, argent, vente acceptée), l'objectif n'est jamais vide et ne propose jamais une action impossible.
- L'impasse n'est annoncée que lorsqu'il n'y a vraiment plus rien à faire.
- Suite complète verte.
