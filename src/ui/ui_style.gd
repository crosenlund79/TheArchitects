class_name UiStyle
extends RefCounted
## M001: one restrained theme for every screen: Inter (from SirensWentQuiet,
## OFL), light text on near-black translucent panels with a thin cold
## border, one warm accent. High contrast so it reads over a dark scene.

const TEXT := Color(0.87, 0.88, 0.85)
const DIM := Color(0.6, 0.62, 0.6)
const ACCENT := Color(0.96, 0.74, 0.42)
const DANGER := Color(0.92, 0.42, 0.38)
const COLD := Color(0.62, 0.78, 0.95)
const PANEL := Color(0.03, 0.035, 0.04, 0.84)
const BORDER := Color(0.55, 0.6, 0.66, 0.35)

static var _theme: Theme


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	var regular := load("res://assets/fonts/inter/Inter-Regular.woff2") as FontFile
	var semi := load("res://assets/fonts/inter/Inter-SemiBold.woff2") as FontFile
	if regular != null:
		t.default_font = regular
	t.default_font_size = 16
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", ACCENT)
	t.set_color("font_pressed_color", "Button", ACCENT)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.46, 0.45))
	if semi != null:
		t.set_font("font", "Button", semi)
	t.set_stylebox("panel", "PanelContainer", panel())
	t.set_stylebox("panel", "Panel", panel())
	var b := StyleBoxFlat.new()
	b.bg_color = Color(0.07, 0.075, 0.08, 0.9)
	b.border_color = BORDER
	b.set_border_width_all(1)
	b.set_content_margin_all(8)
	b.content_margin_left = 14
	b.content_margin_right = 14
	t.set_stylebox("normal", "Button", b)
	var bh := b.duplicate() as StyleBoxFlat
	bh.border_color = ACCENT
	bh.bg_color = Color(0.11, 0.1, 0.09, 0.95)
	t.set_stylebox("hover", "Button", bh)
	t.set_stylebox("pressed", "Button", bh)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	var bd := b.duplicate() as StyleBoxFlat
	bd.bg_color = Color(0.05, 0.05, 0.05, 0.7)
	bd.border_color = Color(0.3, 0.3, 0.3, 0.3)
	t.set_stylebox("disabled", "Button", bd)
	_theme = t
	return t


static func panel(alpha := 0.84) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(PANEL, alpha)
	s.border_color = BORDER
	s.set_border_width_all(1)
	s.set_content_margin_all(10)
	return s


static func label(text: String, size := 16, col := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l
