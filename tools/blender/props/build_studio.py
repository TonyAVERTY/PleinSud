# Studio du joueur (rue des Goélands, Gares) : finitions, mobilier, objets, en coordonnées du jeu.
#   blender -b --python tools/blender/props/build_studio.py
# Produit assets/props/studio.glb (décor fixe, regroupé par matériau) et assets/props/studio_porte.glb (battant, repère du pivot).
# Pièce : x de -3,0 à 3,0 ; z de -6,9 (fond) à -1,2 (façade) ; sol à y = 0,04 ; plafond à y = 3,2.
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from proplib import *
from proplib import _new_obj, _mats, _imgs

D2 = os.path.join(CACHE, "2d")

reset()

# ---------- matériaux ----------
paint = mat("Peinture_mur", tex="PaintedPlaster017", tint=(1.0, 0.97, 0.9), rough=0.85, normal=0.35, uv=2.0)
ceiling = mat("Plafond", color=(0.93, 0.92, 0.89), rough=0.95)
parquet = mat("Parquet", tex="WoodFloor051", tint=(0.92, 0.85, 0.78), normal=0.8, uv=2.2)
white_wood = mat("Bois_peint_blanc", color=(0.9, 0.89, 0.85), rough=0.45)
pine = mat("Pin", tex="Wood049", tint=(1.25, 1.12, 0.95), normal=0.6, uv=1.2)
oak = mat("Chene_plateau", tex="Wood049", tint=(0.95, 0.85, 0.72), normal=0.5, uv=1.4)
dark_wood = mat("Bois_sombre", tex="Wood051", normal=0.5, uv=1.2)
melamine = mat("Melamine_blanc", color=(0.86, 0.86, 0.84), rough=0.35)
steel_black = mat("Acier_noir", color=(0.05, 0.05, 0.055), rough=0.45, metal=0.9)
steel = mat("Inox", tex="Metal032", tint=(0.8, 0.8, 0.8), rough=0.5, metal=0.6, uv=0.6)
chrome = mat("Chrome", color=(0.85, 0.85, 0.87), rough=0.15, metal=1.0)
plastic_white = mat("Plastique_blanc", color=(0.88, 0.88, 0.86), rough=0.4)
plastic_black = mat("Plastique_noir", color=(0.03, 0.03, 0.035), rough=0.45)
mattress = mat("Matelas", tex="Fabric061", tint=(1.05, 1.05, 1.08), normal=0.6, uv=0.5)
sheet = mat("Drap", tex="Fabric036", tint=(0.92, 0.9, 0.85), normal=0.5, uv=0.6)
duvet = mat("Housse_couette", tex="Fabric036", tint=(0.36, 0.45, 0.62), normal=0.7, uv=0.6)
pillow_m = mat("Taie", tex="Fabric036", tint=(0.88, 0.86, 0.8), normal=0.6, uv=0.5)
plaid = mat("Plaid", tex="Fabric030", tint=(2.2, 0.85, 0.65), normal=0.8, uv=0.5)
rug = mat("Tapis", tex="Carpet016", tint=(0.55, 0.42, 0.36), normal=0.9, uv=1.0)
tiles = mat("Faience", tex="Tiles107", tint=(0.95, 0.97, 0.98), normal=0.6, uv=0.9)
worktop = mat("Plan_travail", tex="Wood051", tint=(1.5, 1.35, 1.2), normal=0.4, rough=0.4, uv=1.4)
glass_hob = mat("Vitroceramique", color=(0.02, 0.02, 0.02), rough=0.08)
cardboard = mat("Carton", color=(0.62, 0.48, 0.32), rough=0.9)
paper_letter = mat("Courrier", image=os.path.join(D2, "courrier_loyer.png"), rough=0.9, uv="full")
envelope = mat("Enveloppe", image=os.path.join(D2, "enveloppe.png"), rough=0.9)
poster = mat("Affiche", image=os.path.join(D2, "affiche_concert.png"), rough=0.8)
screen = mat("Ecran_portable", image=os.path.join(D2, "ecran_portable.png"), emit=(1, 1, 1), emit_strength=0.9, rough=0.2)
phone_screen = mat("Ecran_telephone", image=os.path.join(D2, "ecran_telephone.png"), emit=(1, 1, 1), emit_strength=0.8, rough=0.15)
ceramic = mat("Ceramique", color=(0.82, 0.3, 0.22), rough=0.25)
ceramic_white = mat("Ceramique_blanche", color=(0.92, 0.92, 0.9), rough=0.2)
coffee = mat("Fond_cafe", color=(0.12, 0.06, 0.03), rough=0.1)
lantern_m = mat("Abat_jour_papier", color=(1.0, 0.95, 0.85), rough=0.9, emit=(1.0, 0.86, 0.62), emit_strength=2.0)
cable = mat("Cable", color=(0.92, 0.92, 0.9), rough=0.5)
radiator_m = mat("Radiateur", color=(0.92, 0.92, 0.9), rough=0.35, metal=0.2)
jacket_m = mat("Veste", tex="Fabric030", tint=(0.5, 0.55, 0.45), normal=0.8, uv=0.5)
canvas_bag = mat("Sac_toile", tex="Fabric061", tint=(0.55, 0.45, 0.32), uv=0.4)
book_cols = [mat("Livre_%d" % i, color=c, rough=0.7) for i, c in enumerate(
    [(0.55, 0.12, 0.1), (0.12, 0.25, 0.45), (0.8, 0.65, 0.2), (0.18, 0.4, 0.3), (0.85, 0.83, 0.78), (0.1, 0.1, 0.12)])]
