extends RefCounted
# Système d'interface « Quai » (Plein Sud, direction artistique v2) : seule porte d'entrée pour les couleurs, polices,
# espacements, formes et états de l'interface. Valeurs de la maquette « 5a Quai » (base 1280×720).
# Signalétique de transport : panneaux à coins coupés, filet sodium à gauche, pastilles de ligne, chevrons de direction.
# Un seul accent (le sodium) ; le rouge veut dire danger et rien d'autre ; l'orange « attention » s'accompagne d'un œil et d'une hachure.

# ---------- fonds ----------
const BG_SOLID := Color("#0E1117")          # écrans plein cadre, menus
const BG_PANEL := Color("#161B23EB")        # panneau posé sur la 3D, 92 %
const BG_RAISED := Color("#212833")         # cartes, survol, pastilles d'icône
const BG_SUNKEN := Color("#0B0D11")         # pistes de jauge, champs de saisie
const BG_DEEP := Color("#07080A")           # interstice du focus, cadre du téléphone
const SCRIM := Color("#07080AB8")           # voile derrière une modale
const BORDER := Color("#3A4352")            # filets, séparateurs
const BORDER_STRONG := Color("#6B7382")     # contour d'un bouton secondaire

# ---------- texte ----------
const TEXT := Color("#EEF0F4")
const TEXT_2 := Color("#B3BAC6")            # secondaire
const TEXT_3 := Color("#8E96A4")            # discret, légendes
const TEXT_DISABLED := Color("#5A6170")
const TEXT_OUTLINE := Color("#000000B8")    # contour du texte posé sur la 3D (noir 72 %)

# ---------- accent sodium ----------
const ACCENT := Color("#F5B840")            # action principale, focus, argent positif
const ACCENT_HOVER := Color("#FFC85C")
const ACCENT_PRESSED := Color("#D99A22")
const ACCENT_TINT := Color("#F5B84024")
const ON_ACCENT := Color("#1A1408")
const FOCUS_GAP := BG_DEEP

# ---------- signal ----------
const ALERT := Color("#FF6B5E")             # danger : police, dette. Jamais décoratif.
const WARN := Color("#FF8F3F")              # attention : toujours avec un œil et une hachure
const OK := Color("#8FD19E")                # succès
const STAMINA := Color("#6CA6E0")
const STAMINA_OUT := Color("#FF8F3F")

# ---------- papier (documents dans le jeu) ----------
const PAPER := Color("#EAE5D9")
const PAPER_INK := Color("#23211D")
const PAPER_INK_2 := Color("#5A554B")
const PAPER_STAMP := Color("#A8352A")

# ---------- lignes de métro inventées (pastilles) ----------
const LINE_A := Color("#6CA6E0")
const LINE_B := Color("#C9A3E6")

# ---------- anciens noms (gardés pour le code existant) ----------
const BG := BG_PANEL
const DIM := TEXT_2
const FAINT := TEXT_3

# ---------- typographie (px à 1280×720) ----------
const FONT_SIGNAGE := "res://assets/fonts/BarlowCondensed-SemiBold.ttf"
const FONT_SIGNAGE_BOLD := "res://assets/fonts/BarlowCondensed-Bold.ttf"
const FONT_BODY := "res://assets/fonts/AtkinsonHyperlegible-Regular.ttf"
const FONT_BODY_BOLD := "res://assets/fonts/AtkinsonHyperlegible-Bold.ttf"
const FONT_MONO := "res://assets/fonts/IBMPlexMono-Medium.ttf"
const FONT_ICONS := "res://assets/fonts/tabler-icons.ttf"      # Tabler Icons (licence MIT)
const FS_CAPTION := 15      # minimum absolu
const FS_SMALL := 17
const FS_BODY := 20
const FS_LEAD := 24
const FS_TITLE := 32
const FS_DISPLAY := 44
const FS_HERO := 64

# ---------- espacements, formes, bordures ----------
const SP_4 := 4
const SP_8 := 8
const SP_12 := 12
const SP_16 := 16
const SP_24 := 24
const SP_32 := 32
const SP_48 := 48
const SP_64 := 64
const MARGIN := 24
const R_NONE := 0
const R_SM := 4
const R_MD := 8             # taille du coin coupé d'un bouton ou d'une carte
const R_PILL := 999
const CUT := 12             # coin coupé d'un panneau
const FILET := 3            # filet sodium à gauche d'un panneau
const BORDER_W := 1
const FOCUS_GAP_W := 2
const FOCUS_RING_W := 3
const TARGET_H := 48        # hauteur minimale d'une cible
const CHEVRON_PAD := 40     # marge gauche des choix : place du chevron « › » de sélection
const TEXT_OUTLINE_SIZE := 4
const SHADOW_PANEL := Color(0, 0, 0, 0)         # pas d'ombre portée : à plat
const SHADOW_PANEL_SIZE := 0
const SHADOW_PANEL_OFFSET := Vector2(0, 0)

