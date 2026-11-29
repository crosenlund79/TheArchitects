extends SceneTree
## Dev tool: renders the smoothing lab from a few viewpoints (needs a
## display; software Vulkan works):
##   godot --path . --script tools/shot_lab.gd -- <out_dir>

var _out := "user://"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	_run.call_deferred()


func _shot(lab: Node, name: String) -> void:
	for i in 5:
		await process_frame
	get_root().get_texture().get_image().save_png(_out.path_join("lab_%s.png" % name))
	print("saved ", name, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _cam(lab: Node, focus: Vector3, dist: float, yaw_deg: float) -> void:
	var c: TacticalCamera = lab.camera
	c.focus_on(focus, true)
	c._goal_focus = focus
	c.distance = dist
	c._goal_distance = dist
	c.yaw = deg_to_rad(yaw_deg)
	c._goal_yaw = c.yaw
	c._apply()


func _run() -> void:
	var lab: Node = (load("res://src/experiments/smoothing/smoothing_lab.tscn") as PackedScene).instantiate()
	get_root().add_child(lab)
	while not lab.get("_built"):
		await process_frame
	print("stats ", lab.stats)
	var c: Vector3 = lab.CENTER
	var sp: float = lab.ROWS[0][2]
	lab.call("_set_night", false)
	_cam(lab, c + Vector3(0, 0, 0), 13.0, 0.0)
	await _shot(lab, "hunters_tactical_day")
	_cam(lab, c + Vector3(0, 0.6, 0), 5.8, 12.0)
	await _shot(lab, "hunters_close_day")
	_cam(lab, c + Vector3(sp, 0.95, 0), 2.3, 25.0)
	await _shot(lab, "hunter_E_zoom_day")
	_cam(lab, c + Vector3(0, 0.95, 0), 2.3, 25.0)
	await _shot(lab, "hunter_D_zoom_day")
	_cam(lab, c + Vector3(-sp, 0.95, 0), 2.3, 25.0)
	await _shot(lab, "hunter_A_zoom_day")
	_cam(lab, c + Vector3(0, 0, 4.0), 6.5, 20.0)
	await _shot(lab, "creature_day")
	_cam(lab, c + Vector3(0, 0, 9.6), 8.0, 15.0)
	await _shot(lab, "chair_rock_day")
	_cam(lab, c + Vector3(0, 0, 16.5), 12.0, 10.0)
	await _shot(lab, "corner_day")
	lab.call("_set_night", true)
	_cam(lab, c + Vector3(0, 0.6, 0), 5.8, 12.0)
	await _shot(lab, "hunters_close_night")
	_cam(lab, c + Vector3(0, 0, 16.5), 12.0, 10.0)
	await _shot(lab, "corner_night")
	quit()
