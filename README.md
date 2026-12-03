# Plein Sud

Jeu narratif à la première personne, Godot 4.7 (GDScript, rendu GL Compatibility).

Rennes, un studio, un solde à −50 € et un loyer dans cinq jours. Yanis, ton meilleur ami, t'attend dans le Sud. Pour partir, il suffit d'avoir de quoi vivre là-bas et un loyer à jour : à toi de choisir quand.

Un sachet se vend 10 € : la weed paie le loyer, pas le départ. L'argent sérieux vient des contrats du quartier, reçus par message : aider un voisin rapporte quelques euros, livrer un colis sous le nez des patrouilles bien plus, braquer une épicerie ou une pharmacie encore plus, avec l'alarme, la poursuite et la garde à vue en cas d'échec.

## Lancer
1. Ouvrir Godot 4.7 ou plus récent, « Importer », choisir `project.godot` de ce dossier.
2. Appuyer sur F5.

En ligne de commande : `godot --path .`

## Commandes (modifiables dans Paramètres)
ZQSD : se déplacer · Souris : regarder · E : agir · T : téléphone · Tab : carte (afficher / masquer) · M : carte agrandie · C : s'accroupir (maintenir) · Ctrl : sprinter · Espace : sauter · F5 : changer de vue · Échap : pause (ferme d'abord le téléphone)

La manette est prise en charge (onglet Manette des paramètres).

## Sauvegardes et réglages
Trois emplacements de sauvegarde. La partie est sauvegardée au réveil.

Le dossier garde le nom interne du projet : `%APPDATA%\Godot\app_userdata\Kerdalu - Brume (prototype)\`.

## Tests automatiques (bac à sable, sans toucher à tes sauvegardes)
```
godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=depart
godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=contrats
godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=cinematique
godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=laverie
godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=pause
godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=settings
godot --headless --path . -- --test-sandbox --autotest=menu1
godot --headless --path . scenes/main.tscn -- --test-sandbox --slot=2 --autotest=persist1
godot --headless --path . scenes/main.tscn -- --test-sandbox --slot=2 --autotest=persist2
```
(`persist1` puis `persist2` dans deux processus séparés, après `menu1`.) La liste complète des modes est dans `scripts/autotest.gd`.

## Cinématiques et voix
Les dialogues qui font avancer l'histoire (Yanis, Malo, Nino, Inès, Loïc, la police, l'épilogue) passent en cinématique : bandes noires, HUD effacé, plan serré sur celui qui parle.

Chaque réplique peut être dite : le jeu cherche `assets/voices/<voix>_<empreinte>.mp3` et, sans fichier, garde le sous-titre. Les voix françaises sont générées avec ElevenLabs :

1. Recenser les répliques (le manifeste `tools/voices/manifest.json` est déjà fourni) :
   `godot --headless --path . scenes/main.tscn -- --test-sandbox --autotest=cinematique --voice-capture=$PWD/tools/voices/manifest.json`
2. Choisir les voix dans `tools/voices/voices.json`.
3. Générer : `ELEVENLABS_API_KEY=... python3 tools/voices/generate_voices.py --dry-run`, puis sans `--dry-run`.
4. Ouvrir le projet dans Godot pour importer les fichiers.

Les voix de la bibliothèque ElevenLabs demandent un abonnement payant, qui couvre aussi l'usage commercial.

Guide des scènes du quartier : `docs/GUIDE_SCENES.md`.

## Lancer tous les tests d'un coup
```
python3 tools/tests/run_all.py            # tous les modes headless, en parallèle (GODOT=chemin si godot n'est pas dans le PATH)
python3 tools/tests/run_all.py dette commerces
python3 tools/tests/run_all.py --list     # les modes et leur catégorie
```
Les sauvegardes de chaque test sont isolées ; les modes en plusieurs processus (persist, parcours, reveil, ancienne, missions, carte) sont enchaînés automatiquement. Les modes qui demandent une vraie fenêtre (captures, films, plein écran, mesures) sont ignorés : `--all` les inclut. La suite tourne aussi sur GitHub à chaque envoi (`.github/workflows/tests.yml`).
