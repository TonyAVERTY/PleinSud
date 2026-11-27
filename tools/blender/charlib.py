import bpy, os, math, bmesh
from mathutils import Euler, Vector
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService
from bl_ext.user_default.mpfb.services.locationservice import LocationService

DATA = LocationService.get_user_data()
def P(*a): return os.path.join(DATA, *a)

def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    import addon_utils
    addon_utils.enable("bl_ext.user_default.mpfb", default_set=False)

def build(spec):
    md = TargetService.get_default_macro_info_dict()
    md.update({k: spec[k] for k in ("gender","age","muscle","weight","height","proportions") if k in spec})
    if "race" in spec: md["race"] = spec["race"]
    base = HumanService.create_human(macro_detail_dict=md, mask_helpers=False)
    rig = HumanService.add_builtin_rig(base, "game_engine")
    # peau
    HumanService.set_character_skin(P("skins", spec["skin"], spec["skin"] + ".mhmat"), base, skin_type="MAKESKIN")
    # assets
    def add(kind, folder, atype, name=None):
        n = name or folder
        f = P(kind, folder, n + ".mhclo")
        return HumanService.add_mhclo_asset(f, base, asset_type=atype, material_type="MAKESKIN")
    parts = []
    for c in spec.get("clothes", []): parts.append(add("clothes", c, "Clothes"))
    if spec.get("hair"): parts.append(add("hair", spec["hair"], "Hair"))
    if spec.get("eyebrows"): parts.append(add("eyebrows", spec["eyebrows"], "Eyebrows"))
    if spec.get("eyelashes"): parts.append(add("eyelashes", spec["eyelashes"], "Eyelashes"))
    parts.append(add("eyes", "low-poly", "Eyes"))
    # vêtements sans logo (voir prep_textures.py)
    cache = os.path.join(os.path.dirname(os.path.abspath(__file__)), "_cache")
    for c in spec.get("clothes", []):
        f = os.path.join(cache, c + "_diffuse.png")
        if os.path.isfile(f):
            for o in parts:
                if o.name.endswith(c):
                    for slot in o.material_slots:
                        for nd in slot.material.node_tree.nodes:
                            if nd.type == 'TEX_IMAGE' and "diffuse" in nd.image.name.lower():
                                nd.image = bpy.data.images.load(f)
    return base, rig, parts

def render(path, loc, target, lens=50, res=(640, 900)):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'STUDIO'
    sc.display.shading.color_type = 'TEXTURE'
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.film_transparent = False
    w = bpy.data.worlds.new("w"); w.color = (0.55, 0.6, 0.65); sc.world = w
    cam = bpy.data.objects.get("Cam") or bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    if cam.name not in sc.collection.objects: sc.collection.objects.link(cam)
    cam.data.lens = lens
    cam.location = loc
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.camera = cam
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)

def strip_helpers(base):
    """Retire la géométrie d'aide du maillage de base (tout ce qui n'est pas dans le groupe « body »)."""
    bpy.context.view_layer.objects.active = base
    gi = base.vertex_groups["body"].index
    bm = bmesh.new(); bm.from_mesh(base.data)
    dl = bm.verts.layers.deform.verify()
    kill = [v for v in bm.verts if gi not in v[dl]]
    bmesh.ops.delete(bm, geom=kill, context='VERTS')
    bm.to_mesh(base.data); bm.free()

FPS = 30
ARM_DOWN = 0.7

def _pose(rig, vals):
    for name, (x, y, z) in vals.items():
        pb = rig.pose.bones.get(name)
        if pb:
            pb.rotation_euler = (x, y, z)

def _key(rig, frame, names):
    for n in names:
        pb = rig.pose.bones.get(n)
        if pb:
            pb.keyframe_insert("rotation_euler", frame=frame)
            if n == "pelvis":
                pb.keyframe_insert("location", frame=frame)

def make_action(rig, name, frames, fn):
    """fn(t) -> dict nom d'os -> (x, y, z) ; t dans [0, 1[ ; boucle parfaite."""
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='POSE')
    for b in rig.pose.bones:
        b.rotation_mode = 'XYZ'
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = act
    names = set()
    for f in range(frames + 1):
        t = (f % frames) / frames
        for b in rig.pose.bones:
            b.rotation_euler = (0, 0, 0)
            b.location = (0, 0, 0) if b.name == "pelvis" else b.location
        vals = fn(t)
        loc = vals.pop("_pelvis_loc", None)
        _pose(rig, vals)
        if loc:
            rig.pose.bones["pelvis"].location = loc
        names |= set(vals.keys())
        _key(rig, f + 1, list(names))
    bpy.ops.object.mode_set(mode='OBJECT')
    # pousse l'action dans une piste NLA pour l'export
    tr = rig.animation_data.nla_tracks.new()
    tr.name = name
    tr.strips.new(name, 1, act)
    rig.animation_data.action = None
    return act