# ---------- mouvement (secondes) : TRANS_CUBIC + EASE_OUT, pas de rebond ----------
const T_FAST := 0.12
const T_BASE := 0.20
const T_SLOW := 0.32

# ---------- icônes (Tabler Icons : nom -> point de code) ----------
const ICONS := {
	"chevron-right": 0xea61, "chevrons-right": 0xea65, "chevrons-down": 0xea63, "chevron-left": 0xea60, "lock": 0xeae2, "alert-triangle": 0xea06,
	"eye": 0xea9a, "urgent": 0xeb48, "key": 0xeac7, "clock": 0xea70, "heart": 0xeabe, "heart-filled": 0xf67c, "run": 0xec82, "inbox": 0xeac4,
	"layout-dashboard": 0xf02c, "target": 0xeb35, "message": 0xeaef, "users": 0xebf2, "package": 0xeaff, "building-bank": 0xebe2, "antenna-bars-3": 0xecc9,
	"battery-2": 0xea30, "gamepad": 0xf1d2, "keyboard": 0xebd6, "settings": 0xeb20, "play": 0xed46, "folder-open": 0xfaf7, "door-exit": 0xef4d, "x": 0xeb55,
	"check": 0xea5e, "back": 0xeb77, "plus": 0xeb0b, "volume": 0xeb51, "save": 0xeb62, "trash": 0xeb41, "refresh": 0xeb13, "map-pin": 0xeae8, "map": 0xeae9,
	"cart": 0xeb25, "coin": 0xeb82, "hanger": 0xee9a, "shirt": 0xec0a, "plant": 0xed50, "leaf": 0xed4f, "bus": 0xebe4, "train": 0xed96, "car": 0xebbb,
	"camera": 0xea54, "photo": 0xeb0a, "info": 0xeac5, "arrow-left": 0xea19, "arrow-right": 0xea1f, "phone": 0xeb09, "shield": 0xeb24, "alert": 0xea05,
	"bolt": 0xea38, "adjustments": 0xea03, "desktop": 0xea89, "headphones": 0xeabd, "mouse": 0xeaf9, "wallet": 0xeb75, "cash": 0xea55, "receipt": 0xedfd,
	"calendar": 0xea53, "sun": 0xeb30, "moon": 0xeaf8, "pause": 0xed45, "power": 0xeb0d, "logout": 0xeba8, "home": 0xeac1, "user": 0xeb4d, "backspace": 0xea2d,
	"arrow-up": 0xea25, "arrow-down": 0xea16, "palette": 0xeb01, "eye-off": 0xecf0, "lock-open": 0xeae1, "smile": 0xeaf7, "walk": 0xec87, "bed": 0xeb5c,
}

static var _theme: Theme
static var _fonts := {}
static var _tex := {}


# ---------- polices ----------

static func font(path: String, spacing := 0) -> Font:
	var key := "%s|%d" % [path, spacing]
	if _fonts.has(key):
		return _fonts[key]
	var f: Font = load(path) as Font
	if f == null:
		f = ThemeDB.fallback_font
	if spacing != 0:
		var v := FontVariation.new()
		v.base_font = f
		v.spacing_glyph = spacing
		f = v
	_fonts[key] = f
	return f


static func signage_font() -> Font:
	return font(FONT_SIGNAGE, 1)


static func signage_bold() -> Font:
	return font(FONT_SIGNAGE_BOLD, 1)


static func body_font(bold := false) -> Font:
	return font(FONT_BODY_BOLD if bold else FONT_BODY)


static func mono_font() -> Font:
	return font(FONT_MONO)


static func icon_font() -> Font:
	return font(FONT_ICONS)


static func icon_char(name: String) -> String:
	return String.chr(int(ICONS.get(name, 0xea06)))


