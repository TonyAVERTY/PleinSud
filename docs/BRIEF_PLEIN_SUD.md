# Brief de cadrage — Campagne « Plein Sud » (à valider)

## Objectif
Campagne solo jouable du réveil (notification bancaire) aux trois fins, intégrée au jeu existant (téléphone, HUD, contrôles, 3 emplacements de sauvegarde). Windows, GTX 1050, 0 €, tout en français.

## Périmètre
- Ouverture : réveil, volets, 2 notifications (banque −50 €, Yanis), objectif 480 € net avant la fin du jour 5, branche « loyer en retard » rattrapable.
- Rennes : 4 quartiers compacts (Gares, Charles de Gaulle, République, Sainte-Anne), métro ligne a (Gares → CDG → République → Sainte-Anne) et ligne b (Gares → Saint-Germain → Sainte-Anne) dans les deux sens, bus (arrêts vérifiés sur plan STAR), commerces fictifs.
- Personnages : Yanis, Malo (affaire récurrente), Inès, Nino, une scène sans gain par ami.
- 4 actes : Cinq jours / Tout le monde se connaît (nourrices) / Ça commence à faire du bruit (voiture, téléphone chiffré) / Le départ (1 000 000 €, dernière soirée).
- Culture arcade, mélanges imaginaires, lots identifiés, avis, satisfaction / confiance / dépendance, demande « laisse-moi tranquille ».
- Police : patrouille dès le jour 1, paliers d'événements scénarisés sauvegardés.
- 3 fins déterministes (décisions enregistrées), séquence heureuse à Montpellier commune.
- Sauvegarde complète par emplacement avec valeurs par défaut pour les anciennes sauvegardes ; sauvegarde avant le départ conservée.
- Outils de test dev (saut d'acte, forçage des fins), simulation d'économie, descriptions et chemins pour les images 2D.

## Hors périmètre (v1)
Vrais plans et noms de commerces réels, quartiers complets, multijoueur, doublage, poursuite policière générée par simple seuil d'argent.

## Livraison par jalons jouables
1. **J1 Ouverture** : studio, notifications, objectif 480 €, loyer réussi/manqué + branche retard, nouveau modèle de sauvegarde.
2. **J2 Rennes** : 4 quartiers, métro a/b aller-retour, bus, patrouille jour 1.
3. **J3 Acte 1–2** : Malo, culture, lots/avis, clients et jauges, Inès/Nino, nourrices.
4. **J4 Acte 3** : voiture, téléphone chiffré, police par paliers, retour de l'affaire Malo.
5. **J5 Acte 4 + fins** : proposition de Yanis, dernière soirée, Montpellier, 3 fins, cas limites.
6. **J6 Économie & recette** : simulation (million atteignable), outils dev, tests.

## Critères d'acceptation
- Un parcours = exactement une fin, sans aléatoire ; cas « amitié faible + Malo réglé » → fin 3 au ton adapté.
- Aucun prélèvement / gain / récompense doublé après rechargement.
- Métro testé dans les deux sens ; loyer testé réussi et manqué ; reprise de sauvegarde après décision Malo.
- Tests automatiques headless OK à chaque jalon ; montants et seuils dans un seul fichier de données.

## Risques
Volume (très gros chantier : plusieurs sessions), performance GTX 1050 (ressources 3D légères), écriture dialogues (longue), données STAR à vérifier en ligne.
