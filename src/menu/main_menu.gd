extends Control
## M001: main menu. Play, Settings, Exit, over a dark, slowly breathing
## background with the forest bed playing quietly. M002: also opens the
## headquarters (The Old Station) and the town prototypes.

var _settings: SettingsPanel
var _menu: VBoxContainer
var _t := 0.0
var _bg: ColorRect
var _title: Label


func _ready() -> void:
	theme = UiStyle.theme()
	GameSettings.apply()
	_bg = ColorRect.new()
	_bg.color = Color(0.012, 0.014, 0.02)
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	center.add_child(col)
	_title = UiStyle.label("THE ARCHITECTS", 54, UiStyle.TEXT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)
	var sub := UiStyle.label("Prototypes  -  M001 The First Encounter  ·  M002 The Old Station and the Town", 18, UiStyle.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	col.add_child(spacer)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 10)
	_menu.custom_minimum_size = Vector2(340, 0)
	_menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_menu)
	for spec in [["M001  The First Encounter", _play],
			["Headquarters  -  The Old Station", func() -> void: get_tree().change_scene_to_file("res://src/hq/hq_scene.tscn")],
			["The Town  -  regional map", func() -> void: get_tree().change_scene_to_file("res://src/town/town_scene.tscn")],
			["Visual lab: smoothing test", func() -> void: get_tree().change_scene_to_file("res://src/experiments/smoothing/smoothing_lab.tscn")],
			["Settings", _show_settings],
			["Exit", func() -> void: get_tree().quit()]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(340, 44)
		b.pressed.connect(spec[1])
		_menu.add_child(b)
	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.closed.connect(func() -> void:
		_settings.visible = false
		_menu.visible = true)
	col.add_child(_settings)
	var ver := UiStyle.label("v" + str(ProjectSettings.get_setting("application/config/version")), 12, UiStyle.DIM)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.position = Vector2(-140, -28)
	add_child(ver)
	var bed := AssetResolver.get_audio("ambient/forest_bed")
	if bed != null:
		var p := AudioStreamPlayer.new()
		p.stream = Soundscape._looping(bed)
		p.bus = &"Ambient"
		p.volume_db = -16.0
		add_child(p)
		p.play()
	(_menu.get_child(0) as Button).grab_focus()


func _play() -> void:
	get_tree().change_scene_to_file("res://src/game/tactical_game.tscn")


func _show_settings() -> void:
	_menu.visible = false
	_settings.visible = true


func _process(delta: float) -> void:
	_t += delta
	# a faint, irregular flicker on the title, like a failing bulb
	var f := 0.9 + 0.1 * sin(_t * 0.7)
	if int(_t * 10.0) % 97 == 0:
		f = 0.55
	_title.modulate = Color(f, f, f * 0.97)
