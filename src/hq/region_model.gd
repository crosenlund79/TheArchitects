class_name RegionModel
extends Node3D
## M003: the physical model of the region on the Command Center's table, a
## plaster-and-paint terrain model built from the real regional map data
## (TownTerrain): 1:1000 across (3.0 x 2.4 m), heights exaggerated 2.5x,
## stepped columns painted in muted colours, unpainted white blocks for the
## buildings (an architect's model), lichen tufts for the woods, glass-head
## map pins at the places that matter. It is the way into the regional map:
## the HQ scene highlights it under the mouse and opens the map on a click.
## Origin: the table top's centre; north (map -Z) faces the evidence board.

const T := preload("res://src/town/town_terrain.gd")
const SIZE := Vector2(3.0, 2.4)
const STRIDE := 8                  ## terrain cells per model column (40 m)
const SCALE := 0.001
const VEXAG := 2.5
const BASE := 0.025

const PINS := [["farm", Color(0.62, 0.16, 0.12), 0.07], ["station", Color(0.54, 0.61, 0.53), 0.06],
	["lake", Color(0.85, 0.84, 0.8), 0.045], ["tower", Color(0.85, 0.84, 0.8), 0.045], ["mill", Color(0.85, 0.84, 0.8), 0.04],
	["quarry", Color(0.85, 0.84, 0.8), 0.04], ["holloway", Color(0.78, 0.66, 0.2), 0.045]]

static var _mesh: ArrayMesh
var _mat: StandardMaterial3D
var highlighted := false


## Thread-safe: the model's mesh (built once, cached).
static func build_mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var t := TownTerrain.shared()
	var nx := T.W / STRIDE
	var nz := T.H / STRIDE
	var cw := SIZE.x / nx
	var cd := SIZE.y / nz
	var hs := PackedFloat32Array()
	var cols := PackedColorArray()
	hs.resize(nx * nz)
	cols.resize(nx * nz)
	var noise := FastNoiseLite.new()
	noise.seed = 11
	for j in nz:
		for i in nx:
			var c := Vector2i(i * STRIDE + STRIDE / 2, j * STRIDE + STRIDE / 2)
			var idx := c.y * T.W + c.x
			var h := t.height[idx] * T.STEP
			var col := TownMesher.top_color(t, c.x, c.y, noise)
			if t.water[idx] > 0:
				h = t.water[idx] * T.STEP - 0.6
				col = Color(0.3, 0.38, 0.4) if t.waterkind[idx] == 2 else Color(0.34, 0.42, 0.42)
			else:
				# roads that cross this block show as a painted line
				var road := 0
				for dz in range(0, STRIDE, 2):
					for dx in range(0, STRIDE, 2):
						road = maxi(road, t.road[(j * STRIDE + dz) * T.W + i * STRIDE + dx])
				if road == T.R_MAIN or road == T.R_STREET:
					col = col.lerp(Color(0.32, 0.32, 0.31), 0.55)
				elif road == T.R_RAIL:
					col = col.lerp(Color(0.25, 0.22, 0.2), 0.5)
			# painted plaster: a little lighter and flatter than the real land
			col = Color(col.r * 0.82, col.g * 0.82, col.b * 0.82).lerp(Color(0.42, 0.4, 0.35), 0.08)
			hs[j * nx + i] = BASE + snappedf(maxf(h - 3.0, 0.0) * SCALE * VEXAG, 0.003)
			cols[j * nx + i] = col
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ox := -SIZE.x * 0.5
	var oz := -SIZE.y * 0.5
	for j in nz:
		for i in nx:
			var h := hs[j * nx + i]
			var col := cols[j * nx + i]
			var x0 := ox + i * cw
			var z0 := oz + j * cd
			_box(st, Vector3(x0, 0.0, z0), Vector3(x0 + cw, h, z0 + cd), col, true,
				[hs[j * nx + i - 1] if i > 0 else 0.0, hs[j * nx + i + 1] if i < nx - 1 else 0.0,
				hs[(j - 1) * nx + i] if j > 0 else 0.0, hs[(j + 1) * nx + i] if j < nz - 1 else 0.0])
			# lichen tufts on the woods
			var cc := Vector2i(i * STRIDE + STRIDE / 2, j * STRIDE + STRIDE / 2)
			if t.cover[cc.y * T.W + cc.x] == T.C_FOREST:
				var r := 0.42 + 0.2 * VoxelMesher.hash3(i, j, 3)
				var th := 0.012 + 0.012 * VoxelMesher.hash3(i, j, 5)
				var tc := Color(0.26, 0.32, 0.22).lerp(Color(0.4, 0.34, 0.2), VoxelMesher.hash3(i, j, 7) * 0.5)
				var cx := x0 + cw * 0.5
				var cz := z0 + cd * 0.5
				_box(st, Vector3(cx - cw * r, h, cz - cd * r), Vector3(cx + cw * r, h + th, cz + cd * r), tc, false, [])
	# the buildings: unpainted white blocks (a little oversized to read)
	var foot := {"town_hall": Vector2(32, 20), "church": Vector2(12, 26), "school": Vector2(62, 18), "hospital": Vector2(52, 16),
		"factory": Vector2(40, 26), "warehouse": Vector2(20, 30), "grain_elevator": Vector2(10, 10), "station_hq": Vector2(36, 19),
		"barn": Vector2(12, 20), "depot": Vector2(22, 8), "radio_tower": Vector2(4, 4), "water_tower": Vector2(8, 8), "silo": Vector2(5, 5)}
	var tall := {"town_hall": 14.0, "church": 20.0, "school": 7.0, "hospital": 10.0, "factory": 9.0, "grain_elevator": 32.0,
		"radio_tower": 110.0, "water_tower": 22.0, "silo": 14.0, "station_hq": 11.0, "barn": 9.0}
	for b in t.buildings:
		var proto: String = b[0]
		if proto in ["car", "grave", "pylon", "lamp", "pickup"]:
			continue
		var f: Vector2 = foot.get(proto, Vector2(9, 9))
		var hgt: float = tall.get(proto, 6.0)
		var p: Vector3 = b[1]
		var gi := T.cell_of(Vector2(p.x, p.z))
		var gj := Vector2i(clampi(gi.x / STRIDE, 0, nx - 1), clampi(gi.y / STRIDE, 0, nz - 1))
		var base_h := hs[gj.y * nx + gj.x]
		var c := Vector3(ox + p.x / (T.W * T.CELL) * SIZE.x, base_h, oz + p.z / (T.H * T.CELL) * SIZE.y)
		var fx := maxf(f.x * SCALE * 1.6, 0.007)
		var fz := maxf(f.y * SCALE * 1.6, 0.007)
		if absf(sin(float(b[2]))) > 0.7:
			var sw := fx
			fx = fz
			fz = sw
		var col := Color(0.78, 0.77, 0.72)
		if proto == "station_hq":
			col = Color(0.55, 0.36, 0.3)
		elif proto == "farm_m001":
			col = Color(0.4, 0.4, 0.38)
		_box(st, c - Vector3(fx * 0.5, 0, fz * 0.5), c + Vector3(fx * 0.5, minf(hgt * SCALE * VEXAG, 0.12), fz * 0.5), col, false, [])
	# the model's plinth: a dark wooden edge
	var e := 0.04
	var wood := Color(0.24, 0.17, 0.12)
	_box(st, Vector3(ox - e, 0, oz - e), Vector3(-ox + e, 0.035, oz), wood, false, [])
	_box(st, Vector3(ox - e, 0, -oz), Vector3(-ox + e, 0.035, -oz + e), wood, false, [])
	_box(st, Vector3(ox - e, 0, oz), Vector3(ox, 0.035, -oz), wood, false, [])
	_box(st, Vector3(-ox, 0, oz), Vector3(-ox + e, 0.035, -oz), wood, false, [])
	st.generate_normals()
	_mesh = st.commit()
	return _mesh


