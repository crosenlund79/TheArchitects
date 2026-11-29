class_name SelectiveMesher
extends RefCounted
## Smoothing experiment, variant E: controlled / selective surface
## reconstruction ("constrained elastic surface nets", after Gibson 1998).
##  1. Surface Nets on the *unblurred* occupancy: one vertex per surface cell,
##     one quad per exposed voxel face (each quad belongs to exactly one solid
##     voxel). Flat faces stay flat; convex edges get a one-voxel chamfer.
##  2. Relaxation, weighted per material: each vertex moves toward the
##     average of its neighbours, scaled by (1 - sharpness), and is never
##     allowed to leave its own cell. The surface therefore stays within
##     about half a voxel of the original cubes: no melting, no vanishing thin
##     parts, silhouettes kept; staircases on organic forms round off.
## UV = (sharpness, material kind of the quad's voxel).
##  3. Colour per quad from its own voxel (no vertex-colour bleeding between
##     materials); shared smooth normals plus a per-vertex sharpness the
##     shader uses to blend in the flat facet normal (crisp manufactured
##     edges, soft organic ones); AO from the solid fraction around a vertex.
## v.sharp (per voxel, 0 smooth .. 1 sharp) sets the material behaviour;
## empty = 0.5 everywhere. Pure: safe on worker threads.

const ITERATIONS := 10
const RATE := 0.6
const MARGIN := 0.02


