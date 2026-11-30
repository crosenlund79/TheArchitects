class_name PropKit
extends RefCounted
## M001: builds a voxel prop from boxes given in metres (local space: the
## origin on the floor at the footprint centre, -Z = the prop's front).
## Boxes are applied in order; kind 0 carves. Voxel size VS (5 cm), meshed
## with Crusoe's greedy mesher. Usage:
##   var k := PropKit.new()
##   k.add(Vector3(-0.4, 0, -0.3), Vector3(0.4, 0.75, 0.3), VoxelModel.RIGID, 0x5a4030)
##   var mesh := k.mesh()

const VS := 0.05

var boxes := []           ## [a, b, kind, colour int, jitter, stripe]
var lo := Vector3(INF, INF, INF)
var hi := Vector3(-INF, -INF, -INF)


func add(a: Vector3, b: Vector3, kind: int, col: int, jit := 0.06, stripe := 0) -> PropKit:
	var mn := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var mx := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	boxes.append([mn, mx, kind, col, jit, stripe])
	if kind != 0:
		lo = Vector3(minf(lo.x, mn.x), minf(lo.y, mn.y), minf(lo.z, mn.z))
		hi = Vector3(maxf(hi.x, mx.x), maxf(hi.y, mx.y), maxf(hi.z, mx.z))
	return self


## A box by centre and size.
func cbox(centre: Vector3, size: Vector3, kind: int, col: int, jit := 0.06, stripe := 0) -> PropKit:
	return add(centre - size * 0.5, centre + size * 0.5, kind, col, jit, stripe)


func carve(a: Vector3, b: Vector3) -> PropKit:
	return add(a, b, 0, 0)


func size() -> Vector3:
	return hi - lo


func mesh(variant := "") -> ArrayMesh:
	return VoxelModel.mesh(grid(), Vector3.ZERO, variant)


## The voxel grid the boxes make (also used by the smoothing experiment).
func grid() -> VoxelGrid:
	var o := (lo / VS).floor() * VS
	var n := Vector3i(((hi - o) / VS).ceil()) + Vector3i.ONE
	var g := VoxelGrid.new(n, VS, o)
	for bx in boxes:
		var a: Vector3 = bx[0]
		var b: Vector3 = bx[1]
		var i0 := Vector3i(((a - o) / VS + Vector3(0.001, 0.001, 0.001)).round())
		var i1 := Vector3i(((b - o) / VS - Vector3(0.001, 0.001, 0.001)).round()) - Vector3i.ONE
		var kind: int = bx[2]
		var base := VoxelModel.c(int(bx[3]))
		var jit: float = bx[4]
		var stripe: int = bx[5]
		for y in range(i0.y, i1.y + 1):
			for z in range(i0.z, i1.z + 1):
				for x in range(i0.x, i1.x + 1):
					if kind == 0:
						g.set_v(x, y, z, 0, Color.BLACK)
						continue
					var cc := base
					if stripe > 0 and ((x + y + z) / stripe) % 2 == 1:
						cc = cc.darkened(0.12)
					# M003: per-voxel colour noise only on soft / leaf voxels (the
					# shaders add the grain; on hard parts it would stop the greedy
					# mesher from merging faces)
					if jit > 0.0 and (kind == VoxelModel.SOFT or kind == VoxelModel.LEAF):
						var h := VoxelMesher.hash3(x, y, z) - 0.5
						cc = Color(cc.r * (1.0 + h * jit), cc.g * (1.0 + h * jit), cc.b * (1.0 + h * jit))
					g.set_v(x, y, z, kind, cc)
	return g
