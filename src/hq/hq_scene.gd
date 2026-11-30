class_name HqScene
extends Node3D
## The Old Station, the organisation's headquarters (M002 prototype, M003:
## the player's home). Builds the station (StationBuilder -> WorldVoxels ->
## chunk meshes), its ground, props and people (StationProps), the
## Listening Room's equipment, the Command Center's evidence board and
## region model, light (StationLighting) and sound (StationSound).
##
## M003: the heavy stages run on worker threads (Bg.run) behind the
## LoadingScreen, which keeps animating; built meshes are cached for the
## session, so coming home from the field is quick. In the campaign
## (GameFlow.campaign) the view opens over the Command Center; the region
## model on its table opens the regional map.
##
## Views (1-5 or C): exterior, roof off, upper floor, ground floor, basement.
## The cut views slice the walls a little above that floor and hide what
## stands on the floors above, what hangs on the cut walls and the ceiling
## fixtures above it. N: day / night. Tab: a tour of the rooms.

const L := preload("res://src/hq/station_layout.gd")
const VIEWS := ["Exterior", "Roof off", "Upper floor", "Ground floor", "Basement"]
const TOUR := ["ops", "listening", "lab", "bay1", "bay2", "office", "cells", "armory", "infirmary", "kitchen", "dorm",
	"founders", "dorm2", "archive", "boiler", "shelter", "sealed", "lobby", "roof"]
## The region model on the Command Center's table (world xz rect, top height)
const MODEL_RECT := Rect2(23.45, 17.15, 3.1, 2.5)
const MODEL_Y := L.U0 + 0.82

## Session caches: the structure's chunk meshes, the ground
static var _chunk_cache := {}
static var _ground_cache: MeshInstance3D

var chunks := {}
var lighting: StationLighting
var camera: TacticalCamera
var hud: ViewerHud
var sound: StationSound
var props: StationProps
var region_model: RegionModel
var view := 0
var tour_i := -1
var stats := {}
var ready_done := false
var campaign := false
var _world_mat: ShaderMaterial
var _roof_mat: ShaderMaterial
var _glass_mat: ShaderMaterial
var _ground: MeshInstance3D
var _vox: Node3D
var _hover := false
var _tip: Label
var _mouse := Vector2.ZERO


func _ready() -> void:
	campaign = GameFlow.campaign
	LoadingScreen.open(get_tree(), "THE OLD STATION")
	hud = ViewerHud.new()
	add_child(hud)
	hud.visible = false
	await get_tree().process_frame
	await _build()
	var tb := Time.get_ticks_msec()
	_build_ui()
	hud.visible = true
	if campaign:
		_command_center_view()
		hud.caption("Returned to the station. The receivers never stopped." if GameFlow.returning else
			"The Old Station, Main Street. Ours since the spring. Something on the radio brought us here.", 7.0)
	else:
		set_view(0)
		hud.caption("The Old Station, Main Street. Fire and police, 1958 - 1991. Ours since the spring.", 7.0)
	GameFlow.returning = false
	LoadingScreen.close()
	print("M003 station: ui and views %d ms after the build" % (Time.get_ticks_msec() - tb))
	ready_done = true