static func icon(name: String, size := FS_BODY, color := TEXT) -> Label:
	# pictogramme monochrome (grille 24 px, trait 2 px) : un Label dans la police Tabler
	var l := Label.new()
	l.text = icon_char(name)
	l.add_theme_font_override("font", icon_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ---------- boîtes : coins coupés (StyleBoxFlat, corner_detail 1 = un seul segment, donc un biseau) ----------

static func cut_box(bg: Color, cut_tl := 0, cut_tr := 0, cut_br := 0, cut_bl := 0, pad := Vector2(14, 8)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_detail = 1
	s.corner_radius_top_left = cut_tl
	s.corner_radius_top_right = cut_tr
	s.corner_radius_bottom_right = cut_br
	s.corner_radius_bottom_left = cut_bl
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	s.anti_aliasing = false
	return s


static func box(bg: Color, border := Color(0, 0, 0, 0), radius := R_MD, bw := BORDER_W, pad := Vector2(14, 8)) -> StyleBoxFlat:
	# boîte standard : coin supérieur droit coupé (boutons, champs, cartes). `radius` = taille de la coupe (999 : pastille ronde).
	var s := cut_box(bg, 0, 0 if radius >= R_PILL else radius, 0, 0, pad)
	if radius >= R_PILL:
		s.corner_detail = 8
		s.set_corner_radius_all(radius)
		s.anti_aliasing = true
	if border.a > 0.0:
		s.set_border_width_all(bw)
		s.border_color = border
	return s


static func panel_box(bg := BG_PANEL, border := BORDER, radius := R_MD, pad := Vector2(SP_24, SP_16)) -> StyleBoxFlat:
	# panneau : coins coupés en haut à droite et en bas à gauche, filet sodium à gauche (le `border` reçu est ignoré : à plat)
	var cut := clampi(int(radius * 1.5), 6, 14)
	var s := cut_box(bg, 0, cut, 0, cut, pad)
	s.border_width_left = FILET
	s.border_color = ACCENT
	s.content_margin_left = pad.x + FILET
	return s


static func panel_plain(bg := BG_PANEL, cut := CUT, pad := Vector2(SP_16, SP_12), filet := ACCENT) -> StyleBoxFlat:
	var s := cut_box(bg, 0, cut, 0, cut, pad)
	if filet.a > 0.0:
		s.border_width_left = FILET
		s.border_color = filet
		s.content_margin_left = pad.x + FILET
	return s


static func focus_box(radius := R_MD) -> StyleBox:
	# focus = double anneau : 2 px de noir collé à l'élément, puis 3 px de sodium, en suivant le coin coupé
	return RingBox.new(radius)


class RingBox extends StyleBox:
	var gap: StyleBoxFlat
	var ring: StyleBoxFlat

	func _init(cut := R_MD) -> void:
		gap = StyleBoxFlat.new()
		gap.draw_center = false
		gap.corner_detail = 1
		gap.set_border_width_all(FOCUS_GAP_W)
		gap.border_color = FOCUS_GAP
		gap.corner_radius_top_right = cut + FOCUS_GAP_W
		gap.set_expand_margin_all(FOCUS_GAP_W)
		ring = StyleBoxFlat.new()
		ring.draw_center = false
		ring.corner_detail = 1
		ring.set_border_width_all(FOCUS_RING_W)
		ring.border_color = ACCENT
		ring.corner_radius_top_right = cut + FOCUS_GAP_W + FOCUS_RING_W
		ring.set_expand_margin_all(FOCUS_GAP_W + FOCUS_RING_W)

	var chevron := Color(0, 0, 0, 0)    # si visible : « › » devant le choix sélectionné

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		ring.draw(to_canvas_item, rect)
		gap.draw(to_canvas_item, rect)
		if chevron.a > 0.0:
			draw_chevron(to_canvas_item, rect, chevron)

	static func draw_chevron(ci: RID, rect: Rect2, color: Color) -> void:
		# indicateur de sélection : chevron « › » dans la marge gauche (CHEVRON_PAD), centré verticalement
		var h := clampf(rect.size.y * 0.24, 9.0, 14.0)
		var x := rect.position.x + SP_16
		var y := rect.position.y + rect.size.y * 0.5
		var pts := PackedVector2Array([Vector2(x, y - h * 0.5), Vector2(x + h * 0.5, y), Vector2(x, y + h * 0.5)])
		RenderingServer.canvas_item_add_polyline(ci, pts, PackedColorArray([color]), 2.5, true)


static func chevron_focus(radius := R_MD, color := ON_ACCENT) -> StyleBox:
	var r := RingBox.new(radius)
	r.chevron = color
	return r


class HatchBox extends StyleBox:
	# fond plein + hachure à 45° (états « désactivé » et « attention »)
	var base: StyleBoxFlat
	var line_color := Color(1, 1, 1, 0.05)
	var period := 11.3
	var width := 2.0

	func _init(bg: Color, cut := R_MD, pad := Vector2(SP_16, SP_12), line := Color(1, 1, 1, 0.05), border := Color(0, 0, 0, 0)) -> void:
		base = StyleBoxFlat.new()
		base.bg_color = bg
		base.corner_detail = 1
		base.corner_radius_top_right = cut
		if border.a > 0.0:
			base.set_border_width_all(2)
			base.border_color = border
		line_color = line
		content_margin_left = pad.x
		content_margin_right = pad.x
		content_margin_top = pad.y
		content_margin_bottom = pad.y

	func _draw(ci: RID, rect: Rect2) -> void:
		base.draw(ci, rect)
		var x := -rect.size.y
		while x < rect.size.x:
			# segment « / » de (x, bas) à (x + h, haut), rogné au rectangle
			var a := Vector2(x, rect.size.y)
			var b := Vector2(x + rect.size.y, 0.0)
			if a.x < 0.0:
				a = Vector2(0.0, rect.size.y + a.x)
			if b.x > rect.size.x:
				b = Vector2(rect.size.x, b.y + (b.x - rect.size.x))
			if a.y >= 0.0 and b.y <= rect.size.y and a.x <= rect.size.x and b.x >= 0.0:
				RenderingServer.canvas_item_add_line(ci, rect.position + a, rect.position + b, line_color, width)
			x += period


class PolyBox extends StyleBox:
	# parallélogramme plein (bandeaux de titre, étiquette « POURSUIVI ») : coupe en biais à droite (et à gauche si `lean_left`)
	var color := ACCENT
	var lean := 12.0
	var lean_left := false

	func _init(c := ACCENT, l := 12.0, ll := false, pad := Vector2(14, 6)) -> void:
		color = c
		lean = l
		lean_left = ll
		content_margin_left = pad.x
		content_margin_right = pad.x + l
		content_margin_top = pad.y
		content_margin_bottom = pad.y

	func _draw(ci: RID, rect: Rect2) -> void:
		var p := rect.position
		var s := rect.size
		var pts := PackedVector2Array([p + Vector2(lean if lean_left else 0.0, 0), p + Vector2(s.x, 0), p + Vector2(s.x - lean, s.y), p + Vector2(0, s.y)])
		RenderingServer.canvas_item_add_polygon(ci, pts, PackedColorArray([color]))


# ---------- textures générées (case à cocher, poignée de curseur) ----------

static func _fill_shape(img: Image, inset: int, cut: int, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(inset, h - inset):
		for x in range(inset, w - inset):
			if x - (w - 1 - inset - cut) > (y - inset):
				continue                              # coin supérieur droit coupé
			img.set_pixel(x, y, col)


static func check_texture(checked: bool, size := 26) -> Texture2D:
	var key := "check_%s_%d" % [checked, size]
	if _tex.has(key):
		return _tex[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_shape(img, 0, 7, BORDER_STRONG if not checked else ACCENT)
	_fill_shape(img, 2, 5, BG_SUNKEN if not checked else ACCENT)
	if checked:
		var pts := [Vector2(6, 13), Vector2(11, 18), Vector2(20, 8)]
		for k in range(2):
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			for i in range(0, 41):
				var q := a.lerp(b, i / 40.0)
				for dx in range(-1, 2):
					for dy in range(-1, 2):
						var px := int(q.x) + dx
						var py := int(q.y) + dy
						if px >= 0 and py >= 0 and px < size and py < size:
							img.set_pixel(px, py, ON_ACCENT)
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t


static func grabber_texture(color: Color, size := 22) -> Texture2D:
	var key := "grab_%s_%d" % [color.to_html(), size]
	if _tex.has(key):
		return _tex[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_shape(img, 0, 6, BG_DEEP)
	_fill_shape(img, 2, 5, color)
	var t := ImageTexture.create_from_image(img)
	_tex[key] = t
	return t


# ---------- thème ----------

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = FS_BODY

	# bouton secondaire (défaut) : contour 1 px gris, coin supérieur droit coupé
	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, box(BG_PANEL, BORDER_STRONG, R_MD, 1, Vector2(SP_16, SP_12)))
		t.set_stylebox("hover", type, box(BG_RAISED, TEXT_2, R_MD, 1, Vector2(SP_16, SP_12)))
		t.set_stylebox("pressed", type, box(BG_SUNKEN, ACCENT, R_MD, 1, Vector2(SP_16, SP_12)))
		t.set_stylebox("hover_pressed", type, box(BG_SUNKEN, ACCENT, R_MD, 1, Vector2(SP_16, SP_12)))
		t.set_stylebox("disabled", type, HatchBox.new(BG_RAISED, R_MD, Vector2(SP_16, SP_12)))
		t.set_stylebox("focus", type, focus_box())
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, TEXT)
		t.set_color("font_pressed_color", type, TEXT)
		t.set_color("font_hover_pressed_color", type, TEXT)
		t.set_color("font_focus_color", type, TEXT)
		t.set_color("font_disabled_color", type, TEXT_DISABLED)

	# bouton principal : un seul par écran, plein sodium
	t.set_type_variation("AccentButton", "Button")
	# marge gauche et droite égales à CHEVRON_PAD : le texte ne bouge pas quand le chevron apparaît
	var acc_pad := Vector2(CHEVRON_PAD, SP_12)
	t.set_stylebox("normal", "AccentButton", box(ACCENT, Color(0, 0, 0, 0), 10, 0, acc_pad))
	t.set_stylebox("hover", "AccentButton", box(ACCENT_HOVER, Color(0, 0, 0, 0), 10, 0, acc_pad))
	t.set_stylebox("pressed", "AccentButton", box(ACCENT_PRESSED, Color(0, 0, 0, 0), 10, 0, acc_pad))
	t.set_stylebox("hover_pressed", "AccentButton", box(ACCENT_PRESSED, Color(0, 0, 0, 0), 10, 0, acc_pad))
	t.set_stylebox("disabled", "AccentButton", HatchBox.new(BG_RAISED, 10, acc_pad))
	t.set_stylebox("focus", "AccentButton", chevron_focus(10))
	t.set_font("font", "AccentButton", body_font(true))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "AccentButton", ON_ACCENT)
	t.set_color("font_disabled_color", "AccentButton", TEXT_DISABLED)

	# bouton de danger : contour rouge (erreur, suppression)
	t.set_type_variation("DangerButton", "Button")
	t.set_stylebox("normal", "DangerButton", box(BG_PANEL, ALERT, R_MD, 2, Vector2(SP_16, SP_12)))
	t.set_stylebox("hover", "DangerButton", box(Color(ALERT, 0.16), ALERT, R_MD, 2, Vector2(SP_16, SP_12)))
	t.set_stylebox("pressed", "DangerButton", box(Color(ALERT, 0.3), ALERT, R_MD, 2, Vector2(SP_16, SP_12)))
	t.set_stylebox("hover_pressed", "DangerButton", box(Color(ALERT, 0.3), ALERT, R_MD, 2, Vector2(SP_16, SP_12)))
	t.set_stylebox("focus", "DangerButton", focus_box())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "DangerButton", ALERT)

	# ligne de menu (menu principal, pause) : panneau de signalétique, focus = ligne pleine sodium + anneau + chevron
	t.set_type_variation("MenuRow", "Button")
	var row_l := CHEVRON_PAD
	var row_n := panel_plain(BG_PANEL, 10, Vector2(row_l, SP_12), BORDER)
	row_n.content_margin_left = row_l
	var row_h := panel_plain(BG_RAISED, 10, Vector2(row_l, SP_12), ACCENT)
	row_h.content_margin_left = row_l
	var row_p := panel_plain(ACCENT_PRESSED, 10, Vector2(row_l, SP_12), ACCENT_PRESSED)
	row_p.content_margin_left = row_l
	for sb in [row_n, row_h, row_p]:
		sb.corner_radius_bottom_left = 0
	var row_d := HatchBox.new(BG_RAISED, 10, Vector2(row_l, SP_12))
	t.set_stylebox("normal", "MenuRow", row_n)
	t.set_stylebox("disabled", "MenuRow", row_d)
	t.set_stylebox("hover", "MenuRow", row_h)
	t.set_stylebox("pressed", "MenuRow", row_p)
	t.set_stylebox("hover_pressed", "MenuRow", row_p)
	t.set_stylebox("focus", "MenuRow", MenuRowFocus.new())
	t.set_color("font_color", "MenuRow", TEXT)
	t.set_color("font_hover_color", "MenuRow", ON_ACCENT)   # le survol prend aussi le focus (une seule sélection)
	t.set_color("font_pressed_color", "MenuRow", ON_ACCENT)
	t.set_color("font_hover_pressed_color", "MenuRow", ON_ACCENT)
	t.set_color("font_focus_color", "MenuRow", ON_ACCENT)
	t.set_color("font_disabled_color", "MenuRow", TEXT_DISABLED)
	t.set_font("font", "MenuRow", signage_bold())
	t.set_font_size("font_size", "MenuRow", FS_TITLE)

	# ligne de menu principale (l'action logique de l'écran) : pleine de sodium dès le repos
	t.set_type_variation("MenuRowAccent", "MenuRow")
	var ra := panel_plain(ACCENT, 10, Vector2(row_l, SP_12), ACCENT)
	ra.border_width_left = 0
	ra.corner_radius_bottom_left = 0
	ra.corner_radius_top_right = 10
	ra.content_margin_left = row_l
	var ra_h := panel_plain(ACCENT_HOVER, 10, Vector2(row_l, SP_12), ACCENT_HOVER)
	ra_h.border_width_left = 0
	ra_h.corner_radius_bottom_left = 0
	ra_h.content_margin_left = row_l
	t.set_stylebox("normal", "MenuRowAccent", ra)
	t.set_stylebox("hover", "MenuRowAccent", ra_h)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "MenuRowAccent", ON_ACCENT)

	for type in ["CheckBox", "CheckButton"]:
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, TEXT)
		t.set_color("font_pressed_color", type, TEXT)
		t.set_color("font_hover_pressed_color", type, TEXT)
		t.set_color("font_focus_color", type, TEXT)
		t.set_color("font_disabled_color", type, TEXT_DISABLED)
		t.set_stylebox("focus", type, focus_box())
		t.set_stylebox("hover", type, box(ACCENT_TINT, Color(0, 0, 0, 0), 0, 0, Vector2(SP_8, SP_4)))
		t.set_stylebox("normal", type, box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, Vector2(SP_8, SP_4)))
		t.set_stylebox("pressed", type, box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, Vector2(SP_8, SP_4)))
		t.set_stylebox("hover_pressed", type, box(ACCENT_TINT, Color(0, 0, 0, 0), 0, 0, Vector2(SP_8, SP_4)))
		t.set_icon("checked", type, check_texture(true))
		t.set_icon("unchecked", type, check_texture(false))
		t.set_icon("checked_disabled", type, check_texture(true))
		t.set_icon("unchecked_disabled", type, check_texture(false))
		t.set_constant("h_separation", type, SP_12)

	t.set_color("font_color", "Label", TEXT)

	# curseur : piste noire de 6 px, remplissage sodium, poignée carrée à coin coupé
	var track := box(BG_SUNKEN, Color(0, 0, 0, 0), 0, 0, Vector2(0, 3))
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT, Color(0, 0, 0, 0), 0, 0, Vector2(0, 3)))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT_HOVER, Color(0, 0, 0, 0), 0, 0, Vector2(0, 3)))
	t.set_stylebox("focus", "HSlider", focus_box(0))
	t.set_icon("grabber", "HSlider", grabber_texture(ACCENT))
	t.set_icon("grabber_highlight", "HSlider", grabber_texture(ACCENT_HOVER))
	t.set_icon("grabber_disabled", "HSlider", grabber_texture(TEXT_DISABLED))

	# onglets : texte de signalétique, l'onglet actif est souligné de sodium (comme une ligne de quai)
	var tab_pad := Vector2(SP_16, SP_8)
	var sel := box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, tab_pad)
	sel.border_width_bottom = 3
	sel.border_color = ACCENT
	t.set_stylebox("tab_selected", "TabContainer", sel)
	t.set_stylebox("tab_unselected", "TabContainer", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, tab_pad))
	t.set_stylebox("tab_hovered", "TabContainer", box(ACCENT_TINT, Color(0, 0, 0, 0), 0, 0, tab_pad))
	t.set_stylebox("tab_focus", "TabContainer", focus_box(0))
	var tab_panel := box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, Vector2(SP_8, SP_16))
	tab_panel.border_width_top = 1
	tab_panel.border_color = BORDER
	t.set_stylebox("panel", "TabContainer", tab_panel)
	t.set_font("font", "TabContainer", signage_bold())
	t.set_font_size("font_size", "TabContainer", FS_LEAD)
	t.set_color("font_selected_color", "TabContainer", TEXT)
	t.set_color("font_unselected_color", "TabContainer", TEXT_3)
	t.set_color("font_hovered_color", "TabContainer", TEXT)

	t.set_stylebox("normal", "LineEdit", box(BG_SUNKEN, BORDER_STRONG, R_MD, 1, Vector2(SP_12, SP_8)))
	t.set_stylebox("focus", "LineEdit", focus_box())
	t.set_stylebox("read_only", "LineEdit", box(BG_SUNKEN, BORDER, R_MD, 1, Vector2(SP_12, SP_8)))
	t.set_font("font", "LineEdit", mono_font())
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", ACCENT)
	t.set_color("selection_color", "LineEdit", Color(ACCENT, 0.4))
	t.set_color("font_placeholder_color", "LineEdit", TEXT_3)

	t.set_stylebox("panel", "PopupMenu", box(BG_SOLID, BORDER_STRONG, R_MD, 1, Vector2(6, 6)))
	t.set_stylebox("hover", "PopupMenu", box(ACCENT, Color(0, 0, 0, 0), 0, 0, Vector2(6, 4)))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", ON_ACCENT)
	t.set_color("font_disabled_color", "PopupMenu", TEXT_DISABLED)

	t.set_stylebox("panel", "PanelContainer", panel_box(BG_SOLID))
	t.set_stylebox("panel", "TooltipPanel", box(BG_SOLID, BORDER_STRONG, R_SM, 1, Vector2(SP_8, SP_4)))
	t.set_stylebox("scroll", "VScrollBar", box(BG_SUNKEN, Color(0, 0, 0, 0), 0, 0, Vector2(4, 0)))
	t.set_stylebox("grabber", "VScrollBar", box(BORDER, Color(0, 0, 0, 0), 0, 0, Vector2(4, 0)))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(BORDER_STRONG, Color(0, 0, 0, 0), 0, 0, Vector2(4, 0)))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(ACCENT, Color(0, 0, 0, 0), 0, 0, Vector2(4, 0)))
	_theme = t
	return t


