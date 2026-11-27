# Laverie Ker Écume (Gares) : intérieur visible derrière la vitrine, en coordonnées du jeu.
#   blender -b --python tools/blender/props/build_laverie.py
# Salle : x de 5,8 à 16,7 ; z de 9,25 (vitrine) à 16,75 (fond) ; sol à y = 0,02 ; plafond à y = 3,1.
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from proplib import *
from proplib import _new_obj, _mats, _imgs

D2 = os.path.join(CACHE, "2d")
reset()

X0, X1, Z0, Z1 = 5.8, 16.7, 9.25, 16.75
FL, CE = 0.02, 3.1

floor_m = mat("Carrelage_sol", tex="Tiles107", tint=(0.72, 0.74, 0.76), normal=0.7, uv=1.2)
wall_m = mat("Mur_laverie", tex="PaintedPlaster017", tint=(0.9, 0.97, 1.0), rough=0.8, normal=0.3, uv=2.0)
wall_tiles = mat("Faience_laverie", tex="Tiles107", tint=(0.55, 0.85, 0.86), normal=0.5, uv=0.9)
ceil_m = mat("Plafond_laverie", color=(0.92, 0.93, 0.93), rough=0.9)
neon = mat("Neon", color=(0.95, 0.98, 1.0), rough=0.5, emit=(0.92, 0.97, 1.0), emit_strength=3.0)
white = mat("Machine_blanc", color=(0.88, 0.89, 0.9), rough=0.3)
steel = mat("Inox_brosse", tex="Metal032", tint=(0.85, 0.86, 0.88), rough=0.35, metal=0.8, uv=0.5)
chrome = mat("Chrome_hublot", color=(0.82, 0.83, 0.85), rough=0.12, metal=1.0)
gasket = mat("Joint_caoutchouc", color=(0.12, 0.12, 0.13), rough=0.7)
drum = mat("Tambour", tex="Metal032", tint=(0.35, 0.35, 0.37), rough=0.4, metal=0.9, uv=0.25)
porthole = mat("Verre_hublot", color=(0.2, 0.25, 0.28), rough=0.03, alpha=0.38, double=True)
panel = mat("Panneau_machine", image=os.path.join(D2, "panneau_machine.png"), rough=0.4, emit=(1, 1, 1), emit_strength=0.25)
screen = mat("Ecran_centrale", image=os.path.join(D2, "laverie_ecran.png"), emit=(1, 1, 1), emit_strength=1.2, rough=0.2)
tarifs = mat("Tarifs", image=os.path.join(D2, "laverie_tarifs.png"), rough=0.7)
teal = mat("Bleu_canard", color=(0.08, 0.36, 0.38), rough=0.5)
wood = mat("Bois_table", tex="Wood049", tint=(1.1, 1.0, 0.9), normal=0.5, uv=1.2)
black = mat("Noir_mat", color=(0.03, 0.03, 0.035), rough=0.6)
alu = mat("Alu_menuiserie", color=(0.75, 0.77, 0.78), rough=0.3, metal=0.8)
glass = mat("Verre_vitrine", color=(0.75, 0.86, 0.9), rough=0.02, alpha=0.1, double=True)
vinyl = mat("Adhesif_vitrine", color=(1.0, 1.0, 1.0), rough=0.5)
laundry = [mat("Linge_%d" % i, tex="Fabric036", tint=c, normal=0.8, uv=0.3) for i, c in enumerate(
    [(0.8, 0.25, 0.22), (0.25, 0.4, 0.75), (0.95, 0.93, 0.85), (0.3, 0.55, 0.35), (0.9, 0.75, 0.25)])]
nums = [mat("Numero_%d" % i, image=os.path.join(D2, "num_%d.png" % i), rough=0.5) for i in range(1, 9)]


def collect(fn):
    before = set(bpy.data.objects)
    fn()
    return [o for o in bpy.data.objects if o not in before and o.type == "MESH"]


def turn(objs, pivot, yaw):
    # rotation autour de l'axe vertical du jeu (Z Blender), pivot en coordonnées du jeu
    pv = g(*pivot)
    R = Matrix.Rotation(yaw, 3, "Z")
    for o in objs:
        for v in o.data.vertices:
            v.co = R @ (v.co - pv) + pv
        o.data.update()


