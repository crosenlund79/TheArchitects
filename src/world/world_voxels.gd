class_name WorldVoxels
extends RefCounted
## M001: the map's static voxel structure (house, shed, porch, fences ...)
## at 0.1 m voxels, plus invisible occupancy for props, trees and vehicles.
##
## One dense byte per voxel (material id, see BLOCKS) and one colour int.
## Rendering: chunks of CHUNK^3 voxels are greedy-meshed (Crusoe's
## VoxelMesher) on the WorkerThreadPool in three layers: main, roof (can be
## hidden for an interior view while still casting shadows) and glass.
## Gameplay: blocks_move / blocks_sight per material; segment_clear() walks
## the voxels along a line (Amanatides-Woo) for line of sight and movement
## edges. Nothing here runs per frame.

const VS := 0.1
const CHUNK := 64                ## visual pass: 32 -> 64, ~4x fewer chunk meshes / draw calls

enum Layer { MAIN, ROOF, GLASS, HIDDEN }

## id -> [layer, shader kind, blocks movement, blocks sight]
## shader kind: 1 rigid, 4 glossy, 5 emissive (see voxel_model.gdshader).
const AIR := 0
const FOUNDATION := 1
const FLOOR := 2
const WALL := 3          ## exterior siding / masonry
const WALL_IN := 4       ## interior plaster
const TRIM := 5          ## frames, posts, skirting
const ROOF := 6
const GLASS := 7
const DECK := 8          ## porch deck, steps (walkable)
const FENCE := 9         ## low obstacle (blocks movement, not sight)
const STONE := 10        ## chimney, rocks
const METAL := 11        ## sheet metal shed
const ROOF_TRIM := 12
const DEBRIS := 13       ## glass shards, litter on floors (no blocking)
const FLOOR_TILE := 14   ## lino / ceramic floor (walkable)
const FLOOR_CONC := 15   ## bare concrete floor (walkable)
const SOIL := 16         ## garden beds (walkable)
## M002 (the station)
const BRICK := 17        ## exterior brick masonry
const BRICK_ROOF := 18   ## parapets, the hose tower above the roof (roof layer)
const BARS := 19         ## cell bars, cages (block movement, not sight)
const ROOF_TAR := 23     ## flat-roof felt (roof layer; 20-22 are hidden occupancy ids)

## Shader material classes (UV.x of the world mesh; see voxel_world.gdshader)
enum Mat { PAINT = 1, WOOD = 2, TILE = 3, METAL = 4, CONCRETE = 6, ROOFING = 7, SHARDS = 8, SOIL_MAT = 9, BRICK_MAT = 10 }
const PROP_LOW := 20     ## hidden: furniture below eye height
const PROP_TALL := 21    ## hidden: wardrobes, trunks, vehicles' cabins
const DOOR := 22         ## hidden: a closed door leaf

static var LAYER := PackedByteArray()
static var KIND := PackedByteArray()
static var MOVE := PackedByteArray()
static var SIGHT := PackedByteArray()
static var _tables_ready := false

var nx: int
var ny: int
var nz: int
var mat := PackedByteArray()
var col := PackedInt32Array()
var cx: int
var cy: int
var cz: int
var chunk_solid := PackedInt32Array()      ## visible voxels per chunk (for skipping)


