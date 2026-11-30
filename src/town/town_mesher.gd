class_name TownMesher
extends RefCounted
## M002: turns a TownTerrain into meshes. Adapted from SirensWentQuiet's
## RegionMapMesher (exp013), rescaled from 25 m columns to 5 m:
## - Terrain: chunked (CHUNK x CHUNK columns, meshed in parallel on the
##   WorkerThreadPool), one top quad per column, side quads only where a
##   neighbour is lower (an upper lip band in the cover colour, earth or
##   rock below). Vertex colours (sRGB) with per-cell variation; baked AO
##   in COLOR.a from the neighbours. Furrows in the fields, autumn colours.
## - Roads as strips on top of their cells; the railway as a ballast bed
##   with two rails.
## - Water: one mesh, COLOR = (depth, shore, lake), falls where the river
##   steps down (the weir by the old mill).
## build(t) caches the result for the session.

const T := preload("res://src/town/town_terrain.gd")
const CHUNK := 50
const AO_CURVE := [0.55, 0.7, 0.86, 1.0]
const SIDE_AO := 0.62
const ROAD_LIFT := 0.06

const TOP := {
	T.C_GRASS: Color(0.42, 0.44, 0.3), T.C_MEADOW: Color(0.48, 0.47, 0.32), T.C_FOREST: Color(0.25, 0.28, 0.2),
	T.C_SAND: Color(0.54, 0.51, 0.41), T.C_ROCK: Color(0.48, 0.47, 0.43), T.C_PAVED: Color(0.42, 0.41, 0.4),
	T.C_YARD: Color(0.38, 0.42, 0.27), T.C_PARK: Color(0.34, 0.4, 0.25), T.C_DIRT: Color(0.42, 0.36, 0.28),
	T.C_QUARRY: Color(0.62, 0.6, 0.55), T.C_LOT: Color(0.36, 0.35, 0.33), T.C_MARSH: Color(0.32, 0.36, 0.25),
}
## Field crops: ploughed, stubble, pasture, corn left standing, fallow, winter wheat
const FIELDS := [Color(0.36, 0.29, 0.22), Color(0.6, 0.53, 0.35), Color(0.38, 0.43, 0.27), Color(0.54, 0.5, 0.3),
	Color(0.46, 0.43, 0.3), Color(0.33, 0.4, 0.25)]
const ROAD_COL := {T.R_LANE: Color(0.46, 0.43, 0.36), T.R_STREET: Color(0.3, 0.3, 0.3), T.R_MAIN: Color(0.25, 0.25, 0.26)}
const ROAD_WIDTH := {T.R_LANE: 0.72, T.R_STREET: 1.0, T.R_MAIN: 1.0}
const EARTH := Color(0.36, 0.3, 0.24)
const STONE := Color(0.44, 0.43, 0.41)
const CONCRETE_SIDE := Color(0.42, 0.41, 0.39)
const NORMALS := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
const TRI_A := [0, 2, 1, 0, 3, 2]
const TRI_B := [0, 3, 1, 1, 3, 2]

static var _cache := {}


class Builder:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var inds := PackedInt32Array()
	var n := 0

	func quad(c: Array, nrm: Vector3, k: Array, uv: Vector2) -> void:
		for j in 4:
			verts.append(c[j])
			norms.append(nrm)
			cols.append(k[j])
			uvs.append(uv)
		var order: Array = TRI_A if k[0].a + k[2].a >= k[1].a + k[3].a else TRI_B
		for o in order:
			inds.append(n + o)
		n += 4

	func arrays() -> Array:
		if n == 0:
			return []
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = verts
		a[Mesh.ARRAY_NORMAL] = norms
		a[Mesh.ARRAY_COLOR] = cols
		a[Mesh.ARRAY_TEX_UV] = uvs
		a[Mesh.ARRAY_INDEX] = inds
		return a


