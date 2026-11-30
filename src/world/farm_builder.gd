class_name FarmBuilder
extends RefCounted
## M001: fills WorldVoxels with the farmhouse map's structure from
## FarmLayout: foundation, floors, walls (lap siding outside, painted plaster
## inside), doorways, windows, the gable roof, porch, back step, the tool
## shed, fences, the woodpile and the dog kennel. Props, vegetation and
## vehicles are separate models (Props, Vegetation, Vehicles).

const W := preload("res://src/world/world_voxels.gd")
const L := preload("res://src/world/farm_layout.gd")

const SIDING := 0x76766c
const SIDING_DARK := 0x64645a
const TRIM_COL := 0xa8a497
const FOUNDATION_COL := 0x56574f
const ROOF_COL := 0x2e3034
const ROOF_COL2 := 0x3a3b3c
const MOSS := 0x3e4632
const FASCIA := 0x8e8a7e
const DECK_COL := 0x56473a
const PLANK := 0x5c4634
const PLANK2 := 0x4e3b2c
const LINO_A := 0x8a8676
const LINO_B := 0x4e4c46
const TILE := 0xa8aaa4
const CONCRETE := 0x5e5c56
const SKIRT := 0x4a3e32
const GLASS_COL := 0x6a7a84
const METAL_COL := 0x5a5e5c
const METAL_RUST := 0x6a4a34
const STONE_COL := 0x5a5854

var w: WorldVoxels


func _init(world: WorldVoxels) -> void:
	w = world


func build() -> void:
	_foundation_and_floors()
	_walls()
	for d in L.DOORS:
		_doorway(d)
	for win in L.WINDOWS:
		_window(win)
	_skirting()
	_roof()
	_porch()
	_back_step()
	_shed()
	_fences()
	_woodpile(Vector3(31.2, 0, 10.0))
	_kennel(Vector3(13.2, 0, 26.6))
	_chimney()
	_smears()


# --- house ----------------------------------------------------------------------------------

func _foundation_and_floors() -> void:
	var h := L.HOUSE
	# concrete slab, 1 voxel proud of the walls all round
	w.box_m(Vector3(h.position.x - 0.2, 0, h.position.y - 0.2), Vector3(h.end.x + 0.2, 0.3, h.end.y + 0.2), W.FOUNDATION, FOUNDATION_COL, 0.06)
	for n in L.ROOMS:
		var r: Rect2 = L.ROOMS[n][0]
		var kind: String = L.ROOMS[n][2]
		var y := roundi(0.3 / W.VS)
		for z in range(int(r.position.y / W.VS), int(r.end.y / W.VS)):
			for x in range(int(r.position.x / W.VS), int(r.end.x / W.VS)):
				var c := PLANK
				match kind:
					"planks":
						# 0.2 m wide boards running along x, staggered ends
						var board := z / 2
						var seg := (x + board * 7) / 18
						c = PLANK if (board + seg) % 3 != 0 else PLANK2
						c = VoxelArt.jitter(c, board, seg, 1, 0.08)
						if (x + board * 7) % 18 == 0:
							c = VoxelArt.scale(c, 0.7)
					"lino":
						c = LINO_A if ((x / 3) + (z / 3)) % 2 == 0 else LINO_B
						c = VoxelArt.jitter(c, x, z, 3, 0.05)
					"tiles":
						c = TILE if (x % 3 != 0 and z % 3 != 0) else 0x7a7c78
					"concrete":
						c = VoxelArt.jitter(CONCRETE, x, z, 5, 0.08)
				var fm := W.FLOOR
				if kind == "lino" or kind == "tiles":
					fm = W.FLOOR_TILE
				elif kind == "concrete":
					fm = W.FLOOR_CONC
				w.set_v(x, y, z, fm, c)


## The wall voxel colour: siding outside the house, the room's paint inside.
func _wall_col(x: int, y: int, z: int) -> int:
	var px := (x + 0.5) * W.VS
	var pz := (z + 0.5) * W.VS
	var room := L.room_at(px, pz)
	if room == "":
		# lap siding: 0.2 m boards, the lower edge of each board shadowed
		var c := SIDING_DARK if y % 2 == 0 else SIDING
		return VoxelArt.jitter(c, x / 6, y, z / 6, 0.05)
	var paint: int = L.ROOMS[room][1]
	return VoxelArt.jitter(paint, x, y, z, 0.025)


