# Véhicules : citadine 5 portes générique (voiture du joueur, voitures garées) et fourgon de police.
#   blender -b --python tools/blender/props/build_vehicles.py [-- voiture fourgon]
# Repère local : avant vers +X du jeu, sol à y = 0. Carrosserie = loft de sections (profil, vue de dessus, rentrée du pavillon),
# coque épaisse (peau extérieure + doublure intérieure) creusée par les passages de roues.
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from proplib import *
from proplib import _new_obj, _mats, _imgs, _apply

D2 = os.path.join(CACHE, "2d")


def interp(keys, x):
    if x <= keys[0][0]:
        return keys[0][1]
    for (x0, y0), (x1, y1) in zip(keys[:-1], keys[1:]):
        if x0 <= x <= x1:
            t = (x - x0) / (x1 - x0)
            t = t * t * (3 - 2 * t)          # transitions adoucies
            return y0 + (y1 - y0) * t
    return keys[-1][1]


def lerp(a, b, t):
    return a + (b - a) * t


# ---------- matériaux communs ----------
def materials(paint_color, paint_name="Peinture"):
    M = {}
    M["paint"] = mat(paint_name, color=paint_color, rough=0.22, metal=0.45)
    M["black"] = mat("Plastique_noir_mat", color=(0.025, 0.025, 0.027), rough=0.7)
    M["trim"] = mat("Joint_noir", color=(0.01, 0.01, 0.012), rough=0.5)
    M["glass"] = mat("Vitrage", color=(0.05, 0.07, 0.08), rough=0.04, alpha=0.32, double=True)
    M["head"] = mat("Phare", color=(0.85, 0.88, 0.9), rough=0.05, metal=0.6, emit=(1.0, 0.96, 0.85), emit_strength=0.0)
    M["tail"] = mat("Feu_arriere", color=(0.55, 0.02, 0.02), rough=0.1, emit=(1.0, 0.05, 0.03), emit_strength=0.15)
    M["chrome"] = mat("Chrome_auto", color=(0.8, 0.8, 0.82), rough=0.12, metal=1.0)
    M["rubber"] = mat("Pneu", tex="Concrete034", tint=(0.12, 0.12, 0.12), rough=0.85, normal=0.3, uv=0.3)
    M["rim"] = mat("Jante", color=(0.62, 0.63, 0.65), rough=0.3, metal=0.9)
    M["disc"] = mat("Disque_frein", color=(0.35, 0.33, 0.32), rough=0.5, metal=0.8)
    M["cabin"] = mat("Habitacle", color=(0.1, 0.1, 0.11), rough=0.75)
    M["seat"] = mat("Sellerie", tex="Fabric030", tint=(0.35, 0.35, 0.38), normal=0.8, uv=0.35)
    M["carpet"] = mat("Moquette", tex="Carpet016", tint=(0.12, 0.12, 0.13), normal=0.6, uv=0.5)
    M["dash"] = mat("Planche_bord", color=(0.06, 0.06, 0.065), rough=0.6)
    M["mirror"] = mat("Miroir", color=(0.9, 0.92, 0.95), rough=0.02, metal=1.0)
    M["plate"] = mat("Plaque", image=os.path.join(D2, "plaque.png"), rough=0.4)
    M["plate2"] = mat("Plaque_2", image=os.path.join(D2, "plaque2.png"), rough=0.4)
    M["seam"] = mat("Jeu_carrosserie", color=(0.0, 0.0, 0.0), rough=0.9)
    M["orange"] = mat("Clignotant", color=(0.9, 0.45, 0.05), rough=0.1, alpha=0.9)
    return M