class MenuRowFocus extends StyleBox:
	# ligne de menu focalisée : pleine de sodium (coin coupé), entourée du double anneau, chevron devant
	var fill: StyleBoxFlat
	var ring: StyleBox

	func _init() -> void:
		fill = StyleBoxFlat.new()
		fill.bg_color = ACCENT
		fill.corner_detail = 1
		fill.corner_radius_top_right = 10
		ring = RingBox.new(10)

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		ring.draw(to_canvas_item, rect)
		fill.draw(to_canvas_item, rect)
		RingBox.draw_chevron(to_canvas_item, rect, ON_ACCENT)


# ---------- composants ----------

static func panel(bg := BG_PANEL, border := BORDER, radius := R_MD, pad := Vector2(SP_16, SP_12)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_box(bg, border, radius, pad))
	return p


static func label(text: String, size: int, color := TEXT) -> Label:
	# texte courant (Atkinson Hyperlegible), jamais sous 15 px
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", maxi(size, FS_CAPTION))
	l.add_theme_color_override("font_color", color)
	return l


static func bold(text: String, size: int, color := TEXT) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", body_font(true))
	return l


static func title(text: String, size := FS_TITLE, color := TEXT) -> Label:
	# signalétique : Barlow Condensed gras en capitales, +1 px d'interlettre
	var l := label(text.to_upper(), size, color)
	l.add_theme_font_override("font", signage_bold())
	return l


