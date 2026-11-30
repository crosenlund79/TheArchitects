class_name TownScene
extends Node3D
## M002 - The Town: the regional visual prototype. A 3 x 2.4 km diorama of
## the town and its countryside (TownTerrain -> TownMesher, after SWQ's
## region map), with every building, tree, street lamp and parked car drawn
## as one MultiMesh per prototype (TownModels). Labels name the places that
## matter. No strategic simulation: look around.
##
## Camera: from a broad regional overview down to a street-level look;
## the focus follows the ground. N: day / night. L: labels. Tab: the next
## place of interest. Built once at load (terrain meshing and model
## building in parallel); nothing is rebuilt during play.

const T := preload("res://src/town/town_terrain.gd")
const FOG_DAY := Color(0.6, 0.62, 0.62)
const TREES := ["conifer_a", "conifer_b", "broad_a", "broad_b", "bare"]
const TILE := 400.0            ## tree tiles: near models within LOD_NEAR, box canopies beyond
const LOD_NEAR := 650.0
## Labels of places in town hide when the camera is far out (the map stays readable)
const MINOR := ["town_hall", "church", "school", "depot", "factory", "chapel", "hospital", "mill"]
const FOG_NIGHT := Color(0.035, 0.042, 0.06)

var terrain: TownTerrain
var camera: TacticalCamera
var hud: ViewerHud
var sound: TownSound
var environment: Environment
var sun: DirectionalLight3D
var night := false
var labels_on := true
var stats := {}
var ready_done := false
var place_i := -1
var _mats: Array[ShaderMaterial] = []
var _labels: Array[Label3D] = []
var _cloud := Vector2.ZERO
var campaign := false
var _content: Node3D
var _card: PanelContainer
var _card_title: Label
var _card_text: Label
var _card_status: Label
var _deploy: Button
var _hover_place := -1
var _mouse := Vector2.ZERO
static var _meshes_cache := {}
static var _cloud_tex: Texture2D


func _ready() -> void:
	campaign = GameFlow.campaign
	LoadingScreen.open(get_tree(), "THE REGION")
	hud = ViewerHud.new()
	add_child(hud)
	hud.visible = false
	hud.set_title("THE REGION" if campaign else "THE TOWN   -   regional prototype")
	await get_tree().process_frame
	await _build()
	_build_ui()
	set_night(false)
	hud.visible = true
	hud.caption("Autumn, the year of the alignment. A small town that keeps to itself." if not campaign else
		"The region. Click a place to read what we know. The farmhouse has gone quiet.", 7.0)
	if campaign:
		_focus_place("station", 900.0)
	LoadingScreen.close()
	ready_done = true


static func cloud_texture() -> Texture2D:
	## SWQ's seamless fractal noise (clouds, cloud shadows, ripples, fog edge)
	if _cloud_tex == null:
		var n := FastNoiseLite.new()
		n.seed = 77
		n.noise_type = FastNoiseLite.TYPE_PERLIN
		n.frequency = 0.012
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 5
		n.fractal_gain = 0.5
		var img := n.get_seamless_image(256, 256, false, false, 0.1, true)
		img.convert(Image.FORMAT_L8)
		img.generate_mipmaps()
		_cloud_tex = ImageTexture.create_from_image(img)
	return _cloud_tex