def base_pose(extra=None):
    d = {
        "upperarm_l": (0.0, 0.0, -ARM_DOWN), "upperarm_r": (0.0, 0.0, ARM_DOWN),
        "lowerarm_l": (0.1, 0, 0), "lowerarm_r": (0.1, 0, 0),
        "hand_l": (0.0, 0.0, 0.0), "hand_r": (0.0, 0.0, 0.0),
        "clavicle_l": (0, 0, 0.05), "clavicle_r": (0, 0, -0.05),
    }
    for s in ("l", "r"):
        for f in ("index", "middle", "ring", "pinky"):
            for i in (1, 2, 3):
                d["%s_0%d_%s" % (f, i, s)] = (0.25 + 0.1 * i, 0, 0)
        for i in (1, 2):
            d["thumb_0%d_%s" % (i, s)] = (0.1, 0, 0)
    if extra:
        d.update(extra)
    return d

def anim_idle(t):
    p = math.tau * t
    b = math.sin(p)
    d = base_pose()
    d["spine_02"] = (0.012 * b, 0, 0)
    d["spine_03"] = (0.02 * b, 0, 0.01 * math.sin(p * 0.5))
    d["neck_01"] = (-0.015 * b, 0, 0)
    d["head"] = (0.0, 0, 0.03 * math.sin(p * 0.5))
    d["clavicle_l"] = (0, 0, 0.05 + 0.02 * b); d["clavicle_r"] = (0, 0, -0.05 - 0.02 * b)
    d["pelvis"] = (0.0, 0, 0.012 * math.sin(p * 0.5))
    d["thigh_l"] = (0.0, 0, 0.0); d["thigh_r"] = (0.0, 0, 0.0)
    d["_pelvis_loc"] = (0, 0, 0)
    return d

def anim_walk(t):
    p = math.tau * t
    d = base_pose()
    for s, ph in (("l", 0.0), ("r", math.pi)):
        q = p + ph
        d["thigh_" + s] = (-0.5 * math.sin(q), 0, 0)
        d["calf_" + s] = (0.08 + 0.7 * max(0.0, math.cos(q)) ** 1.5 + 0.12 * max(0.0, -math.sin(q)), 0, 0)
        d["foot_" + s] = (0.15 * math.sin(q) - 0.1 * max(0.0, math.cos(q)), 0, 0)
    d["upperarm_l"] = (-0.38 * math.sin(p), 0, -ARM_DOWN)
    d["upperarm_r"] = (0.38 * math.sin(p), 0, ARM_DOWN)
    d["lowerarm_l"] = (0.25 + 0.2 * max(0, math.sin(p + 0.0)), 0, 0)
    d["lowerarm_r"] = (0.25 + 0.2 * max(0, -math.sin(p)), 0, 0)
    d["spine_02"] = (0.04, 0.0, 0.08 * math.sin(p))
    d["spine_03"] = (0.03, 0.0, -0.1 * math.sin(p))
    d["head"] = (-0.05, 0, 0.0)
    d["pelvis"] = (0.0, 0, -0.06 * math.sin(p))
    d["_pelvis_loc"] = (0, 0, 0.0)
    return d

def anim_talk(t):
    p = math.tau * t
    d = anim_idle(t)
    g = 0.5 + 0.5 * math.sin(p * 2.0)          # geste du bras droit
    g2 = 0.5 + 0.5 * math.sin(p * 3.0 + 1.0)
    d["upperarm_r"] = (-0.55 - 0.15 * g, 0, ARM_DOWN - 0.35 - 0.1 * g2)
    d["lowerarm_r"] = (1.0 + 0.2 * g, 0, 0)
    d["hand_r"] = (0.0, 0.25 * math.sin(p * 4.0), 0.15 * g2)
    d["upperarm_l"] = (-0.12, 0, -ARM_DOWN + 0.12 * g2)
    d["lowerarm_l"] = (0.5 + 0.1 * g2, 0, 0)
    d["head"] = (0.06 * math.sin(p * 3.0), 0, 0.08 * math.sin(p * 2.0))
    d["neck_01"] = (0.03 * math.sin(p * 3.0), 0, 0.0)
    d["spine_03"] = (0.03 * math.sin(p), 0, 0.05 * math.sin(p * 2.0))
    return d

def make_all_animations(rig):
    make_action(rig, "Idle", 90, anim_idle)
    make_action(rig, "Walk", 30, anim_walk)
    make_action(rig, "Talk", 90, anim_talk)

def export_glb(path, objs, mode='NLA_TRACKS'):
    for o in bpy.data.objects:
        o.select_set(o in objs)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=False,
                              export_animations=True, export_animation_mode=mode, export_yup=True,
                              export_image_format='AUTO', export_materials='EXPORT', export_skins=True,
                              export_cameras=False, export_lights=False, export_force_sampling=True)

def bake_shapes(objs):
    """Fige les clés de forme (macro-détails MPFB) dans le maillage : l'export n'a plus de morphs à rejouer."""
    for o in objs:
        if o.type == 'MESH' and o.data.shape_keys:
            bpy.ops.object.select_all(action='DESELECT')
            bpy.context.view_layer.objects.active = o
            o.select_set(True)
            bpy.ops.object.shape_key_remove(all=True, apply_mix=True)


def apply_masks(base):
    """Applique les masques « Delete » ajoutés par MPFB : la peau couverte par un vêtement est supprimée
    (sinon elle perce à travers les tissus ajustés une fois exporté, car l'export ne rejoue pas les modificateurs)."""
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = base
    base.select_set(True)
    for m in list(base.modifiers):
        if m.type == 'MASK':
            bpy.ops.object.modifier_move_to_index(modifier=m.name, index=0)
            bpy.ops.object.modifier_apply(modifier=m.name)