pages = mat("Pages", color=(0.92, 0.89, 0.8), rough=0.9)

FLOOR = 0.04
CEIL = 3.2
X0, X1, Z0, Z1 = -3.0, 3.0, -6.9, -1.2

# ---------- enveloppe de la pièce ----------
plane("Sol", (0, FLOOR + 0.001, (Z0 + Z1) / 2), X1 - X0, Z1 - Z0, parquet, "+y")
plane("Plafond", (0, CEIL - 0.001, (Z0 + Z1) / 2), X1 - X0, Z1 - Z0, ceiling, "-y")
# façade : porte (x ±0,6, jusqu'à 2,3 m) et fenêtres (x 1,3 à 2,5 de chaque côté, de 1,05 à 2,45 m)
wall_with_holes("Mur_facade", X0, X1, FLOOR, CEIL, Z1 - 0.004, -1, [(-0.6, 0.6, 0.0, 2.3), (-2.5, -1.3, 1.05, 2.45), (1.3, 2.5, 1.05, 2.45)], paint)
# fond : fenêtre sur cour (volets) x ±0,85, de 1,05 à 2,35 m
wall_with_holes("Mur_fond", X0, X1, FLOOR, CEIL, Z0 + 0.004, 1, [(-0.85, 0.85, 1.05, 2.35)], paint)
side_wall_with_holes("Mur_gauche", Z0, Z1, FLOOR, CEIL, X0 + 0.004, 1, [], paint)
side_wall_with_holes("Mur_droit", Z0, Z1, FLOOR, CEIL, X1 - 0.004, -1, [(-5.85, -3.95, 0.9, 1.5)], paint)

# plinthes (7 cm) tout le tour, interrompues par la porte
def plinth(x0, x1, z, along="x"):
    if along == "x":
        box("plinthe", ((x0 + x1) / 2, FLOOR + 0.035, z), (x1 - x0, 0.07, 0.014), white_wood, 0.003)
    else:
        box("plinthe", (z, FLOOR + 0.035, (x0 + x1) / 2), (0.014, 0.07, x1 - x0), white_wood, 0.003)
plinth(X0, X1, Z0 + 0.012)
plinth(X0, -0.68, Z1 - 0.012)
plinth(0.68, X1, Z1 - 0.012)
plinth(Z0, Z1, X0 + 0.012, "z")
plinth(Z0, -5.85, X1 - 0.012, "z")
plinth(-3.95, Z1, X1 - 0.012, "z")

# chambranle intérieur de la porte et encadrements des fenêtres
for sx in (-1, 1):
    box("chambranle", (sx * 0.64, 1.17, Z1 - 0.012), (0.075, 2.34, 0.02), white_wood, 0.004)
box("chambranle", (0, 2.335, Z1 - 0.012), (1.355, 0.07, 0.02), white_wood, 0.004)
for wx in (-1.9, 1.9):
    for sx in (-1, 1):
        box("encadrement", (wx + sx * 0.635, 1.75, Z1 - 0.01), (0.06, 1.46, 0.016), white_wood, 0.003)
    box("encadrement", (wx, 2.48, Z1 - 0.01), (1.33, 0.06, 0.016), white_wood, 0.003)
# fenêtre du fond : encadrement
for sx in (-1, 1):
    box("encadrement", (sx * 0.885, 1.7, Z0 + 0.01), (0.07, 1.4, 0.016), white_wood, 0.003)
box("encadrement", (0, 2.385, Z0 + 0.01), (1.84, 0.07, 0.016), white_wood, 0.003)

# radiateurs à panneaux sous les fenêtres de façade, avec robinet et tuyaux
for wx in (-1.9, 1.9):
    r = box("radiateur", (wx, 0.52, Z1 - 0.09), (0.9, 0.5, 0.07), radiator_m, 0.008)
    for k in range(18):
        box("rad_cannelure", (wx - 0.425 + k * 0.05, 0.52, Z1 - 0.126), (0.012, 0.46, 0.006), radiator_m, 0.0)
    cyl("rad_robinet", (wx - 0.5, 0.33, Z1 - 0.09), 0.018, 0.08, chrome, "x", 12)
    cyl("rad_tuyau", (wx - 0.53, 0.18, Z1 - 0.09), 0.009, 0.28, chrome, "y", 10)
    for sx in (-0.4, 0.4):
        box("rad_console", (wx + sx, 0.5, Z1 - 0.04), (0.03, 0.04, 0.06), radiator_m, 0.0)

