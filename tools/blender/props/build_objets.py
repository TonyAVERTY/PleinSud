# Objets vus de près : mains et avant-bras du joueur, clés, sachet de weed, téléphone, carnet, plant et tente de culture.
#   blender -b --python tools/blender/props/build_objets.py
# Mains : repère du bras du jeu (avant-bras le long de Z, la main vers -Z ; l'objet tenu est en (0, 0,03, -0,3)).
# Objets tenus : origine au centre de l'objet, environ 10 cm, l'avant vers -Z.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from proplib import *
from proplib import _new_obj, _mats, _imgs


def fresh():
    reset()
    _mats.clear()
    _imgs.clear()
    random.seed(3)


def tube(a, b, r, m, verts=10, r2=None):
    va, vb = Vector(a), Vector(b)
    mid = (va + vb) / 2
    c = cyl("tube", tuple(mid), r, (vb - va).length, m, "y", verts, 0.0, r2)
    d = g(*vb) - g(*va)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    pm = g(*mid)
    for v in c.data.vertices:
        v.co = q @ (v.co - pm) + pm
    return smooth(c, 70)


def blob(name, center, radii, m, seg=12):
    # ellipsoïde (bout de doigt, articulation, bourgeon)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2 + 2, radius=1.0)
    c = g(*center)
    for v in bm.verts:
        v.co = Vector((v.co.x * radii[0], -v.co.y * radii[2], v.co.z * radii[1])) + c
    return smooth(_new_obj(name, bm, m), 80)


def finger(base, dirs, lengths, r, m):
    # doigt articulé : segments successifs (directions dans le repère du jeu), phalanges arrondies
    p = Vector(base)
    for d, L in zip(dirs, lengths):
        d = Vector(d).normalized()
        q = p + d * L
        tube(tuple(p), tuple(q), r, m, 10)
        blob("phalange", tuple(q), (r * 1.02, r * 1.02, r * 1.02), m, 10)
        p = q
        r *= 0.92
    return p


def sleeve(skin, jacket, cuff):
    # manche (ouverte côté main) et poignet
    tube((0, 0, 0.32), (0, 0, -0.13), 0.052, jacket, 16, 0.048)
    tube((0, 0, -0.12), (0, 0, -0.165), 0.05, cuff, 16)
    tube((0, 0, -0.13), (0, 0, -0.2), 0.03, skin, 12, 0.028)


def mains():
    fresh()
    skin = mat("Peau_main", color=(0.8, 0.6, 0.48), rough=0.55)
    jacket = mat("Manche_veste", tex="Fabric030", tint=(0.42, 0.52, 0.72), normal=0.8, uv=0.25)
    cuff = mat("Bord_cote", tex="Fabric036", tint=(0.2, 0.24, 0.32), normal=1.0, uv=0.12)
    nail = mat("Ongle", color=(0.92, 0.78, 0.72), rough=0.3)
    # --- main gauche : tient l'objet (paume tournée vers +X, doigts qui l'entourent) ---
    sleeve(skin, jacket, cuff)
    palm = box("paume", (-0.03, 0.02, -0.245), (0.028, 0.08, 0.085), skin, 0.012, 3)
    smooth(palm, 60)
    for k in range(4):
        y = 0.052 - k * 0.022
        tip = finger((-0.028, y, -0.285), [(0.15, 0, -1), (1, 0, -0.35), (1, 0, 0.6)], [0.035 - k * 0.002, 0.026, 0.02], 0.0095 - k * 0.0006, skin)
        blob("ongle", (tip[0] + 0.002, tip[1], tip[2] + 0.004), (0.006, 0.007, 0.004), nail, 8)
    finger((-0.02, 0.065, -0.215), [(0.6, 0.6, -0.6), (1, 0.15, -0.3)], [0.03, 0.028], 0.011, skin)
    join_by_material()
    export("main_gauche")
    # --- main droite : poing ---
    fresh()
    skin = mat("Peau_main", color=(0.8, 0.6, 0.48), rough=0.55)
    jacket = mat("Manche_veste", tex="Fabric030", tint=(0.42, 0.52, 0.72), normal=0.8, uv=0.25)
    cuff = mat("Bord_cote", tex="Fabric036", tint=(0.2, 0.24, 0.32), normal=1.0, uv=0.12)
    sleeve(skin, jacket, cuff)
    f = box("poing", (0, 0.0, -0.245), (0.085, 0.07, 0.08), skin, 0.022, 3)
    smooth(f, 60)
    for k in range(4):
        x = -0.03 + k * 0.02
        blob("jointure", (x, 0.018, -0.283), (0.011, 0.012, 0.012), skin, 10)
        tube((x, 0.018, -0.283), (x, -0.02, -0.29), 0.0095, skin, 8)
    finger((0.04, -0.01, -0.22), [(-0.2, -0.4, -1), (-1, -0.2, -0.2)], [0.03, 0.03], 0.011, skin)
    join_by_material()
    export("main_droite")


