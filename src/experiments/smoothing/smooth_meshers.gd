class_name SmoothMeshers
extends RefCounted
## Smoothing experiment: three ways to turn the same VoxelVolume into a mesh.
##  A  baseline(): one quad per exposed voxel face, flat normals, corner AO
##     (what SWQ's characters use today).
##  C  beveled(): the same cube geometry, plus per-vertex smooth normals from
##     the blurred occupancy, and per-face data for the shader's fake bevel
##     (CUSTOM0 = flat normal + convex-edge mask, UV = position on the face).
##     Same triangle count as A.
##  D  surface_nets(): Naive Surface Nets on the blurred occupancy (iso 0.5):
##     one vertex per surface cell, one quad per crossing edge; normals from
##     the density gradient, colour from the nearest solid voxel, AO from the
##     density just outside the surface.
## All return mesh arrays (or [] when empty). Pure GDScript, no nodes: can
## run on worker threads.

const NRM := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const AO_CURVE := [0.62, 0.8, 0.92, 1.0]
const ISO := 0.5


static func _uv_axes(d: int) -> Array:
	var ax := d / 2
	if ax == 0:
		return [Vector3i(0, 1, 0), Vector3i(0, 0, 1)]
	if ax == 1:
		return [Vector3i(1, 0, 0), Vector3i(0, 0, 1)]
	return [Vector3i(1, 0, 0), Vector3i(0, 1, 0)]


## Occupancy blurred with a separable [1 2 1] kernel (one pass per axis).
static func density(v: VoxelVolume) -> PackedFloat32Array:
	var n := v.n
	var a := PackedFloat32Array()
	a.resize(v.col.size())
	for i in v.col.size():
		a[i] = 1.0 if v.col[i] >= 0 else 0.0
	var strides := [1, n.x, n.x * n.z]
	var sizes := [n.x, n.z, n.y]
	for ax in 3:
		var b := a.duplicate()
		var st: int = strides[ax]
		for y in n.y:
			for z in n.z:
				for x in n.x:
					var c := x if ax == 0 else (z if ax == 1 else y)
					var i := (y * n.z + z) * n.x + x
					var lo := a[i - st] if c > 0 else a[i]
					var hi := a[i + st] if c < int(sizes[ax]) - 1 else a[i]
					b[i] = (lo + 2.0 * a[i] + hi) * 0.25
		a = b
	return a


static func _d(v: VoxelVolume, d: PackedFloat32Array, x: int, y: int, z: int) -> float:
	x = clampi(x, 0, v.n.x - 1)
	y = clampi(y, 0, v.n.y - 1)
	z = clampi(z, 0, v.n.z - 1)
	return d[(y * v.n.z + z) * v.n.x + x]


## Trilinear density at p (voxel-centre coordinates).
static func sample(v: VoxelVolume, d: PackedFloat32Array, p: Vector3) -> float:
	var x0 := floori(p.x)
	var y0 := floori(p.y)
	var z0 := floori(p.z)
	var f := p - Vector3(x0, y0, z0)
	var c00 := lerpf(_d(v, d, x0, y0, z0), _d(v, d, x0 + 1, y0, z0), f.x)
	var c10 := lerpf(_d(v, d, x0, y0 + 1, z0), _d(v, d, x0 + 1, y0 + 1, z0), f.x)
	var c01 := lerpf(_d(v, d, x0, y0, z0 + 1), _d(v, d, x0 + 1, y0, z0 + 1), f.x)
	var c11 := lerpf(_d(v, d, x0, y0 + 1, z0 + 1), _d(v, d, x0 + 1, y0 + 1, z0 + 1), f.x)
	return lerpf(lerpf(c00, c10, f.y), lerpf(c01, c11, f.y), f.z)