func _build() -> void:
	GameSettings.apply()
	var t0 := Time.get_ticks_msec()
	VisualStyle.reset()
	for m in [VoxelRig.shared_material(), VoxelRig.look_material(true), VoxelRig.look_material(false)]:
		m.set_shader_parameter("night", 0.3)
	var b := L.BLD
	RenderingServer.global_shader_parameter_set("indoor_min", Vector3(b.position.x + 0.1, -1.0, b.position.y + 0.1))
	RenderingServer.global_shader_parameter_set("indoor_max", Vector3(b.end.x - 0.1, L.R0 - 0.3, b.end.y - 0.1))
	_world_mat = ShaderMaterial.new()
	_world_mat.shader = load("res://src/voxel/shaders/voxel_world.gdshader")
	_roof_mat = _world_mat.duplicate()
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = load("res://src/voxel/shaders/voxel_glass.gdshader")
	var cb := b.grow(0.35)
	for m in [_world_mat, _glass_mat]:
		m.set_shader_parameter("cut_box", Vector4(cb.position.x, cb.position.y, cb.end.x, cb.end.y))
	_vox = Node3D.new()
	_vox.name = "Structure"
	# 1. the building (voxel fill and chunk meshing), on a worker
	LoadingScreen.status("Raising the walls ...", 0.05)
	await Bg.run(get_tree(), _build_structure)
	var t1 := Time.get_ticks_msec()
	add_child(_vox)
	# 2. the street and the yard
	LoadingScreen.status("Painting Main Street ...", 0.3)
	await Bg.run(get_tree(), func() -> void:
		if _ground_cache == null:
			_ground_cache = StationGround.build()
		_ground = _ground_cache.duplicate()
		TownTerrain.shared())
	add_child(_ground)
	_pit()
	lighting = StationLighting.new()
	lighting.name = "Lighting"
	add_child(lighting)
	var t2 := Time.get_ticks_msec()
	# 3. furniture, equipment, fixtures (models built and smoothed in parallel)
	LoadingScreen.status("Furnishing the rooms ...", 0.45)
	props = StationProps.new()
	props.name = "Props"
	await Bg.run(get_tree(), func() -> void: props.build(lighting))
	var t3 := Time.get_ticks_msec()
	# 4. the people (their sculpted, smoothed figures), the region model
	LoadingScreen.status("Waking the night shift ...", 0.7)
	await Bg.run(get_tree(), func() -> void:
		StationProps.prewarm_figures()
		RegionModel.build_mesh())
	var t4 := Time.get_ticks_msec()
	LoadingScreen.status("Tuning the receivers ...", 0.92)
	add_child(props)
	props.finish()
	_command_center()
	camera = TacticalCamera.new()
	camera.bounds = Rect2(-12, -6, 66, 46)
	camera.zoom_min = 3.5
	camera.pitch_zoom_min = 3.5
	camera.zoom_max = 75.0
	camera.pitch_close = -24.0
	camera.pitch_far = -58.0
	camera.far_plane = 500.0
	camera.tilt_keys = true
	camera.focus_lift = 0.6
	add_child(camera)
	camera.focus_on(Vector3(20.0, L.G0, 18.0), true)
	camera.yaw = deg_to_rad(-20.0)
	camera._goal_yaw = camera.yaw
	camera.distance = 46.0
	camera._goal_distance = 46.0
	sound = StationSound.new()
	sound.name = "Sound"
	add_child(sound)
	_apply_quality()
	stats = {"structure_ms": t1 - t0, "ground_ms": t2 - t1, "props_ms": t3 - t2, "figures_and_model_ms": t4 - t3,
		"total_ms": Time.get_ticks_msec() - t0, "structure_tris": chunks.get("tris", 0),
		"chunks": (chunks["main"] as Array).size() + (chunks["roof"] as Array).size() + (chunks["glass"] as Array).size(),
		"lights": lighting.lights.size()}
	stats.merge(props.stats)
	print("M003 station build: ", stats)


## Worker: the voxel structure and its chunk meshes (cached for the session).
func _build_structure() -> void:
	if _chunk_cache.is_empty():
		var world := WorldVoxels.new(L.SIZE)
		StationBuilder.new(world).build()
		var tmp := Node3D.new()
		var c := world.build_meshes(tmp, _world_mat, _roof_mat, _glass_mat)
		var lists := {"main": [], "roof": [], "glass": []}
		for k in lists:
			for mi: MeshInstance3D in c[k]:
				(lists[k] as Array).append([mi.name, mi.mesh, mi.cast_shadow])
		lists["tris"] = c["tris"]
		_chunk_cache = lists
		tmp.free()
	chunks = {"main": [], "roof": [], "glass": [], "tris": _chunk_cache["tris"]}
	var mats := {"main": _world_mat, "roof": _roof_mat, "glass": _glass_mat}
	for k in ["main", "roof", "glass"]:
		for it in _chunk_cache[k]:
			var mi := MeshInstance3D.new()
			mi.name = it[0]
			mi.mesh = it[1]
			mi.material_override = mats[k]
			mi.cast_shadow = it[2]
			_vox.add_child(mi)
			(chunks[k] as Array).append(mi)


## Dark earth under everything: a cut view looks past the cut walls and
## under the edge of the (paper-thin) ground, which would show the sky.
func _pit() -> void:
	var b := L.BLD
	var pit := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = b.size + Vector2(120.0, 120.0)
	pit.mesh = pm
	pit.position = Vector3(b.get_center().x, -0.02, b.get_center().y)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.07, 0.06, 0.05)
	pit.material_override = pmat
	pit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pit)


