# Images 2D des objets (courrier, affiche, écrans, plaques, affichages de la laverie).
#   python tools/blender/props/textures2d.py
# Les images vont dans tools/blender/_cache/props/2d/ ; elles sont intégrées aux .glb à la fabrication.
import os, random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "_cache", "props", "2d")
os.makedirs(OUT, exist_ok=True)
F = "C:/Windows/Fonts/"


def font(name, size):
    return ImageFont.truetype(F + name, size)


def paper_noise(im, amount=10, seed=1):
    rnd = random.Random(seed)
    px = im.load()
    w, h = im.size
    for _ in range(w * h // 6):
        x, y = rnd.randrange(w), rnd.randrange(h)
        r, g_, b = px[x, y][:3]
        d = rnd.randint(-amount, amount)
        px[x, y] = (max(0, min(255, r + d)), max(0, min(255, g_ + d)), max(0, min(255, b + d)))
    return im


def letter():
    # avis d'échéance de loyer (agence fictive), papier légèrement froissé et plié en trois
    im = Image.new("RGB", (620, 877), (246, 244, 238))
    d = ImageDraw.Draw(im)
    d.rectangle((40, 40, 230, 92), fill=(30, 70, 120))
    d.text((52, 50), "IMMO", font=font("bahnschrift.ttf", 22), fill=(255, 255, 255))
    d.text((52, 70), "VILAINE GESTION", font=font("bahnschrift.ttf", 15), fill=(255, 255, 255))
    d.text((40, 104), "12 quai Lamartine · 35000 Rennes", font=font("arial.ttf", 14), fill=(90, 90, 90))
    d.text((360, 150), "Locataire", font=font("arial.ttf", 15), fill=(90, 90, 90))
    d.text((360, 170), "Studio 12, rue des Goélands", font=font("arial.ttf", 15), fill=(30, 30, 30))
    d.text((360, 190), "35000 Rennes", font=font("arial.ttf", 15), fill=(30, 30, 30))
    d.text((40, 260), "AVIS D'ÉCHÉANCE", font=font("arialbd.ttf", 34), fill=(20, 20, 20))
    d.text((40, 302), "Période du 1er au 30 novembre", font=font("arial.ttf", 17), fill=(60, 60, 60))
    y = 360
    rows = [("Loyer", "385,00 €"), ("Provisions sur charges", "45,00 €"), ("", ""), ("TOTAL À PAYER", "430,00 €")]
    for lbl, val in rows:
        if lbl:
            f = font("arialbd.ttf", 19) if lbl.startswith("TOTAL") else font("arial.ttf", 18)
            d.text((60, y), lbl, font=f, fill=(25, 25, 25))
            d.text((450, y), val, font=f, fill=(25, 25, 25))
            d.line((60, y + 30, 560, y + 30), fill=(200, 200, 200), width=1)
        y += 44
    d.text((40, 600), "Prélèvement automatique le 5 du mois.", font=font("arial.ttf", 16), fill=(60, 60, 60))
    d.text((40, 624), "En cas de retard, des frais de relance seront appliqués.", font=font("arial.ttf", 16), fill=(160, 30, 30))
    for k in range(9):
        d.line((40, 690 + k * 18, 560 - (k % 3) * 60, 690 + k * 18), fill=(185, 185, 185), width=2)
    for fy in (292, 585):   # plis
        d.line((0, fy, 620, fy), fill=(222, 220, 212), width=3)
    paper_noise(im, 6)
    im.save(os.path.join(OUT, "courrier_loyer.png"))
    # enveloppe à fenêtre
    e = Image.new("RGB", (512, 256), (238, 234, 222))
    de = ImageDraw.Draw(e)
    de.rectangle((40, 120, 300, 200), fill=(250, 250, 246), outline=(205, 205, 200), width=2)
    de.text((52, 132), "Studio 12, rue des Goélands", font=font("arial.ttf", 15), fill=(40, 40, 40))
    de.text((52, 154), "35000 Rennes", font=font("arial.ttf", 15), fill=(40, 40, 40))
    de.rectangle((400, 24, 482, 84), outline=(150, 40, 40), width=2)
    de.text((410, 44), "LETTRE", font=font("arial.ttf", 13), fill=(150, 40, 40))
    paper_noise(e, 6, 2)
    e.save(os.path.join(OUT, "enveloppe.png"))


def poster():
    # affiche de concert fictive, collée au mur au-dessus du lit
    im = Image.new("RGB", (600, 850), (232, 92, 46))
    d = ImageDraw.Draw(im)
    for i in range(14):
        d.ellipse((300 - 40 * i, 330 - 40 * i, 300 + 40 * i, 330 + 40 * i), outline=(250, 200, 70) if i % 2 else (40, 30, 60), width=10)
    d.rectangle((0, 600, 600, 850), fill=(36, 28, 52))
    d.text((40, 620), "NUITS DE LA VILAINE", font=font("impact.ttf", 56), fill=(250, 210, 80))
    d.text((40, 692), "3 soirs · 12 groupes · quai Saint-Cyr", font=font("bahnschrift.ttf", 26), fill=(240, 240, 240))
    d.text((40, 738), "VEN 14 · SAM 15 · DIM 16", font=font("bahnschrift.ttf", 34), fill=(240, 120, 80))
    d.text((40, 790), "entrée libre", font=font("arial.ttf", 22), fill=(200, 200, 210))
    im = im.filter(ImageFilter.GaussianBlur(0.6))
    paper_noise(im, 14, 3)
    im.save(os.path.join(OUT, "affiche_concert.png"))


def laptop_screen():
    # tableur des comptes (rappelle l'action « Consulter tes comptes »)
    im = Image.new("RGB", (640, 400), (250, 250, 252))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 640, 28), fill=(40, 120, 70))
    d.text((10, 5), "comptes_novembre.ods", font=font("arial.ttf", 15), fill=(255, 255, 255))
    for c in range(6):
        d.line((60 + c * 100, 40, 60 + c * 100, 400), fill=(210, 210, 210))
    for r in range(15):
        y = 40 + r * 24
        d.line((0, y, 640, y), fill=(215, 215, 215))
    lines = [("Loyer", "-430"), ("Courses", "-62"), ("Forfait", "-15"), ("Laverie", "-9"), ("Métro", "-38"), ("", ""), ("Solde", "-50")]
    for i, (a, b) in enumerate(lines):
        d.text((66, 46 + i * 24), a, font=font("arial.ttf", 15), fill=(30, 30, 30))
        d.text((170, 46 + i * 24), b, font=font("arial.ttf", 15), fill=(200, 40, 40) if b.startswith("-") else (30, 30, 30))
    d.rectangle((400, 60, 620, 220), outline=(120, 120, 120))
    for k, hgt in enumerate([120, 40, 25, 20, 60]):
        d.rectangle((420 + k * 40, 210 - hgt, 445 + k * 40, 210), fill=(200, 70, 60))
    im.save(os.path.join(OUT, "ecran_portable.png"))
    # écran du téléphone (verrouillé, notification)
    p = Image.new("RGB", (180, 380), (20, 30, 60))
    dp = ImageDraw.Draw(p)
    for y in range(380):
        dp.line((0, y, 180, y), fill=(20 + y // 12, 30 + y // 16, 70 + y // 8))
    dp.text((40, 50), "07:42", font=font("bahnschrift.ttf", 40), fill=(255, 255, 255))
    dp.rounded_rectangle((12, 150, 168, 200), 10, fill=(240, 240, 245))
    dp.text((22, 158), "Banque", font=font("arialbd.ttf", 13), fill=(30, 30, 30))
    dp.text((22, 177), "Solde : -50,00 €", font=font("arial.ttf", 12), fill=(60, 60, 60))
    p.save(os.path.join(OUT, "ecran_telephone.png"))


def plate(text="GZ-417-RN", name="plaque"):
    im = Image.new("RGB", (520, 110), (248, 248, 248))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 519, 109), outline=(20, 20, 20), width=4)
    for x0 in (0, 470):
        d.rectangle((x0 + 4, 4, x0 + 46, 105), fill=(20, 60, 160))
    d.text((14, 70), "F", font=font("arialbd.ttf", 26), fill=(255, 255, 255))
    d.text((484, 70), "35", font=font("arialbd.ttf", 20), fill=(255, 255, 255))
    d.text((62, 12), text, font=font("ARIALNB.TTF", 80), fill=(15, 15, 15))
    im.save(os.path.join(OUT, name + ".png"))


