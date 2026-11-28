# Kerdalu — Brume (prototype)

Simulateur narratif à la première personne, Godot 4 (GDScript, rendu GL Compatibility).

## Lancer
1. Ouvrir Godot 4.3 ou plus récent, « Importer », choisir `project.godot` de ce dossier.
2. Appuyer sur F5.

En ligne de commande : `godot --path .`

## Commandes (modifiables dans Paramètres)
ZQSD : se déplacer · Souris : regarder · T : téléphone · Tab : carte (afficher / masquer) · M : carte agrandie · E : agir · Échap : pause (ferme d'abord le téléphone)

Les sauvegardes et réglages sont dans `%APPDATA%\Godot\app_userdata\Kerdalu - Brume (prototype)\`.

## Images optionnelles
Déposer les fichiers dans `assets/` :
- `assets/textures/enseigne_ker_ecume.jpg`
- `assets/portraits/loic.jpg`
- `assets/portraits/inconnu.jpg`

## Tests automatiques (bac à sable, sans toucher à tes sauvegardes)
```
godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=laverie
godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=arret
godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=pause
godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=settings
godot --headless --path . -- --test-sandbox --autotest=menu1
godot --headless --path . scenes/main.tscn -- --test-sandbox --slot=2 --autotest=persist1
godot --headless --path . scenes/main.tscn -- --test-sandbox --slot=2 --autotest=persist2
```
(`persist1` puis `persist2` dans deux processus séparés, après `menu1`.)
