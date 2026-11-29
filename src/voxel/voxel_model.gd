class_name VoxelModel
extends RefCounted
## M001: small helpers for building voxel props in code on top of Crusoe's
## VoxelGrid / greedy VoxelMesher. Colours are Color or 0xRRGGBB ints.
## Material ids (shader UV.x): 1 rigid, 2 leaf, 3 soft, 4 glossy, 5 emissive
## (glows by the instance uniform `emit`), 6 glass-like (glossy, darker).

const RIGID := 1
const LEAF := 2
const SOFT := 3
const GLOSSY := 4
const EMISSIVE := 5

static var _materials := {}


## Shared material for voxel models (`variant`: "" normal, "plant" sway).
static func material(variant := "") -> ShaderMaterial:
	if _materials.has(variant):
		return _materials[variant]
	var m := ShaderMaterial.new()
	m.shader = load("res://src/voxel/shaders/voxel_model.gdshader")
	match variant:
		"plant":
			m.set_shader_parameter("bend", 0.012)
			m.set_shader_parameter("flutter", 0.006)
			m.set_shader_parameter("see_through", 1.0)
		"grass":
			m.set_shader_parameter("bend", 0.25)
			m.set_shader_parameter("jitter", 0.12)
	_materials[variant] = m
	return m


static func c(v: Variant) -> Color:
	if v is Color:
		return v
	return Color.hex((int(v) << 8) | 0xff)


## Box in voxel coordinates (inclusive) with a per-voxel colour jitter.
static func box(g: VoxelGrid, from: Vector3i, to: Vector3i, m: int, col: Variant, jit := 0.0, seed := 0) -> void:
	var base := c(col)
	for y in range(from.y, to.y + 1):
		for z in range(from.z, to.z + 1):
			for x in range(from.x, to.x + 1):
				var cc := base
				if jit > 0.0:
					var h := VoxelMesher.hash3(x + seed * 31, y, z) - 0.5
					cc = Color(base.r * (1.0 + h * jit), base.g * (1.0 + h * jit), base.b * (1.0 + h * jit))
				g.set_v(x, y, z, m, cc)


## Mesh of a grid with the pivot at `pivot` (metres, grid space).
static func mesh(g: VoxelGrid, pivot := Vector3.ZERO, variant := "") -> ArrayMesh:
	return VoxelMesher.build_mesh(g, material(variant), pivot)


static func instance(m: Mesh, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