def laverie():
    # écran de la centrale de paiement et tarifs affichés
    im = Image.new("RGB", (400, 300), (15, 40, 70))
    d = ImageDraw.Draw(im)
    d.text((20, 14), "KER ÉCUME", font=font("bahnschrift.ttf", 34), fill=(255, 210, 90))
    d.text((20, 60), "Choisissez votre machine", font=font("arial.ttf", 20), fill=(220, 235, 255))
    for i in range(6):
        x, y = 20 + (i % 3) * 125, 100 + (i // 3) * 90
        free = i not in (1, 4)
        d.rounded_rectangle((x, y, x + 112, y + 76), 8, fill=(40, 160, 90) if free else (190, 70, 50))
        d.text((x + 10, y + 6), "%d" % (i + 1), font=font("bahnschrift.ttf", 32), fill=(255, 255, 255))
        d.text((x + 10, y + 46), "libre" if free else "12 min", font=font("arial.ttf", 18), fill=(255, 255, 255))
    im.save(os.path.join(OUT, "laverie_ecran.png"))
    t = Image.new("RGB", (400, 560), (250, 250, 245))
    d = ImageDraw.Draw(t)
    d.rectangle((0, 0, 400, 70), fill=(20, 110, 120))
    d.text((20, 14), "TARIFS", font=font("bahnschrift.ttf", 40), fill=(255, 255, 255))
    rows = [("Lavage 8 kg", "4,50 €"), ("Lavage 18 kg", "8,50 €"), ("Séchage 10 min", "1,00 €"), ("Lessive", "0,50 €"), ("", ""), ("Ouvert 7j/7", "7h – 22h")]
    for i, (a, b) in enumerate(rows):
        d.text((20, 100 + i * 66), a, font=font("arial.ttf", 28), fill=(30, 30, 30))
        d.text((260, 100 + i * 66), b, font=font("arialbd.ttf", 28), fill=(20, 110, 120))
    t.save(os.path.join(OUT, "laverie_tarifs.png"))
    # étiquettes numérotées des machines
    for i in range(1, 9):
        n = Image.new("RGB", (128, 128), (20, 110, 120))
        dn = ImageDraw.Draw(n)
        dn.text((40 if i < 10 else 20, 12), str(i), font=font("bahnschrift.ttf", 96), fill=(255, 255, 255))
        n.save(os.path.join(OUT, "num_%d.png" % i))
    # panneau de commande d'un lave-linge (affichage + boutons)
    c = Image.new("RGB", (512, 128), (225, 228, 230))
    dc = ImageDraw.Draw(c)
    dc.rectangle((20, 24, 190, 104), fill=(25, 35, 30))
    dc.text((34, 36), "40°  0:42", font=font("consolab.ttf", 34), fill=(110, 240, 140))
    for k in range(4):
        dc.ellipse((220 + k * 62, 44, 260 + k * 62, 84), fill=(70, 75, 80), outline=(40, 40, 40), width=3)
    dc.rectangle((470, 30, 490, 98), fill=(60, 60, 60))
    c.save(os.path.join(OUT, "panneau_machine.png"))


def police():
    im = Image.new("RGB", (1024, 230), (225, 228, 235))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 196, 1024, 214), fill=(200, 30, 40))
    d.text((40, 0), "POLICE", font=font("arialbd.ttf", 190), fill=(18, 40, 110))
    im.save(os.path.join(OUT, "police_flanc.png"))


def coussin():
    # coussin rayé de la deuxième chaise du balcon de Yanis
    im = Image.new("RGB", (256, 256), (240, 232, 210))
    d = ImageDraw.Draw(im)
    for k in range(0, 256, 32):
        d.rectangle((k, 0, k + 14, 256), fill=(40, 95, 150))
    d.rectangle((0, 0, 255, 255), outline=(200, 190, 170), width=6)
    paper_noise(im, 8, 6)
    im.save(os.path.join(OUT, "coussin_raye.png"))


if __name__ == "__main__":
    coussin()
    police()
    letter()
    poster()
    laptop_screen()
    plate()
    plate("FK-062-LB", "plaque2")
    laverie()
    print("images 2D :", sorted(os.listdir(OUT)))
