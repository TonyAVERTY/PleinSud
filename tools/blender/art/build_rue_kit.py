# Kit de rue cartoon : mobilier urbain et végétation. Origine = pied de l'objet au sol.
# Lancer : python3 tools/blender/art/build_rue_kit.py
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from artlib import *


def mob():
    return M("Mobilier", rough=0.55, metal=0.2)


def lampadaire():
    mm = mob()
    lum = M("Lumiere", C("#FFE2A8"), emit=C("#FFD38A"), strength=2.4)
    lathe("pied", (0, 0, 0), [(0.2, 0.0), (0.2, 0.08), (0.15, 0.2), (0.11, 0.4), (0.075, 0.55)], mm, seg=16)
    cyl("mat", (0, 2.2, 0), 0.055, 3.4, mm, r2=0.04, verts=12)
    torus("collier", (0, 0.62, 0), 0.075, 0.025, mm, seg=16, ring=8)
    torus("collier2", (0, 3.5, 0), 0.06, 0.02, mm, seg=16, ring=8)
    # bras recourbé vers la rue (+Z) et lanterne
    pts = [(0, 3.9, 0), (0, 4.1, 0.1), (0, 4.18, 0.3), (0, 4.12, 0.5)]
    for a, b in zip(pts, pts[1:]):
        bar("bras", a, b, 0.032, mm, verts=8)
    ball("rotule", pts[0], (0.06, 0.06, 0.06), mm, seg=10, ring=7)
    cyl("coiffe", (0, 4.12, 0.5), 0.17, 0.06, mm, r2=0.05, verts=12, bev=0.01)
    lathe("lanterne_verre", (0, 3.82, 0.5), [(0.1, 0.0), (0.15, 0.1), (0.16, 0.2), (0.13, 0.3)], lum, seg=12)
    cyl("lanterne_base", (0, 3.8, 0.5), 0.1, 0.05, mm, verts=12, bev=0.008)
    ball("ampoule", (0, 3.97, 0.5), (0.08, 0.1, 0.08), lum, seg=10, ring=7)
    return "rue_lampadaire"


def banc():
    mm = mob()
    wood = M("Bois", C("#C99A63"), rough=0.8)
    for i in range(5):
        box("assise", (0, 0.45, -0.18 + i * 0.1), (1.8, 0.045, 0.085), wood, bev=0.012)
    for i in range(3):
        box("dossier", (0, 0.66 + i * 0.12, -0.3 + i * -0.03), (1.8, 0.09, 0.04), wood, bev=0.012, rot=(-0.18, 0, 0))
    for sx in (-0.8, 0.8):
        box("flanc", (sx, 0.42, 0.0), (0.07, 0.07, 0.62), mm, bev=0.015)
        box("pied_av", (sx, 0.21, 0.24), (0.07, 0.42, 0.07), mm, bev=0.015)
        box("pied_ar", (sx, 0.42, -0.26), (0.07, 0.84, 0.07), mm, bev=0.015)
        box("accoudoir", (sx, 0.64, 0.05), (0.07, 0.05, 0.4), mm, bev=0.015)
    return "rue_banc"


def poubelle():
    mm = mob()
    metal = M("Metal", C("#9AA5B0"), rough=0.4, metal=0.6)
    lathe("corps", (0, 0, 0), [(0.0, 0.02), (0.26, 0.02), (0.29, 0.1), (0.3, 0.55), (0.28, 0.85)], mm, seg=20)
    lathe("couvercle", (0, 0.85, 0), [(0.3, 0.0), (0.3, 0.05), (0.2, 0.12), (0.09, 0.15), (0.0, 0.15)], mm, seg=20, close_top=True)
    torus("cerclage", (0, 0.45, 0), 0.3, 0.014, metal, seg=20, ring=6)
    torus("cerclage2", (0, 0.2, 0), 0.29, 0.014, metal, seg=20, ring=6)
    return "rue_poubelle"