# ---------- salle ----------
plane("sol", ((X0 + X1) / 2, FL, (Z0 + Z1) / 2), X1 - X0, Z1 - Z0, floor_m, "+y")
plane("plafond", ((X0 + X1) / 2, CE, (Z0 + Z1) / 2), X1 - X0, Z1 - Z0, ceil_m, "-y")
wall_with_holes("mur_fond", X0, X1, FL, CE, Z1, -1, [], wall_m)
side_wall_with_holes("mur_gauche", Z0, Z1, FL, CE, X0, 1, [], wall_m)
side_wall_with_holes("mur_droit", Z0, Z1, FL, CE, X1, -1, [], wall_m)
# doublage intérieur de la façade autour de la vitrine (x 6,7-13,7 ; y 0,7-2,45) et de la porte (x 14,35-15,65 ; y 0-2,3)
wall_with_holes("mur_facade", X0, X1, FL, CE, Z0, 1, [(6.7, 13.7, 0.7, 2.45), (14.35, 15.65, 0.0, 2.3)], wall_m)
# faïence à mi-hauteur et frise bleu canard
for (nm, a, b, z, f) in (("faience_fond", X0, X1, Z1 - 0.005, -1),):
    box(nm, ((a + b) / 2, 0.62, z), (b - a, 1.2, 0.01), wall_tiles, 0.0)
box("faience_gauche", (X0 + 0.005, 0.62, (Z0 + Z1) / 2), (0.01, 1.2, Z1 - Z0), wall_tiles, 0.0)
box("faience_droite", (X1 - 0.005, 0.62, (Z0 + Z1) / 2), (0.01, 1.2, Z1 - Z0), wall_tiles, 0.0)
box("frise_fond", ((X0 + X1) / 2, 1.25, Z1 - 0.012), (X1 - X0, 0.08, 0.012), teal, 0.0)
box("frise_g", (X0 + 0.012, 1.25, (Z0 + Z1) / 2), (0.012, 0.08, Z1 - Z0), teal, 0.0)
box("frise_d", (X1 - 0.012, 1.25, (Z0 + Z1) / 2), (0.012, 0.08, Z1 - Z0), teal, 0.0)
# néons encastrés
for nx in (8.0, 11.2, 14.4):
    for nz in (11.0, 14.5):
        box("neon_cadre", (nx, CE - 0.02, nz), (1.25, 0.03, 0.34), alu, 0.004)
        box("neon", (nx, CE - 0.04, nz), (1.18, 0.012, 0.27), neon, 0.0)

# ---------- menuiseries de la vitrine et de la porte (aluminium), vitrages ----------
for (x, wd) in ((6.7, 0.07), (13.7, 0.07), (8.45, 0.05), (10.2, 0.05), (11.95, 0.05)):
    box("montant", (x, 1.575, 9.1), (wd, 1.75, 0.09), alu, 0.004)
box("traverse_basse", (10.2, 0.72, 9.1), (7.07, 0.06, 0.12), alu, 0.004)
box("traverse_haute", (10.2, 2.43, 9.1), (7.07, 0.06, 0.09), alu, 0.004)
box("vitrine", (10.2, 1.575, 9.1), (7.0, 1.69, 0.012), glass, 0.0)
# adhésifs de vitrine (bande dépolie basse, horaires) : discrets
box("adhesif", (10.2, 0.95, 9.092), (6.9, 0.06, 0.002), vinyl, 0.0)
for x in (14.35, 15.65):
    box("porte_dormant", (x, 1.15, 9.1), (0.06, 2.3, 0.1), alu, 0.004)
box("porte_dormant_haut", (15.0, 2.28, 9.1), (1.36, 0.06, 0.1), alu, 0.004)
box("porte_cadre", (15.0, 1.12, 9.12), (1.2, 2.2, 0.05), alu, 0.004)
box("porte_vitre", (15.0, 1.15, 9.12), (1.08, 2.04, 0.012), glass, 0.0)
box("porte_bas", (15.0, 0.12, 9.12), (1.16, 0.18, 0.055), alu, 0.004)
for side in (-1, 1):
    cyl("barre_tirage", (14.55, 1.1, 9.12 + side * 0.06), 0.014, 0.9, steel, "y", 12)
    box("barre_fix", (14.55, 1.5, 9.12 + side * 0.035), (0.03, 0.03, 0.04), steel, 0.0)
    box("barre_fix", (14.55, 0.7, 9.12 + side * 0.035), (0.03, 0.03, 0.04), steel, 0.0)


