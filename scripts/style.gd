extends RefCounted
# Identité visuelle commune (HUD, téléphone, menus) :
# fond anthracite légèrement translucide, texte clair, une seule couleur d'accent (jaune sodium).

const BG := Color(0.105, 0.11, 0.125, 0.84)
const BG_SOLID := Color(0.09, 0.095, 0.11, 1.0)
const BG_RAISED := Color(0.16, 0.165, 0.185, 1.0)
const BORDER := Color(0.30, 0.31, 0.34, 1.0)
const TEXT := Color(0.93, 0.94, 0.96)
const DIM := Color(0.66, 0.68, 0.73)
const FAINT := Color(0.45, 0.46, 0.50)
const ACCENT := Color(0.96, 0.72, 0.25)
const ON_ACCENT := Color(0.10, 0.08, 0.03)
const MARGIN := 24

static var _theme: Theme


static func box(bg: Color, border := Color(0, 0, 0, 0), radius := 8, bw := 1, pad := Vector2(14, 8)) -> StyleBoxFlat:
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
	return s


static func focus_box(color := ACCENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.set_corner_radius_all(9)
	s.set_border_width_all(3)
	s.border_color = color
	s.set_expand_margin_all(2)
	return s


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = 20

	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, box(BG_RAISED, BORDER))
		t.set_stylebox("hover", type, box(Color(0.22, 0.225, 0.25), ACCENT.darkened(0.3)))
		t.set_stylebox("pressed", type, box(Color(0.27, 0.23, 0.13), ACCENT))
		t.set_stylebox("disabled", type, box(Color(0.12, 0.125, 0.14, 0.85), Color(0.2, 0.21, 0.23)))
		t.set_stylebox("focus", type, focus_box())
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color(1, 1, 1))
		t.set_color("font_pressed_color", type, ACCENT)
		t.set_color("font_hover_pressed_color", type, ACCENT)
		t.set_color("font_focus_color", type, TEXT)
		t.set_color("font_disabled_color", type, FAINT)

	t.set_type_variation("AccentButton", "Button")
	t.set_stylebox("normal", "AccentButton", box(ACCENT, ACCENT.lightened(0.2)))
	t.set_stylebox("hover", "AccentButton", box(ACCENT.lightened(0.15), Color(1, 1, 1, 0.6)))
	t.set_stylebox("pressed", "AccentButton", box(ACCENT.darkened(0.2), ACCENT))
	t.set_stylebox("disabled", "AccentButton", box(Color(0.22, 0.2, 0.14), Color(0.3, 0.27, 0.17)))
	t.set_stylebox("focus", "AccentButton", focus_box(TEXT))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "AccentButton", ON_ACCENT)
	t.set_color("font_disabled_color", "AccentButton", FAINT)

	for type in ["CheckBox", "CheckButton"]:
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color(1, 1, 1))
		t.set_color("font_pressed_color", type, TEXT)
		t.set_color("font_focus_color", type, TEXT)
		t.set_color("font_disabled_color", type, FAINT)
		t.set_stylebox("focus", type, focus_box())

	t.set_color("font_color", "Label", TEXT)

	t.set_stylebox("slider", "HSlider", box(BG_RAISED, BORDER, 3, 1, Vector2(0, 3)))
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT, Color(0, 0, 0, 0), 3, 0, Vector2(0, 3)))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT.lightened(0.2), Color(0, 0, 0, 0), 3, 0, Vector2(0, 3)))
	t.set_stylebox("focus", "HSlider", focus_box())

	var sel := box(BG_RAISED, Color(0, 0, 0, 0), 6, 0, Vector2(18, 10))
	sel.border_width_bottom = 3
	sel.border_color = ACCENT
	t.set_stylebox("tab_selected", "TabContainer", sel)
	t.set_stylebox("tab_unselected", "TabContainer", box(Color(0.12, 0.125, 0.14), Color(0, 0, 0, 0), 6, 0, Vector2(18, 10)))
	t.set_stylebox("tab_hovered", "TabContainer", box(Color(0.19, 0.195, 0.22), Color(0, 0, 0, 0), 6, 0, Vector2(18, 10)))
	t.set_stylebox("tab_focus", "TabContainer", focus_box())
	t.set_stylebox("panel", "TabContainer", box(BG_SOLID, BORDER, 8, 1, Vector2(18, 16)))
	t.set_color("font_selected_color", "TabContainer", TEXT)
	t.set_color("font_unselected_color", "TabContainer", DIM)
	t.set_color("font_hovered_color", "TabContainer", Color(1, 1, 1))

	t.set_stylebox("normal", "LineEdit", box(Color(0.07, 0.075, 0.09), BORDER, 6, 1, Vector2(10, 8)))
	t.set_stylebox("focus", "LineEdit", box(Color(0.07, 0.075, 0.09), ACCENT, 6, 2, Vector2(10, 8)))
	t.set_stylebox("read_only", "LineEdit", box(Color(0.1, 0.1, 0.12), BORDER, 6, 1, Vector2(10, 8)))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", ACCENT)
	t.set_color("selection_color", "LineEdit", Color(ACCENT, 0.4))
	t.set_color("font_placeholder_color", "LineEdit", FAINT)

	t.set_stylebox("panel", "PopupMenu", box(BG_SOLID, BORDER, 6, 1, Vector2(6, 6)))
	t.set_stylebox("hover", "PopupMenu", box(Color(ACCENT, 0.25), Color(0, 0, 0, 0), 4, 0, Vector2(6, 4)))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color(1, 1, 1))
	t.set_color("font_disabled_color", "PopupMenu", FAINT)

	t.set_stylebox("panel", "PanelContainer", box(BG_SOLID, BORDER, 10, 1, Vector2(16, 12)))
	_theme = t
	return t


static func panel(bg := BG, border := Color(0.3, 0.31, 0.34, 0.6), radius := 10, pad := Vector2(16, 10)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, border, radius, 1, pad))
	return p


static func label(text: String, size: int, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func wrap_label(text: String, size: int, color: Color, width: float) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l
