# Outils communs pour fabriquer les décors (meubles, véhicules, commerces) en glb.
# Les positions sont données en coordonnées du jeu (Godot : X à droite, Y en haut, Z vers le joueur) ;
# g() les convertit en coordonnées Blender (Z en haut). L'export glTF refait la conversion inverse.
import bpy, bmesh, math, os, random
from mathutils import Vector, Matrix, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
SRC = os.path.normpath(os.path.join(ROOT, "..", "PleinSud_sources"))
ACG = os.path.join(SRC, "ambientcg")
PH = os.path.join(SRC, "polyhaven")
OUT = os.path.join(ROOT, "assets", "props")
CACHE = os.path.join(HERE, "..", "_cache", "props")
os.makedirs(OUT, exist_ok=True)
os.makedirs(CACHE, exist_ok=True)


def g(x, y, z):
    return Vector((x, -z, y))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(7)


# ---------- matériaux ----------

_mats = {}
_imgs = {}


def shrink(im, maxsize):
    """Réduit une image à maxsize px (côté le plus long), enregistrée dans le cache en JPEG (ou PNG si transparence)."""
    if max(im.size) <= maxsize:
        return im
    base = os.path.splitext(os.path.basename(im.filepath_raw or im.name))[0]
    alpha = im.filepath_raw.lower().endswith(".png") and im.depth == 32
    out = os.path.join(CACHE, "%s_%d.%s" % (base, maxsize, "png" if alpha else "jpg"))
    if not os.path.exists(out):
        k = maxsize / max(im.size)
        im2 = im.copy()
        im2.scale(max(4, int(im.size[0] * k)), max(4, int(im.size[1] * k)))
        im2.filepath_raw = out
        im2.file_format = "PNG" if alpha else "JPEG"
        im2.save()
        bpy.data.images.remove(im2)
    cs = im.colorspace_settings.name
    n = bpy.data.images.load(out, check_existing=True)
    n.colorspace_settings.name = cs
    return n


def _img(path, colorspace="sRGB", tint=None, maxsize=1024):
    key = (path, tuple(tint) if tint else None, maxsize)
    if key in _imgs:
        return _imgs[key]
    im = bpy.data.images.load(path, check_existing=True)
    if tint is not None:
        # teinte appliquée aux pixels (l'export glTF ne garde pas un nœud de mélange)
        name = os.path.splitext(os.path.basename(path))[0] + "_t%02x%02x%02x" % tuple(int(c * 255) for c in tint[:3])
        out = os.path.join(CACHE, name + ".png")
        if not os.path.exists(out):
            px = list(im.pixels)
            for i in range(0, len(px), 4):
                px[i] *= tint[0]; px[i + 1] *= tint[1]; px[i + 2] *= tint[2]
            ni = bpy.data.images.new(name, im.size[0], im.size[1])
            ni.pixels = px
            ni.filepath_raw = out
            ni.file_format = "PNG"
            ni.save()
            bpy.data.images.remove(ni)
        im = bpy.data.images.load(out, check_existing=True)
    im.colorspace_settings.name = colorspace
    im = shrink(im, maxsize)
    _imgs[key] = im
    return im


def acg(name, kind):
    p = os.path.join(ACG, name, "%s_1K-JPG_%s.jpg" % (name, kind))
    return p if os.path.exists(p) else None