# ---------- carrosserie ----------
def body(spec, M):
    L = spec["L"]
    xs = []
    n = spec.get("stations", 64)
    for i in range(n + 1):
        xs.append(-L / 2 + L * i / n)
    seams = spec.get("seams", [])
    xs = [x for x in xs if all(abs(x - s) > 0.03 for s in seams)]
    for s in seams:
        xs += [s - 0.005, s + 0.005]
    xs = sorted(set(round(x, 4) for x in xs))
    # extrémités arrondies : une section supplémentaire rentrée de 3 cm de chaque côté
    ends = [(-L / 2 - 0.02, 0.88), (L / 2 + 0.02, 0.88)]

    def section(x, shrink=1.0):
        zb = interp(spec["zb"], x)
        belt = interp(spec["belt"], x)
        top = max(belt, interp(spec["top"], x))
        w = interp(spec["w"], x) * shrink
        gh = top - belt
        f = min(1.0, gh / 0.25)
        wr = lerp(w - 0.16, interp(spec["wr"], x), f) * shrink
        zc = (zb + belt) / 2
        if shrink < 1.0:
            zb = zc - (zc - zb) * 0.8
            belt = zc + (belt - zc) * 0.92
            gh *= 0.9
        crown = spec.get("crown", 0.02)
        half = [
            (0.0, zb), (w * 0.55, zb), (w - 0.10, zb + 0.005), (w - 0.03, zb + 0.05), (w, zb + 0.13),
            (w + 0.006, zb + 0.36 * (belt - zb)), (w + 0.012, zb + 0.66 * (belt - zb)), (w + 0.004, belt - 0.04), (w - 0.03, belt),
            (w - 0.05, belt + 0.012), (lerp(w - 0.05, wr, 0.55), belt + gh * 0.5), (wr, belt + gh - 0.06 * f),
            (wr - 0.06 * f - 0.01, belt + gh - 0.004), (wr * 0.5, belt + gh + crown * 0.8), (0.0, belt + gh + crown),
        ]
        return half

    M_HALF = 14

    def ring(x, shrink=1.0, inner=False):
        h = section(x, shrink)
        pts = [(y, z) for (y, z) in h] + [(-y, z) for (y, z) in reversed(h[1:-1])]
        if inner:
            zb, top = h[0][1], h[-1][1]
            zc = (zb + top) / 2
            k = spec.get("thick", 0.035)
            out = []
            for (y, z) in pts:
                w = max(0.2, max(abs(p[0]) for p in pts))
                out.append((y * (1 - k / w), zc + (z - zc) * (1 - 1.6 * k / (top - zb))))
            pts = out
        return pts

    def classify(x0, x1, j, outer=True):
        xm = (x0 + x1) / 2
        jh = j if j < M_HALF else 2 * M_HALF - 1 - j     # segment du demi-profil (0 = dessous ... 13 = sommet)
        seam = any(abs(x0 - (sx - 0.005)) < 1e-3 and abs(x1 - (sx + 0.005)) < 1e-3 for sx in seams)
        return spec["classify"](xm, jh, seam)

    bm = bmesh.new()
    mats = list(M.values())
    idx = {k: mats.index(v) for k, v in M.items()}

    def build(inner):
        stations = [ends[0]] + [(x, 1.0) for x in xs] + [ends[1]]
        rows = []
        for (x, s) in stations:
            xx = x * (1 - 0.03 / (L / 2)) if inner else x
            pts = ring(min(max(x, -L / 2), L / 2), s, inner)
            rows.append([bm.verts.new(Vector((xx, y, z))) for (y, z) in pts])
        K = len(rows[0])
        for i in range(len(rows) - 1):
            for j in range(K):
                a, b, c, d = rows[i][j], rows[i + 1][j], rows[i + 1][(j + 1) % K], rows[i][(j + 1) % K]
                f = bm.faces.new((a, d, c, b) if not inner else (a, b, c, d))
                x0, x1 = stations[i][0], stations[i + 1][0]
                cls = classify(x0, x1, j)
                if inner:
                    jh = j if j < M_HALF else 2 * M_HALF - 1 - j
                    cls = "glass" if cls == "glass" else ("carpet" if jh <= 2 else "cabin")
                f.material_index = idx[cls]
        # bouchons avant / arrière
        for r, front in ((rows[0], False), (rows[-1], True)):
            f = bm.faces.new(r if (front ^ inner) else list(reversed(r)))
            f.material_index = idx["cabin" if inner else spec["cap_front" if front else "cap_rear"]]

    build(False)
    n_outer = len(bm.faces)
    build(True)
    # orientation : la peau extérieure doit regarder vers l'extérieur (volume signé positif), la doublure vers l'intérieur
    bm.faces.ensure_lookup_table()
    vol = 0.0
    for f in list(bm.faces)[:n_outer]:
        vs = [v.co for v in f.verts]
        for k in range(1, len(vs) - 1):
            vol += vs[0].dot(vs[k].cross(vs[k + 1])) / 6.0
    if vol < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new("carrosserie")
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("carrosserie", me)
    bpy.context.scene.collection.objects.link(ob)
    for m in mats:
        me.materials.append(m)
    for p in me.polygons:
        p.use_smooth = True
    # passages de roues : cylindres soustraits (leurs faces deviennent les coquilles de roue, en plastique noir)
    for ax in spec["axles"]:
        bmc = bmesh.new()
        bmesh.ops.create_cone(bmc, cap_ends=True, segments=40, radius1=spec["arch"], radius2=spec["arch"], depth=3.0)
        for v in bmc.verts:
            v.co = Matrix.Rotation(math.pi / 2, 3, "X") @ v.co + Vector((ax, 0, spec["wheel_r"] + 0.01))
        cme = bpy.data.meshes.new("arche")
        bmc.to_mesh(cme)
        bmc.free()
        co = bpy.data.objects.new("arche", cme)
        bpy.context.scene.collection.objects.link(co)
        cme.materials.append(M["black"])
        md = ob.modifiers.new("arche", "BOOLEAN")
        md.operation = "DIFFERENCE"
        md.object = co
        md.solver = "EXACT"
        _apply(ob)
        bpy.data.objects.remove(co)
    box_uv(ob, 1.0)
    smooth(ob, 40)
    return ob


