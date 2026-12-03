# Intérieurs de commerces vus depuis la rue (premiers mètres derrière la vitrine) + vélo et arceau.
#   blender -b --python tools/blender/props/build_boutiques.py
# Repère d'un kit : origine au sol, au centre de la vitrine (plan de façade, z = 0) ; la boutique s'étend vers -Z sur 2,1 m,
# largeur 2,4 m (x ±1,2), hauteur 2,6 m. La rue est du côté +Z.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from proplib import *
from proplib import _new_obj, _mats, _imgs, CACHE
import bmesh
from mathutils import Vector
from phlib import ph, reset_ph

W, D, H = 1.2, 2.1, 2.6


def fresh():
    reset()
    reset_ph()
    _mats.clear()
    _imgs.clear()
    random.seed(11)


def shell(floor_m, wall_m, light_col=(1.0, 0.93, 0.8)):
    plane("sol", (0, 0.005, -D / 2), 2 * W, D, floor_m, "+y")
    plane("plafond", (0, H, -D / 2), 2 * W, D, mat("Plafond_boutique", color=(0.9, 0.9, 0.88), rough=0.9), "-y")
    plane("fond", (0, H / 2, -D), 2 * W, H, wall_m, "+z")
    plane("cote_g", (-W, H / 2, -D / 2), D, H, wall_m, "+x")
    plane("cote_d", (W, H / 2, -D / 2), D, H, wall_m, "-x")
    lum = mat("Plafonnier", color=(1, 1, 1), rough=0.5, emit=light_col, emit_strength=3.0)
    for x in (-0.55, 0.55):
        box("plafonnier", (x, H - 0.02, -1.0), (0.6, 0.02, 0.25), lum, 0.0)


PALETTE = None


def palette():
    cols = [(0.8, 0.15, 0.1), (0.95, 0.75, 0.15), (0.15, 0.35, 0.75), (0.2, 0.55, 0.3), (0.95, 0.95, 0.92), (0.55, 0.3, 0.6), (0.9, 0.5, 0.15), (0.12, 0.12, 0.14)]
    return [mat("Produit_%d" % i, color=c, rough=0.45) for i, c in enumerate(cols)]


def shelf_unit(x, z, w, depth, h, levels, fill, wood):
    box("montant", (x - w / 2, h / 2, z), (0.03, h, depth), wood, 0.003)
    box("montant", (x + w / 2, h / 2, z), (0.03, h, depth), wood, 0.003)
    box("dos_etagere", (x, h / 2, z - depth / 2 + 0.01), (w, h, 0.02), wood, 0.0)
    for k in range(levels):
        y = 0.12 + k * (h - 0.2) / max(1, levels - 1)
        box("tablette", (x, y, z), (w, 0.025, depth), wood, 0.003)
        if k < levels - 1:
            fill(x, y + 0.0125, z, w, depth)


def products(x, y, z, w, depth, P, kind="boite"):
    n = int(w / 0.09)
    for i in range(n):
        px = x - w / 2 + 0.06 + i * (w - 0.1) / max(1, n - 1)
        m = P[random.randrange(len(P))]
        hgt = random.choice([0.12, 0.16, 0.2, 0.24])
        if kind == "bouteille":
            cyl("bouteille", (px, y + hgt / 2 + 0.02, z), 0.03, hgt + 0.06, m, "y", 10)
        elif kind == "boite_ronde":
            cyl("conserve", (px, y + 0.055, z), 0.035, 0.11, m, "y", 12)
        else:
            box("paquet", (px, y + hgt / 2, z), (0.07, hgt, min(0.18, depth - 0.05)), m, 0.0)


# ---------- produits : vrais modèles (Poly Haven, CC0) ----------
# largeur approximative (m) d'une pièce posée sur une étagère, pour les aligner sans qu'elles se chevauchent
SIZES = {"long_life_food": 0.5, "russian_food_cans_01": 0.2, "multi_cleaner_bottle": 0.12, "wine_bottles_01": 0.7,
         "medical_box": 0.3, "plastic_container": 0.4, "book_encyclopedia_set_01": 0.5, "binder_notebook": 0.35,
         "hamburger_buns": 0.42, "stationery_supplies": 0.32, "all_purpose_cleaner": 0.14}
HEIGHTS = {"long_life_food": 0.24, "russian_food_cans_01": 0.12, "multi_cleaner_bottle": 0.23, "wine_bottles_01": 0.3,
           "medical_box": 0.2, "plastic_container": 0.25, "book_encyclopedia_set_01": 0.26, "binder_notebook": 0.28,
           "hamburger_buns": 0.1, "stationery_supplies": 0.12, "all_purpose_cleaner": 0.24}


