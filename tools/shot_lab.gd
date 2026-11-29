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
	_cam(lab, c + Vector3(0, 0, 0), 13.0, 0.0)
	await _shot(lab, "tactical_night")
	_cam(lab, c + Vector3(0, 0.6, 0), 5.5, 15.0)
	await _shot(lab, "hunters_close_night")
	lab.set("walking", true)
	for i in 20:
		await process_frame
	_cam(lab, c + Vector3(0, 0.9, 0), 2.6, 20.0)
	await _shot(lab, "hunters_zoom_night_walk")
	lab.set("walking", false)
	lab.call("_set_night", false)
	_cam(lab, c + Vector3(0, 0.6, 0), 5.5, 15.0)
	await _shot(lab, "hunters_close_day")
	_cam(lab, c + Vector3(0, 0, 2), 16.0, 0.0)
	await _shot(lab, "tactical_day")
	quit()
