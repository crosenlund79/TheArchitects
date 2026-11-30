class_name Hud
extends CanvasLayer
## M001: the tactical interface. Restrained: the four hunters (health,
## actions left, flashlight), the turn banner, a short message line, a
## tooltip at the cursor (move cost, hit chance, interaction), Flashlight and
## End Turn buttons, an FPS readout (F3), a controls card (H), the pause
## menu (Esc) and the end screen. Everything sits on near-black translucent
## panels so it reads in the darkest scene.

signal end_turn_pressed
signal flashlight_pressed
signal hunter_clicked(index: int)
signal restart_pressed
signal menu_pressed
signal home_pressed          ## M003: back to the station (campaign)

var _cards := []
var _banner: Label
var _banner_t := 0.0
var _msg: Label
var _msg_t := 0.0
var _tip: Label
var _fps: Label
var _help: PanelContainer
var _pause: Control
var _settings: SettingsPanel
var _end: PanelContainer
var _end_title: Label
var _end_text: Label
var _btn_end: Button
var _btn_light: Button
var _loading: Label
var _mode: Label
var root: Control


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiStyle.theme()
	add_child(root)
	_banner = UiStyle.heading("", 34, UiStyle.TEXT)
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.position = Vector2(-400, 18)
	_banner.size = Vector2(800, 40)
	_banner.add_theme_constant_override("outline_size", 6)
	_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	root.add_child(_banner)
	_msg = UiStyle.label("", 17, UiStyle.TEXT)
	_msg.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.position = Vector2(-450, 60)
	_msg.size = Vector2(900, 30)
	_msg.add_theme_constant_override("outline_size", 5)
	_msg.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	root.add_child(_msg)
	_tip = UiStyle.label("", 15, UiStyle.TEXT)
	_tip.add_theme_stylebox_override("normal", UiStyle.panel(0.88))
	_tip.visible = false
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_tip)
	_fps = UiStyle.label("", 14, UiStyle.DIM)
	_fps.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_fps.position = Vector2(-220, 10)
	_fps.size = Vector2(210, 60)
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps.visible = bool(GameSettings.get_value("show_fps"))
	root.add_child(_fps)
	_mode = UiStyle.label("H  controls", 13, UiStyle.DIM)
	_mode.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_mode.position = Vector2(14, 10)
	root.add_child(_mode)
	_build_cards()
	_build_buttons()
	_build_help()
	_build_pause()
	_build_end()
	_loading = UiStyle.label("Preparing the night ...", 22, UiStyle.DIM)
	_loading.set_anchors_preset(Control.PRESET_CENTER)
	_loading.position = Vector2(-160, -20)
	root.add_child(_loading)


func _build_cards() -> void:
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	box.position = Vector2(14, -112)
	box.add_theme_constant_override("separation", 8)
	root.add_child(box)
	for i in HunterLooks.count():
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(190, 96)
		pc.add_theme_stylebox_override("panel", UiStyle.panel())
		pc.mouse_filter = Control.MOUSE_FILTER_STOP
		var idx := i
		pc.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				hunter_clicked.emit(idx))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(v)
		var name_l := UiStyle.label("", 16, UiStyle.TEXT)
		var weap_l := UiStyle.label("", 13, UiStyle.DIM)
		var hp_bar := ProgressBar.new()
		hp_bar.show_percentage = false
		hp_bar.custom_minimum_size = Vector2(0, 8)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.75, 0.3, 0.27)
		hp_bar.add_theme_stylebox_override("fill", fill)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.12, 0.12, 0.12)
		hp_bar.add_theme_stylebox_override("background", bg)
		var info := UiStyle.label("", 14, UiStyle.TEXT)
		for c in [name_l, weap_l, hp_bar, info]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(c)
		box.add_child(pc)
		_cards.append({"panel": pc, "name": name_l, "weapon": weap_l, "hp": hp_bar, "info": info})


func _build_buttons() -> void:
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	box.position = Vector2(-380, -66)
	box.add_theme_constant_override("separation", 8)
	root.add_child(box)
	_btn_light = Button.new()
	_btn_light.text = "Flashlight  [F]"
	_btn_light.pressed.connect(func() -> void: flashlight_pressed.emit())
	box.add_child(_btn_light)
	_btn_light.focus_mode = Control.FOCUS_NONE
	_btn_end = Button.new()
	_btn_end.focus_mode = Control.FOCUS_NONE
	_btn_end.text = "End turn  [Enter]"
	_btn_end.pressed.connect(func() -> void: end_turn_pressed.emit())
	box.add_child(_btn_end)


func _build_help() -> void:
	_help = PanelContainer.new()
	_help.set_anchors_preset(Control.PRESET_CENTER)
	_help.position = Vector2(-300, -230)
	_help.custom_minimum_size = Vector2(600, 0)
	var l := UiStyle.label("""CONTROLS

Left click hunter / 1-4 / Tab ... select hunter
Left click floor ..................... move (1 action within the blue area, 2 within amber)
Left click the creature .............. shoot (uses all remaining actions)
Left click door / light switch ....... open, close, switch (free; stand next to it)
Shift + left click ................... turn to face that point (free)
F .................................... flashlight on / off (free)
Enter ................................ end turn
WASD / arrows, right-drag ............ pan        Q / E, middle-drag ... rotate
Mouse wheel .......................... zoom       C ...... house cutaway: auto / on / off
F3 ................................... FPS        Esc .... menu        H ... this card
V .................................... visuals: experimental (smoothed) / original M001""", 15)
	_help.add_child(l)
	_help.visible = false
	root.add_child(_help)