# prises et interrupteur
def socket(pos, facing, double=False):
    w = 0.16 if double else 0.085
    if facing in ("+x", "-x"):
        box("prise", pos, (0.012, 0.085, w), plastic_white, 0.006)
    else:
        box("prise", pos, (w, 0.085, 0.012), plastic_white, 0.006)
    n = 2 if double else 1
    for k in range(n):
        off = (k - (n - 1) / 2) * 0.078
        d = 0.0075
        if facing == "+x":
            p = (pos[0] + d, pos[1], pos[2] + off)
            cyl("prise_trou", p, 0.022, 0.004, plastic_white, "x", 16)
        elif facing == "-x":
            p = (pos[0] - d, pos[1], pos[2] + off)
            cyl("prise_trou", p, 0.022, 0.004, plastic_white, "x", 16)
        elif facing == "+z":
            p = (pos[0] + off, pos[1], pos[2] + d)
            cyl("prise_trou", p, 0.022, 0.004, plastic_white, "z", 16)
        else:
            p = (pos[0] + off, pos[1], pos[2] - d)
            cyl("prise_trou", p, 0.022, 0.004, plastic_white, "z", 16)
socket((-1.25, 0.32, Z0 + 0.007), "+z", True)      # tête de lit (chargeur)
socket((1.6, 0.32, Z0 + 0.007), "+z", True)        # bureau
socket((X1 - 0.007, 1.1, -4.2), "-x", True)        # plan de travail
socket((X0 + 0.007, 0.32, -3.6), "+x")
box("interrupteur", (-0.85, 1.1, Z1 - 0.007), (0.085, 0.085, 0.012), plastic_white, 0.006)
box("interrupteur_bascule", (-0.85, 1.1, Z1 - 0.015), (0.04, 0.05, 0.006), plastic_white, 0.002)
box("interphone", (0.9, 1.45, Z1 - 0.012), (0.1, 0.2, 0.03), plastic_white, 0.008)
box("interphone_combine", (0.9, 1.47, Z1 - 0.032), (0.05, 0.16, 0.02), plastic_white, 0.008)

# suspension : abat-jour en papier et fil
lathe("abat_jour", (0, 2.62, -4.0), [(0.04, 0.0), (0.14, 0.03), (0.2, 0.14), (0.2, 0.2), (0.15, 0.32), (0.05, 0.36)], lantern_m, 32)
cyl("fil_suspension", (0, 3.0, -4.0), 0.004, 0.4, plastic_black, "y", 8)
cyl("rosace", (0, CEIL - 0.015, -4.0), 0.05, 0.03, plastic_white, "y", 16)

# ---------- lit simple 90 × 190, cadre en pin ----------
BX, BZ_HEAD, BZ_FOOT = -2.4, -6.62, -4.62
bed_w = 0.98
for sx in (-1, 1):
    box("lit_longeron", (BX + sx * (bed_w / 2 - 0.02), 0.27, (BZ_HEAD + BZ_FOOT) / 2), (0.04, 0.18, 1.96), pine, 0.006)
for zz, hgt in ((BZ_HEAD + 0.025, 0.86), (BZ_FOOT - 0.025, 0.5)):
    for sx in (-1, 1):
        box("lit_pied", (BX + sx * (bed_w / 2 - 0.02), FLOOR + hgt / 2, zz), (0.06, hgt, 0.06), pine, 0.008)
    box("lit_traverse", (BX, FLOOR + hgt - 0.05, zz), (bed_w, 0.08, 0.035), pine, 0.006)
    box("lit_traverse", (BX, 0.27, zz), (bed_w, 0.18, 0.03), pine, 0.006)
for k in range(5):   # barreaux de la tête de lit
    box("lit_barreau", (BX - 0.32 + k * 0.16, 0.66, BZ_HEAD + 0.025), (0.035, 0.34, 0.02), pine, 0.004)
for k in range(13):  # lattes du sommier, visibles sous le matelas
    box("lit_latte", (BX, 0.36, BZ_HEAD + 0.1 + k * 0.148), (0.9, 0.015, 0.06), pine, 0.002)
# matelas : épaisseur 18 cm, arêtes arrondies
mt = box("matelas", (BX, 0.46, (BZ_HEAD + BZ_FOOT) / 2), (0.9, 0.18, 1.9), mattress, 0.035, 4)
smooth(mt, 50)
TOP = 0.55
# drap-housse visible côté tête
box("drap", (BX, TOP + 0.004, BZ_HEAD + 0.38), (0.91, 0.008, 0.66), sheet, 0.004)


def duvet_fn(u, v):
    # u : en travers (−0,6 à 0,6), v : de 0,58 m depuis la tête jusqu'au pied (rabat sur le bord)
    hw = 0.45
    a = (u - 0.5) * 1.3
    zz = BZ_HEAD + 0.62 + v * (BZ_FOOT - BZ_HEAD - 0.62 + 0.24)
    puff = 0.07 * math.cos(min(1.0, abs(a) / 0.5) * math.pi / 2) + 0.012 * math.sin(v * 23.0 + a * 7.0) + 0.008 * math.sin(a * 19.0 + v * 5.0)
    y = TOP + 0.02 + puff
    x = BX + a
    if abs(a) > hw:
        drop = abs(a) - hw
        x = BX + math.copysign(hw + 0.035 + 0.02 * math.sin(drop * 9.0 + v * 12.0), a)
        y = TOP + 0.02 - drop
    if zz > BZ_FOOT:
        drop = zz - BZ_FOOT
        zz = BZ_FOOT + 0.04
        y = min(y, TOP + 0.02) - drop
    return (x, y, zz)


