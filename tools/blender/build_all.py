# Fabrique tous les personnages du jeu :
#   blender -b --python tools/blender/build_all.py [-- nom1 nom2 ...]
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, math
from charlib import *
import patch_glb

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "characters")
M = {"gender": 1.0, "muscle": 0.5, "weight": 0.5, "height": 0.5, "proportions": 0.5}
F = {"gender": 0.0, "muscle": 0.4, "weight": 0.45, "height": 0.45, "proportions": 0.5}


def spec(base, **kw):
    d = dict(base)
    d.update(kw)
    return d


CHARS = {
    "malo": dict(spec=spec(M, age=0.78, skin="middleage_caucasian_male", clothes=["male_casualsuit05", "shoes03"], hair="short02",
                           eyebrows="eyebrow002", eyelashes="eyelashes01"), eyes="grey", scarf=True),
    "yanis": dict(spec=spec(M, age=0.5, height=0.55, skin="young_caucasian_male2", clothes=["male_casualsuit01", "shoes04"], hair="short04",
                            eyebrows="eyebrow005", eyelashes="eyelashes01"), eyes="brownlight"),
    "nino": dict(spec=spec(M, age=0.45, height=0.45, weight=0.4, skin="young_asian_male", clothes=["male_casualsuit06", "shoes06"], hair="short01",
                           eyebrows="eyebrow003", eyelashes="eyelashes01"), eyes="brownlight", tints={"casualsuit06": (1.0, 0.8, 0.45)}),
    "ines": dict(spec=spec(F, age=0.48, skin="young_caucasian_female", clothes=["female_casualsuit02", "shoes02"], hair="long01",
                           eyebrows="eyebrow007", eyelashes="eyelashes02"), eyes="green", tints={"casualsuit02": (1.0, 0.5, 0.65)}),
    "loic": dict(spec=spec(M, age=0.6, height=0.5, weight=0.55, skin="middleage_african_male", clothes=["male_worksuit01", "shoes05"], hair="short03",
                           eyebrows="eyebrow004", eyelashes="eyelashes01"), eyes="brownlight", cap=(0.95, 0.78, 0.12)),
    "inconnu": dict(spec=spec(M, age=0.55, height=0.55, skin="young_caucasian_male", clothes=["male_casualsuit01", "shoes01"], hair="short01",
                              eyebrows="eyebrow006", eyelashes="eyelashes01"), eyes="grey", tints={"casualsuit01": (0.35, 0.35, 0.4)}, cap=(0.1, 0.1, 0.12)),
    "nora": dict(spec=spec(F, age=0.55, skin="young_african_female", clothes=["female_casualsuit01", "shoes03"], hair="braid01",
                           eyebrows="eyebrow009", eyelashes="eyelashes03"), eyes="brownlight"),
    "theo": dict(spec=spec(M, age=0.42, skin="young_asian_male", clothes=["male_casualsuit03", "shoes02"], hair="short04",
                           eyebrows="eyebrow008", eyelashes="eyelashes01"), eyes="brownlight", tints={"casualsuit03": (0.55, 0.75, 1.0)}),
    "police_m": dict(spec=spec(M, age=0.6, muscle=0.6, skin="middleage_caucasian_male", clothes=["male_casualsuit05", "shoes01"], hair="short03",
                               eyebrows="eyebrow004", eyelashes="eyelashes01"), eyes="brownlight",
                     tints={"casualsuit05": (0.25, 0.4, 0.95), "shoes": (0.3, 0.3, 0.3)}, kepi=True),
    "police_f": dict(spec=spec(F, age=0.55, muscle=0.5, skin="middleage_caucasian_female", clothes=["female_elegantsuit01", "shoes03"], hair="ponytail01",
                               eyebrows="eyebrow010", eyelashes="eyelashes02"), eyes="blue", tints={"elegantsuit01": (0.3, 0.45, 1.0)}, kepi=True),
}
CROWD = [
    ("male", "young_caucasian_male", ["male_casualsuit01", "shoes05"], "short01", (0.7, 0.3, 0.3)),
    ("female", "young_african_female", ["female_casualsuit01", "shoes02"], "bob01", (0.95, 0.9, 0.5)),
    ("male", "middleage_asian_male", ["male_casualsuit05", "shoes04"], "short02", None),
    ("female", "middleage_caucasian_female", ["female_casualsuit02", "shoes06"], "bob02", (0.4, 0.55, 0.9)),
    ("male", "old_caucasian_male", ["male_casualsuit03", "shoes01"], "short03", None),
    ("female", "young_asian_female", ["female_casualsuit02", "shoes03"], "ponytail01", (0.9, 0.45, 0.45)),
    ("male", "young_african_male", ["male_casualsuit06", "shoes06"], "afro01", (0.45, 0.8, 0.55)),
    ("female", "old_caucasian_female", ["female_elegantsuit01", "shoes05"], "bob01", None),
]
for i, (g, skin, cl, hair, tint) in enumerate(CROWD):
    base = M if g == "male" else F
    key = cl[0].replace("female_", "").replace("male_", "")
    CHARS["crowd_%d" % i] = dict(
        spec=spec(base, age=0.5 + 0.06 * (i % 4), height=0.4 + 0.05 * (i % 5), skin=skin, clothes=cl, hair=hair,
                  eyebrows="eyebrow00%d" % (1 + i % 9), eyelashes="eyelashes0%d" % (1 + i % 4)),
        eyes=["brownlight", "green", "blue", "grey"][i % 4], tints=({key: tint} if tint else {}), light=True)


