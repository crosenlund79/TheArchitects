class_name UiStyle
extends RefCounted
## The Architects' interface style (M003, "Analog Investigation"): one Theme
## for every screen, saved as res://assets/ui/architects_theme.tres
## (tools/branding/make_theme.gd rebuilds it from build_theme()).
##
## Palette: charcoal and off-white are the foundation, sage green the
## analog-equipment character, old paper and evidence red for investigation
## elements only. Type: Barlow Condensed (logo, headings, menu, location
## labels, mission titles), IBM Plex Sans (interface, buttons, descriptions),
## IBM Plex Mono (frequencies, readouts, timestamps, loading messages,
## performance statistics). All fonts are bundled (assets/fonts, OFL).
##
## Theme type variations: HeadingLabel, TitleLabel, MonoLabel, CaptionLabel,
## MenuEntry (big condensed menu entries), PaperPanel / PaperLabel
## (evidence-style cards).

const CHARCOAL := Color("#202521")
const SAGE := Color("#899C86")
const OFFWHITE := Color("#D9DCD1")
const PAPER := Color("#B3A58F")
const EVIDENCE := Color("#97574C")

const TEXT := OFFWHITE
const DIM := Color(0.62, 0.66, 0.6)
const ACCENT := PAPER
const DANGER := Color(0.78, 0.45, 0.4)
const COLD := SAGE
const PANEL := Color(0.125, 0.145, 0.13, 0.9)
const BORDER := Color(SAGE, 0.38)

const THEME_PATH := "res://assets/ui/architects_theme.tres"
const BARLOW := "res://assets/fonts/barlow_condensed/BarlowCondensed-%s.ttf"
const PLEX := "res://assets/fonts/ibm_plex_sans/IBMPlexSans-VariableFont.ttf"
const MONO := "res://assets/fonts/ibm_plex_mono/IBMPlexMono-%s.ttf"

static var _theme: Theme
static var _fonts := {}


## Fonts by role: "heading" (Barlow SemiBold), "title" (Barlow Bold),
## "heading_medium", "ui" (Plex Sans 400), "ui_medium" (500), "ui_semibold"
## (600), "mono", "mono_medium".
static func font(role: String) -> Font:
	if _fonts.has(role):
		return _fonts[role]
	var f: Font = null
	match role:
		"title":
			f = load(BARLOW % "Bold")
		"heading":
			f = load(BARLOW % "SemiBold")
		"heading_medium":
			f = load(BARLOW % "Medium")
		"mono":
			f = load(MONO % "Regular")
		"mono_medium":
			f = load(MONO % "Medium")
		_:
			var base := load(PLEX) as FontFile
			var fv := FontVariation.new()
			fv.base_font = base
			var w := {"ui": 400, "ui_medium": 500, "ui_semibold": 600}.get(role, 400) as int
			fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
			f = fv
	_fonts[role] = f
	return f


static func theme() -> Theme:
	if _theme != null:
		return _theme
	if ResourceLoader.exists(THEME_PATH):
		_theme = load(THEME_PATH) as Theme
	if _theme == null:
		_theme = build_theme()
	return _theme


