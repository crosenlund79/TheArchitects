extends SceneTree
## Dev tool (M002): opens the headquarters prototype and saves screenshots
## of a few views (day and night). Needs a display; software Vulkan works:
##   godot --path . --script tools/shot_hq.gd -- <out_dir> [only]

var _out := "user://"
var _only := ""
var scene: HqScene


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_only = args[1]
	_run.call_deferred()


func _cam(focus: Vector3, dist: float, yaw_deg: float, tilt := 0.0) -> void:
	var c := scene.camera
	c.focus_on(focus, true)
	c._goal_focus = focus
	c.distance = dist
	c._goal_distance = dist
	c.yaw = deg_to_rad(yaw_deg)
	c._goal_yaw = c.yaw
	c.pitch_offset = tilt
	c._goal_pitch_offset = tilt
	c._apply()


func _shot(name: String, frames := 5) -> void:
	if _only != "" and not name.begins_with(_only):
		return
	for i in frames:
		await process_frame
	var img := get_root().get_texture().get_image()
	img.save_png(_out.path_join("hq_%s.png" % name))
	print("saved ", name, " fps ", Engine.get_frames_per_second(), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _run() -> void:
	var n: Node = (load("res://src/hq/hq_scene.tscn") as PackedScene).instantiate()
	scene = n as HqScene
	if scene == null:
		push_error("scene failed to load")
		quit(1)
		return
	get_root().add_child(scene)
	var guard := 0
	while not scene.ready_done:
		await process_frame
		guard += 1
		if guard > 3000:
			push_error("scene never finished building")
			quit(1)
			return
	await _shot("start_view", 30)
	for night in [false, true]:
		if scene.lighting.night != night:
			scene._toggle_night()
		var tag := "night" if night else "day"
		scene.set_view(0)
		_cam(Vector3(20, 3, 16), 44.0, -25.0)
		await _shot("exterior_" + tag)
		_cam(Vector3(14, 3, 20), 24.0, 20.0, 14.0)
		await _shot("street_" + tag)
		scene.set_view(2)
		_cam(Vector3(20, 7.2, 13), 40.0, -15.0)
		await _shot("upper_" + tag)
		scene.set_view(3)
		_cam(Vector3(20, 3, 13), 40.0, -15.0)
		await _shot("ground_" + tag)
		_cam(Vector3(29.5, 3, 16.5), 6.5, 0.0, 6.0)
		await _shot("listening_" + tag)
		_cam(Vector3(8.5, 3, 13), 16.0, -35.0)
		await _shot("bays_" + tag)
		scene.set_view(2)
		_cam(Vector3(24.5, 7.2, 18), 8.0, -20.0)
		await _shot("ops_" + tag)
		scene.set_view(3)
		scene.set_view(4)
		_cam(Vector3(28, 0.3, 12), 30.0, -15.0)
		await _shot("basement_" + tag)
		_cam(Vector3(32, 0.3, 17), 9.0, -30.0)
		await _shot("sealed_" + tag)
	quit()