## Outward normal (-gradient of the density) at p.
static func grad_normal(v: VoxelVolume, d: PackedFloat32Array, p: Vector3) -> Vector3:
	var e := 0.5
	var g := Vector3(sample(v, d, p + Vector3(e, 0, 0)) - sample(v, d, p - Vector3(e, 0, 0)),
		sample(v, d, p + Vector3(0, e, 0)) - sample(v, d, p - Vector3(0, e, 0)),
		sample(v, d, p + Vector3(0, 0, e)) - sample(v, d, p - Vector3(0, 0, e)))
	if g.length_squared() < 1e-8:
		return Vector3.ZERO
	return -g.normalized()


# --- A and C: one quad per exposed face -----------------------------------------------------

static func baseline(v: VoxelVolume) -> Array:
	return _faces(v, false)


static func beveled(v: VoxelVolume) -> Array:
	return _faces(v, true)


static func _faces(v: VoxelVolume, bevel: bool) -> Array:
	var n := v.n
	var col := v.col
	var sx := n.x
	var sxz := n.x * n.z
	var dens := density(v) if bevel else PackedFloat32Array()
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var cust := PackedFloat32Array()
	var inds := PackedInt32Array()
	var h := v.vs * 0.5
	var nv := 0
	var dirs := []
	for d in 6:
		var a: Vector3i = NRM[d]
		var uv := _uv_axes(d)
		var u: Vector3i = uv[0]
		var w: Vector3i = uv[1]
		var front := Vector3(u).cross(Vector3(w)).dot(Vector3(a)) > 0.0
		dirs.append({"dn": a.x + a.z * sx + a.y * sxz, "du": u.x + u.z * sx + u.y * sxz, "dv": w.x + w.z * sx + w.y * sxz,
			"n": Vector3(a), "u": Vector3(u), "v": Vector3(w),
			"tri": [0, 2, 1, 0, 3, 2] if front else [0, 1, 2, 0, 2, 3]})
	for y in range(1, n.y - 1):
		for z in range(1, n.z - 1):
			for x in range(1, n.x - 1):
				var i := (y * n.z + z) * n.x + x
				var c := col[i]
				if c < 0:
					continue
				var colr := Color.hex((c << 8) | 0xff)
				var vc := Vector3(x, y, z)
				var centre := v.origin + vc * v.vs
				for dd in dirs:
					var ni: int = i + int(dd["dn"])
					if col[ni] >= 0:
						continue
					var u: int = dd["du"]
					var w: int = dd["dv"]
					var s_um := 1 if col[ni - u] >= 0 else 0
					var s_up := 1 if col[ni + u] >= 0 else 0
					var s_vm := 1 if col[ni - w] >= 0 else 0
					var s_vp := 1 if col[ni + w] >= 0 else 0
					var ao := [0 if (s_um and s_vm) else 3 - (s_um + s_vm + (1 if col[ni - u - w] >= 0 else 0)),
						0 if (s_up and s_vm) else 3 - (s_up + s_vm + (1 if col[ni + u - w] >= 0 else 0)),
						0 if (s_up and s_vp) else 3 - (s_up + s_vp + (1 if col[ni + u + w] >= 0 else 0)),
						0 if (s_um and s_vp) else 3 - (s_um + s_vp + (1 if col[ni - u + w] >= 0 else 0))]
					var fn: Vector3 = dd["n"]
					var fu: Vector3 = dd["u"]
					var fv: Vector3 = dd["v"]
					var offs := [-fu - fv, fu - fv, fu + fv, -fu + fv]
					var fuv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
					var mask := 0.0
					if bevel:
						# convex edges: the neighbour across the edge (and the cell in
						# front of it) are empty
						if col[i - u] < 0 and col[ni - u] < 0:
							mask += 1.0
						if col[i + u] < 0 and col[ni + u] < 0:
							mask += 2.0
						if col[i - w] < 0 and col[ni - w] < 0:
							mask += 4.0
						if col[i + w] < 0 and col[ni + w] < 0:
							mask += 8.0
					for k in 4:
						var off: Vector3 = offs[k]
						verts.append(centre + (fn + off) * h)
						var nrm := fn
						if bevel:
							var sn := grad_normal(v, dens, vc + (fn + off) * 0.5)
							if sn != Vector3.ZERO and sn.dot(fn) > 0.0:
								nrm = sn
						norms.append(nrm)
						var cc := colr
						cc.a = AO_CURVE[ao[k]]
						cols.append(cc)
						uvs.append(fuv[k])
						if bevel:
							cust.append_array([fn.x, fn.y, fn.z, mask])
					var tri: Array = dd["tri"]
					if ao[0] + ao[2] >= ao[1] + ao[3]:
						for t in tri:
							inds.append(nv + int(t))
					else:
						# the other diagonal
						var alt := [1, 3, 2, 1, 0, 3] if tri[1] == 2 else [1, 2, 3, 1, 3, 0]
						for t in alt:
							inds.append(nv + int(t))
					nv += 4
	if nv == 0:
		return []
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	if bevel:
		arr[Mesh.ARRAY_CUSTOM0] = cust
	arr[Mesh.ARRAY_INDEX] = inds
	return arr