def borne():
    jaune = M("Jaune", C("#F2C230"), rough=0.6)
    mm = M("Metal", C("#2B2C33"), rough=0.5, metal=0.2)
    lathe("borne", (0, 0, 0), [(0.0, 0.0), (0.075, 0.0), (0.08, 0.05), (0.07, 0.7), (0.075, 0.8), (0.06, 0.88), (0.0, 0.9)], mm, seg=14, close_top=True)
    torus("bande", (0, 0.72, 0), 0.075, 0.016, jaune, seg=14, ring=6)
    return "rue_borne"


def boite_lettres():
    jaune = M("Jaune", C("#F2C230"), rough=0.55)
    bleu = M("Enseigne", C("#2D4170"), rough=0.6)
    box("corps", (0, 0.55, 0), (0.46, 0.9, 0.4), jaune, bev=0.03)
    cyl("dessus", (0, 1.0, 0), 0.2, 0.46, jaune, axis="z", verts=16) if False else None
    ball("dome", (0, 1.0, 0), (0.23, 0.14, 0.2), jaune, seg=14, ring=8)
    box("fente", (0, 0.88, 0.205), (0.28, 0.035, 0.02), bleu, bev=0.004)
    box("plaque", (0, 0.62, 0.205), (0.2, 0.16, 0.012), bleu, bev=0.004)
    for sx in (-0.15, 0.15):
        box("pied", (sx, 0.05, 0), (0.07, 0.1, 0.34), M("Metal"), bev=0.01)
    return "rue_boite_lettres"


def pot_fleurs(variant=0):
    terre = M("Terre", C("#B9633F"), rough=0.9)
    sol = M("Terre.sol", C("#5A4132"), rough=1.0)
    feu = M("Feuille")
    cols = [M("Fleur", C("#E86C95")), M("Fleur.jaune", C("#F4C93A")), M("Fleur.rouge", C("#D8433A"))]
    lathe("pot", (0, 0, 0), [(0.0, 0.0), (0.2, 0.0), (0.27, 0.45), (0.3, 0.52), (0.27, 0.52), (0.0, 0.5)], terre, seg=18)
    torus("bord", (0, 0.5, 0), 0.285, 0.035, terre, seg=18, ring=7)
    cyl("terre_pot", (0, 0.5, 0), 0.26, 0.04, sol, verts=18)
    random.seed(3 + variant)
    for i in range(7):
        a = random.uniform(0, 6.28)
        r = random.uniform(0.0, 0.17)
        ball("touffe", (math.cos(a) * r, 0.68, math.sin(a) * r), (0.14, 0.15, 0.14), feu, seg=9, ring=6)
    for i in range(6):
        a = random.uniform(0, 6.28)
        r = random.uniform(0.02, 0.2)
        ball("fleur", (math.cos(a) * r, 0.82 + random.uniform(0, 0.1), math.sin(a) * r), (0.065, 0.065, 0.065), cols[(i + variant) % 3], seg=8, ring=6)
    return "rue_pot_fleurs"


def blobs(prefix, centers, radii_base, mats_, seed=1, seg=10, ring=7):
    random.seed(seed)
    for i, c in enumerate(centers):
        r = radii_base * random.uniform(0.85, 1.15)
        ball(prefix, c, (r, r * 0.88, r), mats_[i % len(mats_)], seg=seg, ring=ring)