## Corners of face d (0 +X, 1 -X, 2 +Y, 3 -Y, 4 +Z, 5 -Z) of the box lo..hi.
static func face_corners(lo: Vector3, hi: Vector3, d: int) -> Array:
	match d:
		0:
			return [Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, lo.y, hi.z)]
		1:
			return [Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z)]
		2:
			return [Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, hi.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z)]
		3:
			return [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z)]
		4:
			return [Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]
	return [Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, lo.y, lo.z)]


## {terrain: [Array arrays per chunk], water: Array, faces: int, ms: float}
static func build(t: TownTerrain) -> Dictionary:
	var key := t.get_instance_id()
	if _cache.has(key):
		return _cache[key]
	var t0 := Time.get_ticks_usec()
	var cx := int(ceil(float(T.W) / CHUNK))
	var cz := int(ceil(float(T.H) / CHUNK))
	var jobs := []
	for j in cz:
		for k in cx:
			jobs.append({"rect": Rect2i(k * CHUNK, j * CHUNK, CHUNK, CHUNK), "arrays": [], "faces": 0})
	var task := WorkerThreadPool.add_group_task(_chunk_job.bind(t, jobs), jobs.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var out := {"terrain": [], "faces": 0}
	for j in jobs:
		if not (j["arrays"] as Array).is_empty():
			(out["terrain"] as Array).append(j["arrays"])
			out["faces"] = int(out["faces"]) + int(j["faces"])
	var wb := Builder.new()
	_water(t, wb)
	out["water"] = wb.arrays()
	out["ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	_cache[key] = out
	return out


static func _chunk_job(i: int, t: TownTerrain, jobs: Array) -> void:
	var j: Dictionary = jobs[i]
	var noise := FastNoiseLite.new()
	noise.seed = T.SEED + 7
	noise.frequency = 0.08
	var b := Builder.new()
	_terrain_chunk(t, b, j["rect"], noise)
	_road_strips(t, b, j["rect"])
	j["arrays"] = b.arrays()
	j["faces"] = b.n / 4


static func _hash01(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h & 0xffff) / 65535.0


static func top_color(t: TownTerrain, x: int, y: int, noise: FastNoiseLite) -> Color:
	var i := y * T.W + x
	var cv := t.cover[i]
	var col: Color
	if cv == T.C_FIELD:
		col = FIELDS[t.field[i]]
		if ((y if t.field[i] % 2 == 0 else x) % 2) == 1:
			col = col.darkened(0.08)
	else:
		col = TOP.get(cv, TOP[T.C_GRASS])
	var n := noise.get_noise_2d(x, y)
	if cv in [T.C_GRASS, T.C_MEADOW, T.C_YARD, T.C_PARK]:
		col = col.lerp(Color(0.52, 0.48, 0.32), clampf(n * 0.7, 0.0, 0.35))
	elif cv == T.C_FOREST:
		col = col.lerp(Color(0.36, 0.3, 0.2), clampf(n * 0.8, 0.0, 0.45))     # fallen leaves
	elif cv == T.C_ROCK:
		col = col.lerp(Color(0.4, 0.42, 0.36), clampf(noise.get_noise_2d(x * 2.0, y * 2.0) * 0.8, 0.0, 0.5))
	var v := 0.95 + _hash01(x, y) * 0.08 + n * 0.03
	return Color(col.r * v, col.g * v, col.b * v)


static func _side_colors(t: TownTerrain, i: int, top: Color) -> Array:
	var cv := t.cover[i]
	var lip := top.darkened(0.12)
	var body := EARTH
	if cv == T.C_QUARRY:
		body = Color(0.6, 0.58, 0.53)
		lip = body
	elif cv == T.C_ROCK or t.height[i] * T.STEP > 45.0:
		body = STONE
	elif cv in [T.C_PAVED, T.C_LOT] or t.road[i] != T.R_NONE:
		body = CONCRETE_SIDE
		lip = CONCRETE_SIDE.lightened(0.05)
	return [lip, body]


static func _terrain_chunk(t: TownTerrain, b: Builder, r: Rect2i, noise: FastNoiseLite) -> void:
	var W := T.W
	var H := T.H
	var S := T.STEP
	var C := T.CELL
	var hs := t.height
	var curve := PackedFloat32Array(AO_CURVE)
	var uv := Vector2(0.0, 1.0)
	var dirs := [[0, Vector2i(1, 0)], [1, Vector2i(-1, 0)], [4, Vector2i(0, 1)], [5, Vector2i(0, -1)]]
	for y in range(r.position.y, mini(r.end.y, H)):
		for x in range(r.position.x, mini(r.end.x, W)):
			var i := y * W + x
			var h := hs[i]
			var top := h * S
			var col := top_color(t, x, y, noise)
			var occ := [
				_occ(t, x - 1, y, h), _occ(t, x + 1, y, h), _occ(t, x, y - 1, h), _occ(t, x, y + 1, h),
				_occ(t, x - 1, y - 1, h), _occ(t, x - 1, y + 1, h), _occ(t, x + 1, y + 1, h), _occ(t, x + 1, y - 1, h)]
			var a0 := _ao(occ[0], occ[2], occ[4])
			var a1 := _ao(occ[0], occ[3], occ[5])
			var a2 := _ao(occ[1], occ[3], occ[6])
			var a3 := _ao(occ[1], occ[2], occ[7])
			var lo := Vector3(x * C, top, y * C)
			var hi := Vector3((x + 1) * C, top, (y + 1) * C)
			b.quad(face_corners(lo, hi, 2), NORMALS[2], [
				Color(col.r, col.g, col.b, curve[a0]), Color(col.r, col.g, col.b, curve[a1]),
				Color(col.r, col.g, col.b, curve[a2]), Color(col.r, col.g, col.b, curve[a3])], uv)
			var sc := []
			for dd in dirs:
				var nx: int = x + dd[1].x
				var ny: int = y + dd[1].y
				if nx < 0 or ny < 0 or nx >= W or ny >= H:
					continue
				var nh := hs[ny * W + nx]
				if nh >= h:
					continue
				if sc.is_empty():
					sc = _side_colors(t, i, col)
				var d: int = dd[0]
				if h - nh >= 2:
					_side(b, x, y, d, (h - 1) * S, top, sc[0], 1.0, 1.0)
					_side(b, x, y, d, nh * S, (h - 1) * S, sc[1], SIDE_AO, 0.9)
				else:
					_side(b, x, y, d, nh * S, top, sc[0], SIDE_AO, 1.0)


static func _road_strips(t: TownTerrain, b: Builder, r: Rect2i) -> void:
	var W := T.W
	var C := T.CELL
	for y in range(r.position.y, mini(r.end.y, T.H)):
		for x in range(r.position.x, mini(r.end.x, W)):
			var i := y * W + x
			var kind := t.road[i]
			if kind == T.R_NONE or t.water[i] > 0:
				continue
			var top := t.height[i] * T.STEP + ROAD_LIFT
			if kind == T.R_RAIL:
				var bed := Color(0.34, 0.31, 0.28)
				var k4 := [bed, bed, bed, bed]
				b.quad(face_corners(Vector3(x * C, top, y * C), Vector3((x + 1) * C, top, (y + 1) * C), 2), NORMALS[2], k4, Vector2.ZERO)
				continue
			var hw: float = ROAD_WIDTH[kind] * 0.5 * C
			var col: Color = ROAD_COL[kind] * (0.97 + _hash01(x, y) * 0.05)
			col.a = 1.0
			var k := [col, col, col, col]
			var cx := (x + 0.5) * C
			var cz := (y + 0.5) * C
			b.quad(face_corners(Vector3(cx - hw, top, cz - hw), Vector3(cx + hw, top, cz + hw), 2), NORMALS[2], k, Vector2.ZERO)
			if hw >= 0.5 * C - 0.01:
				continue
			for dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n := Vector2i(x, y) + dir
				if not T.in_bounds(n) or t.road[n.y * W + n.x] == T.R_NONE:
					continue
				var lo: Vector3
				var hi: Vector3
				match dir:
					Vector2i(1, 0):
						lo = Vector3(cx + hw, top, cz - hw)
						hi = Vector3((x + 1) * C, top, cz + hw)
					Vector2i(-1, 0):
						lo = Vector3(x * C, top, cz - hw)
						hi = Vector3(cx - hw, top, cz + hw)
					Vector2i(0, 1):
						lo = Vector3(cx - hw, top, cz + hw)
						hi = Vector3(cx + hw, top, (y + 1) * C)
					_:
						lo = Vector3(cx - hw, top, y * C)
						hi = Vector3(cx + hw, top, cz - hw)
				b.quad(face_corners(lo, hi, 2), NORMALS[2], k, Vector2.ZERO)


static func _side(b: Builder, x: int, y: int, d: int, y0: float, y1: float, col: Color, ao_lo: float, ao_hi: float) -> void:
	var C := T.CELL
	var c := face_corners(Vector3(x * C, y0, y * C), Vector3((x + 1) * C, y1, (y + 1) * C), d)
	var k := []
	for p in c:
		k.append(Color(col.r, col.g, col.b, ao_lo if (p as Vector3).y <= y0 + 0.001 else ao_hi))
	b.quad(c, NORMALS[d], k, Vector2(0.0, 1.0))


static func _occ(t: TownTerrain, x: int, y: int, h: int) -> int:
	if x < 0 or y < 0 or x >= T.W or y >= T.H:
		return 0
	return 1 if t.height[y * T.W + x] > h else 0


static func _ao(s1: int, s2: int, c: int) -> int:
	return 0 if (s1 == 1 and s2 == 1) else 3 - (s1 + s2 + c)


static func _water(t: TownTerrain, b: Builder) -> void:
	var W := T.W
	var H := T.H
	var S := T.STEP
	var C := T.CELL
	var vw := W + 1
	var depth := PackedFloat32Array()
	var shore := PackedFloat32Array()
	var lake := PackedFloat32Array()
	depth.resize(vw * (H + 1))
	shore.resize(vw * (H + 1))
	lake.resize(vw * (H + 1))
	for vy in H + 1:
		for vx in W + 1:
			var dsum := 0.0
			var lsum := 0.0
			var n := 0
			var dry := 0.0
			for c: Vector2i in [Vector2i(vx - 1, vy - 1), Vector2i(vx, vy - 1), Vector2i(vx - 1, vy), Vector2i(vx, vy)]:
				if not T.in_bounds(c):
					continue
				var i := c.y * W + c.x
				if t.water[i] > 0:
					dsum += clampf((t.water[i] - t.height[i]) / 10.0, 0.0, 1.0)
					lsum += 1.0 if t.waterkind[i] == 2 else 0.0
					n += 1
				else:
					dry = 1.0
			var vi := vy * vw + vx
			depth[vi] = dsum / maxf(n, 1)
			lake[vi] = lsum / maxf(n, 1)
			shore[vi] = dry
	for y in H:
		for x in W:
			var i := y * W + x
			var w := t.water[i]
			if w <= 0:
				continue
			var top := w * S
			var c := face_corners(Vector3(x * C, top, y * C), Vector3((x + 1) * C, top, (y + 1) * C), 2)
			var k := []
			for p in c:
				var vi := roundi(p.z / C) * vw + roundi(p.x / C)
				k.append(Color(depth[vi], shore[vi], lake[vi], 1.0))
			b.quad(c, NORMALS[2], k, Vector2(0.0, 0.0))
			for dd in [[0, Vector2i(1, 0)], [1, Vector2i(-1, 0)], [4, Vector2i(0, 1)], [5, Vector2i(0, -1)]]:
				var n: Vector2i = Vector2i(x, y) + dd[1]
				if not T.in_bounds(n):
					continue
				var nw := t.water[n.y * W + n.x]
				if nw > 0 and nw < w:
					var fc := face_corners(Vector3(x * C, nw * S, y * C), Vector3((x + 1) * C, top, (y + 1) * C), dd[0])
					var fk := Color(0.3, 1.0, 0.0, 1.0)
					b.quad(fc, NORMALS[dd[0]], [fk, fk, fk, fk], Vector2(0.0, 1.0))
