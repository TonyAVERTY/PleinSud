extends RefCounted
# Système d'interface « Sodium » (Plein Sud v0.2) : seule porte d'entrée pour les couleurs, polices,
# espacements et états de l'interface. Valeurs reprises de plein_sud_tokens.gd (base 1280×720).
# Anthracite translucide, une seule lumière jaune, signalétique de quai.

# ---------- fonds ----------
const BG_SOLID := Color("#17181C")          # menus, chargement, écrans plein cadre
const BG_PANEL := Color("#1B1C20EB")        # panneau HUD à 92 %
const BG_RAISED := Color("#292A2F")         # survol, cartes, champs
const BG_SUNKEN := Color("#111215")         # piste de curseur, champ de saisie
const SCRIM := Color("#0B0C0EA3")           # voile derrière une modale
const BORDER := Color("#4D4F57")
const BORDER_STRONG := Color("#6E717B")

# ---------- texte ----------
const TEXT := Color("#EDEFF5")
const TEXT_2 := Color("#B4B8C4")            # secondaire
const TEXT_3 := Color("#9398A4")            # discret, métadonnées (4,7:1 sur panneau)
const TEXT_DISABLED := Color("#5E616B")
const TEXT_OUTLINE := Color("#000000B8")    # contour du texte posé sur la 3D

# ---------- accent sodium ----------
const ACCENT := Color("#F5B840")            # action principale, focus, argent
const ACCENT_HOVER := Color("#FFC85C")
const ACCENT_PRESSED := Color("#D99A22")
const ACCENT_TINT := Color("#F5B84024")     # survol des éléments secondaires
const ON_ACCENT := Color("#1A1408")
const FOCUS_GAP := Color("#0B0C0E")

# ---------- signal ----------
const ALERT := Color("#F47A6E")             # risque réel : police, dette, batterie. Jamais décoratif.
const STAMINA := Color("#5FA8E8")
const STAMINA_OUT := Color("#F0802F")

# ---------- papier (documents dans le jeu) ----------
const PAPER := Color("#EAE5D9")
const PAPER_INK := Color("#23211D")
const PAPER_INK_2 := Color("#5A554B")
const PAPER_STAMP := Color("#A8352A")

# ---------- ligne de métro (pastilles) ----------
const LINE_A := Color(0.86, 0.16, 0.2)
const LINE_B := Color(0.16, 0.66, 0.32)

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
const FS_CAPTION := 15      # minimum absolu
const FS_SMALL := 17
const FS_BODY := 20
const FS_LEAD := 24
const FS_TITLE := 32
const FS_DISPLAY := 44
const FS_HERO := 64

# ---------- espacements, rayons, bordures ----------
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
const R_MD := 8
const R_PILL := 999
const BORDER_W := 1
const FOCUS_GAP_W := 2
const FOCUS_RING_W := 3
const TARGET_H := 48        # hauteur minimale d'une cible
const CHEVRON_PAD := 40     # marge gauche des choix : place du chevron « › » de sélection
const SHADOW_PANEL := Color(0, 0, 0, 0.45)
const SHADOW_PANEL_SIZE := 16
const SHADOW_PANEL_OFFSET := Vector2(0, 6)
const TEXT_OUTLINE_SIZE := 4

# ---------- mouvement (secondes) : TRANS_CUBIC + EASE_OUT, pas de rebond ----------
const T_FAST := 0.12
const T_BASE := 0.20
const T_SLOW := 0.32

static var _theme: Theme
static var _fonts := {}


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


static func body_font(bold := false) -> Font:
	return font(FONT_BODY_BOLD if bold else FONT_BODY)


static func mono_font() -> Font:
	return font(FONT_MONO)


# ---------- boîtes ----------

