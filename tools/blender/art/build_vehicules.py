# Véhicules cartoon : voiture (berline arrondie), citadine, fourgon de police. Origine = au sol au centre, avant vers +X (comme les anciens modèles).
# Matériaux nommés comme les anciens (Peinture, Peinture_blanche, Pneu, Jante, Phare, Feu_arriere, Vitrage → Verre, Gyro_rouge/Gyro_bleu)
# pour que repaint / gyrophares du jeu fonctionnent. Lancer : python3 tools/blender/art/build_vehicules.py
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from artlib import *


def common(m, L, W, wheel_r, wheel_x, track, ride=0.0):
    """Roues (pneu épais, jante claire, moyeu), pare-chocs, plaques."""
    for sx in (-wheel_x, wheel_x):
        for sz in (-track, track):
            cyl("pneu", (sx, wheel_r, sz), wheel_r, 0.26, m["pneu"], axis="z", verts=20, bev=0.03)
            cyl("jante", (sx, wheel_r, sz + (0.135 if sz > 0 else -0.135)), wheel_r * 0.6, 0.03, m["jante"], axis="z", verts=16)
            cyl("moyeu", (sx, wheel_r, sz + (0.16 if sz > 0 else -0.16)), wheel_r * 0.2, 0.03, m["metal"], axis="z", verts=10)


def mats(paint="Peinture", paint_color="#D8433A"):
    return dict(
        paint=M(paint, C(paint_color), rough=0.35, metal=0.1), pneu=M("Pneu", C("#25262C"), rough=0.9), jante=M("Jante", C("#D5DAE0"), rough=0.4, metal=0.3),
        metal=M("Chrome_auto", C("#8D96A3"), rough=0.35, metal=0.4), noir=M("Plastique_noir_mat", C("#2B2C33"), rough=0.8), verre=M("Verre.vitrage"),
        phare=M("Phare", C("#FFF2C8"), emit=C("#FFE9A8"), strength=1.6), feu=M("Feu_arriere", C("#E5382F"), emit=C("#FF4A38"), strength=1.4),
        inter=M("Habitacle", C("#3A4258"), rough=0.9), plaque=M("Plaque", C("#F4F1E6"), rough=0.6), clig=M("Clignotant", C("#F5A33B"), emit=C("#FFB04A"), strength=0.5))


def voiture(name="veh_voiture", L=4.05, W=1.82, cab_len=1.85, cab_h=0.62, body_h=0.62):
    m = mats()
    # caisse basse arrondie, capot et coffre légèrement bombés
    box("caisse", (0, 0.36 + body_h * 0.5, 0), (L, body_h, W), m["paint"], bev=0.24, seg=4)
    box("capot", (L * 0.28, 0.36 + body_h + 0.02, 0), (L * 0.42, 0.1, W - 0.12), m["paint"], bev=0.05, seg=2)
    box("coffre", (-L * 0.36, 0.36 + body_h + 0.02, 0), (L * 0.26, 0.1, W - 0.12), m["paint"], bev=0.05, seg=2)
    # habitacle : vitrage (bloc transparent) + toit et montants peints
    cx = -L * 0.07
    cy = 0.36 + body_h + cab_h * 0.5
    box("habitacle", (cx, cy, 0), (cab_len - 0.1, cab_h - 0.1, W - 0.3), m["inter"], bev=0.05, seg=2)
    box("vitres", (cx, cy, 0), (cab_len, cab_h - 0.05, W - 0.22), m["verre"], bev=0.1, seg=3)
    box("toit", (cx - 0.02, cy + cab_h * 0.5 + 0.03, 0), (cab_len + 0.05, 0.12, W - 0.2), m["paint"], bev=0.055, seg=3)
    for sx in (-1, 1):
        for sz in (-1, 1):
            box("montant", (cx + sx * (cab_len * 0.5 - 0.02), cy, sz * (W * 0.5 - 0.1)), (0.08, cab_h - 0.04, 0.07), m["paint"], bev=0.015)
    # pare-chocs, calandre, phares, feux, plaques
    box("pare_chocs_av", (L * 0.5, 0.52, 0), (0.14, 0.2, W - 0.05), m["noir"], bev=0.05, seg=2)
    box("pare_chocs_ar", (-L * 0.5, 0.52, 0), (0.14, 0.2, W - 0.05), m["noir"], bev=0.05, seg=2)
    box("calandre", (L * 0.5 + 0.005, 0.82, 0), (0.05, 0.16, 0.7), m["noir"], bev=0.02)
    for sz in (-1, 1):
        ball("phare", (L * 0.5 - 0.02, 0.92, sz * 0.62), (0.07, 0.1, 0.19), m["phare"], seg=10, ring=7)
        box("feu", (-L * 0.5 + 0.01, 0.92, sz * 0.7), (0.06, 0.16, 0.3), m["feu"], bev=0.025)
        ball("clignotant", (L * 0.5 - 0.06, 0.74, sz * 0.8), (0.05, 0.05, 0.1), m["clig"], seg=8, ring=6)
        box("retro", (cx + cab_len * 0.5 + 0.05, 0.36 + body_h + 0.1, sz * (W * 0.5 + 0.05)), (0.14, 0.09, 0.1), m["paint"], bev=0.03)
    box("plaque_av", (L * 0.5 + 0.075, 0.56, 0), (0.02, 0.12, 0.42), m["plaque"], bev=0.0)
    box("plaque_ar", (-L * 0.5 - 0.075, 0.56, 0), (0.02, 0.12, 0.42), m["plaque"], bev=0.0)
    # bas de caisse et passages de roue sombres
    box("seuil", (0, 0.42, 0), (L - 0.5, 0.08, W + 0.02), m["noir"], bev=0.02)
    common(m, L, W, 0.38, L * 0.31, W * 0.5 - 0.05)
    return name