def cles():
    fresh()
    steel = mat("Acier_cle", color=(0.75, 0.76, 0.78), rough=0.3, metal=1.0)
    brass = mat("Laiton_cle", color=(0.82, 0.66, 0.3), rough=0.3, metal=1.0)
    torus("anneau", (0, 0.03, 0), 0.016, 0.0018, steel, "z", 24, 6)

    def key(m, ang, L):
        objs = []
        before = set(bpy.data.objects)
        box("tete", (0, 0.0, 0), (0.026, 0.024, 0.0025), m, 0.004)
        box("tige", (0, -0.028, 0), (0.007, L, 0.0022), m, 0.0006)
        for k in range(4):
            box("dent", (0.006, -0.03 - k * 0.008, 0), (0.005, 0.004 + (k % 2) * 0.002, 0.0022), m, 0.0)
        new = [o for o in bpy.data.objects if o not in before]
        R = Matrix.Rotation(ang, 3, "Y")
        for o in new:
            for v in o.data.vertices:
                v.co = R @ (v.co + Vector((0, 0, -0.012))) + Vector((0, 0, 0.018))
    key(brass, 0.3, 0.034)
    key(steel, -0.35, 0.04)
    box("porte_cle", (0.0, -0.012, 0.0), (0.02, 0.03, 0.004), mat("Porte_cle_cuir", color=(0.35, 0.16, 0.08), rough=0.6), 0.004, rot=(0, 0, 0.9))
    join_by_material()
    export("cles")


def sachet():
    fresh()
    plastic = mat("Sachet_zip", color=(0.92, 0.95, 0.95), rough=0.15, alpha=0.35, double=True)
    zip_m = mat("Zip_bleu", color=(0.2, 0.55, 0.85), rough=0.4)
    label = mat("Etiquette_brume", color=(0.3, 0.85, 0.8), rough=0.5)
    bud = [mat("Tete_%d" % i, color=c, rough=0.8) for i, c in enumerate([(0.35, 0.5, 0.2), (0.42, 0.55, 0.25), (0.3, 0.42, 0.18)])]
    hair = mat("Pistil", color=(0.8, 0.45, 0.15), rough=0.8)
    # sachet légèrement bombé : 7 × 9 cm
    grid_surface("sachet", 8, 10, lambda u, v: ((u - 0.5) * 0.07, (v - 0.5) * 0.09, 0.008 * math.sin(u * math.pi) * math.sin(v * math.pi)), plastic, 0.0)
    grid_surface("sachet_dos", 8, 10, lambda u, v: ((u - 0.5) * 0.07, (v - 0.5) * 0.09, -0.008 * math.sin(u * math.pi) * math.sin(v * math.pi)), plastic, 0.0)
    box("zip", (0, 0.039, 0), (0.07, 0.004, 0.004), zip_m, 0.0)
    box("etiquette", (0.0, 0.028, 0.006), (0.04, 0.012, 0.001), label, 0.0)
    for k in range(5):
        x, y = random.uniform(-0.022, 0.022), random.uniform(-0.03, 0.012)
        blob("tete", (x, y, 0.0), (0.013, 0.016, 0.006), bud[k % 3], 10)
        blob("pistil", (x + 0.004, y + 0.006, 0.0055), (0.003, 0.002, 0.001), hair, 6)
    join_by_material()
    export("sachet")


