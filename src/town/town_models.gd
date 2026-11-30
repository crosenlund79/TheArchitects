class_name TownModels
extends RefCounted
## M002: the town map's building, tree and street-furniture prototypes:
## voxel models built from boxes (0.5 m voxels for buildings and trees,
## 0.25 m for cars and small things), greedy-meshed once (VoxelMesher) and
## drawn as one MultiMesh per prototype (TownScene). Regional detail, not
## tactical detail: a house is a few hundred triangles.
##
## Voxel kinds (town_building.gdshader): 1 painted wall (instance tint),
## 2 foliage (instance tint), 3 bare (brick, roofs, trim), 4 glossy (metal,
## glass), 5 window (lit at night), 6 lamp, 7 beacon. Local space: origin on
## the ground at the footprint centre, the front faces -Z (the station: +Z).

const PAINT := 1
const LEAF := 2
const BARE := 3
const GLOSS := 4
const WIN := 5
const LAMP := 6
const BEACON := 7

const WALL := 0x8a8478          ## painted walls (tinted per house)
const ROOF_D := 0x3e3c3a
const ROOF_R := 0x5a3c32
const ROOF_G := 0x46504a
const TRIM := 0xb8b2a6
const GLASS := 0x2a3036
const BRICK := 0x6e4638
const CONC := 0x7a7872
const STONE := 0x9a958a
const METAL := 0x6e7276

const SMALL := ["car", "pickup", "lamp", "grave", "bush"]


class Kit:
	var vs := 0.5
	var boxes := []
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)

	func box(a: Vector3, b: Vector3, kind: int, col: int) -> Kit:
		var mn := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
		var mx := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
		boxes.append([mn, mx, kind, col])
		if kind != 0:
			lo = Vector3(minf(lo.x, mn.x), minf(lo.y, mn.y), minf(lo.z, mn.z))
			hi = Vector3(maxf(hi.x, mx.x), maxf(hi.y, mx.y), maxf(hi.z, mx.z))
		return self

	func cbox(c: Vector3, s: Vector3, kind: int, col: int) -> Kit:
		return box(c - s * 0.5, c + s * 0.5, kind, col)

	func grid() -> VoxelGrid:
		var o := (lo / vs).floor() * vs
		var n := Vector3i(((hi - o) / vs).ceil()) + Vector3i.ONE
		var g := VoxelGrid.new(n, vs, o)
		for bx in boxes:
			var a: Vector3 = bx[0]
			var b: Vector3 = bx[1]
			# voxels whose centres lie in the box; a box thinner than a voxel
			# still keeps one (trunks, posts, gravestones)
			var i0 := Vector3i(((a - o) / vs).round())
			var i1 := Vector3i(((b - o) / vs).round()) - Vector3i.ONE
			i1 = Vector3i(maxi(i1.x, i0.x), maxi(i1.y, i0.y), maxi(i1.z, i0.z))
			var col := Color.hex((int(bx[3]) << 8) | 0xff)
			for y in range(i0.y, i1.y + 1):
				for z in range(i0.z, i1.z + 1):
					for x in range(i0.x, i1.x + 1):
						g.set_v(x, y, z, int(bx[2]), col if int(bx[2]) != 0 else Color.BLACK)
		return g


## Builds prototype `name` into arrays (thread-safe).
static func arrays(name: String) -> Array:
	var k := Kit.new()
	if name in SMALL:
		k.vs = 0.25
	_build(name, k)
	if k.boxes.is_empty():
		return []
	return VoxelMesher.build_arrays(k.grid())


# --- building blocks ----------------------------------------------------------------------

## A walled block with rows of windows on all four sides.
static func _block(k: Kit, size: Vector3, wall_kind: int, wall: int, floors: int, win_w := 1.0, gap := 3.0, y0 := 0.0, centre := Vector2.ZERO) -> void:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var c3 := Vector3(centre.x, 0, centre.y)
	k.box(c3 + Vector3(-hx, y0, -hz), c3 + Vector3(hx, y0 + size.y, hz), wall_kind, wall)
	var fh := size.y / floors
	for f in floors:
		var wy := y0 + f * fh + fh * 0.4
		for side in 4:
			var along := size.x if side < 2 else size.z
			var n := int((along - 1.0) / gap)
			for i in n:
				var t := -along * 0.5 + (i + 0.5) * along / n
				var lo: Vector3
				var hi: Vector3
				match side:
					0:
						lo = Vector3(t - win_w * 0.5, wy, -hz - 0.01)
						hi = Vector3(t + win_w * 0.5, wy + 1.0, -hz + 0.5)
					1:
						lo = Vector3(t - win_w * 0.5, wy, hz - 0.5)
						hi = Vector3(t + win_w * 0.5, wy + 1.0, hz + 0.01)
					2:
						lo = Vector3(-hx - 0.01, wy, t - win_w * 0.5)
						hi = Vector3(-hx + 0.5, wy + 1.0, t + win_w * 0.5)
					_:
						lo = Vector3(hx - 0.5, wy, t - win_w * 0.5)
						hi = Vector3(hx + 0.01, wy + 1.0, t + win_w * 0.5)
				k.box(lo + c3, hi + c3, WIN, GLASS)


