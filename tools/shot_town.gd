extends SceneTree
## Dev tool (M002): opens the town prototype and saves screenshots (overview,
## the town centre, the station, the lake, the farmhouse; day and night).
##   godot --path . --script tools/shot_town.gd -- <out_dir> [only]

var _out := "user://"
var _only := ""
var scene: TownScene


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_only = args[1]
	_run.call_deferred()


func _cam(focus: Vector2, dist: float, yaw_deg: float, tilt := 0.0) -> void:
	var c := scene.camera
	var f := Vector3(focus.x, scene.terrain.ground_at(focus), focus.y)
	c.focus_on(f, true)
	c._goal_focus = f
	c.distance = dist
	c._goal_distance = dist
	c.yaw = deg_to_rad(yaw_deg)
	c._goal_yaw = c.yaw
	c.pitch_offset = tilt
	c._goal_pitch_offset = tilt
	c._apply()


func _shot(name: String, frames := 6) -> void:
	if _only != "" and not name.begins_with(_only):
		return
	for i in frames:
		await process_frame
	get_root().get_texture().get_image().save_png(_out.path_join("town_%s.png" % name))
	print("saved ", name, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		" draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _run() -> void:
	var n: Node = (load("res://src/town/town_scene.tscn") as PackedScene).instantiate()
	scene = n as TownScene
	if scene == null:
		quit(1)
		return
	get_root().add_child(scene)
	var guard := 0
	while not scene.ready_done:
		await process_frame
		guard += 1
		if guard > 3000:
			quit(1)
			return
	for night in [false, true]:
		scene.set_night(night)
		var tag := "night" if night else "day"
		_cam(Vector2(1550, 1250), 2300.0, -20.0)
		await _shot("overview_" + tag)
		_cam(Vector2(1550, 1250), 560.0, -30.0)
		await _shot("centre_" + tag)
		_cam(Vector2(1600, 1235), 120.0, -25.0)
		await _shot("station_" + tag)
		_cam(Vector2(2300, 600), 800.0, 40.0)
		await _shot("lake_" + tag)
		_cam(Vector2(480, 480), 200.0, -40.0)
		await _shot("farm_" + tag)
		_cam(Vector2(2500, 1500), 700.0, 60.0, 10.0)
		await _shot("country_" + tag)
	quit()
