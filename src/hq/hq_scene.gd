class_name HqScene
extends Node3D
## M002 - The Old Station: the headquarters visual prototype. Builds the
## station (StationBuilder -> WorldVoxels -> chunk meshes), its ground,
## props and figures (StationProps), the Listening Room's animated
## equipment (ListeningRoom), light (StationLighting) and sound
## (StationSound). No gameplay: look around.
##
## Views (1-5 or C): exterior, roof off, upper floor, ground floor, basement.
## The cut views slice the walls a little above the floor of that level and
## hide what stands on the levels above. N: day / night. Tab: a tour of the
## rooms. Everything is built once at load; nothing is rebuilt during play.

const L := preload("res://src/hq/station_layout.gd")
const VIEWS := ["Exterior", "Roof off", "Upper floor", "Ground floor", "Basement"]
const TOUR := ["listening", "ops", "lab", "bay1", "bay2", "office", "cells", "armory", "infirmary", "kitchen", "dorm",
	"founders", "dorm2", "archive", "boiler", "shelter", "sealed", "lobby", "roof"]

var world: WorldVoxels
var chunks := {}
var lighting: StationLighting
var camera: TacticalCamera
var hud: ViewerHud
var sound: StationSound
var props: StationProps
var view := 0
var tour_i := -1
var stats := {}
var _world_mat: ShaderMaterial
var _roof_mat: ShaderMaterial
var _glass_mat: ShaderMaterial
var _ground: MeshInstance3D
var ready_done := false


func _ready() -> void:
	hud = ViewerHud.new()
	add_child(hud)
	hud.set_title("THE OLD STATION   -   headquarters prototype")
	hud.set_loading(true, "Opening the station ...")
	await get_tree().process_frame
	await get_tree().process_frame
	_build()
	hud.set_loading(false)
	_build_ui()
	set_view(0)
	hud.caption("The Old Station, Main Street. Fire and police, 1958 - 1991. Ours since the spring.", 7.0)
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
	world = WorldVoxels.new(L.SIZE)
	StationBuilder.new(world).build()
	var t1 := Time.get_ticks_msec()
	_world_mat = ShaderMaterial.new()
	_world_mat.shader = load("res://src/voxel/shaders/voxel_world.gdshader")
	_roof_mat = _world_mat.duplicate()
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = load("res://src/voxel/shaders/voxel_glass.gdshader")
	var cb := b.grow(0.35)
	for m in [_world_mat, _glass_mat]:
		m.set_shader_parameter("cut_box", Vector4(cb.position.x, cb.position.y, cb.end.x, cb.end.y))
	var vox := Node3D.new()
	vox.name = "Structure"
	add_child(vox)
	chunks = world.build_meshes(vox, _world_mat, _roof_mat, _glass_mat)
	var t2 := Time.get_ticks_msec()
	_ground = StationGround.build()
	add_child(_ground)
	# dark earth under everything: a cut view looks past the cut walls and
	# under the edge of the (paper-thin) ground, which would show the sky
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
	lighting = StationLighting.new()
	lighting.name = "Lighting"
	add_child(lighting)
	var t3 := Time.get_ticks_msec()
	props = StationProps.new()
	props.name = "Props"
	add_child(props)
	props.build(lighting)
	var t4 := Time.get_ticks_msec()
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
	stats = {"structure_ms": t1 - t0, "mesh_ms": t2 - t1, "ground_light_ms": t3 - t2, "props_ms": t4 - t3,
		"structure_tris": chunks.get("tris", 0), "chunks": (chunks["main"] as Array).size() + (chunks["roof"] as Array).size() + (chunks["glass"] as Array).size()}
	stats.merge(props.stats)
	print("M002 station build: ", stats)


func _apply_quality() -> void:
	var q := GameSettings.quality()
	var vp := get_viewport()
	vp.scaling_3d_scale = float(q["scale"])
	vp.msaa_3d = q["msaa"]
	lighting.apply_quality(bool(q["practical_shadows"]), bool(q["ssao"]), bool(q["glow"]))


func _build_ui() -> void:
	hud.add_separator("VIEW")
	for i in VIEWS.size():
		var k := i
		hud.add_option("%d  %s" % [i + 1, VIEWS[i]], func() -> void: set_view(k), func() -> String: return "o" if view == k else "")
	hud.add_separator("LIGHT")
	hud.add_option("N  Time", func() -> void: _toggle_night(), func() -> String: return "night" if lighting.night else "day")
	hud.add_separator("LOOK AROUND")
	hud.add_option("Tab  Next room", func() -> void: _tour(1))
	hud.add_option("V  Visuals", func() -> void: VisualStyle.set_experimental(not VisualStyle.experimental),
		func() -> String: return "smoothed" if VisualStyle.experimental else "original")
	hud.add_option("Esc  Main menu", func() -> void: _to_menu())
	hud.set_help("Pan  W A S D / right-drag      Rotate  Q E / middle-drag      Zoom  wheel      Tilt  R F\n" +
		"Views  1 - 5 or C      Day / night  N      Rooms  Tab      Smoothing  V      FPS  F3      Help  H      Menu  Esc")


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
	# what stands on each level: hidden when the view is below it; in a cut
	# view the ceiling lamps and high shelves of that level go too
	var top_level: String = ["roof", "roof", "upper", "ground", "basement"][view]
	var order := ["basement", "ground", "upper", "roof"]
	for lvl in order:
		props.set_level_visible(lvl, order.find(lvl) <= order.find(top_level) and not (lvl == "roof" and roof_off),
			not (view >= 2 and lvl == top_level))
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
	set_view({"basement": 4, "ground": 3, "upper": 2, "roof": 0}[lvl])
	var y: float = L.LEVEL_Y[lvl]
	camera.focus_on(Vector3(rect.get_center().x, y, rect.get_center().y))
	camera._goal_distance = clampf(maxf(rect.size.x, rect.size.y) * 1.5 + 4.0, 9.0, 40.0) if room != "roof" else 34.0
	hud.caption(str(r[2]), 6.0)


func _to_menu() -> void:
	get_tree().change_scene_to_file("res://src/menu/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if not ready_done:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).physical_keycode
		match kc:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				set_view(kc - KEY_1)
			KEY_C:
				set_view((view + 1) % VIEWS.size())
			KEY_N:
				_toggle_night()
				hud.refresh()
			KEY_TAB:
				_tour(-1 if (event as InputEventKey).shift_pressed else 1)
			KEY_V:
				VisualStyle.set_experimental(not VisualStyle.experimental)
				hud.refresh()
			KEY_H:
				hud.toggle_help()
			KEY_F3:
				hud.toggle_fps()
			KEY_ESCAPE:
				_to_menu()