func _wall_segment(a: Vector2, b: Vector2, y0: float, y1: float, m: int) -> void:
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(0.1, 0.1)
	var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(0.1, 0.1)
	for y in range(int(y0 / W.VS), int(y1 / W.VS)):
		for z in range(roundi(lo.y / W.VS), roundi(hi.y / W.VS)):
			for x in range(roundi(lo.x / W.VS), roundi(hi.x / W.VS)):
				w.set_v(x, y, z, m, _wall_col(x, y, z))


func _walls() -> void:
	var h := L.HOUSE
	var corners := [h.position, Vector2(h.end.x, h.position.y), h.end, Vector2(h.position.x, h.end.y)]
	for i in 4:
		_wall_segment(corners[i], corners[(i + 1) % 4], L.FLOOR_Y - 0.1, L.WALL_TOP, W.WALL)
	for seg in L.INTERIOR_WALLS:
		_wall_segment(seg[0], seg[1], L.FLOOR_Y, L.WALL_TOP, W.WALL_IN)
	# corner boards on the outside
	for c in corners:
		w.box_m(Vector3(c.x - 0.2, L.FLOOR_Y - 0.1, c.y - 0.2), Vector3(c.x + 0.2, L.WALL_TOP, c.y + 0.2), W.TRIM, TRIM_COL, 0.04)
	# ceiling (roof layer: hidden with the roof for an inside view)
	w.box_m(Vector3(h.position.x - 0.1, L.WALL_TOP - 0.1, h.position.y - 0.1), Vector3(h.end.x + 0.1, L.WALL_TOP, h.end.y + 0.1), W.ROOF_TRIM, 0x8a867a)


## Opening rectangle across a wall line (axis "x": wall along x at z = pos).
func _opening(axis: String, pos: float, start: float, width: float, y0: float, y1: float) -> Array:
	if axis == "x":
		return [Vector3(start, y0, pos - 0.1), Vector3(start + width, y1, pos + 0.1)]
	return [Vector3(pos - 0.1, y0, start), Vector3(pos + 0.1, y1, start + width)]


func _doorway(d: Array) -> void:
	var axis: String = d[1]
	var o := _opening(axis, d[2], d[3], 1.0, L.FLOOR_Y, L.FLOOR_Y + 2.1)
	# frame: the opening is cut 0.9 m wide inside a 1 m trim surround
	var frame := _opening(axis, d[2], d[3], 1.0, L.FLOOR_Y, L.FLOOR_Y + 2.2)
	w.box_m(frame[0], frame[1], W.TRIM, TRIM_COL, 0.04)
	var inner := _opening(axis, d[2], d[3] + 0.05, 0.9, L.FLOOR_Y, L.FLOOR_Y + 2.1)
	w.box_m(inner[0], inner[1], W.AIR, 0)
	# threshold
	var th := _opening(axis, d[2], d[3] + 0.05, 0.9, L.FLOOR_Y - 0.1, L.FLOOR_Y)
	w.box_m(th[0], th[1], W.FLOOR, 0x4a4038)
	var _unused := o


