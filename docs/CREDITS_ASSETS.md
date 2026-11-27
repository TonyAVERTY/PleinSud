# Crédits et licences des ressources

## Personnages 3D (assets/characters/)
| Fichier | Origine | Licence |
|---|---|---|
| `malo.glb`, `yanis.glb`, `nino.glb`, `ines.glb`, `loic.glb`, `inconnu.glb`, `nora.glb`, `theo.glb`, `police_m.glb`, `police_f.glb`, `crowd_0` à `crowd_7.glb` | Généré avec l'add-on MPFB 2.0.18 (Blender) à partir du pack « MakeHuman system assets » : maillage de base, peau `middleage_caucasian_male`, vêtements `male_casualsuit05` et `shoes03`, cheveux `short02`, sourcils `eyebrow002`, cils `eyelashes01`, yeux `low-poly` avec texture `grey` | Assets CC0 (domaine public) |

- Pack d'assets : `makehuman_system_assets_cc0.zip` (280 737 770 octets), https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip, page : https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html (tous les éléments utilisés y sont indiqués CC0).
- Add-on MPFB 2.0.18 : https://extensions.blender.org/add-ons/mpfb/ (SHA-256 `c075b3e9b94b8e5556a5f03f4653602d02ea306de08126e8f55ed6dee28a2dad`), licence GPL-3.0-or-later. C'est un outil de fabrication : il n'est pas distribué avec le jeu.
- Les peaux, vêtements, cheveux, sourcils, cils et yeux varient selon le personnage (voir `tools/blender/build_all.py`). Les logos imprimés sur certains vêtements du pack sont effacés des textures (`tools/blender/prep_textures.py`). Teintes de vêtements appliquées à l'export.
- Écharpe de Malo, bonnets et képis, capuche, et animations (attente, marche, conversation) : créées pour le projet, scripts dans `tools/blender/`.
- Les sources téléchargées sont conservées hors du dépôt, dans `Documents/PleinSud_sources/`.
- Un crédit visible « MakeHuman community (CC0) » n'est pas obligatoire, mais recommandé dans les crédits du jeu.
