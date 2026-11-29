# Fabrique les deux modèles du protagoniste (choisis à la création du personnage) :
#   blender -b --python tools/blender/build_joueur.py [-- joueur_h joueur_f]
# Adultes (25 ans environ), proportions réalistes, même squelette que les PNJ (animations partagées).
# La tenue complète est découpée en parties teintées et masquées séparément par la garde-robe du jeu :
#   Haut (torse, épaules, bras), Manches_bas (avant-bras : masquées pour un T-shirt), Bas (bassin, cuisses),
#   Bas_mollets (sous le genou : masqué pour un short), Chaussures. La peau des avant-bras et des mollets est
#   conservée sous le tissu pour que les manches courtes et les shorts laissent voir le corps.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from charlib import *
import patch_glb

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "characters")

PLAYERS = {
    "joueur_h": dict(spec={"gender": 1.0, "age": 0.5, "muscle": 0.55, "weight": 0.5, "height": 0.55, "proportions": 0.7,
                           "skin": "young_caucasian_male", "clothes": ["male_casualsuit04", "shoes03"], "hair": "short02",
                           "eyebrows": "eyebrow001", "eyelashes": "eyelashes01"}, eyes="brownlight"),
    "joueur_f": dict(spec={"gender": 0.0, "age": 0.5, "muscle": 0.45, "weight": 0.45, "height": 0.5, "proportions": 0.7,
                           "skin": "young_caucasian_female", "clothes": ["female_casualsuit02", "shoes02"], "hair": "ponytail01",
                           "eyebrows": "eyebrow007", "eyelashes": "eyelashes02"}, eyes="green", legs=True),
}

FOREARM = ("lowerarm_l", "lowerarm_r", "lowerarm_twist_01_l", "lowerarm_twist_01_r", "hand_l", "hand_r")
LOWLEG = ("calf_l", "calf_r", "calf_twist_01_l", "calf_twist_01_r", "foot_l", "foot_r", "ball_l", "ball_r")
LEG = ("pelvis", "thigh_l", "thigh_r", "thigh_twist_01_l", "thigh_twist_01_r")
KEEP_SKIN = ("lowerarm_l", "lowerarm_r", "lowerarm_twist_01_l", "lowerarm_twist_01_r", "hand_l", "hand_r",
             "calf_l", "calf_r", "calf_twist_01_l", "calf_twist_01_r")


BONES = set()     # noms des os du squelette (les groupes « Left », « Right », « Mid »… de MPFB ne comptent pas)


def dominant(o, v):
    best, bw = "", -1.0
    for g in v.groups:
        nm = o.vertex_groups[g.group].name
        if nm in BONES and g.weight > bw:
            bw = g.weight
            best = nm
    return best


def keep_skin_under(base):
    # retire des masques de suppression les sommets de peau des avant-bras et des mollets
    for m in base.modifiers:
        if m.type != 'MASK' or not m.vertex_group or m.vertex_group not in base.vertex_groups:
            continue
        vg = base.vertex_groups[m.vertex_group]
        ids = [v.index for v in base.data.vertices if dominant(base, v) in KEEP_SKIN]
        if m.invert_vertex_group:
            vg.remove(ids)                     # groupe = sommets à supprimer : on les en sort
        else:
            vg.add(ids, 1.0, 'REPLACE')        # groupe = sommets à garder


ARM = ("upperarm_l", "upperarm_r", "upperarm_twist_01_l", "upperarm_twist_01_r", "lowerarm_l", "lowerarm_r",
       "lowerarm_twist_01_l", "lowerarm_twist_01_r")