func _window(win: Array) -> void:
	var axis: String = win[0]
	var pos: float = win[1]
	var start: float = win[2]
	var width: float = win[3]
	var broken: bool = win[4]
	var y0 := L.FLOOR_Y + 0.9
	var y1 := L.FLOOR_Y + 2.1
	# trim surround, then the pane opening
	var f := _opening(axis, pos, start - 0.1, width + 0.2, y0 - 0.1, y1 + 0.1)
	w.box_m(f[0], f[1], W.TRIM, TRIM_COL, 0.04)
	var o := _opening(axis, pos, start, width, y0, y1)
	w.box_m(o[0], o[1], W.AIR, 0)
	# glass: the outer voxel layer (the side away from the house centre)
	var outer_sign := 1.0
	var c := L.HOUSE.get_center()
	if axis == "x":
		outer_sign = 1.0 if pos > c.y else -1.0
	else:
		outer_sign = 1.0 if pos > c.x else -1.0
	var g0: Vector3 = o[0]
	var g1: Vector3 = o[1]
	if axis == "x":
		if outer_sign > 0:
			g0.z = pos
		else:
			g1.z = pos
	else:
		if outer_sign > 0:
			g0.x = pos
		else:
			g1.x = pos
	for y in range(roundi(g0.y / W.VS), roundi(g1.y / W.VS)):
		for z in range(roundi(g0.z / W.VS), roundi(g1.z / W.VS)):
			for x in range(roundi(g0.x / W.VS), roundi(g1.x / W.VS)):
				var u := x if axis == "x" else z
				if broken and VoxelMesher.hash3(x, y, z) < 0.55 + 0.3 * float((y - roundi(g0.y / W.VS)) < 6):
					continue
				w.set_v(x, y, z, W.GLASS, GLASS_COL)
				var _u := u
	# mullions: a cross in the middle
	var mid := start + width * 0.5
	var mv := _opening(axis, pos, mid - 0.05, 0.1, y0, y1)
	w.box_m(mv[0], mv[1], W.TRIM, TRIM_COL)
	var ym := (y0 + y1) * 0.5
	var mh := _opening(axis, pos, start, width, ym - 0.05, ym + 0.05)
	w.box_m(mh[0], mh[1], W.TRIM, TRIM_COL)
	# outside sill
	var s := _opening(axis, pos + outer_sign * 0.2, start - 0.1, width + 0.2, y0 - 0.1, y0)
	w.box_m(s[0], s[1], W.TRIM, TRIM_COL)
	if broken:
		# shards on the floor inside
		var inward := -outer_sign
		for k in 26:
			var t := VoxelMesher.hash3(k, 3, 9)
			var u2 := start + VoxelMesher.hash3(k, 1, 2) * width
			var off := 0.25 + t * 1.1
			var p := Vector3(u2, L.FLOOR_Y, pos + inward * off) if axis == "x" else Vector3(pos + inward * off, L.FLOOR_Y, u2)
			var v := WorldVoxels.vox(p)
			w.set_v(v.x, v.y, v.z, W.DEBRIS, 0x8a9aa4)


func _skirting() -> void:
	# a dark skirting board at the foot of every interior face of the walls
	var y := int(L.FLOOR_Y / W.VS)
	var h := L.HOUSE
	for z in range(int(h.position.y / W.VS), int(h.end.y / W.VS)):
		for x in range(int(h.position.x / W.VS), int(h.end.x / W.VS)):
			if w.get_m(x, y, z) != W.WALL and w.get_m(x, y, z) != W.WALL_IN:
				continue
			if L.room_at((x + 0.5) * W.VS, (z + 0.5) * W.VS) == "":
				continue
			w.set_v(x, y, z, w.get_m(x, y, z), SKIRT)


