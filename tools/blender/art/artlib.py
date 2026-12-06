# Outils communs de la bibliothèque cartoon (assets/art/*.glb) : matériaux sans texture aux noms de rôles
# (Mur, Cadre, Volet, Toit, Metal, Bois, Pierre, Verre…), formes arrondies, export.
# Les positions sont en coordonnées du jeu (X droite, Y haut, Z vers la rue / le joueur), comme proplib.
import sys, os, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "props"))
import bpy, bmesh
from mathutils import Vector, Matrix
import proplib as pl
from proplib import g, cyl, torus, lathe, plane, smooth, bevel, _new_obj
from proplib import box as _pl_box


def box(name, center, size, material, bev=0.004, seg=1, rot=None, uv=None):
    """Boîte chanfreinée (un seul cran de chanfrein : le décor de façade se compte en centaines d'exemplaires)."""
    return _pl_box(name, center, size, material, bev=bev, seg=seg, rot=rot, uv=uv)

ROOT = pl.ROOT
OUT = os.path.join(ROOT, "assets", "art")
os.makedirs(OUT, exist_ok=True)
pl.OUT = OUT


def C(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


# couleurs de base des rôles (la palette du jeu les remplace à l'import : art_style.gd)
BASE = {
    "Mur": C("#F1E1C0"), "Cadre": C("#F6F2EA"), "Volet": C("#2F7F86"), "Toit": C("#4B5B75"), "Metal": C("#26272D"),
    "Bois": C("#C99A63"), "Pierre": C("#C9BFAE"), "Enseigne": C("#2D4170"), "Terre": C("#7B5B45"), "Feuille": C("#5FA55B"),
    "Fleur": C("#E86C95"), "Tronc": C("#7A5237"), "Mobilier": C("#2F4B40"), "Tissu": C("#D77A52"), "Peau": C("#E9B88F"),
}


def M(name, color=None, rough=0.9, metal=0.0, emit=None, strength=1.0, alpha=1.0, double=False):
    col = color if color is not None else BASE.get(name.split(".")[0], (0.8, 0.8, 0.8))
    if name.startswith("Verre"):
        return pl.mat(name, color=C("#BFE3F2"), rough=0.05, alpha=0.3, double=True)
    return pl.mat(name, color=col, rough=rough, metal=metal, emit=emit, emit_strength=strength, alpha=alpha, double=double, uv=1.0)


def ball(name, center, radii, material, seg=14, ring=9, rot=None):
    """Ellipsoïde (rayons rx, ry, rz dans le repère du jeu)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=ring, radius=1.0)
    s = Vector((radii[0], radii[2], radii[1]))
    for v in bm.verts:
        v.co = Vector((v.co.x * s.x, v.co.y * s.y, v.co.z * s.z))
    if rot is not None:
        from mathutils import Euler
        m = Euler((rot[0], -rot[2], rot[1]), "XYZ").to_matrix()
        for v in bm.verts:
            v.co = m @ v.co
    c = g(*center)
    for v in bm.verts:
        v.co += c
    ob = _new_obj(name, bm, material, 1.0)
    return smooth(ob, 80)


def bar(name, a, b, radius, material, verts=10):
    """Cylindre entre deux points du jeu."""
    pa, pb = Vector(g(*a)), Vector(g(*b))
    d = pb - pa
    L = d.length
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=verts, radius1=radius, radius2=radius, depth=L)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (pa + pb) / 2
    for v in bm.verts:
        v.co = q @ v.co + mid
    ob = _new_obj(name, bm, material, 1.0)
    return smooth(ob, 60)


def finish_and_export(name, tint_ok=True):
    """Regroupe par matériau, exporte assets/art/<name>.glb, affiche le bilan."""
    pl.join_by_material()
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    return pl.export(name, objs)