## The Command Center: the evidence board in its frame, the region model on
## its table. Both live on the upper floor (and hide with it).
func _command_center() -> void:
	var board := EvidenceBoard.new()
	board.name = "EvidenceBoard"
	board.position = Vector3(26.6, L.U0 + 0.75 + 1.01, 14.14 + 0.08)
	(props.levels["upper_wall"] as Node3D).add_child(board)
	region_model = RegionModel.new()
	region_model.name = "RegionModel"
	region_model.position = Vector3(MODEL_RECT.get_center().x, MODEL_Y, MODEL_RECT.get_center().y)
	(props.levels["upper"] as Node3D).add_child(region_model)


func _apply_quality() -> void:
	var q := GameSettings.quality()
	var vp := get_viewport()
	vp.scaling_3d_scale = float(q["scale"])
	vp.msaa_3d = q["msaa"]
	lighting.apply_quality(bool(q["practical_shadows"]), bool(q["ssao"]), bool(q["glow"]))


func _build_ui() -> void:
	if campaign:
		hud.set_title("THE OLD STATION")
	else:
		hud.set_title("THE OLD STATION   -   headquarters prototype")
	if campaign:
		hud.add_separator("COMMAND")
		hud.add_option("M  Regional map", func() -> void: _open_map())
		hud.add_option("Home  Command Center", func() -> void: _command_center_view())
	hud.add_separator("VIEW")
	for i in VIEWS.size():
		var k := i
		hud.add_option("%d  %s" % [i + 1, VIEWS[i]], func() -> void: set_view(k), func() -> String: return "o" if view == k else "")
	hud.add_separator("LIGHT")
	hud.add_option("N  Time", func() -> void: _toggle_night(), func() -> String: return "night" if lighting.night else "day")
	hud.add_separator("LOOK AROUND")
	hud.add_option("Tab  Next room", func() -> void: _tour(1))
	if not campaign:
		hud.add_option("V  Visuals", func() -> void: VisualStyle.set_experimental(not VisualStyle.experimental),
			func() -> String: return "object-smoothed" if VisualStyle.experimental else "raw voxels")
	hud.add_option("Esc  Main menu", func() -> void: _to_menu())
	hud.set_help("Pan  W A S D / right-drag      Rotate  Q E / middle-drag      Zoom  wheel      Tilt  R F\n" +
		("Click the region model or press M for the regional map      Home  Command Center\n" if campaign else "") +
		"Views  1 - 5 or C      Day / night  N      Rooms  Tab      FPS  F3      Help  H      Menu  Esc")
	_tip = UiStyle.styled("", "CaptionLabel", 15)
	_tip.add_theme_stylebox_override("normal", UiStyle.panel(0.92))
	_tip.visible = false
	hud.root.add_child(_tip)


## The opening view: over the Command Center, the roof off, its lamps lit.
func _command_center_view() -> void:
	set_view(1)
	camera.focus_on(Vector3(25.3, L.U0 + 0.6, 17.3))
	camera._goal_distance = 10.5
	camera._goal_yaw = deg_to_rad(-12.0)
	camera._goal_pitch_offset = -24.0
	if not ready_done:
		camera.focus = camera._goal_focus
		camera.distance = camera._goal_distance
		camera.yaw = camera._goal_yaw
		camera.pitch_offset = camera._goal_pitch_offset
		camera._apply()