func _roof() -> void:
	var h := L.HOUSE
	var ridge := h.get_center().y
	var half := h.size.y * 0.5
	var slope := 0.66
	var x0 := h.position.x - 0.5
	var x1 := h.end.x + 0.5
	var z0 := h.position.y - 0.5
	var z1 := h.end.y + 0.5
	for z in range(roundi(z0 / W.VS), roundi(z1 / W.VS)):
		var pz := (z + 0.5) * W.VS
		var d := absf(pz - ridge)
		var top := L.WALL_TOP + (half - d) * slope + 0.12
		var yt := int(top / W.VS)
		for x in range(roundi(x0 / W.VS), roundi(x1 / W.VS)):
			# shingle rows 0.3 m down the slope, staggered tabs
			var row := int((half + 0.5 - d) / 0.3)
			var c := ROOF_COL if row % 2 == 0 else ROOF_COL2
			if ((x + row * 3) / 4) % 5 == 0:
				c = VoxelArt.scale(c, 0.85)
			if VoxelMesher.hash3(x / 3, row, 7) > 0.9 and d > 1.2:
				c = VoxelArt.mix(c, MOSS, 0.6)
			c = VoxelArt.jitter(c, x, row, z, 0.05)
			for y in range(yt - 2, yt + 1):
				w.set_v(x, y, z, W.ROOF, c)
			var edge_z := z == roundi(z0 / W.VS) or z == roundi(z1 / W.VS) - 1
			var edge_x := x == roundi(x0 / W.VS) or x == roundi(x1 / W.VS) - 1
			if edge_z or edge_x:
				for y in range(yt - 4, yt - 2):
					w.set_v(x, y, z, W.ROOF_TRIM, FASCIA)
	# gable walls (siding) under the roof at both ends
	for xe in [h.position.x, h.end.x]:
		for z in range(roundi((h.position.y - 0.1) / W.VS), roundi((h.end.y + 0.1) / W.VS)):
			var pz := (z + 0.5) * W.VS
			var top := L.WALL_TOP + (half - absf(pz - ridge)) * slope
			for y in range(int(L.WALL_TOP / W.VS), int(top / W.VS)):
				for x in range(roundi((xe - 0.1) / W.VS), roundi((xe + 0.1) / W.VS)):
					var c := SIDING_DARK if (x + z) % 2 == 0 else SIDING
					w.set_v(x, y, z, W.ROOF_TRIM, VoxelArt.jitter(c, x, y, z / 4, 0.05))


func _chimney() -> void:
	w.box_m(Vector3(24.5, L.WALL_TOP, 18.2), Vector3(25.3, 6.6, 19.0), W.STONE, STONE_COL, 0.12, 3)
	w.box_m(Vector3(24.4, 6.6, 18.1), Vector3(25.4, 6.7, 19.1), W.STONE, 0x4a4844, 0.05)
	w.box_m(Vector3(24.7, 6.5, 18.4), Vector3(25.1, 6.7, 18.8), W.AIR, 0)


func _porch() -> void:
	var p := L.PORCH
	# deck boards along x
	for z in range(int(p.position.y / W.VS), int(p.end.y / W.VS)):
		for x in range(int(p.position.x / W.VS), int(p.end.x / W.VS)):
			var c := DECK_COL if (z % 2 == 0) else VoxelArt.scale(DECK_COL, 0.86)
			for y in range(0, 4):
				w.set_v(x, y, z, W.DECK, VoxelArt.jitter(c, x / 9, y, z, 0.07))
	# steps down to the yard in front of the door
	w.box_m(Vector3(19.6, 0, 27.0), Vector3(21.4, 0.3, 27.5), W.DECK, 0x4e4034, 0.06)
	w.box_m(Vector3(19.6, 0, 27.5), Vector3(21.4, 0.15, 28.0), W.DECK, 0x4a3c30, 0.06)
	# posts, rails and the porch roof
	for px in [p.position.x + 0.05, p.end.x - 0.2]:
		w.box_m(Vector3(px, 0.4, p.end.y - 0.2), Vector3(px + 0.15, 2.7, p.end.y - 0.05), W.TRIM, TRIM_COL, 0.05)
	for x0 in [p.position.x + 0.2, 21.4]:
		var x1: float = 19.6 if x0 < 20.0 else p.end.x - 0.2
		w.box_m(Vector3(x0, 1.2, p.end.y - 0.15), Vector3(x1, 1.3, p.end.y - 0.05), W.FENCE, TRIM_COL)
		for bx in range(int(x0 * 10), int(x1 * 10), 2):
			w.box_m(Vector3(bx * 0.1, 0.4, p.end.y - 0.15), Vector3(bx * 0.1 + 0.05, 1.2, p.end.y - 0.05), W.FENCE, VoxelArt.scale(TRIM_COL, 0.9))
	for zz in [p.position.y + 0.2]:
		for sx in [p.position.x + 0.05, p.end.x - 0.15]:
			w.box_m(Vector3(sx, 1.2, zz), Vector3(sx + 0.1, 1.3, p.end.y - 0.1), W.FENCE, TRIM_COL)
	for z in range(int((p.position.y - 0.1) / W.VS), int((p.end.y + 0.2) / W.VS)):
		var pz := (z + 0.5) * W.VS
		var y := int((2.85 - (pz - p.position.y) * 0.18) / W.VS)
		for x in range(int((p.position.x - 0.2) / W.VS), int((p.end.x + 0.2) / W.VS)):
			var c := ROOF_COL2 if (z % 3) else ROOF_COL
			w.set_v(x, y, z, W.ROOF, VoxelArt.jitter(c, x / 4, y, z, 0.05))
			w.set_v(x, y - 1, z, W.ROOF_TRIM, 0x6e6a60)


