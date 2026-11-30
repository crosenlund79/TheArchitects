extends SceneTree
## Dev tool: plays the mission scene and saves screenshots of a few staged
## moments (start, a close look at the squad, inside the house with the
## creature revealed). Needs a display; software Vulkan works:
##   godot --path . --script tools/shot_game.gd -- <out_dir>

var _out := "user://"
var game: TacticalGame


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		ONLY = args[1]
	_run.call_deferred()


var ONLY := ""   ## optional 2nd argument: render only this view


func _shot(name: String, frames := 4) -> void:
	if ONLY != "" and name != ONLY:
		return
	# both looks of the same moment (visual pass): experimental, then original
	for style in [true, false]:
		VisualStyle.set_experimental(style)
		for i in frames:
			await process_frame
		var img := get_root().get_texture().get_image()
		img.save_png(_out.path_join("game_%s_%s.png" % [name, "exp" if style else "orig"]))
		print("saved ", name, " ", "exp" if style else "orig", " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			" draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _cam(focus: Vector3, dist: float, yaw_deg: float) -> void:
	var c := game.camera
	c.focus_on(focus, true)
	c._goal_focus = focus
	c.distance = dist
	c._goal_distance = dist
	c.yaw = deg_to_rad(yaw_deg)
	c._goal_yaw = c.yaw
	c._apply()


func _run() -> void:
	game = (load("res://src/game/tactical_game.tscn") as PackedScene).instantiate()
	get_root().add_child(game)
	while game.phase == TacticalGame.Phase.LOADING:
		await process_frame
	await _shot("start", 6)
	_cam(game.hunters[0].position, 7.0, -35.0)
	await _shot("squad_close")
	# inside: two hunters in the living room, one at the kitchen arch, the
	# creature in the kitchen, lit
	var spots := [Vector2i(19, 24), Vector2i(18, 23), Vector2i(21, 21), Vector2i(17, 24)]
	for i in 4:
		game.hunters[i].place_at(spots[i])
	game.hunters[2].face(Vector3(26, 0, 22))
	game.hunters[2].rotation.y = game.hunters[2]._yaw_goal
	game.hunters[0].face(Vector3(19, 0, 19))
	game.hunters[0].rotation.y = game.hunters[0]._yaw_goal
	game.creature.place_at(Vector2i(25, 21))
	game.creature.face(game.hunters[2].position)
	game.creature.rotation.y = game.creature._yaw_goal
	game._select(2)
	game._update_visibility()
	_cam(Vector3(22, 0.4, 22), 15.0, 20.0)
	await _shot("inside", 8)
	game.hunters[2].hunter_rig.aiming = true
	_cam(Vector3(23.5, 0.4, 21.5), 6.5, 60.0)
	await _shot("encounter", 10)
	# the yard at night from a low angle
	_cam(Vector3(13, 0, 30), 12.0, -60.0)
	await _shot("yard", 6)
	quit()