def stock(models, x, y, z, w, tris=450, hscale=1.45):
    """Remplit une tablette (centre x, dessus y) de pièces réelles, de gauche à droite."""
    px = x - w / 2 + 0.05
    i = random.randrange(len(models))
    while True:
        m = models[i % len(models)]
        i += 1
        wd = SIZES[m] * hscale
        if px + wd > x + w / 2 - 0.03:
            break
        fit = ("x", wd * 0.9) if m == "binder_notebook" else ("y", HEIGHTS[m] * hscale * random.uniform(0.9, 1.1))   # le classeur est plat : on le cale sur sa largeur
        ph(m, px + wd / 2, y, z, rot=random.uniform(-0.08, 0.08), fit=fit, tris=tris)
        px += wd + 0.015


def heap(model, cx, y, cz, n, radius, fit_h, tris=300):
    """Tas de fruits ou légumes (disposition en spirale) sur un plateau."""
    for k in range(n):
        a = k * 2.4
        r = radius * math.sqrt((k + 0.5) / n)
        ph(model, cx + math.cos(a) * r, y + (0.025 if k > n * 0.6 else 0.0), cz + math.sin(a) * r, rot=random.uniform(0, 6.28),
           fit=("y", fit_h * random.uniform(0.9, 1.1)), tris=tris)


# ---------- épicerie ----------
def epicerie():
    fresh()
    wood = mat("Etagere_blanche", color=(0.88, 0.88, 0.86), rough=0.5)
    shell(mat("Sol_epicerie", tex="Tiles107", tint=(0.75, 0.76, 0.78), uv=1.0), mat("Mur_epicerie", tex="PaintedPlaster017", tint=(1.0, 0.98, 0.92), uv=2.0))
    shelf_unit(-0.35, -1.85, 1.6, 0.4, 2.0, 5, lambda x, y, z, w, d: stock(["long_life_food", "russian_food_cans_01", "multi_cleaner_bottle", "russian_food_cans_01"], x, y, z, w), wood)
    shelf_unit(-W + 0.22, -1.0, 1.2, 0.4, 1.8, 4, lambda x, y, z, w, d: stock(["russian_food_cans_01", "long_life_food", "wine_bottles_01"], x, y, z, w), wood)
    # vitrine réfrigérée éclairée côté droit
    box("frigo", (W - 0.35, 1.0, -1.3), (0.6, 2.0, 0.65), mat("Frigo", color=(0.85, 0.86, 0.88), rough=0.3), 0.01)
    box("frigo_vitre", (W - 0.66, 1.05, -1.3), (0.02, 1.7, 0.55), mat("Vitre_frigo", color=(0.8, 0.9, 0.95), rough=0.03, alpha=0.3, double=True), 0.0)
    box("frigo_lumiere", (W - 0.36, 1.85, -1.3), (0.5, 0.02, 0.55), mat("Neon_frigo", color=(1, 1, 1), emit=(0.85, 0.95, 1.0), emit_strength=3.0), 0.0)
    for k in range(4):
        ph("wine_bottles_01", W - 0.55, 0.3 + k * 0.42, -1.3, rot=math.pi / 2, fit=("y", 0.3), tris=500)
    # étal de fruits et légumes devant la vitrine
    box("etal", (-0.15, 0.3, -0.35), (1.4, 0.56, 0.36), mat("Bois_etal", tex="Wood049", uv=1.0), 0.006)
    for k, (crate, fruit, n, fh) in enumerate([("wooden_crate_01", "food_apple_01", 9, 0.08), ("wooden_crate_01", "lemon", 9, 0.07), ("wooden_crate_01", "yellow_onion", 10, 0.07)]):
        cx = -0.65 + k * 0.5
        ph(crate, cx, 0.56, -0.35, fit=("x", 0.46), tris=900)
        heap(fruit, cx, 0.7, -0.35, n, 0.13, fh * 1.5)
    ph("bananas", 0.3, 0.56, -0.35, rot=0.4, fit=("x", 0.5), tris=900)
    # comptoir et caisse
    box("comptoir", (0.6, 0.5, -0.5), (0.7, 1.0, 0.5), wood, 0.01)
    ph("CashRegister_01", 0.6, 1.0, -0.5, fit=("x", 0.34), tris=1800)
    join_by_material()
    export("boutique_epicerie")


