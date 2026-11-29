class_name TacticalGrid
extends RefCounted
## M001: the 1 m tactical grid over the map, derived once from the voxel
## world (no hand-made navigation data). A cell is walkable when the
## voxels above its floor are free; a step between neighbouring cells
## (8 directions; a diagonal needs both orthogonal steps free) is allowed
## when no movement-blocking voxel lies on the segment between the two
## centres at knee and chest height. Closed doors do not block pathing (a
## unit opens a door by walking through it). Static: nothing is recomputed
## during play. Paths: Dijkstra with cost 1 per orthogonal step, 1.5 per
## diagonal.

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const DIAG := 1.5
const MARGIN := 1                      ## outermost cells are never walkable

var w: int
var h: int
var world: WorldVoxels
var walkable := PackedByteArray()
var height := PackedFloat32Array()     ## floor height of each cell
var edges := PackedByteArray()         ## cell * 8 + dir: 1 = step allowed
var _move_no_door := PackedByteArray()


func _init(world_voxels: WorldVoxels, size: Vector2i) -> void:
	world = world_voxels
	w = size.x
	h = size.y
	_move_no_door = WorldVoxels.MOVE.duplicate()
	_move_no_door[WorldVoxels.DOOR] = 0
	walkable.resize(w * h)
	height.resize(w * h)
	edges.resize(w * h * 8)
	_build()


func idx(c: Vector2i) -> int:
	return c.y * w + c.x


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func is_walkable(c: Vector2i) -> bool:
	return in_bounds(c) and walkable[idx(c)] == 1


## World position of a cell's centre on its floor.
func center(c: Vector2i) -> Vector3:
	return Vector3(c.x + 0.5, height[idx(c)] if in_bounds(c) else 0.0, c.y + 0.5)


static func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x), floori(p.z))


func _cell_free(c: Vector2i, fy: float) -> bool:
	for off in [Vector2(0, 0), Vector2(-0.22, -0.22), Vector2(0.22, -0.22), Vector2(-0.22, 0.22), Vector2(0.22, 0.22)]:
		for y in [0.25, 0.75, 1.3, 1.65]:
			var p := Vector3(c.x + 0.5 + off.x, fy + y, c.y + 0.5 + off.y)
			var v := WorldVoxels.vox(p)
			if _move_no_door[world.get_m(v.x, v.y, v.z)] == 1:
				return false
	return true


func _build() -> void:
	for j in h:
		for i in w:
			var c := Vector2i(i, j)
			var fy := world.floor_height(i + 0.5, j + 0.5)
			height[idx(c)] = fy
			var ok := i >= MARGIN and j >= MARGIN and i < w - MARGIN and j < h - MARGIN and _cell_free(c, fy)
			walkable[idx(c)] = 1 if ok else 0
	for j in h:
		for i in w:
			var c := Vector2i(i, j)
			if walkable[idx(c)] == 0:
				continue
			for d in 4:
				var n: Vector2i = c + DIRS[d]
				edges[idx(c) * 8 + d] = 1 if is_walkable(n) and _step_clear(c, n) else 0
	for j in h:
		for i in w:
			var c := Vector2i(i, j)
			if walkable[idx(c)] == 0:
				continue
			for d in range(4, 8):
				var dv: Vector2i = DIRS[d]
				var n: Vector2i = c + dv
				var ok := is_walkable(n)
				if ok:
					ok = can_step(c, c + Vector2i(dv.x, 0)) and can_step(c + Vector2i(dv.x, 0), n) \
						and can_step(c, c + Vector2i(0, dv.y)) and can_step(c + Vector2i(0, dv.y), n)
				edges[idx(c) * 8 + d] = 1 if ok else 0


func _step_clear(a: Vector2i, b: Vector2i) -> bool:
	var pa := center(a)
	var pb := center(b)
	if absf(pa.y - pb.y) > 0.45:
		return false                          # a ledge (the porch side, the foundation)
	for y in [0.35, 1.2]:
		if not world.segment_clear(pa + Vector3(0, y, 0), pb + Vector3(0, y, 0), _move_no_door):
			return false
	return true


func dir_index(d: Vector2i) -> int:
	return DIRS.find(d)


func can_step(a: Vector2i, b: Vector2i) -> bool:
	if not in_bounds(a) or not in_bounds(b):
		return false
	var d := dir_index(b - a)
	return d >= 0 and edges[idx(a) * 8 + d] == 1


## Dijkstra from `start` up to `max_cost`. `blocked`: cells occupied by
## other units (not enterable). Returns {"cost": {cell: float}, "prev": {cell: cell}}.
func reachable(start: Vector2i, max_cost: float, blocked: Dictionary) -> Dictionary:
	var cost := {start: 0.0}
	var prev := {}
	var open: Array = [[0.0, start]]
	while not open.is_empty():
		# small maps: a linear scan for the cheapest entry is fine
		var bi := 0
		for i in range(1, open.size()):
			if open[i][0] < open[bi][0]:
				bi = i
		var e: Array = open[bi]
		open.remove_at(bi)
		var c: Vector2i = e[1]
		var cc: float = e[0]
		if cc > float(cost.get(c, INF)) + 1e-4:
			continue
		for d in 8:
			if edges[idx(c) * 8 + d] == 0:
				continue
			var n: Vector2i = c + DIRS[d]
			if blocked.has(n):
				continue
			var nc := cc + (DIAG if d >= 4 else 1.0)
			if nc > max_cost + 1e-4:
				continue
			if nc < float(cost.get(n, INF)) - 1e-4:
				cost[n] = nc
				prev[n] = c
				open.append([nc, n])
	return {"cost": cost, "prev": prev}


static func path_to(result: Dictionary, target: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not (result["cost"] as Dictionary).has(target):
		return out
	var c := target
	var prev: Dictionary = result["prev"]
	while prev.has(c):
		out.push_front(c)
		c = prev[c]
	return out


## Path to the walkable cell nearest to `goal` (unlimited budget): for the AI.
func path_toward(start: Vector2i, goal: Vector2i, blocked: Dictionary, budget: float) -> Array[Vector2i]:
	var res := reachable(start, budget, blocked)
	var best := start
	var best_d := Vector2(start).distance_to(Vector2(goal))
	for c: Vector2i in res["cost"]:
		var d := Vector2(c).distance_to(Vector2(goal))
		if d < best_d - 0.01:
			best = c
			best_d = d
	return path_to(res, best)