func _back_step() -> void:
	w.box_m(Vector3(25.9, 0, 15.1), Vector3(27.1, 0.3, 15.9), W.DECK, 0x4e4034, 0.06)
	w.box_m(Vector3(25.9, 0, 14.6), Vector3(27.1, 0.15, 15.1), W.DECK, 0x4a3c30, 0.06)


# --- yard -------------------------------------------------------------------------------------

func _shed() -> void:
	var s := L.SHED
	var x0 := s.position.x
	var z0 := s.position.y
	var x1 := s.end.x
	var z1 := s.end.y
	w.box_m(Vector3(x0 - 0.1, 0, z0 - 0.1), Vector3(x1 + 0.1, 0.1, z1 + 0.1), W.FOUNDATION, CONCRETE, 0.08)
	for y in range(1, 24):
		for z in range(roundi((z0 - 0.1) / W.VS), roundi((z1 + 0.1) / W.VS)):
			for x in range(roundi((x0 - 0.1) / W.VS), roundi((x1 + 0.1) / W.VS)):
				var edge := x <= roundi((x0 + 0.05) / W.VS) or x >= roundi((x1 - 0.05) / W.VS) - 1 \
					or z <= roundi((z0 + 0.05) / W.VS) or z >= roundi((z1 - 0.05) / W.VS) - 1
				if not edge:
					continue
				# corrugated: alternating shade per voxel column, rust at the foot
				var along := x if (z <= roundi((z0 + 0.05) / W.VS) or z >= roundi((z1 - 0.05) / W.VS) - 1) else z
				var c := METAL_COL if along % 2 == 0 else VoxelArt.scale(METAL_COL, 0.82)
				if y < 5 and VoxelMesher.hash3(along, y, 2) > 0.45:
					c = VoxelArt.mix(c, METAL_RUST, 0.7)
				w.set_v(x, y, z, W.METAL, VoxelArt.jitter(c, along, y, 1, 0.04))
	# doorway (south side, no leaf: hanging open)
	w.box_m(Vector3(x0 + 1.5, 0.1, z1 - 0.2), Vector3(x0 + 2.5, 2.0, z1 + 0.2), W.AIR, 0)
	# mono-pitch roof
	for z in range(roundi((z0 - 0.3) / W.VS), roundi((z1 + 0.4) / W.VS)):
		var yr := int((2.6 - ((z + 0.5) * W.VS - z0) * 0.12) / W.VS)
		for x in range(roundi((x0 - 0.3) / W.VS), roundi((x1 + 0.3) / W.VS)):
			var c := METAL_COL if x % 2 == 0 else VoxelArt.scale(METAL_COL, 0.8)
			if VoxelMesher.hash3(x / 4, z / 4, 5) > 0.75:
				c = VoxelArt.mix(c, METAL_RUST, 0.55)
			w.set_v(x, yr, z, W.ROOF, c)
		for y in range(24, yr):
			for x in [roundi((x0 - 0.1) / W.VS), roundi((x1 + 0.1) / W.VS) - 1]:
				w.set_v(x, y, z, W.METAL, METAL_COL)


