extends SceneTree
## M001 headless tests (no framework: a tiny assert helper, see tests/README.md).
##   godot --headless --path . --script tests/run_tests.gd
## Exit code 0 = all passed. Covers: combat numbers, the tactical grid on a
## small synthetic world (walls, doors, diagonals), line of sight and light,
## the asset resolver (override precedence, missing / invalid fallback,
## formats, root selection), and a smoke run of the real mission: build,
## move, doors, end turn, creature turn, a shot, victory. M002: the station
## plan and the town layout hold their landmarks; both visual prototypes
## build and switch their views, day / night and tours without errors.

var _fails := 0
var _passes := 0


func check(cond: bool, what: String) -> void:
	if cond:
		_passes += 1
	else:
		_fails += 1
		printerr("FAIL: ", what)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_combat()
	_test_grid_and_sight()
	_test_resolver()
	await _test_mission()
	_test_m002_layouts()
	await _test_m002_scenes()
	_test_m003_smoothing()
	await _test_m003_flow()
	print("tests: %d passed, %d failed" % [_passes, _fails])
	quit(1 if _fails > 0 else 0)


func _test_combat() -> void:
	var rifle: Dictionary = Hunter.WEAPONS["rifle"]
	check(CombatRules.hit_chance(rifle, 5.0, false, true) == 72, "rifle in range")
	check(CombatRules.hit_chance(rifle, 17.0, false, true) == 62, "rifle falloff")
	check(CombatRules.hit_chance(rifle, 5.0, true, false) == 42, "cover and darkness")
	check(CombatRules.hit_chance(rifle, 90.0, true, false) == CombatRules.MIN_CHANCE, "clamped low")
	var sg: Dictionary = Hunter.WEAPONS["shotgun"]
	check(CombatRules.hit_chance(sg, 1.0, false, true) == 84, "shotgun close bonus")
	var r := RandomNumberGenerator.new()
	r.seed = 1
	for i in 50:
		var d := CombatRules.damage(rifle, 5.0, r)
		check(d >= 4 and d <= 6, "rifle damage range")
		check(CombatRules.damage(sg, 15.0, r) >= 1, "damage at least 1")


func _test_grid_and_sight() -> void:
	# 8 x 8 m world: a wall along x = 4 with a doorway at z 3..4 (a closed door in it)
	var w := WorldVoxels.new(Vector3(8, 3, 8))
	w.box_m(Vector3(3.9, 0, 0), Vector3(4.1, 2.6, 8), WorldVoxels.WALL, 0x808080)
	w.box_m(Vector3(3.9, 0, 3.05), Vector3(4.1, 2.1, 3.95), WorldVoxels.AIR, 0)
	w.stamp(Vector3(3.95, 0, 3.05), Vector3(4.05, 2.1, 3.95), WorldVoxels.DOOR)
	w.stamp(Vector3(1.1, 0, 6.1), Vector3(1.9, 0.8, 6.9), WorldVoxels.PROP_LOW)
	var g := TacticalGrid.new(w, Vector2i(8, 8))
	check(g.is_walkable(Vector2i(2, 2)), "open cell walkable")
	check(not g.is_walkable(Vector2i(1, 6)), "furniture blocks a cell")
	check(not g.can_step(Vector2i(3, 1), Vector2i(4, 1)), "wall blocks a step")
	check(g.can_step(Vector2i(3, 3), Vector2i(4, 3)), "closed door does not block pathing")
	check(not g.can_step(Vector2i(3, 2), Vector2i(4, 3)), "no diagonal through the door jamb")
	var res := g.reachable(Vector2i(2, 2), 20.0, {})
	check((res["cost"] as Dictionary).has(Vector2i(5, 2)), "path around the wall through the door")
	var path := TacticalGrid.path_to(res, Vector2i(5, 2))
	check(path.has(Vector2i(3, 3)) and path.has(Vector2i(4, 3)), "path uses the doorway")
	var limited := g.reachable(Vector2i(2, 2), 2.0, {})
	check(not (limited["cost"] as Dictionary).has(Vector2i(5, 2)), "budget limits reach")
	var blocked := g.reachable(Vector2i(2, 2), 20.0, {Vector2i(3, 3): true})
	check(not (blocked["cost"] as Dictionary).has(Vector2i(5, 2)), "an occupied doorway blocks")
	# sight: the closed door blocks, the open doorway does not
	var a := Vector3(3.5, 1.5, 3.5)
	var b := Vector3(5.5, 1.2, 3.5)
	check(not w.sight_clear(a, b), "closed door blocks sight")
	w.unstamp(Vector3(3.95, 0, 3.05), Vector3(4.05, 2.1, 3.95), WorldVoxels.DOOR)
	check(w.sight_clear(a, b), "open door lets sight through")
	check(not w.sight_clear(Vector3(2.5, 1.5, 1.5), Vector3(5.5, 1.5, 1.5)), "wall blocks sight")
	check(w.sight_clear(Vector3(1.5, 1.5, 5.5), Vector3(1.5, 1.5, 7.5)), "low furniture does not block sight")
	# light: an omni source behind the wall does not light the far side
	var per := Perception.new(w, g)
	var src := [{"pos": Vector3(2.0, 2.0, 1.5), "range": 6.0, "strength": 2.0, "dir": Vector3.ZERO, "cos_half": -1.0}]
	check(per.light_at(Vector3(2.5, 1.0, 2.5), src) > Perception.LIT, "lamp lights its side")
	check(per.light_at(Vector3(5.5, 1.0, 1.5), src) < Perception.LIT, "the wall shadows the other side")
	var spot := [{"pos": Vector3(1.0, 1.4, 4.5), "range": 10.0, "strength": 2.6, "dir": Vector3(1, 0, 0), "cos_half": cos(deg_to_rad(24.0))}]
	check(per.light_at(Vector3(3.0, 1.2, 4.5), spot) > Perception.LIT, "flashlight lights ahead")
	check(per.light_at(Vector3(1.0, 1.2, 7.0), spot) < Perception.LIT, "flashlight does not light the side")