grid_surface("couette", 40, 48, duvet_fn, duvet, thickness=0.04)
# rabat replié de la couette côté tête (bourrelet)
grid_surface("couette_rabat", 30, 6, lambda u, v: (BX + (u - 0.5) * 0.9 * 1.02,
                                                     TOP + 0.05 + 0.06 * math.sin(v * math.pi),
                                                     BZ_HEAD + 0.6 + 0.08 * math.cos(v * math.pi) + 0.01 * math.sin(u * 17)), duvet, 0.03)


def pillow(name, cx, cy, cz, sx, sy, sz, m, tilt=0.0):
    # coussin : cube subdivisé, bords pincés
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=8, use_grid_fill=True)
    for v_ in bm.verts:
        x, y, z = v_.co
        ex = 1 - (abs(x) * 2) ** 4
        ey = 1 - (abs(y) * 2) ** 4
        v_.co = Vector((x * sx, y * sz, z * sy * max(0.15, ex * ey) ** 0.6))
        v_.co = Matrix.Rotation(tilt, 3, "X") @ v_.co
        v_.co += g(cx, cy, cz)
    o = _new_obj(name, bm, m)
    return smooth(o, 80)


pillow("oreiller", BX + 0.02, TOP + 0.075, BZ_HEAD + 0.28, 0.62, 0.17, 0.42, pillow_m, 0.12)
# plaid replié au pied du lit
def plaid_fn(u, v):
    # plaid plié en deux sur le pied du lit, le bord retombe par-dessus la traverse
    x = BX + (u - 0.5) * 0.96
    if v < 0.8:
        return (x, TOP + 0.115 + 0.012 * math.sin(u * 11 + v * 4), BZ_FOOT - 0.5 + v / 0.8 * 0.46)
    t = (v - 0.8) / 0.2
    return (x, TOP + 0.115 - t * 0.2, BZ_FOOT + 0.01 + 0.03 * math.sin(t * math.pi))


grid_surface("plaid", 24, 14, plaid_fn, plaid, 0.02)

# ---------- caisse en bois retournée en table de chevet ----------
CX, CZ = -1.6, -6.62
cy0 = FLOOR
for k in range(4):   # planches latérales
    for sx in (-1, 1):
        box("caisse_cote", (CX + sx * 0.215, cy0 + 0.04 + k * 0.085, CZ + 0.05), (0.018, 0.07, 0.3), pine, 0.003)
    box("caisse_fond", (CX, cy0 + 0.04 + k * 0.085, CZ - 0.09), (0.45, 0.07, 0.018), pine, 0.003)
box("caisse_dessus", (CX, cy0 + 0.36, CZ + 0.03), (0.45, 0.018, 0.34), pine, 0.003)
box("caisse_tablette", (CX, cy0 + 0.17, CZ + 0.03), (0.41, 0.015, 0.3), pine, 0.003)
TOPC = cy0 + 0.369
# téléphone posé, écran allumé, câble jusqu'à la prise
box("telephone", (CX + 0.07, TOPC + 0.005, CZ + 0.12), (0.075, 0.009, 0.155), plastic_black, 0.004)
plane("telephone_ecran", (CX + 0.07, TOPC + 0.0102, CZ + 0.12), 0.068, 0.145, phone_screen, "+y", "full")
pts = [(CX + 0.07, TOPC + 0.006, CZ + 0.2), (CX + 0.05, TOPC + 0.004, CZ + 0.25), (CX - 0.1, TOPC, CZ - 0.05), (CX - 0.2, TOPC - 0.01, CZ - 0.12),
       (-1.32, 0.5, Z0 + 0.03), (-1.27, 0.32, Z0 + 0.03)]
for a, b in zip(pts[:-1], pts[1:]):
    va, vb = Vector(a), Vector(b)
    mid = (va + vb) / 2
    L = (vb - va).length
    c = cyl("cable", tuple(mid), 0.0025, L, cable, "y", 6)
    d = g(*vb) - g(*va)
    c.rotation_mode = "QUATERNION"
    # oriente le cylindre (axe Z Blender) le long du segment
    me = c.data
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    for vv in me.vertices:
        vv.co = q @ (vv.co - g(*mid)) + g(*mid)
box("chargeur", (-1.27, 0.32, Z0 + 0.03), (0.04, 0.05, 0.03), plastic_white, 0.006)
# tasse utilisée (fond de café, cuillère)
mug = lathe("tasse", (CX - 0.12, TOPC, CZ + 0.02), [(0.032, 0.0), (0.04, 0.004), (0.042, 0.09), (0.039, 0.09), (0.036, 0.008)], ceramic, 24)
cyl("tasse_cafe", (CX - 0.12, TOPC + 0.02, CZ + 0.02), 0.035, 0.002, coffee, "y", 18)
torus("tasse_anse", (CX - 0.12 + 0.047, TOPC + 0.05, CZ + 0.02), 0.022, 0.0055, ceramic, "z", 16, 8)