def mat(name, color=(0.8, 0.8, 0.8), rough=0.6, metal=0.0, tex=None, tint=None, alpha=1.0, emit=None, emit_strength=1.0,
        normal=1.0, image=None, double=False, uv=1.0, res=1024):
    """tex = nom d'un matériau ambientCG (couleur, normale, rugosité) ; image = chemin d'une image de couleur (affiche, écran)."""
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m["uv"] = uv
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color[:3], 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    col_path = acg(tex, "Color") if tex else image
    if col_path:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = _img(col_path, "sRGB", tint, res if tex else 1024)
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if tex:
        rp = acg(tex, "Roughness")
        if rp:
            t = nt.nodes.new("ShaderNodeTexImage")
            t.image = _img(rp, "Non-Color", None, 256)
            sep = nt.nodes.new("ShaderNodeSeparateColor")
            nt.links.new(t.outputs["Color"], sep.inputs["Color"])
            nt.links.new(sep.outputs["Green"], b.inputs["Roughness"])
        np_ = acg(tex, "NormalGL")
        if np_ and normal > 0.0:
            t = nt.nodes.new("ShaderNodeTexImage")
            t.image = _img(np_, "Non-Color", None, 512)
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nm.inputs["Strength"].default_value = normal
            nt.links.new(t.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    if alpha < 1.0:
        b.inputs["Alpha"].default_value = alpha
        m.surface_render_method = "BLENDED"
        try:
            m.blend_method = "BLEND"
        except Exception:
            pass
    if emit is not None:
        b.inputs["Emission Color"].default_value = (*emit[:3], 1.0)
        b.inputs["Emission Strength"].default_value = emit_strength
        if image:
            t = [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
            nt.links.new(t.outputs["Color"], b.inputs["Emission Color"])
    m.use_backface_culling = not double
    _mats[name] = m
    return m


# ---------- géométrie ----------

def _new_obj(name, bm, material, uv=None):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    if material is not None:
        me.materials.append(material)
    sc = uv if uv is not None else (material.get("uv", 1.0) if material is not None else 1.0)
    if sc != "full":
        box_uv(ob, sc)
    for p in me.polygons:
        p.use_smooth = False
    return ob


def box_uv(ob, scale=1.0):
    """Projection cubique en mètres : la texture garde la même échelle sur toutes les faces (scale = taille couverte par l'image)."""
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for l in f.loops:
            p = l.vert.co
            if ax == 0:
                u, v = p.y * (1 if n.x > 0 else -1), p.z
            elif ax == 1:
                u, v = p.x * (-1 if n.y > 0 else 1), p.z
            else:
                u, v = p.x, p.y
            l[layer].uv = (u / scale, v / scale)
    bm.to_mesh(me)
    bm.free()


def bevel(ob, width=0.005, segments=2, angle=None):
    if width <= 0:
        return ob
    md = ob.modifiers.new("bevel", "BEVEL")
    md.width = width
    md.segments = segments
    md.limit_method = "ANGLE"
    md.angle_limit = math.radians(angle if angle else 40)
    md.harden_normals = False
    _apply(ob)
    return ob


def _apply(ob):
    bpy.context.view_layer.objects.active = ob
    for o in bpy.context.selected_objects:
        o.select_set(False)
    ob.select_set(True)
    for md in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=md.name)


def smooth(ob, angle=35):
    for p in ob.data.polygons:
        p.use_smooth = True
    try:
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.shade_auto_smooth(angle=math.radians(angle))
    except Exception:
        pass
    return ob


def box(name, center, size, material, bev=0.004, seg=2, rot=None, uv=None):
    """center/size en coordonnées du jeu (size = largeur X, hauteur Y, profondeur Z)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    s = Vector((size[0], size[2], size[1]))
    for v in bm.verts:
        v.co = Vector((v.co.x * s.x, v.co.y * s.y, v.co.z * s.z))
    if rot is not None:
        m = Euler((rot[0], -rot[2], rot[1]), "XYZ").to_matrix()
        for v in bm.verts:
            v.co = m @ v.co
    c = g(*center)
    for v in bm.verts:
        v.co += c
    ob = _new_obj(name, bm, material, uv)
    if bev > 0:
        bevel(ob, min(bev, min(size) * 0.45), seg)
    return ob


def cyl(name, center, radius, height, material, axis="y", verts=24, bev=0.0, r2=None, cap=True, uv=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=cap, cap_tris=False, segments=verts, radius1=radius, radius2=r2 if r2 is not None else radius, depth=height)
    rot = {"y": Matrix.Identity(3), "x": Matrix.Rotation(math.pi / 2, 3, "Y"), "z": Matrix.Rotation(math.pi / 2, 3, "X")}[axis]
    c = g(*center)
    for v in bm.verts:
        v.co = rot @ v.co + c
    ob = _new_obj(name, bm, material, uv)
    if bev > 0:
        bevel(ob, bev, 2, 50)
    return smooth(ob)


def torus(name, center, R, r, material, axis="y", seg=32, ring=12):
    bm = bmesh.new()
    verts = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        row = []
        for j in range(ring):
            b = 2 * math.pi * j / ring
            p = Vector(((R + r * math.cos(b)) * math.cos(a), (R + r * math.cos(b)) * math.sin(a), r * math.sin(b)))
            row.append(bm.verts.new(p))
        verts.append(row)
    for i in range(seg):
        for j in range(ring):
            bm.faces.new((verts[i][j], verts[(i + 1) % seg][j], verts[(i + 1) % seg][(j + 1) % ring], verts[i][(j + 1) % ring]))
    rot = {"y": Matrix.Identity(3), "x": Matrix.Rotation(math.pi / 2, 3, "Y"), "z": Matrix.Rotation(math.pi / 2, 3, "X")}[axis]
    c = g(*center)
    for v in bm.verts:
        v.co = rot @ v.co + c
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return smooth(_new_obj(name, bm, material))


def lathe(name, center, profile, material, seg=28, axis="y", close_top=False):
    """profile = [(rayon, hauteur)] de bas en haut ; surface de révolution (tasse, abat-jour, pneu...)."""
    bm = bmesh.new()
    rows = []
    for (r, h) in profile:
        row = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            row.append(bm.verts.new(Vector((r * math.cos(a), r * math.sin(a), h))))
        rows.append(row)
    for k in range(len(rows) - 1):
        for i in range(seg):
            bm.faces.new((rows[k][i], rows[k][(i + 1) % seg], rows[k + 1][(i + 1) % seg], rows[k + 1][i]))
    if profile[0][0] > 1e-4:
        bm.faces.new(list(reversed(rows[0])))
    if close_top and profile[-1][0] > 1e-4:
        bm.faces.new(rows[-1])
    rot = {"y": Matrix.Identity(3), "x": Matrix.Rotation(math.pi / 2, 3, "Y"), "z": Matrix.Rotation(-math.pi / 2, 3, "X")}[axis]
    c = g(*center)
    for v in bm.verts:
        v.co = rot @ v.co + c
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return smooth(_new_obj(name, bm, material), 60)


def grid_surface(name, nu, nv, fn, material, thickness=0.0):
    """Surface paramétrique : fn(u, v) -> point en coordonnées du jeu, u,v dans [0,1]."""
    bm = bmesh.new()
    rows = [[bm.verts.new(g(*fn(i / nu, j / nv))) for j in range(nv + 1)] for i in range(nu + 1)]
    for i in range(nu):
        for j in range(nv):
            bm.faces.new((rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = _new_obj(name, bm, material)
    if thickness > 0:
        md = ob.modifiers.new("sol", "SOLIDIFY")
        md.thickness = thickness
        md.offset = -1.0
        _apply(ob)
    return smooth(ob, 60)


def plane(name, center, w, h, material, facing="+z", uv=None):
    """Quad vertical ou horizontal : facing = direction de la normale dans le repère du jeu (+z, -z, +x, -x, +y)."""
    d = {"+z": (Vector((1, 0, 0)), Vector((0, 1, 0))), "-z": (Vector((-1, 0, 0)), Vector((0, 1, 0))),
         "+x": (Vector((0, 0, -1)), Vector((0, 1, 0))), "-x": (Vector((0, 0, 1)), Vector((0, 1, 0))),
         "+y": (Vector((1, 0, 0)), Vector((0, 0, -1))), "-y": (Vector((1, 0, 0)), Vector((0, 0, 1)))}[facing]
    a, b = d
    c = Vector(center)
    pts = [c - a * w / 2 - b * h / 2, c + a * w / 2 - b * h / 2, c + a * w / 2 + b * h / 2, c - a * w / 2 + b * h / 2]
    bm = bmesh.new()
    vs = [bm.verts.new(g(*p)) for p in pts]
    f = bm.faces.new(vs)
    ob = _new_obj(name, bm, material, uv)
    # UV pleine image (affiche, écran, étiquette)
    if uv == "full":
        me = ob.data
        lay = me.uv_layers.active or me.uv_layers.new(name="UVMap")
        for li, (uu, vv) in zip(range(4), [(0, 0), (1, 0), (1, 1), (0, 1)]):
            lay.data[li].uv = (uu, vv)
    return ob


def wall_with_holes(name, x0, x1, y0, y1, z, facing, holes, material):
    """Doublage de mur plan (en X, à profondeur z) percé de trous rectangulaires [(xa, xb, ya, yb)]."""
    xs = sorted(set([x0, x1] + [h[0] for h in holes] + [h[1] for h in holes]))
    ys = sorted(set([y0, y1] + [h[2] for h in holes] + [h[3] for h in holes]))
    bm = bmesh.new()
    for i in range(len(xs) - 1):
        for j in range(len(ys) - 1):
            cx, cy = (xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2
            if any(h[0] <= cx <= h[1] and h[2] <= cy <= h[3] for h in holes):
                continue
            q = [(xs[i], ys[j]), (xs[i + 1], ys[j]), (xs[i + 1], ys[j + 1]), (xs[i], ys[j + 1])]
            if facing < 0:
                q.reverse()
            bm.faces.new([bm.verts.new(g(px, py, z)) for (px, py) in q])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    return _new_obj(name, bm, material)


def side_wall_with_holes(name, z0, z1, y0, y1, x, facing, holes, material):
    """Même chose pour un mur perpendiculaire à X (trous [(za, zb, ya, yb)])."""
    zs = sorted(set([z0, z1] + [h[0] for h in holes] + [h[1] for h in holes]))
    ys = sorted(set([y0, y1] + [h[2] for h in holes] + [h[3] for h in holes]))
    bm = bmesh.new()
    for i in range(len(zs) - 1):
        for j in range(len(ys) - 1):
            cz, cy = (zs[i] + zs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2
            if any(h[0] <= cz <= h[1] and h[2] <= cy <= h[3] for h in holes):
                continue
            q = [(zs[i], ys[j]), (zs[i + 1], ys[j]), (zs[i + 1], ys[j + 1]), (zs[i], ys[j + 1])]
            if facing > 0:
                q.reverse()
            bm.faces.new([bm.verts.new(g(x, py, pz)) for (pz, py) in q])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    return _new_obj(name, bm, material)


# ---------- modèles Poly Haven ----------

def import_ph(asset, pos, yaw=0.0, scale=1.0, height=None, decimate=None, face=None, tex=512):
    """Importe un modèle Poly Haven (glTF 1k), le pose au sol en `pos` (jeu), tourné de `yaw` (radians, sens du jeu).
    height = hauteur voulue (met à l'échelle) ; face = 'auto' : tourne pour que l'avant (dossier opposé) regarde -Z du jeu."""
    path = os.path.join(PH, asset, asset + "_1k.gltf")
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == "MESH"]
    for o in new:
        o.select_set(o.type == "MESH")
    bpy.context.view_layer.objects.active = meshes[0]
    # applique les transformations des parents puis supprime les vides
    for o in meshes:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    for o in new:
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for o in meshes:
        for v in o.data.vertices:
            mn = Vector(map(min, mn, v.co)); mx = Vector(map(max, mx, v.co))
    s = scale
    if height is not None:
        s = height / max(1e-4, (mx.z - mn.z))
    ctr = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
    extra = 0.0
    if face == "auto":
        # le dossier (partie haute) est derrière : on veut l'avant vers -Z du jeu, c'est-à-dire +Y Blender
        hi = [v.co for o in meshes for v in o.data.vertices if v.co.z > mn.z + (mx.z - mn.z) * 0.75]
        if hi:
            cy = sum(p.y for p in hi) / len(hi)
            extra = 0.0 if cy < ctr.y else math.pi
    rot = Matrix.Rotation(yaw + extra, 3, "Z")
    for o in meshes:
        for v in o.data.vertices:
            v.co = rot @ ((v.co - ctr) * s) + g(*pos)
        o.data.update()
        o.name = asset
    for o in meshes:
        for m in o.data.materials:
            if m and m.use_nodes:
                for n in m.node_tree.nodes:
                    if n.type == "TEX_IMAGE" and n.image is not None:
                        n.image = shrink(n.image, tex if "diff" in n.image.name else min(tex, 256))
    if decimate:
        for o in meshes:
            md = o.modifiers.new("dec", "DECIMATE")
            md.ratio = decimate
            _apply(o)
    return meshes


# ---------- export ----------

def join_by_material(keep=()):
    """Regroupe tous les maillages qui partagent un matériau (moins d'appels de rendu). `keep` : objets laissés à part."""
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.name not in keep and not o.get("keep")]
    # sépare d'abord les objets à plusieurs matériaux
    for o in list(objs):
        if len(o.data.materials) > 1:
            bpy.ops.object.select_all(action="DESELECT")
            o.select_set(True)
            bpy.context.view_layer.objects.active = o
            bpy.ops.mesh.separate(type="MATERIAL")
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.name not in keep and not o.get("keep")]
    groups = {}
    for o in objs:
        key = o.data.materials[0].name if o.data.materials else "_"
        groups.setdefault(key, []).append(o)
    for key, lst in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for o in lst:
            o.select_set(True)
        bpy.context.view_layer.objects.active = lst[0]
        if len(lst) > 1:
            bpy.ops.object.join()
        lst[0].name = key


def export(name, selection=None):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    objs = selection if selection is not None else [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in objs:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                              export_image_format="WEBP", export_image_quality=82, export_materials="EXPORT",
                              export_animations=False, export_cameras=False, export_lights=False)
    tris = sum(len(o.data.polygons) for o in objs)
    print("EXPORT %s : %d objets, %d faces, %.1f Mo" % (name, len(objs), tris, os.path.getsize(path) / 1e6))
    return path