func _material(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("cloud_tex", cloud_texture())
	m.set_shader_parameter("region_size", Vector2(T.W * T.CELL, T.H * T.CELL))
	_mats.append(m)
	return m


func _build() -> void:
	GameSettings.apply()
	var t0 := Time.get_ticks_msec()
	LoadingScreen.status("Scanning the region ...", 0.1)
	await Bg.run(get_tree(), func() -> void: terrain = TownTerrain.shared())
	var t1 := Time.get_ticks_msec()
	LoadingScreen.status("Raising the town ...", 0.4)
	_content = Node3D.new()
	_content.name = "Region"
	var info := {}
	await Bg.run(get_tree(), func() -> void: info.merge(_build_content()))
	add_child(_content)
	var t3 := Time.get_ticks_msec()
	LoadingScreen.status("Tuning frequencies ...", 0.9)
	_finish_build()
	stats = {"terrain_ms": t1 - t0, "content_ms": t3 - t1, "total_ms": Time.get_ticks_msec() - t0}
	stats.merge(info)
	print("M003 town build: ", stats)


## Worker: meshes and every instanced model, assembled under _content (not
## yet in the scene tree). Model meshes are cached for the session.
func _build_content() -> Dictionary:
	# terrain meshing and model building in parallel with each other's threads
	var protos := {}
	for b in terrain.buildings:
		protos[b[0]] = true
	for tr in terrain.trees:
		protos[tr[0]] = true
	protos["lamp"] = true
	for tp in TREES:
		protos[tp + "_far"] = true
	var jobs := []
	for p in protos:
		jobs.append({"name": p, "arrays": []})
	var todo := []
	for j in jobs:
		if not _meshes_cache.has(j["name"]):
			todo.append(j)
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void: todo[i]["arrays"] = TownModels.arrays(todo[i]["name"]), todo.size(), -1, true)
	var mesh := TownMesher.build(terrain)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var surf := _material("res://src/town/shaders/town_surface.gdshader")
	var tris := 0
	for arr: Array in mesh["terrain"]:
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(0, surf)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		# the terrain only receives shadows: its gentle hills cast little,
		# and it would be most of every shadow pass
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_content.add_child(mi)
		tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	if not (mesh["water"] as Array).is_empty():
		var wm := ArrayMesh.new()
		wm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh["water"])
		wm.surface_set_material(0, _material("res://src/town/shaders/town_water.gdshader"))
		var wi := MeshInstance3D.new()
		wi.mesh = wm
		wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_content.add_child(wi)
	_fog_floor()
	surf.set_shader_parameter("mark_a", Vector3(T.STATION.x, 0, T.STATION.y))
	surf.set_shader_parameter("mark_b", Vector3(T.FARM_M001.x, 0, T.FARM_M001.y))
	# the instanced models
	var bmat := _material("res://src/town/shaders/town_building.gdshader")
	var tmat := _material("res://src/town/shaders/town_building.gdshader")
	tmat.set_shader_parameter("sway", 0.012)
	for j in todo:
		var am := ArrayMesh.new()
		if not (j["arrays"] as Array).is_empty():
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, j["arrays"])
		_meshes_cache[j["name"]] = am
	var meshes := _meshes_cache
	var per := {}
	for b in terrain.buildings:
		if not per.has(b[0]):
			per[b[0]] = []
		(per[b[0]] as Array).append([Transform3D(Basis(Vector3.UP, b[2]), b[1]), b[3], float(b[4])])
	var tiles := {}            ## "proto|tx|tz" -> items
	for tr in terrain.trees:
		var basis := Basis(Vector3.UP, tr[3]).scaled(Vector3.ONE * float(tr[2]))
		var pos: Vector3 = tr[1]
		var key := "%s|%d|%d" % [tr[0], floori(pos.x / TILE), floori(pos.z / TILE)]
		if not tiles.has(key):
			tiles[key] = []
		(tiles[key] as Array).append([Transform3D(basis, pos), tr[4], 0.0])
	per["lamp"] = []
	for p: Vector3 in terrain.lamps:
		(per["lamp"] as Array).append([Transform3D(Basis(Vector3.UP, 0.0), p), Color(0.5, 0.5, 0.5), 0.0])
	var instances := 0
	var mtris := 0
	for key: String in tiles:
		var parts := key.split("|")
		var items: Array = tiles[key]
		var centre := Vector3((int(parts[1]) + 0.5) * TILE, 0.0, (int(parts[2]) + 0.5) * TILE)
		for far in [false, true]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = meshes[parts[0] + ("_far" if far else "")]
			mm.instance_count = items.size()
			for i in items.size():
				var t: Transform3D = items[i][0]
				t.origin -= centre
				mm.set_instance_transform(i, t)
				var c: Color = items[i][1]
				mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, 0.0))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.position = centre
			mmi.material_override = tmat
			if far:
				mmi.visibility_range_begin = LOD_NEAR
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				mmi.visibility_range_end = LOD_NEAR
				instances += items.size()
				mtris += (meshes[parts[0]] as ArrayMesh).surface_get_array_index_len(0) / 3 * items.size()
			_content.add_child(mmi)
	for name: String in per:
		var items: Array = per[name]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = meshes[name]
		mm.instance_count = items.size()
		for i in items.size():
			mm.set_instance_transform(i, items[i][0])
			var c: Color = items[i][1]
			mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, items[i][2]))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "mm_" + name
		mmi.multimesh = mm
		var tree := name.begins_with("conifer") or name.begins_with("broad") or name == "bare"
		mmi.material_override = tmat if tree else bmat
		if name in ["car", "grave", "lamp", "pickup"]:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = 900.0
		_content.add_child(mmi)
		instances += items.size()
		var mt: int = 0
		if (meshes[name] as ArrayMesh).get_surface_count() > 0:
			mt = (meshes[name] as ArrayMesh).surface_get_array_index_len(0) / 3
		mtris += mt * items.size()
	return {"terrain_tris": tris, "buildings": terrain.buildings.size(), "trees": terrain.trees.size(),
		"lamps": terrain.lamps.size(), "instances": instances, "instance_tris": mtris, "prototypes": per.size()}


