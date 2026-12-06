# Kit de façades cartoon : un module = 3 m de large, face vers +Z (la rue), mur de 0,30 m d'épaisseur derrière (Z de -0,30 à 0).
# Lancer : python3 tools/blender/art/build_facade_kit.py
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from artlib import *

W = 3.0
T = 0.30          # épaisseur du mur


def mats():
    return dict(mur=M("Mur"), cadre=M("Cadre", rough=0.7), volet=M("Volet", rough=0.8), toit=M("Toit", rough=0.8), metal=M("Metal", rough=0.45, metal=0.25),
                bois=M("Bois", rough=0.8), pierre=M("Pierre", rough=0.95), verre=M("Verre"), enseigne=M("Enseigne", rough=0.6),
                inter=M("Interieur", C("#6A4A35"), rough=1.0, emit=C("#FFC27A"), strength=0.55), lum=M("Lumiere", C("#FFE2A8"), emit=C("#FFD38A"), strength=2.0),
                terre=M("Terre"), feuille=M("Feuille", rough=0.8), fleur=M("Fleur", rough=0.8), tissu_a=M("Volet.toile", rough=0.9), tissu_b=M("Cadre.toile", rough=0.9))


def wall_around(m, y0, y1, hole, depth=T, prefix="mur", xmin=-W / 2, xmax=W / 2):
    """Mur plein de y0 à y1, percé d'une ouverture (xa, xb, ya, yb) : 4 blocs chanfreinés."""
    xa, xb, ya, yb = hole
    z = -depth / 2
    b = 0.012
    box(prefix + "_g", ((xmin + xa) / 2, (y0 + y1) / 2, z), (xa - xmin, y1 - y0, depth), m["mur"], bev=b)
    box(prefix + "_d", ((xb + xmax) / 2, (y0 + y1) / 2, z), (xmax - xb, y1 - y0, depth), m["mur"], bev=b)
    if ya > y0:
        box(prefix + "_b", ((xa + xb) / 2, (y0 + ya) / 2, z), (xb - xa, ya - y0, depth), m["mur"], bev=b)
    if y1 > yb:
        box(prefix + "_h", ((xa + xb) / 2, (yb + y1) / 2, z), (xb - xa, y1 - yb, depth), m["mur"], bev=b)


def frame(m, hole, inset=0.12, th=0.07, mull_v=0, mull_h=0, glass=True, interior=True):
    xa, xb, ya, yb = hole
    z = -inset
    w, h = xb - xa, yb - ya
    box("cadre_g", (xa + th / 2, (ya + yb) / 2, z), (th, h, 0.09), m["cadre"], bev=0.01)
    box("cadre_d", (xb - th / 2, (ya + yb) / 2, z), (th, h, 0.09), m["cadre"], bev=0.01)
    box("cadre_b", ((xa + xb) / 2, ya + th / 2, z), (w, th, 0.09), m["cadre"], bev=0.01)
    box("cadre_h", ((xa + xb) / 2, yb - th / 2, z), (w, th, 0.09), m["cadre"], bev=0.01)
    for i in range(mull_v):
        x = xa + w * (i + 1) / (mull_v + 1)
        box("meneau_v", (x, (ya + yb) / 2, z), (0.04, h - 2 * th, 0.07), m["cadre"], bev=0.008)
    for i in range(mull_h):
        y = ya + h * (i + 1) / (mull_h + 1)
        box("meneau_h", ((xa + xb) / 2, y, z), (w - 2 * th, 0.04, 0.07), m["cadre"], bev=0.008)
    if glass:
        plane("verre", ((xa + xb) / 2, (ya + yb) / 2, z - 0.015), w - th, h - th, m["verre"], facing="+z")
    if interior:
        plane("interieur", ((xa + xb) / 2, (ya + yb) / 2, -T + 0.03), w, h, m["inter"], facing="+z")


def plinth_and_band(m, h, with_plinth=True):
    if with_plinth:
        box("socle", (0, 0.25, -T / 2 + 0.03), (W, 0.5, T + 0.06), m["pierre"], bev=0.02)
    box("bandeau", (0, h - 0.11, -T / 2 + 0.05), (W, 0.22, T + 0.1), m["pierre"], bev=0.025)


def shutter(m, cx, y0, y1, w=0.5, open_side=1):
    """Volet ouvert, plaqué contre le mur : lames horizontales."""
    h = y1 - y0
    box("volet", (cx, (y0 + y1) / 2, 0.03), (w, h, 0.05), m["volet"], bev=0.01)
    n = 7
    for i in range(n):
        y = y0 + 0.1 + (h - 0.2) * i / (n - 1)
        box("lame", (cx, y, 0.065), (w - 0.1, 0.035, 0.02), m["volet"], bev=0.004)


