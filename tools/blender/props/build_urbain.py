# Mobilier urbain et transports : bouche de métro, abribus, banc, caisson du panneau des départs.
#   blender -b --python tools/blender/props/build_urbain.py
# Chaque modèle est en repère local (coordonnées du jeu), posé au sol en y = 0.
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from proplib import *
from proplib import _new_obj, _mats, _imgs

D2 = os.path.join(CACHE, "2d")


def fresh():
    reset()
    _mats.clear()
    _imgs.clear()


def common():
    return dict(
        steel=mat("Acier_gris", color=(0.32, 0.34, 0.36), rough=0.4, metal=0.85),
        steel_dark=mat("Acier_anthracite", color=(0.08, 0.085, 0.09), rough=0.45, metal=0.7),
        inox=mat("Inox_main_courante", color=(0.8, 0.8, 0.82), rough=0.2, metal=1.0),
        glass=mat("Verre_securit", color=(0.7, 0.82, 0.86), rough=0.03, alpha=0.18, double=True),
        concrete=mat("Beton", tex="Concrete034", tint=(0.75, 0.75, 0.76), normal=0.6, uv=1.5),
        tiles=mat("Carreaux_station", tex="Tiles107", tint=(0.92, 0.94, 0.95), normal=0.5, uv=0.9),
        wood=mat("Lattes_bois", tex="Wood049", tint=(1.0, 0.85, 0.7), normal=0.6, uv=1.0),
        dark=mat("Noir_profond", color=(0.01, 0.01, 0.012), rough=0.9),
        led=mat("Bandeau_lumineux", color=(1.0, 0.95, 0.85), rough=0.5, emit=(1.0, 0.93, 0.8), emit_strength=2.5),
        yellow=mat("Nez_de_marche", color=(0.85, 0.65, 0.1), rough=0.5),
    )