static func mono(text: String, size := FS_BODY, color := TEXT) -> Label:
	# données : heures, montants, touches, références
	var l := label(text, size, color)
	l.add_theme_font_override("font", mono_font())
	return l


static func caption(text: String, color := TEXT_3) -> Label:
	# légende en capitales mono avec interlettre (OBJECTIF DU JOUR, SOLDE…)
	var l := mono(text.to_upper(), FS_CAPTION, color)
	var v := FontVariation.new()
	v.base_font = mono_font()
	v.spacing_glyph = 1
	l.add_theme_font_override("font", v)
	return l


static func wrap_label(text: String, size: int, color: Color, width: float) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


static func outline(l: Label, size := TEXT_OUTLINE_SIZE) -> Label:
	# obligatoire pour tout texte posé directement sur la 3D
	l.add_theme_color_override("font_outline_color", TEXT_OUTLINE)
	l.add_theme_constant_override("outline_size", size)
	return l


static func banner(text: String, side := "", size := 30, color := ACCENT, ink := ON_ACCENT) -> PanelContainer:
	# bandeau de titre en parallélogramme (DEMANDES · 3 en attente) : le titre d'un écran
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", PolyBox.new(color, 14.0, false, Vector2(SP_16, 6)))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", SP_24)
	var t := title(text, size, ink)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	if side != "":
		var s := mono(side, FS_CAPTION, ink)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(s)
	p.add_child(h)
	return p