def window_dressing(m, hole, shutters=True, sill=True, lintel=True):
    xa, xb, ya, yb = hole
    cx = (xa + xb) / 2
    if sill:
        box("appui", (cx, ya - 0.04, 0.03), (xb - xa + 0.28, 0.08, 0.2), m["pierre"], bev=0.02)
        for sx in (xa - 0.04, xb + 0.04):
            box("console", (sx, ya - 0.14, -0.02), (0.07, 0.14, 0.1), m["pierre"], bev=0.012)
    if lintel:
        box("linteau", (cx, yb + 0.06, 0.02), (xb - xa + 0.3, 0.14, 0.12), m["pierre"], bev=0.02)
        box("clef", (cx, yb + 0.12, 0.07), (0.16, 0.2, 0.06), m["pierre"], bev=0.015)
    if shutters:
        sw = (xb - xa) / 2
        shutter(m, xa - sw / 2 - 0.1, ya - 0.02, yb + 0.02, w=sw)
        shutter(m, xb + sw / 2 + 0.1, ya - 0.02, yb + 0.02, w=sw)


def mod_etage_fenetre(variant="volets"):
    m = mats()
    h = 3.1
    hole = (-0.5, 0.5, 0.75, 2.3)
    wall_around(m, 0, h, hole)
    frame(m, hole, mull_v=1, mull_h=1)
    window_dressing(m, hole, shutters=(variant != "nu"))
    if variant == "pot":
        # jardinière fleurie sur l'appui
        box("jardiniere", (0, 0.86, 0.14), (0.95, 0.2, 0.22), m["bois"], bev=0.02)
        box("terre", (0, 0.97, 0.14), (0.88, 0.04, 0.17), m["terre"], bev=0.01)
        for i in range(7):
            x = -0.38 + i * 0.127
            ball("feuille", (x, 1.04, 0.14), (0.08, 0.07, 0.08), m["feuille"], seg=8, ring=6)
            ball("fleur", (x, 1.12, 0.15 + (i % 2) * 0.03), (0.055, 0.055, 0.055), m["fleur"], seg=8, ring=6)
    return "fac_etage_fenetre" + ("" if variant == "volets" else "_" + variant)


def mod_etage_balcon():
    m = mats()
    h = 3.1
    hole = (-0.55, 0.55, 0.12, 2.5)
    wall_around(m, 0, h, hole)
    frame(m, hole, mull_v=1, mull_h=2)
    window_dressing(m, hole, shutters=True, sill=False)
    # dalle du balcon, corbeaux, garde-corps en fer forgé
    box("dalle", (0, 0.06, 0.32), (1.9, 0.12, 0.7), m["pierre"], bev=0.025)
    for sx in (-0.7, 0.7):
        box("corbeau", (sx, -0.1, 0.12), (0.12, 0.2, 0.34), m["pierre"], bev=0.02)
    xs = [-0.9 + i * 0.12 for i in range(16)]
    for x in xs:
        bar("barreau", (x, 0.12, 0.62), (x, 1.02, 0.62), 0.012, m["metal"], verts=6)
    for x in (-0.92, 0.92):
        bar("barreau_c", (x, 0.12, 0.62), (x, 1.04, 0.62), 0.02, m["metal"], verts=8)
        bar("barreau_l", (x, 0.12, 0.0), (x, 1.04, 0.62), 0.02, m["metal"], verts=8) if False else None
    box("main_courante", (0, 1.04, 0.62), (1.96, 0.05, 0.05), m["metal"], bev=0.012)
    box("lisse", (0, 0.2, 0.62), (1.96, 0.03, 0.03), m["metal"], bev=0.008)
    for sx in (-0.92, 0.92):
        box("retour", (sx, 1.04, 0.31), (0.05, 0.05, 0.62), m["metal"], bev=0.01)
    return "fac_etage_balcon"


def rdc_base(m, hole, mullv=0):
    h = 3.4
    wall_around(m, 0, h, hole)
    plinth_and_band(m, h)
    return h


def mod_rdc_fenetre():
    m = mats()
    hole = (-0.55, 0.55, 0.95, 2.5)
    rdc_base(m, hole)
    frame(m, hole, mull_v=1, mull_h=1)
    window_dressing(m, hole, shutters=True)
    return "fac_rdc_fenetre"


