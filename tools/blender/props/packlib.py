# Emballages et produits générés (boîtes, conserves, bouteilles, pains, tasses) : textures dessinées avec Pillow, noms de produits fictifs.
import bpy, bmesh, math, os, random
from mathutils import Vector
from proplib import g, _new_obj, mat, CACHE, torus, lathe, cyl, box
from phlib import placed

BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
REG = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"


def _rgb(c):
    return tuple(int(max(0, min(1, v)) * 255) for v in c[:3])


def _fit(font, text, maxw, size):
    from PIL import ImageFont
    while size > 8 and ImageFont.truetype(font, size).getlength(text) > maxw:
        size -= 2
    return ImageFont.truetype(font, size)


def _path(key):
    return os.path.join(CACHE, key + ".png")


# ---------- peintres ----------

def paint_box(key, title, sub, col, motif="wave", W=256, H=340):
    """Face avant d'une boîte de produit + bande latérale (moitié couleur, moitié carton)."""
    path = _path(key)
    if not os.path.exists(path):
        from PIL import Image, ImageDraw
        c = _rgb(col)
        dark = tuple(int(v * 0.6) for v in c)
        light = tuple(min(255, int(v * 0.4 + 150)) for v in c)
        im = Image.new("RGB", (W + 32, H), (246, 242, 232))
        d = ImageDraw.Draw(im)
        d.rectangle([W, 0, W + 15, H], fill=c)
        d.rectangle([0, 0, W - 1, 96], fill=c)
        d.rectangle([0, H - 52, W - 1, H], fill=dark)
        d.text((W / 2, 50), title, font=_fit(BOLD, title, W - 28, 44), fill=(255, 255, 255), anchor="mm")
        cx, cy = W // 2, 195
        if motif == "wave":
            for k in range(4):
                d.arc([cx - 70, cy - 30 + k * 16, cx + 70, cy + 30 + k * 16], 200, 340, fill=dark, width=6)
        elif motif == "sun":
            d.ellipse([cx - 48, cy - 48, cx + 48, cy + 48], fill=light, outline=dark, width=4)
            for a in range(0, 360, 30):
                d.line([cx + 58 * math.cos(math.radians(a)), cy + 58 * math.sin(math.radians(a)),
                        cx + 76 * math.cos(math.radians(a)), cy + 76 * math.sin(math.radians(a))], fill=dark, width=5)
        elif motif == "leaf":
            d.ellipse([cx - 30, cy - 62, cx + 30, cy + 62], fill=light, outline=dark, width=4)
            d.line([cx, cy - 62, cx, cy + 62], fill=dark, width=4)
        else:
            d.ellipse([cx - 56, cy - 40, cx + 56, cy + 40], fill=light, outline=dark, width=4)
            d.ellipse([cx - 30, cy - 18, cx + 30, cy + 18], fill=c)
        d.text((W / 2, H - 26), sub, font=_fit(REG, sub, W - 20, 18), fill=(255, 255, 255), anchor="mm")
        im.save(path)
    return path


def paint_label(key, title, sub, body, label_bg=(0.96, 0.94, 0.88), ink=(0.12, 0.1, 0.1), accent=(0.8, 0.15, 0.1), W=512, H=256, lid=None):
    """Étiquette qui fait le tour d'une conserve, d'une bouteille ou d'un bocal ; l'avant est au milieu de l'image."""
    path = _path(key)
    if not os.path.exists(path):
        from PIL import Image, ImageDraw
        im = Image.new("RGB", (W, H), _rgb(body))
        d = ImageDraw.Draw(im)
        d.rectangle([W * 0.18, H * 0.14, W * 0.82, H * 0.86], fill=_rgb(label_bg))
        d.rectangle([W * 0.18, H * 0.14, W * 0.82, H * 0.3], fill=_rgb(accent))
        d.rectangle([W * 0.18, H * 0.76, W * 0.82, H * 0.86], fill=_rgb(accent))
        d.text((W / 2, H * 0.5), title, font=_fit(BOLD, title, W * 0.34, 46), fill=_rgb(ink), anchor="mm")
        d.text((W / 2, H * 0.66), sub, font=_fit(REG, sub, W * 0.32, 22), fill=_rgb(ink), anchor="mm")
        d.ellipse([W / 2 - 14, H * 0.2 - 12, W / 2 + 14, H * 0.2 + 12], outline=(255, 255, 255), width=3)
        im.save(path)
    return path


