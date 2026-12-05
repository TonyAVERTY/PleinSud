# Crédits et licences des ressources

## Personnages 3D (assets/characters/)
| Fichier | Origine | Licence |
|---|---|---|
| `malo.glb`, `yanis.glb`, `nino.glb`, `ines.glb`, `loic.glb`, `inconnu.glb`, `nora.glb`, `theo.glb`, `police_m.glb`, `police_f.glb`, `crowd_0` à `crowd_7.glb` | Généré avec l'add-on MPFB 2.0.18 (Blender) à partir du pack « MakeHuman system assets » : maillage de base, peau `middleage_caucasian_male`, vêtements `male_casualsuit05` et `shoes03`, cheveux `short02`, sourcils `eyebrow002`, cils `eyelashes01`, yeux `low-poly` avec texture `grey` | Assets CC0 (domaine public) |

- Pack d'assets : `makehuman_system_assets_cc0.zip` (280 737 770 octets), https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip, page : https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html (tous les éléments utilisés y sont indiqués CC0).
- Add-on MPFB 2.0.18 : https://extensions.blender.org/add-ons/mpfb/ (SHA-256 `c075b3e9b94b8e5556a5f03f4653602d02ea306de08126e8f55ed6dee28a2dad`), licence GPL-3.0-or-later. C'est un outil de fabrication : il n'est pas distribué avec le jeu.
- Les peaux, vêtements, cheveux, sourcils, cils et yeux varient selon le personnage (voir `tools/blender/build_all.py`). Les logos imprimés sur certains vêtements du pack sont effacés des textures (`tools/blender/prep_textures.py`). Teintes de vêtements appliquées à l'export.
- Écharpe de Malo, bonnets et képis, capuche, et animations (attente, marche, conversation) : créées pour le projet, scripts dans `tools/blender/`.
- Protagoniste (`joueur_h.glb`, `joueur_f.glb`) : même origine (MPFB 2.0.18 + MakeHuman system assets CC0) : peaux `young_caucasian_male` / `young_caucasian_female`, vêtements `male_casualsuit04` / `female_casualsuit02`, chaussures `shoes03` / `shoes02`, cheveux `short02` / `ponytail01`. La tenue est découpée en pièces et complétée (manches et jambes longues tirées du maillage du corps) par `tools/blender/build_joueur.py` ; les couleurs viennent de la garde-robe du jeu.
- Accroupi (`ual_crouch_idle`, `ual_crouch_walk` dans `anims.glb`) : clips `Crouch_Idle_Loop` et `Crouch_Fwd_Loop` de l'Universal Animation Library (Quaternius, CC0), recibles comme les autres clips (`tools/blender/build_anims.py`).
- Les sources téléchargées sont conservées hors du dépôt, dans `Documents/PleinSud_sources/`.
- Un crédit visible « MakeHuman community (CC0) » n'est pas obligatoire, mais recommandé dans les crédits du jeu.

## Animations (assets/characters/anims.glb)
- Bibliothèque « Universal Animation Library » (version Standard) par Quaternius, licence CC0 1.0 : https://opengameart.org/content/universal-animation-library (archive `universal_animation_librarystandard.zip`, SHA-256 `18ff1a7215f4852b320203e8aaf02a1578b5c8eef9027fbaedfcedc7b85a3ac2`). Clips utilisés : Idle, Idle_Talking, Walk, Walk_Formal, Jog, Sprint, Interact, PickUp_Table, Hit_Chest, Hit_Head, Pistol_Aim/Shoot, Punch_Jab, Death, Sitting. Recibles sur notre squelette par `tools/blender/retarget.py`.
- Gestes créés pour le projet (`tools/blender/gestures.py`) : main tendue, saisie, « viens », salut, haussement d'épaules, carnet, comptage de billets, téléphone, bras croisés.

## Décors, mobilier et véhicules (assets/props/)
Fabriqués par les scripts `tools/blender/props/` (Blender 5.3) : `build_studio.py` (studio et battant de porte), `build_vehicles.py` (citadine générique sans marque, fourgon de police), `build_laverie.py` (intérieur de la laverie), `build_urbain.py` (bouche de métro, abribus, banc, caisson du panneau des départs). Les formes (meubles, carrosseries, machines) sont modélisées pour le projet ; les textures et quelques objets viennent des banques ci-dessous. Les images intégrées (courrier de loyer, affiche de concert fictive, écrans, plaques, tarifs, inscription « POLICE ») sont générées par `textures2d.py` ; la photo de Yanis est une capture du jeu (`--autotest=photo_yanis`) retouchée par `photo_vieillie.py`.