def mod_rdc_porte():
    m = mats()
    hole = (-0.62, 0.62, 0.0, 2.55)
    h = rdc_base(m, hole)
    z = -0.14
    # vantail à panneaux, imposte vitrée
    box("vantail", (0, 1.08, z), (1.06, 2.15, 0.07), m["bois"], bev=0.012)
    for (cx, cy, w, hh) in [(-0.25, 0.55, 0.38, 0.7), (0.25, 0.55, 0.38, 0.7), (-0.25, 1.5, 0.38, 0.9), (0.25, 1.5, 0.38, 0.9)]:
        box("panneau", (cx, cy, z + 0.04), (w, hh, 0.03), m["bois"], bev=0.01)
    ball("poignee", (0.38, 1.05, z + 0.08), (0.04, 0.04, 0.04), m["metal"], seg=8, ring=6)
    plane("imposte", (0, 2.37, z - 0.01), 1.06, 0.34, m["verre"], facing="+z")
    plane("imposte_f", (0, 2.37, -T + 0.03), 1.06, 0.34, m["inter"], facing="+z")
    for (x, w, hh, y) in [(-0.58, 0.07, 2.55, 1.275), (0.58, 0.07, 2.55, 1.275)]:
        box("chambranle", (x, y, -0.08), (w, hh, 0.14), m["cadre"], bev=0.012)
    box("chambranle_h", (0, 2.52, -0.08), (1.22, 0.07, 0.14), m["cadre"], bev=0.012)
    box("barre_imposte", (0, 2.2, -0.1), (1.06, 0.04, 0.08), m["cadre"], bev=0.008)
    # marche et petite lanterne
    box("marche", (0, 0.07, 0.3), (1.5, 0.14, 0.62), m["pierre"], bev=0.02)
    bar("potence", (0.9, 2.45, 0.0), (0.9, 2.45, 0.22), 0.012, m["metal"], verts=6)
    ball("lanterne", (0.9, 2.33, 0.22), (0.07, 0.1, 0.07), m["lum"], seg=8, ring=6)
    return "fac_rdc_porte"


def mod_rdc_vitrine(ouverte=False):
    m = mats()
    hole = (-1.3, 1.3, 0.5, 2.45)
    h = 3.4
    wall_around(m, 0, h, hole, xmin=-W / 2, xmax=W / 2)
    plinth_and_band(m, h, with_plinth=False)
    box("soubassement", (0, 0.25, -T / 2 + 0.04), (W, 0.5, T + 0.08), m["pierre"], bev=0.02)
    frame(m, hole, mull_v=2, mull_h=0, inset=0.1, interior=not ouverte)
    # étagère de présentation dans la vitrine (absente quand on voit la vraie boutique derrière)
    if not ouverte:
        box("etagere", (0, 1.05, -0.2), (2.3, 0.04, 0.2), m["bois"], bev=0.01)
    # panneau d'enseigne (la couleur et le texte viennent du jeu) et deux lampes
    box("enseigne", (0, 2.95, 0.04), (2.7, 0.5, 0.1), m["enseigne"], bev=0.02)
    for sx in (-1.15, 1.15):
        bar("bras_lampe", (sx, 3.25, 0.05), (sx, 3.25, 0.4), 0.012, m["metal"], verts=6)
        ball("lampe", (sx, 3.18, 0.4), (0.08, 0.06, 0.08), m["lum"], seg=8, ring=6)
    # store en toile rayée
    n = 10
    slope = 0.38
    for i in range(n):
        x = -1.35 + 2.7 * (i + 0.5) / n
        mt = m["tissu_a"] if i % 2 == 0 else m["tissu_b"]
        box("store", (x, 2.52, 0.43), (2.7 / n, 0.03, 1.0), mt, bev=0.004, rot=(slope, 0, 0))
        box("store_front", (x, 2.2, 0.9), (2.7 / n, 0.16, 0.025), mt, bev=0.004)
    bar("store_bar", (-1.4, 2.62, 0.0), (1.4, 2.62, 0.0), 0.02, m["metal"], verts=6)
    return "fac_rdc_vitrine_ouverte" if ouverte else "fac_rdc_vitrine"


def mod_rdc_plein():
    m = mats()
    h = 3.4
    box("mur", (0, h / 2, -T / 2), (W, h, T), m["mur"], bev=0.012)
    plinth_and_band(m, h)
    return "fac_rdc_plein"


def mod_etage_plein():
    m = mats()
    box("mur", (0, 3.1 / 2, -T / 2), (W, 3.1, T), m["mur"], bev=0.012)
    return "fac_etage_plein"


def mod_corniche():
    m = mats()
    box("cor1", (0, 0.07, -T / 2 + 0.06), (W, 0.14, T + 0.12), m["pierre"], bev=0.02)
    box("cor2", (0, 0.2, -T / 2 + 0.12), (W, 0.12, T + 0.24), m["pierre"], bev=0.02)
    box("cor3", (0, 0.33, -T / 2 + 0.2), (W, 0.14, T + 0.4), m["pierre"], bev=0.025)
    for i in range(8):
        box("modillon", (-1.3 + i * 0.37, 0.07, 0.12), (0.13, 0.14, 0.12), m["pierre"], bev=0.015)
    bar("gouttiere", (-W / 2, 0.44, 0.34), (W / 2, 0.44, 0.34), 0.065, m["metal"], verts=10)
    return "fac_corniche"