def wheel(name, x, y, side, M, r=0.31, width=0.2, rim_r=0.2):
    objs = []
    hw = width / 2
    prof = [(rim_r + 0.005, -hw + 0.02), (r - 0.03, -hw - 0.005), (r - 0.005, -hw + 0.02), (r, -hw + 0.05),
            (r, hw - 0.05), (r - 0.005, hw - 0.02), (r - 0.03, hw + 0.005), (rim_r + 0.005, hw - 0.02)]
    # pneu : profil tourné autour de l'axe du moyeu (Y Blender)
    t = lathe(name + "_pneu", (0, 0, 0), [(a, b) for (a, b) in prof], M["rubber"], 40, "y")
    for v in t.data.vertices:
        p = v.co.copy()
        v.co = Vector((p.x, p.z, p.y))   # axe de révolution sur Y Blender
        v.co = Vector((v.co.x + x, v.co.y + y, v.co.z + r - 0.004))
    objs.append(t)
    # jante : cuvette + 5 branches + moyeu ; voile côté extérieur
    o = side * (hw - 0.03)
    rim = lathe(name + "_jante", (0, 0, 0), [(rim_r * 0.35, 0.0), (rim_r * 0.4, 0.015), (rim_r * 0.92, 0.03), (rim_r, 0.025), (rim_r + 0.01, 0.0),
                                              (rim_r + 0.008, -0.12), (rim_r - 0.01, -0.13)], M["rim"], 32, "y")
    for v in rim.data.vertices:
        p = v.co.copy()
        v.co = Vector((p.x + x, side * p.z + y + o - side * 0.03, p.y + r - 0.004))
    objs.append(rim)
    for k in range(5):
        a = 2 * math.pi * k / 5
        sp = box(name + "_branche", (0, 0, 0), (0.05, rim_r * 0.75, 0.022), M["rim"], 0.008)
        for v in sp.data.vertices:
            p = Vector((v.co.x, v.co.y, v.co.z - rim_r * 0.75 / 2 - rim_r * 0.12))
            # le box() a converti en repère Blender : hauteur sur Z
            p = Matrix.Rotation(a, 3, "Y") @ p
            v.co = Vector((p.x + x, p.y + y + o, p.z + r - 0.004))
        objs.append(sp)
    hub = cyl(name + "_cache", (0, 0, 0), rim_r * 0.24, 0.03, M["chrome"], "z", 20)
    for v in hub.data.vertices:
        v.co = Vector((v.co.x + x, v.co.y + y + o + side * 0.005, v.co.z + r - 0.004))
    objs.append(hub)
    disc = cyl(name + "_disque", (0, 0, 0), rim_r * 0.8, 0.025, M["disc"], "z", 28)
    for v in disc.data.vertices:
        v.co = Vector((v.co.x + x, v.co.y + y - side * 0.03, v.co.z + r - 0.004))
    objs.append(disc)
    return objs