## Main thread, once the region is in the tree.
func _finish_build() -> void:
	_environment()
	_labels_build()
	camera = TacticalCamera.new()
	camera.bounds = Rect2(0, 0, T.W * T.CELL, T.H * T.CELL)
	camera.zoom_min = 25.0
	camera.pitch_zoom_min = 25.0
	camera.zoom_max = 2600.0
	camera.pitch_close = -22.0
	camera.pitch_far = -64.0
	camera.far_plane = 9000.0
	camera.focus_lift = 0.0
	camera.tilt_keys = true
	add_child(camera)
	camera.near = 1.0
	var start := Vector3(1560, terrain.ground_at(Vector2(1560, 1300)), 1300)
	camera.focus_on(start, true)
	camera.yaw = deg_to_rad(-25.0)
	camera._goal_yaw = camera.yaw
	camera.distance = 1500.0
	camera._goal_distance = 1500.0
	sound = TownSound.new()
	sound.name = "Sound"
	add_child(sound)
	var q := GameSettings.quality()
	get_viewport().scaling_3d_scale = float(q["scale"])
	get_viewport().msaa_3d = q["msaa"]
	environment.ssao_enabled = bool(q["ssao"])
	environment.glow_enabled = bool(q["glow"])



## A wide floor beyond the region in the surface shader: the fog at the edge
## and beyond it are the same colour (SWQ's trick).
func _fog_floor() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(30000, 30000)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = Vector3(T.W * T.CELL * 0.5, 0.5, T.H * T.CELL * 0.5)
	mi.material_override = _mats[0]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_content.add_child(mi)


func _environment() -> void:
	environment = Environment.new()
	var e := environment
	e.background_mode = Environment.BG_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 6.0
	e.ssao_enabled = true
	e.ssao_radius = 3.0
	e.ssao_intensity = 1.2
	e.glow_enabled = true
	e.glow_hdr_threshold = 0.9
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_sky_affect = 0.0
	e.adjustment_enabled = true
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 600.0
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 1.5
	add_child(sun)