## A stepped gable roof over x0..x1 (ridge along x), z0..z1, from y0.
static func _gable(k: Kit, x0: float, x1: float, z0: float, z1: float, y0: float, col: int, overhang := 0.5) -> void:
	var depth := z1 - z0 + overhang * 2.0
	var steps := int(depth * 0.5 / k.vs)
	for i in steps:
		var zz0 := z0 - overhang + i * k.vs
		var zz1 := z1 + overhang - i * k.vs
		if zz1 <= zz0:
			break
		k.box(Vector3(x0 - overhang, y0 + i * k.vs, zz0), Vector3(x1 + overhang, y0 + (i + 1) * k.vs, zz1), BARE, col)


## Gable roof with the ridge along z.
static func _gable_z(k: Kit, x0: float, x1: float, z0: float, z1: float, y0: float, col: int, overhang := 0.5) -> void:
	var depth := x1 - x0 + overhang * 2.0
	var steps := int(depth * 0.5 / k.vs)
	for i in steps:
		var xx0 := x0 - overhang + i * k.vs
		var xx1 := x1 + overhang - i * k.vs
		if xx1 <= xx0:
			break
		k.box(Vector3(xx0, y0 + i * k.vs, z0 - overhang), Vector3(xx1, y0 + (i + 1) * k.vs, z1 + overhang), BARE, col)


static func _hip(k: Kit, x0: float, x1: float, z0: float, z1: float, y0: float, col: int) -> void:
	var i := 0
	while x1 - x0 > 0.0 and z1 - z0 > 0.0:
		k.box(Vector3(x0 - 0.5, y0 + i * k.vs, z0 - 0.5), Vector3(x1 + 0.5, y0 + (i + 1) * k.vs, z1 + 0.5), BARE, col)
		x0 += k.vs
		x1 -= k.vs
		z0 += k.vs
		z1 -= k.vs
		i += 1


static func _door(k: Kit, x: float, z: float, col := 0x3a2e26) -> void:
	k.box(Vector3(x - 0.5, 0, z - 0.01), Vector3(x + 0.5, 2.0, z + 0.5), BARE, col)


static func _round(k: Kit, c: Vector3, r: float, h: float, kind: int, col: int) -> void:
	var n := int(ceil(r / k.vs))
	for zi in range(-n, n):
		for xi in range(-n, n):
			var p := Vector2((xi + 0.5) * k.vs, (zi + 0.5) * k.vs)
			if p.length() <= r:
				k.box(c + Vector3(xi * k.vs, 0, zi * k.vs), c + Vector3((xi + 1) * k.vs, h, (zi + 1) * k.vs), kind, col)