# ---------- boulangerie ----------
def boulangerie():
    fresh()
    crust = [mat("Croute_%d" % i, color=c, rough=0.75) for i, c in enumerate([(0.72, 0.45, 0.18), (0.62, 0.36, 0.14), (0.82, 0.58, 0.28)])]
    shell(mat("Sol_boulangerie", tex="Tiles107", tint=(0.85, 0.8, 0.7), uv=0.8), mat("Mur_boulangerie", tex="PaintedPlaster017", tint=(1.0, 0.92, 0.78), uv=2.0),
          (1.0, 0.88, 0.68))
    wood = mat("Bois_boulangerie", tex="Wood049", tint=(1.1, 0.95, 0.8), uv=1.0)
    # présentoir vitré en façade intérieure : viennoiseries et gâteaux
    box("vitrine_bas", (0, 0.45, -0.75), (2.1, 0.9, 0.55), wood, 0.01)
    box("vitrine_verre", (0, 1.08, -0.6), (2.1, 0.36, 0.02), mat("Verre_presentoir", color=(0.85, 0.92, 0.95), rough=0.03, alpha=0.25, double=True), 0.0, rot=(0.3, 0, 0))
    box("plateau_vitrine", (0, 0.91, -0.75), (2.0, 0.02, 0.5), mat("Inox_vitrine", color=(0.8, 0.8, 0.8), rough=0.3, metal=0.7), 0.0)
    for i in range(8):
        ph("croissant", -0.85 + i * 0.12, 0.92, -0.68 - (i % 2) * 0.12, rot=random.uniform(-0.6, 0.6), fit=("x", 0.13), tris=700)
    for i, (m, x) in enumerate([("carrot_cake", -0.2), ("strawberry_chocolate_cake", 0.2), ("carrot_cake", 0.6), ("strawberry_chocolate_cake", 0.95)]):
        ph(m, x, 0.92, -0.8, rot=random.uniform(0, 6.28), fit=("x", 0.2), tris=900)
    ph("hamburger_buns", -0.55, 0.92, -0.9, fit=("x", 0.36), tris=900)
    ph("CashRegister_01", 0.85, 0.92, -0.95, rot=math.pi, fit=("x", 0.3), tris=1500)
    # paniers de pain contre le mur du fond
    for k in range(3):
        bx = -0.75 + k * 0.75
        box("table_pain", (bx, 0.4, -1.9), (0.62, 0.8, 0.4), wood, 0.01)
        ph("wicker_basket_01", bx, 0.8, -1.9, fit=("x", 0.55), tris=1200)
        for j in range(4):
            c = cyl("baguette", (bx - 0.18 + j * 0.12, 1.1, -1.9), 0.03, 0.55, crust[j % 3], "y", 10)
    shelf_unit(0.0, -2.0, 2.2, 0.3, 2.2, 3, lambda x, y, z, w, d: stock(["hamburger_buns"], x, y, z, w, hscale=1.0) if y > 1.4 else None, wood)
    join_by_material()
    export("boutique_boulangerie")


# ---------- café / bar ----------
def cafe():
    fresh()
    shell(mat("Sol_cafe", tex="WoodFloor051", tint=(0.75, 0.62, 0.5), uv=1.8), mat("Mur_cafe", tex="PaintedPlaster017", tint=(0.55, 0.42, 0.35), uv=2.0),
          (1.0, 0.8, 0.55))
    wood = mat("Bois_comptoir", tex="Wood051", tint=(1.2, 1.0, 0.85), uv=1.2)
    stool = mat("Tabouret", color=(0.1, 0.1, 0.1), rough=0.4, metal=0.6)
    box("comptoir", (0.55, 0.55, -1.45), (1.2, 1.1, 0.5), wood, 0.01)
    box("comptoir_dessus", (0.55, 1.12, -1.45), (1.26, 0.04, 0.58), mat("Zinc", color=(0.7, 0.7, 0.72), rough=0.25, metal=0.8), 0.006)
    ph("CashRegister_01", 0.2, 1.14, -1.45, rot=math.pi / 2 + 3.14, fit=("x", 0.32), tris=1500)
    ph("vintage_electric_kettle", 0.85, 1.14, -1.55, fit=("x", 0.26), tris=1500)
    ph("tea_set_01", 0.6, 1.14, -1.35, fit=("x", 0.4), tris=2500)
    # étagères de bouteilles et miroir au fond
    plane("miroir", (0.4, 1.75, -D + 0.01), 1.4, 0.8, mat("Miroir_bar", color=(0.8, 0.82, 0.85), rough=0.05, metal=1.0), "+z", "full")
    for y in (1.4, 1.75, 2.1):
        box("etagere_bar", (0.4, y, -D + 0.12), (1.5, 0.025, 0.2), wood, 0.003)
        stock(["wine_bottles_01"], 0.4, y + 0.012, -D + 0.12, 1.4, tris=600)
    # tabourets au comptoir, deux tables rondes près de la vitrine avec leurs chaises
    for x in (0.2, 0.6, 1.0):
        ph("painted_wooden_stool", x, 0, -1.05, rot=random.uniform(0, 6.28), fit=("y", 0.62), tris=700)
    for (tx, tz) in ((-0.65, -0.45), (-0.6, -1.4)):
        cyl("table_pied", (tx, 0.36, tz), 0.025, 0.72, stool, "y", 8)
        cyl("table_dessus", (tx, 0.73, tz), 0.3, 0.025, mat("Marbre_table", color=(0.9, 0.88, 0.84), rough=0.2), "y", 20)
        ph("brass_pot_01", tx, 0.74, tz, fit=("y", 0.12), tris=700)
        for a in (0.3, 3.4):
            ph("WoodenChair_01", tx + math.cos(a) * 0.5, 0, tz + math.sin(a) * 0.5, rot=-a - math.pi / 2, fit=("y", 0.88), tris=1800)
    ph("potted_plant_02", -W + 0.25, 0, -1.9, fit=("y", 0.9), tris=3000, tex=512)
    for x in (-0.6, 0.55):
        cyl("suspension_fil", (x, 2.4, -1.0), 0.005, 0.4, stool, "y", 6)
        lathe("suspension", (x, 2.05, -1.0), [(0.18, 0.0), (0.16, 0.06), (0.06, 0.18), (0.02, 0.2)], mat("Laiton_lampe", color=(0.8, 0.6, 0.3), rough=0.3, metal=1.0), 20)
        cyl("ampoule", (x, 2.06, -1.0), 0.05, 0.05, mat("Ampoule", color=(1, 0.9, 0.7), emit=(1.0, 0.8, 0.5), emit_strength=6.0), "y", 10)
    join_by_material()
    export("boutique_cafe")