func set_night(v: bool) -> void:
	night = v
	var e := environment
	var fog := FOG_NIGHT if v else FOG_DAY
	e.background_color = fog
	e.fog_light_color = fog
	if v:
		e.ambient_light_color = Color(0.26, 0.31, 0.46)
		e.ambient_light_energy = 0.42
		e.tonemap_exposure = 1.3
		e.glow_intensity = 1.0
		e.glow_bloom = 0.06
		e.fog_density = 0.00022
		e.adjustment_saturation = 0.85
		e.adjustment_contrast = 1.05
		sun.light_color = Color(0.55, 0.65, 0.95)
		sun.light_energy = 0.28
		sun.rotation_degrees = Vector3(-46.0, -30.0, 0.0)
	else:
		e.ambient_light_color = Color(0.62, 0.65, 0.7)
		e.ambient_light_energy = 0.75
		e.tonemap_exposure = 1.0
		e.glow_intensity = 0.3
		e.glow_bloom = 0.0
		e.fog_density = 0.0001
		e.adjustment_saturation = 0.8
		e.adjustment_contrast = 1.04
		sun.light_color = Color(1.0, 0.9, 0.76)
		sun.light_energy = 1.45
		sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
	var sd := -sun.global_transform.basis.z
	for m in _mats:
		m.set_shader_parameter("night", 1.0 if v else 0.0)
		m.set_shader_parameter("fog_color", Color(fog.r * 0.95, fog.g * 0.95, fog.b * 0.95))
		m.set_shader_parameter("sun_shift", Vector2(-sd.x, -sd.z) / maxf(-sd.y, 0.2))
	for l in _labels:
		l.modulate = Color(0.95, 0.9, 0.8) if not v else Color(1.0, 0.85, 0.6)
	if sound != null:
		sound.set_night(v)
	if hud != null:
		hud.refresh()


## What we know about each place: [title, note, status line]. The
## farmhouse is the one place a team can be sent (the M001 encounter).
const INFO := {
	"station": ["THE OLD STATION", "Our headquarters on Main Street. The receivers run day and night in the old dispatch room.", "HOME"],
	"farm": ["THE FARMHOUSE", "A family farm in the western woods. The lights have been on since dusk; nobody answers the phone. The dog's chain was found snapped.", "REPORTED  -  UNANSWERED SINCE DUSK"],
	"lake": ["WREN LAKE", "Cabins and a boathouse. Two anglers reported a hum over the water and a light under it.", "TWO REPORTS  -  UNCONFIRMED"],
	"tower": ["PINE RIDGE TRANSMITTER", "The county's radio mast. The signal's bearing points at the ridge, but not at the mast.", "BEARING 047  -  UNDER OBSERVATION"],
	"town_hall": ["TOWN HALL", "The council denies any fault at the Pine Ridge mast.", "NO ACTIVITY"],
	"church": ["ST. BRENDAN'S", "The bell has rung twice at night this month. The sexton says he was asleep.", "ONE REPORT"],
	"hospital": ["COUNTY HOSPITAL", "Three admissions for 'sleep disturbance' since the first of the month.", "WATCHING"],
	"school": ["CONSOLIDATED SCHOOL", "A teacher reported every radio in the physics room tuned itself to one frequency.", "ONE REPORT"],
	"mill": ["THE OLD MILL", "Disused since 1962. Teenagers say the wheel turns on still nights.", "RUMOUR"],
	"quarry": ["HARMON QUARRY", "Closed after a collapse in 1974. Ask Harmon why.", "OPEN QUESTION"],
	"drive_in": ["STARLITE DRIVE-IN", "Closed. The screen was found lit one night in August, with no power to the lot.", "ONE REPORT"],
	"chapel": ["CHAPEL AND CEMETERY", "Quiet. Fresh flowers on an unmarked grave every Sunday.", "NO ACTIVITY"],
	"holloway": ["THE HOLLOWAY PLACE", "Empty for years, deep in the north woods. A light was seen in an upstairs window.", "UNCONFIRMED"],
	"depot": ["RAIL DEPOT", "The night freight stopped here for no reason on the 12th.", "NO ACTIVITY"],
	"factory": ["THE CANNERY", "Working shifts. Nothing unusual reported.", "NO ACTIVITY"],
}
## Label priority: 0 always shown, 1 shown in the regional view, 2 only closer in
const TIER := {"station": 0, "farm": 0, "lake": 1, "tower": 1, "quarry": 1, "holloway": 1, "drive_in": 1, "mill": 2,
	"town_hall": 2, "church": 2, "hospital": 2, "school": 2, "chapel": 2, "depot": 2, "factory": 2}