# ---------- bouche de métro ----------
# Origine = bord haut de l'escalier, au centre ; l'escalier descend vers -Z (local). Trémie : x ±0,85, z de 0 à -2,55.
def build_metro():
    fresh()
    M = common()
    W = 0.85
    steps = 9
    tread, rise = 0.27, 0.16
    Lz = steps * tread + 0.12
    for k in range(steps):
        z0, z1 = -k * tread, -(k + 1) * tread
        y = -(k + 1) * rise
        box("marche", (0, y - rise / 2, (z0 + z1) / 2), (2 * W, rise, tread), M["concrete"], 0.006)
        box("contremarche", (0, y - rise / 2, z0 - 0.004), (2 * W, rise, 0.01), M["steel_dark"], 0.0)
        box("nez", (0, y + 0.004, z0 - 0.025), (2 * W - 0.02, 0.012, 0.05), M["yellow"], 0.002)
    bottom = -steps * rise
    box("palier", (0, bottom - 0.04, -Lz + 0.06), (2 * W, 0.08, 0.3), M["concrete"], 0.0)
    # parois carrelées de la trémie, mur du fond avec affiche éclairée, ouverture sombre sur le côté (le couloir tourne)
    depth = -bottom + 0.5
    for sx in (-1, 1):
        box("paroi", (sx * (W + 0.05), -depth / 2 + 0.02, -Lz / 2), (0.1, depth, Lz + 0.1), M["tiles"], 0.0)
    box("paroi_fond", (0.35, -depth / 2 + 0.02, -Lz - 0.05), (1.0, depth, 0.1), M["tiles"], 0.0)
    # passage sombre vers le couloir (le couloir tourne sous la rue), linteau carrelé juste sous le sol
    box("couloir", (-0.42, bottom + 0.62, -Lz - 0.06), (0.8, 1.24, 0.08), M["dark"], 0.0)
    plane("affiche_couloir", (0.4, bottom + 1.3, -Lz + 0.005), 0.6, 0.85, mat("Affiche_metro", image=os.path.join(D2, "affiche_concert.png"),
                                                                              rough=0.5, emit=(1, 1, 1), emit_strength=0.4), "+z", "full")
    for sx in (-1, 1):
        box("eclairage_paroi", (sx * (W - 0.005), -0.25, -Lz / 2), (0.02, 0.05, Lz - 0.2), M["led"], 0.0)
    # mains courantes inclinées
    import math as _m
    ang = math.atan2(rise, tread)
    length = math.hypot(steps * tread, steps * rise)
    for sx in (-1, 1):
        c = cyl("main_courante", (sx * (W - 0.06), -steps * rise / 2 + 0.85, -steps * tread / 2), 0.022, length, M["inox"], "z", 12)
        pv = g(sx * (W - 0.06), -steps * rise / 2 + 0.85, -steps * tread / 2)
        R = Matrix.Rotation(-ang, 3, "X")
        for v in c.data.vertices:
            v.co = R @ (v.co - pv) + pv
        for k in (1, 5, 8):
            box("support", (sx * (W - 0.03), -(k + 0.5) * rise + 0.45, -(k + 0.5) * tread), (0.03, 0.8, 0.03), M["steel"], 0.0)
    # margelle en pierre autour de la trémie, murets et garde-corps vitrés sur trois côtés
    for (cx, cz, sx, sz) in ((-(W + 0.2), -Lz / 2, 0.3, Lz + 0.4), ((W + 0.2), -Lz / 2, 0.3, Lz + 0.4), (0, -Lz - 0.2, 2 * W + 0.7, 0.3)):
        box("muret", (cx, 0.15, cz), (sx, 0.3, sz), M["concrete"], 0.01)
        box("garde_corps_verre", (cx, 0.7, cz), (0.02 if sx < 0.5 else sx - 0.1, 0.8, sz - 0.1 if sx < 0.5 else 0.02), M["glass"], 0.0)
        box("lisse", (cx, 1.12, cz), (0.06 if sx < 0.5 else sx, 0.05, sz if sx < 0.5 else 0.06), M["steel_dark"], 0.008)
    # verrière : quatre poteaux, toiture vitrée inclinée, bandeau lumineux
    for (px, pz) in ((-(W + 0.2), 0.15), ((W + 0.2), 0.15), (-(W + 0.2), -Lz - 0.2), ((W + 0.2), -Lz - 0.2)):
        hgt = 2.75 if pz > 0 else 2.45
        box("poteau", (px, hgt / 2, pz), (0.1, hgt, 0.1), M["steel_dark"], 0.01)
    roof_w = 2 * W + 0.7
    for z0 in (0.25, -Lz - 0.3):
        box("poutre", (0, 2.75 if z0 > 0 else 2.45, z0), (roof_w + 0.1, 0.12, 0.12), M["steel_dark"], 0.01)
    slope = math.atan2(0.3, Lz + 0.55)
    rf = box("toiture_verre", (0, 2.63, -Lz / 2 - 0.02), (roof_w, 0.02, Lz + 0.6), M["glass"], 0.0, rot=(slope, 0, 0))
    for sx in (-1, 0, 1):
        box("chevron", (sx * roof_w / 2.05, 2.6, -Lz / 2 - 0.02), (0.06, 0.08, Lz + 0.6), M["steel_dark"], 0.006, rot=(slope, 0, 0))
    box("bandeau_led", (0, 2.66, 0.18), (roof_w - 0.2, 0.04, 0.05), M["led"], 0.0)
    # totem : mât, caisson du panneau (les textes « MÉTRO », lignes et station sont posés par le jeu)
    box("totem_mat", (W + 0.65, 1.6, 0.35), (0.14, 3.2, 0.14), M["steel_dark"], 0.01)
    box("totem_caisson", (W + 0.65, 3.05, 0.35), (1.45, 0.75, 0.16), M["steel_dark"], 0.02)
    box("totem_face", (W + 0.65, 3.05, 0.44), (1.35, 0.65, 0.01), mat("Totem_jaune", color=(0.95, 0.82, 0.2), rough=0.4,
                                                                      emit=(1.0, 0.85, 0.3), emit_strength=0.6), 0.0)
    box("totem_face_ar", (W + 0.65, 3.05, 0.26), (1.35, 0.65, 0.01), mat("Totem_jaune"), 0.0)
    join_by_material()
    export("metro")


