# Interface « Quai » (direction artistique v2)

Référence : « Plein Sud - Direction artistique v2 », piste **5a Quai** (recommandée), avec le papier de 5b pour les documents et la discrétion de 5c pour le HUD.
Tous les styles passent par `scripts/style.gd` (couleurs, polices, formes, thème). Une modification de bouton, de couleur ou de police s'y fait une seule fois.

- Jetons : `#0E1117` fond, `#161B23` panneau, `#212833` surélevé, `#3A4352` filets, `#EEF0F4` texte, `#F5B840` sodium (seul accent), `#FF6B5E` danger, `#FF8F3F` attention (toujours avec œil et hachure), lignes a `#6CA6E0` et b `#C9A3E6`.
- Formes : coins coupés (StyleBoxFlat, `corner_detail 1`), filet sodium de 3 px, hachure à 45° pour « désactivé » et « attention », pastilles de ligne, bandeaux en parallélogramme.
- Polices : Barlow Condensed (titres, chiffres), Atkinson Hyperlegible (texte), IBM Plex Mono (horloge, valeurs, touches) — licence OFL.
- Icônes : Tabler Icons (`assets/fonts/tabler-icons.ttf`, licence MIT, © Paweł Kuna). Seuls quelques pictogrammes sont référencés (`Style.ICONS`).
- Touches : clavier (touche carrée), boutons de manette (disque), gâchettes et pare-chocs (L1/R1…), doublées selon le périphérique réellement utilisé.
- « Mouvement réduit » (Paramètres > Interface) coupe le glissement et le fondu d'ouverture des panneaux.