def paint_crust(key, base, slash=True, seeds=False, W=256, H=512):
    """Croûte de pain : dégradé, grain, pâtons et entailles (u : tour, v : longueur)."""
    path = _path(key)
    if not os.path.exists(path):
        from PIL import Image, ImageDraw, ImageChops
        rnd = random.Random(key)
        im = Image.new("RGB", (W, H), _rgb(base))
        noise = Image.effect_noise((W, H), 38).convert("RGB")
        im = ImageChops.blend(im, ImageChops.multiply(im, noise), 0.3)
        im = im.point(lambda v: min(255, int(v * 1.3)))
        d = ImageDraw.Draw(im)
        for y in range(0, H, 2):                                                # extrémités plus cuites
            k = abs(y / H - 0.5) * 2
            d.line([0, y, W, y], fill=(int(60 * k ** 3), int(30 * k ** 3), 0))
        im = ImageChops.subtract(im, Image.new("RGB", (W, H), (0, 0, 0))) if False else im
        d = ImageDraw.Draw(im)
        if slash:
            lc = tuple(min(255, int(v * 1.35 + 40)) for v in _rgb(base))
            for k in range(6):
                y = H * (0.12 + k * 0.15)
                d.line([W * 0.38, y + 26, W * 0.62, y - 18], fill=lc, width=7)
                d.line([W * 0.38, y + 30, W * 0.62, y - 14], fill=tuple(int(v * 0.45) for v in _rgb(base)), width=3)
        if seeds:
            for _ in range(240):
                x, y = rnd.uniform(0, W), rnd.uniform(0, H)
                d.ellipse([x, y, x + 4, y + 2], fill=(235, 215, 150))
        for _ in range(600):                                                    # farine
            x, y = rnd.uniform(0, W), rnd.uniform(0, H)
            d.point([x, y], fill=(245, 235, 215))
        im.save(path)
    return path


def paint_board(key, heading, lines, W=512, H=384, bg=(0.1, 0.14, 0.12), ink=(0.95, 0.95, 0.9)):
    """Ardoise ou menu : titre souligné, puis lignes « produit ........ prix »."""
    path = _path(key)
    if not os.path.exists(path):
        from PIL import Image, ImageDraw
        im = Image.new("RGB", (W, H), _rgb(bg))
        d = ImageDraw.Draw(im)
        d.rectangle([6, 6, W - 7, H - 7], outline=(150, 110, 70), width=10)
        d.text((W / 2, 52), heading, font=_fit(SERIF, heading, W - 90, 46), fill=_rgb(ink), anchor="mm")
        d.line([60, 86, W - 60, 86], fill=_rgb(ink), width=3)
        step = (H - 150) / max(1, len(lines))
        for i, (name, price) in enumerate(lines):
            y = 128 + i * step
            d.text((50, y), name, font=_fit(REG, name, W - 200, 28), fill=_rgb(ink), anchor="lm")
            d.text((W - 50, y), price, font=_fit(BOLD, price, 110, 28), fill=(240, 205, 120), anchor="rm")
        im.save(path)
    return path


# ---------- géométrie texturée ----------

def atlas_box(name, material, x, y, z, w, h, d, fw, yaw=0.0, tilt=0.0):
    """Boîte debout (base au centre en x, y, z) : face avant (+z) = [0, fw] de l'image, côtés = moitié gauche de la bande, reste = moitié droite."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        px, py, pz = v.co.x * w, v.co.y * d, v.co.z * h + h / 2
        py, pz = py * math.cos(tilt) - pz * math.sin(tilt), py * math.sin(tilt) + pz * math.cos(tilt)
        px, py = px * math.cos(yaw) - py * math.sin(yaw), px * math.sin(yaw) + py * math.cos(yaw)
        v.co = Vector((px, py, pz + d / 2 * abs(math.sin(tilt)))) + g(x, y, z)
    ob = _new_obj(name, bm, material, "full")
    me = ob.data
    lay = me.uv_layers.active or me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        n = poly.normal
        front = n.y < -0.5 and abs(n.x) < 0.6
        for li in poly.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co - g(x, y, z)
            if front:
                u = (co.x * math.cos(-yaw) - co.y * math.sin(-yaw)) / w + 0.5
                lay.data[li].uv = (min(1.0, max(0.0, u)) * fw, min(1.0, max(0.0, co.z / h)))
            elif abs(n.x) > 0.6:
                lay.data[li].uv = (fw + 0.25 * (1 - fw), 0.5)
            else:
                lay.data[li].uv = (fw + 0.75 * (1 - fw), 0.5)
    return ob


def _wrap_uv(me, center, rz_or_h, zbase, front_axis_sign=-1.0, side_only=True, cap_uv=(0.02, 0.5)):
    lay = me.uv_layers.active or me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        us, vs = [], []
        for li in poly.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co - center
            us.append(math.atan2(co.x, -co.y) / math.tau + 0.5)
            vs.append(min(1.0, max(0.0, (co.z - zbase) / rz_or_h)))
        horizontal_cap = abs(poly.normal.z) > 0.85
        if max(us) - min(us) > 0.5:
            us = [u + 1.0 if u < 0.5 else u for u in us]
        for k, li in enumerate(poly.loop_indices):
            lay.data[li].uv = cap_uv if horizontal_cap else (us[k], vs[k])


def label_cyl(name, material, x, y, z, r, h, r2=None, seg=24):
    """Cylindre (conserve, bocal, corps de bouteille) : le matériau est enroulé autour, l'avant à la rue (+z)."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=r2 if r2 is not None else r, depth=h)
    c = g(x, y + h / 2, z)
    for v in bm.verts:
        v.co += c
    ob = _new_obj(name, bm, material, "full")
    _wrap_uv(ob.data, c, h, -h / 2)
    for p in ob.data.polygons:
        p.use_smooth = abs(p.normal.z) < 0.85
    return ob