func _labels_build() -> void:
	for p in terrain.places:
		var l := Label3D.new()
		l.text = str(p[2]).to_upper()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.fixed_size = true
		l.pixel_size = 0.0011
		l.font_size = 26
		l.outline_size = 9
		l.outline_modulate = Color(0.06, 0.07, 0.06, 0.85)
		l.no_depth_test = true
		l.render_priority = 10
		l.font = UiStyle.font("heading")
		var high := 30.0 if p[0] != "tower" else 120.0
		l.position = (p[1] as Vector3) + Vector3(0, high, 0)
		add_child(l)
		_labels.append(l)
		if p[0] == "station" or p[0] == "farm":
			l.font_size = 32
			l.font = UiStyle.font("title")


func _label_colour(i: int) -> Color:
	var id := str(terrain.places[i][0])
	if i == _hover_place:
		return UiStyle.PAPER.lightened(0.25)
	if id == "farm":
		return Color(0.86, 0.55, 0.47)
	if id == "station":
		return Color(0.75, 0.85, 0.72)
	return UiStyle.OFFWHITE


func _build_ui() -> void:
	if campaign:
		hud.add_separator("FIELD")
		hud.add_option("Esc  Return to the station", func() -> void: GameFlow.return_home(get_tree()))
	hud.add_separator("LIGHT")
	hud.add_option("N  Time", func() -> void: set_night(not night), func() -> String: return "night" if night else "day")
	hud.add_separator("LOOK AROUND")
	hud.add_option("Tab  Next place", func() -> void: _next_place(1))
	hud.add_option("O  Overview", func() -> void: _overview())
	hud.add_option("L  Labels", func() -> void: _toggle_labels(), func() -> String: return "on" if labels_on else "off")
	hud.add_option("Main menu", func() -> void: GameFlow.main_menu(get_tree()))
	hud.set_help("Pan  W A S D / right-drag      Rotate  Q E / middle-drag      Zoom  wheel      Tilt  R F\n" +
		"Click a place for what we know      Places  Tab      Overview  O      Labels  L      Day / night  N      FPS  F3      " +
		("Station  Esc" if campaign else "Menu  Esc"))
	# the place card: a sheet of old paper
	_card = PanelContainer.new()
	_card.theme_type_variation = "PaperPanel"
	_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_card.custom_minimum_size = Vector2(420, 0)
	_card.visible = false
	hud.root.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_card.add_child(col)
	_card_status = UiStyle.mono("", 13, UiStyle.EVIDENCE)
	col.add_child(_card_status)
	_card_title = UiStyle.heading("", 34, UiStyle.CHARCOAL)
	col.add_child(_card_title)
	_card_text = UiStyle.styled("", "PaperLabel", 16)
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.custom_minimum_size = Vector2(380, 0)
	col.add_child(_card_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	_deploy = Button.new()
	_deploy.text = "DEPLOY THE TEAM"
	_deploy.pressed.connect(_deploy_farm)
	row.add_child(_deploy)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func() -> void: _card.visible = false)
	row.add_child(close)


func _show_card(i: int) -> void:
	var id := str(terrain.places[i][0])
	var info: Array = INFO.get(id, [str(terrain.places[i][2]).to_upper(), "", ""])
	_card_title.text = info[0]
	_card_text.text = info[1]
	_card_status.text = info[2]
	_deploy.visible = id == "farm"
	_deploy.disabled = not campaign
	_deploy.text = "DEPLOY THE TEAM" if campaign else "DEPLOY  (start a New Game)"
	_card.visible = true
	_card.reset_size()
	var vp := hud.root.size
	_card.position = Vector2(vp.x - _card.size.x - 24, vp.y - _card.size.y - 120)


func _deploy_farm() -> void:
	if not campaign:
		return
	GameFlow.deploy(get_tree())


func _toggle_labels() -> void:
	labels_on = not labels_on


func _overview() -> void:
	camera.focus_on(Vector3(1500, 10, 1200))
	camera._goal_distance = 2400.0


func _focus_place(id: String, dist: float) -> void:
	for p in terrain.places:
		if p[0] == id:
			camera.focus_on(p[1], true)
			camera._goal_focus = p[1]
			camera.distance = dist
			camera._goal_distance = dist
			camera._apply()