# ---------- librairie ----------
# Livres générés : dos illustrés (titre vertical, auteur, filets, logo d'éditeur) et couvertures de présentation (titres inventés).
BOOK_TITLES = [("LA MARÉE", "A. Le Goff", (0.12, 0.28, 0.45)), ("RENNES 1900", "Atlas illustré", (0.55, 0.12, 0.12)),
               ("LES PIERRES", "M. Kerbrat", (0.2, 0.35, 0.22)), ("NUIT BLANCHE", "L. Dubois", (0.08, 0.08, 0.12)),
               ("CUISINE BRETONNE", "Recettes", (0.85, 0.65, 0.2)), ("LE SUD", "Roman", (0.9, 0.45, 0.15)),
               ("POÈMES", "Recueil", (0.45, 0.2, 0.4)), ("VOYAGER", "Guide", (0.1, 0.5, 0.55)),
               ("L'ÎLE", "Roman", (0.3, 0.45, 0.65)), ("HISTOIRE", "Tome II", (0.4, 0.28, 0.15)),
               ("POLAR", "Série noire", (0.15, 0.15, 0.15)), ("LE JARDIN", "Manuel", (0.35, 0.55, 0.25))]
SP_W, SP_H, CV_W, CV_H, ST_W = 64, 320, 192, 288, 32       # dos, couverture, bande (côtés et pages)