# ---------- étagère murale au-dessus du lit : livres, enceinte ----------
SH_Y = 1.45
box("etagere_lit", (X0 + 0.11, SH_Y, -5.55), (0.22, 0.025, 1.0), pine, 0.004)
for zz in (-5.85, -5.25):
    box("equerre", (X0 + 0.01, SH_Y - 0.08, zz), (0.015, 0.14, 0.02), steel_black, 0.0)
zz = -6.02
for i in range(14):
    th = 0.025 + (i * 7 % 5) * 0.006
    hgt = 0.2 + (i * 5 % 4) * 0.025
    tilt = 0.0 if i < 12 else 0.25
    b = box("livre", (X0 + 0.1, SH_Y + 0.0125 + hgt / 2, zz + th / 2), (0.16, hgt, th), book_cols[i % 6], 0.002, rot=(0, 0, tilt) if tilt else None)
    zz += th + 0.003
box("enceinte", (X0 + 0.1, SH_Y + 0.1, -5.25), (0.12, 0.18, 0.1), plastic_black, 0.01)
cyl("enceinte_hp", (X0 + 0.161, SH_Y + 0.08, -5.25), 0.035, 0.004, steel_black, "x", 18)
# affiche collée au mur de gauche
plane("affiche", (X0 + 0.006, 1.85, -3.5), 0.5, 0.71, poster, "+x", "full")
for (dz, dy) in ((-0.23, 0.33), (0.23, 0.33), (-0.23, -0.33), (0.23, -0.33)):
    box("scotch", (X0 + 0.008, 1.85 + dy, -3.5 + dz), (0.002, 0.03, 0.05), mat("Scotch", color=(0.95, 0.92, 0.8), rough=0.3, alpha=0.6), 0.0)

# ---------- bureau : plateau chêne, tréteaux noirs, caisson ----------
DX0, DX1, DZ0, DZ1 = 0.1, 1.5, -6.75, -6.05
DTOP = 0.775
box("bureau_plateau", ((DX0 + DX1) / 2, DTOP - 0.0125, (DZ0 + DZ1) / 2), (DX1 - DX0, 0.025, DZ1 - DZ0), oak, 0.004)
for lx in (DX0 + 0.06, DX1 - 0.06):
    for lz in (DZ0 + 0.06, DZ1 - 0.06):
        box("bureau_pied", (lx, (FLOOR + DTOP - 0.025) / 2, lz), (0.035, DTOP - 0.025 - FLOOR, 0.035), steel_black, 0.003)
    box("bureau_traverse", (lx, DTOP - 0.06, (DZ0 + DZ1) / 2), (0.03, 0.05, DZ1 - DZ0 - 0.1), steel_black, 0.002)
    for lz in (DZ0 + 0.06, DZ1 - 0.06):
        cyl("patin", (lx, FLOOR + 0.004, lz), 0.02, 0.008, plastic_black, "y", 10)
# caisson à tiroirs sur roulettes sous le côté gauche
KX, KZ = 0.38, -6.42
box("caisson", (KX, 0.33, KZ), (0.4, 0.5, 0.5), melamine, 0.006)
for k in range(3):
    box("tiroir", (KX, 0.2 + k * 0.155, KZ + 0.252), (0.38, 0.145, 0.012), melamine, 0.004)
    box("poignee", (KX, 0.24 + k * 0.155, KZ + 0.265), (0.12, 0.012, 0.012), steel, 0.004)
for wx in (-0.16, 0.16):
    for wz in (-0.2, 0.2):
        cyl("roulette", (KX + wx, FLOOR + 0.03, KZ + wz), 0.025, 0.02, plastic_black, "x", 12)
# ordinateur portable ouvert, écran allumé (tableur des comptes)
LX, LZ = 0.45, -6.5
box("portable_base", (LX, DTOP + 0.009, LZ + 0.03), (0.33, 0.018, 0.23), mat("Alu_gris", color=(0.45, 0.46, 0.48), rough=0.35, metal=0.7), 0.004)
box("portable_clavier", (LX, DTOP + 0.0185, LZ + 0.01), (0.28, 0.002, 0.1), plastic_black, 0.0)
box("portable_pave", (LX, DTOP + 0.0185, LZ + 0.1), (0.1, 0.002, 0.06), mat("Alu_gris"), 0.0)
lid = box("portable_ecran_dos", (LX, DTOP + 0.125, LZ - 0.095), (0.33, 0.22, 0.012), mat("Alu_gris"), 0.004, rot=(0.25, 0, 0))
scr = plane("portable_ecran", (LX, DTOP + 0.126, LZ - 0.088), 0.3, 0.19, screen, "+z", "full")
for vv in scr.data.vertices:   # incline l'écran comme le capot
    p = vv.co - g(LX, DTOP + 0.126, LZ - 0.088)
    vv.co = Matrix.Rotation(-0.25, 3, "X") @ p + g(LX, DTOP + 0.126, LZ - 0.088)