def telephone():
    fresh()
    body = mat("Coque_tel", color=(0.06, 0.07, 0.09), rough=0.35)
    screen = mat("Ecran_tel", image=os.path.join(CACHE, "2d", "ecran_telephone.png"), emit=(1, 1, 1), emit_strength=0.9, rough=0.1)
    box("telephone", (0, 0, 0), (0.072, 0.15, 0.009), body, 0.004)
    plane("ecran", (0, 0, -0.0047), 0.066, 0.142, screen, "-z", "full")
    box("camera", (0.018, 0.058, 0.0055), (0.02, 0.022, 0.002), mat("Bloc_photo", color=(0.02, 0.02, 0.02), rough=0.1), 0.003)
    join_by_material()
    export("telephone")


def carnet():
    fresh()
    cover = mat("Couverture_carnet", tex="Fabric036", tint=(0.15, 0.16, 0.2), normal=0.6, uv=0.1)
    paper = mat("Papier_carnet", color=(0.93, 0.9, 0.8), rough=0.9)
    box("couverture", (0, 0, 0.006), (0.105, 0.15, 0.003), cover, 0.004)
    box("couverture_dos", (0, 0, -0.006), (0.105, 0.15, 0.003), cover, 0.004)
    box("pages", (0.002, 0, 0), (0.1, 0.145, 0.01), paper, 0.002)
    box("elastique", (0.035, 0, 0), (0.004, 0.152, 0.016), mat("Elastique", color=(0.05, 0.05, 0.05), rough=0.5), 0.0)
    join_by_material()
    export("carnet")


# ---------- plant de cannabis et tente de culture ----------
def leaflet(base, ang, tilt, L, w, m):
    # foliole lancéolée dentelée : bande effilée dans le plan de la feuille
    bm = bmesh.new()
    n = 10
    rows = []
    d = Vector((math.cos(ang), 0.0, math.sin(ang)))
    side = Vector((-math.sin(ang), 0.0, math.cos(ang)))
    for k in range(n + 1):
        t = k / n
        c = Vector(base) + d * (L * t) + Vector((0, -tilt * t * t * L, 0))
        ww = w * math.sin(math.pi * min(1.0, t * 1.05)) * (1.0 if k % 2 == 0 else 0.7)
        rows.append((bm.verts.new(g(*(c - side * ww))), bm.verts.new(g(*(c + Vector((0, 0.003, 0))))), bm.verts.new(g(*(c + side * ww)))))
    for k in range(n):
        bm.faces.new((rows[k][0], rows[k + 1][0], rows[k + 1][1], rows[k][1]))
        bm.faces.new((rows[k][1], rows[k + 1][1], rows[k + 1][2], rows[k][2]))
    return smooth(_new_obj("foliole", bm, m), 70)


def leaf(base, yaw, size, m):
    # feuille palmée à sept folioles
    lens = [0.45, 0.68, 0.88, 1.0, 0.88, 0.68, 0.45]
    for i, f in enumerate(lens):
        a = yaw + (i - 3) * 0.42
        leaflet(base, a, 0.25, size * f, size * 0.09 * (0.8 + f * 0.3), m)


def plant():
    fresh()
    leaf_m = mat("Feuille_cannabis", color=(0.16, 0.4, 0.14), rough=0.6, double=True)
    leaf_m2 = mat("Feuille_claire", color=(0.25, 0.52, 0.2), rough=0.6, double=True)
    stem = mat("Tige", color=(0.32, 0.45, 0.18), rough=0.7)
    bud = mat("Fleur_cannabis", color=(0.5, 0.62, 0.3), rough=0.85)
    pist = mat("Pistils", color=(0.82, 0.5, 0.18), rough=0.8)
    # origine : centre du dessus de la terre du pot (y = 0)
    H = 0.85
    tube((0, 0, 0), (0.0, H, 0.0), 0.014, stem, 8, 0.007)
    for k in range(9):
        y = 0.08 + k * (H - 0.12) / 8
        for s in (0, 1, 2):
            a = k * 1.1 + s * 2.1 + random.uniform(-0.25, 0.25)
            L = 0.26 * (1.0 - k / 11)
            end = (math.cos(a) * L, y + 0.07, math.sin(a) * L)
            tube((0, y, 0), end, 0.006, stem, 6, 0.004)
            leaf(end, a, 0.2 * (1.0 - k / 13), leaf_m if (k + s) % 2 else leaf_m2)
            leaf((end[0] * 0.5, y + 0.035, end[2] * 0.5), a + 0.6, 0.13 * (1.0 - k / 13), leaf_m2)
            blob("fleur", (end[0] * 0.8, end[1] + 0.03, end[2] * 0.8), (0.022, 0.035, 0.022), bud, 10)
    blob("tete_principale", (0, H + 0.04, 0), (0.035, 0.07, 0.035), bud, 12)
    for k in range(12):
        a = k * 0.5
        tube((math.cos(a) * 0.025, H + 0.02 + k * 0.006, math.sin(a) * 0.025),
             (math.cos(a) * 0.045, H + 0.04 + k * 0.006, math.sin(a) * 0.045), 0.0015, pist, 4)
    join_by_material()
    export("plant")