func _fence_run(a: Vector2, b: Vector2, gap_from := -1.0, gap_to := -1.0) -> void:
	var len := a.distance_to(b)
	var dir := (b - a) / len
	var n := int(len / 0.12)
	for i in n:
		var t := i * 0.12
		if gap_from >= 0.0 and t >= gap_from and t <= gap_to:
			continue
		var p := a + dir * t
		var tall := 1.0 + 0.06 * float(i % 2)
		var c := VoxelArt.jitter(0x8a867c, i, 0, 4, 0.08)
		if VoxelMesher.hash3(i, 9, 1) > 0.93:
			continue                                 # a missing picket
		w.box_m(Vector3(p.x, 0, p.y), Vector3(p.x + 0.1, tall, p.y + 0.1), W.FENCE, c)
	for y in [0.3, 0.75]:
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y))
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y))
		if gap_from < 0.0:
			w.box_m(Vector3(lo.x, y, lo.y), Vector3(hi.x + 0.1, y + 0.1, hi.y + 0.1), W.FENCE, 0x76726a)


func _fences() -> void:
	var g := L.GARDEN
	_fence_run(g.position, Vector2(g.end.x, g.position.y))
	_fence_run(Vector2(g.end.x, g.position.y), g.end)
	_fence_run(Vector2(g.position.x, g.end.y), g.end, 2.2, 3.4)
	_fence_run(g.position, Vector2(g.position.x, g.end.y))
	# vegetable beds: dark soil rows inside
	for r in 4:
		var z := g.position.y + 0.6 + r * 0.85
		w.box_m(Vector3(g.position.x + 0.5, 0, z), Vector3(g.end.x - 0.5, 0.1, z + 0.45), W.SOIL, VoxelArt.jitter(0x3a2e24, r, 1, 1, 0.1), 0.15, r)


func _woodpile(at: Vector3) -> void:
	# split logs stacked between two posts against the shed
	for y in range(0, 12):
		for z in range(0, 8):
			for x in range(0, 22):
				var ex := (x / 2 + (y / 2) % 2) % 2
				var c := 0x6a5440 if ex == 0 else 0x5a4636
				if (x % 2 == 0 and y % 2 == 0):
					c = 0x8a7458                          # cut faces
				w.set_v(int(at.x / W.VS) + x, y, int(at.z / W.VS) + z, W.FENCE, VoxelArt.jitter(c, x, y, z, 0.1))
	w.box_m(Vector3(at.x - 0.1, 0, at.z), Vector3(at.x, 1.4, at.z + 0.1), W.FENCE, 0x4a3a2c)
	w.box_m(Vector3(at.x + 2.2, 0, at.z), Vector3(at.x + 2.3, 1.4, at.z + 0.1), W.FENCE, 0x4a3a2c)


func _kennel(at: Vector3) -> void:
	var x0 := at.x
	var z0 := at.z
	for y in range(0, 7):
		for z in range(0, 9):
			for x in range(0, 11):
				var wall := x == 0 or x == 10 or z == 0 or z == 8 or y == 0
				if not wall:
					continue
				if z == 8 and x >= 3 and x <= 7 and y >= 1 and y <= 5:
					continue                                 # the entrance
				var c := 0x5a4838 if y % 2 == 0 else 0x524232
				w.set_v(int(x0 / W.VS) + x, y, int(z0 / W.VS) + z, W.FENCE, VoxelArt.jitter(c, x, y, z, 0.06))
	for z in range(0, 9):
		var lift := 4 - absi(z - 4)
		for x in range(-1, 12):
			w.set_v(int(x0 / W.VS) + x, 7 + mini(lift, 2), int(z0 / W.VS) + z, W.FENCE, 0x3a3634)


## Refinement: faint mud smears on the bedroom floor, from under the broken
## window toward the dark corner by the wardrobe (no voxels added: only the
## floor boards' colour).
func _smears() -> void:
	var y := roundi(0.3 / W.VS)
	var pts := [Vector2(19.3, 16.35), Vector2(19.5, 16.9), Vector2(19.35, 17.45), Vector2(19.6, 17.95), Vector2(19.45, 18.4)]
	for p: Vector2 in pts:
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				var x := int(p.x / W.VS) + dx
				var z := int(p.y / W.VS) + dz
				if dx * dx + dz * dz > 5 or VoxelMesher.hash3(x, z, 13) < 0.3:
					continue
				if w.get_m(x, y, z) == W.FLOOR:
					w.set_v(x, y, z, W.FLOOR, VoxelArt.mix(w.col[w.idx(x, y, z)], 0x2a2018, 0.55))