static func box(bg: Color, border := Color(0, 0, 0, 0), radius := R_MD, bw := BORDER_W, pad := Vector2(14, 8)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border.a > 0.0:
		s.set_border_width_all(bw)
		s.border_color = border
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	s.anti_aliasing = true
	return s


static func panel_box(bg := BG_PANEL, border := BORDER, radius := R_MD, pad := Vector2(SP_24, SP_16)) -> StyleBoxFlat:
	# panneau standard : 92 %, bordure 1 px, ombre portée
	var s := box(bg, border, radius, BORDER_W, pad)
	s.shadow_color = SHADOW_PANEL
	s.shadow_size = SHADOW_PANEL_SIZE
	s.shadow_offset = SHADOW_PANEL_OFFSET
	return s


static func focus_box(radius := R_MD) -> StyleBox:
	# focus = double anneau : 2 px noir collé à l'élément, puis 3 px sodium
	return RingBox.new(radius)


class RingBox extends StyleBox:
	var gap: StyleBoxFlat
	var ring: StyleBoxFlat

	func _init(radius := R_MD) -> void:
		gap = StyleBoxFlat.new()
		gap.draw_center = false
		gap.set_border_width_all(FOCUS_GAP_W)
		gap.border_color = FOCUS_GAP
		gap.set_corner_radius_all(radius + FOCUS_GAP_W)
		gap.set_expand_margin_all(FOCUS_GAP_W)
		gap.anti_aliasing = true
		ring = StyleBoxFlat.new()
		ring.draw_center = false
		ring.set_border_width_all(FOCUS_RING_W)
		ring.border_color = ACCENT
		ring.set_corner_radius_all(radius + FOCUS_GAP_W + FOCUS_RING_W)
		ring.set_expand_margin_all(FOCUS_GAP_W + FOCUS_RING_W)
		ring.anti_aliasing = true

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


# ---------- thème ----------

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = FS_BODY

	# bouton secondaire (défaut)
	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, box(BG_RAISED, BORDER, R_MD, 1, Vector2(SP_16, SP_12)))
		t.set_stylebox("hover", type, box(Color(0.2, 0.205, 0.225), BORDER_STRONG, R_MD, 1, Vector2(SP_16, SP_12)))
		t.set_stylebox("pressed", type, box(BG_SUNKEN, BORDER_STRONG, R_MD, 1, Vector2(SP_16, SP_12)))
		t.set_stylebox("disabled", type, box(Color(BG_RAISED, 0.5), Color(BORDER, 0.5), R_MD, 1, Vector2(SP_16, SP_12)))
		t.set_stylebox("focus", type, focus_box())
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, TEXT)
		t.set_color("font_pressed_color", type, TEXT)
		t.set_color("font_hover_pressed_color", type, TEXT)
		t.set_color("font_focus_color", type, TEXT)
		t.set_color("font_disabled_color", type, TEXT_DISABLED)

	# bouton principal : un seul par écran
	t.set_type_variation("AccentButton", "Button")
	# marge gauche et droite égales à CHEVRON_PAD : le texte ne bouge pas quand le chevron apparaît
	var acc_pad := Vector2(CHEVRON_PAD, SP_12)
	t.set_stylebox("normal", "AccentButton", box(ACCENT, Color(0, 0, 0, 0), R_MD, 0, acc_pad))
	t.set_stylebox("hover", "AccentButton", box(ACCENT_HOVER, Color(0, 0, 0, 0), R_MD, 0, acc_pad))
	t.set_stylebox("pressed", "AccentButton", box(ACCENT_PRESSED, Color(0, 0, 0, 0), R_MD, 0, acc_pad))
	t.set_stylebox("disabled", "AccentButton", box(Color(ACCENT, 0.25), Color(0, 0, 0, 0), R_MD, 0, acc_pad))
	t.set_stylebox("focus", "AccentButton", chevron_focus())
	t.set_font("font", "AccentButton", body_font(true))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "AccentButton", ON_ACCENT)
	t.set_color("font_disabled_color", "AccentButton", TEXT_DISABLED)

	# ligne de menu : texte seul, survol teinté, focus = ligne pleine sodium + anneau
	t.set_type_variation("MenuRow", "Button")
	var row_pad := Vector2(CHEVRON_PAD, SP_12)
	var row_empty := StyleBoxEmpty.new()
	row_empty.content_margin_left = row_pad.x
	row_empty.content_margin_right = SP_24
	row_empty.content_margin_top = row_pad.y
	row_empty.content_margin_bottom = row_pad.y
	t.set_stylebox("normal", "MenuRow", row_empty)
	t.set_stylebox("disabled", "MenuRow", row_empty)
	t.set_stylebox("hover", "MenuRow", box(ACCENT_TINT, Color(0, 0, 0, 0), R_MD, 0, row_pad))
	t.set_stylebox("pressed", "MenuRow", box(ACCENT_PRESSED, Color(0, 0, 0, 0), R_MD, 0, row_pad))
	t.set_stylebox("hover_pressed", "MenuRow", box(ACCENT_PRESSED, Color(0, 0, 0, 0), R_MD, 0, row_pad))
	t.set_stylebox("focus", "MenuRow", MenuRowFocus.new())
	t.set_color("font_color", "MenuRow", TEXT)
	t.set_color("font_hover_color", "MenuRow", ON_ACCENT)   # le survol prend aussi le focus (une seule sélection)
	t.set_color("font_pressed_color", "MenuRow", ON_ACCENT)
	t.set_color("font_hover_pressed_color", "MenuRow", ON_ACCENT)
	t.set_color("font_focus_color", "MenuRow", ON_ACCENT)
	t.set_color("font_disabled_color", "MenuRow", TEXT_DISABLED)
	t.set_font_size("font_size", "MenuRow", FS_LEAD)

	for type in ["CheckBox", "CheckButton"]:
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, TEXT)
		t.set_color("font_pressed_color", type, TEXT)
		t.set_color("font_hover_pressed_color", type, TEXT)
		t.set_color("font_focus_color", type, TEXT)
		t.set_color("font_disabled_color", type, TEXT_DISABLED)
		t.set_stylebox("focus", type, focus_box())
		t.set_stylebox("hover", type, box(ACCENT_TINT, Color(0, 0, 0, 0), R_MD, 0, Vector2(SP_8, SP_4)))
		t.set_stylebox("normal", type, box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), R_MD, 0, Vector2(SP_8, SP_4)))
		t.set_stylebox("pressed", type, box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), R_MD, 0, Vector2(SP_8, SP_4)))
		t.set_stylebox("hover_pressed", type, box(ACCENT_TINT, Color(0, 0, 0, 0), R_MD, 0, Vector2(SP_8, SP_4)))

	t.set_color("font_color", "Label", TEXT)

	var track := box(BG_SUNKEN, BORDER, R_PILL, 1, Vector2(0, 3))
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT, Color(0, 0, 0, 0), R_PILL, 0, Vector2(0, 3)))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT_HOVER, Color(0, 0, 0, 0), R_PILL, 0, Vector2(0, 3)))
	t.set_stylebox("focus", "HSlider", focus_box())

	# onglets : texte, l'onglet actif est souligné de sodium (comme une ligne de quai)
	var tab_pad := Vector2(SP_16, SP_8)
	var sel := box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), R_NONE, 0, tab_pad)
	sel.border_width_bottom = 3
	sel.border_color = ACCENT
	t.set_stylebox("tab_selected", "TabContainer", sel)
	t.set_stylebox("tab_unselected", "TabContainer", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), R_NONE, 0, tab_pad))
	t.set_stylebox("tab_hovered", "TabContainer", box(ACCENT_TINT, Color(0, 0, 0, 0), R_SM, 0, tab_pad))
	t.set_stylebox("tab_focus", "TabContainer", focus_box(R_SM))
	var tab_panel := box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), R_NONE, 0, Vector2(SP_8, SP_16))
	tab_panel.border_width_top = 1
	tab_panel.border_color = BORDER
	t.set_stylebox("panel", "TabContainer", tab_panel)
	t.set_font("font", "TabContainer", body_font(true))
	t.set_font_size("font_size", "TabContainer", FS_LEAD)
	t.set_color("font_selected_color", "TabContainer", TEXT)
	t.set_color("font_unselected_color", "TabContainer", TEXT_3)
	t.set_color("font_hovered_color", "TabContainer", TEXT)

	t.set_stylebox("normal", "LineEdit", box(BG_SUNKEN, BORDER_STRONG, R_MD, 1, Vector2(SP_12, SP_8)))
	t.set_stylebox("focus", "LineEdit", focus_box())
	t.set_stylebox("read_only", "LineEdit", box(BG_SUNKEN, BORDER, R_MD, 1, Vector2(SP_12, SP_8)))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", ACCENT)
	t.set_color("selection_color", "LineEdit", Color(ACCENT, 0.4))
	t.set_color("font_placeholder_color", "LineEdit", TEXT_3)

	t.set_stylebox("panel", "PopupMenu", box(BG_SOLID, BORDER, R_MD, 1, Vector2(6, 6)))
	t.set_stylebox("hover", "PopupMenu", box(ACCENT_TINT, Color(0, 0, 0, 0), R_SM, 0, Vector2(6, 4)))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", TEXT)
	t.set_color("font_disabled_color", "PopupMenu", TEXT_DISABLED)

	t.set_stylebox("panel", "PanelContainer", panel_box(BG_SOLID))
	t.set_stylebox("panel", "TooltipPanel", box(BG_SOLID, BORDER, R_SM, 1, Vector2(SP_8, SP_4)))
	t.set_stylebox("scroll", "VScrollBar", box(BG_SUNKEN, Color(0, 0, 0, 0), R_PILL, 0, Vector2(4, 0)))
	t.set_stylebox("grabber", "VScrollBar", box(BORDER, Color(0, 0, 0, 0), R_PILL, 0, Vector2(4, 0)))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(BORDER_STRONG, Color(0, 0, 0, 0), R_PILL, 0, Vector2(4, 0)))
	_theme = t
	return t