func _test_resolver() -> void:
	var dir := OS.get_user_data_dir().path_join("test_custom_%d" % Time.get_ticks_msec())
	DirAccess.make_dir_recursive_absolute(dir.path_join("audio/door"))
	DirAccess.make_dir_recursive_absolute(dir.path_join("graphics/ground"))
	AssetResolver.set_override_root(dir)
	check(AssetResolver.override_root() == dir, "injected override root")
	var tpl := AssetResolver.get_audio("door/open_1")
	check(tpl != null and tpl.resource_path.ends_with("template_open_1.ogg"), "template fallback when no override")
	# a valid override: copy a packaged template's raw bytes
	var src := FileAccess.open("res://assets/audio/door/template_close_1.ogg", FileAccess.READ)
	var bytes := PackedByteArray()
	if src != null:
		bytes = src.get_buffer(src.get_length())
	else:
		var imp := ConfigFile.new()
		imp.load("res://assets/audio/door/template_close_1.ogg.import")
	var raw := _raw_ogg("door/template_close_1.ogg")
	if raw.size() > 0:
		bytes = raw
	var f := FileAccess.open(dir.path_join("audio/door/open_1.ogg"), FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()
	AssetResolver.clear_cache()
	var ov := AssetResolver.get_audio("door/open_1")
	check(ov != null and ov.resource_path == "", "override wins over the template (%s)" % (ov.resource_path if ov else "null"))
	# an invalid override falls back with a warning
	var bad := FileAccess.open(dir.path_join("audio/door/open_2.ogg"), FileAccess.WRITE)
	bad.store_string("not audio")
	bad.close()
	var fb := AssetResolver.get_audio("door/open_2")
	check(fb != null and fb.resource_path.ends_with("template_open_2.ogg"), "invalid override falls back")
	check("ogg" in AssetResolver.audio_override_formats(), "ogg override supported")
	# graphics: a PNG override is loaded at runtime
	var img := Image.create(8, 8, false, Image.FORMAT_RGB8)
	img.fill(Color(0.5, 0.2, 0.1))
	img.save_png(dir.path_join("graphics/ground/ground.png"))
	var tex := AssetResolver.get_texture("ground/ground")
	check(tex != null and tex.get_width() == 8, "PNG override loads")
	AssetResolver.set_override_root("")
	check(AssetResolver.override_root().ends_with("custom"), "default root is a custom/ folder")


## The original .ogg bytes (the project keeps sources next to .import files).
func _raw_ogg(rel: String) -> PackedByteArray:
	var p := ProjectSettings.globalize_path("res://assets/audio/" + rel)
	if FileAccess.file_exists(p):
		var f := FileAccess.open(p, FileAccess.READ)
		return f.get_buffer(f.get_length())
	return PackedByteArray()


func _test_mission() -> void:
	var scene: PackedScene = load("res://src/game/tactical_game.tscn")
	var game: TacticalGame = scene.instantiate()
	get_root().add_child(game)
	var t0 := Time.get_ticks_msec()
	while game.phase == TacticalGame.Phase.LOADING and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	check(game.phase == TacticalGame.Phase.PLAYER, "mission reaches the hunters' turn")
	check(game.hunters.size() == 4, "four hunters")
	for h in game.hunters:
		check(game.grid.is_walkable(h.cell), "hunter spawn walkable")
	check(not game.creature.visible, "the creature starts unseen")
	check(game.grid.is_walkable(FarmLayout.CREATURE_SPAWN), "creature spawn walkable")
	# the house is reachable from the yard (through the front door)
	var inside := game.grid.reachable(game.hunters[0].cell, 200.0, {})
	check((inside["cost"] as Dictionary).has(Vector2i(18, 23)), "living room reachable from the start")
	check((inside["cost"] as Dictionary).has(Vector2i(18, 18)), "bedroom reachable (through its door)")
	# move hunter 0 one action
	game._select(0)
	var h0 := game.hunters[0]
	var dest := Vector2i(-1, -1)
	for c: Vector2i in game._reach["cost"]:
		if float(game._reach["cost"][c]) <= 4.0 and float(game._reach["cost"][c]) >= 2.0:
			dest = c
			break
	check(dest != Vector2i(-1, -1), "a destination in reach")
	game._move(h0, dest, 1)
	t0 = Time.get_ticks_msec()
	while h0.is_moving() and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	await process_frame
	check(h0.cell == dest, "hunter moved to the destination")
	check(h0.ap == 1, "a move costs one action")
	# a light switch
	var was := game.map.lighting.is_on("porch")
	game.map.lighting.toggle("porch")
	check(game.map.lighting.is_on("porch") != was, "switch toggles a light")
	game.map.lighting.toggle("porch")
	# end the turn: the creature acts, round 2 begins
	game._end_player_turn()
	t0 = Time.get_ticks_msec()
	while game.round_no < 2 and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	check(game.round_no == 2 and game.phase == TacticalGame.Phase.PLAYER, "enemy turn passes, round 2")
	check(h0.ap == 2, "actions restored")
	# put the creature in the open, lit by a hunter's flashlight, and shoot until it falls
	var cr := game.creature
	var spot := Vector2i(h0.cell.x + 3, h0.cell.y)
	if not game.grid.is_walkable(spot):
		spot = Vector2i(h0.cell.x, h0.cell.y - 3)
	cr.place_at(spot)
	h0.face(cr.position)
	h0.rotation.y = h0._yaw_goal
	await process_frame
	game._update_visibility()
	check(cr.seen_now, "creature seen when lit and in sight")
	check(cr.visible, "seen creature is shown")
	cr.hp = 1
	var shots := 0
	while cr.alive and shots < 12:
		for h in game.hunters:
			h.ap = 2
		game.phase = TacticalGame.Phase.PLAYER
		game.selected = 0
		var info := game.shot_info(h0)
		check(info["ok"], "shot possible")
		game._shoot(h0)
		t0 = Time.get_ticks_msec()
		while game.phase == TacticalGame.Phase.BUSY and Time.get_ticks_msec() - t0 < 10000:
			await process_frame
		check(h0.ap == 0, "a shot ends the hunter's actions")
		shots += 1
	check(not cr.alive, "creature can be killed")
	check(game.phase == TacticalGame.Phase.OVER, "victory ends the mission")
	game.queue_free()
	await process_frame


# --- M002: the visual prototypes ------------------------------------------------------

func _test_m002_layouts() -> void:
	check(StationLayout.room_at(Vector3(29.5, 3.2, 17.0)) == "listening", "the Listening Room on the ground floor")
	check(StationLayout.room_at(Vector3(24.5, 7.4, 18.0)) == "ops", "operations upstairs")
	check(StationLayout.room_at(Vector3(33.0, 0.5, 18.0)) == "sealed", "the sealed room in the basement")
	var t := TownTerrain.shared()
	var protos := {}
	for b in t.buildings:
		protos[b[0]] = true
	for p in ["station_hq", "farm_m001", "radio_tower", "church", "town_hall", "school", "hospital"]:
		check(protos.has(p), "the town has its " + p)
	var lake := 0
	var river := 0
	for i in t.water.size():
		if t.water[i] > 0:
			if t.waterkind[i] == 2:
				lake += 1
			else:
				river += 1
	check(lake > 1000, "Wren Lake holds water")
	check(river > 500, "the river runs")
	var main := t.road[t.idx(TownTerrain.cell_of(Vector2(1500, TownTerrain.MAIN_Z)))]
	check(main == TownTerrain.R_MAIN, "Main Street is a main road")
	check(t.water[t.idx(TownTerrain.cell_of(TownTerrain.STATION))] == 0, "the station stands on dry ground")
	check(t.trees.size() > 5000, "woods are planted")


func _test_m002_scenes() -> void:
	var hq: HqScene = (load("res://src/hq/hq_scene.tscn") as PackedScene).instantiate()
	get_root().add_child(hq)
	var t0 := Time.get_ticks_msec()
	while not hq.ready_done and Time.get_ticks_msec() - t0 < 180000:
		await process_frame
	check(hq.ready_done, "the headquarters builds")
	if hq.ready_done:
		check(hq.props.figures.size() == 4, "four people at the station")
		for v in HqScene.VIEWS.size():
			hq.set_view(v)
			await process_frame
			check(hq.view == v, "view %d" % v)
		hq._toggle_night()
		hq._tour(1)
		await process_frame
		check(not hq.lighting.night, "day at the station")
	hq.queue_free()
	await process_frame
	var town: TownScene = (load("res://src/town/town_scene.tscn") as PackedScene).instantiate()
	get_root().add_child(town)
	t0 = Time.get_ticks_msec()
	while not town.ready_done and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	check(town.ready_done, "the town builds")
	if town.ready_done:
		town.set_night(true)
		town._next_place(1)
		town._overview()
		await process_frame
		check(town.night, "night over the town")
		check(town.camera.zoom_max > 2000.0, "the town camera reaches a regional overview")
	town.queue_free()
	await process_frame


# --- M003: object-dependent smoothing, the connected game -------------------------------------

func _test_m003_smoothing() -> void:
	check(SmoothRules.sharpness("desk_steel", VoxelModel.RIGID, Color(0.4, 0.4, 0.4)) >= 0.99, "a desk stays hard")
	check(SmoothRules.sharpness("farm:sofa", VoxelModel.SOFT, Color(0.3, 0.3, 0.3)) < 0.5, "upholstery is smoothed")
	check(SmoothRules.sharpness("pipes", VoxelModel.GLOSSY, Color(0.4, 0.35, 0.3)) < 0.5, "pipes are smoothed")
	check(SmoothRules.sharpness("van", VoxelModel.RIGID, Color(0.05, 0.05, 0.05)) < 0.5, "tyres are round")
	var sofa := Props.model_e("sofa")
	check(sofa.get_surface_count() == 2, "a sofa: hard frame and soft cushions")
	var table := Props.model_e("dining_table")
	check(table.get_surface_count() == 1, "a table: hard voxels only")


func _wait_scene(path: String, limit_ms: int) -> Node:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < limit_ms:
		await process_frame
		var s := current_scene
		if s != null and s.scene_file_path == path:
			if s is TacticalGame and (s as TacticalGame).phase == TacticalGame.Phase.PLAYER:
				return s
			if not (s is TacticalGame) and bool(s.get("ready_done")):
				return s
	return null


## The connected loop: New Game -> the station -> the regional map ->
## deploy to the farmhouse -> withdraw to the station.
func _test_m003_flow() -> void:
	GameFlow.new_game(self)
	var hq: HqScene = await _wait_scene(GameFlow.HQ, 240000)
	check(hq != null, "New Game opens the station")
	if hq == null:
		return
	check(hq.campaign and hq.view == 1, "the station opens over the Command Center")
	check(hq.region_model != null, "the region model stands on its table")
	check(not LoadingScreen.is_open(), "the loading screen closes")
	hq._open_map()
	var town: TownScene = await _wait_scene(GameFlow.TOWN, 120000)
	check(town != null and town.campaign, "the region model opens the regional map")
	if town == null:
		return
	town._deploy_farm()
	var game: TacticalGame = await _wait_scene(GameFlow.MISSION, 120000)
	check(game != null, "the farmhouse can be deployed to")
	if game == null:
		return
	check(game.hunters.size() == 4, "the squad deploys")
	game.hud.home_pressed.emit()
	var home: HqScene = await _wait_scene(GameFlow.HQ, 120000)
	check(home != null, "the team returns to the station")
	GameFlow.campaign = false