# ---------- abribus ----------
# Origine au sol, au centre ; dos vitré vers +Z, ouvert vers -Z (côté chaussée), longueur 3,4 m sur X.
def build_abribus():
    fresh()
    M = common()
    ad = mat("Caisson_pub", image=os.path.join(D2, "affiche_concert.png"), rough=0.3, emit=(1, 1, 1), emit_strength=0.8)
    plan = mat("Plan_ligne", image=os.path.join(D2, "laverie_tarifs.png"), rough=0.6)
    for px in (-1.6, 0.0, 1.6):
        box("poteau", (px, 1.2, 0.68), (0.08, 2.4, 0.08), M["steel_dark"], 0.008)
    for px in (-1.6, 1.6):
        box("poteau_av", (px, 1.2, -0.62), (0.07, 2.4, 0.07), M["steel_dark"], 0.008)
    box("toit", (0, 2.45, 0.03), (3.6, 0.06, 1.7), M["glass"], 0.0)
    box("toit_cadre_av", (0, 2.45, -0.82), (3.65, 0.12, 0.06), M["steel_dark"], 0.006)
    box("toit_cadre_ar", (0, 2.45, 0.86), (3.65, 0.12, 0.06), M["steel_dark"], 0.006)
    for px in (-1.8, 1.8):
        box("toit_cadre_c", (px, 2.45, 0.03), (0.06, 0.12, 1.75), M["steel_dark"], 0.006)
    box("bandeau_led", (0, 2.39, -0.6), (3.0, 0.03, 0.05), M["led"], 0.0)
    # dos vitré sérigraphié (bande de points) et panneau latéral publicitaire éclairé
    box("vitre_dos", (-0.8, 1.35, 0.7), (1.55, 1.9, 0.012), M["glass"], 0.0)
    box("vitre_dos", (0.8, 1.35, 0.7), (1.55, 1.9, 0.012), M["glass"], 0.0)
    box("serigraphie", (0, 1.45, 0.69), (3.1, 0.06, 0.004), mat("Serigraphie_blanche", color=(0.95, 0.95, 0.95), rough=0.4, alpha=0.7), 0.0)
    box("caisson_pub", (1.7, 1.25, 0.0), (0.14, 1.95, 1.3), M["steel_dark"], 0.02)
    plane("pub", (1.625, 1.25, 0.0), 1.18, 1.75, ad, "-x", "full")
    plane("pub_dos", (1.775, 1.25, 0.0), 1.18, 1.75, ad, "+x", "full")
    plane("plan_ligne", (-0.9, 1.45, 0.685), 0.5, 0.7, plan, "-z", "full")
    # banc à assise métallique ajourée et accoudoirs
    box("banc_assise", (-0.2, 0.47, 0.45), (1.8, 0.035, 0.38), M["steel"], 0.006)
    for k in range(14):
        box("banc_trou", (-1.05 + k * 0.13, 0.49, 0.45), (0.05, 0.002, 0.3), M["steel_dark"], 0.0)
    for px in (-1.0, 0.6):
        box("banc_pied", (px, 0.24, 0.5), (0.05, 0.46, 0.3), M["steel_dark"], 0.004)
    box("accoudoir", (-0.2, 0.62, 0.45), (0.04, 0.26, 0.3), M["steel_dark"], 0.006)
    join_by_material()
    export("abribus")


# ---------- banc public ----------
# Origine au sol ; assise de 1,8 m sur X, dossier vers +Z.
def build_banc():
    fresh()
    M = common()
    for k in range(4):
        box("latte_assise", (0, 0.45, -0.2 + k * 0.105), (1.8, 0.035, 0.085), M["wood"], 0.006)
    for k in range(3):
        box("latte_dossier", (0, 0.62 + k * 0.12, 0.25 + k * 0.025), (1.8, 0.085, 0.03), M["wood"], 0.006, rot=(-0.2, 0, 0))
    for px in (-0.75, 0.75):
        box("pied_av", (px, 0.22, -0.2), (0.05, 0.44, 0.05), M["steel_dark"], 0.008)
        box("pied_ar", (px, 0.45, 0.26), (0.05, 0.9, 0.05), M["steel_dark"], 0.008, rot=(-0.15, 0, 0))
        box("traverse", (px, 0.42, 0.03), (0.05, 0.04, 0.5), M["steel_dark"], 0.006)
        box("accoudoir", (px, 0.66, -0.02), (0.06, 0.03, 0.42), M["steel_dark"], 0.008)
        box("accoudoir_pied", (px, 0.55, -0.2), (0.04, 0.2, 0.04), M["steel_dark"], 0.006)
    join_by_material()
    export("banc")


# ---------- caisson du panneau des départs ----------
# Origine au centre du panneau ; face vers +Z, 4,8 × 2,8 m.
def build_departs():
    fresh()
    M = common()
    box("caisson", (0, 0, -0.1), (4.9, 2.9, 0.2), M["steel_dark"], 0.03)
    box("ecran", (0, -0.05, 0.002), (4.6, 2.5, 0.01), mat("Ecran_noir", color=(0.01, 0.012, 0.02), rough=0.15), 0.0)
    box("bandeau_titre", (0, 1.32, 0.004), (4.6, 0.18, 0.012), mat("Bandeau_bleu_nuit", color=(0.05, 0.1, 0.25), rough=0.4, emit=(0.1, 0.2, 0.5), emit_strength=0.5), 0.0)
    for px in (-1.8, 1.8):
        box("fixation", (px, 1.6, -0.25), (0.12, 0.5, 0.12), M["steel"], 0.01)
    join_by_material()
    export("departs")


if __name__ == "__main__":
    build_metro()
    build_abribus()
    build_banc()
    build_departs()