static func build(v: VoxelVolume, iterations := ITERATIONS, rate := RATE) -> Array:
	var n := v.n
	var col := v.col
	var sharp := v.sharp
	var has_sharp := sharp.size() == col.size()
	var has_kind := v.kind.size() == col.size()
	var cn := n - Vector3i.ONE
	var cell_vert := PackedInt32Array()
	cell_vert.resize(cn.x * cn.y * cn.z)
	cell_vert.fill(-1)
	var pos := PackedVector3Array()          ## voxel-centre coordinates
	var cell_of := PackedVector3Array()      ## each vertex's cell min corner
	var vsharp := PackedFloat32Array()
	var vao := PackedFloat32Array()
	var corner := [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0),
		Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1)]
	var edges := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	var inside := PackedByteArray()
	inside.resize(8)
	# 1. vertices
	for y in cn.y:
		for z in cn.z:
			for x in cn.x:
				var cnt := 0
				var sh := 0.0
				for k in 8:
					var c: Vector3i = corner[k]
					var vi := ((y + c.y) * n.z + z + c.z) * n.x + x + c.x
					var s := 1 if col[vi] >= 0 else 0
					inside[k] = s
					if s == 1:
						cnt += 1
						sh += sharp[vi] if has_sharp else 0.5
				if cnt == 0 or cnt == 8:
					continue
				var sum := Vector3.ZERO
				var ec := 0
				for e in edges:
					if inside[e[0]] != inside[e[1]]:
						sum += (Vector3(corner[e[0]]) + Vector3(corner[e[1]])) * 0.5
						ec += 1
				cell_vert[(y * cn.z + z) * cn.x + x] = pos.size()
				pos.append(Vector3(x, y, z) + sum / float(ec))
				cell_of.append(Vector3(x, y, z))
				vsharp.append(sh / float(cnt))
				# AO: more solid around the vertex = more occluded (flat = 1)
				vao.append(clampf(1.0 - (float(cnt) / 8.0 - 0.5) * 1.3, 0.5, 1.0))
	# 2. quads: one per voxel-centre edge between a solid and an empty voxel
	var quads := PackedInt32Array()          ## 4 vertex ids per quad
	var qcol := PackedInt32Array()
	var qkind := PackedByteArray()
	var qout := PackedVector3Array()
	var axes := [Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1)]
	for y in range(1, n.y - 1):
		for z in range(1, n.z - 1):
			for x in range(1, n.x - 1):
				var i0 := (y * n.z + z) * n.x + x
				var s0 := col[i0] >= 0
				for ax in 3:
					var e: Vector3i = axes[ax]
					var i1 := ((y + e.y) * n.z + z + e.z) * n.x + x + e.x
					var s1 := col[i1] >= 0
					if s0 == s1:
						continue
					var cs: Array
					match ax:
						0: cs = [Vector3i(x, y - 1, z - 1), Vector3i(x, y, z - 1), Vector3i(x, y, z), Vector3i(x, y - 1, z)]
						1: cs = [Vector3i(x - 1, y, z - 1), Vector3i(x, y, z - 1), Vector3i(x, y, z), Vector3i(x - 1, y, z)]
						_: cs = [Vector3i(x - 1, y - 1, z), Vector3i(x, y - 1, z), Vector3i(x, y, z), Vector3i(x - 1, y, z)]
					var ids := PackedInt32Array()
					for c: Vector3i in cs:
						if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= cn.x or c.y >= cn.y or c.z >= cn.z:
							break
						var id := cell_vert[(c.y * cn.z + c.z) * cn.x + c.x]
						if id < 0:
							break
						ids.append(id)
					if ids.size() != 4:
						continue
					quads.append_array(ids)
					qcol.append(col[i0] if s0 else col[i1])
					qkind.append((v.kind[i0] if s0 else v.kind[i1]) if has_kind else 1)
					qout.append(Vector3(e) * (1.0 if s0 else -1.0))
	var nq := qcol.size()
	if nq == 0:
		return []
	# 3. neighbours (ring edges of the quads)
	var nb := []
	nb.resize(pos.size())
	for i in pos.size():
		nb[i] = PackedInt32Array()
	for q in nq:
		for k in 4:
			var a := quads[q * 4 + k]
			var b := quads[q * 4 + (k + 1) % 4]
			var la: PackedInt32Array = nb[a]
			if not la.has(b):
				la.append(b)
				nb[a] = la
				var lb: PackedInt32Array = nb[b]
				lb.append(a)
				nb[b] = lb
	# 4. constrained, material-weighted relaxation
	for it in iterations:
		var nxt := pos.duplicate()
		for i in pos.size():
			var w := (1.0 - vsharp[i]) * rate
			if w <= 0.001:
				continue
			var l: PackedInt32Array = nb[i]
			if l.is_empty():
				continue
			var avg := Vector3.ZERO
			for j in l:
				avg += pos[j]
			avg /= float(l.size())
			var p := pos[i].lerp(avg, w)
			var lo := cell_of[i] + Vector3(MARGIN, MARGIN, MARGIN)
			var hi := cell_of[i] + Vector3(1.0 - MARGIN, 1.0 - MARGIN, 1.0 - MARGIN)
			nxt[i] = p.clamp(lo, hi)
		pos = nxt
	# 5. smooth vertex normals (area weighted, oriented by each quad's outside)
	var nrm := PackedVector3Array()
	nrm.resize(pos.size())
	for q in nq:
		var a := pos[quads[q * 4]]
		var b := pos[quads[q * 4 + 1]]
		var c := pos[quads[q * 4 + 2]]
		var d := pos[quads[q * 4 + 3]]
		var fn := (c - a).cross(d - b)
		if fn.dot(qout[q]) < 0.0:
			fn = -fn
		for k in 4:
			nrm[quads[q * 4 + k]] += fn
	# 6. emit: four own vertices per quad (own colour), shared normals
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var inds := PackedInt32Array()
	for q in nq:
		var base := verts.size()
		var cc := Color.hex(((qcol[q] if qcol[q] >= 0 and qcol[q] <= 0xffffff else 0x808080) << 8) | 0xff)
		for k in 4:
			var id := quads[q * 4 + k]
			verts.append(v.origin + pos[id] * v.vs)
			var nn := nrm[id].normalized() if nrm[id].length_squared() > 1e-12 else qout[q]
			norms.append(nn)
			var c2 := cc
			c2.a = vao[id]
			cols.append(c2)
			uvs.append(Vector2(vsharp[id], float(qkind[q])))
		var ring := [base, base + 1, base + 2, base + 3]
		SmoothMeshers._quad(inds, verts, ring, qout[q])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = inds
	return arr
