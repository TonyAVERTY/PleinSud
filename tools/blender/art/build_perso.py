# Personnages cartoon de Plein Sud : corps stylisé (grosse tête, mains en moufle, visage, cheveux, vêtements) construit sur le
# squelette EXISTANT du jeu (celui de assets/characters/crowd_0.glb) : les 74 animations, les regards (NpcLook) et les gestes
# (NpcMotion) fonctionnent donc sans changement. Repère Blender : Z haut, le personnage regarde vers -Y.
# Lancer : python3 tools/blender/art/build_perso.py [nom ...]   (sans argument : tous les personnages de PERSOS)
import bpy, bmesh, math, os, sys, random
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
SRC = os.path.join(ROOT, "assets", "characters", "crowd_0.glb")
OUT = os.path.join(ROOT, "assets", "art")
os.makedirs(OUT, exist_ok=True)


def C(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


SKIN = {"1": "#F6D3B3", "2": "#E9B88F", "3": "#C98F63", "4": "#9A6540", "5": "#6E4730"}
HAIR = {"noir": "#26211F", "chatain": "#6A4128", "blond": "#D9B35F", "roux": "#B5502B", "gris": "#B9BAC0", "bleu": "#2F5FA5", "rose": "#E27BA6"}

_mats = {}
Q = 1.0          # finesse du maillage (rendu des personnages de foule plus léger : 0,55 ; nommés : 0,72)


def mat(name, color, rough=0.85):
    if name in _mats and _mats[name].name in bpy.data.materials:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color[:3], 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = 0.0
    m.use_backface_culling = False
    _mats[name] = m
    return m


# ------------------------------------------------------------------ géométrie
def _obj(name, bm, material):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(material)
    for p in me.polygons:
        p.use_smooth = True
    return ob


def ell(name, c, r, material, seg=16, ring=10, rot=None):
    seg, ring = max(6, int(seg * Q)), max(4, int(ring * Q))
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=ring, radius=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2]))
    if rot is not None:
        m = Euler(rot, "XYZ").to_matrix()
        for v in bm.verts:
            v.co = m @ v.co
    for v in bm.verts:
        v.co += Vector(c)
    return _obj(name, bm, material)


def capsule(name, a, b, ra, rb, material, seg=12, caps=3, squash=1.0):
    seg, caps = max(6, int(seg * Q)), max(1, int(round(caps * max(Q, 0.67))))
    """Tube arrondi aux deux bouts, de rayon ra (en a) à rb (en b). squash : aplatit selon l'axe avant-arrière."""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    axis = d.normalized()
    q = Vector((0, 0, 1)).rotation_difference(axis)
    bm = bmesh.new()
    prof = []
    for i in range(caps, 0, -1):
        t = (i / caps) * math.pi / 2
        prof.append((-ra * math.sin(t), ra * math.cos(t)))
    n_mid = 4
    for i in range(n_mid + 1):
        u = i / n_mid
        prof.append((L * u, ra + (rb - ra) * u))
    for i in range(1, caps + 1):
        t = (i / caps) * math.pi / 2
        prof.append((L + rb * math.sin(t), rb * math.cos(t)))
    first = bm.verts.new(Vector((0, 0, prof[0][0])))
    rows = []
    for (z, r) in prof[1:-1]:
        row = []
        for k in range(seg):
            ang = 2 * math.pi * k / seg
            row.append(bm.verts.new(Vector((math.cos(ang) * r, math.sin(ang) * r * squash, z))))
        rows.append(row)
    last = bm.verts.new(Vector((0, 0, prof[-1][0])))
    for k in range(seg):
        bm.faces.new((first, rows[0][(k + 1) % seg], rows[0][k]))
        bm.faces.new((last, rows[-1][k], rows[-1][(k + 1) % seg]))
    for i in range(len(rows) - 1):
        for k in range(seg):
            bm.faces.new((rows[i][k], rows[i][(k + 1) % seg], rows[i + 1][(k + 1) % seg], rows[i + 1][k]))
    for v in bm.verts:
        v.co = q @ v.co + a
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj(name, bm, material)