def book_texture(i, cover):
    from PIL import Image, ImageDraw, ImageFont
    import os
    title, author, col = BOOK_TITLES[i % len(BOOK_TITLES)]
    path = os.path.join(CACHE, "livre_%s_%d.png" % ("couv" if cover else "dos", i))
    if os.path.exists(path):
        return path
    c = tuple(int(v * 255) for v in col)
    light = sum(col) / 3 > 0.5
    ink = (30, 30, 30) if light else (245, 235, 205)
    bold = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
    reg = "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf"
    w, h = (CV_W, CV_H) if cover else (SP_W, SP_H)
    im = Image.new("RGB", (w + ST_W, h), (240, 232, 210))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w - 1, h], fill=c)
    d.rectangle([w, 0, w + ST_W // 2 - 1, h], fill=c)                           # bande de la couverture
    if cover:
        d.rectangle([10, 10, w - 11, h - 11], outline=ink, width=2)
        size = 30
        while ImageFont.truetype(bold, size).getlength(title) > w - 30:
            size -= 2
        d.text((w / 2, 60), title, font=ImageFont.truetype(bold, size), fill=ink, anchor="mm")
        d.ellipse([w / 2 - 45, 115, w / 2 + 45, 205], fill=tuple(min(255, int(v * 0.55 + 90)) for v in c), outline=ink, width=2)
        d.polygon([(20, 250), (w / 2 - 10, 190), (w / 2 + 25, 235), (w - 25, 175), (w - 20, 250)], fill=tuple(int(v * 0.6) for v in c))
        d.text((w / 2, h - 28), author, font=ImageFont.truetype(reg, 15), fill=ink, anchor="mm")
    else:
        d.rectangle([0, 14, w, 20], fill=(212, 175, 90))
        d.rectangle([0, h - 62, w, h - 56], fill=(212, 175, 90))
        d.ellipse([w / 2 - 11, h - 44, w / 2 + 11, h - 22], outline=ink, width=2)
        txt = Image.new("RGBA", (h - 110, w), (0, 0, 0, 0))
        td = ImageDraw.Draw(txt)
        size = 26
        while ImageFont.truetype(bold, size).getlength(title) > h - 130 and size > 10:
            size -= 2
        td.text(((h - 110) / 2, w * 0.36), title, font=ImageFont.truetype(bold, size), fill=ink, anchor="mm")
        td.text(((h - 110) / 2, w * 0.76), author, font=ImageFont.truetype(reg, 13), fill=ink, anchor="mm")
        txt = txt.rotate(-90, expand=True)
        im.paste(txt, (0, 28), txt)
    im.save(path)
    return path


def book(x, y, z, w, h, d, i, cover=False, yaw=0.0, tilt=0.0):
    """Livre debout (base au centre en x, y, z). Dos vers la rue (+z), ou couverture vers la rue (cover=True : w = largeur de la couverture)."""
    aw = (CV_W if cover else SP_W) + ST_W
    material = mat("Livre_%s_%d" % ("couv" if cover else "dos", i), image=book_texture(i, cover), rough=0.6)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        px, py, pz = v.co.x * w, v.co.y * d, v.co.z * h + h / 2
        py, pz = py * math.cos(tilt) - pz * math.sin(tilt), py * math.sin(tilt) + pz * math.cos(tilt)      # inclinaison vers l'arrière
        px, py = px * math.cos(yaw) - py * math.sin(yaw), px * math.sin(yaw) + py * math.cos(yaw)
        v.co = Vector((px, py, pz)) + g(x, y, z)
    ob = _new_obj("livre", bm, material, "full")
    me = ob.data
    lay = me.uv_layers.active or me.uv_layers.new(name="UVMap")
    fw = (aw - ST_W) / aw
    for poly in me.polygons:
        n = poly.normal
        front = n.y < -0.5 and abs(n.x) < 0.6                                   # +z du jeu = -y de Blender
        li0 = poly.loop_indices
        for li in li0:
            co = me.vertices[me.loops[li].vertex_index].co - g(x, y, z)
            if front:
                u = (co.x * math.cos(-yaw) - co.y * math.sin(-yaw)) / w + 0.5
                lay.data[li].uv = (min(1.0, max(0.0, u)) * fw, min(1.0, max(0.0, co.z / h)))
            elif abs(n.x) > 0.6 and not cover:                                    # plats de la couverture : couleur du livre
                lay.data[li].uv = (fw + 0.25 * (1 - fw), 0.5)
            else:
                lay.data[li].uv = (fw + 0.75 * (1 - fw), 0.5)                     # tranche : pages crème
    return ob


def books(x, y, z, w, d):
    """Une tablette de livres : dos alignés, hauteurs et épaisseurs variées, un livre couché ou penché de temps en temps."""
    px = x - w / 2 + 0.04
    while True:
        th = random.choice([0.025, 0.03, 0.035, 0.045, 0.055])
        hgt = random.choice([0.2, 0.23, 0.26, 0.3, 0.33])
        if px + th > x + w / 2 - 0.03:
            break
        r = random.random()
        i = random.randrange(len(BOOK_TITLES))
        if r < 0.07:
            px += 0.05                                                              # trou entre deux livres
            continue
        if r < 0.12 and px + 0.3 < x + w / 2 - 0.04:                                  # petite pile couchée : dos vers la rue
            for k in range(3):
                book(px + 0.12, y + k * 0.035, z, 0.24, 0.035, 0.2, (i + k) % len(BOOK_TITLES), yaw=0.0).rotation_euler = (0, 0, 0)
            px += 0.26
            continue
        tilt = random.uniform(0.0, 0.16) if r > 0.93 else 0.0
        book(px + th / 2, y, z, th, hgt, random.uniform(0.17, 0.22), i, yaw=random.uniform(-0.02, 0.02), tilt=tilt)
        px += th + 0.002


def librairie():
    fresh()
    shell(mat("Sol_librairie", tex="WoodFloor051", tint=(0.85, 0.72, 0.6), uv=1.8), mat("Mur_librairie", tex="PaintedPlaster017", tint=(0.92, 0.95, 0.9), uv=2.0))
    wood = mat("Bois_librairie", tex="Wood051", tint=(1.4, 1.2, 1.0), uv=1.2)
    shelf_unit(0.0, -1.9, 2.3, 0.3, 2.4, 6, books, wood)
    shelf_unit(-W + 0.18, -0.9, 1.3, 0.3, 2.2, 5, books, wood)
    # table des nouveautés : couvertures présentées sur des piles, un livre ouvert à plat
    box("table_nouveautes", (0.3, 0.4, -0.7), (1.2, 0.8, 0.7), wood, 0.01)
    for k in range(4):
        x = -0.1 + k * 0.27
        for j in range(3):
            book(x, 0.8 + j * 0.03, -0.55, 0.19, 0.03, 0.26, k + j, cover=False, yaw=0.0)     # piles de livres couchés
        book(x, 0.89, -0.62, 0.17, 0.25, 0.022, 4 + k, cover=True, tilt=0.35)                  # exemplaire présenté, penché
    ph("postcard_set_01", 0.88, 0.8, -0.7, fit=("x", 0.3), tris=500)
    ph("stationery_supplies", 0.97, 0.8, -0.5, fit=("x", 0.2), tris=800)
    ph("desk_lamp_arm_01", 0.7, 0.8, -0.95, rot=0.5, fit=("y", 0.45), tris=2000)
    # couvertures face à la rue sur une tablette du fond
    for k in range(5):
        book(-0.55 + k * 0.28, 1.8, -D + 0.14, 0.2, 0.28, 0.025, 6 + k, cover=True, tilt=0.12)
    join_by_material()
    export("boutique_librairie")


# ---------- pharmacie ----------
# Boîtes de médicaments : textures d'emballage fictives (noms inventés) dessinées ici, une boîte par face avant.
MED_NAMES = [("DOLIPAX", "500 mg · 16 comprimés", (0.15, 0.55, 0.35)), ("VITAFORT", "Vitamine C · 30 gélules", (0.95, 0.6, 0.1)),
             ("ARNICA+", "Gel · tube de 50 g", (0.45, 0.3, 0.7)), ("RHINOSPRAY", "Solution nasale · 20 ml", (0.2, 0.55, 0.85)),
             ("SIROPHAR", "Sirop contre la toux", (0.8, 0.2, 0.25)), ("IBUPROMAX", "400 mg · 12 comprimés", (0.9, 0.35, 0.15)),
             ("MAGNESIA", "Magnésium · 60 comprimés", (0.2, 0.7, 0.7)), ("PANSOFIX", "Pansements · 20 unités", (0.85, 0.45, 0.6))]
MED_W, MED_H = 256, 320


def med_texture(i):
    from PIL import Image, ImageDraw, ImageFont
    import os
    name, sub, col = MED_NAMES[i]
    path = os.path.join(CACHE, "medbox_%d.png" % i)
    if not os.path.exists(path):
        c = tuple(int(v * 255) for v in col)
        im = Image.new("RGB", (MED_W + 64, MED_H), (246, 246, 242))
        d = ImageDraw.Draw(im)
        d.rectangle([MED_W, 0, MED_W + 63, MED_H], fill=c)                        # bande unie : côtés, dessus, dessous
        d.rectangle([0, 0, MED_W - 1, 70], fill=c)
        d.rectangle([0, MED_H - 36, MED_W - 1, MED_H], fill=c)
        bold = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
        reg = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
        size = 40
        while ImageFont.truetype(bold, size).getlength(name) > MED_W - 24:
            size -= 2
        d.text((MED_W / 2, 36), name, font=ImageFont.truetype(bold, size), fill=(255, 255, 255), anchor="mm")
        d.text((MED_W / 2, 118), sub, font=ImageFont.truetype(reg, 15), fill=(40, 40, 40), anchor="mm")
        cx, cy, r = MED_W // 2, 195, 42                                           # croix de pharmacie
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=c, width=5)
        d.rectangle([cx - 8, cy - 26, cx + 8, cy + 26], fill=c)
        d.rectangle([cx - 26, cy - 8, cx + 26, cy + 8], fill=c)
        d.text((MED_W / 2, MED_H - 18), "PHARMACIE · USAGE ORAL", font=ImageFont.truetype(reg, 12), fill=(255, 255, 255), anchor="mm")
        im.save(path)
    return path


def med_box(x, y, z, w, h, d, i, yaw=0.0):
    """Boîte de médicaments debout (base au centre en x, y, z), face illustrée vers la rue (+z)."""
    material = mat("Boite_medicament_%d" % i, image=med_texture(i), rough=0.45)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * w, v.co.y * d, v.co.z * h + h / 2))
        v.co = Vector((v.co.x * math.cos(yaw) - v.co.y * math.sin(yaw), v.co.x * math.sin(yaw) + v.co.y * math.cos(yaw), v.co.z))
        v.co += g(x, y, z)
    ob = _new_obj("boite_medicament", bm, material, "full")
    me = ob.data
    lay = me.uv_layers.active or me.uv_layers.new(name="UVMap")
    fw = MED_W / (MED_W + 64.0)
    for poly in me.polygons:
        front = poly.normal.y < -0.7                                              # +z du jeu = -y de Blender (avant lacet)
        for li in poly.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co - g(x, y, z)
            if front:
                lay.data[li].uv = (min(1.0, max(0.0, (co.x * math.cos(-yaw) - co.y * math.sin(-yaw)) / w + 0.5)) * fw, min(1.0, max(0.0, co.z / h)))
            else:
                lay.data[li].uv = (0.96, 0.5)
    return ob