PITCH_RISE, PITCH_RUN = 2.2, 3.4


def mod_toit(dormer=False, chimney=False):
    m = mats()
    depth = 6.0
    ang = math.atan2(PITCH_RISE, PITCH_RUN)
    L = math.hypot(PITCH_RISE, PITCH_RUN)
    zr = -3.0
    ze = 0.4
    # pans (face avant et arrière) et rangées d'ardoises en relief
    cz1, cy1 = (ze + zr) / 2, PITCH_RISE / 2
    box("pan_av", (0, cy1, cz1), (W, 0.14, L), m["toit"], bev=0.02, rot=(ang, 0, 0))
    box("pan_ar", (0, cy1, -6.0 - cz1), (W, 0.14, L), m["toit"], bev=0.02, rot=(-ang, 0, 0))
    for side in (1, -1):
        for k in range(1, 13):
            t = k / 13.0
            z = ze + (zr - ze) * t if side == 1 else (-6.0 - ze) + (zr - (-6.0 - ze)) * t
            y = PITCH_RISE * t + 0.08
            box("ardoise", (0, y, z + (0.0 if side == 1 else 0.0)), (W + 0.02, 0.05, 0.1), m["toit"], bev=0.01, rot=(ang * side, 0, 0))
    bar("faitage", (-W / 2, PITCH_RISE + 0.1, zr), (W / 2, PITCH_RISE + 0.1, zr), 0.1, m["metal"], verts=10)
    # dessous (sous-face) pour fermer le volume
    box("fond_toit", (0, 0.03, -3.0), (W, 0.06, 6.4), m["mur"], bev=0.0)
    if dormer:
        zc = -0.95
        ys = (ze - zc) * PITCH_RISE / PITCH_RUN
        box("lucarne", (0, ys + 0.55, zc - 0.05), (1.0, 1.1, 0.9), m["mur"], bev=0.015)
        hole = (-0.36, 0.36, ys + 0.2, ys + 0.95)
        zf = zc + 0.4
        box("l_cadre_g", (-0.38, ys + 0.575, zf), (0.06, 0.82, 0.08), m["cadre"], bev=0.008)
        box("l_cadre_d", (0.38, ys + 0.575, zf), (0.06, 0.82, 0.08), m["cadre"], bev=0.008)
        box("l_cadre_h", (0, ys + 0.98, zf), (0.82, 0.06, 0.08), m["cadre"], bev=0.008)
        box("l_cadre_b", (0, ys + 0.17, zf), (0.82, 0.06, 0.08), m["cadre"], bev=0.008)
        plane("l_verre", (0, ys + 0.575, zf - 0.01), 0.7, 0.76, m["verre"], facing="+z")
        plane("l_inter", (0, ys + 0.575, zf - 0.06), 0.7, 0.76, m["inter"], facing="+z")
        for sgn in (1, -1):
            box("l_toit", (sgn * 0.3, ys + 1.28, zc - 0.05), (0.62, 0.08, 1.15), m["toit"], bev=0.015, rot=(0, 0, -sgn * 0.5))
        bar("l_faitage", (-0.06, ys + 1.55, zc - 0.05), (-0.06, ys + 1.55, zc + 0.5), 0.04, m["metal"], verts=6) if False else None
        return "fac_toit_lucarne"
    if chimney:
        zc = -3.6
        yc = 1.0
        box("souche", (0.8, 1.6, zc), (0.65, 2.2, 0.65), m["pierre"], bev=0.03)
        box("souche_cap", (0.8, 2.75, zc), (0.8, 0.12, 0.8), m["pierre"], bev=0.025)
        for dx in (-0.14, 0.14):
            cyl("mitre", (0.8 + dx, 2.95, zc), 0.1, 0.3, m["terre"], verts=10, bev=0.01)
        return "fac_toit_cheminee"
    return "fac_toit"


MODULES = [
    mod_etage_fenetre, lambda: mod_etage_fenetre("nu"), lambda: mod_etage_fenetre("pot"), mod_etage_balcon, mod_rdc_fenetre, mod_rdc_porte,
    mod_rdc_vitrine, lambda: mod_rdc_vitrine(True), mod_rdc_plein, mod_etage_plein, mod_corniche, mod_toit, lambda: mod_toit(dormer=True), lambda: mod_toit(chimney=True),
]

if __name__ == "__main__":
    for fn in MODULES:
        pl.reset()
        pl._mats.clear()
        name = fn()
        finish_and_export(name)
