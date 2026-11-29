# Fabrique la bibliothèque d'animations partagée : assets/characters/anims.glb
#   blender -b --python tools/blender/build_anims.py
# Contenu : clips CC0 (Quaternius, Universal Animation Library) recibles + gestes créés pour le projet.
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, math
from mathutils import Euler
from charlib import *
import retarget

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "characters", "anims.glb")
UAL = os.environ.get("UAL_GLB", os.path.join(os.path.expanduser("~"), "Documents", "PleinSud_sources", "ual", "ual_std",
                                              "Animation Library[Standard]", "Godot", "AnimationLibrary_Godot_Standard.glb"))

# clips de la bibliothèque -> nom dans le jeu
CLIPS = {
    "Idle_Loop": "ual_idle", "Idle_Talking_Loop": "ual_talk", "Walk_Loop": "ual_walk", "Walk_Formal_Loop": "ual_walk_formal",
    "Jog_Fwd_Loop": "ual_jog", "Sprint_Loop": "ual_sprint", "Interact": "ual_interact", "PickUp_Table": "ual_pickup",
    "Hit_Chest": "ual_hit", "Hit_Head": "ual_hit_head", "Pistol_Aim_Neutral": "ual_pistol_aim", "Pistol_Shoot": "ual_pistol_shoot", "Pistol_Reload": "ual_pistol_reload",
    "Punch_Jab": "ual_punch", "Death01": "ual_death", "Sitting_Idle_Loop": "ual_sit_idle", "Sitting_Talking_Loop": "ual_sit_talk",
    "Crouch_Idle_Loop": "ual_crouch_idle", "Crouch_Fwd_Loop": "ual_crouch_walk",
}


def finger_rest():
    q = {}
    for name, (x, y, z) in base_pose().items():
        if "_0" in name and ("index" in name or "middle" in name or "ring" in name or "pinky" in name or "thumb" in name):
            q[name] = Euler((x, y, z), 'XYZ').to_quaternion()
    return q


def debug_render(rig, names):
    tmp = os.environ.get("TEMP", ".")
    for t in rig.animation_data.nla_tracks:
        t.mute = True
    for n in names:
        act = bpy.data.actions[n]
        rig.animation_data.action = act
        fr0, fr1 = int(act.frame_range[0]), int(act.frame_range[1])
        for k in range(4):
            bpy.context.scene.frame_set(fr0 + (fr1 - fr0) * k // 4)
            render(os.path.join(tmp, "dbg_%s_%d.png" % (n, k)), (0.0, -2.6, 1.35), (0, 0, 1.25), 45, (240, 260))
    rig.animation_data.action = None
    for t in rig.animation_data.nla_tracks:
        t.mute = False


def main():
    clear()
    base, rig, parts = build({"gender": 1.0, "age": 0.5, "skin": "middleage_caucasian_male", "clothes": [], "hair": None})
    strip_helpers(base)
    parts = [p for p in parts if p is not None]
    # importe la bibliothèque source
    before = set(bpy.data.objects.keys())
    bpy.ops.import_scene.gltf(filepath=UAL)
    src = [o for o in bpy.data.objects if o.name not in before and o.type == 'ARMATURE'][0]
    print("SRC", src.name, "fps", bpy.context.scene.render.fps)
    bpy.context.scene.render.fps = 30
    fr = finger_rest()
    stats = {}
    for clip, out_name in CLIPS.items():
        a = bpy.data.actions.get(clip)
        if a is None:
            print("ABSENT", clip)
            continue
        act, st = retarget.retarget_action(src, a, rig, out_name, finger_pose=fr, src_fps=24.0, out_fps=30.0)
        stats[out_name] = st
        print("OK", out_name, st)
        if out_name == "ual_idle":
            sb = src.pose.bones["DEF-upper_arm.L"]
            print("CHK src upperarm dir", tuple(round(x, 3) for x in (src.matrix_world @ sb.matrix).to_3x3() @ __import__("mathutils").Vector((0, 1, 0))))
            tb = rig.pose.bones["upperarm_l"]
            print("CHK tgt upperarm dir", tuple(round(x, 3) for x in (rig.matrix_world @ tb.matrix).to_3x3() @ __import__("mathutils").Vector((0, 1, 0))))
    import gestures
    gestures.add_all(rig)
    if os.environ.get("ANIMS_DEBUG"):
        for o in bpy.data.objects:
            if o.name in before or o in [rig, base]:
                continue
            o.hide_render = True
        debug_render(rig, os.environ["ANIMS_DEBUG"].split(","))
    # supprime la source avant export
    for o in list(bpy.data.objects):
        if o.name in before or o in [rig, base]:
            continue
        bpy.data.objects.remove(o, do_unlink=True)
    for o in parts:
        bpy.data.objects.remove(o, do_unlink=True)
    bake_shapes([rig, base])
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    # un clip = une action (pas de pile NLA : l'export sommerait les pistes)
    for t in list(rig.animation_data.nla_tracks):
        rig.animation_data.nla_tracks.remove(t)
    export_glb(OUT, [rig, base], mode='ACTIONS')
    with open(os.path.join(HERE, "anims_stats.json"), "w", encoding="utf-8") as f:
        json.dump(stats, f, indent=1)
    print("FAIT anims.glb", os.path.getsize(OUT))


main()