def place(ob, dx=0.0, dy=0.0, dz=0.0):
    for v in ob.data.vertices:
        v.co += Vector((dx, dy, dz))
    return ob


# ---------- citadine ----------
CAR = dict(
    L=4.05,
    zb=[(-2.03, 0.40), (-1.85, 0.25), (-1.6, 0.19), (1.55, 0.19), (1.85, 0.24), (2.03, 0.30)],
    belt=[(-2.03, 0.96), (-1.6, 1.0), (-0.5, 0.98), (0.75, 0.96), (0.9, 0.93), (1.6, 0.84), (1.95, 0.75), (2.03, 0.66)],
    top=[(-2.03, 0.0), (-1.99, 1.0), (-1.9, 1.16), (-1.75, 1.32), (-1.55, 1.42), (-0.7, 1.45), (-0.15, 1.42), (0.35, 1.2), (0.86, 0.96), (0.95, 0.0)],
    w=[(-2.03, 0.76), (-1.92, 0.84), (-1.6, 0.862), (1.3, 0.862), (1.7, 0.84), (1.95, 0.78), (2.03, 0.7)],
    wr=[(-2.03, 0.5), (-1.7, 0.6), (-1.4, 0.65), (0.0, 0.66), (0.6, 0.66), (0.9, 0.7)],
    seams=[0.82, -0.36, -1.42],
    axles=[1.225, -1.355],
    arch=0.37,
    wheel_r=0.31,
    track=0.74,
    crown=0.03,
    cap_front="black",
    cap_rear="paint",
)


def car_classify(x, jh, seam):
    side = 3 <= jh <= 8
    if seam and side:
        return "seam"            # jeux de portes
    if jh <= 2:
        return "black"           # dessous
    if jh == 3:
        return "black" if (x > 1.8 or x < -1.85) else "paint"       # bas des boucliers
    # optiques avant (angle avant, au-dessus du bouclier)
    if x > 1.72 and jh in (6, 7):
        return "head"
    if x > 1.88 and jh == 5:
        return "black"           # calandre basse
    if x < -1.86 and jh in (6, 7):
        return "tail"
    # segments du demi-profil : 8 = filet sous la vitre, 9-10 = vitre latérale, 11 = arrondi du pavillon, 12-13 = pavillon / pare-brise / lunette
    windshield = -0.12 < x < 0.86
    side_win = -1.4 < x < 0.8
    b_pillar = -0.43 < x < -0.3
    rear_win = -1.96 < x < -1.58
    if jh == 8:
        return "trim" if side_win else "paint"
    if jh in (9, 10):
        if b_pillar:
            return "trim"
        if side_win:
            return "glass"
        return "paint"
    if jh == 11:
        return "trim" if windshield else "paint"
    if jh >= 12:
        return "glass" if (windshield or rear_win) else "paint"
    return "paint"


CAR["classify"] = car_classify


