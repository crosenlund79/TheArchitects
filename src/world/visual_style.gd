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
		var ratio := Vector3(cc.r, cc.g, cc.b).normalized().dot(Vector3(sk.r, sk.g, sk.b).normalized())
		if ratio > 0.995 and cc.v > sk.v * 0.55:
			s = minf(s, 0.12)
		elif cc.v < 0.17 and cc.s < 0.45:
			s = maxf(s, 0.85)
		vol.sharp[i] = s


## The 15 experimental part meshes of a hunter look ({part: ArrayMesh}),
## built in parallel on the WorkerThreadPool.
static func hunter_parts(look: Dictionary, material: Material) -> Dictionary:
	var sculpt := HumanoidSculpt.new(look)
	var skin := int((look["face"] as Dictionary).get("skin", 0xc89a80))
	var jobs := []
	for part in HumanoidSculpt.PARTS:
		var g := sculpt.build_grid(part)
		EliSculpt._shade(g)
		var vol := VoxelVolume.from_eli(g, HumanoidSculpt.VS)
		hunter_sharpness(vol, part, skin)
		jobs.append({"part": part, "vol": vol, "arr": []})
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
	return out


static func _part_job(i: int, jobs: Array) -> void:
	var j: Dictionary = jobs[i]
	j["arr"] = SelectiveMesher.build(j["vol"], 8, 0.55)