func _next_place(dir: int) -> void:
	place_i = wrapi(place_i + dir, 0, terrain.places.size())
	var p: Array = terrain.places[place_i]
	camera.focus_on(p[1])
	camera._goal_distance = 260.0 if p[0] != "lake" else 700.0
	if p[0] == "tower":
		camera._goal_distance = 420.0
	_show_card(place_i)


## The place under the mouse: the nearest place marker or label on screen.
func _place_at(m: Vector2) -> int:
	var best := -1
	var best_d := 40.0
	for i in terrain.places.size():
		var w: Vector3 = terrain.places[i][1]
		for q: Vector3 in [w, _labels[i].global_position]:
			if camera.is_position_behind(q):
				continue
			if q == _labels[i].global_position and not _labels[i].visible:
				continue
			var d := camera.unproject_position(q).distance_to(m)
			if d < best_d:
				best_d = d
				best = i
	return best


func _unhandled_input(event: InputEvent) -> void:
	if not ready_done:
		return
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var i := _place_at(mb.position)
			if i >= 0:
				_show_card(i)
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_N:
				set_night(not night)
			KEY_TAB:
				_next_place(-1 if (event as InputEventKey).shift_pressed else 1)
			KEY_O:
				_overview()
			KEY_L:
				_toggle_labels()
				hud.refresh()
			KEY_H:
				hud.toggle_help()
			KEY_F3:
				hud.toggle_fps()
			KEY_ESCAPE:
				if _card.visible:
					_card.visible = false
				elif campaign:
					GameFlow.return_home(get_tree())
				else:
					GameFlow.main_menu(get_tree())


func _process(delta: float) -> void:
	if not ready_done:
		return
	# the focus rides on the ground; shadows reach as far as the view needs
	var f := camera._goal_focus
	camera._goal_focus.y = lerpf(f.y, terrain.ground_at(Vector2(f.x, f.z)), 1.0 - exp(-delta * 4.0))
	sun.directional_shadow_max_distance = clampf(camera.distance * 2.0, 250.0, 1800.0)
	camera.near = clampf(camera.distance * 0.01, 0.5, 20.0)
	_cloud += Vector2(9.0, 4.0) * delta
	for m in _mats:
		m.set_shader_parameter("cloud_offset", _cloud)
	var hp := _place_at(_mouse)
	if hp != _hover_place:
		_hover_place = hp
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hp >= 0 else Input.CURSOR_ARROW)
	_declutter()


## Labels: fewer when zoomed out (by tier), never on top of each other (the
## more important one wins), fading near the camera.
func _declutter() -> void:
	var order := range(_labels.size())
	order.sort_custom(func(a: int, b: int) -> bool: return int(TIER.get(terrain.places[a][0], 2)) < int(TIER.get(terrain.places[b][0], 2)))
	var taken: Array[Rect2] = []
	for i: int in order:
		var l := _labels[i]
		var id := str(terrain.places[i][0])
		var tier := int(TIER.get(id, 2))
		var want := labels_on and not camera.is_position_behind(l.global_position)
		if tier == 1 and camera.distance > 2900.0:
			want = false
		if tier == 2 and camera.distance > 1300.0:
			want = false
		var d := l.global_position.distance_to(camera.global_position)
		if d < 120.0:
			want = false
		if want:
			var sp := camera.unproject_position(l.global_position)
			# a fixed-size Label3D is ~1.45 x font_size pixels tall on screen here;
			# Barlow Condensed capitals ~0.62 em wide
			var px := float(l.font_size) * 1.45
			var w := float(l.text.length()) * px * 0.43 + 20.0
			var r := Rect2(sp - Vector2(w * 0.5, px * 0.6), Vector2(w, px * 1.2))
			for t in taken:
				if t.intersects(r):
					want = i == _hover_place
					break
			if want:
				taken.append(r)
		var target := 1.0 if want else 0.0
		var prev := l.modulate.a if l.visible else 0.0
		var a := lerpf(prev, target, 0.3)
		if absf(a - target) < 0.03:
			a = target
		var c := _label_colour(i)
		c.a = a
		l.modulate = c
		l.outline_modulate.a = 0.85 * a
		l.visible = a > 0.02