def build_car(name, paint):
    reset()
    _mats.clear()
    _imgs.clear()
    M = materials(paint)
    ob = body(CAR, M)
    # roues
    for ax in CAR["axles"]:
        for side in (1, -1):
            wheel("roue", ax, side * CAR["track"], side, M)
    # habitacle : sièges, banquette, planche de bord, volant, console
    def seat(x, y):
        box("assise", (x, 0.5, -y), (0.5, 0.12, 0.48), M["seat"], 0.04, 3)
        b = box("dossier", (x - 0.27, 0.82, -y), (0.12, 0.6, 0.48), M["seat"], 0.04, 3, rot=(0, 0, 0.25))
        box("appui_tete", (x - 0.36, 1.2, -y), (0.09, 0.17, 0.26), M["seat"], 0.035, 3, rot=(0, 0, 0.2))
        box("glissiere", (x, 0.36, -y), (0.45, 0.1, 0.36), M["black"], 0.01)
    # (box() prend des coordonnées du jeu : Z du jeu = -Y Blender ; y Blender + = gauche)
    seat(-0.1, 0.37)
    seat(-0.1, -0.37)
    box("banquette", (-1.0, 0.5, 0.0), (0.5, 0.13, 1.3), M["seat"], 0.04, 3)
    box("banquette_dossier", (-1.3, 0.83, 0.0), (0.13, 0.6, 1.3), M["seat"], 0.04, 3, rot=(0, 0, 0.22))
    for yy in (-0.45, 0.0, 0.45):
        box("appui_tete_ar", (-1.38, 1.18, yy), (0.08, 0.14, 0.24), M["seat"], 0.03, 3, rot=(0, 0, 0.2))
    box("planche", (0.55, 0.8, 0.0), (0.4, 0.22, 1.5), M["dash"], 0.05, 3)
    box("planche_haut", (0.66, 0.9, 0.0), (0.36, 0.05, 1.46), M["dash"], 0.03, 2, rot=(0, 0, -0.25))
    box("console", (0.35, 0.5, 0.0), (0.7, 0.3, 0.22), M["dash"], 0.03, 2)
    box("ecran_central", (0.42, 0.95, 0.0), (0.03, 0.13, 0.2), M["trim"], 0.01, rot=(0, 0, 0.3))
    cyl("levier", (0.25, 0.7, 0.0), 0.012, 0.16, M["chrome"], "y", 10)
    cyl("pommeau", (0.25, 0.79, 0.0), 0.025, 0.05, M["trim"], "y", 12)
    # volant à gauche (+Y Blender = côté conducteur, Z jeu = -0,37)
    vw = torus("volant", (0, 0, 0), 0.18, 0.016, M["trim"], "x", 32, 10)
    for v in vw.data.vertices:
        v.co = Matrix.Rotation(-0.45, 3, "Y") @ v.co + Vector((0.3, 0.37, 0.92))
    hubv = cyl("volant_moyeu", (0, 0, 0), 0.06, 0.05, M["dash"], "x", 18)
    for v in hubv.data.vertices:
        v.co = Matrix.Rotation(-0.45, 3, "Y") @ v.co + Vector((0.31, 0.37, 0.92))
    for a in (0.0, 2.2, 4.1):
        sp = box("volant_branche", (0, 0, 0), (0.02, 0.15, 0.03), M["trim"], 0.006)
        for v in sp.data.vertices:
            p = Vector((v.co.x, v.co.y, v.co.z + 0.08))
            p = Matrix.Rotation(a, 3, "X") @ p
            p = Matrix.Rotation(-0.45, 3, "Y") @ p
            v.co = p + Vector((0.31, 0.37, 0.92))
    col = cyl("colonne", (0, 0, 0), 0.03, 0.3, M["dash"], "x", 12)
    for v in col.data.vertices:
        v.co = Matrix.Rotation(-0.45, 3, "Y") @ v.co + Vector((0.42, 0.37, 0.87))
    box("compteur", (0.5, 0.95, -0.37), (0.12, 0.08, 0.3), M["dash"], 0.03, rot=(0, 0, 0.4))
    # rétroviseurs extérieurs (coque peinte, miroir) et intérieur
    for side in (1, -1):
        y = side * 0.93
        box("retro_pied", (0.8, 0.99, -side * 0.89), (0.08, 0.04, 0.1), M["black"], 0.01)
        box("retro_coque", (0.76, 1.04, -y), (0.1, 0.12, 0.2), M["paint"], 0.04, 3)
        plane("retro_miroir", (0.705, 1.04, -y), 0.17, 0.09, M["mirror"], "-x", "full")
        # poignées de porte
        for hx in (0.25, -0.85):
            box("poignee", (hx, 0.9, -side * 0.872), (0.14, 0.03, 0.025), M["paint"], 0.01)
        # clignotant latéral
        box("repetiteur", (1.45, 0.78, -side * 0.858), (0.05, 0.02, 0.012), M["orange"], 0.004)
    box("retro_int", (0.25, 1.33, 0.0), (0.04, 0.06, 0.2), M["trim"], 0.01)
    # essuie-glaces, antenne
    for yy in (0.25, -0.2):
        box("essuie_glace", (0.86, 0.975, yy), (0.02, 0.012, 0.55), M["trim"], 0.003, rot=(0, 0.25, 0))
    box("antenne", (-1.45, 1.5, 0.0), (0.18, 0.05, 0.05), M["black"], 0.02, rot=(0, 0, 0.3))
    # plaques d'immatriculation (avant noire de calandre, arrière sur le hayon)
    plane("plaque_av", (2.04, 0.42, 0.0), 0.52, 0.11, M["plate"], "+x", "full")
    plane("plaque_ar", (-2.04, 0.62, 0.0), 0.52, 0.11, M["plate"], "-x", "full")
    # calandre : barrettes horizontales, logo neutre
    for k in range(3):
        box("calandre", (2.035, 0.5 + k * 0.035, 0.0), (0.012, 0.01, 0.6), M["chrome"] if k == 1 else M["trim"], 0.0)
    # pare-chocs : bandes noires de protection
    box("bande_av", (2.04, 0.33, 0.0), (0.02, 0.04, 1.2), M["black"], 0.008)
    box("bande_ar", (-2.04, 0.45, 0.0), (0.02, 0.05, 1.3), M["black"], 0.008)
    box("feu_ar_hayon", (-2.035, 0.8, 0.0), (0.01, 0.02, 0.6), M["trim"], 0.0)
    join_by_material()
    export(name)


