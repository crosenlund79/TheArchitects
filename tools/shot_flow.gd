extends SceneTree
## Dev tool (M003): drives the connected game end to end and saves a
## screenshot of every stage: the menu, the loading screen, the station's
## Command Center, the regional map with the farmhouse card, the mission,
## and the station again after coming home. Prints the load times.
##   godot --path . --script tools/shot_flow.gd -- <out_dir>

var _out := "user://"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	_run.call_deferred()


func _shot(name: String, frames := 5) -> void:
	for i in frames:
		await process_frame
	get_root().get_texture().get_image().save_png(_out.path_join("flow_%s.png" % name))
	print("saved ", name, "  prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"  draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _wait_ready(path: String, limit_ms := 240000) -> Node:
	var t0 := Time.get_ticks_msec()
	var frames := 0
	while Time.get_ticks_msec() - t0 < limit_ms:
		await process_frame
		frames += 1
		var s := current_scene
		if s != null and s.scene_file_path == path and bool(s.get("ready_done") if s.get("ready_done") != null else s.get("phase") == TacticalGame.Phase.PLAYER):
			print("ready %s in %d ms (%d frames drawn while loading)" % [path.get_file(), Time.get_ticks_msec() - t0, frames])
			return s
	push_error("timeout waiting for " + path)
	quit(1)
	return null


func _run() -> void:
	change_scene_to_file(GameFlow.MENU)
	await _shot("1_menu", 30)
	GameFlow.new_game(self)
	await _shot("2_loading", 40)
	var hq: HqScene = await _wait_ready(GameFlow.HQ)
	await _shot("3_command_center", 40)
	hq._mouse = hq.camera.unproject_position(Vector3(25.0, HqScene.MODEL_Y, 18.4))
	await _shot("3b_model_hover", 6)
	hq._open_map()
	var town: TownScene = await _wait_ready(GameFlow.TOWN)
	await _shot("4_region", 20)
	town._focus_place("farm", 600.0)
	for i in town.terrain.places.size():
		if town.terrain.places[i][0] == "farm":
			town._show_card(i)
	await _shot("5_farm_card", 20)
	town._deploy_farm()
	var game: TacticalGame = await _wait_ready(GameFlow.MISSION)
	await _shot("6_mission", 20)
	game.hud.toggle_pause()
	await _shot("6b_pause", 6)
	game.hud.home_pressed.emit()
	await _wait_ready(GameFlow.HQ)
	await _shot("7_home_again", 30)
	quit()
