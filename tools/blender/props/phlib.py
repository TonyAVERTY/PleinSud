# Import de modèles CC0 Poly Haven (cache : tools/blender/_cache/polyhaven, voir fetch_polyhaven.py) dans un décor de proplib.
import bpy, glob, math, os
from mathutils import Vector
from proplib import g, shrink, HERE

PHC = os.path.normpath(os.path.join(HERE, "..", "_cache", "polyhaven"))
_ph_mats = {}


dropped = []        # objets retirés parce qu'ils traversaient un autre objet (nom, kit)


def reset_ph():
    _ph_mats.clear()
    dropped.clear()


def _aabb(o):
    """Boîte englobante monde, calculée sur les sommets (bound_box peut être périmée juste après une édition de maillage)."""
    import numpy as np
    n = len(o.data.vertices)
    co = np.empty(n * 3, dtype=np.float32)
    o.data.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    m = np.array(o.matrix_world)
    w = co @ m[:3, :3].T + m[:3, 3]
    return Vector(w.min(axis=0)), Vector(w.max(axis=0))


def collides(objs, tol=0.012, ok=()):
    """Vrai si l'ensemble `objs` pénètre un autre objet de la scène de plus de `tol` m (boîte englobante réduite de `tol` de chaque côté)."""
    mine = set(objs)
    lo = Vector((1e9,) * 3)
    hi = Vector((-1e9,) * 3)
    for o in objs:
        a, b = _aabb(o)
        for i in range(3):
            lo[i] = min(lo[i], a[i])
            hi[i] = max(hi[i], b[i])
    lo += Vector((tol,) * 3)
    hi -= Vector((tol,) * 3)
    for o in bpy.context.scene.objects:
        if o.type != "MESH" or o in mine or (ok and o.name.startswith(tuple(ok))):
            continue
        a, b = _aabb(o)
        if all(lo[i] < b[i] and hi[i] > a[i] for i in range(3)):
            if os.environ.get('PH_DEBUG'):
                print('HIT', o.name, [round(v,2) for v in a], [round(v,2) for v in b], 'item', [round(v,2) for v in lo], [round(v,2) for v in hi])
            return o.name
    return None


def placed(tol=0.012):
    """Décorateur : l'objet (ou les pièces) créé par la fonction est supprimé s'il traverse un objet déjà en place ; renvoie None dans ce cas."""
    def deco(fn):
        def run(*a, **k):
            t = k.pop("tol", tol)
            ok = k.pop("ok", ())
            before = set(bpy.context.scene.objects)
            r = fn(*a, **k)
            new = [o for o in bpy.context.scene.objects if o not in before and o.type == "MESH"]
            hit = collides(new, t, ok) if new else None
            if hit:
                for o in new:
                    bpy.data.objects.remove(o, do_unlink=True)
                dropped.append("%s>%s" % (fn.__name__, hit.rstrip("0123456789.")))
                return None
            return r
        run.__name__ = fn.__name__
        return run
    return deco


def ph(aid, x, y, z, rot=0.0, scale=1.0, tris=1500, tex=512, fit=None, tol=0.012, ok=()):
    """Pose le modèle `aid` : le centre de sa base en (x, y, z) (coordonnées du jeu), tourné de `rot` rad autour de la verticale.
    fit = (axe 'x'|'y'|'z' du jeu, taille en m) pour imposer une dimension ; tris = budget de faces (décimation)."""
    files = glob.glob(os.path.join(PHC, aid, "*.gltf"))
    if not files:
        raise FileNotFoundError("modèle Poly Haven absent : " + aid + " (python3 tools/blender/props/fetch_polyhaven.py)")
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=files[0])
    new = [o for o in bpy.context.scene.objects if o not in before]
    meshes = [o for o in new if o.type == "MESH"]
    for o in meshes:                                   # fige la position issue des parents du glTF, puis retire les parents
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    for o in new:
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # matériaux : un seul exemplaire par (modèle, nom) ; textures réduites
    for o in meshes:
        for i, m in enumerate(o.data.materials):
            key = (aid, m.name.split(".")[0])
            if key in _ph_mats:
                o.data.materials[i] = _ph_mats[key]
                continue
            _ph_mats[key] = m
            m.name = "%s_%s" % (aid, key[1])
            if m.use_nodes:
                for n in m.node_tree.nodes:
                    if n.type == "TEX_IMAGE" and n.image is not None:
                        n.image = shrink(n.image, tex)
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    n = len(ob.data.polygons)
    if n > tris:
        md = ob.modifiers.new("dec", "DECIMATE")
        md.ratio = max(0.02, tris / n)
        bpy.ops.object.modifier_apply(modifier=md.name)
    # dimensions (axes Blender : X droite, Y profondeur, Z haut) ; mise à l'échelle puis base au centre
    mn = Vector((1e9,) * 3)
    mx = Vector((-1e9,) * 3)
    for v in ob.data.vertices:
        for i in range(3):
            mn[i] = min(mn[i], v.co[i])
            mx[i] = max(mx[i], v.co[i])
    s = scale
    if fit is not None:
        ax = {"x": 0, "y": 2, "z": 1}[fit[0]]
        s = fit[1] / max(1e-6, mx[ax] - mn[ax])
    c = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
    cs, sn = math.cos(rot), math.sin(rot)
    tgt = g(x, y, z)
    for v in ob.data.vertices:
        p = (v.co - c) * s
        v.co = Vector((p.x * cs - p.y * sn, p.x * sn + p.y * cs, p.z)) + tgt
    ob.data.update()
    ob.name = aid
    hit = collides([ob], tol, ok)
    if hit:                                         # traverse un meuble ou un autre objet : on ne le garde pas
        bpy.data.objects.remove(ob, do_unlink=True)
        dropped.append("%s>%s" % (aid, hit.rstrip("0123456789.")))
        return None
    return ob