static func _build(name: String, k: Kit) -> void:
	match name:
		"house_a":
			# a one-storey clapboard house, gable to the sides, a porch
			_block(k, Vector3(10, 3, 7), PAINT, WALL, 1, 1.0, 2.5)
			_gable(k, -5, 5, -3.5, 3.5, 3.0, ROOF_D)
			k.box(Vector3(-4, 0, -5.5), Vector3(1, 0.5, -3.5), BARE, 0x6a5a48)
			k.box(Vector3(-4, 2.5, -5.5), Vector3(1, 3.0, -3.5), BARE, ROOF_D)
			_door(k, -1.5, -3.5)
			k.box(Vector3(3, 3.0, 0), Vector3(4, 6.5, 1), BARE, BRICK)
		"house_b":
			# two storeys, hip roof
			_block(k, Vector3(8, 6, 8), PAINT, WALL, 2, 1.0, 2.5)
			_hip(k, -4, 4, -4, 4, 6.0, ROOF_R)
			_door(k, 0, -4)
			k.box(Vector3(-2, 0, -5.5), Vector3(2, 0.5, -4), BARE, 0x6a6a66)
		"house_c":
			# an L-shaped bungalow
			_block(k, Vector3(12, 3, 7), PAINT, WALL, 1, 1.5, 3.0, 0.0, Vector2(0, -1))
			_block(k, Vector3(5, 3, 6), PAINT, WALL, 1, 1.0, 2.5, 0.0, Vector2(3.5, 4.5))
			_gable(k, -6, 6, -4.5, 2.5, 3.0, ROOF_G)
			_gable_z(k, 1, 6, 2.5, 7.5, 3.0, ROOF_G)
			_door(k, -2, -4.5)
			k.box(Vector3(-6, 0, 3), Vector3(-1, 0.25, 8), BARE, 0x5a5a58)
		"house_d":
			# two storeys, the gable to the street
			_block(k, Vector3(7, 6, 10), PAINT, WALL, 2, 1.0, 2.4)
			_gable_z(k, -3.5, 3.5, -5, 5, 6.0, ROOF_D)
			_door(k, 1.5, -5)
			k.box(Vector3(-3.5, 0, -7), Vector3(3.5, 0.5, -5), BARE, 0x6a5a48)
			k.box(Vector3(-3.5, 2.5, -7), Vector3(3.5, 3.0, -5), BARE, ROOF_D)
		"house_e":
			# a saltbox: two storeys at the front, one at the back
			_block(k, Vector3(9, 6, 6), PAINT, WALL, 2, 1.0, 2.5, 0.0, Vector2(0, -1))
			_block(k, Vector3(9, 3, 4), PAINT, WALL, 1, 1.0, 2.5, 0.0, Vector2(0, 4))
			_gable(k, -4.5, 4.5, -4, 2, 6.0, ROOF_R)
			k.box(Vector3(-5, 3.0, 2), Vector3(5, 3.5, 6.5), BARE, ROOF_R)
			_door(k, 0, -4)
		"trailer":
			_block(k, Vector3(14, 3, 4), PAINT, 0x9a968a, 1, 1.0, 2.5)
			k.box(Vector3(-7.2, 3, -2.2), Vector3(7.2, 3.5, 2.2), GLOSS, METAL)
		"farmhouse":
			_block(k, Vector3(9, 6.5, 8), PAINT, 0xb0aca0, 2, 1.0, 2.2)
			_gable(k, -4.5, 4.5, -4, 4, 6.5, ROOF_D)
			k.box(Vector3(-4.5, 0, -6), Vector3(4.5, 0.5, -4), BARE, 0x6a5a48)
			k.box(Vector3(-4.5, 2.5, -6), Vector3(4.5, 3.0, -4), BARE, ROOF_D)
			_door(k, 0, -4)
			k.box(Vector3(2.5, 6.5, 1), Vector3(3.5, 10.0, 2), BARE, BRICK)
		"barn":
			_block(k, Vector3(12, 6, 20), PAINT, 0x8a5048, 1, 2.0, 6.0)
			_gable_z(k, -6, 6, -10, 10, 6.0, ROOF_D, 0.5)
			k.box(Vector3(-2.5, 0, -10.01), Vector3(2.5, 4.5, -9.5), BARE, 0x4a2e28)
			k.box(Vector3(-1, 7, -10.01), Vector3(1, 9, -9.5), BARE, 0x3a2420)
		"silo":
			_round(k, Vector3.ZERO, 2.6, 14.0, BARE, 0x9a9890)
			_round(k, Vector3(0, 14, 0), 2.1, 1.5, GLOSS, 0x7a7c7c)
		"shed":
			_block(k, Vector3(6, 3, 5), PAINT, 0x7a7468, 1, 1.0, 3.0)
			_gable(k, -3, 3, -2.5, 2.5, 3.0, ROOF_D, 0.25)
		"cabin":
			_block(k, Vector3(7, 3, 6), PAINT, 0x6a5040, 1, 1.0, 2.5)
			_gable(k, -3.5, 3.5, -3, 3, 3.0, ROOF_G)
			k.box(Vector3(2, 3.0, 1), Vector3(3, 5.5, 2), BARE, STONE)
			k.box(Vector3(-3.5, 0, -4.5), Vector3(3.5, 0.5, -3), BARE, 0x5a4a3a)
		"boathouse":
			_block(k, Vector3(6, 3.5, 9), PAINT, 0x5a4a3a, 1, 1.0, 4.0)
			_gable_z(k, -3, 3, -4.5, 4.5, 3.5, ROOF_D)
			k.box(Vector3(-1.0, -1.0, 4.5), Vector3(1.0, 0.25, 12.0), BARE, 0x6a5a48)
		"shop_a":
			# two storeys, a flat roof behind a parapet, big shop windows below
			_block(k, Vector3(11, 7, 14), PAINT, 0x8a6a58, 2, 1.0, 2.5)
			k.box(Vector3(-5, 0.5, -7.01), Vector3(5, 3.0, -6.5), WIN, GLASS)
			k.box(Vector3(-5.5, 3.0, -8.5), Vector3(5.5, 3.5, -7.0), BARE, 0x5a3a30)        # awning
			k.box(Vector3(-5.5, 7.0, -7), Vector3(5.5, 8.0, 7), BARE, BRICK)
			k.box(Vector3(-5, 7.0, -6.5), Vector3(5, 7.5, 6.5), BARE, ROOF_D)
			k.box(Vector3(-3, 5.0, -7.5), Vector3(3, 6.0, -7.0), BARE, 0xc8c0a8)             # sign
		"shop_b":
			_block(k, Vector3(9, 4.5, 14), PAINT, 0x9a9282, 1, 1.0, 2.5)
			k.box(Vector3(-4, 0.5, -7.01), Vector3(4, 3.0, -6.5), WIN, GLASS)
			k.box(Vector3(-4.5, 4.5, -7), Vector3(4.5, 5.5, 7), BARE, 0x6a6660)
			k.box(Vector3(-4, 4.5, -6.5), Vector3(4, 5.0, 6.5), BARE, ROOF_D)
			k.box(Vector3(-4.5, 3.0, -8.0), Vector3(4.5, 3.5, -7.0), BARE, 0x3a4a5a)
		"shop_c":
			# a three-storey brick block (the bank, the hotel)
			_block(k, Vector3(13, 10.5, 14), BARE, BRICK, 3, 1.0, 2.2)
			k.box(Vector3(-6, 0.5, -7.01), Vector3(6, 3.0, -6.5), WIN, GLASS)
			k.box(Vector3(-6.8, 10.5, -7.3), Vector3(6.8, 11.5, 7.3), BARE, STONE)
			k.box(Vector3(-6.5, 10.5, -6.5), Vector3(6.5, 11.0, 6.5), BARE, ROOF_D)
		"town_hall":
			_block(k, Vector3(32, 9, 20), BARE, 0x8a7e6e, 2, 1.5, 3.0)
			k.box(Vector3(-16.5, 9, -10.5), Vector3(16.5, 10, 10.5), BARE, STONE)
			_hip(k, -16, 16, -10, 10, 10.0, ROOF_G)
			_block(k, Vector3(6, 13, 6), BARE, 0x8a7e6e, 3, 1.0, 2.5, 9.0, Vector2(0, -7))
			k.box(Vector3(-2, 15.5, -10.01), Vector3(2, 19.0, -9.5), BARE, 0xd8d4c8)          # clock face
			_hip(k, -3, 3, -10, -4, 22.0, ROOF_G)
			for x in [-6.0, -2.0, 2.0, 6.0]:
				k.box(Vector3(x - 0.5, 0, -12), Vector3(x + 0.5, 8, -11), BARE, STONE)       # portico
			k.box(Vector3(-8, 8, -12.5), Vector3(8, 9, -10), BARE, STONE)
			k.box(Vector3(-8, 0, -14), Vector3(8, 0.5, -10), BARE, STONE)
		"church":
			_block(k, Vector3(12, 8, 26), BARE, 0x9a948a, 1, 1.5, 4.0)
			_gable_z(k, -6, 6, -13, 13, 8.0, ROOF_D, 0.5)
			_block(k, Vector3(5, 18, 5), BARE, 0x9a948a, 3, 1.0, 2.0, 0.0, Vector2(0, -15))
			_hip(k, -2.5, 2.5, -17.5, -12.5, 18.0, ROOF_D)
			k.box(Vector3(-0.25, 22.5, -15.25), Vector3(0.25, 24.5, -14.75), BARE, 0x8a8a80)   # the cross
			k.box(Vector3(-1.0, 23.5, -15.25), Vector3(1.0, 24.0, -14.75), BARE, 0x8a8a80)
			_door(k, 0, -17.5)
		"chapel":
			_block(k, Vector3(8, 5, 14), PAINT, 0xc0bcb0, 1, 1.0, 3.0)
			_gable_z(k, -4, 4, -7, 7, 5.0, ROOF_D)
			k.box(Vector3(-1, 9, -6.5), Vector3(1, 13, -4.5), PAINT, 0xc0bcb0)
			_hip(k, -1, 1, -6.5, -4.5, 13.0, ROOF_D)
		"school":
			_block(k, Vector3(62, 7, 18), BARE, BRICK, 2, 2.0, 3.0)
			k.box(Vector3(-31.5, 7, -9.5), Vector3(31.5, 7.5, 9.5), BARE, ROOF_D)
			_block(k, Vector3(16, 4, 14), BARE, BRICK, 1, 2.0, 4.0, 0.0, Vector2(24, 16))         # the gym
			k.box(Vector3(16, 4, 9), Vector3(32, 6, 23), GLOSS, METAL)
			k.box(Vector3(-3, 0, -11), Vector3(3, 3, -9), BARE, STONE)
			k.box(Vector3(-0.2, 7.5, -8.5), Vector3(0.2, 14, -8.1), GLOSS, 0x8a8a8a)           # flagpole
		"hospital":
			_block(k, Vector3(52, 10.5, 16), PAINT, 0xb8b4aa, 3, 1.2, 2.4)
			k.box(Vector3(-26.5, 10.5, -8.5), Vector3(26.5, 11.5, 8.5), BARE, 0x6a6a66)
			_block(k, Vector3(16, 7, 24), PAINT, 0xb8b4aa, 2, 1.2, 2.4, 0.0, Vector2(-18, 20))
			k.box(Vector3(-26.5, 7, 8), Vector3(-9.5, 7.5, 32.5), BARE, 0x6a6a66)
			k.box(Vector3(-4, 0, -12), Vector3(4, 3.5, -8), BARE, 0xc8c4b8)                  # entrance canopy
			k.box(Vector3(-2, 8.5, -8.6), Vector3(2, 10, -8.0), LAMP, 0xd84030)               # the red sign
		"depot":
			_block(k, Vector3(22, 5, 8), BARE, 0x7a5a48, 1, 1.5, 3.0)
			_gable(k, -11, 11, -4, 4, 5.0, ROOF_D, 1.5)
			k.box(Vector3(-11, 0, 4), Vector3(11, 0.5, 7), BARE, CONC)
		"grain_elevator":
			_block(k, Vector3(9, 32, 9), BARE, 0xa8a49a, 1, 1.0, 9.0)
			k.box(Vector3(-3, 32, -3), Vector3(3, 36, 3), BARE, 0x8a867e)
			for i in 4:
				_round(k, Vector3(8.5, 0, -4.5 + i * 4.5), 2.2, 22.0, BARE, 0xa09c92)
			k.box(Vector3(4.5, 26, -1), Vector3(8.5, 27, 1), BARE, 0x6a6660)
		"factory":
			_block(k, Vector3(40, 9, 26), BARE, BRICK, 2, 2.0, 4.0)
			for i in 5:
				_gable(k, -20 + i * 8, -12 + i * 8, -13, 13, 9.0, 0x4a4c4e, 0.0)
			_round(k, Vector3(16, 0, 9), 1.5, 30.0, BARE, BRICK)
			k.box(Vector3(-20, 0, -15), Vector3(-8, 4, -13), GLOSS, METAL)
		"warehouse":
			_block(k, Vector3(20, 8, 30), PAINT, 0x7a7c78, 1, 3.0, 8.0)
			_gable_z(k, -10, 10, -15, 15, 8.0, 0x5a5c5e, 0.25)
			k.box(Vector3(-4, 0, -15.01), Vector3(4, 5, -14.5), BARE, 0x4a4c4a)
		"water_tower":
			for p in [Vector2(-3, -3), Vector2(3, -3), Vector2(-3, 3), Vector2(3, 3)]:
				k.box(Vector3(p.x - 0.25, 0, p.y - 0.25), Vector3(p.x + 0.25, 18, p.y + 0.25), GLOSS, 0x6a6e70)
			_round(k, Vector3(0, 17, 0), 4.6, 6.0, PAINT, 0xa8aca8)
			_round(k, Vector3(0, 23, 0), 3.0, 1.0, PAINT, 0x8a8e8a)
		"gas_station":
			k.box(Vector3(-9, 4.5, -7), Vector3(9, 5.5, 7), PAINT, 0xc8c4b8)
			for p in [Vector2(-7, -5), Vector2(7, -5), Vector2(-7, 5), Vector2(7, 5)]:
				k.box(Vector3(p.x - 0.25, 0, p.y - 0.25), Vector3(p.x + 0.25, 4.5, p.y + 0.25), BARE, 0x8a8a84)
			for x in [-4.0, 0.0, 4.0]:
				k.box(Vector3(x - 0.5, 0, -0.5), Vector3(x + 0.5, 1.5, 0.5), PAINT, 0xa83a2a)
			k.box(Vector3(-9, 4.0, -7.01), Vector3(9, 4.5, -6.5), LAMP, 0xe8e0c8)
			_block(k, Vector3(8, 3.5, 6), PAINT, 0xb8b4a8, 1, 2.0, 2.5, 0.0, Vector2(0, 12))
		"diner":
			_block(k, Vector3(8, 4, 18), GLOSS, 0xa8aca8, 1, 1.5, 2.0)
			k.box(Vector3(-4.2, 4, -9), Vector3(4.2, 4.5, 9), GLOSS, 0x8a8e8e)
			k.box(Vector3(-3, 4.5, -8), Vector3(3, 6.0, -7.5), LAMP, 0xd84030)
		"substation":
			for i in 6:
				k.box(Vector3(-10 + (i % 3) * 8, 0, -6 + (i / 3) * 10), Vector3(-7 + (i % 3) * 8, 4, -3 + (i / 3) * 10), GLOSS, 0x6a6e6a)
			for p in [Vector2(-14, -10), Vector2(14, -10), Vector2(-14, 10), Vector2(14, 10)]:
				k.box(Vector3(p.x - 0.25, 0, p.y - 0.25), Vector3(p.x + 0.25, 9, p.y + 0.25), GLOSS, 0x6a6e6a)
			k.box(Vector3(-14.5, 8.5, -10.25), Vector3(14.5, 9, -9.75), GLOSS, 0x6a6e6a)
			k.box(Vector3(-14.5, 8.5, 9.75), Vector3(14.5, 9, 10.25), GLOSS, 0x6a6e6a)
		"mill":
			# the old mill: stone base, timber upper, a broken wheel by the race
			_block(k, Vector3(12, 5, 18), BARE, 0x6a665e, 1, 1.0, 3.0)
			_block(k, Vector3(12, 5, 18), PAINT, 0x5a4a3c, 1, 1.0, 3.0, 5.0)
			_gable_z(k, -6, 6, -9, 9, 10.0, 0x3a3634, 0.5)
			k.box(Vector3(-4, 10.5, -2), Vector3(4, 11.5, 0), BARE, 0x2a2826)                # a hole in the roof
			k.box(Vector3(6.0, -1, -3.5), Vector3(7.0, 6.0, 3.5), BARE, 0x4a3a2c)
		"drive_in":
			k.box(Vector3(-14, 4, -1), Vector3(14, 14, 0), PAINT, 0xb0aca0)
			for x in [-12.0, -4.0, 4.0, 12.0]:
				k.box(Vector3(x - 0.5, 0, 0), Vector3(x + 0.5, 14, 2), BARE, 0x5a5a56)
			_block(k, Vector3(6, 3.5, 5), PAINT, 0x8a8478, 1, 1.0, 3.0, 0.0, Vector2(0, 50))
			k.box(Vector3(-6, 10, -1.01), Vector3(-3, 12, -0.5), BARE, 0x6a5a48)              # a torn panel
		"radio_tower": _radio_tower(k)
		"station_hq": _station(k)
		"farm_m001":
			# the farmhouse from M001: grey siding, dark shingles, the porch, the chimney
			_block(k, Vector3(12, 3, 9), PAINT, 0x76766c, 1, 1.0, 2.5)
			_gable(k, -6, 6, -4.5, 4.5, 3.0, 0x2e3034)
			k.box(Vector3(-4, 0, 4.5), Vector3(1, 0.5, 6.5), BARE, 0x56473a)
			k.box(Vector3(2.5, 3, -1.5), Vector3(3.5, 7, -0.5), BARE, 0x5a5854)
			k.box(Vector3(-6.5, 0, -10), Vector3(-5.5, 1.0, 10), BARE, 0x4e3b2c)              # fence
			k.box(Vector3(-2.0, 2.5, -4.51), Vector3(-1.0, 3.0, -4.49), LAMP, 0xe0c090)        # a light left on
		"pylon":
			for p in [Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(-1.5, 1.5), Vector2(1.5, 1.5)]:
				k.box(Vector3(p.x * 0.6 - 0.25, 0, p.y * 0.6 - 0.25), Vector3(p.x * 0.6 + 0.25, 22, p.y * 0.6 + 0.25), GLOSS, 0x6a6e70)
			k.box(Vector3(-0.5, 18, -6), Vector3(0.5, 18.5, 6), GLOSS, 0x6a6e70)
			k.box(Vector3(-0.5, 21, -4), Vector3(0.5, 21.5, 4), GLOSS, 0x6a6e70)
		# --- small things (0.25 m) --------------------------------------------------------
		"car":
			k.box(Vector3(-0.9, 0.25, -2.25), Vector3(0.9, 1.0, 2.25), PAINT, 0x8a8a8a)
			k.box(Vector3(-0.75, 1.0, -1.0), Vector3(0.75, 1.5, 1.25), WIN, GLASS)
			k.box(Vector3(-0.75, 1.5, -0.75), Vector3(0.75, 1.75, 1.0), PAINT, 0x8a8a8a)
			for p in [Vector2(-0.9, -1.4), Vector2(0.9, -1.4), Vector2(-0.9, 1.4), Vector2(0.9, 1.4)]:
				k.box(Vector3(p.x - 0.25, 0, p.y - 0.4), Vector3(p.x + 0.25, 0.5, p.y + 0.4), BARE, 0x1a1a1a)
		"pickup":
			k.box(Vector3(-1.0, 0.25, -2.75), Vector3(1.0, 1.25, 2.75), PAINT, 0x4a5246)
			k.box(Vector3(-0.9, 1.25, -1.25), Vector3(0.9, 2.0, 0.5), PAINT, 0x4a5246)
			k.box(Vector3(-0.75, -0.0, -2.9), Vector3(0.75, 0.5, -2.75), LAMP, 0xe0d8b0)
		"lamp":
			k.box(Vector3(-0.125, 0, -0.125), Vector3(0.125, 6.5, 0.125), GLOSS, 0x4a4c48)
			k.box(Vector3(-0.125, 6.25, -1.5), Vector3(0.125, 6.5, 0.125), GLOSS, 0x4a4c48)
			k.box(Vector3(-0.25, 6.0, -1.75), Vector3(0.25, 6.25, -1.0), LAMP, 0xf0c080)
		"grave":
			k.box(Vector3(-0.375, 0, -0.125), Vector3(0.375, 1.0, 0.125), BARE, 0x8a8a84)
		"bush":
			k.box(Vector3(-1, 0, -1), Vector3(1, 1.25, 1), LEAF, 0x6a7058)
		# --- trees (0.5 m) ------------------------------------------------------------------
		"conifer_a":
			k.box(Vector3(-0.25, 0, -0.25), Vector3(0.25, 3, 0.25), BARE, 0x4a3a2c)
			for i in 5:
				var r := 2.5 - i * 0.45
				k.box(Vector3(-r, 2.0 + i * 2.0, -r), Vector3(r, 3.5 + i * 2.0, r), LEAF, 0x5a6e5a if i % 2 == 0 else 0x526654)
			k.box(Vector3(-0.25, 12, -0.25), Vector3(0.25, 13.5, 0.25), LEAF, 0x5a6e5a)
		"conifer_b":
			k.box(Vector3(-0.25, 0, -0.25), Vector3(0.25, 2, 0.25), BARE, 0x4a3a2c)
			for i in 4:
				var r := 2.0 - i * 0.45
				k.box(Vector3(-r, 1.5 + i * 1.75, -r), Vector3(r, 3.0 + i * 1.75, r), LEAF, 0x566a56)
		"broad_a":
			k.box(Vector3(-0.25, 0, -0.25), Vector3(0.25, 4, 0.25), BARE, 0x4e3e30)
			k.box(Vector3(-3, 3.5, -3), Vector3(3, 7.5, 3), LEAF, 0x7a8058)
			k.box(Vector3(-2, 7.5, -2), Vector3(2, 9.0, 2), LEAF, 0x80865c)
			k.box(Vector3(-3.5, 4.5, -2), Vector3(3.5, 6.5, 2), LEAF, 0x767c54)
		"broad_b":
			k.box(Vector3(-0.25, 0, -0.25), Vector3(0.25, 3, 0.25), BARE, 0x4e3e30)
			k.box(Vector3(-2.5, 2.5, -2.0), Vector3(2.0, 6.0, 2.5), LEAF, 0x7a8058)
			k.box(Vector3(-1.0, 5.5, -1.5), Vector3(2.5, 7.5, 1.5), LEAF, 0x80865c)
		# far LODs: a few boxes each
		"conifer_a_far":
			k.box(Vector3(-2.0, 2.0, -2.0), Vector3(2.0, 7.0, 2.0), LEAF, 0x566a56)
			k.box(Vector3(-1.0, 7.0, -1.0), Vector3(1.0, 12.0, 1.0), LEAF, 0x5a6e5a)
		"conifer_b_far":
			k.box(Vector3(-1.5, 1.5, -1.5), Vector3(1.5, 5.0, 1.5), LEAF, 0x566a56)
			k.box(Vector3(-0.5, 5.0, -0.5), Vector3(0.5, 8.0, 0.5), LEAF, 0x566a56)
		"broad_a_far":
			k.box(Vector3(-3, 3.5, -3), Vector3(3, 8.5, 3), LEAF, 0x7a8058)
		"broad_b_far":
			k.box(Vector3(-2.5, 2.5, -2.0), Vector3(2.0, 7.0, 2.5), LEAF, 0x7a8058)
		"bare_far":
			k.box(Vector3(-0.5, 0, -0.5), Vector3(0.5, 8, 0.5), BARE, 0x4a4038)
		"bare":
			k.box(Vector3(-0.25, 0, -0.25), Vector3(0.25, 8, 0.25), BARE, 0x4a4038)
			k.box(Vector3(0.25, 4, -0.25), Vector3(2.0, 4.5, 0.25), BARE, 0x4a4038)
			k.box(Vector3(-2.0, 6, -0.25), Vector3(-0.25, 6.5, 0.25), BARE, 0x4a4038)
			k.box(Vector3(-0.25, 5, 0.25), Vector3(0.25, 5.5, 1.75), BARE, 0x4a4038)