# ---------- fourgon de police ----------
VAN = dict(
    L=5.0,
    zb=[(-2.5, 0.42), (-2.35, 0.3), (-2.1, 0.24), (1.9, 0.24), (2.3, 0.3), (2.5, 0.36)],
    belt=[(-2.5, 1.18), (-2.0, 1.2), (1.2, 1.18), (1.55, 1.12), (2.0, 1.0), (2.4, 0.88), (2.5, 0.78)],
    top=[(-2.5, 0.0), (-2.48, 2.22), (-2.3, 2.3), (1.0, 2.3), (1.3, 2.22), (2.02, 1.3), (2.12, 0.0)],
    w=[(-2.5, 0.92), (-2.4, 0.98), (2.0, 0.98), (2.35, 0.92), (2.5, 0.84)],
    wr=[(-2.5, 0.86), (-2.3, 0.92), (1.0, 0.92), (1.5, 0.88), (2.0, 0.84)],
    seams=[1.62, 0.9, -0.2, -2.46],
    axles=[1.55, -1.75],
    arch=0.4,
    wheel_r=0.34,
    track=0.84,
    crown=0.03,
    thick=0.04,
    cap_front="black",
    cap_rear="paint",
)


def van_classify(x, jh, seam):
    side = 3 <= jh <= 8
    if seam and side:
        return "seam"
    if jh <= 2:
        return "black"
    if jh == 3:
        return "black" if (x > 2.25 or x < -2.35) else "paint"
    if x > 2.18 and jh in (6, 7):
        return "head"
    if x > 2.3 and jh == 5:
        return "black"
    if x < -2.4 and jh in (6, 7, 8):
        return "tail"
    windshield = 1.3 < x < 2.08
    cab_win = 0.95 < x < 1.6
    cell_win = -2.2 < x < -0.4
    if jh == 8:
        return "trim" if cab_win else "paint"
    if jh in (9, 10):
        if cab_win:
            return "glass"
        if cell_win and jh == 10:
            return "glass"
        return "paint"
    if jh == 11:
        return "trim" if windshield else "paint"
    if jh >= 12:
        return "glass" if windshield or (x < -2.42) else "paint"
    return "paint"


VAN["classify"] = van_classify