def rbox(name, c, size, material, bevel=0.02, rot=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    if rot is not None:
        m = Euler(rot, "XYZ").to_matrix()
        for v in bm.verts:
            v.co = m @ v.co
    for v in bm.verts:
        v.co += Vector(c)
    ob = _obj(name, bm, material)
    md = ob.modifiers.new("b", "BEVEL")
    md.width = min(bevel, min(size) * 0.45)
    md.segments = 3
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier=md.name)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


# ------------------------------------------------------------------ squelette et poids
class Rig:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=SRC)
        self.arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
        for o in list(bpy.data.objects):
            if o.type == "MESH":
                bpy.data.objects.remove(o, do_unlink=True)
        for m in list(bpy.data.materials):
            bpy.data.materials.remove(m)
        _mats.clear()
        self.b = {bn.name: (bn.head_local.copy(), bn.tail_local.copy()) for bn in self.arm.data.bones}
        self.parts = []
        self.head_parts = []
        self.hc = Vector((0, 0, 0))

    def head(self, n):
        return self.b[n][0]

    def tail(self, n):
        return self.b[n][1]

    def seg_dist(self, p, bone):
        a, t = self.b[bone]
        d = t - a
        L2 = max(d.dot(d), 1e-9)
        u = max(0.0, min(1.0, (p - a).dot(d) / L2))
        return (p - (a + d * u)).length

    def rigid(self, ob, bone):
        if bone == "head":
            self.head_parts.append(ob)
        vg = ob.vertex_groups.new(name=bone)
        vg.add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")
        self.parts.append(ob)

    def soft(self, ob, bones, power=3.0, keep=2):
        groups = {b: ob.vertex_groups.new(name=b) for b in bones}
        for v in ob.data.vertices:
            p = v.co
            ds = sorted(((self.seg_dist(p, b), b) for b in bones))[:keep]
            ws = [1.0 / (d + 0.012) ** power for d, _ in ds]
            s = sum(ws)
            for (d, b), w in zip(ds, ws):
                groups[b].add([v.index], w / s, "REPLACE")
        self.parts.append(ob)

    def grow_head(self, k):
        """Agrandit tout ce qui est fixé à la tête autour du centre de la tête (grosse tête cartoon)."""
        if abs(k - 1.0) < 1e-3:
            return
        for o in self.head_parts:
            for v in o.data.vertices:
                v.co = self.hc + (v.co - self.hc) * k

    def finish(self, name, head_scale=1.0):
        self.grow_head(head_scale)
        for o in self.parts:
            o.parent = self.arm
            md = o.modifiers.new("Armature", "ARMATURE")
            md.object = self.arm
        # un seul maillage : moins d'appels de rendu (les matériaux restent séparés)
        bpy.ops.object.select_all(action="DESELECT")
        for o in self.parts:
            o.select_set(True)
        bpy.context.view_layer.objects.active = self.parts[0]
        bpy.ops.object.join()
        body = bpy.context.view_layer.objects.active
        body.name = "Corps"
        # export
        path = os.path.join(OUT, name + ".glb")
        bpy.ops.object.select_all(action="DESELECT")
        self.arm.select_set(True)
        body.select_set(True)
        bpy.context.view_layer.objects.active = self.arm
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=False,
                                  export_animations=True, export_animation_mode="NLA_TRACKS", export_yup=True,
                                  export_image_format="AUTO", export_materials="EXPORT", export_skins=True,
                                  export_cameras=False, export_lights=False, export_force_sampling=True)
        tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
        print("EXPORT %s : %d triangles, %d matériaux, %.2f Mo" % (name, tris, len(body.data.materials), os.path.getsize(path) / 1e6))
        return body