## The transmitter on Pine Ridge: a guyed lattice mast, 110 m, red lights.
static func _radio_tower(k: Kit) -> void:
	var h := 110.0
	for p in [Vector2(-0.75, -0.75), Vector2(0.75, -0.75), Vector2(0.0, 0.75)]:
		k.box(Vector3(p.x - 0.25, 0, p.y - 0.25), Vector3(p.x + 0.25, h, p.y + 0.25), GLOSS, 0x8a5a4a)
	var y := 0.0
	while y < h:
		k.box(Vector3(-1.0, y, -1.0), Vector3(1.0, y + 0.5, 1.0), GLOSS, 0xb8b4aa if int(y / 10.0) % 2 == 0 else 0x9a4a3a)
		y += 5.0
	for yy in [36.0, 72.0, 109.5]:
		k.box(Vector3(-0.5, yy, -0.5), Vector3(0.5, yy + 1.0, 0.5), BEACON, 0xe02010)
	for d: Vector2 in [Vector2(1, 0), Vector2(-0.5, 0.86), Vector2(-0.5, -0.86)]:
		# guy wires as a row of thin blocks to the anchors
		for i in 40:
			var t := i / 40.0
			var p := d * (2.0 + t * 46.0)
			k.box(Vector3(p.x - 0.25, h * 0.75 * (1.0 - t), p.y - 0.25), Vector3(p.x + 0.25, h * 0.75 * (1.0 - t) + 0.5, p.y + 0.25), GLOSS, 0x6a6a66)
	_block(k, Vector3(6, 3, 4), PAINT, 0x8a8a84, 1, 1.0, 3.0, 0.0, Vector2(8, -4))