### Modèles Poly Haven — licence CC0 1.0 (https://polyhaven.com/license)
Téléchargés en glTF 1k via l'API (https://api.polyhaven.com/files/<nom>), textures réduites à 256–512 px à la fabrication.
| Modèle | Page | Utilisation |
|---|---|---|
| SchoolChair_01 | https://polyhaven.com/a/SchoolChair_01 | chaise du bureau (studio) |
| desk_lamp_arm_01 | https://polyhaven.com/a/desk_lamp_arm_01 | lampe d'architecte (studio) |
| potted_plant_02, potted_plant_04 | https://polyhaven.com/a/potted_plant_02 , https://polyhaven.com/a/potted_plant_04 | plantes (studio) |
| vintage_electric_kettle | https://polyhaven.com/a/vintage_electric_kettle | bouilloire (studio) |
| cardboard_box_01 | https://polyhaven.com/a/cardboard_box_01 | carton sur l'armoire (studio) |
| trashbag | https://polyhaven.com/a/trashbag | sac poubelle près de la porte (studio) |
| wicker_basket_01, wicker_basket_02 | https://polyhaven.com/a/wicker_basket_01 , https://polyhaven.com/a/wicker_basket_02 | paniers (studio, laverie) |
| metal_stool_02 | https://polyhaven.com/a/metal_stool_02 | tabourets (laverie) |
| plastic_monobloc_chair_01 | https://polyhaven.com/a/plastic_monobloc_chair_01 | chaise (laverie) |
| wall_clock | https://polyhaven.com/a/wall_clock | horloge (laverie) |

