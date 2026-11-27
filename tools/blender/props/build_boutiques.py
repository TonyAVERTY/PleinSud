# Intérieurs de commerces vus depuis la rue (premiers mètres derrière la vitrine) + vélo et arceau.
#   blender -b --python tools/blender/props/build_boutiques.py
# Repère d'un kit : origine au sol, au centre de la vitrine (plan de façade, z = 0) ; la boutique s'étend vers -Z sur 2,1 m,
# largeur 2,4 m (x ±1,2), hauteur 2,6 m. La rue est du côté +Z.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from proplib import *
from proplib import _new_obj, _mats, _imgs

W, D, H = 1.2, 2.1, 2.6


def fresh():
    reset()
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


# ---------- épicerie ----------
def epicerie():
    fresh()
    P = palette()
    wood = mat("Etagere_blanche", color=(0.88, 0.88, 0.86), rough=0.5)
    shell(mat("Sol_epicerie", tex="Tiles107", tint=(0.75, 0.76, 0.78), uv=1.0), mat("Mur_epicerie", tex="PaintedPlaster017", tint=(1.0, 0.98, 0.92), uv=2.0))
    shelf_unit(-0.35, -1.85, 1.6, 0.4, 2.0, 5, lambda x, y, z, w, d: products(x, y, z, w, d, P), wood)
    shelf_unit(-W + 0.22, -1.0, 1.2, 0.4, 1.8, 4, lambda x, y, z, w, d: products(x, y, z, w, d, P, "boite_ronde"), wood)
    for b in bpy.context.scene.objects:
        pass
    # vitrine réfrigérée éclairée côté droit
    box("frigo", (W - 0.35, 1.0, -1.3), (0.6, 2.0, 0.65), mat("Frigo", color=(0.85, 0.86, 0.88), rough=0.3), 0.01)
    box("frigo_vitre", (W - 0.66, 1.05, -1.3), (0.02, 1.7, 0.55), mat("Vitre_frigo", color=(0.8, 0.9, 0.95), rough=0.03, alpha=0.3, double=True), 0.0)
    box("frigo_lumiere", (W - 0.36, 1.85, -1.3), (0.5, 0.02, 0.55), mat("Neon_frigo", color=(1, 1, 1), emit=(0.85, 0.95, 1.0), emit_strength=3.0), 0.0)
    for k in range(4):
        products(W - 0.35, 0.3 + k * 0.42, -1.3, 0.5, 0.5, P, "bouteille")
    # étal de fruits devant la vitrine, caisse
    for k, c in enumerate([(0.95, 0.55, 0.1), (0.4, 0.7, 0.2), (0.85, 0.15, 0.12)]):
        box("cagette", (-0.6 + k * 0.45, 0.62, -0.35), (0.4, 0.12, 0.3), mat("Cagette", color=(0.75, 0.6, 0.4), rough=0.8), 0.004)
        fm = mat("Fruit_%d" % k, color=c, rough=0.4)
        for i in range(8):
            cyl("fruit", (-0.75 + k * 0.45 + (i % 4) * 0.1, 0.72, -0.42 + (i // 4) * 0.12), 0.045, 0.08, fm, "y", 10, 0.02)
    box("etal", (-0.15, 0.3, -0.35), (1.4, 0.56, 0.36), mat("Bois_etal", tex="Wood049", uv=1.0), 0.006)
    box("comptoir", (0.6, 0.5, -0.5), (0.7, 1.0, 0.5), wood, 0.01)
    box("caisse", (0.6, 1.08, -0.5), (0.3, 0.16, 0.25), mat("Caisse", color=(0.15, 0.15, 0.17), rough=0.4), 0.01)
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
    for i in range(14):
        x = -0.9 + (i % 7) * 0.3
        z = -0.65 - (i // 7) * 0.2
        if i % 3 == 0:
            torus("croissant", (x, 0.95, z), 0.04, 0.025, crust[2], "y", 12, 8)
        else:
            cyl("gateau", (x, 0.95, z), 0.06, 0.06, mat("Gateau_%d" % (i % 4), color=[(0.95, 0.85, 0.6), (0.5, 0.25, 0.15), (0.9, 0.4, 0.45), (0.95, 0.95, 0.9)][i % 4], rough=0.5), "y", 14)
    # paniers à baguettes contre le mur du fond
    for k in range(3):
        bx = -0.75 + k * 0.75
        box("panier_pain", (bx, 1.0, -1.95), (0.6, 0.5, 0.25), mat("Osier", tex="Wood049", tint=(1.2, 0.95, 0.65), uv=0.4), 0.02)
        for j in range(6):
            c = cyl("baguette", (bx - 0.22 + j * 0.09, 1.35, -1.92), 0.028, 0.7, crust[j % 3], "y", 10)
    shelf_unit(0.0, -1.9, 2.2, 0.3, 2.2, 3, lambda x, y, z, w, d: [cyl("pain_rond", (x - w / 2 + 0.2 + i * 0.3, y + 0.06, z), 0.1, 0.12, crust[i % 3], "y", 14, 0.04)
                                                                    for i in range(7)] if y > 1.4 else None, wood)
    join_by_material()
    export("boutique_boulangerie")


# ---------- café / bar ----------
def cafe():
    fresh()
    P = palette()
    shell(mat("Sol_cafe", tex="WoodFloor051", tint=(0.75, 0.62, 0.5), uv=1.8), mat("Mur_cafe", tex="PaintedPlaster017", tint=(0.55, 0.42, 0.35), uv=2.0),
          (1.0, 0.8, 0.55))
    wood = mat("Bois_comptoir", tex="Wood051", tint=(1.2, 1.0, 0.85), uv=1.2)
    box("comptoir", (0.55, 0.55, -1.45), (1.2, 1.1, 0.5), wood, 0.01)
    box("comptoir_dessus", (0.55, 1.12, -1.45), (1.26, 0.04, 0.58), mat("Zinc", color=(0.7, 0.7, 0.72), rough=0.25, metal=0.8), 0.006)
    box("percolateur", (0.85, 1.32, -1.6), (0.5, 0.36, 0.35), mat("Inox_perco", color=(0.75, 0.76, 0.78), rough=0.2, metal=0.9), 0.02)
    for x in (0.7, 0.95):
        cyl("tasse_perco", (x, 1.17, -1.4), 0.03, 0.06, mat("Tasse_blanche", color=(0.95, 0.95, 0.93), rough=0.2), "y", 12)
    # étagères de bouteilles et miroir au fond
    plane("miroir", (0.4, 1.75, -D + 0.01), 1.4, 0.8, mat("Miroir_bar", color=(0.8, 0.82, 0.85), rough=0.05, metal=1.0), "+z", "full")
    for y in (1.4, 1.75, 2.1):
        box("etagere_bar", (0.4, y, -D + 0.12), (1.5, 0.025, 0.2), wood, 0.003)
        products(0.4, y + 0.012, -D + 0.12, 1.4, 0.18, P, "bouteille")
    # tabourets au comptoir, deux tables rondes près de la vitrine
    stool = mat("Tabouret", color=(0.1, 0.1, 0.1), rough=0.4, metal=0.6)
    for x in (0.2, 0.6, 1.0):
        cyl("tabouret_pied", (x, 0.37, -1.05), 0.018, 0.74, stool, "y", 8)
        cyl("tabouret_assise", (x, 0.76, -1.05), 0.16, 0.05, mat("Cuir_tabouret", color=(0.45, 0.12, 0.1), rough=0.5), "y", 16)
    for (tx, tz) in ((-0.65, -0.45), (-0.6, -1.4)):
        cyl("table_pied", (tx, 0.36, tz), 0.025, 0.72, stool, "y", 8)
        cyl("table_dessus", (tx, 0.73, tz), 0.3, 0.025, mat("Marbre_table", color=(0.9, 0.88, 0.84), rough=0.2), "y", 20)
        for a in (0.3, 3.4):
            cx, cz = tx + math.cos(a) * 0.45, tz + math.sin(a) * 0.45
            box("chaise_assise", (cx, 0.45, cz), (0.38, 0.03, 0.38), mat("Rotin", tex="Wood049", tint=(1.2, 0.95, 0.6), uv=0.3), 0.01)
            box("chaise_dos", (cx + math.cos(a) * 0.17, 0.7, cz + math.sin(a) * 0.17), (0.36, 0.45, 0.03), mat("Rotin"), 0.01, rot=(0, -a + math.pi / 2, 0))
            for (lx, lz) in ((-0.15, -0.15), (0.15, -0.15), (-0.15, 0.15), (0.15, 0.15)):
                cyl("chaise_pied", (cx + lx, 0.22, cz + lz), 0.012, 0.44, stool, "y", 6)
    for x in (-0.6, 0.55):
        cyl("suspension_fil", (x, 2.4, -1.0), 0.005, 0.4, stool, "y", 6)
        lathe("suspension", (x, 2.05, -1.0), [(0.18, 0.0), (0.16, 0.06), (0.06, 0.18), (0.02, 0.2)], mat("Laiton_lampe", color=(0.8, 0.6, 0.3), rough=0.3, metal=1.0), 20)
        cyl("ampoule", (x, 2.06, -1.0), 0.05, 0.05, mat("Ampoule", color=(1, 0.9, 0.7), emit=(1.0, 0.8, 0.5), emit_strength=6.0), "y", 10)
    join_by_material()
    export("boutique_cafe")


# ---------- librairie ----------
def librairie():
    fresh()
    P = palette()
    shell(mat("Sol_librairie", tex="WoodFloor051", tint=(0.85, 0.72, 0.6), uv=1.8), mat("Mur_librairie", tex="PaintedPlaster017", tint=(0.92, 0.95, 0.9), uv=2.0))
    wood = mat("Bois_librairie", tex="Wood051", tint=(1.4, 1.2, 1.0), uv=1.2)

    def books(x, y, z, w, d):
        n = int(w / 0.035)
        px = x - w / 2 + 0.02
        for i in range(n):
            th = random.choice([0.025, 0.03, 0.035, 0.045])
            hgt = random.choice([0.2, 0.23, 0.26, 0.3])
            if px + th > x + w / 2 - 0.02:
                break
            box("livre", (px + th / 2, y + hgt / 2, z + 0.02), (th, hgt, 0.18), P[random.randrange(len(P))], 0.0)
            px += th + 0.002
    shelf_unit(0.0, -1.9, 2.3, 0.3, 2.4, 6, books, wood)
    shelf_unit(-W + 0.18, -0.9, 1.3, 0.3, 2.2, 5, books, wood)
    box("table_nouveautes", (0.3, 0.4, -0.7), (1.2, 0.8, 0.7), wood, 0.01)
    for i in range(10):
        hgt = 0.04 + (i % 3) * 0.03
        box("pile", (-0.15 + (i % 5) * 0.22, 0.8 + hgt / 2, -0.85 + (i // 5) * 0.3), (0.16, hgt, 0.22), P[i % len(P)], 0.004)
    join_by_material()
    export("boutique_librairie")


# ---------- pharmacie ----------
def pharmacie():
    fresh()
    P = [mat("Boite_pharma_%d" % i, color=c, rough=0.5) for i, c in enumerate([(0.95, 0.95, 0.95), (0.2, 0.55, 0.35), (0.25, 0.45, 0.8), (0.9, 0.9, 0.95), (0.85, 0.3, 0.3)])]
    shell(mat("Sol_pharmacie", tex="Tiles107", tint=(0.95, 0.96, 0.96), uv=1.2), mat("Mur_pharmacie", color=(0.95, 0.97, 0.96), rough=0.6), (0.95, 0.98, 1.0))
    white = mat("Laque_blanche", color=(0.93, 0.94, 0.94), rough=0.25)
    shelf_unit(0.0, -1.9, 2.3, 0.3, 2.2, 6, lambda x, y, z, w, d: products(x, y, z, w, d, P), white)
    box("comptoir", (0.2, 0.5, -1.1), (1.6, 1.0, 0.5), white, 0.01)
    box("comptoir_vert", (0.2, 0.92, -0.85), (1.6, 0.1, 0.01), mat("Liseré_vert", color=(0.1, 0.6, 0.3), rough=0.4), 0.0)
    shelf_unit(-W + 0.18, -0.6, 0.9, 0.3, 1.5, 4, lambda x, y, z, w, d: products(x, y, z, w, d, P), white)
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