def ellipsoid(name, material, x, y, z, rx, ry, rz, seg=18, rings=12, yaw=0.0, tilt=0.0, tilt_axis="x", blunt=0):
    """Ellipsoïde (pain, boule) : centre en (x, y + rz, z) ; rz = demi-hauteur (axe vertical avant inclinaison)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    c0 = g(x, y + rz, z)
    for v in bm.verts:
        ux, uy, uz = v.co.x, v.co.y, v.co.z
        rho = math.hypot(ux, uy)
        if blunt and rho > 1e-6:                                              # bouts arrondis plutôt que pointus (pain, baguette)
            f = (1.0 - abs(uz) ** blunt) ** (1.0 / blunt) / rho
            ux, uy = ux * f, uy * f
        p = Vector((ux * rx, uy * ry, uz * rz))
        if tilt:
            ca, sa = math.cos(tilt), math.sin(tilt)
            p = Vector((p.x, p.y * ca - p.z * sa, p.y * sa + p.z * ca)) if tilt_axis == "x" else Vector((p.x * ca + p.z * sa, p.y, -p.x * sa + p.z * ca))
        p = Vector((p.x * math.cos(yaw) - p.y * math.sin(yaw), p.x * math.sin(yaw) + p.y * math.cos(yaw), p.z))
        v.co = p + c0
    ob = _new_obj(name, bm, material, "full")
    me = ob.data
    lay = me.uv_layers.active or me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        us, vs = [], []
        for li in poly.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co - c0
            if tilt or yaw:
                ca, sa = math.cos(-yaw), math.sin(-yaw)
                co = Vector((co.x * ca - co.y * sa, co.x * sa + co.y * ca, co.z))
                if tilt:
                    cb, sb = math.cos(-tilt), math.sin(-tilt)
                    co = Vector((co.x, co.y * cb - co.z * sb, co.y * sb + co.z * cb)) if tilt_axis == "x" else Vector((co.x * cb + co.z * sb, co.y, -co.x * sb + co.z * cb))
            us.append(math.atan2(co.x / rx, -co.y / ry) / math.tau + 0.5)
            vs.append(min(1.0, max(0.0, (co.z / rz + 1) / 2)))
        if max(us) - min(us) > 0.5:
            us = [u + 1.0 if u < 0.5 else u for u in us]
        for k, li in enumerate(poly.loop_indices):
            lay.data[li].uv = (us[k], vs[k])
        poly.use_smooth = True
    return ob


# ---------- produits ----------
BOXES = [("PÂTES", "Coquillettes · 500 g", (0.93, 0.75, 0.15), "wave"), ("RIZ", "Basmati · 1 kg", (0.2, 0.5, 0.35), "leaf"),
         ("CÉRÉALES", "Miel et amande", (0.9, 0.4, 0.12), "sun"), ("BISCUITS", "Pur beurre · 200 g", (0.15, 0.35, 0.7), "oval"),
         ("THÉ VERT", "20 sachets", (0.2, 0.55, 0.3), "leaf"), ("CAFÉ", "Moulu · 250 g", (0.45, 0.2, 0.12), "oval"),
         ("SUCRE", "Poudre · 1 kg", (0.35, 0.55, 0.85), "wave"), ("FARINE", "T55 · 1 kg", (0.8, 0.6, 0.3), "wave"),
         ("CHOCOLAT", "Noir 70 %", (0.4, 0.15, 0.12), "oval"), ("LAIT", "Demi-écrémé · 1 L", (0.2, 0.45, 0.85), "sun")]
CANS = [("TOMATES", "pelées", (0.85, 0.15, 0.1)), ("HARICOTS", "verts extra-fins", (0.2, 0.55, 0.25)), ("MAÏS", "doux", (0.95, 0.8, 0.15)),
        ("THON", "à l'huile", (0.15, 0.35, 0.65)), ("SARDINES", "au citron", (0.9, 0.5, 0.1)), ("PETITS POIS", "extra-fins", (0.4, 0.65, 0.2))]
JARS = [("CONFITURE", "Fraise", (0.8, 0.1, 0.2)), ("MIEL", "de fleurs", (0.9, 0.62, 0.1)), ("MOUTARDE", "de Dijon", (0.85, 0.7, 0.2))]
BOTTLES = [("HUILE", "d'olive vierge", (0.35, 0.4, 0.1), (0.5, 0.65, 0.15)), ("JUS", "d'orange", (0.95, 0.55, 0.1), (0.95, 0.55, 0.1)),
           ("EAU", "minérale", (0.75, 0.88, 0.95), (0.2, 0.5, 0.8)), ("CIDRE", "brut de Bretagne", (0.25, 0.15, 0.05), (0.8, 0.6, 0.1)),
           ("PASTIS", "51 · 70 cl", (0.1, 0.3, 0.12), (0.9, 0.75, 0.1)), ("VIN", "Rouge 2019", (0.15, 0.07, 0.07), (0.6, 0.1, 0.15)),
           ("WHISKY", "Single malt", (0.4, 0.22, 0.05), (0.15, 0.15, 0.15))]


@placed()
def product_box(x, y, z, i, w=None, h=None, d=None, yaw=0.0):
    t, s, c, m = BOXES[i % len(BOXES)]
    mt = mat("Prod_%s" % t, image=paint_box("prod_%s" % t, t, s, c, m), rough=0.5)
    return atlas_box("paquet", mt, x, y, z, w or 0.11, h or 0.22, d or 0.07, 256 / 288.0, yaw)


@placed()
def can(x, y, z, i, r=0.037, h=0.11):
    t, s, c = CANS[i % len(CANS)]
    mt = mat("Conserve_%s" % t, image=paint_label("cons_%s" % t, t, s, (0.72, 0.73, 0.75), accent=c), rough=0.3, metal=0.6)
    return label_cyl("conserve", mt, x, y, z, r, h, seg=20)


@placed()
def jar(x, y, z, i, r=0.04, h=0.09):
    t, s, c = JARS[i % len(JARS)]
    mt = mat("Bocal_%s" % t, image=paint_label("bocal_%s" % t, t, s, (0.8, 0.82, 0.8), accent=c), rough=0.25)
    label_cyl("bocal", mt, x, y, z, r, h, seg=20)
    cyl("couvercle", (x, y + h + 0.01, z), r * 1.02, 0.02, mat("Couvercle_%d" % (i % 3), color=(0.8, 0.1, 0.15) if i % 2 else (0.9, 0.78, 0.3), rough=0.35, metal=0.5), "y", 20)


@placed()
def bottle(x, y, z, i, h=0.26, r=0.04):
    t, s, glass, acc = BOTTLES[i % len(BOTTLES)]
    mt = mat("Bouteille_%s" % t, image=paint_label("bout_%s" % t, t, s, glass, accent=acc), rough=0.2)
    hb = h * 0.62
    label_cyl("bouteille", mt, x, y, z, r, hb, seg=20)
    gm = mat("Verre_%s" % t, color=glass, rough=0.15)
    cyl("epaule", (x, y + hb + 0.02, z), r * 0.6, 0.04, gm, "y", 20, r2=r)
    cyl("goulot", (x, y + hb + 0.07, z), r * 0.36, h - hb - 0.03, gm, "y", 14)
    cyl("capsule", (x, y + h - 0.012, z), r * 0.4, 0.03, mat("Capsule_%d" % (i % 3), color=(0.75, 0.62, 0.2) if i % 2 else (0.12, 0.12, 0.12), rough=0.35, metal=0.5), "y", 14)


@placed()
def cup(x, y, z, scale=1.0, col=(0.96, 0.95, 0.92), coffee=True):
    """Tasse sur sa soucoupe, anse vers +x."""
    s = scale
    white = mat("Porcelaine_%02d" % int(col[0] * 99), color=col, rough=0.15)
    lathe("soucoupe", (x, y, z), [(0.0, 0.0), (0.045 * s, 0.0), (0.052 * s, 0.012 * s), (0.044 * s, 0.014 * s), (0.0, 0.008 * s)], white, 22)
    lathe("tasse", (x, y + 0.008 * s, z), [(0.0, 0.0), (0.02 * s, 0.0), (0.033 * s, 0.045 * s), (0.036 * s, 0.058 * s), (0.032 * s, 0.058 * s), (0.0, 0.012 * s)], white, 22)
    if coffee:
        cyl("cafe", (x, y + 0.008 * s + 0.047 * s, z), 0.031 * s, 0.002, mat("Cafe_noir", color=(0.1, 0.05, 0.02), rough=0.1), "y", 20)
    torus("anse", (x + 0.036 * s, y + 0.038 * s, z), 0.014 * s, 0.004 * s, white, "z", 14, 8)