class MenuRowFocus extends StyleBox:
	# ligne de menu focalisée : remplie de sodium, entourée du double anneau
	var fill: StyleBoxFlat
	var ring: StyleBox

	func _init() -> void:
		fill = StyleBoxFlat.new()
		fill.bg_color = ACCENT
		fill.set_corner_radius_all(R_MD)
		fill.anti_aliasing = true
		ring = RingBox.new(R_MD)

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
	# signalétique : Barlow Condensed en capitales, +1 px d'interlettre (24 px et plus)
	var l := label(text.to_upper(), size, color)
	l.add_theme_font_override("font", signage_font())
	return l


static func mono(text: String, size := FS_BODY, color := TEXT) -> Label:
	# données : heures, montants, touches, références
	var l := label(text, size, color)
	l.add_theme_font_override("font", mono_font())
	return l


static func caption(text: String, color := TEXT_3) -> Label:
	# légende en capitales mono (OBJECTIF, SOLDE…)
	var l := mono(text.to_upper(), FS_CAPTION, color)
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


static func keycap(text: String, size := FS_CAPTION) -> PanelContainer:
	# invite de touche : capuchon clair, texte mono sombre
	var p := PanelContainer.new()
	var s := box(TEXT, Color(0, 0, 0, 0), R_SM, 0, Vector2(SP_8, 2))
	s.border_width_bottom = 3
	s.border_color = TEXT_3
	p.add_theme_stylebox_override("panel", s)
	var l := mono(text, size, ON_ACCENT)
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
	# apparition d'un panneau : glisse de 8 px et fondu, comme une enseigne qui s'allume
	var to := c.position
	c.position = to + Vector2(0, slide)
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "position", to, T_BASE)
	tw.tween_property(c, "modulate:a", 1.0, T_BASE)
