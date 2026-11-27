# Rendu de contrôle d'un glb sous plusieurs angles : blender -b --python preview_multi.py -- fichier.glb sortie_prefixe
import bpy, sys, math, os
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE"
sc.render.resolution_x, sc.render.resolution_y = 800, 500
w = bpy.data.worlds.new("w"); w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.6, 0.68, 1)
sc.world = w
bpy.ops.mesh.primitive_plane_add(size=30)
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sun.data.energy = 3.5
sun.rotation_euler = (0.7, 0.3, 0.8); sc.collection.objects.link(sun)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = float(a[3]) if len(a) > 3 else 35
tgt = Vector((0, 0, 0.7))
views = {"profil": Vector((0, -6.5, 1.0)), "34av": Vector((4.5, -4.5, 1.6)), "34ar": Vector((-4.8, 4.2, 1.5)), "vitre": Vector((0.6, -2.2, 1.45))}
scale = float(a[2]) if len(a) > 2 else 1.0
for k, p in views.items():
    cam.location = p * scale if k != "vitre" else p
    d = (tgt if k != "vitre" else Vector((0.2, 0, 0.85))) - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = a[1] + "_" + k + ".png"
    bpy.ops.render.render(write_still=True)
