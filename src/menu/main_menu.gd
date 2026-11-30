extends Control
## The main menu (M001, redesigned in M003 "Analog Investigation"): the logo
## over an animated analog background (survey contours, a receiver trace
## that keys a burst now and then), Barlow Condensed menu entries, a paper
## log card, a mono status line. New Game opens the station (GameFlow); the
## diagnostic scenes moved to a Prototypes submenu. No Continue yet: there
## is nothing to continue (no saved campaign).

var _settings: SettingsPanel
var _menu: VBoxContainer
var _proto: VBoxContainer
var _status: Label
var _t := 0.0


func _ready() -> void:
	theme = UiStyle.theme()
	GameSettings.apply()
	GameFlow.campaign = false
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://src/menu/menu_bg.gdshader")
	bg.material = sm
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 80 if side in ["left", "right"] else 64)
	add_child(margin)
	var row := HBoxContainer.new()
	margin.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 26)
	row.add_child(col)
	var tex := UiStyle.logo_texture()
	if tex != null:
		var lg := TextureRect.new()
		lg.texture = tex
		lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		lg.custom_minimum_size = Vector2(720, 192)
		lg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(lg)
	else:
		col.add_child(UiStyle.styled("THE ARCHITECTS", "TitleLabel", 72))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	col.add_child(spacer)
	_menu = _entries(col, [["NEW GAME", _new_game, "Begin at the station. The receivers are already on."],
		["SETTINGS", _show_settings, "Sound, graphics, display."],
		["PROTOTYPES", _show_prototypes, "Development scenes: the tactical prototype, the viewers, the visual lab."],
		["EXIT", func() -> void: get_tree().quit(), ""]])
	_proto = _entries(col, [
		["M001  THE FIRST ENCOUNTER", func() -> void: GameFlow.prototype(get_tree(), GameFlow.MISSION, "THE FARMHOUSE"), "The tactical prototype, on its own."],
		["HEADQUARTERS VIEWER", func() -> void: GameFlow.prototype(get_tree(), GameFlow.HQ, "THE OLD STATION"), "The station with every view and the raw-voxel toggle."],
		["REGIONAL MAP VIEWER", func() -> void: GameFlow.prototype(get_tree(), GameFlow.TOWN, "THE REGION"), "The town and countryside, without the campaign."],
		["VISUAL LAB  SMOOTHING", func() -> void: get_tree().change_scene_to_file("res://src/experiments/smoothing/smoothing_lab.tscn"), "The smoothing comparison lab."],
		["BACK", _back, ""]])
	_proto.visible = false
	_settings = SettingsPanel.new()
	_settings.visible = false
	_settings.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_settings.closed.connect(_back)
	col.add_child(_settings)
	# right: a page from the listening log
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_END
	right.custom_minimum_size = Vector2(360, 0)
	row.add_child(right)
	var card := PanelContainer.new()
	card.theme_type_variation = "PaperPanel"
	card.rotation_degrees = -1.6
	right.add_child(card)
	var lines := VBoxContainer.new()
	card.add_child(lines)
	lines.add_child(UiStyle.styled("LISTENING LOG  -  CH 3", "PaperLabel", 14))
	for l in ["02:11  carrier keyed, 11 pulses", "02:34  again. same.", "02:57  again. every 23 min?", "03:43  nothing", "03:51  dogs. all of them."]:
		var lb := UiStyle.mono(l, 14, UiStyle.CHARCOAL)
		lines.add_child(lb)
	var note := UiStyle.styled("Not the mast. Something behind the ridge.", "PaperLabel", 15, UiStyle.EVIDENCE)
	lines.add_child(note)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 30)
	right.add_child(gap)
	_status = UiStyle.mono("", 12, Color(UiStyle.SAGE, 0.85))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_status)
	var ver := UiStyle.mono("v" + str(ProjectSettings.get_setting("application/config/version")) + "   prototype build", 12, Color(UiStyle.SAGE, 0.6))
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(ver)
	# sound: the night outside, the receiver's static very low
	for spec in [["ambient/forest_bed", -18.0], ["hq/radio_static", -30.0]]:
		var s := AssetResolver.get_audio(spec[0])
		if s != null:
			var p := AudioStreamPlayer.new()
			p.stream = Soundscape._looping(s)
			p.bus = &"Ambient"
			p.volume_db = spec[1]
			add_child(p)
			p.play()
	(_menu.get_child(0) as Button).grab_focus()
	if "--smoke" in OS.get_cmdline_user_args():
		GameFlow.smoke.call_deferred(get_tree())


## A column of menu entries with a description line under them.
func _entries(parent: Control, specs: Array) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	parent.add_child(box)
	var desc := UiStyle.styled(" ", "CaptionLabel", 15, UiStyle.DIM)
	for spec in specs:
		var b := Button.new()
		b.text = spec[0]
		b.theme_type_variation = "MenuEntry"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size = Vector2(420, 44)
		b.pressed.connect(spec[1])
		var d: String = spec[2]
		b.mouse_entered.connect(func() -> void: desc.text = d if d != "" else " ")
		b.focus_entered.connect(func() -> void: desc.text = d if d != "" else " ")
		box.add_child(b)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	box.add_child(gap)
	box.add_child(desc)
	return box


func _new_game() -> void:
	GameFlow.new_game(get_tree())


func _show_settings() -> void:
	_menu.visible = false
	_settings.visible = true


func _show_prototypes() -> void:
	_menu.visible = false
	_proto.visible = true
	(_proto.get_child(0) as Button).grab_focus()


func _back() -> void:
	_settings.visible = false
	_proto.visible = false
	_menu.visible = true
	(_menu.get_child(0) as Button).grab_focus()


func _process(delta: float) -> void:
	_t += delta
	var sig := "INTERMITTENT" if fmod(_t, 23.0) > 9.0 else "PRESENT"
	_status.text = "RECEIVER 1   1420.4 kHz   SIGNAL %s   %s" % [sig, Time.get_time_string_from_system()]
