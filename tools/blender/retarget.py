# Reciblage des animations CC0 de la bibliothèque Quaternius (squelette « DEF- ») vers notre squelette (game_engine).
# Méthode : on rejoue chaque clip image par image et on recalcule l'orientation de chaque os cible en repère armature.
#  - os du tronc, de la tête et des clavicules : rotation relative (variation par rapport à la pose de repos) ;
#  - bras, jambes, pieds : direction absolue de l'os (nos poses de repos diffèrent : T pour eux, A pour nous).
import bpy, math
from mathutils import Matrix, Vector, Quaternion

# os cible -> (os source, mode)
MAP = [
    ("pelvis", "DEF-hips", "rel"),
    ("spine_01", "DEF-spine.001", "rel"), ("spine_02", "DEF-spine.002", "rel"), ("spine_03", "DEF-spine.003", "rel"),
    ("neck_01", "DEF-neck", "rel"), ("head", "DEF-head", "rel"),
    ("clavicle_l", "DEF-shoulder.L", "rel"), ("clavicle_r", "DEF-shoulder.R", "rel"),
    ("upperarm_l", "DEF-upper_arm.L", "abs"), ("lowerarm_l", "DEF-forearm.L", "abs"), ("hand_l", "DEF-hand.L", "abs"),
    ("upperarm_r", "DEF-upper_arm.R", "abs"), ("lowerarm_r", "DEF-forearm.R", "abs"), ("hand_r", "DEF-hand.R", "abs"),
    ("thigh_l", "DEF-thigh.L", "abs"), ("calf_l", "DEF-shin.L", "abs"), ("foot_l", "DEF-foot.L", "abs"), ("ball_l", "DEF-toe.L", "abs"),
    ("thigh_r", "DEF-thigh.R", "abs"), ("calf_r", "DEF-shin.R", "abs"), ("foot_r", "DEF-foot.R", "abs"), ("ball_r", "DEF-toe.R", "abs"),
]


def _rest(arm, name):
    return arm.data.bones[name].matrix_local.copy()


def _parent_name(arm, name):
    p = arm.data.bones[name].parent
    return p.name if p else None


def retarget_action(src_arm, src_action, tgt_rig, out_name, finger_pose=None, src_fps=30.0, out_fps=30.0):
    """Crée sur tgt_rig une action « out_name » à partir de src_action. Retourne l'action et des mesures (stride)."""
    scene = bpy.context.scene
    src_arm.animation_data_create()
    src_arm.animation_data.action = src_action
    f0, f1 = int(round(src_action.frame_range[0])), int(round(src_action.frame_range[1]))
    bpy.context.view_layer.objects.active = tgt_rig
    bpy.ops.object.mode_set(mode='POSE')
    for pb in tgt_rig.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    tgt_rig.animation_data_create()
    act = bpy.data.actions.new(out_name)
    act.use_fake_user = True
    tgt_rig.animation_data.action = act

    rest_t = {t: _rest(tgt_rig, t) for t, _, _ in MAP}
    rest_s = {s: _rest(src_arm, s) for _, s, _ in MAP}
    all_rest = {b.name: b.matrix_local.copy() for b in tgt_rig.data.bones}
    hips_rest = rest_s["DEF-hips"].translation.copy()
    foot_y = []
    for f in range(f0, f1 + 1):
        scene.frame_set(f)
        bpy.context.view_layer.update()
        arm_pose = {}      # nom os cible -> matrice pose en repère armature
        for t, s, mode in MAP:
            bone = tgt_rig.data.bones[t]
            par = bone.parent.name if bone.parent else None
            if par is None or par not in arm_pose:
                # parent hors de la liste (Root) : sa pose est son repos
                m_par_pose = all_rest[par] if par else Matrix.Identity(4)
                m_par_rest = all_rest[par] if par else Matrix.Identity(4)
            else:
                m_par_pose = arm_pose[par]
                m_par_rest = all_rest[par]
            base = m_par_pose @ m_par_rest.inverted() @ all_rest[t]     # pose avec rotation locale nulle
            spb = src_arm.pose.bones[s]
            sm = src_arm.matrix_world @ spb.matrix
            if mode == "rel":
                r_delta = sm.to_3x3() @ (src_arm.matrix_world @ rest_s[s]).to_3x3().inverted()
                r_des = r_delta @ rest_t[t].to_3x3()
            else:
                d_src = (sm.to_3x3() @ Vector((0, 1, 0))).normalized()
                d_cur = (base.to_3x3() @ Vector((0, 1, 0))).normalized()
                r_des = d_cur.rotation_difference(d_src).to_matrix() @ base.to_3x3()
            m_des = Matrix.Translation(base.translation) @ r_des.to_4x4()
            if t == "pelvis":
                m_des = Matrix.Translation(base.translation + (sm.translation - hips_rest)) @ r_des.to_4x4()
            basis = base.inverted() @ m_des
            pb = tgt_rig.pose.bones[t]
            pb.rotation_quaternion = basis.to_quaternion()
            if t == "pelvis":
                pb.location = basis.to_translation()
            arm_pose[t] = m_des
        # doigts et orteils non rétargetés : pose de repos détendue
        if finger_pose:
            for name, q in finger_pose.items():
                if name in tgt_rig.pose.bones:
                    tgt_rig.pose.bones[name].rotation_quaternion = q
        tf = 1 + int(round((f - f0) * out_fps / src_fps))
        for t, _, _ in MAP:
            tgt_rig.pose.bones[t].keyframe_insert("rotation_quaternion", frame=tf)
        tgt_rig.pose.bones["pelvis"].keyframe_insert("location", frame=tf)
        if finger_pose:
            for name in finger_pose:
                if name in tgt_rig.pose.bones:
                    tgt_rig.pose.bones[name].keyframe_insert("rotation_quaternion", frame=tf)
        # mesure : position du pied gauche par rapport au bassin (pour estimer la longueur de pas)
        foot_y.append((arm_pose["foot_l"].translation - arm_pose["pelvis"].translation).y)
    bpy.ops.object.mode_set(mode='OBJECT')
    tr = tgt_rig.animation_data.nla_tracks.new()
    tr.name = out_name
    tr.strips.new(out_name, 1, act)
    tgt_rig.animation_data.action = None
    n_frames = f1 - f0
    dur = n_frames / src_fps
    # vitesse de glissement du pied au sol (m/s) : pente médiane des phases où le pied recule par rapport au bassin
    slopes = []
    for i in range(1, len(foot_y)):
        slopes.append((foot_y[i] - foot_y[i - 1]) * src_fps)
    pos = sorted(x for x in slopes if x > 0.05)
    neg = sorted(-x for x in slopes if x < -0.05)
    back = pos if len(pos) >= len(neg) else neg
    ref = back[len(back) // 2] if back else 0.0
    return act, {"frames": n_frames, "duration": dur, "foot_range": max(foot_y) - min(foot_y), "ref_speed": ref}