# ---------- lave-linge à hublot (avant vers -Z du jeu) ----------
def washer(x, z, num, load=None, h=1.02, w=0.7, d=0.75):
    def build():
        base = 0.2
        box("socle_machine", (x, FL + base / 2, z), (w, base, d), steel, 0.004)
        box("machine", (x, FL + base + h / 2, z), (w, h, d), white, 0.012)
        fz = z - d / 2
        # bandeau de commande (affichage, boutons) et monnayeur
        plane("bandeau", (x, FL + base + h - 0.09, fz - 0.002), w - 0.06, 0.12, panel, "-z", "full")
        box("lessive_tiroir", (x - 0.2, FL + base + h - 0.2, fz - 0.01), (0.22, 0.07, 0.02), white, 0.006)
        cy = FL + base + h * 0.42
        R = 0.22
        torus("hublot_cerclage", (x, cy, fz - 0.03), R, 0.035, chrome, "z", 40, 12)
        torus("hublot_joint", (x, cy, fz - 0.02), R - 0.035, 0.025, gasket, "z", 40, 10)
        lathe("hublot_verre", (x, cy, fz - 0.05), [(0.0, 0.05), (R * 0.55, 0.045), (R * 0.85, 0.025), (R - 0.03, 0.0)], porthole, 32, "z")
        cyl("tambour", (x, cy, fz + 0.12), R - 0.03, 0.02, drum, "z", 32)
        # trous du tambour suggérés par des pastilles sombres
        for k in range(10):
            a = 2 * math.pi * k / 10
            cyl("trou", (x + math.cos(a) * 0.12, cy + math.sin(a) * 0.12, fz + 0.108), 0.012, 0.004, black, "z", 8)
        if load is not None:
            # linge en boule dans le tambour (machine en marche)
            for k in range(4):
                a = 1.3 + k * 0.9
                ob = cyl("linge", (x + math.cos(a) * 0.07, cy - 0.06 + math.sin(a) * 0.04, fz + 0.06), 0.09, 0.08, laundry[(load + k) % 5], "z", 10, 0.03)
        cyl("charniere", (x - R - 0.04, cy, fz - 0.03), 0.02, 0.12, chrome, "y", 10)
        box("poignee_hublot", (x + R + 0.03, cy, fz - 0.05), (0.03, 0.12, 0.03), chrome, 0.008)
        plane("numero", (x + w / 2 - 0.09, FL + base + h - 0.24, fz - 0.003), 0.1, 0.1, nums[num - 1], "-z", "full")
    return collect(build)


# rangée de lave-linge contre le mur du fond, hublots tournés vers la vitrine
for i in range(6):
    washer(6.55 + i * 0.85, Z1 - 0.42, i + 1, load=(i if i in (1, 4) else None))
# séchoirs superposés contre le mur de droite, hublots tournés vers l'entrée (-X)
for j, zc in enumerate((14.4, 13.4)):
    for lvl in range(2):
        x = 16.3
        y0 = FL + 0.05 + lvl * 0.92
        cy = y0 + 0.42
        box("sechoir", (x, y0 + 0.45, zc), (0.75, 0.9, 0.8), steel, 0.01)
        torus("sechoir_cerclage", (x - 0.38, cy, zc), 0.29, 0.03, chrome, "x", 40, 10)
        torus("sechoir_joint", (x - 0.37, cy, zc), 0.255, 0.02, gasket, "x", 40, 8)
        lathe("sechoir_verre", (x - 0.38, cy, zc), [(0.0, -0.04), (0.2, -0.03), (0.27, 0.0)], porthole, 32, "x")
        cyl("sechoir_tambour", (x - 0.2, cy, zc), 0.26, 0.02, drum, "x", 32)
        if (j + lvl) % 2 == 0:
            for k in range(3):
                cyl("linge", (x - 0.25, cy - 0.12 + k * 0.05, zc - 0.08 + k * 0.07), 0.1, 0.12, laundry[(j + k + lvl) % 5], "x", 10, 0.03)
        plane("sechoir_bandeau", (x - 0.378, y0 + 0.83, zc), 0.6, 0.08, panel, "-x", "full")
        plane("numero", (x - 0.379, y0 + 0.83, zc - 0.33), 0.07, 0.07, nums[6 + j], "-x", "full")

