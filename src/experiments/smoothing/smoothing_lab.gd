extends Node3D
## Smoothing experiment lab: the same voxel data meshed three ways, side by
## side under identical light.
##   columns:  A baseline cubes  |  C bevel + smooth normals  |  D surface nets
##   rows:     hunter (animated), creature (animated), armchair, rock, house corner
## Keys: 1-5 focus a row, Space idle/walk, L day/night, T wireframe,
## P crowd stress test (off / A / C / D), F3 stats, Esc back to the menu.
## Camera: the game's TacticalCamera (WASD, Q/E, wheel, mouse drags).

const VARIANTS := ["A", "D", "E"]
const MODES := {"A": 0, "C": 1, "D": 2, "E": 3}
const NAMES := {"A": "A\ncubes", "C": "C\nbevel + smooth", "D": "D\nsurface nets", "E": "E\nselective"}
const CENTER := Vector3(22, 0, 14)
const ROWS := [["hunter", 0.0, 2.4], ["creature", 4.0, 2.8], ["armchair", 8.0, 2.0], ["rock", 11.5, 2.6], ["corner", 16.5, 4.6]]
const HUNTER_LOOK := 0

var mats := {}
var stats := {}               ## asset -> variant -> {"tris", "ms"}
var hunters := {}             ## variant -> HunterRig
var creatures := {}           ## variant -> CreatureRig
var hunter_parts := {}        ## variant -> {part: ArrayMesh}
var camera: TacticalCamera
var walking := false
var night := true
var crowd_mode := 0
var _crowd: Node3D
var _env: Environment
var _sun: DirectionalLight3D
var _lamps: Array[Light3D] = []
var _label: Label
var _status: Label
var _built := false


func _ready() -> void:
	RenderingServer.set_debug_generate_wireframes(true)
	for variant in VARIANTS:
		var m := ShaderMaterial.new()
		m.shader = load("res://src/experiments/smoothing/smooth_voxel.gdshader")
		m.set_shader_parameter("mode", MODES[variant])
		mats[variant] = m
	_ui()
	_status.text = "Building A, D and E (D and E run in GDScript: several seconds) ..."
	await get_tree().process_frame
	await get_tree().process_frame
	_build()
	_built = true
	_status.text = ""
	_update_label()


# --- building ------------------------------------------------------------------------------

func _pos(row: int, vi: int) -> Vector3:
	var r: Array = ROWS[row]
	return CENTER + Vector3((vi - 1) * float(r[2]), 0, float(r[1]))


func _arrays(v: VoxelVolume, variant: String) -> Array:
	match variant:
		"A": return SmoothMeshers.baseline(v)
		"C": return SmoothMeshers.beveled(v)
		"E": return SelectiveMesher.build(v)
	return SmoothMeshers.surface_nets(v)


func _record(asset: String, variant: String, tris: int, ms: float) -> void:
	if not stats.has(asset):
		stats[asset] = {}
	var s: Dictionary = stats[asset].get(variant, {"tris": 0, "ms": 0.0})
	s["tris"] = int(s["tris"]) + tris
	s["ms"] = float(s["ms"]) + ms
	stats[asset][variant] = s


## Meshes one volume three ways; returns {variant: ArrayMesh}.
func _three(asset: String, v: VoxelVolume) -> Dictionary:
	var out := {}
	for variant in VARIANTS:
		var t0 := Time.get_ticks_usec()
		var arr := _arrays(v, variant)
		_record(asset, variant, SmoothMeshers.tris(arr), float(Time.get_ticks_usec() - t0) / 1000.0)
		out[variant] = SmoothMeshers.to_mesh(arr, mats[variant])
	return out


func _build() -> void:
	_environment()
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.2, 0.2, 0.19)
	fm.roughness = 0.95
	floor_mi.material_override = fm
	floor_mi.position = CENTER + Vector3(0, 0, 8)
	add_child(floor_mi)
	_build_hunters()
	_build_creatures()
	_build_static("armchair", 2, _armchair_volume(), Vector3.ZERO, PI)
	_build_static("rock", 3, _rock_volume(), Vector3.ZERO, 0.0)
	var corner := _corner_volume()
	_build_static("corner", 4, corner[0], corner[1], PI * 0.75)
	for vi in 3:
		var l := Label3D.new()
		l.text = NAMES[VARIANTS[vi]]
		l.font_size = 44
		l.pixel_size = 0.004
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.outline_size = 10
		l.modulate = Color(0.9, 0.9, 0.86)
		l.position = _pos(0, vi) + Vector3(0, 2.25, 0)
		add_child(l)
	camera = TacticalCamera.new()
	camera.zoom_min = 1.6
	add_child(camera)
	camera.focus_on(CENTER + Vector3(0, 0.0, 0.0), true)
	camera.distance = 14.0
	camera._goal_distance = 14.0
	camera.yaw = 0.0
	camera._goal_yaw = 0.0
	_lights()
	_set_night(true)