static func _tables() -> void:
	if _tables_ready:
		return
	_tables_ready = true
	for a in [LAYER, KIND, MOVE, SIGHT]:
		a.resize(256)
	var def := {
		FOUNDATION: [Layer.MAIN, Mat.CONCRETE, 1, 1], FLOOR: [Layer.MAIN, Mat.WOOD, 0, 0], WALL: [Layer.MAIN, Mat.PAINT, 1, 1],
		WALL_IN: [Layer.MAIN, Mat.PAINT, 1, 1], TRIM: [Layer.MAIN, Mat.PAINT, 1, 1], ROOF: [Layer.ROOF, Mat.ROOFING, 1, 1],
		GLASS: [Layer.GLASS, 4, 1, 0], DECK: [Layer.MAIN, Mat.WOOD, 0, 0], FENCE: [Layer.MAIN, Mat.WOOD, 1, 0],
		STONE: [Layer.MAIN, Mat.CONCRETE, 1, 1], METAL: [Layer.MAIN, Mat.METAL, 1, 1], ROOF_TRIM: [Layer.ROOF, Mat.PAINT, 1, 1],
		DEBRIS: [Layer.MAIN, Mat.SHARDS, 0, 0], FLOOR_TILE: [Layer.MAIN, Mat.TILE, 0, 0],
		FLOOR_CONC: [Layer.MAIN, Mat.CONCRETE, 0, 0], SOIL: [Layer.MAIN, Mat.SOIL_MAT, 0, 0],
		BRICK: [Layer.MAIN, Mat.BRICK_MAT, 1, 1], BRICK_ROOF: [Layer.ROOF, Mat.BRICK_MAT, 1, 1],
		BARS: [Layer.MAIN, Mat.METAL, 1, 0], ROOF_TAR: [Layer.ROOF, Mat.ROOFING, 1, 1],
		PROP_LOW: [Layer.HIDDEN, 0, 1, 0], PROP_TALL: [Layer.HIDDEN, 0, 1, 1], DOOR: [Layer.HIDDEN, 0, 1, 1],
	}
	for id in def:
		var d: Array = def[id]
		LAYER[id] = d[0]
		KIND[id] = d[1]
		MOVE[id] = d[2]
		SIGHT[id] = d[3]


func _init(size_m: Vector3) -> void:
	_tables()
	nx = int(ceil(size_m.x / VS))
	ny = int(ceil(size_m.y / VS))
	nz = int(ceil(size_m.z / VS))
	mat.resize(nx * ny * nz)
	col.resize(nx * ny * nz)
	cx = (nx + CHUNK - 1) / CHUNK
	cy = (ny + CHUNK - 1) / CHUNK
	cz = (nz + CHUNK - 1) / CHUNK
	chunk_solid.resize(cx * cy * cz)


func idx(x: int, y: int, z: int) -> int:
	return (y * nz + z) * nx + x


func inside(x: int, y: int, z: int) -> bool:
	return x >= 0 and y >= 0 and z >= 0 and x < nx and y < ny and z < nz


func get_m(x: int, y: int, z: int) -> int:
	if not inside(x, y, z):
		return AIR
	return mat[idx(x, y, z)]


func _chunk_of(x: int, y: int, z: int) -> int:
	return ((y / CHUNK) * cz + z / CHUNK) * cx + x / CHUNK


func set_v(x: int, y: int, z: int, m: int, c: int) -> void:
	if not inside(x, y, z):
		return
	var i := idx(x, y, z)
	var was := mat[i]
	var vis_was := was != 0 and LAYER[was] != Layer.HIDDEN
	var vis_now := m != 0 and LAYER[m] != Layer.HIDDEN
	if vis_was != vis_now:
		chunk_solid[_chunk_of(x, y, z)] += 1 if vis_now else -1
	mat[i] = m
	col[i] = c


## Fill voxels [from, to] inclusive.
func box(from: Vector3i, to: Vector3i, m: int, c: int, jit := 0.0, seed := 0) -> void:
	for y in range(maxi(from.y, 0), mini(to.y, ny - 1) + 1):
		for z in range(maxi(from.z, 0), mini(to.z, nz - 1) + 1):
			for x in range(maxi(from.x, 0), mini(to.x, nx - 1) + 1):
				var cc := c
				if jit > 0.0:
					cc = VoxelArt.jitter(c, x + seed * 97, y, z, jit)
				set_v(x, y, z, m, cc)


## Voxel index of a world position (metres).
static func vox(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / VS + 1e-4), floori(p.y / VS + 1e-4), floori(p.z / VS + 1e-4))


## Fill the voxels whose centres lie in the box [a, b) (metres).
func box_m(a: Vector3, b: Vector3, m: int, c: int, jit := 0.0, seed := 0) -> void:
	var lo := Vector3i(roundi(a.x / VS), roundi(a.y / VS), roundi(a.z / VS))
	var hi := Vector3i(roundi(b.x / VS), roundi(b.y / VS), roundi(b.z / VS)) - Vector3i.ONE
	box(lo, hi, m, c, jit, seed)