def build_van(name):
    reset()
    _mats.clear()
    _imgs.clear()
    M = materials((0.88, 0.89, 0.92), "Peinture_blanche")
    M["blue"] = mat("Bande_bleue", color=(0.05, 0.12, 0.4), rough=0.3)
    M["police"] = mat("Inscription_police", image=os.path.join(D2, "police_flanc.png"), rough=0.3)
    M["bar_red"] = mat("Gyrophare_rouge", color=(0.9, 0.05, 0.05), rough=0.1, alpha=0.85, emit=(1, 0.05, 0.03), emit_strength=0.5)
    M["bar_blue"] = mat("Gyrophare_bleu", color=(0.05, 0.15, 0.9), rough=0.1, alpha=0.85, emit=(0.1, 0.3, 1.0), emit_strength=0.5)
    ob = body(VAN, M)
    for ax in VAN["axles"]:
        for side in (1, -1):
            wheel("roue", ax, side * VAN["track"], side, M, r=0.34, width=0.22, rim_r=0.21)
    # cabine : sièges, planche de bord, volant ; cellule arrière : banquettes latérales, grille de séparation
    for yy in (0.45, -0.45):
        box("assise", (0.75, 0.68, -yy), (0.5, 0.13, 0.5), M["seat"], 0.04, 3)
        box("dossier", (0.46, 1.02, -yy), (0.12, 0.62, 0.5), M["seat"], 0.04, 3, rot=(0, 0, 0.2))
        box("appui_tete", (0.38, 1.42, -yy), (0.09, 0.18, 0.28), M["seat"], 0.03, 3)
    box("planche", (1.6, 1.12, 0.0), (0.45, 0.24, 1.8), M["dash"], 0.05, 3)
    vw = torus("volant", (0, 0, 0), 0.19, 0.017, M["trim"], "x", 32, 10)
    for v in vw.data.vertices:
        v.co = Matrix.Rotation(-0.6, 3, "Y") @ v.co + Vector((1.32, 0.45, 1.25))
    for k in range(9):
        cyl("grille", (0.25, 1.55, -0.85 + k * 0.21), 0.008, 1.5, M["chrome"], "y", 6)
    box("grille_cadre", (0.25, 2.25, 0.0), (0.04, 0.04, 1.85), M["chrome"], 0.0)
    for yy in (0.72, -0.72):
        box("banquette_cellule", (-1.2, 0.62, -yy), (2.0, 0.1, 0.36), M["seat"], 0.03)
        box("banquette_pied", (-1.2, 0.45, -yy), (1.9, 0.3, 0.3), M["dash"], 0.01)
    # bandeau bleu et inscription sur les flancs, hayon
    for side in (1, -1):
        box("bande", (0.0, 0.92, -side * 0.99), (4.4, 0.22, 0.012), M["blue"], 0.0)
        plane("police_flanc", (-0.7, 1.55, -side * 0.995), 1.6, 0.36, M["police"], "-z" if side > 0 else "+z", "full")
        box("retro_pied", (1.75, 1.3, -side * 1.0), (0.06, 0.05, 0.12), M["black"], 0.01)
        box("retro_coque", (1.72, 1.32, -side * 1.12), (0.1, 0.32, 0.18), M["black"], 0.03)
        plane("retro_miroir", (1.665, 1.32, -side * 1.12), 0.15, 0.28, M["mirror"], "-x", "full")
        box("poignee", (1.25, 1.1, -side * 0.99), (0.16, 0.035, 0.03), M["black"], 0.01)
        box("rail_porte", (-0.3, 1.95, -side * 0.985), (1.4, 0.03, 0.03), M["black"], 0.005)
    box("bande_ar", (-2.51, 0.92, 0.0), (0.012, 0.2, 1.6), M["blue"], 0.0)
    plane("plaque_av", (2.52, 0.48, 0.0), 0.52, 0.11, M["plate2"], "+x", "full")
    plane("plaque_ar", (-2.52, 0.62, 0.0), 0.52, 0.11, M["plate2"], "-x", "full")
    # rampe de gyrophares : socle noir, deux blocs (rouge/bleu animés par le jeu : nœuds séparés)
    box("rampe_socle", (0.6, 2.36, 0.0), (0.32, 0.08, 1.3), M["black"], 0.02)
    red = box("Gyro_rouge", (0.6, 2.46, 0.35), (0.28, 0.13, 0.5), M["bar_red"], 0.03)
    blue = box("Gyro_bleu", (0.6, 2.46, -0.35), (0.28, 0.13, 0.5), M["bar_blue"], 0.03)
    red["keep"] = True
    blue["keep"] = True
    join_by_material()
    export(name)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["voiture", "fourgon"]
    if "voiture" in args:
        build_car("voiture", (0.05, 0.17, 0.42))
    if "fourgon" in args:
        build_van("fourgon")
