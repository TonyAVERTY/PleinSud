# Montpellier et lieux de fin : balcon de Yanis, ensemble de terrasse (aussi à Sainte-Anne), palmier.
#   blender -b --python tools/blender/props/build_sud.py
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from proplib import *
from proplib import _new_obj, _mats, _imgs


def fresh():
    reset()
    _mats.clear()
    _imgs.clear()
    random.seed(5)


def tube(a, b, r, m, verts=10):
    va, vb = Vector(a), Vector(b)
    mid = (va + vb) / 2
    c = cyl("tube", tuple(mid), r, (vb - va).length, m, "y", verts)
    d = g(*vb) - g(*va)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    pm = g(*mid)
    for v in c.data.vertices:
        v.co = q @ (v.co - pm) + pm
    return c


def bistro_chair(x, z, yaw, frame, seat):
    objs_before = set(bpy.data.objects)
    box("assise", (0, 0.46, 0), (0.4, 0.03, 0.4), seat, 0.01)
    for k in range(4):
        box("dossier_latte", (0, 0.62 + k * 0.08, 0.19), (0.38, 0.04, 0.015), seat, 0.006, rot=(-0.12, 0, 0))
    for (lx, lz) in ((-0.17, -0.17), (0.17, -0.17)):
        tube((lx, 0.0, lz), (lx * 1.05, 0.45, lz), 0.011, frame, 8)
    for lx in (-0.17, 0.17):
        tube((lx, 0.0, 0.2), (lx, 0.92, 0.22), 0.011, frame, 8)
    new = [o for o in bpy.data.objects if o not in objs_before]
    R = Matrix.Rotation(yaw, 3, "Z")
    for o in new:
        for v in o.data.vertices:
            v.co = R @ v.co + g(x, 0, z)


def bistro_table(x, z, top_m, frame, r=0.35):
    cyl("table_dessus", (x, 0.73, z), r, 0.025, top_m, "y", 24, 0.004)
    tube((x, 0.0, z), (x, 0.72, z), 0.02, frame)
    cyl("table_pied", (x, 0.015, z), 0.22, 0.03, frame, "y", 16)


# ---------- ensemble de terrasse : table ronde, 4 chaises, parasol ----------
def terrasse():
    fresh()
    frame = mat("Acier_terrasse", color=(0.08, 0.08, 0.09), rough=0.45, metal=0.6)
    seat = mat("Rotin_terrasse", tex="Wood049", tint=(1.25, 1.0, 0.65), normal=0.5, uv=0.3)
    top = mat("Plateau_terrasse", color=(0.86, 0.85, 0.8), rough=0.3)
    bistro_table(0, 0, top, frame)
    for k in range(4):
        a = k * math.pi / 2
        bistro_chair(math.cos(a) * 0.62, math.sin(a) * 0.62, -a - math.pi / 2, frame, seat)
    # parasol : mât, toile en pyramide (8 pans), baleines
    tube((0, 0.75, 0), (0, 2.45, 0), 0.025, mat("Mat_parasol", color=(0.85, 0.85, 0.82), rough=0.4))
    toile = mat("Toile", tex="Fabric061", tint=(0.95, 0.93, 0.88), normal=0.4, uv=0.6, double=True)
    R, Hb, Ht = 1.3, 2.15, 2.55
    bm = bmesh.new()
    top_v = bm.verts.new(g(0, Ht, 0))
    ring = [bm.verts.new(g(math.cos(i * math.pi / 4) * R, Hb, math.sin(i * math.pi / 4) * R)) for i in range(8)]
    for i in range(8):
        bm.faces.new((top_v, ring[i], ring[(i + 1) % 8]))
    # lambrequin (bande qui pend sous le bord)
    low = [bm.verts.new(g(math.cos(i * math.pi / 4) * R, Hb - 0.15, math.sin(i * math.pi / 4) * R)) for i in range(8)]
    for i in range(8):
        bm.faces.new((ring[i], low[i], low[(i + 1) % 8], ring[(i + 1) % 8]))
    o = _new_obj("toile_parasol", bm, toile)
    smooth(o, 20)
    for i in range(8):
        a = i * math.pi / 4
        tube((0, Ht - 0.02, 0), (math.cos(a) * R, Hb - 0.01, math.sin(a) * R), 0.008, frame, 6)
    join_by_material()
    export("terrasse")


