class_name VisualStyle
extends RefCounted
## Visual pass experiment: two looks for the same map, switchable in play
## (V). "original" is M001 as delivered; "experimental" uses selectively
## smoothed voxel meshes (SelectiveMesher, variant E) per asset type. Both
## mesh sets are built once at load; switching only swaps meshes /
## visibility (no rebuilding during play). The choice persists in settings.
##
## Registries are static and reset when a map is built.

static var experimental := true
static var _swaps := []          ## [GeometryInstance3D, original Mesh, experimental Mesh]
static var _pairs := []          ## [original Node3D, experimental Node3D]


static func reset() -> void:
	_swaps.clear()
	_pairs.clear()
	experimental = str(GameSettings.get_value("visual_style")) != "original"


static func swap(mi: MeshInstance3D, original: Mesh, smoothed: Mesh) -> void:
	_swaps.append([mi, original, smoothed])
	mi.mesh = smoothed if experimental else original


static func pair(original: Node3D, smoothed: Node3D) -> void:
	_pairs.append([original, smoothed])
	original.visible = not experimental
	smoothed.visible = experimental


static func set_experimental(v: bool) -> void:
	experimental = v
	GameSettings.set_value("visual_style", "experimental" if v else "original")
	for s in _swaps:
		var mi: MeshInstance3D = s[0]
		if is_instance_valid(mi):
			mi.mesh = s[2] if v else s[1]
	for p in _pairs:
		if is_instance_valid(p[0]):
			(p[0] as Node3D).visible = not v
		if is_instance_valid(p[1]):
			(p[1] as Node3D).visible = v


## Experimental mesh of a Crusoe VoxelGrid: kind -> sharpness map, material.
static func smooth_mesh(g: VoxelGrid, sharp_by_kind: Dictionary, material: Material, iterations := 10, rate := 0.6) -> ArrayMesh:
	var v := VoxelVolume.from_crusoe(g, sharp_by_kind)
	var arr := SelectiveMesher.build(v, iterations, rate)
	var m := ArrayMesh.new()
	if not arr.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(0, material)
	return m


static var _mats := {}


## The voxel_smooth material, by variant: "" props / vehicles, "plant"
## (wind sway, see-through near the camera), "creature".
static func material(variant := "") -> ShaderMaterial:
	if _mats.has(variant):
		return _mats[variant]
	var m := ShaderMaterial.new()
	m.shader = load("res://src/voxel/shaders/voxel_smooth.gdshader")
	match variant:
		"plant":
			m.set_shader_parameter("bend", 0.012)
			m.set_shader_parameter("flutter", 0.004)
			m.set_shader_parameter("see_through", 1.0)
			m.set_shader_parameter("jitter", 0.08)
		"creature":
			m.set_shader_parameter("jitter", 0.02)
	_mats[variant] = m
	return m


## Hunters: smooth skin and head, cloth in between, boots / straps / dark
## leather sharp (per body part, refined by colour). From the smoothing lab.
const PART_SHARP := {"head": 0.1, "hand": 0.25, "uarm": 0.35, "farm": 0.35, "chest": 0.45, "pelvis": 0.5,
	"thigh": 0.5, "shin": 0.55, "foot": 0.95}


static func hunter_sharpness(vol: VoxelVolume, part: String, skin: int) -> void:
	## Also sets each voxel's material class (UV.y in the character shader):
	## 1 cloth, 3 hair, 6 skin, 7 leather (boots, belts, straps, gloves).
	var base := part.trim_suffix("_l").trim_suffix("_r")
	var s0: float = PART_SHARP.get(base, 0.5)
	var sk := Color.hex((skin << 8) | 0xff)
	vol.sharp.resize(vol.col.size())
	vol.kind.resize(vol.col.size())
	vol.kind.fill(7 if base == "foot" else 1)
	for i in vol.col.size():
		var c := vol.col[i]
		if c < 0 or c > 0xffffff:
			vol.sharp[i] = s0
			continue
		var cc := Color.hex((c << 8) | 0xff)
		var s := s0
		var ratio := Vector3(cc.r, cc.g, cc.b).normalized().dot(Vector3(sk.r, sk.g, sk.b).normalized())
		if ratio > 0.995 and cc.v > sk.v * 0.55:
			s = minf(s, 0.12)
			vol.kind[i] = 6
		elif base == "head":
			vol.kind[i] = 3                     # hair, brows, beard: soft-ish, a little sheen
			s = 0.3
		elif cc.v < 0.17 and cc.s < 0.45:
			s = maxf(s, 0.85)
			vol.kind[i] = 7
		vol.sharp[i] = s


## The 15 experimental part meshes of a hunter look ({part: ArrayMesh}),
## built in parallel on the WorkerThreadPool.
static var _parts_cache := {}
static var _parts_mutex := Mutex.new()


static func hunter_parts(look: Dictionary, material: Material) -> Dictionary:
	# M003: cached per look for the session (the station, the mission and
	# every return trip share the smoothed figures); built on any thread
	var key := str(look.get("key", "")) + "#" + str(material.get_instance_id())
	_parts_mutex.lock()
	var hit: Variant = _parts_cache.get(key)
	_parts_mutex.unlock()
	if hit != null:
		return hit
	var built := _hunter_parts_build(look, material)
	_parts_mutex.lock()
	_parts_cache[key] = built
	_parts_mutex.unlock()
	return built


static func _hunter_parts_build(look: Dictionary, material: Material) -> Dictionary:
	var sculpt := HumanoidSculpt.new(look)
	var skin := int((look["face"] as Dictionary).get("skin", 0xc89a80))
	var jobs := []
	for part in HumanoidSculpt.PARTS:
		var g := sculpt.build_grid(part)
		EliSculpt._shade(g)
		var vol := VoxelVolume.from_eli(g, HumanoidSculpt.VS)
		hunter_sharpness(vol, part, skin)
		var proxy := vol.downsample2()
		proxy.fill_sharp(0.3)
		jobs.append({"part": part, "vol": vol, "arr": [], "proxy": proxy, "parr": []})
	var task := WorkerThreadPool.add_group_task(_part_job.bind(jobs), jobs.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var out := {}
	for j in jobs:
		var m := ArrayMesh.new()
		var arr: Array = j["arr"]
		if not arr.is_empty():
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(0, material)
		out[j["part"]] = m
		var pm := ArrayMesh.new()
		var parr: Array = j["parr"]
		if not parr.is_empty():
			pm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parr)
			pm.surface_set_material(0, shadow_material())
		out["shadow:" + str(j["part"])] = pm
	return out


static var _shadow_mat: StandardMaterial3D


static func shadow_material() -> StandardMaterial3D:
	if _shadow_mat == null:
		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _shadow_mat


static func _part_job(i: int, jobs: Array) -> void:
	var j: Dictionary = jobs[i]
	j["arr"] = SelectiveMesher.build(j["vol"], 8, 0.55)
	j["parr"] = SelectiveMesher.build(j["proxy"], 4, 0.5)