## Hidden occupancy for a prop / tree / vehicle: only fills air voxels.
func stamp(a: Vector3, b: Vector3, m: int) -> void:
	var lo := Vector3i(roundi(a.x / VS), roundi(a.y / VS), roundi(a.z / VS))
	var hi := Vector3i(roundi(b.x / VS), roundi(b.y / VS), roundi(b.z / VS)) - Vector3i.ONE
	for y in range(maxi(lo.y, 0), mini(hi.y, ny - 1) + 1):
		for z in range(maxi(lo.z, 0), mini(hi.z, nz - 1) + 1):
			for x in range(maxi(lo.x, 0), mini(hi.x, nx - 1) + 1):
				var i := idx(x, y, z)
				if mat[i] == AIR or LAYER[mat[i]] == Layer.HIDDEN:
					mat[i] = m


## Clears hidden voxels of material m in the box (an opened door).
func unstamp(a: Vector3, b: Vector3, m: int) -> void:
	var lo := Vector3i(roundi(a.x / VS), roundi(a.y / VS), roundi(a.z / VS))
	var hi := Vector3i(roundi(b.x / VS), roundi(b.y / VS), roundi(b.z / VS)) - Vector3i.ONE
	for y in range(maxi(lo.y, 0), mini(hi.y, ny - 1) + 1):
		for z in range(maxi(lo.z, 0), mini(hi.z, nz - 1) + 1):
			for x in range(maxi(lo.x, 0), mini(hi.x, nx - 1) + 1):
				var i := idx(x, y, z)
				if mat[i] == m:
					mat[i] = AIR


# --- gameplay queries -------------------------------------------------------------------

func blocks_sight_at(p: Vector3) -> bool:
	var v := vox(p)
	return SIGHT[get_m(v.x, v.y, v.z)] == 1


func blocks_move_at(p: Vector3) -> bool:
	var v := vox(p)
	return MOVE[get_m(v.x, v.y, v.z)] == 1


## True if no voxel whose `table` entry is 1 lies on the segment a -> b
## (voxel traversal). `skip_ends` ignores the first and last voxel.
func segment_clear(a: Vector3, b: Vector3, table: PackedByteArray) -> bool:
	var d := b - a
	var len := d.length()
	if len < 1e-5:
		return true
	var dir := d / len
	var c := vox(a)
	var end := vox(b)
	var step := Vector3i(signi(int(signf(dir.x))), signi(int(signf(dir.y))), signi(int(signf(dir.z))))
	var t_max := Vector3.ZERO
	var t_delta := Vector3.ZERO
	for ax in 3:
		if step[ax] != 0:
			var boundary: float = (c[ax] + (1 if step[ax] > 0 else 0)) * VS
			t_max[ax] = (boundary - a[ax]) / dir[ax]
			t_delta[ax] = VS / absf(dir[ax])
		else:
			t_max[ax] = INF
			t_delta[ax] = INF
	var guard := 0
	while guard < 4000:
		guard += 1
		if inside(c.x, c.y, c.z) and table[mat[idx(c.x, c.y, c.z)]] == 1:
			return false
		if c == end:
			return true
		if t_max.x < t_max.y and t_max.x < t_max.z:
			if t_max.x > len:
				return true
			c.x += step.x
			t_max.x += t_delta.x
		elif t_max.y < t_max.z:
			if t_max.y > len:
				return true
			c.y += step.y
			t_max.y += t_delta.y
		else:
			if t_max.z > len:
				return true
			c.z += step.z
			t_max.z += t_delta.z
	return true


func sight_clear(a: Vector3, b: Vector3) -> bool:
	return segment_clear(a, b, SIGHT)


func move_clear(a: Vector3, b: Vector3) -> bool:
	return segment_clear(a, b, MOVE)