# ---------- palmier ----------
def palmier():
    fresh()
    bark = mat("Ecorce_palmier", tex="Wood051", tint=(1.4, 1.15, 0.85), normal=1.0, uv=0.6)
    leaf = mat("Palme", color=(0.18, 0.38, 0.14), rough=0.6, double=True)
    leaf2 = mat("Palme_seche", color=(0.45, 0.4, 0.2), rough=0.7, double=True)
    # tronc légèrement courbe, en anneaux
    prof = []
    H = 5.2
    for k in range(27):
        t = k / 26
        r = 0.22 - 0.08 * t + (0.018 if k % 2 == 0 else 0.0)
        prof.append((r, t * H))
    trunk = lathe("tronc", (0, 0, 0), prof, bark, 14)
    for v in trunk.data.vertices:
        t = v.co.z / H
        v.co.x += 0.35 * t * t
    top = Vector((0.35, 0, H))
    # palmes : bandes arquées avec folioles en dents de scie
    for i in range(11):
        a = i * 2 * math.pi / 11 + random.uniform(-0.15, 0.15)
        droop = random.uniform(0.6, 1.1) if i % 4 else 1.5
        L = random.uniform(2.0, 2.6)
        m = leaf2 if droop > 1.4 else leaf
        bm = bmesh.new()
        n = 14
        rows = []
        for k in range(n + 1):
            t = k / n
            dist = L * t
            hgt = 0.5 * t - droop * t * t * 1.2
            c = top + Vector((math.cos(a) * dist, math.sin(a) * dist, hgt))
            w = 0.38 * math.sin(math.pi * min(1.0, t * 1.15)) * (1.0 if k % 2 == 0 else 0.55)
            side = Vector((-math.sin(a), math.cos(a), 0)) * w
            rows.append((bm.verts.new(c - side + Vector((0, 0, -0.08 * w))), bm.verts.new(c), bm.verts.new(c + side + Vector((0, 0, -0.08 * w)))))
        for k in range(n):
            bm.faces.new((rows[k][0], rows[k + 1][0], rows[k + 1][1], rows[k][1]))
            bm.faces.new((rows[k][1], rows[k + 1][1], rows[k + 1][2], rows[k][2]))
        o = _new_obj("palme", bm, m)
        smooth(o, 60)
    join_by_material()
    export("palmier")


