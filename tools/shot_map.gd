extends SceneTree
## Dev tool: builds the farm map and saves screenshots from a few tactical
## viewpoints (needs a display; software Vulkan works):
##   godot --path . --script tools/shot_map.gd -- <out_dir> [cutaway]

var _frames := 0
var _out := "user://"
var _cam: Camera3D
var _views := [
	["overview", Vector3(22, 0, 24), 36.0, -58.0, 20.0],
	["house", Vector3(22, 0, 22), 20.0, -50.0, 30.0],
	["porch", Vector3(20.5, 0.5, 26.5), 9.0, -38.0, 20.0],
	["yard", Vector3(12, 0, 32), 16.0, -48.0, -40.0],
	["interior", Vector3(22, 0.4, 20.5), 14.0, -62.0, 180.0],
]
var _i := 0
var _map: FarmMap


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	_map = FarmMap.new()
	get_root().add_child(_map)
	var t0 := Time.get_ticks_msec()
	_map.build()
	print("map built in %d ms: %s" % [Time.get_ticks_msec() - t0, str(_map.stats)])
	_cam = Camera3D.new()
	_cam.fov = 40
	_cam.far = 200
	get_root().add_child(_cam)
	_place()


func _place() -> void:
	var v: Array = _views[_i]
	var focus: Vector3 = v[1]
	var dist: float = v[2]
	var pitch := deg_to_rad(v[3])
	var yaw := deg_to_rad(v[4])
	var dir := Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch))
	_cam.look_at_from_position(focus + dir * dist, focus, Vector3.UP)
	_map.set_cutaway(v[0] == "interior")


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames % 5 == 0:
		var img := get_root().get_texture().get_image()
		var path: String = _out.path_join("map_%s.png" % _views[_i][0])
		img.save_png(path)
		print("saved ", path, " fps ", Engine.get_frames_per_second(), " draw calls ",
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		_i += 1
		if _i >= _views.size():
			return true
		_place()
	return false