# --- D: Naive Surface Nets -----------------------------------------------------------------

static func surface_nets(v: VoxelVolume) -> Array:
	var n := v.n
	var dens := density(v)
	var cn := n - Vector3i.ONE                    # cells between voxel centres
	var cell_vert := PackedInt32Array()
	cell_vert.resize(cn.x * cn.y * cn.z)
	cell_vert.fill(-1)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var inds := PackedInt32Array()
	var corner := [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0),
		Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1)]
	var edges := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	var vals := PackedFloat32Array()
	vals.resize(8)
	var nvert := 0
	for y in cn.y:
		for z in cn.z:
			for x in cn.x:
				var inside := 0
				for k in 8:
					var c: Vector3i = corner[k]
					var dv := dens[((y + c.y) * n.z + z + c.z) * n.x + x + c.x]
					vals[k] = dv
					if dv > ISO:
						inside += 1
				if inside == 0 or inside == 8:
					continue
				var sum := Vector3.ZERO
				var cnt := 0
				for e in edges:
					var a: int = e[0]
					var b: int = e[1]
					if (vals[a] > ISO) == (vals[b] > ISO):
						continue
					var t := (ISO - vals[a]) / (vals[b] - vals[a])
					sum += Vector3(corner[a]).lerp(Vector3(corner[b]), t)
					cnt += 1
				var p := Vector3(x, y, z) + sum / float(cnt)
				cell_vert[(y * cn.z + z) * cn.x + x] = nvert
				nvert += 1
				verts.append(v.origin + p * v.vs)
				var nrm := grad_normal(v, dens, p)
				norms.append(nrm)
				# colour: the nearest painted voxel around the cell (SWQ's sculpt
				# leaves hidden interior voxels unpainted: values > 0xffffff)
				var best := -1
				var bd := INF
				for dz in range(-1, 3):
					for dy in range(-1, 3):
						for dx in range(-1, 3):
							var xx := x + dx
							var yy := y + dy
							var zz := z + dz
							if xx < 0 or yy < 0 or zz < 0 or xx >= n.x or yy >= n.y or zz >= n.z:
								continue
							var vi2 := (yy * n.z + zz) * n.x + xx
							var cv := v.col[vi2]
							if cv < 0 or cv > 0xffffff or not _exposed(v, xx, yy, zz):
								continue
							var dd := Vector3(xx, yy, zz).distance_squared_to(p)
							if dd < bd:
								bd = dd
								best = cv
				var cc := Color.hex(((best if best >= 0 else 0x808080) << 8) | 0xff)
				# ambient occlusion: how full the space just outside is
				cc.a = clampf(1.15 - 1.1 * sample(v, dens, p + nrm * 1.4), 0.45, 1.0)
				cols.append(cc)
	# quads: one per voxel-centre edge whose ends differ
	var axes := [Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1)]
	for y in range(1, n.y - 1):
		for z in range(1, n.z - 1):
			for x in range(1, n.x - 1):
				var d0 := dens[(y * n.z + z) * n.x + x] > ISO
				for ax in 3:
					var e: Vector3i = axes[ax]
					var x1 := x + e.x
					var y1 := y + e.y
					var z1 := z + e.z
					if x1 >= n.x or y1 >= n.y or z1 >= n.z:
						continue
					var d1 := dens[(y1 * n.z + z1) * n.x + x1] > ISO
					if d0 == d1:
						continue
					# the four cells around the edge
					var cs: Array
					match ax:
						0: cs = [Vector3i(x, y - 1, z - 1), Vector3i(x, y, z - 1), Vector3i(x, y, z), Vector3i(x, y - 1, z)]
						1: cs = [Vector3i(x - 1, y, z - 1), Vector3i(x, y, z - 1), Vector3i(x, y, z), Vector3i(x - 1, y, z)]
						_: cs = [Vector3i(x - 1, y - 1, z), Vector3i(x, y - 1, z), Vector3i(x, y, z), Vector3i(x - 1, y, z)]
					var q := []
					var ok := true
					for c: Vector3i in cs:
						if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= cn.x or c.y >= cn.y or c.z >= cn.z:
							ok = false
							break
						var vi := cell_vert[(c.y * cn.z + c.z) * cn.x + c.x]
						if vi < 0:
							ok = false
							break
						q.append(vi)
					if not ok:
						continue
					# outward = from the solid end toward the empty end
					var out := Vector3(e) * (1.0 if d0 else -1.0)
					_quad(inds, verts, q, out)
	if inds.is_empty():
		return []
	# vertices where the density gradient vanished (thin features, ridges):
	# use the area-weighted normal of their triangles instead
	var acc := PackedVector3Array()
	acc.resize(verts.size())
	for t in range(0, inds.size(), 3):
		var a := inds[t]
		var b := inds[t + 1]
		var c := inds[t + 2]
		var fn := (verts[c] - verts[a]).cross(verts[b] - verts[a])
		acc[a] += fn
		acc[b] += fn
		acc[c] += fn
	for i in norms.size():
		var an := acc[i].normalized() if acc[i].length_squared() > 1e-14 else Vector3.UP
		if norms[i] == Vector3.ZERO or norms[i].dot(an) < 0.2:
			norms[i] = an
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = inds
	return arr


