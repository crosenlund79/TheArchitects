class_name VoxelVolume
extends RefCounted
## Smoothing experiment: one neutral voxel format for every test asset.
## n: size in voxels (the outermost layer is always empty), vs: voxel size,
## origin: the centre of voxel (0, 0, 0), col: 0xRRGGBB per voxel, -1 = empty.
## Converters from the three voxel sources in the project: SWQ character
## grids (EliSculpt / HumanoidSculpt), Crusoe VoxelGrid (props, creature) and
## the WorldVoxels map store.

var n := Vector3i.ZERO
var vs := 0.1
var origin := Vector3.ZERO
var col := PackedInt32Array()
## Variant E: per-voxel sharpness (0 smooth .. 1 keep sharp); empty = 0.5.
var sharp := PackedFloat32Array()
## Shader material kind per voxel (VoxelModel ids: 1 rigid, 2 leaf, 3 soft,
## 4 glossy, 5 emissive); empty = 1 everywhere.
var kind := PackedByteArray()


func idx(x: int, y: int, z: int) -> int:
	return (y * n.z + z) * n.x + x


func solid_count() -> int:
	var c := 0
	for v in col:
		if v >= 0:
			c += 1
	return c


## From an EliSculpt / HumanoidSculpt part grid ({"n", "i0", "col"}).
static func from_eli(g: Dictionary, voxel_size: float) -> VoxelVolume:
	var v := VoxelVolume.new()
	v.n = g["n"]
	v.vs = voxel_size
	v.origin = Vector3(g["i0"]) * voxel_size
	v.col = (g["col"] as PackedInt32Array).duplicate()
	return v


## From Crusoe's VoxelGrid (border included; cell min corner at origin).
## `sharp_by_kind`: model material id (VoxelModel kinds) -> sharpness.
static func from_crusoe(g: VoxelGrid, sharp_by_kind := {}) -> VoxelVolume:
	var v := VoxelVolume.new()
	v.n = Vector3i(g.sx, g.sy, g.sz)
	v.vs = g.vs
	v.origin = g.origin + Vector3.ONE * g.vs * 0.5
	v.col.resize(g.mat.size())
	v.kind = g.mat.duplicate()
	if not sharp_by_kind.is_empty():
		v.sharp.resize(g.mat.size())
	for i in g.mat.size():
		v.col[i] = g.col[i] if g.mat[i] != 0 else -1
		if not sharp_by_kind.is_empty():
			v.sharp[i] = float(sharp_by_kind.get(int(g.mat[i]), 0.5))
	return v


## Same sharpness everywhere.
func fill_sharp(s: float) -> void:
	sharp.resize(col.size())
	sharp.fill(s)


## A box region of the map's WorldVoxels (visible materials only), with an
## empty border added.
static func from_world(w: WorldVoxels, lo_m: Vector3, hi_m: Vector3, sharp_by_mat := {}) -> VoxelVolume:
	var lo := WorldVoxels.vox(lo_m)
	var hi := WorldVoxels.vox(hi_m)
	var v := VoxelVolume.new()
	v.vs = WorldVoxels.VS
	v.n = hi - lo + Vector3i(3, 3, 3)
	v.origin = (Vector3(lo) - Vector3.ONE + Vector3(0.5, 0.5, 0.5)) * WorldVoxels.VS
	v.col.resize(v.n.x * v.n.y * v.n.z)
	v.col.fill(-1)
	v.sharp.resize(v.col.size())
	v.sharp.fill(0.5)
	for y in range(lo.y, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var m := w.get_m(x, y, z)
				if m == 0 or WorldVoxels.LAYER[m] == WorldVoxels.Layer.HIDDEN or WorldVoxels.LAYER[m] == WorldVoxels.Layer.GLASS:
					continue
				var vi := v.idx(x - lo.x + 1, y - lo.y + 1, z - lo.z + 1)
				v.col[vi] = w.col[w.idx(x, y, z)]
				v.sharp[vi] = float(sharp_by_mat.get(m, 0.5))
	return v
