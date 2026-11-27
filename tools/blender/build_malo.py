import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, math
from charlib import *
clear()
spec = {"gender":1.0,"age":0.78,"muscle":0.45,"weight":0.5,"height":0.5,"skin":"middleage_caucasian_male",
        "clothes":["male_casualsuit05","shoes03"],"hair":"short02","eyebrows":"eyebrow002","eyelashes":"eyelashes01"}
base, rig, parts = build(spec)
strip_helpers(base)

# Ã©charpe verte : tore skinnÃ© sur le cou
bpy.ops.mesh.primitive_torus_add(major_radius=0.088, minor_radius=0.034, major_segments=24, minor_segments=10,
                                 location=(0, 0.0, 1.435))
sc = bpy.context.object; sc.name = "Malo.echarpe"
sc.scale = (1.0, 1.2, 0.8)
bpy.ops.object.transform_apply(scale=True)
mat = bpy.data.materials.new("echarpe_verte"); mat.use_nodes = True
mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.05, 0.30, 0.12, 1)
mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
sc.data.materials.append(mat)
vg = sc.vertex_groups.new(name="neck_01"); vg.add(list(range(len(sc.data.vertices))), 1.0, 'REPLACE')
sc.parent = rig
mod = sc.modifiers.new("Armature", 'ARMATURE'); mod.object = rig
bpy.ops.object.shade_smooth()

# yeux gris-vert (la texture brune de base tire sur le rouge à distance)
for o in parts:
    if o.name.endswith("low-poly"):
        for slot in o.material_slots:
            for nd in slot.material.node_tree.nodes:
                if nd.type == 'TEX_IMAGE':
                    nd.image = bpy.data.images.load(P("eyes", "materials", "grey_eye.png"))
make_all_animations(rig)
# rÃ©duit les textures (budget GTX 1050)
for im in bpy.data.images:
    if im.size[0] > 1024 or im.size[1] > 1024:
        im.scale(1024, 1024)
objs = [rig, base, sc] + list(parts)
bake_shapes(objs)

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "characters")
os.makedirs(out, exist_ok=True)
export_glb(os.path.join(out, "malo.glb"), objs)
import patch_glb
patch_glb.patch(os.path.join(out, "malo.glb"))   # matériaux opaques/découpés, sans extensions
for nm, fr in (("walk",8),("talk",25),("idle",1)):
    for t in rig.animation_data.nla_tracks: t.mute = (t.name.lower() != nm)
    bpy.context.scene.frame_set(fr)
    render(os.path.join(os.environ.get("TEMP", "."), "malo_%s.png" % nm), (0,-3.2,0.95), (0,0,0.9), 50, (420,600))
render(os.path.join(os.environ.get("TEMP", "."), "malo_visage.png"), (0,-1.1,1.62), (0,0,1.6), 50, (500,500))