func _build_hunters() -> void:
	var look := HunterLooks.look(HUNTER_LOOK)
	var sculpt := HumanoidSculpt.new(look)
	var vols := {}
	for part in HumanoidSculpt.PARTS:
		var g := sculpt.build_grid(part)
		EliSculpt._shade(g)
		var vol := VoxelVolume.from_eli(g, HumanoidSculpt.VS)
		_hunter_sharpness(vol, part, int((look["face"] as Dictionary).get("skin", 0xc89a80)))
		vols[part] = vol
	for variant in VARIANTS:
		hunter_parts[variant] = {}
	# the parts in parallel (pure functions); results gathered on this thread
	var jobs := []
	for part in vols:
		for variant in VARIANTS:
			jobs.append({"part": part, "variant": variant, "vol": vols[part], "arr": [], "ms": 0.0})
	var task := WorkerThreadPool.add_group_task(_hunter_job.bind(jobs), jobs.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(task)
	for j in jobs:
		_record("hunter", j["variant"], SmoothMeshers.tris(j["arr"]), j["ms"])
		hunter_parts[j["variant"]][j["part"]] = SmoothMeshers.to_mesh(j["arr"], mats[j["variant"]])
	var base_meshes := HumanoidSculpt.meshes(look, HumanoidRig.material_for(look))
	for vi in 3:
		var variant: String = VARIANTS[vi]
		var rig := HunterRig.new(look)
		rig.position = _pos(0, vi)
		rig.rotation.y = PI
		add_child(rig)
		rig.light.visible = false
		# swap every part's mesh for this variant's (same part space)
		for mi in rig.parts:
			for part in base_meshes:
				if base_meshes[part] == mi.mesh:
					mi.mesh = hunter_parts[variant][part]
					mi.material_override = null
					break
		hunters[variant] = rig


## E's materials on a person: skin, head and hands smooth; arms and the
## body's cloth in between; legs a little firmer; boots, belts and dark
## leather details sharp (approximated per part and by colour).
const PART_SHARP := {"head": 0.1, "hand": 0.25, "uarm": 0.35, "farm": 0.35, "chest": 0.45, "pelvis": 0.5,
	"thigh": 0.5, "shin": 0.55, "foot": 0.95}


func _hunter_sharpness(vol: VoxelVolume, part: String, skin: int) -> void:
	var base := part.trim_suffix("_l").trim_suffix("_r")
	var s0: float = PART_SHARP.get(base, 0.5)
	var sk := Color.hex((skin << 8) | 0xff)
	vol.sharp.resize(vol.col.size())
	for i in vol.col.size():
		var c := vol.col[i]
		if c < 0 or c > 0xffffff:
			vol.sharp[i] = s0
			continue
		var cc := Color.hex((c << 8) | 0xff)
		var s := s0
		# skin tones (any shade of the look's skin): smooth
		var ratio := Vector3(cc.r, cc.g, cc.b).normalized().dot(Vector3(sk.r, sk.g, sk.b).normalized())
		if ratio > 0.995 and cc.v > sk.v * 0.55:
			s = minf(s, 0.12)
		# very dark, low-saturation details (belts, straps, soles, gun metal): sharp
		elif cc.v < 0.17 and cc.s < 0.45:
			s = maxf(s, 0.85)
		vol.sharp[i] = s


func _hunter_job(i: int, jobs: Array) -> void:
	var j: Dictionary = jobs[i]
	var t0 := Time.get_ticks_usec()
	j["arr"] = _arrays(j["vol"], j["variant"])
	j["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0


func _build_creatures() -> void:
	for vi in 3:
		var variant: String = VARIANTS[vi]
		CreatureRig.part_hook = func(_name: String, g: VoxelGrid) -> ArrayMesh:
			var t0 := Time.get_ticks_usec()
			var cv := VoxelVolume.from_crusoe(g)
			cv.fill_sharp(0.08)
			var arr := _arrays(cv, variant)
			_record("creature", variant, SmoothMeshers.tris(arr), float(Time.get_ticks_usec() - t0) / 1000.0)
			return SmoothMeshers.to_mesh(arr, mats[variant])
		var c := CreatureRig.new()
		c.position = _pos(1, vi)
		c.rotation.y = PI + 0.5
		add_child(c)
		creatures[variant] = c
	CreatureRig.part_hook = Callable()


func _build_static(asset: String, row: int, v: VoxelVolume, pivot: Vector3, yaw: float) -> void:
	var three := _three(asset, v)
	for vi in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = three[VARIANTS[vi]]
		var holder := Node3D.new()
		holder.position = _pos(row, vi)
		holder.rotation.y = yaw
		add_child(holder)
		holder.add_child(mi)
		mi.position = -pivot


func _armchair_volume() -> VoxelVolume:
	var k := PropKit.new()
	Props._armchair(k)
	return VoxelVolume.from_crusoe(k.grid(), {VoxelModel.SOFT: 0.4, VoxelModel.RIGID: 1.0, VoxelModel.GLOSSY: 1.0})


func _rock_volume() -> VoxelVolume:
	# a weathered boulder half sunk in a mound of earth, 5 cm voxels
	var vs := 0.05
	var g := VoxelGrid.new(Vector3i(44, 26, 44), vs, Vector3(-1.1, 0, -1.1))
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 1.6
	for y in 26:
		for z in 44:
			for x in 44:
				var p := Vector3(-1.1, 0, -1.1) + (Vector3(x, y, z) + Vector3(0.5, 0.5, 0.5)) * vs
				var nz := noise.get_noise_3dv(p)
				var rock := (p - Vector3(0.05, 0.25, 0.0)) / Vector3(0.62, 0.5, 0.5)
				var dr := rock.length() - 1.0 + nz * 0.18
				var mound := p.y - (0.22 * exp(-Vector2(p.x, p.z).length_squared() * 1.6) + nz * 0.04)
				if dr < 0.0:
					var c := Color8(0x6a, 0x6a, 0x64).lerp(Color8(0x50, 0x52, 0x4c), clampf(nz + 0.5, 0.0, 1.0))
					if p.y > 0.55 and nz > 0.05:
						c = c.lerp(Color8(0x40, 0x4c, 0x32), 0.7)     # moss on top
					g.set_v(x, y, z, 1, c)
				elif mound < 0.0:
					g.set_v(x, y, z, 1, Color8(0x3e, 0x34, 0x28).lerp(Color8(0x35, 0x40, 0x2a), clampf(nz * 2.0 + 0.5, 0.0, 1.0)))
	var rv := VoxelVolume.from_crusoe(g)
	rv.fill_sharp(0.12)
	return rv


## The farmhouse's south-west corner (living room): walls, windows, corner
## boards, floor and skirting, from the M001 map data. Returns [volume, pivot].
func _corner_volume() -> Array:
	var w := WorldVoxels.new(FarmLayout.SIZE)
	FarmBuilder.new(w).build()
	var lo := Vector3(15.6, 0.0, 22.0)
	var hi := Vector3(18.8, 3.05, 25.4)
	var v := VoxelVolume.from_world(w, lo, hi, {WorldVoxels.TRIM: 1.0, WorldVoxels.WALL: 0.9, WorldVoxels.WALL_IN: 0.9,
		WorldVoxels.FLOOR: 0.95, WorldVoxels.FOUNDATION: 0.6, WorldVoxels.ROOF_TRIM: 1.0})
	return [v, Vector3((lo.x + hi.x) * 0.5, 0.0, (lo.z + hi.z) * 0.5)]


# --- lighting ------------------------------------------------------------------------------

func _environment() -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.ssao_enabled = true
	_env.ssao_radius = 0.6
	_env.ssao_intensity = 1.4
	_env.glow_enabled = true
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 40.0
	_sun.shadow_bias = 0.03
	_sun.shadow_normal_bias = 1.0
	add_child(_sun)


func _lights() -> void:
	# one warm practical per exhibit at the same relative spot: identical
	# light on A, C and D (shadows on the animated rows)
	for row in ROWS.size():
		for vi in 3:
			var o := OmniLight3D.new()
			o.light_color = Color(1.0, 0.72, 0.45)
			o.light_energy = 1.6
			o.omni_range = 4.5 if row < 4 else 6.0
			o.omni_attenuation = 1.3
			o.shadow_enabled = row <= 1
			o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
			o.position = _pos(row, vi) + Vector3(-0.9, 1.7, 1.1)
			add_child(o)
			_lamps.append(o)


func _set_night(v: bool) -> void:
	night = v
	if v:
		_env.background_color = Color(0.01, 0.012, 0.02)
		_env.ambient_light_color = Color(0.32, 0.38, 0.55)
		_env.ambient_light_energy = 0.12
		_env.tonemap_exposure = 1.2
		_sun.light_color = Color(0.55, 0.65, 0.92)
		_sun.light_energy = 0.35
		_sun.rotation_degrees = Vector3(-38, 152, 0)
	else:
		_env.background_color = Color(0.42, 0.45, 0.48)
		_env.ambient_light_color = Color(0.6, 0.64, 0.7)
		_env.ambient_light_energy = 0.8
		_env.tonemap_exposure = 1.0
		_sun.light_color = Color(1.0, 0.92, 0.82)
		_sun.light_energy = 1.4
		_sun.rotation_degrees = Vector3(-40, -35, 0)
	for l in _lamps:
		l.visible = v
	_update_label()


# --- crowd stress test -----------------------------------------------------------------------

func _set_crowd(mode: int) -> void:
	crowd_mode = mode
	if _crowd != null:
		_crowd.queue_free()
		_crowd = null
	if mode == 0:
		camera.focus_on(CENTER)
		_update_label()
		return
	var variant: String = VARIANTS[mode - 1]
	_crowd = Node3D.new()
	add_child(_crowd)
	var rig: HunterRig = hunters[variant]
	var origin := CENTER + Vector3(0, 0, 24)
	var count := 48
	# one MultiMesh per body part (static pose copied from the live figure)
	for mi in rig.parts:
		if mi.mesh == null:
			continue
		var local := rig.global_transform.affine_inverse() * mi.global_transform
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mi.mesh
		mm.instance_count = count
		for k in count:
			var t := Transform3D(Basis(Vector3.UP, PI + 0.3 * sin(k * 1.7)), origin + Vector3((k % 8 - 3.5) * 1.1, 0, (k / 8 - 2.5) * 1.3))
			mm.set_instance_transform(k, t * local)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mi.material_override
		_crowd.add_child(mmi)
	camera.focus_on(origin)
	_update_label()


# --- UI --------------------------------------------------------------------------------------

func _ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	var root := Control.new()
	root.theme = UiStyle.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(root)
	_label = UiStyle.label("", 14, UiStyle.TEXT)
	_label.add_theme_stylebox_override("normal", UiStyle.panel(0.8))
	_label.position = Vector2(12, 12)
	root.add_child(_label)
	_status = UiStyle.label("", 20, UiStyle.ACCENT)
	_status.set_anchors_preset(Control.PRESET_CENTER)
	_status.position = Vector2(-360, -20)
	root.add_child(_status)


func _update_label() -> void:
	if _label == null:
		return
	var s := "SMOOTHING LAB    A baseline cubes   D surface nets   E selective smoothing\n"
	s += "1-5 row   Space %s   L %s   T wireframe   P crowd: %s   Esc menu\n" % [
		"walk -> idle" if walking else "idle -> walk", "night -> day" if night else "day -> night",
		["off", "48 x A", "48 x D", "48 x E"][crowd_mode]]
	s += "%d FPS  %.1f ms   draws %d   prims %.2fM\n\n" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6]
	s += "triangles / build ms     A               D               E\n"
	for r in ROWS:
		var a: String = r[0]
		if not stats.has(a):
			continue
		var line := "%-10s" % a
		for v in VARIANTS:
			var st: Dictionary = stats[a].get(v, {"tris": 0, "ms": 0.0})
			line += "   %7d / %5.0f" % [st["tris"], st["ms"]]
		s += line + "\n"
	_label.text = s


var _t := 0.0


func _process(delta: float) -> void:
	if not _built:
		return
	for v in hunters:
		var rig: HunterRig = hunters[v]
		rig.speed = 1.4 if walking else 0.0
		rig.preview_dir = Vector2(0, -1) if walking else Vector2.ZERO
		rig.animate(delta)
	for v in creatures:
		var c: CreatureRig = creatures[v]
		c.moving = walking
		c.animate(delta)
	_t += delta
	if _t > 0.5:
		_t = 0.0
		_update_label()


func _unhandled_input(event: InputEvent) -> void:
	if not _built or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var kc := (event as InputEventKey).physical_keycode
	match kc:
		KEY_ESCAPE:
			get_tree().change_scene_to_file("res://src/menu/main_menu.tscn")
		KEY_SPACE:
			walking = not walking
			_update_label()
		KEY_L:
			_set_night(not night)
		KEY_T:
			var vp := get_viewport()
			vp.debug_draw = Viewport.DEBUG_DRAW_DISABLED if vp.debug_draw == Viewport.DEBUG_DRAW_WIREFRAME else Viewport.DEBUG_DRAW_WIREFRAME
		KEY_P:
			_set_crowd((crowd_mode + 1) % 4)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			var row := kc - KEY_1
			camera.focus_on(_pos(row, 1))
			camera._goal_distance = 6.0 if row < 4 else 9.0