# ---------- balcon de Yanis ----------
# Repère : centre de la dalle (monde : ox − 20, z −13) ; dalle 6 × 4 m, dessus à y = 0,2 ; la façade est derrière (−Z, z local −3).
def balcon():
    fresh()
    tiles = mat("Tomettes", tex="Tiles107", tint=(0.72, 0.36, 0.22), normal=0.6, uv=0.6)
    iron = mat("Fer_forge", color=(0.06, 0.07, 0.07), rough=0.5, metal=0.6)
    frame = mat("Acier_bistro", color=(0.12, 0.3, 0.25), rough=0.45, metal=0.5)
    box("dalle", (0, 0.1, 0), (6.0, 0.2, 4.0), tiles, 0.01)
    nez = mat("Pierre_nez", color=(0.85, 0.8, 0.7), rough=0.7)
    for (cx, cz, sx, sz) in ((0, 2.0, 6.04, 0.08), (0, -2.0, 6.04, 0.08), (3.0, 0, 0.08, 4.04), (-3.0, 0, 0.08, 4.04)):
        box("nez_dalle", (cx, 0.19, cz), (sx, 0.03, sz), nez, 0.004)
    # garde-corps en fer forgé côté place (+X) et côté plage (+Z), avec passage côté +Z
    def rail(x0, z0, x1, z1):
        L = math.hypot(x1 - x0, z1 - z0)
        tube((x0, 1.05, z0), (x1, 1.05, z1), 0.025, iron)
        tube((x0, 0.3, z0), (x1, 0.3, z1), 0.015, iron)
        n = int(L / 0.12)
        for k in range(n + 1):
            t = k / max(1, n)
            px, pz = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
            tube((px, 0.2, pz), (px, 1.05, pz), 0.009, iron, 6)
            if k % 4 == 2:
                torus("volute", (px, 0.68, pz), 0.05, 0.006, iron, "x" if abs(x1 - x0) < 0.01 else "z", 16, 5)
    rail(2.95, -2.0, 2.95, 2.0)
    rail(0.9, 1.95, 2.95, 1.95)
    # table bistro au milieu : deux verres, une carafe d'eau, un cendrier
    top = mat("Plateau_bistro", color=(0.82, 0.8, 0.74), rough=0.3)
    bm_top = bistro_table(-0.8, 0.0, top, frame, 0.3)
    glass = mat("Verre_balcon", color=(0.9, 0.95, 0.95), rough=0.03, alpha=0.3, double=True)
    for (gx, gz) in ((-0.9, -0.1), (-0.68, 0.08)):
        lathe("verre", (gx, 0.95, gz), [(0.025, 0.0), (0.03, 0.1), (0.028, 0.1), (0.022, 0.004)], glass, 14)
        cyl("citronnade", (gx, 0.99, gz), 0.026, 0.07, mat("Citronnade", color=(0.95, 0.85, 0.4), rough=0.1, alpha=0.7), "y", 12)
    lathe("carafe", (-0.75, 0.95, -0.2), [(0.05, 0.0), (0.06, 0.08), (0.045, 0.18), (0.03, 0.22), (0.032, 0.24)], glass, 16)
    # deux chaises monobloc : la première (blanche, usée) côté place, la deuxième — « la place pour toi » —
    # devant la porte-fenêtre, vert passé, avec un coussin rayé posé dessus
    c1 = import_ph("plastic_monobloc_chair_01", (-1.0, 0.2, -1.0), yaw=0.4, height=0.82, decimate=0.6, tex=256)
    c2 = import_ph("plastic_monobloc_chair_01", (-1.0, 0.2, 1.0), yaw=2.6, height=0.82, decimate=0.6, tex=256)
    green = mat("Monobloc_vert", color=(0.16, 0.38, 0.27), rough=0.5)
    for o in c2:
        o.data.materials.clear()
        o.data.materials.append(green)
        o["keep"] = False
    stripes = mat("Coussin_raye", image=os.path.join(CACHE, "2d", "coussin_raye.png"), rough=0.8)
    cush = box("coussin", (-1.0, 0.66, 1.0), (0.42, 0.06, 0.42), stripes, 0.025, 3, rot=(0, 2.6, 0))
    # jardinières : un olivier en pot, des géraniums contre le garde-corps
    import_ph("potted_plant_02", (2.5, 0.2, -1.5), yaw=1.0, height=0.9, decimate=0.2, tex=256)
    pot = mat("Terre_cuite", color=(0.7, 0.35, 0.2), rough=0.8)
    for k in range(3):
        box("jardiniere", (2.65, 0.32, -0.6 + k * 0.8), (0.25, 0.24, 0.6), pot, 0.02)
        for j in range(5):
            cyl("geranium", (2.65 + random.uniform(-0.06, 0.06), 0.5, -0.82 + k * 0.8 + j * 0.11), 0.07, 0.12,
                mat("Fleur_%d" % (j % 2), color=[(0.85, 0.12, 0.15), (0.2, 0.45, 0.18)][j % 2], rough=0.6), "y", 8, 0.03)
    # guirlande lumineuse sous la façade, de part et d'autre de la porte-fenêtre
    bulb = mat("Ampoule_guirlande", color=(1.0, 0.85, 0.55), rough=0.4, emit=(1.0, 0.75, 0.4), emit_strength=4.0)
    wire = mat("Fil_guirlande", color=(0.05, 0.05, 0.05), rough=0.6)
    pts = [(-2.9 + k * 0.4, 2.45 - 0.12 * math.sin(k / 14 * math.pi * 2) ** 2, -1.9 + 0.0 * k) for k in range(15)]
    for a_, b_ in zip(pts[:-1], pts[1:]):
        tube(a_, b_, 0.004, wire, 4)
    for p in pts[1:-1]:
        cyl("ampoule", (p[0], p[1] - 0.05, p[2]), 0.022, 0.05, bulb, "y", 8)
    join_by_material()
    export("balcon_yanis")


if __name__ == "__main__":
    terrasse()
    palmier()
    balcon()