def add_prop(rig, name, kind, loc, size, color, vg):
    if kind == "kepi":
        bpy.ops.mesh.primitive_cylinder_add(radius=size[0], depth=size[1], location=loc, vertices=20)
    else:
        bpy.ops.mesh.primitive_cube_add(location=loc)
        bpy.context.object.dimensions = size
    o = bpy.context.object
    o.name = name
    mat = bpy.data.materials.new(name + "_mat")
    mat.use_nodes = True
    b = mat.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1)
    b.inputs["Roughness"].default_value = 0.85
    o.data.materials.append(mat)
    g = o.vertex_groups.new(name=vg)
    g.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    o.parent = rig
    m = o.modifiers.new("Armature", 'ARMATURE')
    m.object = rig
    return o


def head_top(rig):
    hb = rig.data.bones["head"]
    return (rig.matrix_world @ hb.tail_local).z


def skull_top(base):
    """Sommet du crâne : plus haut point du maillage de peau fortement lié à l'os de la tête."""
    gi = base.vertex_groups["head"].index
    zs = []
    for v in base.data.vertices:
        for g in v.groups:
            if g.group == gi and g.weight > 0.6:
                zs.append((base.matrix_world @ v.co).z)
    return max(zs)


def decimate_light(objs, ratio, protect_head=False):
    for o in objs:
        if o.type == 'MESH' and ("low-poly" not in o.name) and ("eyebrow" not in o.name) and ("eyelash" not in o.name) and len(o.data.vertices) > 2000:
            bpy.ops.object.select_all(action='DESELECT')
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
            m = o.modifiers.new("Dec", 'DECIMATE')
            m.ratio = ratio
            if protect_head and "head" in o.vertex_groups:
                m.vertex_group = "head"
                m.vertex_group_factor = 8.0
            # Le modificateur doit passer avant celui d'armature pour être appliqué seul.
            bpy.ops.object.modifier_move_to_index(modifier="Dec", index=0)
            bpy.ops.object.modifier_apply(modifier="Dec")


def make(name, c):
    clear()
    sp = c["spec"]
    base, rig, parts = build(sp)
    strip_helpers(base)
    extra = []
    ht = head_top(rig)
    if c.get("scarf"):
        bpy.ops.mesh.primitive_torus_add(major_radius=0.088, minor_radius=0.034, major_segments=24, minor_segments=10, location=(0, 0, ht - 0.27))
        sc = bpy.context.object
        sc.name = name + ".echarpe"
        sc.scale = (1.0, 1.2, 0.8)
        bpy.ops.object.transform_apply(scale=True)
        mt = bpy.data.materials.new("echarpe_verte")
        mt.use_nodes = True
        mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.05, 0.30, 0.12, 1)
        sc.data.materials.append(mt)
        g = sc.vertex_groups.new(name="neck_01")
        g.add(list(range(len(sc.data.vertices))), 1.0, 'REPLACE')
        sc.parent = rig
        md = sc.modifiers.new("Armature", 'ARMATURE')
        md.object = rig
        bpy.ops.object.shade_smooth()
        extra.append(sc)
    if c.get("kepi"):
        extra.append(add_prop(rig, name + ".kepi", "kepi", (0, 0.0, ht - 0.015), (0.085, 0.075), (0.05, 0.08, 0.2), "head"))
        extra.append(add_prop(rig, name + ".visiere", "box", (0, -0.085, ht - 0.045), (0.14, 0.09, 0.012), (0.04, 0.06, 0.14), "head"))
    if c.get("cap"):
        extra.append(add_prop(rig, name + ".bonnet", "kepi", (0, 0.0, ht - 0.05), (0.092, 0.06), c["cap"], "head"))
    if c.get("hood"):
        extra.append(add_prop(rig, name + ".capuche", "kepi", (0, 0.04, ht - 0.12), (0.125, 0.2), (0.12, 0.12, 0.14), "head"))
    for o in parts:
        if o.name.endswith("low-poly"):
            for slot in o.material_slots:
                for nd in slot.material.node_tree.nodes:
                    if nd.type == 'TEX_IMAGE':
                        nd.image = bpy.data.images.load(P("eyes", "materials", c["eyes"] + "_eye.png"))
    make_all_animations(rig)
    objs = [rig, base] + extra + list(parts)
    bake_shapes(objs)
    apply_masks(base)
    size = 512 if c.get("light") else 1024
    # Budget de triangles : seuls les passants sont allégés (la décimation abîme les UV du visage : jamais sur les personnages nommés).
    if c.get("light"):
        decimate_light([base] + list(parts), 0.5)
    for im in bpy.data.images:
        if im.size[0] > size or im.size[1] > size:
            im.scale(size, size)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".glb")
    export_glb(path, objs)
    patch_glb.patch(path, c.get("tints"))
    render(os.path.join(os.environ.get("TEMP", "."), "chr_%s.png" % name), (0, -3.3, 0.95), (0, 0, 0.9), 50, (360, 560))
    print("FAIT", name, os.path.getsize(path))


if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(CHARS)
    for n in only:
        try:
            make(n, CHARS[n])
        except Exception as e:
            import traceback
            traceback.print_exc()
            print("ECHEC", n, e)
