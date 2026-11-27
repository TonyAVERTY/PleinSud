# Tirage « vieille photo » à partir de la capture du jeu (mode --autotest=photo_yanis).
#   python tools/blender/props/photo_vieillie.py <capture.png>
import os, sys, random
from PIL import Image, ImageEnhance, ImageFilter, ImageDraw, ImageOps

src = Image.open(sys.argv[1]).convert("RGB")
w, h = src.size
cw = int(h * 0.75)
im = src.crop(((w - cw) // 2, 0, (w + cw) // 2, h)).resize((384, 512), Image.LANCZOS)
im = ImageEnhance.Contrast(im).enhance(0.82)
im = ImageEnhance.Color(im).enhance(0.7)
warm = Image.new("RGB", im.size, (255, 214, 160))
im = Image.blend(im, Image.composite(warm, im, Image.new("L", im.size, 255)), 0.18)
# vignettage et grain
mask = Image.new("L", im.size, 0)
ImageDraw.Draw(mask).ellipse((-60, -60, im.size[0] + 60, im.size[1] + 60), fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(70))
im = Image.composite(im, Image.blend(im, Image.new("RGB", im.size, (70, 50, 35)), 0.55), mask)
rnd = random.Random(4)
px = im.load()
for _ in range(im.size[0] * im.size[1] // 3):
    x, y = rnd.randrange(im.size[0]), rnd.randrange(im.size[1])
    d = rnd.randint(-14, 14)
    r, g, b = px[x, y]
    px[x, y] = (max(0, min(255, r + d)), max(0, min(255, g + d)), max(0, min(255, b + d)))
im = im.filter(ImageFilter.GaussianBlur(0.5))
# bord blanc jauni du tirage
out = ImageOps.expand(im, border=(22, 22, 22, 22), fill=(236, 228, 208))
out = out.resize((256, 341), Image.LANCZOS)
dst = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "textures", "photo_yanis.png")
out.save(os.path.normpath(dst))
print("photo :", os.path.normpath(dst), out.size)
