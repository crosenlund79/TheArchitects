class_name LoadingScreen
extends CanvasLayer
## M003: the loading screen. A charcoal overlay on the root viewport (it
## survives scene changes): the logo, an animated receiver waveform drawn
## every frame, a mono status line, a thin progress rule (determinate when
## the scene reports a fraction, a sweeping indeterminate mark otherwise).
## Heavy building runs on worker threads (Bg.run) while this keeps drawing;
## it is never shown over a frozen main thread on purpose.
##
##   LoadingScreen.open(get_tree(), "THE OLD STATION")
##   LoadingScreen.status("Raising the walls ...", 0.3)
##   LoadingScreen.close()

static var _inst: LoadingScreen

var _title: Label
var _status: Label
var _clock: Label
var _wave: Control
var _bar: Control
var _progress := -1.0
var _shown_progress := 0.0
var _t := 0.0
var _closing := false
var _root: Control
var _t0 := 0
var _pending_title := ""
var _pending_status := "Initializing receiver ..."


static func is_open() -> bool:
	return _inst != null and is_instance_valid(_inst) and not _inst._closing


static func open(tree: SceneTree, title := "") -> LoadingScreen:
	if is_open():
		_inst.set_title(title)
		return _inst
	if _inst != null and is_instance_valid(_inst):
		_inst.queue_free()
	_inst = LoadingScreen.new()
	_inst._pending_title = title
	# deferred: open() may be called while the root is still adding the
	# first scene; the screen draws from the next frame on
	tree.root.add_child.call_deferred(_inst)
	return _inst


static func status(text: String, progress := -1.0) -> void:
	if is_open():
		_inst._pending_status = text
		_inst._progress = progress
		if _inst._status != null:
			_inst._status.text = text
		print("[loading %5d ms] %s" % [Time.get_ticks_msec() - _inst._t0, text])


static func close() -> void:
	if is_open():
		_inst._fade_out()


func _init() -> void:
	_t0 = Time.get_ticks_msec()


func _ready() -> void:
	layer = 100
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiStyle.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = UiStyle.CHARCOAL
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.custom_minimum_size = Vector2(760, 0)
	col.position = Vector2(-380, -200)
	col.add_theme_constant_override("separation", 18)
	_root.add_child(col)
	var tex := UiStyle.logo_texture()
	if tex != null:
		var lg := TextureRect.new()
		lg.texture = tex
		lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lg.custom_minimum_size = Vector2(760, 200)
		col.add_child(lg)
	_title = UiStyle.heading("", 26, UiStyle.PAPER)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)
	_wave = Control.new()
	_wave.custom_minimum_size = Vector2(760, 70)
	_wave.draw.connect(_draw_wave)
	col.add_child(_wave)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(760, 6)
	_bar.draw.connect(_draw_bar)
	col.add_child(_bar)
	var row := HBoxContainer.new()
	col.add_child(row)
	_status = UiStyle.mono(_pending_status, 14, UiStyle.SAGE)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_status)
	_clock = UiStyle.mono("", 12, Color(UiStyle.SAGE, 0.6))
	row.add_child(_clock)
	set_title(_pending_title)


func set_title(t: String) -> void:
	_pending_title = t
	if _title != null:
		_title.text = t


func _process(delta: float) -> void:
	if _root == null:
		return
	_t += delta
	if _progress >= 0.0:
		_shown_progress = lerpf(_shown_progress, _progress, 1.0 - exp(-delta * 6.0))
	_clock.text = "T+%05.1f s   CH 3   1420.4 kHz" % ((Time.get_ticks_msec() - _t0) / 1000.0)
	_wave.queue_redraw()
	_bar.queue_redraw()


## An oscilloscope trace: quiet noise, now and then a short keyed burst.
func _draw_wave() -> void:
	var w := _wave.size.x
	var h := _wave.size.y
	var mid := h * 0.5
	_wave.draw_line(Vector2(0, mid), Vector2(w, mid), Color(UiStyle.SAGE, 0.12), 1.0)
	for gx in 9:
		var x := w * gx / 8.0
		_wave.draw_line(Vector2(x, 4), Vector2(x, h - 4), Color(UiStyle.SAGE, 0.06), 1.0)
	var pts := PackedVector2Array()
	var n := 220
	var burst_c := fmod(_t * 0.23, 1.6) - 0.3            # the burst drifts across now and then
	for i in n:
		var u := float(i) / (n - 1)
		var noise := sin(u * 61.0 + _t * 7.0) * 0.3 + sin(u * 173.0 - _t * 11.0) * 0.2 + sin(u * 389.0 + _t * 23.0) * 0.12
		var env := exp(-pow((u - burst_c) * 9.0, 2.0))
		var key := 1.0 if int(u * 40.0 + _t * 3.0) % 3 != 2 else 0.2
		var y := noise * 4.0 + sin(u * 300.0 - _t * 40.0) * 24.0 * env * key
		var fade := minf(1.0, minf(u, 1.0 - u) * 10.0)
		pts.append(Vector2(u * w, mid + y * fade))
	_wave.draw_polyline(pts, Color(UiStyle.SAGE, 0.95), 1.6, true)
	var mark := clampf(burst_c, 0.0, 1.0) * w
	if burst_c > 0.02 and burst_c < 0.98:
		_wave.draw_circle(Vector2(mark, mid - 30.0), 3.0, UiStyle.EVIDENCE)


func _draw_bar() -> void:
	var w := _bar.size.x
	_bar.draw_rect(Rect2(0, 2, w, 1), Color(UiStyle.SAGE, 0.25))
	if _progress >= 0.0:
		_bar.draw_rect(Rect2(0, 1, w * clampf(_shown_progress, 0.0, 1.0), 3), UiStyle.SAGE)
	else:
		var x := fmod(_t * 0.6, 1.3) - 0.15
		_bar.draw_rect(Rect2(w * clampf(x, 0.0, 1.0), 1, w * 0.15, 3), UiStyle.SAGE)


func _fade_out() -> void:
	_closing = true
	_progress = 1.0
	if _root == null or not is_inside_tree():
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.45).set_delay(0.15)
	tw.tween_callback(queue_free)