def make_sleeves(base, offset=0.013, groups=None, name="Manches", color=(0.24, 0.3, 0.42)):
    # Manches longues : la peau visible des bras (sous la manche du T-shirt jusqu'au poignet) dupliquée et gonflée.
    # Même pondération que le bras : elles suivent toutes les animations. Masquées par le jeu pour un T-shirt.
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = base
    base.select_set(True)
    me = base.data
    names = {g.index: g.name for g in base.vertex_groups}
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_mode(type='FACE')
    bm = bmesh.from_edit_mesh(me)
    dl = bm.verts.layers.deform.active
    n_sel = 0
    for f in bm.faces:
        score = {}
        for v in f.verts:
            for gi, w in v[dl].items():
                nm = names.get(gi, "")
                if nm in BONES:
                    score[nm] = score.get(nm, 0.0) + w
        dom = max(score, key=score.get) if score else ""
        grp = groups or ARM
        f.select_set(dom in grp)
        n_sel += 1 if dom in grp else 0
    bm.select_flush_mode()
    bmesh.update_edit_mesh(me)
    print("MANCHES faces", n_sel, "groupes bras présents", [n for n in names.values() if "arm" in n][:12])
    bpy.ops.mesh.duplicate()
    bpy.ops.mesh.separate(type='SELECTED')
    bpy.ops.object.mode_set(mode='OBJECT')
    sl = [o for o in bpy.context.selected_objects if o != base][0]
    sl.name = name
    sl.data.name = name
    for v in sl.data.vertices:
        v.co = v.co + v.normal * offset
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (color[0], color[1], color[2], 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    sl.data.materials.clear()
    sl.data.materials.append(m)
    return sl


def split_suit(o, rig):
    # Découpe la tenue en parties selon l'os dominant de chaque face (et la hauteur pour l'ourlet de la veste).
    waist = (rig.matrix_world @ rig.data.bones["pelvis"].head_local).z + 0.06
    names = ["Haut", "Manches_bas", "Bas", "Bas_mollets"]
    src = o.material_slots[0].material
    o.data.materials.clear()
    for n in names:
        m = src.copy()
        m.name = n
        o.data.materials.append(m)
    me = o.data
    for p in me.polygons:
        score = {}
        for vi in p.vertices:
            for g in me.vertices[vi].groups:
                nm = o.vertex_groups[g.group].name
                if nm in BONES:
                    score[nm] = score.get(nm, 0.0) + g.weight
        dom = max(score, key=score.get) if score else ""
        cz = (o.matrix_world @ p.center).z
        if dom in FOREARM:
            p.material_index = 1
        elif dom in LOWLEG:
            p.material_index = 3
        elif dom in LEG and cz < waist:
            p.material_index = 2
        else:
            p.material_index = 0
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.separate(type='MATERIAL')
    bpy.ops.object.mode_set(mode='OBJECT')
    out = []
    for ob in bpy.context.selected_objects:
        if ob.type == 'MESH' and len(ob.data.materials) > 0 and len(ob.data.polygons) > 0:
            used = {p.material_index for p in ob.data.polygons}
            mi = list(used)[0]
            ob.name = ob.data.materials[mi].name
            ob.data.name = ob.name
            out.append(ob)
    return out


def make_player(name, c):
    clear()
    base, rig, parts = build(c["spec"])
    BONES.clear()
    BONES.update(b.name for b in rig.data.bones)
    strip_helpers(base)
    parts = [p for p in parts if p is not None]
    for o in parts:
        if o.name.endswith("low-poly"):
            for slot in o.material_slots:
                for nd in slot.material.node_tree.nodes:
                    if nd.type == 'TEX_IMAGE':
                        nd.image = bpy.data.images.load(P("eyes", "materials", c["eyes"] + "_eye.png"))
    make_all_animations(rig)
    bake_shapes([rig, base] + parts)
    keep_skin_under(base)
    apply_masks(base)
    suit = [o for o in parts if "suit" in o.name]
    shoes = [o for o in parts if "shoes" in o.name]
    others = [o for o in parts if o not in suit]
    pieces = [make_sleeves(base)]
    if c.get("legs"):
        # tenue de base en short : pantalon long fait de la peau visible des jambes, gonflée (masqué pour un short)
        pieces.append(make_sleeves(base, 0.012, ("thigh_l", "thigh_r", "thigh_twist_01_l", "thigh_twist_01_r"), "Cuisses", (0.13, 0.15, 0.22)))
        pieces.append(make_sleeves(base, 0.012, ("calf_l", "calf_r", "calf_twist_01_l", "calf_twist_01_r"), "Bas_mollets", (0.13, 0.15, 0.22)))
    for s in suit:
        pieces += split_suit(s, rig)
    for o in shoes:
        o.name = "Chaussures"
        for sl in o.material_slots:
            sl.material.name = "Chaussures"
    base.name = "Corps"
    for im in bpy.data.images:
        if im.size[0] > 1024 or im.size[1] > 1024:
            im.scale(1024, 1024)
    objs = [rig, base] + pieces + others
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".glb")
    export_glb(path, objs)
    patch_glb.patch(path)
    tmp = os.environ.get("TEMP", ".")
    render(os.path.join(tmp, "joueur_%s_face.png" % name), (0, -3.4, 0.95), (0, 0, 0.9), 50, (420, 640))
    render(os.path.join(tmp, "joueur_%s_profil.png" % name), (3.4, 0, 0.95), (0, 0, 0.9), 50, (420, 640))
    render(os.path.join(tmp, "joueur_%s_visage.png" % name), (0, -1.0, 1.62), (0, 0, 1.6), 50, (420, 420))
    zmin = min((o.matrix_world @ v.co).z for o in shoes for v in o.data.vertices) if shoes else 0.0
    print("FAIT", name, os.path.getsize(path), "semelle", round(zmin, 4), "pièces", [p.name for p in pieces])


if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(PLAYERS)
    for n in only:
        try:
            make_player(n, PLAYERS[n])
        except Exception as e:
            import traceback
            traceback.print_exc()
            print("ECHEC", n, e)
