# Gestes des PNJ créés pour le projet : uniquement les os des bras (et un peu du buste), jamais les jambes ni la tête.
# Ils démarrent et finissent sur la pose de repos des bras (charlib.base_pose) : le fondu avec l'animation de base est propre.
# Convention de nos os (mesurée par rendus de calibration) : pour les deux bras, upperarm x > 0 = vers l'avant ;
# lowerarm x > 0 = coude fléchi ; z éloigne le bras du corps (gauche : z vers 0, droit : z vers 0).
import bpy, math
from mathutils import Euler
from charlib import base_pose, ARM_DOWN

FPS = 30
ARM_BONES = ["clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]
FINGERS = [k for k in base_pose().keys() if ("index" in k or "middle" in k or "ring" in k or "pinky" in k or "thumb" in k)]


def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def env(t, up=0.22, down=0.25):
    """Enveloppe 0 → 1 → 0 (monte, tient, redescend)."""
    if t < up:
        return ease(t / up)
    if t > 1 - down:
        return ease((1 - t) / down)
    return 1.0


def lerp3(a, b, w):
    return tuple(a[i] + (b[i] - a[i]) * w for i in range(3))


def pose_of(tgt, w, rest):
    """Interpole la pose de repos vers la pose cible tgt (dict os -> euler)."""
    out = {}
    for name, r in rest.items():
        out[name] = lerp3(r, tgt.get(name, r), w)
    return out


def fingers_closed(amount, rest):
    d = {}
    for n in FINGERS:
        x, y, z = rest[n]
        d[n] = (x + amount * (1.0 if "thumb" not in n else 0.4), y, z)
    return d


def _rest():
    r = base_pose()
    return {k: v for k, v in r.items() if k in ARM_BONES or k in FINGERS}


# ---------------------------------------------------------------- gestes (t dans [0, 1[)

def g_hand_out(t, rest):
    """Tend la main droite devant soi, paume vers le haut (remise d'un objet)."""
    w = env(t, 0.3, 0.3)
    tgt = {"upperarm_r": (1.05, 0.0, ARM_DOWN - 0.1), "lowerarm_r": (0.7, -1.1, 0.0), "hand_r": (0.0, 0.0, 0.0),
           "clavicle_r": (0, 0, -0.12)}
    return pose_of(tgt, w, rest)


def g_take(t, rest):
    """Avance la main, referme les doigts, ramène le bras (réception d'un objet)."""
    reach = ease(min(1.0, t / 0.35))
    back = ease(max(0.0, (t - 0.62) / 0.3))
    w = reach * (1 - back)
    tgt = {"upperarm_r": (1.05, 0.0, ARM_DOWN - 0.1), "lowerarm_r": (0.6, -0.9, 0.0), "clavicle_r": (0, 0, -0.1)}
    d = pose_of(tgt, w, rest)
    grip = ease(max(0.0, min(1.0, (t - 0.38) / 0.18))) * (1 - ease(max(0.0, (t - 0.88) / 0.1)))
    d.update(fingers_closed(0.9 * grip, rest) if grip > 0 else {})
    return d


def g_beckon(t, rest):
    """Signe de la main : « viens » (avant-bras qui bascule deux fois)."""
    w = env(t, 0.2, 0.2)
    sw = math.sin(t * math.tau * 2.5) * 0.5 * w
    tgt = {"upperarm_r": (0.7, 0.0, ARM_DOWN - 0.3), "lowerarm_r": (1.25 + sw, 0.0, 0.0), "hand_r": (0.5 + sw * 0.8, 0.0, 0.0)}
    return pose_of(tgt, w, rest)


def g_wave(t, rest):
    """Salut de la main levée."""
    w = env(t, 0.22, 0.22)
    sw = math.sin(t * math.tau * 3.0) * 0.4 * w
    tgt = {"upperarm_r": (0.2, 0.0, ARM_DOWN - 1.25), "lowerarm_r": (1.3, 0.0, 0.25 * math.sin(t * math.tau * 3.0) * w),
           "hand_r": (0.0, 0.0, sw)}
    return pose_of(tgt, w, rest)


def g_shrug(t, rest):
    """Haussement d'épaules, mains ouvertes (hésitation)."""
    w = env(t, 0.28, 0.3)
    tgt = {"clavicle_l": (0, 0, 0.32), "clavicle_r": (0, 0, -0.32), "upperarm_l": (0.2, 0.0, -ARM_DOWN + 0.3), "upperarm_r": (0.2, 0.0, ARM_DOWN - 0.3),
           "lowerarm_l": (0.9, 0.9, 0.0), "lowerarm_r": (0.9, -0.9, 0.0)}
    return pose_of(tgt, w, rest)


def g_notebook(t, rest):
    """Carnet : le tient à la main gauche, ouvre, écrit de la main droite, coche, referme (≈ 5 s)."""
    w = env(t, 0.12, 0.14)
    hold = {"upperarm_l": (0.55, 0.0, -ARM_DOWN + 0.05), "lowerarm_l": (1.35, 0.5, 0.0), "hand_l": (0.0, 0.0, 0.0)}
    write_phase = max(0.0, min(1.0, (t - 0.28) / 0.45))
    wr = ease(write_phase) * (1 - ease(max(0.0, (t - 0.72) / 0.1)))
    scribble = math.sin(t * math.tau * 9.0) * 0.12 * wr
    hold.update({"upperarm_r": (0.5 * wr, 0.0, ARM_DOWN - 0.1 * wr), "lowerarm_r": (0.15 + 1.1 * wr, 0.0, 0.0), "hand_r": (0.15 * wr, 0.0, scribble)})
    d = pose_of(hold, w, rest)
    d.update(fingers_closed(0.45 * w, rest))
    return d


def g_count_money(t, rest):
    """Compte des billets entre les deux mains (≈ 3 s)."""
    w = env(t, 0.2, 0.2)
    a = math.sin(t * math.tau * 4.0) * 0.18 * w
    tgt = {"upperarm_l": (0.45, 0.0, -ARM_DOWN + 0.2), "lowerarm_l": (1.4, 0.4, 0.0), "hand_l": (0.0, 0.0, a),
           "upperarm_r": (0.45, 0.0, ARM_DOWN - 0.2), "lowerarm_r": (1.4, -0.4, 0.0), "hand_r": (0.0, 0.0, -a)}
    d = pose_of(tgt, w, rest)
    d.update(fingers_closed(0.5 * w, rest))
    return d


def g_phone(t, rest):
    """Sort son téléphone : main droite à hauteur de poitrine, lit, range (≈ 3,5 s)."""
    w = env(t, 0.2, 0.22)
    tgt = {"upperarm_r": (0.9, 0.0, ARM_DOWN - 0.3), "lowerarm_r": (1.45, -0.2, 0.0), "hand_r": (0.1, 0.0, 0.0)}
    d = pose_of(tgt, w, rest)
    d.update(fingers_closed(0.5 * w, rest))
    return d


def g_cross_arms(t, rest):
    """Bras croisés (attente, écoute)."""
    w = env(t, 0.3, 0.3)
    tgt = {"upperarm_l": (0.45, 0.0, -ARM_DOWN + 0.2), "lowerarm_l": (1.9, 0.3, 0.0), "upperarm_r": (0.45, 0.0, ARM_DOWN - 0.2), "lowerarm_r": (1.9, -0.3, 0.0)}
    return pose_of(tgt, w, rest)


GESTURES = {
    "g_hand_out": (g_hand_out, 1.8), "g_take": (g_take, 1.6), "g_beckon": (g_beckon, 1.8), "g_wave": (g_wave, 1.6),
    "g_shrug": (g_shrug, 1.5), "g_notebook": (g_notebook, 5.0), "g_count_money": (g_count_money, 3.0),
    "g_phone": (g_phone, 3.5), "g_cross_arms": (g_cross_arms, 3.0),
}


def add_all(rig, only=None):
    """Crée les actions de gestes sur rig (os des bras uniquement) et les range dans des pistes NLA."""
    rest = _rest()
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='POSE')
    for b in rig.pose.bones:
        b.rotation_mode = 'QUATERNION'      # même mode que les clips reciblés (sinon leurs courbes seraient ignorées)
    rig.animation_data_create()
    for name, (fn, dur) in GESTURES.items():
        if only and name not in only:
            continue
        frames = int(round(dur * FPS))
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        rig.animation_data.action = act
        for f in range(frames + 1):
            t = min(f / frames, 0.9999)
            for b in rig.pose.bones:
                b.rotation_quaternion = (1, 0, 0, 0)
            vals = fn(t, rest)
            for bn, (x, y, z) in vals.items():
                pb = rig.pose.bones.get(bn)
                if pb:
                    pb.rotation_quaternion = Euler((x, y, z), 'XYZ').to_quaternion()
            for bn in rest:
                pb = rig.pose.bones.get(bn)
                if pb:
                    pb.keyframe_insert("rotation_quaternion", frame=f + 1)
        tr = rig.animation_data.nla_tracks.new()
        tr.name = name
        tr.strips.new(name, 1, act)
        rig.animation_data.action = None
    bpy.ops.object.mode_set(mode='OBJECT')