def flacon(x, y, z, k):
    """Flacon de pilules : verre ambré, étiquette blanche, bouchon."""
    amber = mat("Verre_ambre", color=(0.45, 0.2, 0.05), rough=0.15)
    cyl("flacon", (x, y + 0.055, z), 0.034, 0.11, amber, "y", 16, 0.003)
    cyl("etiquette", (x, y + 0.05, z), 0.0345, 0.06, mat("Etiquette_flacon", color=(0.95, 0.95, 0.93), rough=0.6), "y", 16)
    cyl("bouchon", (x, y + 0.12, z), 0.035, 0.03, mat("Bouchon_flacon", color=(0.95, 0.95, 0.95) if k % 2 else (0.15, 0.55, 0.35), rough=0.4), "y", 16, 0.003)


def meds(x, y, z, w, depth):
    """Une tablette de médicaments : deux rangées de boîtes (devant et derrière), quelques flacons."""
    for row, (dz, hs) in enumerate([(0.07, 1.0), (-0.05, 1.25)]):
        px = x - w / 2 + 0.06
        while True:
            bw = random.uniform(0.07, 0.12)
            if px + bw > x + w / 2 - 0.04:
                break
            if row == 0 and random.random() < 0.18:
                flacon(px + 0.035, y, z + dz, random.randrange(4))
                px += 0.08
                continue
            bh = random.uniform(0.14, 0.22) * hs
            med_box(px + bw / 2, y, z + dz, bw, bh, random.uniform(0.045, 0.07), random.randrange(len(MED_NAMES)), random.uniform(-0.05, 0.05))
            px += bw + 0.008