## True if the voxel has an empty face neighbour (only those are painted).
static func _exposed(v: VoxelVolume, x: int, y: int, z: int) -> bool:
	if x <= 0 or y <= 0 or z <= 0 or x >= v.n.x - 1 or y >= v.n.y - 1 or z >= v.n.z - 1:
		return true
	var i := (y * v.n.z + z) * v.n.x + x
	var sx := v.n.x
	var sxz := v.n.x * v.n.z
	return v.col[i - 1] < 0 or v.col[i + 1] < 0 or v.col[i - sx] < 0 or v.col[i + sx] < 0 \
		or v.col[i - sxz] < 0 or v.col[i + sxz] < 0


## Two triangles for quad q (vertex indices in ring order), front faces
## (clockwise, Godot's convention) toward `out`; split on the shorter diagonal.
static func _quad(inds: PackedInt32Array, verts: PackedVector3Array, q: Array, out: Vector3) -> void:
	var a: int = q[0]
	var b: int = q[1]
	var c: int = q[2]
	var d: int = q[3]
	var tris: Array
	if verts[a].distance_squared_to(verts[c]) <= verts[b].distance_squared_to(verts[d]):
		tris = [[a, b, c], [a, c, d]]
	else:
		tris = [[b, c, d], [b, d, a]]
	for t in tris:
		var p0 := verts[t[0]]
		var p1 := verts[t[1]]
		var p2 := verts[t[2]]
		if (p1 - p0).cross(p2 - p0).dot(out) < 0.0:
			inds.append_array([t[0], t[1], t[2]])
		else:
			inds.append_array([t[0], t[2], t[1]])


## Arrays -> ArrayMesh (CUSTOM0 as RGBA float when present).
static func to_mesh(arr: Array, material: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	if arr.is_empty():
		return m
	var flags := 0
	if arr[Mesh.ARRAY_CUSTOM0] != null:
		flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
	m.surface_set_material(0, material)
	return m


static func tris(arr: Array) -> int:
	return 0 if arr.is_empty() else (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