def arbre_a():
    """Platane stylisé : tronc clair marbré, houppier en gros nuages."""
    tronc = M("Tronc", C("#8C6A4B"), rough=0.95)
    f1, f2, f3 = M("Feuille"), M("Feuille.sombre", C("#3F8049")), M("Feuille.claire", C("#93C766"))
    cyl("tronc", (0, 1.4, 0), 0.22, 2.8, tronc, r2=0.15, verts=12)
    lathe("racines", (0, 0, 0), [(0.36, 0.0), (0.3, 0.1), (0.22, 0.3)], tronc, seg=12)
    bar("branche_g", (0, 2.6, 0), (-0.7, 3.5, 0.2), 0.08, tronc, verts=8)
    bar("branche_d", (0, 2.7, 0), (0.75, 3.6, -0.15), 0.08, tronc, verts=8)
    bar("branche_c", (0, 2.8, 0), (0.05, 3.9, 0.05), 0.09, tronc, verts=8)
    centers = [(0, 4.4, 0), (-1.2, 3.9, 0.3), (1.2, 4.0, -0.2), (0.2, 5.2, 0.1), (-0.7, 4.9, -0.7), (0.9, 4.9, 0.6), (-0.4, 4.3, 0.9), (0.5, 3.8, 0.9), (-1.4, 4.5, -0.4), (1.5, 4.6, 0.3)]
    blobs("houppier", centers, 1.0, [f1, f2, f3, f1, f3], seed=4, seg=12, ring=8)
    return "rue_arbre_a"


def arbre_b():
    """Arbre rond de square, plus petit et plus doux."""
    tronc = M("Tronc", C("#7A5237"), rough=0.95)
    f1, f2, f3 = M("Feuille"), M("Feuille.sombre", C("#3F8049")), M("Feuille.claire", C("#93C766"))
    cyl("tronc", (0, 0.9, 0), 0.14, 1.8, tronc, r2=0.1, verts=10)
    blobs("houppier", [(0, 2.6, 0), (-0.6, 2.3, 0.2), (0.65, 2.35, -0.1), (0.1, 3.2, 0.1), (-0.2, 2.5, 0.65), (0.3, 2.45, -0.65)], 0.78, [f1, f3, f2], seed=9, seg=11, ring=8)
    return "rue_arbre_b"


def buisson():
    f1, f2, f3 = M("Feuille"), M("Feuille.sombre", C("#3F8049")), M("Feuille.claire", C("#93C766"))
    fl = M("Fleur", C("#E86C95"))
    blobs("masse", [(0, 0.45, 0), (-0.4, 0.38, 0.1), (0.42, 0.4, -0.05), (0.05, 0.4, 0.4), (-0.1, 0.35, -0.38)], 0.42, [f1, f2, f3], seed=5, seg=10, ring=7)
    random.seed(11)
    for i in range(6):
        a = random.uniform(0, 6.28)
        ball("fleur", (math.cos(a) * 0.5, 0.45 + random.uniform(0, 0.2), math.sin(a) * 0.45), (0.06, 0.06, 0.06), fl, seg=8, ring=6)
    return "rue_buisson"


def haie():
    f1, f2 = M("Feuille"), M("Feuille.sombre", C("#3F8049"))
    box("haie", (0, 0.5, 0), (2.0, 1.0, 0.7), f2, bev=0.18, seg=3)
    random.seed(2)
    for i in range(9):
        ball("touffe", (-0.85 + i * 0.21, 1.02, random.uniform(-0.12, 0.12)), (0.16, 0.12, 0.28), f1, seg=8, ring=6)
    return "rue_haie"


def panneau_rue():
    mm = M("Metal", C("#2B2C33"), rough=0.5, metal=0.3)
    bleu = M("Enseigne", C("#2D4170"), rough=0.6)
    blanc = M("Cadre", C("#F6F2EA"))
    cyl("poteau", (0, 1.25, 0), 0.035, 2.5, mm, verts=10)
    box("plaque", (0, 2.35, 0.04), (0.8, 0.2, 0.025), bleu, bev=0.012)
    box("liseret", (0, 2.35, 0.055), (0.76, 0.16, 0.005), blanc, bev=0.0)
    box("plaque_int", (0, 2.35, 0.062), (0.72, 0.12, 0.004), bleu, bev=0.0)
    ball("capuchon", (0, 2.5, 0), (0.05, 0.04, 0.05), mm, seg=8, ring=6)
    return "rue_panneau"