## Height of the walkable surface under (x, z): the top of the highest
## walkable voxel (floor, deck) below `max_y`, or 0 (the ground).
func floor_height(x: float, z: float, max_y := 1.2) -> float:
	var vx := floori(x / VS)
	var vz := floori(z / VS)
	if vx < 0 or vz < 0 or vx >= nx or vz >= nz:
		return 0.0
	for y in range(mini(int(max_y / VS), ny - 1), -1, -1):
		var m := mat[idx(vx, y, vz)]
		if m == FLOOR or m == DECK or m == FOUNDATION or m == FLOOR_TILE or m == FLOOR_CONC or m == SOIL:
			return (y + 1) * VS
	return 0.0


# --- meshing ------------------------------------------------------------------------------

## Builds the chunk meshes as MeshInstance3D children of `parent`. Returns
## {"main": [nodes], "roof": [nodes], "glass": [nodes], "tris": int}.
func build_meshes(parent: Node3D, main_mat: Material, roof_mat: Material, glass_mat: Material) -> Dictionary:
	var jobs := []
	for ci in chunk_solid.size():
		if chunk_solid[ci] > 0:
			for layer in [Layer.MAIN, Layer.ROOF, Layer.GLASS]:
				jobs.append({"ci": ci, "layer": layer, "arrays": []})
	var task := WorkerThreadPool.add_group_task(_mesh_job.bind(jobs), jobs.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var out := {"main": [], "roof": [], "glass": [], "tris": 0}
	var mats := {Layer.MAIN: main_mat, Layer.ROOF: roof_mat, Layer.GLASS: glass_mat}
	var names := {Layer.MAIN: "main", Layer.ROOF: "roof", Layer.GLASS: "glass"}
	for j in jobs:
		var arrays: Array = j["arrays"]
		if arrays.is_empty():
			continue
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, mats[j["layer"]])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.name = "%s_%d" % [names[j["layer"]], j["ci"]]
		if j["layer"] == Layer.GLASS:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		(out[names[j["layer"]]] as Array).append(mi)
		out["tris"] = int(out["tris"]) + (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return out


func _mesh_job(i: int, jobs: Array) -> void:
	var j: Dictionary = jobs[i]
	var ci: int = j["ci"]
	var layer: int = j["layer"]
	var bx := ci % cx
	var bz := (ci / cx) % cz
	var by := ci / (cx * cz)
	var x0 := bx * CHUNK
	var y0 := by * CHUNK
	var z0 := bz * CHUNK
	var sx := mini(CHUNK, nx - x0)
	var sy := mini(CHUNK, ny - y0)
	var sz := mini(CHUNK, nz - z0)
	# Crusoe's grid: interior + a one-voxel border copied from the neighbours
	var g := VoxelGrid.new(Vector3i(sx, sy, sz), VS, Vector3(x0, y0, z0) * VS)
	var any := false
	var gm := g.mat
	var gc := g.col
	for y in range(-1, sy + 1):
		var wy := y0 + y
		if wy < 0 or wy >= ny:
			continue
		for z in range(-1, sz + 1):
			var wz := z0 + z
			if wz < 0 or wz >= nz:
				continue
			var row := (wy * nz + wz) * nx
			var grow := ((y + 1) * g.sz + z + 1) * g.sx + 1
			for x in range(-1, sx + 1):
				var wx := x0 + x
				if wx < 0 or wx >= nx:
					continue
				var m := mat[row + wx]
				if m == 0:
					continue
				var l := LAYER[m]
				if l == Layer.HIDDEN:
					continue
				# opaque layers occlude each other (roof hides wall tops);
				# glass is meshed on its own and only against air
				var put := 0
				if layer == Layer.GLASS:
					put = KIND[m] if l == Layer.GLASS else 15
				elif l != Layer.GLASS:
					put = KIND[m] if l == layer else 15
				if put == 0:
					continue
				var gi := grow + x
				gm[gi] = put
				gc[gi] = col[row + wx]
				if put != 15 and x >= 0 and y >= 0 and z >= 0 and x < sx and y < sy and z < sz:
					any = true
	if not any:
		return
	# 15 = occluder from another layer: keep it in the grid for culling / AO,
	# but never mesh its own faces
	j["arrays"] = VoxelMesher.build_arrays_masked(g, 15)