## The Old Station as the town map shows it (front +Z): brick, two storeys,
## the hose tower with the antenna mast, red bay doors, the police lamp.
static func _station(k: Kit) -> void:
	_block(k, Vector3(36, 10.5, 19), BARE, BRICK, 2, 1.5, 3.2)
	k.box(Vector3(-18.25, 7, -9.75), Vector3(18.25, 7.5, 9.75), BARE, STONE)
	k.box(Vector3(-18.25, 10.5, -9.75), Vector3(18.25, 11.5, 9.75), BARE, BRICK)
	k.box(Vector3(-17.5, 10.5, -9), Vector3(17.5, 11.0, 9), BARE, 0x3a3c3e)
	for x in [-15.0, -8.8]:
		k.box(Vector3(x - 1.0, 0, 9.0), Vector3(x + 3.0, 3.5, 9.51), PAINT, 0x7a2e28)
	k.box(Vector3(-1.8, 0, 9.0), Vector3(-0.2, 2.5, 9.51), BARE, 0x4a3426)
	k.box(Vector3(-16.0, 0, -9.5), Vector3(-12.0, 15.5, -5.5), BARE, BRICK)                    # hose tower
	k.box(Vector3(-16.25, 15.0, -9.75), Vector3(-11.75, 16.0, -5.25), BARE, STONE)
	k.box(Vector3(-14.25, 16.0, -7.75), Vector3(-13.75, 25.0, -7.25), GLOSS, 0x9a9a94)          # the mast
	k.box(Vector3(-15.25, 24.5, -7.75), Vector3(-12.75, 25.0, -7.25), GLOSS, 0x9a9a94)
	k.box(Vector3(-14.5, 25.0, -8.0), Vector3(-13.5, 25.5, -7.0), BEACON, 0xe02010)
	k.box(Vector3(0.0, 3.0, 9.5), Vector3(0.5, 3.5, 10.0), LAMP, 0x5080d0)                    # police lamp
	k.box(Vector3(10, 10.5, -3), Vector3(12, 12.5, -1), GLOSS, 0x9a9a94)                     # the dish
	k.box(Vector3(-17.5, 0, 9.5), Vector3(-4.5, 0.25, 13.0), BARE, CONC)                     # the apron