def bac_fleurs():
    """Bac de fenêtre ou de trottoir : caisse en bois peint, buissons de fleurs."""
    bois = M("Bois", C("#6B4630"), rough=0.8)
    terre = M("Terre", rough=1.0)
    f = M("Feuille", rough=0.8)
    fl = [M("Fleur", rough=0.8), M("Fleur.jaune", C("#F4C93A"), rough=0.8), M("Fleur.rouge", C("#D8433A"), rough=0.8)]
    box("caisse", (0, 0.2, 0), (1.2, 0.4, 0.4), bois, bev=0.03)
    box("liteau", (0, 0.36, 0.205), (1.24, 0.05, 0.02), bois, bev=0.008)
    box("terre", (0, 0.4, 0), (1.12, 0.03, 0.34), terre, bev=0.0)
    for i in range(6):
        x = -0.5 + i * 0.2
        ball("touffe", (x, 0.55, 0), (0.12, 0.14, 0.14), f, seg=8, ring=6)
        ball("fleur", (x + (0.04 if i % 2 else -0.04), 0.68, 0.03), (0.07, 0.07, 0.07), fl[i % 3], seg=8, ring=6)
    return "rue_bac_fleurs"


def massif():
    """Massif de fleurs rond, bordure en pierre (squares et esplanades)."""
    pierre = M("Pierre", C("#C9BFAE"), rough=0.9)
    terre = M("Terre", rough=1.0)
    f = M("Feuille", rough=0.8)
    fl = [M("Fleur", rough=0.8), M("Fleur.jaune", C("#F4C93A"), rough=0.8), M("Fleur.rouge", C("#D8433A"), rough=0.8)]
    torus("bordure", (0, 0.12, 0), 0.9, 0.12, pierre, seg=20, ring=8)
    cyl("terre", (0, 0.14, 0), 0.9, 0.08, terre, verts=20)
    for i in range(14):
        a = i * 2.4
        r = 0.15 + (i % 5) * 0.14
        x, z = math.cos(a) * r, math.sin(a) * r
        ball("touffe", (x, 0.28, z), (0.14, 0.14, 0.14), f, seg=8, ring=6)
        ball("fleur", (x, 0.4, z), (0.085, 0.085, 0.085), fl[i % 3], seg=8, ring=6)
    return "rue_massif"


def colonne_morris():
    """Colonne d'affichage : fût vert, affiches colorées, coiffe."""
    mm = mob()
    aff = [M("Enseigne", C("#2D4170")), M("Fleur", C("#E86C95")), M("Fleur.jaune", C("#F4C93A"))]
    cyl("socle", (0, 0.1, 0), 0.58, 0.2, mm, verts=18, bev=0.02)
    cyl("fut", (0, 1.15, 0), 0.5, 1.9, mm, verts=18)
    for i, m in enumerate(aff):
        cyl("affiche%d" % i, (0, 1.2, 0), 0.51, 1.1, m, verts=18, r2=0.51) if False else None
    for i in range(3):
        a = i * 2.1
        box("affiche", (math.cos(a) * 0.505, 1.2, math.sin(a) * 0.505), (0.04, 1.0, 0.6), aff[i], bev=0.004, rot=(0, -a, 0))
    cyl("coiffe", (0, 2.18, 0), 0.52, 0.12, mm, verts=18, r2=0.4, bev=0.01)
    ball("bouton", (0, 2.3, 0), (0.1, 0.1, 0.1), mm, seg=10, ring=7)
    return "rue_colonne"


MODELS = [lampadaire, banc, poubelle, borne, boite_lettres, pot_fleurs, arbre_a, arbre_b, buisson, haie, panneau_rue, bac_fleurs, massif, colonne_morris]

if __name__ == "__main__":
    for fn in MODELS:
        pl.reset()
        pl._mats.clear()
        name = fn()
        finish_and_export(name)