# ------------------------------------------------------------------ personnage
def build(name, spec):
    global Q
    Q = float(spec.get("q", 0.72))
    rig = Rig()
    P = rig
    s = dict(skin="2", hair="court", hair_color="chatain", top="#D77A52", top_style="tshirt", bottom="#2D4170", bottom_style="long", shoe="#F6F2EA",
             width=1.0, belly=0.0, head=1.3, eyes="#3A2A20", brows=True, beard=None, glasses=None, scarf=None, hat=None, cheeks=False, lips="#C46A62")
    s.update(spec)
    skin = mat("Peau", C(SKIN[s["skin"]]), 0.8)
    skin2 = mat("Peau.ombre", tuple(c * 0.8 for c in C(SKIN[s["skin"]])), 0.8)
    hairm = mat("Cheveux", C(HAIR.get(s["hair_color"], s["hair_color"])), 0.7)
    top = mat("Haut", C(s["top"]), 0.9)
    top2 = mat("Haut.col", tuple(min(1, c * 1.15 + 0.05) for c in C(s["top"])), 0.9)
    bottom = mat("Bas", C(s["bottom"]), 0.9)
    shoe = mat("Chaussure", C(s["shoe"]), 0.7)
    sole = mat("Semelle", C("#EDE7DA"), 0.8)
    white = mat("OeilBlanc", C("#FBFAF7"), 0.4)
    iris = mat("Iris", C(s["eyes"]), 0.4)
    pupil = mat("Pupille", C("#15121A"), 0.3)
    lips = mat("Levres", C(s["lips"]), 0.6)
    w = s["width"]
    bl = s["belly"]
    hs_final = s["head"]
    hs = 1.0
    H = P.head
    # ---- tête : grosse, légèrement allongée, menton arrondi
    hc = Vector((0.0, -0.06, 1.655))
    P.hc = hc
    head = ell("Tete", hc, (0.158 * hs, 0.166 * hs, 0.178 * hs), skin, seg=24, ring=16)
    jaw = ell("Machoire", hc + Vector((0, -0.012, -0.07 * hs)), (0.14 * hs, 0.14 * hs, 0.12 * hs), skin, seg=18, ring=10)
    P.rigid(head, "head")
    P.rigid(jaw, "head")
    ear_l = ell("OreilleG", hc + Vector((0.158 * hs, 0.01, -0.01)), (0.02, 0.034, 0.05), skin2, seg=10, ring=7)
    ear_r = ell("OreilleD", hc + Vector((-0.158 * hs, 0.01, -0.01)), (0.02, 0.034, 0.05), skin2, seg=10, ring=7)
    nose = ell("Nez", hc + Vector((0, -0.165 * hs, -0.03)), (0.026, 0.03, 0.03), skin, seg=10, ring=7)
    for o in (ear_l, ear_r, nose):
        P.rigid(o, "head")
    # ---- visage : yeux (blanc, iris, pupille, reflet), sourcils, bouche
    for sx in (1, -1):
        ec = hc + Vector((sx * 0.062 * hs, -0.148 * hs, 0.022))
        e1 = ell("Oeil", ec, (0.036, 0.022, 0.042), white, seg=14, ring=9)
        e2 = ell("Iris", ec + Vector((0, -0.016, -0.002)), (0.024, 0.014, 0.03), iris, seg=12, ring=8)
        e3 = ell("Pupille", ec + Vector((0, -0.024, -0.002)), (0.013, 0.008, 0.017), pupil, seg=10, ring=7)
        e4 = ell("Reflet", ec + Vector((-sx * 0.01, -0.03, 0.012)), (0.006, 0.004, 0.007), white, seg=6, ring=5)
        for o in (e1, e2, e3, e4):
            P.rigid(o, "head")
        if s["brows"]:
            b = capsule("Sourcil", ec + Vector((sx * 0.032, -0.012, 0.062)), ec + Vector((-sx * 0.03, -0.012, 0.074)), 0.011, 0.009, hairm, seg=8, caps=2)
            P.rigid(b, "head")
    mouth = ell("Bouche", hc + Vector((0.0, -0.157, -0.088)), (0.036, 0.012, 0.014), mat("Bouche", C("#7A2A33"), 0.5), seg=12, ring=7)
    smile = ell("Levre", hc + Vector((0.0, -0.163, -0.082)), (0.04, 0.008, 0.008), lips, seg=10, ring=6)
    for o in (mouth, smile):
        P.rigid(o, "head")
    if s["cheeks"]:
        for sx in (1, -1):
            ch = ell("Joue", hc + Vector((sx * 0.1, -0.13, -0.05)), (0.03, 0.012, 0.022), mat("Joue", (1.0, 0.55, 0.5)), seg=8, ring=6)
            P.rigid(ch, "head")
    # ---- cou
    neck = capsule("Cou", (0, -0.02, 1.40), (0, -0.045, 1.56), 0.075, 0.07, skin, seg=12, caps=2)
    P.rigid(neck, "neck_01")
    # ---- cheveux
    hair = s["hair"]
    if hair != "chauve":
        hp = hc + Vector((0, 0.008, 0.012))
        base_r = (0.172 * hs, 0.178 * hs, 0.19 * hs)
        shell = ell("Cheveux", hp, base_r, hairm, seg=24, ring=16)
        # on retire le visage et la nuque : il reste calotte et arrière
        bm = bmesh.new()
        bm.from_mesh(shell.data)
        cut = []
        for v in bm.verts:
            front = v.co.y < hp.y - 0.025
            if (front and v.co.z < hp.z + 0.075 * hs) or v.co.z < hp.z - 0.075:
                cut.append(v)
        bmesh.ops.delete(bm, geom=cut, context="VERTS")
        bm.to_mesh(shell.data)
        bm.free()
        md = shell.modifiers.new("e", "SOLIDIFY")
        md.thickness = 0.012
        bpy.context.view_layer.objects.active = shell
        bpy.ops.object.modifier_apply(modifier=md.name)
        P.rigid(shell, "head")
        extras = []
        if hair == "court":
            extras.append(ell("Meche", hp + Vector((0.03, -0.14, 0.085)), (0.1, 0.045, 0.045), hairm, seg=12, ring=8, rot=(0.2, 0, -0.25)))
        elif hair == "long":
            extras.append(ell("Longueur", hp + Vector((0, 0.07, -0.16)), (0.15, 0.09, 0.28), hairm, seg=16, ring=10))
            for sx in (1, -1):
                extras.append(ell("Meche", hp + Vector((sx * 0.145, -0.02, -0.1)), (0.035, 0.05, 0.16), hairm, seg=10, ring=7))
            extras.append(ell("Frange", hp + Vector((0.0, -0.15, 0.09)), (0.14, 0.04, 0.05), hairm, seg=12, ring=8))
        elif hair == "chignon":
            extras.append(ell("Chignon", hp + Vector((0, 0.07, 0.19)), (0.075, 0.075, 0.075), hairm, seg=14, ring=9))
            extras.append(ell("Frange", hp + Vector((0.0, -0.15, 0.09)), (0.13, 0.04, 0.05), hairm, seg=12, ring=8))
        elif hair == "boucles":
            random.seed(5)
            for i in range(22):
                a = random.uniform(0, 6.28)
                el = random.uniform(0.1, 1.25)
                r = 0.19 * hs
                p = hp + Vector((math.cos(a) * math.cos(el) * r, math.sin(a) * math.cos(el) * r, math.sin(el) * r * 1.05))
                if p.y < hp.y - 0.06 and p.z < hp.z + 0.12:
                    continue
                extras.append(ell("Boucle", p, (0.052, 0.052, 0.052), hairm, seg=8, ring=6))
        elif hair == "pique":
            for i in range(9):
                a = -0.8 + i * 0.2
                extras.append(ell("Pic", hp + Vector((math.sin(a) * 0.1, -0.02 + math.cos(a) * 0.02, 0.19)), (0.03, 0.03, 0.06), hairm, seg=8, ring=6, rot=(0, a * 0.9, 0)))
        for o in extras:
            P.rigid(o, "head")
    # ---- chapeaux
    if s["hat"] == "bonnet":
        hm = mat("Chapeau", C(s.get("hat_color", "#2D4170")), 0.95)
        h1 = ell("Bonnet", hc + Vector((0, 0.01, 0.04)), (0.18 * hs, 0.185 * hs, 0.16 * hs), hm, seg=20, ring=12)
        bm = bmesh.new(); bm.from_mesh(h1.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < hc.z + 0.03], context="VERTS"); bm.to_mesh(h1.data); bm.free()
        h2 = ell("Pompon", hc + Vector((0, 0.01, 0.215)), (0.04, 0.04, 0.04), hm, seg=10, ring=7)
        h3 = capsule("Revers", hc + Vector((0.17, 0.0, 0.032)), hc + Vector((-0.17, 0.0, 0.032)), 0.04, 0.04, hm, seg=10, caps=2)
        for o in (h1, h2, h3):
            P.rigid(o, "head")
    elif s["hat"] == "casquette":
        hm = mat("Chapeau", C(s.get("hat_color", "#B5352F")), 0.9)
        h1 = ell("Calotte", hc + Vector((0, 0.005, 0.045)), (0.175 * hs, 0.182 * hs, 0.15 * hs), hm, seg=20, ring=12)
        bm = bmesh.new(); bm.from_mesh(h1.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < hc.z + 0.05], context="VERTS"); bm.to_mesh(h1.data); bm.free()
        visor = ell("Visiere", hc + Vector((0, -0.19 * hs, 0.052)), (0.1, 0.09, 0.012), hm, seg=14, ring=6)
        for o in (h1, visor):
            P.rigid(o, "head")
    # ---- barbe, lunettes
    if s["beard"]:
        bc = mat("Barbe", C(HAIR.get(s["beard"], s["beard"])), 0.8)
        bd = ell("Barbe", hc + Vector((0, -0.045, -0.085)), (0.142 * hs, 0.125 * hs, 0.085), bc, seg=18, ring=10)
        bm = bmesh.new(); bm.from_mesh(bd.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z > hc.z - 0.045 or (v.co.y < hc.y - 0.1 and abs(v.co.x) < 0.04 and v.co.z > hc.z - 0.1)], context="VERTS")
        bm.to_mesh(bd.data); bm.free()
        P.rigid(bd, "head")
    if s["glasses"]:
        gm = mat("Lunettes", C(s["glasses"]), 0.4)
        for sx in (1, -1):
            c = hc + Vector((sx * 0.062 * hs, -0.17 * hs, 0.02))
            seg = 16
            pts = [c + Vector((math.cos(2 * math.pi * k / seg) * 0.05, 0.0, math.sin(2 * math.pi * k / seg) * 0.046)) for k in range(seg)]
            for k in range(seg):
                o = capsule("Monture", pts[k], pts[(k + 1) % seg], 0.005, 0.005, gm, seg=6, caps=1)
                P.rigid(o, "head")
        br = capsule("Pont", hc + Vector((0.012, -0.172 * hs, 0.026)), hc + Vector((-0.012, -0.172 * hs, 0.026)), 0.005, 0.005, gm, seg=6, caps=1)
        P.rigid(br, "head")
        for sx in (1, -1):
            br2 = capsule("Branche", hc + Vector((sx * 0.112 * hs, -0.17 * hs, 0.026)), hc + Vector((sx * 0.158 * hs, -0.06, 0.03)), 0.004, 0.004, gm, seg=6, caps=1)
            P.rigid(br2, "head")
    # ---- torse : bassin, taille, poitrine (haut) ; ventre éventuel
    hip = ell("Bassin", (0, 0.02, 0.9), (0.225 * w, 0.155 * w + 0.03 * bl, 0.12), bottom, seg=18, ring=10)
    waist = ell("Taille", (0, 0.025, 1.02), (0.222 * w + 0.02 * bl, 0.155 * w + 0.05 * bl, 0.175), top, seg=18, ring=10)
    chest = ell("Poitrine", (0, 0.03, 1.23), (0.255 * w, 0.17 * w, 0.215), top, seg=22, ring=12)
    for o in (hip, waist, chest):
        P.soft(o, ["pelvis", "spine_01", "spine_02", "spine_03"], power=2.0)
    for sx, sfx in ((1, "l"), (-1, "r")):
        sh = ell("Epaule", (sx * 0.215, -0.02, 1.32), (0.105, 0.105, 0.105), top, seg=12, ring=8)
        P.soft(sh, ["spine_03", "clavicle_" + sfx, "upperarm_" + sfx], power=2.0)
    col = ell("Col", (0, -0.02, 1.43), (0.1, 0.09, 0.045), top2, seg=14, ring=8)
    P.soft(col, ["spine_03", "neck_01"], power=2.0)
    # ---- bras : manches, avant-bras, mains en moufle
    for sx, sfx in ((1, "l"), (-1, "r")):
        up_a, up_b = P.head("upperarm_" + sfx), P.tail("upperarm_" + sfx)
        lo_a, lo_b = P.head("lowerarm_" + sfx), P.tail("lowerarm_" + sfx)
        long_sleeve = s["top_style"] in ("pull", "veste", "manches")
        m_up = capsule("Manche", up_a, up_b, 0.09, 0.08, top, seg=12, caps=2)
        P.soft(m_up, ["clavicle_" + sfx, "upperarm_" + sfx, "lowerarm_" + sfx], power=2.5)
        fore = capsule("AvantBras", lo_a, lo_b + (lo_b - lo_a) * 0.15, 0.078 if long_sleeve else 0.068, 0.058 if not long_sleeve else 0.068, top if long_sleeve else skin, seg=12, caps=2)
        P.soft(fore, ["upperarm_" + sfx, "lowerarm_" + sfx, "hand_" + sfx], power=2.5)
        if long_sleeve:
            cuff = capsule("Poignet", lo_b + (lo_b - lo_a) * 0.05, lo_b + (lo_b - lo_a) * 0.2, 0.065, 0.06, skin, seg=10, caps=1)
            P.soft(cuff, ["lowerarm_" + sfx, "hand_" + sfx], power=2.5)
        hc2 = P.head("hand_" + sfx) + (P.tail("hand_" + sfx) - P.head("hand_" + sfx)) * 1.0 + Vector((0, -0.045, -0.02))
        palm = ell("Paume", hc2, (0.052, 0.064, 0.085), skin, seg=12, ring=8, rot=(0.15, 0, sx * 0.12))
        thumb = capsule("Pouce", hc2 + Vector((-sx * 0.045, -0.015, 0.045)), hc2 + Vector((-sx * 0.07, -0.055, 0.005)), 0.024, 0.019, skin, seg=8, caps=2)
        for o in (palm, thumb):
            P.rigid(o, "hand_" + sfx)
    # ---- jambes : pantalon (ou short), chaussures
    for sx, sfx in ((1, "l"), (-1, "r")):
        th_a, th_b = P.head("thigh_" + sfx), P.tail("thigh_" + sfx)
        ca_a, ca_b = P.head("calf_" + sfx), P.tail("calf_" + sfx)
        thigh = capsule("Cuisse", th_a + Vector((0, 0, 0.03)), th_b, 0.125 * math.sqrt(w), 0.1, bottom, seg=14, caps=2)
        P.soft(thigh, ["pelvis", "thigh_" + sfx, "calf_" + sfx], power=2.5)
        short = s["bottom_style"] == "short"
        calf = capsule("Mollet", ca_a, ca_b + (ca_b - ca_a) * 0.02, 0.097 if not short else 0.075, 0.078 if not short else 0.062, skin if short else bottom, seg=12, caps=2)
        P.soft(calf, ["thigh_" + sfx, "calf_" + sfx, "foot_" + sfx], power=2.5)
        f_a, f_b = P.head("foot_" + sfx), P.tail("foot_" + sfx)
        shoe_o = ell("Chaussure", Vector((f_a.x * 1.02, f_a.y - 0.09, 0.07)), (0.08, 0.17, 0.07), shoe, seg=14, ring=9)
        toe = ell("Bout", Vector((f_a.x * 1.02, f_a.y - 0.19, 0.055)), (0.075, 0.09, 0.055), shoe, seg=12, ring=8)
        sole_o = rbox("Semelle", Vector((f_a.x * 1.02, f_a.y - 0.1, 0.017)), (0.16, 0.4, 0.034), sole, bevel=0.014)
        for o in (shoe_o, toe, sole_o):
            P.rigid(o, "foot_" + sfx)
    # ---- accessoires
    if s["scarf"]:
        sc = mat("Echarpe", C(s["scarf"]), 0.95)
        ring_ = ell("EcharpeCou", (0, -0.03, 1.43), (0.115, 0.1, 0.05), sc, seg=18, ring=9)
        tail_ = capsule("EcharpePan", (0.05, -0.115, 1.38), (0.075, -0.13, 1.12), 0.04, 0.03, sc, seg=10, caps=2, squash=0.5)
        tail2 = capsule("EcharpePan2", (-0.01, -0.12, 1.4), (0.0, -0.14, 1.2), 0.035, 0.028, sc, seg=10, caps=2, squash=0.5)
        P.soft(ring_, ["spine_03", "neck_01"], power=2.0)
        P.soft(tail_, ["spine_03", "spine_02"], power=2.0)
        P.soft(tail2, ["spine_03", "spine_02"], power=2.0)
    if s.get("badge"):
        bd = ell("Badge", (0.1, -0.15, 1.28), (0.03, 0.01, 0.034), mat("Badge", C("#E6B94E"), 0.4), seg=10, ring=6)
        P.soft(bd, ["spine_03", "spine_02"], power=2.0)
    if s.get("cap_police"):
        pass
    return rig.finish(name, hs_final)