## A box from lo to hi; side faces only where the neighbour is lower (nb:
## -x, +x, -z, +z heights; empty = all sides).
static func _box(st: SurfaceTool, lo: Vector3, hi: Vector3, col: Color, column: bool, nb: Array) -> void:
	var side := col.darkened(0.18)
	st.set_color(col)
	_quad(st, Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, hi.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z))
	st.set_color(side)
	var faces := [
		[Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z)],
		[Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z)],
		[Vector3(hi.x, lo.y, lo.z), Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z)],
		[Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)],
	]
	for k in 4:
		var f: Array = faces[k]
		if column and not nb.is_empty():
			var nh: float = nb[k]
			if nh >= hi.y:
				continue
			for q in 4:
				var v: Vector3 = f[q]
				if v.y <= lo.y + 0.0001:
					f[q] = Vector3(v.x, nh, v.z)
		_quad(st, f[0], f[1], f[2], f[3])


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# Godot's front faces wind clockwise seen from outside
	for v: Vector3 in [a, c, b, a, d, c]:
		st.add_vertex(v)


func _ready() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = build_mesh()
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.95
	_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_mat.emission_enabled = true
	_mat.emission = Color(0, 0, 0)
	mi.material_override = _mat
	add_child(mi)
	# glass-head map pins
	var t := TownTerrain.shared()
	for pin in PINS:
		for p in t.places:
			if p[0] != pin[0]:
				continue
			var w: Vector3 = p[1]
			var pos := Vector3(-SIZE.x * 0.5 + w.x / (T.W * T.CELL) * SIZE.x, 0.0, -SIZE.y * 0.5 + w.z / (T.H * T.CELL) * SIZE.y)
			pos.y = BASE + maxf(w.y - 3.0, 0.0) * SCALE * VEXAG
			var needle := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.002
			cyl.bottom_radius = 0.002
			cyl.height = float(pin[2])
			cyl.radial_segments = 6
			needle.mesh = cyl
			needle.position = pos + Vector3(0, float(pin[2]) * 0.5, 0)
			var nm := StandardMaterial3D.new()
			nm.albedo_color = Color(0.7, 0.7, 0.68)
			nm.metallic = 0.8
			nm.roughness = 0.3
			needle.material_override = nm
			add_child(needle)
			var head := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.011
			sp.height = 0.022
			sp.radial_segments = 10
			sp.rings = 6
			head.mesh = sp
			head.position = pos + Vector3(0, float(pin[2]), 0)
			var hm := StandardMaterial3D.new()
			hm.albedo_color = pin[1]
			hm.roughness = 0.2
			hm.emission_enabled = pin[0] == "farm"
			hm.emission = Color(0.5, 0.08, 0.05) * 0.6
			head.material_override = hm
			add_child(head)


## The mouse is over the model: a faint sage glow on the plaster.
func set_highlight(v: bool) -> void:
	if v == highlighted:
		return
	highlighted = v
	_mat.emission = Color(UiStyle.SAGE) * (0.08 if v else 0.0)
