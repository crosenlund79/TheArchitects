class_name TacticalCamera
extends Camera3D
## M001: orbiting tactical camera. Pans over the ground (WASD / arrows,
## right-mouse drag), rotates around the focus (Q / E in 45 degree steps,
## middle-mouse drag freely), zooms (wheel) from a close inspection view
## (low angle) to a high tactical overview (steep angle). Everything eases
## toward its goal; the focus stays inside the map. An AudioListener3D rides
## at the focus (the squad's surroundings are heard, not the camera's).

const ZOOM_MIN := 5.0
const ZOOM_MAX := 40.0
const PITCH_CLOSE := -30.0
const PITCH_FAR := -62.0
const PAN_SPEED := 14.0
const BOUNDS := Rect2(0, 0, 44, 44)

## M002: the headquarters and town viewers reuse this camera with their own
## limits (defaults are M001's).
var bounds := BOUNDS
var zoom_max := ZOOM_MAX
var pitch_close := PITCH_CLOSE
var pitch_far := PITCH_FAR
var far_plane := 160.0
var focus_lift := 0.8
var pitch_offset := 0.0            ## M002 viewers: R / F tilt the view
var _goal_pitch_offset := 0.0
var tilt_keys := false
var pitch_zoom_min := ZOOM_MIN     ## where the pitch curve starts (M001: the fixed 5 m)

var focus := Vector3(12, 0, 32)
var yaw := deg_to_rad(-35.0)
var distance := 22.0
var _goal_focus := focus
var _goal_yaw := yaw
var _goal_distance := distance
var _drag_rotate := false
var _drag_pan := false
var listener: AudioListener3D
var enabled := true
var zoom_min := ZOOM_MIN           ## the smoothing lab lets you get closer


func _ready() -> void:
	fov = 38.0
	near = 0.2
	far = far_plane
	listener = AudioListener3D.new()
	add_child(listener)
	listener.top_level = true
	listener.make_current()
	_apply()


func focus_on(p: Vector3, instant := false) -> void:
	_goal_focus = Vector3(p.x, p.y, p.z)
	if instant:
		focus = _goal_focus
		_apply()


func pitch_deg() -> float:
	var t := (distance - pitch_zoom_min) / maxf(zoom_max - pitch_zoom_min, 0.001)
	return clampf(lerpf(pitch_close, pitch_far, pow(clampf(t, 0.0, 1.0), 0.7)) + pitch_offset, -88.0, -6.0)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_goal_distance = clampf(_goal_distance / 1.13, zoom_min, zoom_max)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_goal_distance = clampf(_goal_distance * 1.13, zoom_min, zoom_max)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_drag_rotate = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_drag_pan = mb.pressed
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _drag_rotate:
			_goal_yaw -= mm.relative.x * 0.006
		elif _drag_pan:
			var k := distance * 0.0016
			_goal_focus += (-_right() * mm.relative.x + _forward() * mm.relative.y) * k
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).physical_keycode
		if kc == KEY_Q:
			_goal_yaw = _snap(_goal_yaw, 1)
		elif kc == KEY_E:
			_goal_yaw = _snap(_goal_yaw, -1)
		elif tilt_keys and kc == KEY_R:
			_goal_pitch_offset = clampf(_goal_pitch_offset - 8.0, -30.0, 30.0)
		elif tilt_keys and kc == KEY_F:
			_goal_pitch_offset = clampf(_goal_pitch_offset + 8.0, -30.0, 30.0)


func _snap(y: float, dir: int) -> float:
	var step := PI * 0.25
	return (round(y / step) + dir) * step


func _forward() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func _right() -> Vector3:
	return Vector3(cos(yaw), 0, -sin(yaw))


func _process(delta: float) -> void:
	if enabled:
		var mv := Vector2(Input.get_axis("cam_left", "cam_right"), Input.get_axis("cam_back", "cam_forward"))
		if mv != Vector2.ZERO:
			var k := PAN_SPEED * delta * (0.5 + distance / 30.0)
			_goal_focus += (_right() * mv.x + _forward() * mv.y) * k
	_goal_focus.x = clampf(_goal_focus.x, bounds.position.x + 2, bounds.end.x - 2)
	_goal_focus.z = clampf(_goal_focus.z, bounds.position.y + 2, bounds.end.y - 2)
	pitch_offset = lerpf(pitch_offset, _goal_pitch_offset, 1.0 - exp(-delta * 8.0))
	var a := 1.0 - exp(-delta * 9.0)
	focus = focus.lerp(_goal_focus, a)
	yaw = lerp_angle(yaw, _goal_yaw, 1.0 - exp(-delta * 8.0))
	_goal_yaw = yaw + wrapf(_goal_yaw - yaw, -PI, PI)
	distance = lerpf(distance, _goal_distance, 1.0 - exp(-delta * 8.0))
	_apply()


func _apply() -> void:
	var p := deg_to_rad(pitch_deg())
	var back := Vector3(sin(yaw) * cos(p), -sin(p), cos(yaw) * cos(p))
	var target := focus + Vector3(0, focus_lift, 0)
	look_at_from_position(target + back * distance, target, Vector3.UP)
	RenderingServer.global_shader_parameter_set("view_eye", global_position)
	RenderingServer.global_shader_parameter_set("view_focus", focus)
	if listener != null:
		listener.global_transform = Transform3D(Basis(Vector3.UP, yaw), focus + Vector3(0, 2.5, 0))


## Mouse ray hit on the walkable floor: first the ground plane, then the
## floor height of the cell found (the house floor is raised).
func floor_point(screen: Vector2, grid: TacticalGrid) -> Vector3:
	var o := project_ray_origin(screen)
	var d := project_ray_normal(screen)
	if absf(d.y) < 1e-4:
		return Vector3.INF
	var y := 0.0
	var p := Vector3.INF
	for i in 3:
		var t := (y - o.y) / d.y
		p = o + d * t
		var c := TacticalGrid.cell_of(p)
		if not grid.in_bounds(c):
			return p
		var ny := grid.height[grid.idx(c)]
		if absf(ny - y) < 0.01:
			break
		y = ny
	return p