func set_view(v: int) -> void:
	view = clampi(v, 0, VIEWS.size() - 1)
	var cut := 100.0
	match view:
		2:
			cut = L.U0 + 1.35
		3:
			cut = L.G0 + 1.45
		4:
			cut = L.B0 + 1.45
	_world_mat.set_shader_parameter("cut_y", cut)
	_glass_mat.set_shader_parameter("cut_y", cut)
	# by day a cut view is a doll's house: what is cut away stops casting
	# shadows and the sun falls into the rooms; by night the cut keeps its
	# shadows (the rooms are lit by their own lamps)
	var dollhouse := not lighting.night and view >= 1
	_world_mat.set_shader_parameter("cut_shadows", dollhouse)
	_glass_mat.set_shader_parameter("cut_shadows", dollhouse)
	var roof_off := view >= 1
	for mi: MeshInstance3D in chunks.get("roof", []):
		if not roof_off:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			mi.visible = true
		elif dollhouse:
			mi.visible = false
		else:
			mi.visible = true
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# what stands on each floor: hidden when the view is below it; on the
	# cut floor, what hangs on its (cut) walls and its ceiling fixtures go
	# too; with the roof off, the upper floor's ceiling fixtures go
	var top_level: String = ["roof", "roof", "upper", "ground", "basement"][view]
	var order := ["basement", "ground", "upper", "roof"]
	for lvl in order:
		var shown: bool = order.find(lvl) <= order.find(top_level) and not (lvl == "roof" and roof_off)
		var cut_here: bool = view >= 2 and lvl == top_level
		var ceiling: bool = not cut_here and not (lvl == "upper" and roof_off)
		props.set_level_visible(lvl, shown, not cut_here, ceiling)
		lighting.set_level_visible(lvl, shown)
	RenderingServer.global_shader_parameter_set("indoor_ambient", (0.42 if not lighting.night else 0.22) + (0.18 if dollhouse else 0.0))
	hud.refresh()


func _toggle_night() -> void:
	lighting.set_night(not lighting.night)
	props.set_night(lighting.night)
	sound.set_night(lighting.night)
	set_view(view)
	hud.caption("Night. The town is asleep; the station is not." if lighting.night else "Daylight. An ordinary afternoon on Main Street.", 4.0)


func _tour(dir: int) -> void:
	tour_i = wrapi(tour_i + dir, 0, TOUR.size())
	var room: String = TOUR[tour_i]
	var r: Array = L.ROOMS[room]
	var rect: Rect2 = r[0]
	var lvl: String = r[1]
	if room == "ops":
		_command_center_view()
	else:
		set_view({"basement": 4, "ground": 3, "upper": 2, "roof": 0}[lvl])
		var y: float = L.LEVEL_Y[lvl]
		camera.focus_on(Vector3(rect.get_center().x, y, rect.get_center().y))
		camera._goal_distance = clampf(maxf(rect.size.x, rect.size.y) * 1.5 + 4.0, 9.0, 40.0) if room != "roof" else 34.0
	hud.caption(str(r[2]), 6.0)


func _open_map() -> void:
	if not campaign:
		GameFlow.campaign = true
	GameFlow.open_map(get_tree())


func _to_menu() -> void:
	GameFlow.main_menu(get_tree())


## The mouse ray on the region model's table top (only when that floor and
## its open roof make the model visible).
func _model_hit() -> bool:
	if view < 1 or view > 2 or camera == null:
		return false
	var o := camera.project_ray_origin(_mouse)
	var d := camera.project_ray_normal(_mouse)
	if absf(d.y) < 1e-4:
		return false
	var t := (MODEL_Y + 0.05 - o.y) / d.y
	if t < 0.0:
		return false
	var p := o + d * t
	return MODEL_RECT.has_point(Vector2(p.x, p.z))


func _process(_delta: float) -> void:
	if not ready_done or region_model == null:
		return
	var h := _model_hit()
	if h != _hover:
		_hover = h
		region_model.set_highlight(h)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if h else Input.CURSOR_ARROW)
	_tip.visible = h
	if h:
		_tip.text = "  REGIONAL MODEL  -  click to open the map of the region  "
		_tip.reset_size()
		_tip.position = _mouse + Vector2(18, 18)


func _unhandled_input(event: InputEvent) -> void:
	if not ready_done:
		return
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		_mouse = mb.position
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and _model_hit():
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
			_open_map()
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).physical_keycode
		match kc:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				set_view(kc - KEY_1)
			KEY_C:
				set_view((view + 1) % VIEWS.size())
			KEY_N:
				_toggle_night()
				hud.refresh()
			KEY_M:
				_open_map()
			KEY_HOME:
				_command_center_view()
			KEY_TAB:
				_tour(-1 if (event as InputEventKey).shift_pressed else 1)
			KEY_V:
				if not campaign:
					VisualStyle.set_experimental(not VisualStyle.experimental)
					hud.refresh()
			KEY_H:
				hud.toggle_help()
			KEY_F3:
				hud.toggle_fps()
			KEY_ESCAPE:
				_to_menu()
