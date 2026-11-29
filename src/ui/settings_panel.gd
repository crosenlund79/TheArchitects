class_name SettingsPanel
extends PanelContainer
## M001: the settings (volumes, graphics quality, fullscreen, FPS display).
## Used by the main menu and the pause menu. Changes save immediately;
## quality applies when a game starts.

signal closed


func _ready() -> void:
	theme = UiStyle.theme()
	custom_minimum_size = Vector2(420, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	v.add_child(UiStyle.label("Settings", 22, UiStyle.ACCENT))
	for spec in [["Master volume", "master"], ["Ambience volume", "ambient"], ["Effects volume", "effects"]]:
		var h := HBoxContainer.new()
		var l := UiStyle.label(spec[0])
		l.custom_minimum_size = Vector2(170, 0)
		h.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = float(GameSettings.get_value(spec[1]))
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key: String = spec[1]
		s.value_changed.connect(func(x: float) -> void: GameSettings.set_value(key, x))
		h.add_child(s)
		v.add_child(h)
	var hq := HBoxContainer.new()
	var lq := UiStyle.label("Graphics quality")
	lq.custom_minimum_size = Vector2(170, 0)
	hq.add_child(lq)
	var ob := OptionButton.new()
	var qs := ["low", "medium", "high"]
	for q in qs:
		ob.add_item(q.capitalize())
	ob.selected = maxi(qs.find(str(GameSettings.get_value("quality"))), 0)
	ob.item_selected.connect(func(i: int) -> void: GameSettings.set_value("quality", qs[i]))
	hq.add_child(ob)
	v.add_child(hq)
	for spec in [["Fullscreen", "fullscreen"], ["Show FPS (F3)", "show_fps"]]:
		var cb := CheckBox.new()
		cb.text = spec[0]
		cb.button_pressed = bool(GameSettings.get_value(spec[1]))
		var key2: String = spec[1]
		cb.toggled.connect(func(on: bool) -> void: GameSettings.set_value(key2, on))
		v.add_child(cb)
	v.add_child(UiStyle.label("Quality changes apply when a game starts.", 13, UiStyle.DIM))
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func() -> void: closed.emit())
	v.add_child(back)