def pharmacie():
    fresh()
    shell(mat("Sol_pharmacie", tex="Tiles107", tint=(0.95, 0.96, 0.96), uv=1.2), mat("Mur_pharmacie", color=(0.95, 0.97, 0.96), rough=0.6), (0.95, 0.98, 1.0))
    white = mat("Laque_blanche", color=(0.93, 0.94, 0.94), rough=0.25)
    shelf_unit(0.0, -1.9, 2.3, 0.3, 2.2, 6, meds, white)
    box("comptoir", (0.2, 0.5, -1.1), (1.6, 1.0, 0.5), white, 0.01)
    box("comptoir_vert", (0.2, 0.92, -0.85), (1.6, 0.1, 0.01), mat("Liseré_vert", color=(0.1, 0.6, 0.3), rough=0.4), 0.0)
    ph("CashRegister_01", 0.6, 1.0, -1.1, rot=math.pi, fit=("x", 0.34), tris=1500)
    for k in range(5):                                                            # présentoir de comptoir
        med_box(-0.35 + k * 0.12, 1.0, -1.05, 0.09, 0.15, 0.05, (k * 3) % len(MED_NAMES), random.uniform(-0.1, 0.1))
    flacon(-0.55, 1.0, -1.0, 0)
    flacon(-0.62, 1.0, -1.12, 1)
    shelf_unit(-W + 0.18, -0.6, 0.9, 0.3, 1.5, 4, meds, white)
    # croix verte lumineuse au-dessus des étagères
    gr = mat("Croix_pharmacie", color=(0.1, 0.8, 0.35), emit=(0.1, 0.9, 0.4), emit_strength=3.0)
    box("croix_h", (0.0, 2.42, -D + 0.04), (0.5, 0.12, 0.03), gr, 0.0)
    box("croix_v", (0.0, 2.42, -D + 0.04), (0.12, 0.5, 0.03), gr, 0.0)
    join_by_material()
    export("boutique_pharmacie")