# courrier du loyer ouvert à côté, enveloppe déchirée
letter = plane("courrier", (0.88, DTOP + 0.002, -6.33), 0.21, 0.297, paper_letter, "+y", "full")
for vv in letter.data.vertices:
    p = vv.co - g(0.88, DTOP + 0.002, -6.33)
    vv.co = Matrix.Rotation(0.18, 3, "Z") @ p + g(0.88, DTOP + 0.002, -6.33)
env = plane("enveloppe", (1.05, DTOP + 0.003, -6.52), 0.22, 0.11, envelope, "+y", "full")
# stylo et tasse vide côté droit (deuxième tasse : celle du bureau)
cyl("stylo", (0.72, DTOP + 0.005, -6.2), 0.004, 0.14, mat("Stylo_bleu", color=(0.1, 0.2, 0.6), rough=0.3), "x", 8)
lathe("tasse_bureau", (1.18, DTOP, -6.22), [(0.03, 0.0), (0.038, 0.004), (0.04, 0.095), (0.037, 0.095), (0.034, 0.008)], ceramic_white, 24)
torus("tasse_bureau_anse", (1.225, DTOP + 0.05, -6.22), 0.022, 0.0055, ceramic_white, "z", 16, 8)
cyl("tasse_bureau_fond", (1.18, DTOP + 0.012, -6.22), 0.033, 0.002, coffee, "y", 18)
# lampe d'architecte (Poly Haven)
import_ph("desk_lamp_arm_01", (1.32, DTOP, -6.62), yaw=math.pi * 0.85, height=0.62, decimate=0.35)
# chaise de bureau (Poly Haven), tournée vers le bureau
import_ph("SchoolChair_01", (0.85, FLOOR, -5.72), yaw=0.0, height=0.82, face="auto", decimate=0.5)

# ---------- coin cuisine contre le mur de droite ----------
KX0, KX1, KZ0, KZ1 = 2.4, 3.0, -5.85, -3.95
KH = 0.88
box("meuble_bas", ((KX0 + KX1) / 2 + 0.01, (FLOOR + 0.1 + KH - 0.03) / 2, (KZ0 + KZ1) / 2), (KX1 - KX0 - 0.04, KH - 0.03 - FLOOR - 0.1, KZ1 - KZ0), melamine, 0.004)
box("socle", ((KX0 + KX1) / 2 + 0.04, FLOOR + 0.05, (KZ0 + KZ1) / 2), (KX1 - KX0 - 0.08, 0.1, KZ1 - KZ0 - 0.02), plastic_black, 0.0)
# portes des meubles (frigo top sous le plan à droite, deux portes à gauche)
doors = [(-5.85, -5.25), (-5.25, -4.65), (-4.65, -3.95)]
for i, (za, zb) in enumerate(doors):
    box("porte_meuble", (KX0 - 0.002, (FLOOR + 0.1 + KH - 0.03) / 2, (za + zb) / 2), (0.018, KH - 0.03 - FLOOR - 0.1 - 0.006, zb - za - 0.006), melamine if i < 2 else plastic_white, 0.003)
    hz = zb - 0.06 if i == 0 else za + 0.06
    box("poignee", (KX0 - 0.02, 0.62, hz), (0.014, 0.14, 0.014), steel, 0.004)
box("plan_travail", ((KX0 + KX1) / 2 - 0.01, KH - 0.015, (KZ0 + KZ1) / 2), (KX1 - KX0 + 0.02, 0.03, KZ1 - KZ0), worktop, 0.003)
# évier inox et robinet
SZ = -4.45
box("evier_bord", (2.68, KH + 0.002, SZ), (0.44, 0.004, 0.42), steel, 0.01)
box("evier_cuve_fond", (2.68, KH - 0.15, SZ), (0.36, 0.01, 0.34), steel, 0.0)
for (cx_, cz_, sx_, sz_) in ((2.5, SZ, 0.01, 0.34), (2.86, SZ, 0.01, 0.34), (2.68, SZ - 0.17, 0.36, 0.01), (2.68, SZ + 0.17, 0.36, 0.01)):
    box("evier_cuve", (cx_, KH - 0.075, cz_), (sx_, 0.15, sz_), steel, 0.0)
cyl("robinet", (2.9, KH + 0.14, SZ), 0.014, 0.28, chrome, "y", 14)
cyl("robinet_bec", (2.8, KH + 0.27, SZ), 0.011, 0.2, chrome, "x", 12)
cyl("robinet_manette", (2.93, KH + 0.21, SZ), 0.008, 0.08, chrome, "x", 10)
# plaques de cuisson (deux feux)
HZ = -5.45
box("plaque_cuisson", (2.7, KH + 0.008, HZ), (0.5, 0.012, 0.32), glass_hob, 0.004)
for dz in (-0.075, 0.075):
    torus("foyer", (2.7, KH + 0.0145, HZ + dz), 0.075, 0.003, mat("Serigraphie", color=(0.5, 0.5, 0.5), rough=0.4), "y", 24, 4)