def tente():
    fresh()
    outside = mat("Toile_tente", tex="Fabric030", tint=(0.12, 0.12, 0.12), normal=0.8, uv=0.5, double=True)
    mylar = mat("Mylar", color=(0.85, 0.86, 0.88), rough=0.35, metal=0.9, double=True)
    pole = mat("Montant_tente", color=(0.15, 0.15, 0.16), rough=0.4, metal=0.6)
    led = mat("Panneau_LED", color=(1, 0.5, 0.9), rough=0.4, emit=(1.0, 0.35, 0.85), emit_strength=3.0)
    potm = mat("Pot_textile", tex="Fabric061", tint=(0.25, 0.25, 0.25), normal=0.8, uv=0.3)
    soil = mat("Terreau", color=(0.12, 0.08, 0.05), rough=1.0)
    # repère : centre du pot au sol ; tente 1 × 1,8 × 1, ouverte côté -X (porte roulée en haut)
    for (cx, cz, sx, sz) in ((0, 0.5, 1.0, 0.02), (0, -0.5, 1.0, 0.02), (0.5, 0, 0.02, 1.0)):
        box("paroi", (cx, 0.9, cz), (sx, 1.8, sz), outside, 0.0)
        box("doublure", (cx - (0.012 if sx < 0.1 else 0), 0.9, cz - (0.012 if cz > 0 else -0.012) * (1 if sz < 0.1 else 0)),
            (sx if sx > 0.1 else 0.005, 1.78, sz if sz > 0.1 else 0.005), mylar, 0.0)
    box("toit", (0, 1.81, 0), (1.04, 0.02, 1.04), outside, 0.0)
    box("pan_porte", (-0.5, 0.9, 0.42), (0.02, 1.8, 0.16), outside, 0.0)
    tube((-0.5, 1.72, -0.45), (-0.5, 1.72, 0.32), 0.05, outside, 12)     # porte roulée
    for (px, pz) in ((-0.5, -0.5), (-0.5, 0.5), (0.5, -0.5), (0.5, 0.5)):
        tube((px, 0, pz), (px, 1.8, pz), 0.008, pole, 6)
    box("led", (0, 1.7, 0), (0.6, 0.03, 0.6), led, 0.004)
    box("led_boitier", (0, 1.73, 0), (0.62, 0.03, 0.62), pole, 0.004)
    for (px, pz) in ((-0.3, -0.3), (0.3, -0.3), (-0.3, 0.3), (0.3, 0.3)):
        tube((px, 1.73, pz), (0, 1.8, 0), 0.002, pole, 4)
    lathe("pot", (0, 0, 0), [(0.0, 0.0), (0.26, 0.0), (0.3, 0.42), (0.305, 0.44)], potm, 24)
    cyl("terreau", (0, 0.42, 0), 0.29, 0.02, soil, "y", 24)
    # petit ventilateur à pince sur un montant
    box("ventilo", (0.42, 1.3, -0.42), (0.04, 0.16, 0.16), pole, 0.02)
    join_by_material()
    export("tente")


if __name__ == "__main__":
    mains()
    cles()
    sachet()
    telephone()
    carnet()
    plant()
    tente()