# ---------- vélo et arceau ----------
def velo():
    fresh()
    frame = mat("Cadre_velo", color=(0.1, 0.25, 0.45), rough=0.35, metal=0.4)
    black = mat("Noir_velo", color=(0.03, 0.03, 0.03), rough=0.6)
    steel = mat("Acier_velo", color=(0.7, 0.7, 0.72), rough=0.3, metal=0.9)
    # roues de 0,66 m (rayon 0,33), empattement 1,05 m, le long de X
    for x in (-0.52, 0.52):
        torus("pneu", (x, 0.34, 0), 0.32, 0.018, black, "z", 32, 8)
        torus("jante", (x, 0.34, 0), 0.3, 0.008, steel, "z", 32, 6)
        for k in range(12):
            a = k * math.pi / 6
            sp = cyl("rayon", (x + math.cos(a) * 0.15, 0.34 + math.sin(a) * 0.15, 0), 0.0015, 0.3, steel, "y", 4)
            pv = g(x + math.cos(a) * 0.15, 0.34 + math.sin(a) * 0.15, 0)
            R = Matrix.Rotation(a - math.pi / 2, 3, "Y")
            for v in sp.data.vertices:
                v.co = R @ (v.co - pv) + pv
        cyl("moyeu", (x, 0.34, 0), 0.02, 0.1, steel, "z", 10)

    def tube(a, b, r, m):
        va, vb = Vector(a), Vector(b)
        mid = (va + vb) / 2
        c = cyl("tube", tuple(mid), r, (vb - va).length, m, "y", 10)
        d = g(*vb) - g(*va)
        q = Vector((0, 0, 1)).rotation_difference(d.normalized())
        pm = g(*mid)
        for v in c.data.vertices:
            v.co = q @ (v.co - pm) + pm
        return c
    bb = (0.0, 0.32, 0)
    seat = (-0.12, 0.85, 0)
    head = (0.42, 0.88, 0)
    tube(bb, seat, 0.017, frame)
    tube(bb, head, 0.02, frame)
    tube(seat, (0.4, 0.82, 0), 0.016, frame)
    tube(bb, (-0.52, 0.34, 0.05), 0.012, frame)
    tube(bb, (-0.52, 0.34, -0.05), 0.012, frame)
    tube(seat, (-0.52, 0.34, 0.05), 0.011, frame)
    tube(seat, (-0.52, 0.34, -0.05), 0.011, frame)
    tube(head, (0.52, 0.34, 0.05), 0.012, steel)
    tube(head, (0.52, 0.34, -0.05), 0.012, steel)
    tube(head, (0.4, 1.02, 0), 0.014, steel)
    tube((0.4, 1.02, -0.27), (0.4, 1.02, 0.27), 0.012, black)
    tube(seat, (-0.15, 0.93, 0), 0.012, steel)
    box("selle", (-0.16, 0.95, 0), (0.24, 0.05, 0.13), black, 0.02)
    cyl("pedalier", (0, 0.32, 0), 0.08, 0.02, steel, "z", 18)
    box("pedale", (0.08, 0.2, 0.09), (0.09, 0.02, 0.06), black, 0.004)
    # garde-boue et porte-bagage
    box("porte_bagage", (-0.45, 0.72, 0), (0.35, 0.015, 0.12), steel, 0.003)
    # arceau de stationnement (dans le même fichier, décalé : nœud séparé)
    join_by_material()
    export("velo")
    fresh()
    steel = mat("Arceau_acier", color=(0.15, 0.16, 0.17), rough=0.4, metal=0.7)
    prof = []
    bm_pts = [(-0.4, 0.0), (-0.4, 0.62), (-0.3, 0.8), (0.3, 0.8), (0.4, 0.62), (0.4, 0.0)]
    for a, b in zip(bm_pts[:-1], bm_pts[1:]):
        va, vb = Vector((a[0], a[1], 0)), Vector((b[0], b[1], 0))
        mid = (va + vb) / 2
        c = cyl("arceau", tuple(mid), 0.03, (vb - va).length, steel, "y", 12)
        d = g(*vb) - g(*va)
        q = Vector((0, 0, 1)).rotation_difference(d.normalized())
        pm = g(*mid)
        for v in c.data.vertices:
            v.co = q @ (v.co - pm) + pm
    join_by_material()
    export("arceau")


# ---------- descente d'eau pluviale (2 m, à étirer en hauteur) ----------
def descente():
    fresh()
    zinc = mat("Zinc_gouttiere", color=(0.55, 0.57, 0.6), rough=0.4, metal=0.8)
    cyl("tuyau", (0, 1.0, 0), 0.045, 2.0, zinc, "y", 14)
    for y in (0.4, 1.4):
        box("collier", (0, y, -0.03), (0.11, 0.03, 0.08), zinc, 0.004)
    join_by_material()
    export("descente")


if __name__ == "__main__":
    epicerie()
    boulangerie()
    cafe()
    librairie()
    pharmacie()
    velo()
    descente()