# casserole et bouilloire (Poly Haven)
lathe("casserole", (2.7, KH + 0.015, HZ - 0.075), [(0.0, 0.0), (0.085, 0.0), (0.09, 0.005), (0.09, 0.09), (0.094, 0.095), (0.088, 0.095), (0.084, 0.01)], steel, 24)
box("casserole_manche", (2.47, KH + 0.09, HZ - 0.075), (0.16, 0.012, 0.025), plastic_black, 0.004)
import_ph("vintage_electric_kettle", (2.72, KH, -5.0), yaw=-math.pi / 2, height=0.22, decimate=0.3, tex=256)
# égouttoir avec une assiette et un verre
box("egouttoir", (2.68, KH + 0.04, -4.12), (0.3, 0.08, 0.22), plastic_white, 0.006)
cyl("assiette", (2.68, KH + 0.12, -4.12), 0.12, 0.012, ceramic_white, "z", 24)
lathe("verre", (2.6, KH + 0.08, -4.06), [(0.03, 0.0), (0.033, 0.1), (0.031, 0.1), (0.028, 0.005)],
      mat("Verre_cuisine", color=(0.8, 0.9, 0.92), rough=0.05, alpha=0.3, double=True), 16)
# faïence (crédence) et étagère murale avec bocaux
box("credence", (X1 - 0.008, KH + 0.3, (KZ0 + KZ1) / 2), (0.012, 0.6, KZ1 - KZ0), tiles, 0.0)
box("etagere_cuisine", (X1 - 0.13, 1.78, (KZ0 + KZ1) / 2), (0.25, 0.025, 1.2), oak, 0.004)
for i in range(6):
    zz = -5.35 + i * 0.16
    if i < 3:
        lathe("bocal", (X1 - 0.13, 1.7925, zz), [(0.04, 0.0), (0.045, 0.01), (0.045, 0.14), (0.04, 0.15)],
              mat("Verre_bocal", color=(0.85, 0.9, 0.92), rough=0.05, alpha=0.35, double=True), 18)
        cyl("contenu", (X1 - 0.13, 1.84, zz), 0.04, 0.09, [mat("Pates", color=(0.9, 0.75, 0.35), rough=0.8), mat("Riz", color=(0.95, 0.93, 0.88), rough=0.8),
                                                          mat("Cafe_grains", color=(0.25, 0.14, 0.08), rough=0.7)][i], "y", 14)
        cyl("couvercle", (X1 - 0.13, 1.945, zz), 0.042, 0.012, chrome, "y", 18)
    else:
        box("paquet", (X1 - 0.13, 1.79 + 0.11, zz), (0.07, 0.2, 0.12), [mat("Paquet_rouge", color=(0.75, 0.15, 0.12), rough=0.6),
                                                                      mat("Paquet_jaune", color=(0.9, 0.75, 0.2), rough=0.6), mat("Paquet_bleu", color=(0.2, 0.35, 0.7), rough=0.6)][i - 3], 0.004)
# huile, sel, éponge
cyl("bouteille_huile", (2.9, KH + 0.13, -4.85), 0.03, 0.26, mat("Huile", color=(0.75, 0.6, 0.15), rough=0.1, alpha=0.75), "y", 14)
box("eponge", (2.52, KH + 0.012, -4.72), (0.07, 0.025, 0.1), mat("Eponge", color=(0.9, 0.8, 0.2), rough=0.95), 0.004)

# ---------- armoire blanche à deux portes ----------
AX0, AX1, AZ0, AZ1, AH = 2.3, 2.9, -3.8, -2.6, 2.0
box("armoire", ((AX0 + AX1) / 2, FLOOR + AH / 2 + 0.04, (AZ0 + AZ1) / 2), (AX1 - AX0, AH - 0.08, AZ1 - AZ0), melamine, 0.004)
box("armoire_socle", ((AX0 + AX1) / 2 + 0.02, FLOOR + 0.04, (AZ0 + AZ1) / 2), (AX1 - AX0 - 0.04, 0.08, AZ1 - AZ0 - 0.04), plastic_black, 0.0)
for za, zb in ((AZ0, (AZ0 + AZ1) / 2), ((AZ0 + AZ1) / 2, AZ1)):
    box("armoire_porte", (AX0 - 0.01, FLOOR + AH / 2 + 0.04, (za + zb) / 2), (0.018, AH - 0.1, zb - za - 0.006), melamine, 0.003)
for hz in ((AZ0 + AZ1) / 2 - 0.05, (AZ0 + AZ1) / 2 + 0.05):
    box("armoire_poignee", (AX0 - 0.03, 1.1, hz), (0.014, 0.3, 0.014), steel, 0.004)
import_ph("cardboard_box_01", ((AX0 + AX1) / 2, FLOOR + AH, -3.0), yaw=0.2, height=0.3, decimate=0.15)
box("valise", ((AX0 + AX1) / 2, FLOOR + AH + 0.12, -3.55), (0.45, 0.24, 0.42), mat("Valise", color=(0.12, 0.2, 0.3), rough=0.5), 0.02)

# ---------- entrée : patères, veste, sac, chaussures, sac poubelle ----------
box("pateres", (X0 + 0.02, 1.72, -1.95), (0.02, 0.08, 0.7), oak, 0.004)
for k in range(4):
    cyl("patere", (X0 + 0.06, 1.72, -2.22 + k * 0.18), 0.008, 0.08, steel, "x", 8)
