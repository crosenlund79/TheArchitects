class_name ViewerHud
extends CanvasLayer
## M002: the interface of the visual prototypes (headquarters, town). A
## title, a column of option buttons on the right (each shows its current
## state), a controls card (H), a caption line for what the camera looks
## at, the FPS readout (F3, shown by default here) and Esc back to the menu.
## No gameplay.

var root: Control
var _title: Label
var _caption: Label
var _caption_t := 0.0
var _fps: Label
var _help: PanelContainer
var _help_label: Label
var _loading: Label
var _buttons: VBoxContainer
var _options := []          ## [{button, label, state: Callable}]


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiStyle.theme()
	add_child(root)
	_title = UiStyle.heading("", 34, UiStyle.TEXT)
	_title.position = Vector2(18, 12)
	_title.add_theme_constant_override("outline_size", 6)
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	root.add_child(_title)
	_caption = UiStyle.styled("", "CaptionLabel", 18)
	_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.position = Vector2(-500, -112)
	_caption.size = Vector2(1000, 30)
	_caption.add_theme_constant_override("outline_size", 5)
	_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	root.add_child(_caption)
	_fps = UiStyle.mono("", 13, UiStyle.SAGE)
	_fps.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_fps.position = Vector2(-260, 10)
	_fps.size = Vector2(250, 60)
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(_fps)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.position = Vector2(-250, 70)
	panel.custom_minimum_size = Vector2(236, 0)
	root.add_child(panel)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 6)
	panel.add_child(_buttons)
	_help = PanelContainer.new()
	_help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_help.position = Vector2(14, -250)
	root.add_child(_help)
	_help_label = UiStyle.label("", 13, UiStyle.DIM)
	_help.add_child(_help_label)
	_loading = UiStyle.label("Loading ...", 22, UiStyle.DIM)
	_loading.set_anchors_preset(Control.PRESET_CENTER)
	_loading.position = Vector2(-160, -20)
	_loading.visible = false
	root.add_child(_loading)


func set_title(t: String) -> void:
	_title.text = t


func set_help(t: String) -> void:
	_help_label.text = t
	_help.reset_size()
	_help.position = Vector2(14, root.size.y - _help.size.y - 14) if root.size.y > 0 else Vector2(14, 600)


func set_loading(v: bool, text := "Loading ...") -> void:
	_loading.text = text
	_loading.visible = v


## A button that calls `action` and shows `state.call()` after its label.
func add_option(label: String, action: Callable, state := Callable()) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(224, 34)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	_buttons.add_child(b)
	var o := {"button": b, "label": label, "state": state}
	_options.append(o)
	b.pressed.connect(func() -> void:
		action.call()
		refresh())
	refresh()
	return b


func add_separator(text: String) -> void:
	var l := UiStyle.mono(text, 11, Color(UiStyle.SAGE, 0.8))
	_buttons.add_child(l)


func refresh() -> void:
	for o in _options:
		var b: Button = o["button"]
		var st: Callable = o["state"]
		b.text = str(o["label"]) + ("" if not st.is_valid() else ":  " + str(st.call()))


func caption(t: String, seconds := 5.0, col := UiStyle.TEXT) -> void:
	_caption.text = t
	_caption.add_theme_color_override("font_color", col)
	_caption_t = seconds
	_caption.modulate.a = 1.0


func toggle_help() -> void:
	_help.visible = not _help.visible


func toggle_fps() -> void:
	_fps.visible = not _fps.visible


func _process(delta: float) -> void:
	if _caption_t > 0.0:
		_caption_t -= delta
		_caption.modulate.a = clampf(_caption_t / 0.8, 0.0, 1.0)
	if _help.visible and root.size.y > 0:
		_help.position = Vector2(14, root.size.y - _help.size.y - 14)
	if _fps.visible:
		_fps.text = "%d FPS   %.1f ms\n%d draw calls  %.2fM prims" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0]
