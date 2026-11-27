# Retire les logos imprimés sur certains vêtements du pack (le jeu n'affiche aucune marque).
# Python système avec Pillow : python tools/blender/prep_textures.py
# Écrit dans tools/blender/_cache/ (ignoré par git), utilisé ensuite par charlib.build().
import os, sys
from PIL import Image, ImageFilter

# Dossier des vêtements du pack (copie de <données MPFB>/clothes). Variable PREP_SRC pour en changer.
SRC = os.environ.get("PREP_SRC", os.path.join(os.path.expanduser("~"), "Documents", "PleinSud_sources", "clothes_src"))
CACHE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "_cache")
S = 4  # les boîtes ci-dessous sont données sur une image de 512 px ; les textures font 2048 px

# vêtement -> liste de boîtes (x0, y0, x1, y1) à effacer
LOGOS = {
    "female_casualsuit01": [(362, 82, 452, 162)],
    "female_casualsuit02": [(362, 82, 452, 162)],
    "male_casualsuit06": [(222, 66, 324, 108), (98, 58, 154, 86), (372, 82, 390, 98)],
}


def clean(name, boxes):
    src = os.path.join(SRC, name, name + "_diffuse.png")
    im = Image.open(src).convert("RGB")
    for (x0, y0, x1, y1) in boxes:
        b = (x0 * S, y0 * S, x1 * S, y1 * S)
        # couleur de l'étoffe : médiane d'un anneau de 6 px autour de la boîte
        ring = []
        px = im.load()
        for x in range(b[0] - 24, b[2] + 24, 8):
            for y in (b[1] - 24, b[3] + 24):
                ring.append(px[x, y])
        for y in range(b[1] - 24, b[3] + 24, 8):
            for x in (b[0] - 24, b[2] + 24):
                ring.append(px[x, y])
        ring.sort(key=lambda c: sum(c))
        col = ring[len(ring) // 2]
        patch = Image.new("RGB", (b[2] - b[0], b[3] - b[1]), col)
        im.paste(patch, b[:2])
        # adoucit les bords pour ne pas laisser de rectangle visible
        pad = 28
        region = im.crop((b[0] - pad, b[1] - pad, b[2] + pad, b[3] + pad)).filter(ImageFilter.GaussianBlur(10))
        mask = Image.new("L", region.size, 0)
        inner = Image.new("L", (region.size[0] - 2 * pad + 16, region.size[1] - 2 * pad + 16), 255)
        mask.paste(inner, (pad - 8, pad - 8))
        mask = mask.filter(ImageFilter.GaussianBlur(12))
        im.paste(region, (b[0] - pad, b[1] - pad), mask)
    os.makedirs(CACHE, exist_ok=True)
    out = os.path.join(CACHE, name + "_diffuse.png")
    im.save(out)
    print("OK", out)


if __name__ == "__main__":
    for n, bx in LOGOS.items():
        clean(n, bx)