# veste suspendue : volume drapé
grid_surface("veste", 16, 20, lambda u, v: (X0 + 0.1 + 0.08 * math.sin(u * math.pi) * (0.5 + v), 1.74 - v * 0.75,
                                            -2.05 + (u - 0.5) * (0.22 + v * 0.3) + 0.01 * math.sin(v * 15)), jacket_m, 0.02)
grid_surface("sac", 12, 12, lambda u, v: (X0 + 0.08 + 0.1 * math.sin(u * math.pi) * math.sin(v * math.pi * 0.9 + 0.2), 1.72 - v * 0.42,
                                          -1.68 + (u - 0.5) * 0.3), canvas_bag, 0.015)
for k, (sx, sz) in enumerate(((-2.75, -1.55), (-2.55, -1.6))):
    box("chaussure", (sx, FLOOR + 0.045, sz), (0.1, 0.09, 0.27), mat("Basket", color=(0.85, 0.85, 0.82), rough=0.6), 0.03, rot=(0, 0.15 * (1 - 2 * k), 0))
    box("chaussure_semelle", (sx, FLOOR + 0.012, sz), (0.105, 0.024, 0.275), mat("Semelle", color=(0.25, 0.24, 0.22), rough=0.8), 0.008, rot=(0, 0.15 * (1 - 2 * k), 0))
import_ph("trashbag", (-2.6, FLOOR, -2.35), yaw=0.6, height=0.5, decimate=0.5, tex=256)
import_ph("wicker_basket_02", (-2.55, FLOOR, -4.15), yaw=0.3, height=0.28, decimate=0.25)
import_ph("potted_plant_02", (-2.62, FLOOR, -3.15), yaw=0.5, height=0.85, decimate=0.2)
import_ph("potted_plant_04", (X0 + 0.11, SH_Y + 0.0125, -5.4), yaw=0.0, height=0.2, decimate=0.4, tex=256)

# ---------- tapis ----------
box("tapis", (0.1, FLOOR + 0.006, -4.3), (2.0, 0.012, 1.4), rug, 0.004)

# ---------- cadre photo avec Yanis sur la caisse de chevet ----------
photo_img = os.path.join(ROOT, "assets", "textures", "photo_yanis.png")
if os.path.exists(photo_img):
    ph = mat("Photo_Yanis", image=photo_img, rough=0.3)
    fx, fy, fz = CX + 0.1, TOPC, CZ - 0.04
    box("cadre", (fx, fy + 0.085, fz), (0.15, 0.19, 0.015), dark_wood, 0.003, rot=(-0.18, 0.35, 0))
    p = plane("photo", (fx, fy + 0.085, fz + 0.009), 0.12, 0.16, ph, "+z", "full")
    for vv in p.data.vertices:
        q = vv.co - g(fx, fy + 0.085, fz)
        vv.co = Euler((-0.18, 0.0, 0.35), "XYZ").to_matrix() @ q + g(fx, fy + 0.085, fz)
    box("cadre_pied", (fx - 0.02, fy + 0.06, fz - 0.05), (0.02, 0.12, 0.012), dark_wood, 0.0, rot=(0.45, 0.35, 0))

join_by_material()
export("studio")

# ---------- battant de porte (repère : pivot du jeu, battant de x 0 à 1,16) ----------
reset()
_mats.clear()
_imgs.clear()
door_paint = mat("Porte_peinte", tex="PaintedPlaster017", tint=(0.42, 0.5, 0.48), rough=0.45, normal=0.15, uv=1.5)
door_frame = mat("Porte_moulure", color=(0.38, 0.46, 0.44), rough=0.4)
brass = mat("Laiton", color=(0.78, 0.62, 0.32), rough=0.3, metal=1.0)
box("battant", (0.58, 1.15, 0.0), (1.14, 2.28, 0.045), door_paint, 0.004)
for side in (-1, 1):
    for (py, ph_) in ((1.6, 0.95), (0.55, 0.8)):
        # moulures des deux panneaux
        for (ox, oy, sx, sy) in ((0.0, ph_ / 2, 0.84, 0.025), (0.0, -ph_ / 2, 0.84, 0.025), (0.42, 0.0, 0.025, ph_), (-0.42, 0.0, 0.025, ph_)):
            box("moulure", (0.58 + ox, py + oy, side * 0.026), (sx, sy, 0.01), door_frame, 0.003)
    # béquille, rosace et entrée de serrure
    z = side * 0.03
    cyl("rosace", (1.0, 1.05, side * 0.026), 0.026, 0.008, brass, "z", 18)
    cyl("bequille_axe", (1.0, 1.05, side * 0.045), 0.008, 0.04, brass, "z", 10)
    box("bequille", (0.93, 1.05, side * 0.065), (0.13, 0.018, 0.018), brass, 0.006)
    box("entree_cle", (1.0, 0.92, side * 0.026), (0.03, 0.07, 0.006), brass, 0.002)
cyl("judas", (0.58, 1.55, 0.0), 0.009, 0.06, brass, "z", 12)
box("numero", (0.58, 1.85, 0.026), (0.12, 0.06, 0.004), brass, 0.002)
join_by_material()
export("studio_porte")