def citadine():
    return voiture("veh_citadine", L=3.5, W=1.72, cab_len=1.8, cab_h=0.72, body_h=0.58)


def fourgon():
    m = mats("Peinture_blanche", "#CDD3DC")
    bleu = M("Bande_bleue", C("#2D4170"), rough=0.5)
    gr = M("Gyro_rouge", C("#E5382F"), emit=C("#FF4A38"), strength=0.6)
    gb = M("Gyro_bleu", C("#3B6BE0"), emit=C("#4A7BFF"), strength=0.6)
    L, W = 5.0, 2.0
    # caisse haute + cabine avancée
    box("caisse", (-0.3, 1.35, 0), (L - 1.3, 1.5, W), m["paint"], bev=0.28, seg=4)
    box("cabine", (L * 0.5 - 0.7, 0.98, 0), (1.5, 0.82, W), m["paint"], bev=0.24, seg=4)
    box("habitacle", (L * 0.5 - 0.6, 1.62, 0), (1.05, 0.52, W - 0.3), m["inter"], bev=0.05, seg=2)
    box("pare_brise", (L * 0.5 - 0.6, 1.62, 0), (1.15, 0.62, W - 0.2), m["verre"], bev=0.1, seg=3)
    box("toit_cabine", (L * 0.5 - 0.65, 1.96, 0), (1.25, 0.1, W - 0.14), m["paint"], bev=0.05, seg=2)
    box("soubassement", (0, 0.5, 0), (L, 0.3, W - 0.06), m["noir"], bev=0.08, seg=2)
    # bandes bleues et marquage
    box("bande_haut", (-0.3, 1.55, 0), (L - 1.32, 0.2, W + 0.02), bleu, bev=0.01)
    box("bande_bas", (-0.3, 0.98, 0), (L - 1.32, 0.12, W + 0.02), bleu, bev=0.01)
    for sz in (-1, 1):
        box("inscription", (-0.5, 1.28, sz * (W * 0.5 + 0.015)), (2.0, 0.3, 0.01), M("Inscription_police", C("#2D4170")), bev=0.0)
    # gyrophares
    for dz, mt, nm in ((-0.45, gb, "gyro_b"), (0.45, gr, "gyro_r")):
        box(nm, (0.4, 2.25, dz), (0.3, 0.14, 0.36), mt, bev=0.04, seg=2)
    box("rampe", (0.4, 2.14, 0), (0.45, 0.06, 1.3), m["noir"], bev=0.02)
    # feux, phares, pare-chocs, plaques, rétros
    for sz in (-1, 1):
        ball("phare", (L * 0.5 - 0.02, 0.88, sz * 0.7), (0.07, 0.12, 0.2), m["phare"], seg=10, ring=7)
        box("feu", (-L * 0.5 + 0.03, 1.0, sz * 0.8), (0.06, 0.4, 0.2), m["feu"], bev=0.025)
        box("retro", (L * 0.5 - 1.2, 1.5, sz * (W * 0.5 + 0.12)), (0.12, 0.28, 0.16), m["noir"], bev=0.03)
    box("pare_chocs_av", (L * 0.5, 0.52, 0), (0.16, 0.22, W - 0.05), m["noir"], bev=0.05, seg=2)
    box("pare_chocs_ar", (-L * 0.5, 0.52, 0), (0.16, 0.22, W - 0.05), m["noir"], bev=0.05, seg=2)
    box("plaque_av", (L * 0.5 + 0.09, 0.62, 0), (0.02, 0.12, 0.44), m["plaque"], bev=0.0)
    box("plaque_ar", (-L * 0.5 - 0.09, 0.66, 0), (0.02, 0.12, 0.44), m["plaque"], bev=0.0)
    common(m, L, W, 0.42, 1.6, W * 0.5 - 0.06)
    return "veh_fourgon"


MODELS = [voiture, citadine, fourgon]

if __name__ == "__main__":
    for fn in MODELS:
        pl.reset()
        pl._mats.clear()
        name = fn()
        finish_and_export(name)