# ---------- centrale de paiement, tarifs, horloge ----------
box("centrale", (16.45, 1.25, 10.2), (0.4, 1.7, 0.6), mat("Centrale_bleue", color=(0.06, 0.2, 0.32), rough=0.4), 0.02)
plane("centrale_ecran", (16.245, 1.55, 10.2), 0.42, 0.32, screen, "-x", "full")
box("centrale_fente", (16.24, 1.18, 10.05), (0.02, 0.15, 0.05), black, 0.004)
box("centrale_tpe", (16.22, 1.15, 10.35), (0.05, 0.16, 0.09), black, 0.01)
plane("tarifs", (X0 + 0.012, 1.75, 11.2), 0.6, 0.84, tarifs, "+x", "full")
import_ph("wall_clock", (X0 + 0.02, 2.45, 12.6), yaw=math.pi / 2, height=0.32, tex=256)

# ---------- table de pliage, paniers, lessive ----------
box("table_plateau", (10.9, 0.88, 13.0), (2.4, 0.04, 0.8), wood, 0.006)
for lx in (9.8, 12.0):
    for lz in (12.7, 13.3):
        box("table_pied", (lx, 0.44, lz), (0.05, 0.86, 0.05), steel, 0.004)
import_ph("wicker_basket_01", (10.2, 0.9, 13.0), yaw=0.2, height=0.12, decimate=0.25)
import_ph("wicker_basket_02", (11.6, 0.9, 13.05), yaw=-0.4, height=0.24, decimate=0.25)
grid_surface("linge_plie", 8, 8, lambda u, v: (10.75 + (u - 0.5) * 0.4, 0.92 + 0.05 * math.sin(u * math.pi) * math.sin(v * math.pi), 13.05 + (v - 0.5) * 0.3),
             laundry[2], 0.03)
cyl("bidon_lessive", (11.15, 0.99, 12.85), 0.07, 0.18, mat("Bidon", color=(0.15, 0.4, 0.85), rough=0.35), "y", 16)
cyl("bidon_bouchon", (11.15, 1.1, 12.85), 0.03, 0.04, mat("Bouchon", color=(0.95, 0.95, 0.95), rough=0.4), "y", 12)

# ---------- assises : banc le long du mur de gauche, tabourets, chaises ----------
box("banc_assise", (X0 + 0.25, 0.46, 13.0), (0.4, 0.04, 2.4), wood, 0.006)
for bz in (12.0, 14.0):
    box("banc_pied", (X0 + 0.25, 0.23, bz), (0.36, 0.44, 0.05), steel, 0.004)
import_ph("metal_stool_02", (8.2, FL, 11.4), yaw=0.3, height=0.62, decimate=0.4, tex=256)
import_ph("metal_stool_02", (13.4, FL, 11.1), yaw=1.2, height=0.62, decimate=0.4, tex=256)
import_ph("plastic_monobloc_chair_01", (7.0, FL, 10.0), yaw=math.pi * 0.85, height=0.82, decimate=0.6, tex=256)
# panier au sol devant une machine
import_ph("wicker_basket_02", (7.4, FL, 15.6), yaw=0.8, height=0.3, decimate=0.25)
# poubelle et distributeur de lessive près de la porte
cyl("poubelle", (13.95, 0.35, 9.6), 0.18, 0.66, steel, "y", 20)
box("distributeur", (16.5, 1.35, 11.3), (0.3, 0.6, 0.45), mat("Distributeur", color=(0.85, 0.2, 0.2), rough=0.35), 0.02)
box("distributeur_vitre", (16.34, 1.45, 11.3), (0.01, 0.3, 0.35), porthole, 0.0)

join_by_material()
export("laverie")