static func line_badge(letter: String, color := LINE_A, size := 24) -> Control:
	# pastille de ligne de métro : disque coloré, lettre sombre en Barlow
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(size / 2)
	s.corner_detail = 8
	s.anti_aliasing = true
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(size, size)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := Label.new()
	l.text = letter
	l.add_theme_font_override("font", signage_bold())
	l.add_theme_font_size_override("font_size", int(size * 0.72))
	l.add_theme_color_override("font_color", BG_SOLID)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


static func wrap_focus(buttons: Array) -> void:
	# liste verticale « bouclée » : haut depuis le premier va au dernier, bas depuis le dernier va au premier
	if buttons.size() < 2:
		return
	var first: Control = buttons[0]
	var last: Control = buttons[buttons.size() - 1]
	first.focus_neighbor_top = first.get_path_to(last)
	last.focus_neighbor_bottom = last.get_path_to(first)


static func add_row_icon(b: Button, name: String, size := 26) -> Label:
	# pictogramme à droite d'une ligne de menu ; il passe en sombre quand la ligne est sélectionnée (fond sodium)
	var ic := icon(name, size, TEXT_3)
	b.add_child(ic)
	ic.anchor_left = 1.0
	ic.anchor_right = 1.0
	ic.anchor_top = 0.0
	ic.anchor_bottom = 1.0
	ic.offset_left = -size - SP_16
	ic.offset_right = -SP_16
	var refresh := func():
		var lit: bool = b.has_focus() or b.is_hovered()
		ic.add_theme_color_override("font_color", ON_ACCENT if lit else TEXT_3)
	b.focus_entered.connect(refresh)
	b.focus_exited.connect(refresh)
	b.mouse_entered.connect(refresh)
	b.mouse_exited.connect(refresh)
	return ic