static func _box(bg: Color, border: Color, width := 1, margin := 10.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(width)
	b.set_content_margin_all(margin)
	return b


static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font("ui")
	t.default_font_size = 16
	t.set_color("font_color", "Label", TEXT)
	# buttons: Plex Sans Medium on charcoal, a sage hairline; hover warms to old paper
	t.set_font("font", "Button", font("ui_medium"))
	for k in ["font_color", "font_focus_color"]:
		t.set_color(k, "Button", TEXT)
	t.set_color("font_hover_color", "Button", PAPER)
	t.set_color("font_pressed_color", "Button", PAPER)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.47, 0.44))
	var b := _box(Color(0.1, 0.115, 0.105, 0.92), BORDER, 1, 8.0)
	b.content_margin_left = 14
	b.content_margin_right = 14
	t.set_stylebox("normal", "Button", b)
	var bh := b.duplicate() as StyleBoxFlat
	bh.border_color = PAPER
	bh.bg_color = Color(0.15, 0.16, 0.14, 0.96)
	t.set_stylebox("hover", "Button", bh)
	t.set_stylebox("pressed", "Button", bh)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	var bd := b.duplicate() as StyleBoxFlat
	bd.bg_color = Color(0.08, 0.085, 0.08, 0.7)
	bd.border_color = Color(0.3, 0.32, 0.3, 0.3)
	t.set_stylebox("disabled", "Button", bd)
	# panels
	t.set_stylebox("panel", "PanelContainer", panel())
	t.set_stylebox("panel", "Panel", panel())
	# settings controls
	for c in ["CheckBox", "OptionButton"]:
		t.set_font("font", c, font("ui"))
		t.set_color("font_color", c, TEXT)
		t.set_color("font_hover_color", c, PAPER)
	t.set_stylebox("normal", "OptionButton", b)
	t.set_stylebox("hover", "OptionButton", bh)
	t.set_stylebox("pressed", "OptionButton", bh)
	var sl := StyleBoxFlat.new()
	sl.bg_color = Color(SAGE, 0.25)
	sl.content_margin_top = 2
	sl.content_margin_bottom = 2
	t.set_stylebox("slider", "HSlider", sl)
	var gr := StyleBoxFlat.new()
	gr.bg_color = SAGE
	t.set_stylebox("grabber_area", "HSlider", gr)
	t.set_stylebox("grabber_area_highlight", "HSlider", gr)
	t.set_font("font", "PopupMenu", font("ui"))
	t.set_stylebox("panel", "PopupMenu", _box(CHARCOAL, BORDER, 1, 6.0))
	t.set_stylebox("panel", "TooltipPanel", _box(Color(CHARCOAL, 0.95), BORDER, 1, 6.0))
	t.set_font("font", "TooltipLabel", font("ui"))
	# --- type variations -------------------------------------------------------------
	_variation(t, "HeadingLabel", "Label", font("heading"), 30, TEXT)
	_variation(t, "TitleLabel", "Label", font("title"), 60, TEXT)
	_variation(t, "MonoLabel", "Label", font("mono"), 13, SAGE)
	_variation(t, "CaptionLabel", "Label", font("ui"), 17, TEXT)
	_variation(t, "PaperLabel", "Label", font("ui"), 15, CHARCOAL)
	t.set_type_variation("MenuEntry", "Button")
	t.set_font("font", "MenuEntry", font("heading"))
	t.set_font_size("font_size", "MenuEntry", 30)
	t.set_color("font_color", "MenuEntry", TEXT)
	t.set_color("font_hover_color", "MenuEntry", PAPER)
	t.set_color("font_pressed_color", "MenuEntry", PAPER)
	t.set_color("font_focus_color", "MenuEntry", PAPER)
	var mb := StyleBoxFlat.new()
	mb.bg_color = Color(0, 0, 0, 0)
	mb.content_margin_left = 18
	mb.content_margin_top = 2
	mb.content_margin_bottom = 2
	var mbh := mb.duplicate() as StyleBoxFlat
	mbh.border_color = EVIDENCE
	mbh.border_width_left = 3
	mbh.bg_color = Color(SAGE, 0.07)
	mbh.content_margin_left = 15
	t.set_stylebox("normal", "MenuEntry", mb)
	t.set_stylebox("hover", "MenuEntry", mbh)
	t.set_stylebox("pressed", "MenuEntry", mbh)
	t.set_stylebox("focus", "MenuEntry", mbh)
	t.set_type_variation("PaperPanel", "PanelContainer")
	var pp := _box(PAPER, Color(0.35, 0.3, 0.24), 1, 18.0)
	pp.shadow_color = Color(0, 0, 0, 0.45)
	pp.shadow_size = 10
	pp.shadow_offset = Vector2(3, 4)
	t.set_stylebox("panel", "PaperPanel", pp)
	return t


static func _variation(t: Theme, name: String, base: String, f: Font, size: int, col: Color) -> void:
	t.set_type_variation(name, base)
	t.set_font("font", name, f)
	t.set_font_size("font_size", name, size)
	t.set_color("font_color", name, col)


static func panel(alpha := 0.9) -> StyleBoxFlat:
	var s := _box(Color(PANEL, alpha), BORDER, 1, 10.0)
	return s


static func label(text: String, size := 16, col := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


## A label in a theme variation (HeadingLabel, MonoLabel ...).
static func styled(text: String, variation: String, size := 0, col := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	if col.a > 0.0:
		l.add_theme_color_override("font_color", col)
	return l


static func heading(text: String, size := 30, col := TEXT) -> Label:
	return styled(text, "HeadingLabel", size, col)


static func mono(text: String, size := 13, col := SAGE) -> Label:
	return styled(text, "MonoLabel", size, col)


## The logo (replaceable: custom/graphics/branding/logo.png).
static func logo_texture() -> Texture2D:
	return AssetResolver.get_texture("branding/logo")