func _build_pause() -> void:
	_pause = Control.new()
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(dim)
	var pc := PanelContainer.new()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.position = Vector2(-140, -120)
	pc.custom_minimum_size = Vector2(280, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	v.add_child(UiStyle.heading("PAUSED", 30, UiStyle.ACCENT))
	var entries := [["Resume", func() -> void: toggle_pause()], ["Settings", func() -> void: _show_settings()],
			["Restart mission", func() -> void: restart_pressed.emit()]]
	if GameFlow.campaign:
		entries.append(["Withdraw to the station", func() -> void: home_pressed.emit()])
	entries.append_array([["Main menu", func() -> void: menu_pressed.emit()], ["Exit game", func() -> void: get_tree().quit()]])
	for spec in entries:
		var b := Button.new()
		b.text = spec[0]
		b.pressed.connect(spec[1])
		v.add_child(b)
	_pause.add_child(pc)
	_settings = SettingsPanel.new()
	_settings.set_anchors_preset(Control.PRESET_CENTER)
	_settings.position = Vector2(-210, -200)
	_settings.visible = false
	_settings.closed.connect(func() -> void:
		_settings.visible = false
		pc.visible = true
		GameSettings.apply()
		_fps.visible = bool(GameSettings.get_value("show_fps")))
	_pause.add_child(_settings)
	_pause.set_meta("menu", pc)
	root.add_child(_pause)


func _show_settings() -> void:
	(_pause.get_meta("menu") as Control).visible = false
	_settings.visible = true


func _build_end() -> void:
	_end = PanelContainer.new()
	_end.set_anchors_preset(Control.PRESET_CENTER)
	_end.position = Vector2(-230, -110)
	_end.custom_minimum_size = Vector2(460, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_end.add_child(v)
	_end_title = UiStyle.heading("", 34, UiStyle.ACCENT)
	_end_text = UiStyle.label("", 16)
	_end_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(_end_title)
	v.add_child(_end_text)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	if GameFlow.campaign:
		var home := Button.new()
		home.text = "Return to the station"
		home.pressed.connect(func() -> void: home_pressed.emit())
		h.add_child(home)
	var r := Button.new()
	r.text = "Play again"
	r.pressed.connect(func() -> void: restart_pressed.emit())
	var m := Button.new()
	m.text = "Main menu"
	m.pressed.connect(func() -> void: menu_pressed.emit())
	h.add_child(r)
	h.add_child(m)
	v.add_child(h)
	_end.visible = false
	root.add_child(_end)


# --- API -------------------------------------------------------------------------------------

func set_loading(v: bool) -> void:
	_loading.visible = v


func banner(text: String, col := UiStyle.TEXT, seconds := 2.5) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", col)
	_banner_t = seconds
	_banner.modulate.a = 1.0


func message(text: String, col := UiStyle.TEXT, seconds := 4.0) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", col)
	_msg_t = seconds
	_msg.modulate.a = 1.0


func tooltip(text: String, at: Vector2, col := UiStyle.TEXT) -> void:
	if text == "":
		_tip.visible = false
		return
	_tip.text = text
	_tip.add_theme_color_override("font_color", col)
	_tip.visible = true
	_tip.reset_size()
	_tip.position = at + Vector2(18, 16)


func update_hunters(hunters: Array, selected: int, player_turn: bool) -> void:
	for i in _cards.size():
		var c: Dictionary = _cards[i]
		var h: Hunter = hunters[i] if i < hunters.size() else null
		if h == null:
			continue
		(c["name"] as Label).text = ("%d  %s" % [i + 1, h.display_name])
		(c["weapon"] as Label).text = str(h.weapon_info()["name"])
		var bar := c["hp"] as ProgressBar
		bar.max_value = h.max_hp
		bar.value = h.hp
		var info := "Down" if not h.alive else "HP %d/%d   AP %d/%d   %s" % [h.hp, h.max_hp, h.ap, h.max_ap, "light" if h.flashlight else "dark"]
		(c["info"] as Label).text = info
		var st := UiStyle.panel(0.86)
		if i == selected and h.alive:
			st.border_color = UiStyle.ACCENT
			st.set_border_width_all(2)
		elif not h.alive:
			st.bg_color = Color(0.08, 0.02, 0.02, 0.8)
		elif h.ap == 0:
			st.bg_color = Color(0.02, 0.02, 0.02, 0.7)
		(c["panel"] as PanelContainer).add_theme_stylebox_override("panel", st)
		(c["panel"] as PanelContainer).modulate = Color(1, 1, 1, 0.55 if (h.ap == 0 or not h.alive) else 1.0)
	_btn_end.disabled = not player_turn
	_btn_light.disabled = not player_turn


func toggle_help() -> void:
	_help.visible = not _help.visible


func toggle_fps() -> void:
	_fps.visible = not _fps.visible
	GameSettings.set_value("show_fps", _fps.visible)


func toggle_pause() -> void:
	_pause.visible = not _pause.visible
	_settings.visible = false
	(_pause.get_meta("menu") as Control).visible = true


func is_paused() -> bool:
	return _pause.visible


func show_end(won: bool, text: String) -> void:
	_end_title.text = "The thing is down." if won else "The night took them."
	_end_title.add_theme_color_override("font_color", UiStyle.ACCENT if won else UiStyle.DANGER)
	_end_text.text = text
	_end.visible = true


func set_mode_text(t: String) -> void:
	_mode.text = t


func _process(delta: float) -> void:
	if _banner_t > 0.0:
		_banner_t -= delta
		_banner.modulate.a = clampf(_banner_t / 0.6, 0.0, 1.0)
	if _msg_t > 0.0:
		_msg_t -= delta
		_msg.modulate.a = clampf(_msg_t / 0.8, 0.0, 1.0)
	if _fps.visible:
		_fps.text = "%d FPS   %.1f ms\n%d draw calls  %.1fM prims" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0]