static func _pad_shape(text: String) -> String:
	if not Pad.pad_active():
		return "k"
	if ["L1", "R1", "L2", "R2", "LB", "RB", "LT", "RT"].has(text):
		return "b"
	if ["A", "B", "X", "Y", "Croix", "Rond", "Carré", "Triangle", "L3", "R3", "Menu", "Options", "Vue", "Share"].has(text):
		return "r"
	return "k"


static func keycap(text: String, size := FS_CAPTION, on_accent := false) -> PanelContainer:
	# invite de touche, doublée clavier / manette : touche carrée (clavier), disque (boutons), pare-chocs (L1/R1…)
	var p := PanelContainer.new()
	var shape := _pad_shape(text)
	var fg := ON_ACCENT if shape != "k" and on_accent else (BG_SOLID if shape == "k" else TEXT)
	var s: StyleBoxFlat
	if shape == "k":
		s = cut_box(ON_ACCENT if on_accent else TEXT, 0, 0, 0, 0, Vector2(SP_8, 1))
		s.set_corner_radius_all(2)
		s.corner_detail = 3
		s.border_width_bottom = 2
		s.border_color = ACCENT if on_accent else BORDER_STRONG
		fg = ACCENT if on_accent else BG_SOLID
	elif shape == "r":
		s = StyleBoxFlat.new()
		s.bg_color = Color(BG_SOLID, 0.7) if not on_accent else Color(0, 0, 0, 0)
		s.set_border_width_all(2)
		s.border_color = ON_ACCENT if on_accent else TEXT
		s.set_corner_radius_all(size + 6)
		s.corner_detail = 8
		s.anti_aliasing = true
		s.content_margin_left = 6
		s.content_margin_right = 6
		s.content_margin_top = 1
		s.content_margin_bottom = 1
		fg = ON_ACCENT if on_accent else TEXT
	else:
		s = StyleBoxFlat.new()
		s.bg_color = Color(BG_SOLID, 0.7) if not on_accent else Color(0, 0, 0, 0)
		s.set_border_width_all(2)
		s.border_color = ON_ACCENT if on_accent else TEXT
		s.corner_radius_top_left = 10
		s.corner_radius_top_right = 10
		s.corner_radius_bottom_left = 3
		s.corner_radius_bottom_right = 3
		s.corner_detail = 6
		s.anti_aliasing = true
		s.content_margin_left = 8
		s.content_margin_right = 8
		s.content_margin_top = 1
		s.content_margin_bottom = 1
		fg = ON_ACCENT if on_accent else TEXT
	p.add_theme_stylebox_override("panel", s)
	var l := mono(text, size, fg)
	l.add_theme_font_override("font", font(FONT_MONO))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


static func hint(key: String, text: String, color := TEXT_2) -> HBoxContainer:
	# invite « [touche] action »
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", SP_8)
	h.add_child(keycap(key))
	h.add_child(label(text, FS_SMALL, color))
	return h


static func tween_in(c: Control, slide := 8.0) -> void:
	# apparition d'un panneau : glisse de 8 px et fondu (coupé si « Mouvement réduit » est activé)
	if not GameSettings.motion_ok():
		return
	var to := c.position
	c.position = to + Vector2(0, slide)
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position", to, T_BASE)
	tw.tween_property(c, "modulate:a", 1.0, T_BASE)