PERSOS = {
    # Malo : l'homme au carnet et à l'écharpe verte, discret, chemise, cheveux courts, lunettes fines
    "art_malo": dict(skin="1", hair="court", hair_color="chatain", top="#4A5A72", top_style="manches", bottom="#2E2F38", shoe="#3A3A42",
                     scarf="#2F9E5C", glasses="#2E2F38", eyes="#4C6B8A", width=0.95),
    # passant : jeune femme en jaune moutarde, cheveux longs
    "art_passante": dict(skin="3", hair="long", hair_color="noir", top="#E6B94E", top_style="tshirt", bottom="#2D4170", shoe="#F6F2EA", eyes="#3A2A20", cheeks=True, width=0.9),
    # passant : homme corpulent en pull rouge brique, barbe, bonnet
    "art_passant": dict(skin="4", hair="court", hair_color="noir", top="#B9604A", top_style="pull", bottom="#4B5B75", shoe="#6B4630", beard="noir", width=1.12, belly=1.0, hat="bonnet",
                        hat_color="#2D4170", eyes="#2A1E18"),
    # ---- personnages nommés (mêmes noms de fichiers que assets/characters, préfixés « art_ »)
    "art_nora": dict(skin="2", hair="chignon", hair_color="roux", top="#E86C95", top_style="tshirt", bottom="#2D4170", shoe="#F6F2EA", cheeks=True, eyes="#3F6B52", width=0.9, lips="#D8576B"),
    "art_theo": dict(skin="3", hair="boucles", hair_color="noir", top="#2F7F86", top_style="pull", bottom="#2E2F38", shoe="#F6F2EA", glasses="#2E2F38", eyes="#3A2A20", width=1.0),
    "art_yanis": dict(skin="2", hair="court", hair_color="noir", top="#E6853A", top_style="pull", bottom="#2D4170", shoe="#F6F2EA", hat="casquette", hat_color="#2E2F38", eyes="#3A2A20", width=1.02),
    "art_ines": dict(skin="1", hair="long", hair_color="chatain", top="#3D6B50", top_style="veste", bottom="#8C3140", shoe="#6B4630", cheeks=True, eyes="#4C6B8A", width=0.88),
    "art_nino": dict(skin="4", hair="pique", hair_color="blond", top="#F4C93A", top_style="tshirt", bottom="#26272D", shoe="#F6F2EA", eyes="#2A1E18", width=0.98, bottom_style="short"),
    "art_loic": dict(skin="2", hair="court", hair_color="gris", top="#6B4630", top_style="veste", bottom="#4B5B75", shoe="#3A3A42", beard="gris", hat="bonnet", hat_color="#8C3140", eyes="#4C6B8A", width=1.05, belly=0.6),
    "art_inconnu": dict(skin="3", hair="court", hair_color="noir", top="#2E2F38", top_style="veste", bottom="#26272D", shoe="#26272D", hat="casquette", hat_color="#2E2F38", beard="noir", eyes="#2A1E18", width=1.0),
    "art_police_m": dict(skin="2", hair="court", hair_color="chatain", top="#2D4170", top_style="veste", bottom="#26325A", shoe="#26272D", hat="casquette", hat_color="#2D4170", badge=True, eyes="#3A2A20", width=1.05),
    "art_police_f": dict(skin="3", hair="chignon", hair_color="noir", top="#2D4170", top_style="veste", bottom="#26325A", shoe="#26272D", hat="casquette", hat_color="#2D4170", badge=True, cheeks=True, eyes="#3A2A20", width=0.92),
    # passants de la foule (maillage plus léger)
    "art_crowd_0": dict(skin="1", hair="court", hair_color="blond", top="#93BCD9", top_style="tshirt", bottom="#4B5B75", shoe="#F6F2EA", q=0.55),
    "art_crowd_1": dict(skin="2", hair="long", hair_color="chatain", top="#D77A52", top_style="pull", bottom="#2E2F38", shoe="#6B4630", cheeks=True, q=0.55, width=0.9),
    "art_crowd_2": dict(skin="5", hair="boucles", hair_color="noir", top="#A3BE9A", top_style="tshirt", bottom="#2D4170", shoe="#F6F2EA", q=0.55),
    "art_crowd_3": dict(skin="3", hair="chignon", hair_color="noir", top="#8C3140", top_style="veste", bottom="#4B5B75", shoe="#26272D", q=0.55, width=0.9, cheeks=True),
    "art_crowd_4": dict(skin="1", hair="court", hair_color="roux", top="#F4C93A", top_style="tshirt", bottom="#2E2F38", shoe="#F6F2EA", q=0.55, bottom_style="short"),
    "art_crowd_5": dict(skin="4", hair="long", hair_color="noir", top="#E5A9A7", top_style="pull", bottom="#2D4170", shoe="#F6F2EA", q=0.55, width=0.9, cheeks=True),
    "art_crowd_6": dict(skin="2", hair="pique", hair_color="chatain", top="#3D6B50", top_style="veste", bottom="#26272D", shoe="#3A3A42", q=0.55, glasses="#2E2F38"),
    "art_crowd_7": dict(skin="1", hair="chauve", hair_color="noir", top="#2D4170", top_style="pull", bottom="#6B4630", shoe="#26272D", q=0.55, width=1.1, belly=0.8, beard="gris"),
}


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if a in PERSOS] or list(PERSOS)
    for n in names:
        build(n, PERSOS[n])