### Textures ambientCG — licence CC0 1.0 (https://docs.ambientcg.com/license/)
Téléchargées en 1K-JPG (https://ambientcg.com/get?file=<nom>_1K-JPG.zip) ; teintes appliquées à la fabrication, normales réduites à 512 px.
WoodFloor051 (parquet), PaintedPlaster017 (murs peints, porte), Wood049 et Wood051 (bois), Fabric030, Fabric036, Fabric061 (couette, matelas, plaid, sellerie, linge), Carpet016 (tapis, moquette auto), Tiles107 (faïence, carrelage), Metal032 (inox, tambours), Concrete034 (pneus). Pages : https://ambientcg.com/view?id=<nom>.

- Sources brutes conservées hors du dépôt : `Documents/PleinSud_sources/polyhaven/`, `ambientcg/` (liste et URL dans `_downloads.txt`).
- Polices Windows (Arial, Bahnschrift, Impact, Consolas) utilisées uniquement pour dessiner les images 2D ; elles ne sont pas distribuées (les seules polices livrées sont celles de `assets/fonts/`, ci-dessous).

### Textures de sol Poly Haven — licence CC0 1.0 (https://polyhaven.com/license)
Téléchargées en 1k (couleur, normale GL, rugosité) via `https://api.polyhaven.com/files/<nom>`, réduites (1024 / 512 / 256 px) dans `assets/textures/sols/`. Projetées à plat par `shaders/sol.gdshader`.
| Fichier du jeu | Texture | Page | Utilisation |
|---|---|---|---|
| `asphalte_*` | asphalt_02 | https://polyhaven.com/a/asphalt_02 | chaussées |
| `esplanade_*` | large_grey_tiles | https://polyhaven.com/a/large_grey_tiles | trottoirs et parvis de Gares |
| `calcaire_*` | rectangular_paving | https://polyhaven.com/a/rectangular_paving | esplanade Charles-de-Gaulle, Montpellier |
| `granit_dalles_*` | granite_tile | https://polyhaven.com/a/granite_tile | quais de République, bordures |
| `pave_*` | cobblestone_floor_08 | https://polyhaven.com/a/cobblestone_floor_08 | place Sainte-Anne |

Montpellier et lieux de fin (balcon de Yanis, ensemble de terrasse, palmier) : `tools/blender/props/build_sud.py` (chaises monobloc et olivier en pot : modèles Poly Haven déjà listés). Eau : `shaders/eau.gdshader`.

Commerces vus de la rue, vélos, arceaux, descentes d'eau : `tools/blender/props/build_boutiques.py` (modélisés pour le projet, textures ambientCG listées plus haut). Noms d'enseignes fictifs.

## Polices (assets/fonts/)
| Fichier | Famille | Licence |
|---|---|---|
| `BarlowCondensed-SemiBold.ttf`, `BarlowCondensed-Bold.ttf` | Barlow Condensed (The Barlow Project Authors) | SIL Open Font License 1.1 (`OFL_barlowcondensed.txt`) |
| `AtkinsonHyperlegible-Regular.ttf`, `AtkinsonHyperlegible-Bold.ttf` | Atkinson Hyperlegible (Braille Institute of America) | SIL Open Font License 1.1 (`OFL_atkinsonhyperlegible.txt`) |
| `IBMPlexMono-Medium.ttf` | IBM Plex Mono (IBM Corp.) | SIL Open Font License 1.1 (`OFL_ibmplexmono.txt`) |

- Source : dépôt officiel Google Fonts, https://github.com/google/fonts (dossiers `ofl/barlowcondensed`, `ofl/atkinsonhyperlegible`, `ofl/ibmplexmono`), téléchargées le 2026-11-27.
- L'OFL autorise l'inclusion dans un jeu vendu ; seule la vente des polices seules est interdite. Les fichiers de licence sont livrés à côté des polices.

## Sons enregistrés (assets/audio/)
Sons de Joseph Sardin, BigSoundBank (https://bigsoundbank.com), diffusés en CC0 1.0 d'après la page de licence du site (https://bigsoundbank.com/licenses.html) : usage libre, crédit non obligatoire mais apprécié (« Joseph Sardin – BigSoundBank.com »). Téléchargés le 2026-12-01 au format OGG ; les originaux sont conservés hors du dépôt, dans `Documents/PleinSud_sources/sons_bigsoundbank/`. Chaque fichier du jeu est un extrait, ramené en mono, normalisé, avec un fondu en fin.

| Fichier du jeu | Son d'origine | Extrait | SHA-256 de l'original |
|---|---|---|---|
| `rideau.wav` | n° 2475, « Manual roller shutter, closing out. #2 » (https://bigsoundbank.com/manual-roller-shutter-closing-out-2-s2475.html) | 6,6 s → 9,6 s | `d45ac76337d16bbeb483c5edef5dbd37094406d7444cc90ed95883211a5410b0` |
| `roulettes.wav` (en boucle) | n° 1316, « Devil handling #1 » (https://bigsoundbank.com/detail-1316-devil-handling-1.html) | 8,25 s → 10,5 s | `c2553fabffff58dec39f4f5c3ca43122087082fbc31976c1819a14e06f31f926` |
| `chaise.wav` | n° 666, « Chair » (https://bigsoundbank.com/chair-s0666.html) | 23,9 s → 24,8 s | `022ae53f70ba68e6c930a96026e4383e9e11a212a1a3f8d068192b6709851529` |
| `applaudissements.wav` | n° 3518, « Applause from 40 People #2 » (https://bigsoundbank.com/applause-from-40-people-2-s3518.html) | 1,5 s → 7,8 s | `937e57e2df719e4f996321134e6e64e3b06a3227a7177678d3893eecb8dff827` |

Les autres sons du jeu (cagettes, voix des passants, musique et chœur du concert, coupure de la sono, vent, papier, carnet…) sont synthétisés par `scripts/audio_gen.gd`.

## Voix des personnages
- `assets/voices/*.mp3` : voix françaises générées avec ElevenLabs (modèle eleven_v3, voix de la bibliothèque dont certaines premium, abonnement Creator, usage commercial autorisé), à partir des répliques du jeu (`tools/voices/manifest.json`) et de la distribution `tools/voices/voices.json`.

## Intérieurs des commerces (assets/props/boutique_*.glb)
Produits, caisse enregistreuse, tabourets, chaises, bouteilles, livres, fruits : modèles CC0 de Poly Haven (https://polyhaven.com),
posés et allégés par `tools/blender/props/phlib.py` (téléchargement : `tools/blender/props/fetch_polyhaven.py`).
Modèles utilisés : CashRegister_01, croissant, carrot_cake, strawberry_chocolate_cake, hamburger_buns, wicker_basket_01, wooden_crate_01,
food_apple_01, lemon, yellow_onion, bananas, wine_bottles_01, russian_food_cans_01, long_life_food, multi_cleaner_bottle,
all_purpose_cleaner, tea_set_01, brass_pot_01, vintage_electric_kettle, painted_wooden_stool, WoodenChair_01, potted_plant_02,
postcard_set_01, stationery_supplies, desk_lamp_arm_01.

Pharmacie : les boîtes de médicaments et flacons sont générés par `tools/blender/props/build_boutiques.py` (noms de produits fictifs, textures dessinées avec Pillow) ; seule la caisse enregistreuse vient de Poly Haven.
Librairie : les livres (dos et couvertures, titres fictifs) sont générés par `tools/blender/props/build_boutiques.py` ; Poly Haven fournit seulement les cartes postales, la papeterie, la lampe et la caisse.
Épicerie, boulangerie, café : paquets, conserves, bocaux, bouteilles, pains, tasses, machine à café, ardoises sont générés par `tools/blender/props/packlib.py` (noms de produits fictifs) ; Poly Haven fournit les fruits, caisses, gâteaux, croissants, chaises, tabourets, plante, bouilloire et caisse enregistreuse.

## Ambiances et circulation (assets/audio/*.ogg)
Sons de Joseph Sardin, BigSoundBank (https://bigsoundbank.com), CC0 1.0 (https://bigsoundbank.com/licenses.html). Téléchargés le 2026-12-03 au format OGG, découpés, ramenés en mono 32 kHz, bouclés avec un fondu enchaîné (`ffmpeg`). Les titres et numéros sont ceux de la page du site ; les adresses des pages sont déduites du titre et du numéro.

| Fichier du jeu | Son d'origine | Extrait | SHA-256 de l'original |
|---|---|---|---|
| `ville.ogg` | n° 0608, « Street and Roads » (https://bigsoundbank.com/street-and-roads-s0608.html) | 5 s → 65 s, boucle sans raccord (fondu enchaîné de 3 s) | `d1c5e84bc894410987a3825512003a28a977bf9a57d1cd073988fee084080929` |
| `nuit.ogg` | n° 0621, « Night after rain » (https://bigsoundbank.com/night-after-rain-s0621.html) | 3 s → 58 s, boucle | `af90a64e4e87e1ef075224f7115b443cc11fe0658506a343d91ac660beb5ea6d` |
| `pluie.ogg` | n° 1290, « Rain on concrete » (https://bigsoundbank.com/rain-on-concrete-s1290.html) | 5 s → 55 s, boucle | `72a8ebd83b33f3cd27ccc7b17a9c44b73f7aea0161de68176c182167839b3dbc` |
| `foule.ogg` | n° 2969, « Outside Talks #2 » (https://bigsoundbank.com/outside-talks-2-s2969.html) | 8 s → 58 s, boucle, mono | `835e297daf11aca316c76ae8a0484de0d40d1e9dc8a3413dd9c6dba54fab26fe` |
| `marche.ogg` | n° 2728, « Outdoor Market #1 » (https://bigsoundbank.com/outdoor-market-1-s2728.html) | 10 s → 65 s, boucle, mono | `e44724348024b127377bddb3dd5f124420e68eb0cf5ef607810eb74166246c28` |
| `voiture.ogg` | n° 2987, « Car passing 50km/h #3 » (https://bigsoundbank.com/car-passing-50km-h-3-s2987.html) | 0 s → 11 s, mono | `0d6d2fedbefa8aa4d2b0245978b34f711e2f94c2aca5c96eb1f50a5ff073b4f9` |
| `klaxon.ogg` | n° 0258, « Recent Car Horn #2 » (https://bigsoundbank.com/recent-car-horn-2-s0258.html) | complet, mono, volume −3 dB | `4f3a1667ef23b14ee2af93e98cec35817a6a6b8f19351bcdebe13a38bd3bc32c` |

Usage : `scripts/ambiance.gd` (fond de ville, nuit, pluie, foule de terrasse, marché) et `scripts/traffic.gd` (passage de voiture, klaxon).

## Bibliothèque cartoon (assets/art/) — refonte artistique, lot 1
Modèles **créés pour le projet** avec Blender 5.3 en ligne de commande (`tools/blender/art/build_facade_kit.py`, `build_rue_kit.py`, `build_perso.py`), sans ressource externe :
façades modulaires (`fac_*.glb`), mobilier de rue et végétation (`rue_*.glb`), personnages (`art_*.glb`, construits sur le squelette de `assets/characters/crowd_0.glb`, lui-même issu de MPFB/MakeHuman CC0).
Textures de sol de la scène de démonstration : ambientCG (CC0), déjà listées plus haut. Aucune licence supplémentaire.
