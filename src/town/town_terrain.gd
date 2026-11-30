class_name TownTerrain
extends RefCounted
## M002: the region around the town as data (no nodes), after SWQ's
## RegionTerrain (exp013): a heightfield of W x H columns (CELL m square,
## heights in STEP m), land cover, roads, water, plus the placements of every
## building, tree and street lamp that TownMesher / TownScene draw.
##
## The layout is authored (the river's course, Wren Lake, Pine Ridge, the
## street grid, Route 9, the railway, the county lanes, farms and remote
## places) with procedural detail (FastNoiseLite hills and woods, field
## patterns, house lots). Deterministic: the same build every time.
## World space: metres, x east, z south, y up; the map's corner is (0, 0).

const CELL := 5.0
const W := 600                ## 3.0 km
const H := 480                ## 2.4 km
const STEP := 0.5
const SEED := 1991

# land cover
const C_GRASS := 0
const C_MEADOW := 1
const C_FOREST := 2
const C_FIELD := 3
const C_SAND := 4
const C_ROCK := 5
const C_PAVED := 6
const C_YARD := 7
const C_PARK := 8
const C_DIRT := 9
const C_QUARRY := 10
const C_LOT := 11
const C_MARSH := 12

# roads
const R_NONE := 0
const R_LANE := 1
const R_STREET := 2
const R_MAIN := 3
const R_RAIL := 4

## The river from the northern hills to the south edge (metres).
const RIVER := [Vector2(1160, -20), Vector2(1130, 260), Vector2(1060, 560), Vector2(1075, 820), Vector2(1095, 1000),
	Vector2(1085, 1180), Vector2(1050, 1380), Vector2(985, 1560), Vector2(1000, 1800), Vector2(1140, 2080), Vector2(1260, 2420)]
const LAKE_C := Vector2(2380, 560)
const LAKE_R := Vector2(320, 190)
const LAKE_LEVEL := 21.0
const RIDGE := Vector2(2650, 210)
const TOWER_POS := Vector2(2640, 240)
const QUARRY := Vector2(330, 1930)
const TOWN := Rect2(1060, 960, 960, 860)      ## flattened town plain
const FARM_M001 := Vector2(470, 470)
const STATION := Vector2(1600, 1228)          ## The Old Station (centre), front on Main Street

const AVENUES := [1150, 1250, 1350, 1450, 1550, 1650, 1750, 1850, 1950]
const STREETS := [1050, 1150, 1250, 1350, 1450]
const MAIN_Z := 1250

## Polylines: [kind, points]
const ROADS := [
	[R_MAIN, [Vector2(-20, 1205), Vector2(300, 1215), Vector2(620, 1250), Vector2(1150, 1250)]],          # Main St west, the bridge
	[R_MAIN, [Vector2(1950, 1250), Vector2(2500, 1300), Vector2(3020, 1340)]],                               # east county road
	[R_MAIN, [Vector2(1750, 2420), Vector2(1750, 1450)]],                                                    # Route 9 south
	[R_MAIN, [Vector2(1750, 1050), Vector2(1800, 900), Vector2(1900, 650), Vector2(1960, 300), Vector2(2010, -20)]], # Route 9 north
	[R_LANE, [Vector2(620, 1250), Vector2(560, 1000), Vector2(520, 760), Vector2(470, 520)]],                 # to the farmhouse (M001)
	[R_LANE, [Vector2(1900, 650), Vector2(2060, 690), Vector2(2120, 650)]],                                  # to the lake cabins
	[R_LANE, [Vector2(1960, 330), Vector2(2200, 300), Vector2(2450, 250), Vector2(2620, 250)]],               # up Pine Ridge
	[R_LANE, [Vector2(1350, 1800), Vector2(1260, 2050), Vector2(1100, 2420)]],                               # south lane
	[R_LANE, [Vector2(620, 1250), Vector2(560, 1500), Vector2(450, 1800), Vector2(330, 1900)]],               # to the quarry
	[R_LANE, [Vector2(2500, 1300), Vector2(2560, 1600), Vector2(2560, 1900), Vector2(2200, 2150)]],
	[R_LANE, [Vector2(2500, 1300), Vector2(2800, 1060), Vector2(3020, 1000)]],
	[R_LANE, [Vector2(1750, 1900), Vector2(1550, 2050), Vector2(1500, 2420)]],
	[R_LANE, [Vector2(300, 1215), Vector2(280, 1400), Vector2(160, 1700)]],
	[R_LANE, [Vector2(1750, 2150), Vector2(2150, 2150)]],
	[R_LANE, [Vector2(1130, 1050), Vector2(1090, 990)]],                                                     # to the old mill
	[R_LANE, [Vector2(1150, 1050), Vector2(1000, 700), Vector2(900, 320)]],                                  # the north woods road
	[R_LANE, [Vector2(2150, 1750), Vector2(2240, 1790)]],                                                    # the drive-in
	[R_LANE, [Vector2(620, 1250), Vector2(760, 2050), Vector2(820, 2250)]],
	[R_LANE, [Vector2(1950, 1250), Vector2(2100, 1240)]],
]
const RAIL := [Vector2(-20, 1700), Vector2(900, 1630), Vector2(1300, 1565), Vector2(2000, 1540), Vector2(3020, 1480)]

var height := PackedInt32Array()
var cover := PackedByteArray()
var field := PackedByteArray()
var road := PackedByteArray()
var water := PackedInt32Array()       ## water surface (steps), 0 = dry
var waterkind := PackedByteArray()    ## 1 river, 2 lake
## [prototype, position (m), yaw (rad), tint Color, seed 0..1]
var buildings := []
## [prototype, position, scale, yaw, tint]
var trees := []
## street lamp positions
var lamps := PackedVector3Array()
## [name, position, caption]
var places := []
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _river_d := PackedFloat32Array()  ## distance to the river centreline (m)
var _lake_d := PackedFloat32Array()
var _occupied := {}                   ## cell -> true (buildings, so trees keep off)

static var _shared: TownTerrain


static func shared() -> TownTerrain:
	if _shared == null:
		_shared = TownTerrain.new()
		_shared.build()
	return _shared


static func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < W and c.y < H


static func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


func idx(c: Vector2i) -> int:
	return c.y * W + c.x


## Ground height (m) at a world point.
func ground_at(p: Vector2) -> float:
	var c := cell_of(p)
	c.x = clampi(c.x, 0, W - 1)
	c.y = clampi(c.y, 0, H - 1)
	return height[idx(c)] * STEP


func build() -> void:
	_rng.seed = SEED
	_noise.seed = SEED
	_noise.frequency = 0.0022
	_noise.fractal_octaves = 4
	var n := W * H
	height.resize(n)
	cover.resize(n)
	field.resize(n)
	road.resize(n)
	water.resize(n)
	waterkind.resize(n)
	_distances()
	_heights()
	_water()
	_cover()
	_roads()
	_places()
	_town()
	_farms()
	_remote()
	_forest_trees()


# --- distances --------------------------------------------------------------------------

func _distances() -> void:
	# the river: distance to its centreline, by a coarse polyline sweep per cell
	_river_d.resize(W * H)
	_lake_d.resize(W * H)
	for y in H:
		for x in W:
			var p := Vector2((x + 0.5) * CELL, (y + 0.5) * CELL)
			_river_d[y * W + x] = _poly_dist(p, RIVER)
			var q := (p - LAKE_C) / LAKE_R
			var wobble := _noise.get_noise_2d(p.x * 3.0, p.y * 3.0) * 55.0 + 25.0 * sin(atan2(q.y, q.x) * 3.0 + 0.7)
			_lake_d[y * W + x] = (q.length() - 1.0) * minf(LAKE_R.x, LAKE_R.y) + wobble


static func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _poly_dist(p: Vector2, pts: Array, cap := 400.0) -> float:
	var best := cap
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		# cheap reject on the bounding box
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(best, best)
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(best, best)
		if p.x < lo.x or p.y < lo.y or p.x > hi.x or p.y > hi.y:
			continue
		best = minf(best, _seg(p, a, b))
	return best


## River surface level (m) along its course: 15 m in the hills, 4 m in the south.
func river_level(p: Vector2) -> float:
	return lerpf(15.0, 4.0, clampf(p.y / 2400.0, 0.0, 1.0))


# --- heights -------------------------------------------------------------------------------

func _heights() -> void:
	var ridge_noise := FastNoiseLite.new()
	ridge_noise.seed = SEED + 3
	ridge_noise.frequency = 0.006
	for y in H:
		for x in W:
			var i := y * W + x
			var p := Vector2((x + 0.5) * CELL, (y + 0.5) * CELL)
			var hills := _noise.get_noise_2dv(p) * 9.0 + ridge_noise.get_noise_2dv(p) * 2.0
			var h := 11.0 + hills
			h += 24.0 * smoothstep(1000.0, 80.0, p.y) * (0.6 + 0.4 * smoothstep(0.0, 900.0, absf(p.x - 1100.0)))
			h += 38.0 * exp(-pow(p.distance_to(RIDGE) / 420.0, 2.0))
			h += 16.0 * exp(-pow(p.distance_to(Vector2(250, 2050)) / 520.0, 2.0))
			h += 6.0 * smoothstep(1900.0, 2400.0, p.y) * smoothstep(1300.0, 2200.0, p.x)
			# the town plain
			var tr := TOWN.grow(-40.0)
			var dx := maxf(maxf(tr.position.x - p.x, 0.0), p.x - tr.end.x)
			var dz := maxf(maxf(tr.position.y - p.y, 0.0), p.y - tr.end.y)
			var dt := Vector2(dx, dz).length()
			var flat := 9.5 + 1.5 * smoothstep(1100.0, 2000.0, p.x)
			h = lerpf(flat, h, smoothstep(0.0, 160.0, dt))
			# the river valley
			var rd: float = _river_d[i]
			var rl := river_level(p)
			h = lerpf(rl + 1.5, h, smoothstep(30.0, 260.0, rd))
			if rd < 14.0:
				h = rl - 1.5 - 1.0 * (1.0 - rd / 14.0)
			# Wren Lake
			var ld: float = _lake_d[i]
			if ld < 0.0:
				h = LAKE_LEVEL - 1.0 - minf(-ld * 0.06, 5.0)
			elif ld < 90.0:
				h = lerpf(LAKE_LEVEL + 0.6, maxf(h, LAKE_LEVEL + 0.6), smoothstep(0.0, 90.0, ld))
			# the old quarry: a stepped pit
			var qd := p.distance_to(QUARRY)
			if qd < 120.0:
				h -= floorf((120.0 - qd) / 25.0) * 3.0
			height[i] = maxi(roundi(h / STEP), 1)


func _water() -> void:
	for y in H:
		for x in W:
			var i := y * W + x
			var p := Vector2((x + 0.5) * CELL, (y + 0.5) * CELL)
			if _river_d[i] < 14.0:
				water[i] = roundi(river_level(p) / STEP)
				waterkind[i] = 1
			elif _lake_d[i] < 0.0:
				water[i] = roundi(LAKE_LEVEL / STEP)
				waterkind[i] = 2
	# the mill pond above the old weir
	for y in H:
		for x in W:
			var p := Vector2((x + 0.5) * CELL, (y + 0.5) * CELL)
			if Vector2((p.x - 1080.0) / 60.0, (p.y - 930.0) / 40.0).length() < 1.0:
				var i := y * W + x
				water[i] = roundi((river_level(Vector2(1080, 940)) + 0.5) / STEP)
				height[i] = mini(height[i], water[i] - 3)
				waterkind[i] = 1


# --- land cover --------------------------------------------------------------------------

func _forest_mask(p: Vector2) -> float:
	## 0..1, > 0.5 = woods
	var f := _noise.get_noise_2d(p.x * 1.6 + 500.0, p.y * 1.6) * 0.5 + 0.5
	var w := 0.0
	w = maxf(w, smoothstep(950.0, 500.0, p.y))                                     # the northern woods
	w = maxf(w, smoothstep(520.0, 300.0, p.distance_to(Vector2(520, 650))))         # round the farmhouse
	w = maxf(w, smoothstep(700.0, 350.0, p.distance_to(RIDGE)))
	w = maxf(w, smoothstep(460.0, 260.0, p.distance_to(Vector2(200, 1500))))
	w = maxf(w, smoothstep(300.0, 150.0, p.distance_to(Vector2(2850, 2250))))
	w = maxf(w, smoothstep(260.0, 140.0, p.distance_to(Vector2(1400, 2250))))
	return w * (0.55 + 0.7 * f)


func _cover() -> void:
	var fnoise := FastNoiseLite.new()
	fnoise.seed = SEED + 9
	fnoise.frequency = 0.004
	for y in H:
		for x in W:
			var i := y * W + x
			var p := Vector2((x + 0.5) * CELL, (y + 0.5) * CELL)
			var c := C_GRASS if fnoise.get_noise_2dv(p) > -0.1 else C_MEADOW
			if _forest_mask(p) > 0.62 and not TOWN.grow(-20.0).has_point(p):
				c = C_FOREST
			elif not TOWN.grow(60.0).has_point(p) and p.distance_to(FARM_M001) > 90.0:
				# farmland: rectangular fields along the grid of the land survey
				var fx := floori((p.x + 37.0 * sin(p.y * 0.002)) / 170.0)
				var fz := floori((p.y + 29.0 * sin(p.x * 0.003)) / 130.0)
				var hsh := VoxelMesher.hash3(fx, fz, 7)
				if hsh < 0.72 and p.y > 900.0:
					c = C_FIELD
					field[i] = int(VoxelMesher.hash3(fx, fz, 11) * 5.99)
			var rd: float = _river_d[i]
			if rd < 22.0 and waterkind[i] == 0:
				c = C_SAND if VoxelMesher.hash3(x, y, 2) > 0.4 else C_MARSH
			if _lake_d[i] >= 0.0 and _lake_d[i] < 14.0:
				c = C_SAND
			if p.distance_to(QUARRY) < 125.0:
				c = C_QUARRY
			if p.distance_to(RIDGE) < 90.0 or (height[i] * STEP > 52.0):
				c = C_ROCK
			if p.distance_to(FARM_M001) < 60.0:
				c = C_GRASS
			cover[i] = c


func _stamp_road(pts: Array, kind: int, width: float) -> void:
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var len := a.distance_to(b)
		var steps := int(len / (CELL * 0.4)) + 1
		for s in steps + 1:
			var p := a.lerp(b, float(s) / steps)
			var r := int(ceil(width * 0.5 / CELL))
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var c := cell_of(p) + Vector2i(dx, dy)
					if not in_bounds(c):
						continue
					var cp := (Vector2(c) + Vector2(0.5, 0.5)) * CELL
					if _seg(cp, a, b) > width * 0.5:
						continue
					var i := idx(c)
					if water[i] > 0 and kind != R_RAIL:
						# a bridge: the road sits on the water's level + 2 m
						height[i] = water[i] + 4
						water[i] = 0
						waterkind[i] = 0
					if road[i] < kind or kind == R_RAIL:
						road[i] = kind


func _roads() -> void:
	# the town grid
	for x: int in AVENUES:
		_stamp_road([Vector2(x, 1000), Vector2(x, 1500)], R_STREET, 9.0)
	for z: int in STREETS:
		_stamp_road([Vector2(1150, z), Vector2(1950, z)], R_MAIN if z == MAIN_Z else R_STREET, 13.0 if z == MAIN_Z else 9.0)
	for r in ROADS:
		_stamp_road(r[1], r[0], 11.0 if r[0] == R_MAIN else 6.0)
	_stamp_road(RAIL, R_RAIL, 6.0)
	# roads level out the ground they cross a little (no steps under a street)
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			var i := y * W + x
			if road[i] == R_STREET or road[i] == R_MAIN:
				if TOWN.has_point(Vector2(x * CELL, y * CELL)):
					cover[i] = C_PAVED


# --- placements -------------------------------------------------------------------------------

func _place(proto: String, p: Vector2, yaw: float, tint := Color(0.5, 0.5, 0.5), seed := -1.0, foot := Vector2(10, 10)) -> void:
	var y := _min_ground(p, foot)
	buildings.append([proto, Vector3(p.x, y, p.y), yaw, tint, _rng.randf() if seed < 0.0 else seed])
	var r := int(ceil(maxf(foot.x, foot.y) * 0.5 / CELL))
	var c0 := cell_of(p)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			_occupied[c0 + Vector2i(dx, dy)] = true


func _min_ground(p: Vector2, foot: Vector2) -> float:
	var lo := INF
	for o: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2.ZERO]:
		lo = minf(lo, ground_at(p + o * foot))
	return lo


## Flattens the ground under a footprint to its lowest corner (a lot).
func _level(p: Vector2, foot: Vector2, c := -1) -> void:
	var y := roundi(_min_ground(p, foot) / STEP)
	var a := cell_of(p - foot * 0.5)
	var b := cell_of(p + foot * 0.5)
	for cy in range(a.y, b.y + 1):
		for cx in range(a.x, b.x + 1):
			var cc := Vector2i(cx, cy)
			if in_bounds(cc) and water[idx(cc)] == 0:
				height[idx(cc)] = y
				if c >= 0 and road[idx(cc)] == R_NONE:
					cover[idx(cc)] = c


const HOUSE_TINTS := [Color(0.5, 0.5, 0.48), Color(0.55, 0.52, 0.44), Color(0.42, 0.46, 0.48), Color(0.48, 0.5, 0.42),
	Color(0.56, 0.5, 0.4), Color(0.44, 0.36, 0.32), Color(0.52, 0.52, 0.5), Color(0.4, 0.44, 0.4), Color(0.58, 0.56, 0.5)]


func _tint() -> Color:
	return HOUSE_TINTS[_rng.randi() % HOUSE_TINTS.size()]


func _town() -> void:
	var houses := ["house_a", "house_b", "house_c", "house_d", "house_a", "house_e"]
	for bx in AVENUES.size() - 1:
		for bz in STREETS.size() - 1:
			var x0: float = AVENUES[bx]
			var z0: float = STREETS[bz]
			var blk := Rect2(x0 + 6, z0 + 6, 88, 88)
			var centre := blk.get_center()
			var kind := _block_kind(centre)
			match kind:
				"square":
					_place("town_hall", Vector2(centre.x, z0 + 30), PI, Color(0.5, 0.5, 0.5), 0.3, Vector2(34, 22))
					_level(Vector2(centre.x, z0 + 30), Vector2(40, 30), C_PAVED)
					for i in 6:
						trees.append(["broad_a", Vector3(blk.position.x + 10 + i * 14, ground_at(centre), z0 + 70), 0.9, i * 1.3, Color(0.5, 0.48, 0.3)])
					_cover_rect(Rect2(x0 + 6, z0 + 50, 88, 44), C_PARK)
				"church":
					_place("church", Vector2(x0 + 30, z0 + 40), PI * 0.5, Color(0.55, 0.53, 0.5), 0.2, Vector2(16, 34))
					_cover_rect(Rect2(x0 + 6, z0 + 6, 50, 88), C_PARK)
					_houses_along(blk, houses, [1, 2], 22.0)
				"downtown":
					_shops_along(blk, z0 < MAIN_Z)
					_houses_along(blk, houses, [0, 2] if z0 < MAIN_Z else [1, 2], 22.0)
				"station":
					_place("station_hq", STATION, 0.0, Color(0.5, 0.5, 0.5), 0.99, Vector2(38, 21))
					_level(STATION, Vector2(44, 26), C_LOT)
					_shops_along(Rect2(blk.position.x, blk.position.y, 42, blk.size.y), true)
					_houses_along(blk, houses, [0], 22.0)
				"school":
					_place("school", Vector2(centre.x + 10, centre.y - 22), 0.0, Color(0.5, 0.5, 0.5), 0.4, Vector2(64, 22))
					_level(Vector2(centre.x + 10, centre.y - 22), Vector2(70, 30), C_LOT)
					_cover_rect(Rect2(x0 - 92, z0 + 6, 186, 88).intersection(Rect2(x0 - 92, z0 + 40, 90, 54)), C_PARK)
				"park":
					_cover_rect(blk, C_PARK)
					for i in 10:
						var p := blk.position + Vector2(_rng.randf() * blk.size.x, _rng.randf() * blk.size.y)
						trees.append(["broad_b", Vector3(p.x, ground_at(p), p.y), 0.8 + _rng.randf() * 0.4, _rng.randf() * TAU, _autumn()])
				_:
					_cover_rect(blk, C_YARD)
					_houses_along(blk, houses, [0, 1, 2, 3], 21.0)
	# street lamps along every town street, cars parked on Main Street
	for x: int in AVENUES:
		var z := 1010.0
		while z < 1495.0:
			lamps.append(Vector3(x + 6.0, ground_at(Vector2(x + 6, z)), z))
			z += 38.0
	for zz: int in STREETS:
		var x := 1160.0
		while x < 1945.0:
			var off := 8.0 if zz == MAIN_Z else 6.0
			lamps.append(Vector3(x, ground_at(Vector2(x, zz + off)), zz + off))
			if zz == MAIN_Z:
				lamps.append(Vector3(x + 19.0, ground_at(Vector2(x + 19, zz - off)), zz - off))
			x += 38.0
	for i in 26:
		var x := 1170.0 + _rng.randf() * 760.0
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		buildings.append(["car", Vector3(x, ground_at(Vector2(x, MAIN_Z)), MAIN_Z + side * 4.6), PI * 0.5 + (PI if side < 0 else 0.0), _car_tint(), 0.0])
	for i in 40:
		var x: float = AVENUES[_rng.randi() % AVENUES.size()] + (-3.3 if _rng.randf() < 0.5 else 3.3)
		var z := 1020.0 + _rng.randf() * 460.0
		buildings.append(["car", Vector3(x, ground_at(Vector2(x, z)), z), 0.0 if _rng.randf() < 0.5 else PI, _car_tint(), 0.0])
	# hospital, depot, industry, water tower, gas station, diner
	_place("hospital", Vector2(1770, 965), 0.0, Color(0.55, 0.55, 0.52), 0.5, Vector2(56, 40))
	_level(Vector2(1770, 965), Vector2(64, 46), C_LOT)
	_place("depot", Vector2(1420, 1530), 0.0, Color(0.5, 0.42, 0.36), 0.3, Vector2(24, 10))
	_place("grain_elevator", Vector2(1530, 1600), 0.0, Color(0.5, 0.5, 0.5), 0.2, Vector2(24, 14))
	_place("factory", Vector2(1260, 1660), 0.0, Color(0.48, 0.44, 0.4), 0.35, Vector2(44, 30))
	_level(Vector2(1260, 1660), Vector2(70, 50), C_LOT)
	_place("warehouse", Vector2(1380, 1650), PI * 0.5, Color(0.46, 0.48, 0.5), 0.2, Vector2(22, 32))
	_place("warehouse", Vector2(1650, 1630), 0.0, Color(0.5, 0.46, 0.4), 0.2, Vector2(32, 22))
	_place("water_tower", Vector2(1880, 1520), 0.0, Color(0.55, 0.55, 0.52), 0.0, Vector2(10, 10))
	_place("gas_station", Vector2(1780, 1480), PI * 0.5, Color(0.5, 0.5, 0.5), 0.7, Vector2(20, 16))
	_place("diner", Vector2(1720, 1520), PI * 0.5, Color(0.55, 0.5, 0.45), 0.8, Vector2(10, 18))
	_place("substation", Vector2(1160, 1760), 0.0, Color(0.5, 0.5, 0.5), 0.0, Vector2(30, 24))
	_cover_rect(Rect2(1100, 1580, 600, 200), C_LOT, true)


func _car_tint() -> Color:
	return [Color(0.4, 0.4, 0.38), Color(0.26, 0.28, 0.32), Color(0.45, 0.24, 0.2), Color(0.25, 0.32, 0.4),
		Color(0.6, 0.6, 0.58), Color(0.35, 0.4, 0.3), Color(0.5, 0.45, 0.35)][_rng.randi() % 7]


func _autumn() -> Color:
	return [Color(0.44, 0.48, 0.3), Color(0.5, 0.46, 0.26), Color(0.58, 0.42, 0.22), Color(0.5, 0.3, 0.2),
		Color(0.42, 0.46, 0.32), Color(0.56, 0.5, 0.28)][_rng.randi() % 6]


func _cover_rect(r: Rect2, c: int, only_open := false) -> void:
	var a := cell_of(r.position)
	var b := cell_of(r.end)
	for cy in range(a.y, b.y + 1):
		for cx in range(a.x, b.x + 1):
			var cc := Vector2i(cx, cy)
			if in_bounds(cc) and road[idx(cc)] == R_NONE and water[idx(cc)] == 0:
				if only_open and cover[idx(cc)] == C_FOREST:
					continue
				cover[idx(cc)] = c


func _block_kind(c: Vector2) -> String:
	if Rect2(1450, 1150, 100, 100).has_point(c):
		return "square"
	if Rect2(1550, 1150, 100, 100).has_point(c):
		return "station"
	if Rect2(1350, 1050, 100, 100).has_point(c):
		return "church"
	if Rect2(1250, 1350, 100, 100).has_point(c):
		return "school"
	if Rect2(1650, 1050, 100, 100).has_point(c) or Rect2(1150, 1150, 100, 100).has_point(c):
		return "park"
	if (c.y > 1150 and c.y < 1350) and c.x > 1250 and c.x < 1850:
		return "downtown"
	return "houses"


## Houses round a block: sides 0 north, 1 south, 2 west, 3 east.
func _houses_along(blk: Rect2, protos: Array, sides: Array, lot: float) -> void:
	for side: int in sides:
		var horizontal := side < 2
		var length := blk.size.x if horizontal else blk.size.y
		var n := int(length / lot)
		for k in n:
			var t := (k + 0.5) * length / n
			var p: Vector2
			var yaw: float
			match side:
				0:
					p = Vector2(blk.position.x + t, blk.position.y + 10.0)
					yaw = 0.0
				1:
					p = Vector2(blk.position.x + t, blk.end.y - 10.0)
					yaw = PI
				2:
					p = Vector2(blk.position.x + 10.0, blk.position.y + t)
					yaw = PI * 0.5
				_:
					p = Vector2(blk.end.x - 10.0, blk.position.y + t)
					yaw = -PI * 0.5
			if not horizontal and (t < 22.0 or t > length - 22.0):
				continue
			if _occupied.has(cell_of(p)):
				continue
			if _rng.randf() < 0.1:
				continue                          # an empty lot
			var proto: String = protos[_rng.randi() % protos.size()]
			_place(proto, p, yaw + (0.0 if _rng.randf() < 0.85 else 0.04), _tint(), -1.0, Vector2(12, 12))
			# a backyard tree now and then
			if _rng.randf() < 0.55:
				var back := p + Vector2(sin(yaw), cos(yaw)) * 0.0 + (blk.get_center() - p).normalized() * 16.0
				trees.append(["broad_a" if _rng.randf() < 0.6 else "conifer_b", Vector3(back.x, ground_at(back), back.y), 0.6 + _rng.randf() * 0.4, _rng.randf() * TAU, _autumn()])


func _shops_along(blk: Rect2, north_of_main: bool) -> void:
	var z := blk.end.y - 9.0 if north_of_main else blk.position.y + 9.0
	var yaw := PI if north_of_main else 0.0
	var x := blk.position.x + 6.0
	var shops := ["shop_a", "shop_b", "shop_c", "shop_a", "shop_b"]
	while x < blk.end.x - 6.0:
		var proto: String = shops[_rng.randi() % shops.size()]
		var w := {"shop_a": 11.0, "shop_b": 9.0, "shop_c": 13.0}[proto] as float
		var p := Vector2(x + w * 0.5, z)
		if not _occupied.has(cell_of(p)):
			_place(proto, p, yaw, [Color(0.5, 0.4, 0.34), Color(0.52, 0.5, 0.44), Color(0.44, 0.44, 0.42), Color(0.56, 0.48, 0.4)][_rng.randi() % 4],
				-1.0, Vector2(w, 14))
		x += w + 0.5
	_cover_rect(Rect2(blk.position.x, z - 10.0, blk.size.x, 20.0), C_PAVED)


func _farms() -> void:
	var farms := [Vector2(2300, 1160), Vector2(2720, 1460), Vector2(2560, 1980), Vector2(2120, 2180), Vector2(1560, 2080),
		Vector2(880, 2030), Vector2(620, 1560), Vector2(300, 1340), Vector2(760, 2290), Vector2(2840, 1080),
		Vector2(1920, 1980), Vector2(2380, 1560), Vector2(2900, 1800), Vector2(1300, 2300)]
	for i in farms.size():
		var f: Vector2 = farms[i]
		var yaw := _rng.randf_range(-0.3, 0.3) + (PI * 0.5 if i % 2 else 0.0)
		var rot := Transform2D(yaw, Vector2.ZERO)
		_level(f, Vector2(70, 60), C_DIRT)
		_place("farmhouse", f + rot * Vector2(-18, -10), yaw, [Color(0.6, 0.6, 0.56), Color(0.55, 0.5, 0.42), Color(0.5, 0.52, 0.5)][i % 3], -1.0, Vector2(12, 12))
		_place("barn", f + rot * Vector2(16, 6), yaw + PI * 0.5, [Color(0.46, 0.26, 0.22), Color(0.42, 0.3, 0.26), Color(0.5, 0.48, 0.44)][i % 3], -1.0, Vector2(16, 22))
		if i % 3 != 2:
			_place("silo", f + rot * Vector2(30, -12), 0.0, Color(0.55, 0.55, 0.52), 0.0, Vector2(6, 6))
		_place("shed", f + rot * Vector2(-2, 22), yaw, Color(0.45, 0.42, 0.38), 0.0, Vector2(7, 6))
		for k in 5:
			var t := f + rot * Vector2(-40 + k * 6, -32 + _rng.randf() * 4)
			trees.append(["broad_a", Vector3(t.x, ground_at(t), t.y), 0.8 + _rng.randf() * 0.5, _rng.randf() * TAU, _autumn()])
	# lone houses along the lanes and roads
	for r in ROADS:
		if r[0] != R_LANE:
			continue
		var pts: Array = r[1]
		for k in pts.size() - 1:
			if _rng.randf() < 0.45:
				var a: Vector2 = pts[k]
				var b: Vector2 = pts[k + 1]
				var mid := a.lerp(b, 0.5)
				var nrm := (b - a).normalized().orthogonal() * 24.0
				var p := mid + nrm
				if TOWN.has_point(p) or _occupied.has(cell_of(p)) or water[idx(cell_of(p).clamp(Vector2i.ZERO, Vector2i(W - 1, H - 1)))] > 0:
					continue
				_level(p, Vector2(20, 20), C_YARD)
				_place(["house_a", "house_c", "trailer", "farmhouse"][_rng.randi() % 4], p, (b - a).angle() + PI * 0.5, _tint(), -1.0, Vector2(14, 14))


func _remote() -> void:
	# the farmhouse of M001, in its clearing in the western woods
	_level(FARM_M001, Vector2(50, 50), C_GRASS)
	_place("farm_m001", FARM_M001, 0.0, Color(0.5, 0.5, 0.5), 0.6, Vector2(16, 16))
	_place("shed", FARM_M001 + Vector2(16, -10), 0.0, Color(0.42, 0.42, 0.4), 0.0, Vector2(6, 5))
	_place("pickup", FARM_M001 + Vector2(-6, 14), 0.4, Color(0.5, 0.5, 0.5), 0.0, Vector2(6, 3))
	# Wren Lake: cabins and the boathouse on the west shore
	for i in 4:
		var a := PI * (0.85 + i * 0.12)
		var p := LAKE_C + Vector2(cos(a) * (LAKE_R.x + 40.0), sin(a) * (LAKE_R.y + 40.0))
		_level(p, Vector2(14, 14), C_GRASS)
		_place("cabin", p, a + PI * 0.5, Color(0.42, 0.34, 0.28), -1.0, Vector2(10, 10))
	_place("boathouse", LAKE_C + Vector2(-LAKE_R.x - 6.0, 30.0), PI * 0.5, Color(0.4, 0.33, 0.27), 0.0, Vector2(8, 10))
	# the transmitter on Pine Ridge
	_level(TOWER_POS, Vector2(30, 30), C_ROCK)
	_place("radio_tower", TOWER_POS, 0.0, Color(0.5, 0.5, 0.5), 0.5, Vector2(16, 16))
	_place("shed", TOWER_POS + Vector2(14, 6), 0.0, Color(0.45, 0.45, 0.42), 0.0, Vector2(6, 5))
	# the old mill and its weir
	_place("mill", Vector2(1112, 965), PI * 0.5, Color(0.46, 0.42, 0.38), 0.97, Vector2(14, 20))
	# the chapel and cemetery on the east road
	_level(Vector2(2120, 1210), Vector2(60, 40), C_PARK)
	_place("chapel", Vector2(2110, 1205), PI * 0.5, Color(0.6, 0.58, 0.54), 0.1, Vector2(10, 16))
	for i in 30:
		var p := Vector2(2128 + (i % 6) * 4.0, 1190 + (i / 6) * 5.0)
		buildings.append(["grave", Vector3(p.x, ground_at(p), p.y), 0.0, Color(0.5, 0.5, 0.5), 0.0])
	# the closed drive-in
	_level(Vector2(2280, 1800), Vector2(110, 90), C_LOT)
	_place("drive_in", Vector2(2280, 1760), 0.0, Color(0.5, 0.5, 0.5), 0.0, Vector2(30, 6))
	# the Holloway place: an empty house in the north woods
	_level(Vector2(900, 300), Vector2(30, 30), C_MEADOW)
	_place("house_d", Vector2(900, 300), 0.3, Color(0.36, 0.36, 0.34), 0.0, Vector2(12, 12))
	# the quarry's crusher shed
	_place("warehouse", QUARRY + Vector2(90, -110), 0.4, Color(0.5, 0.48, 0.44), 0.0, Vector2(30, 20))
	# power pylons from the east to the substation
	var a := Vector2(3000, 900)
	var b := Vector2(1160, 1740)
	var n := int(a.distance_to(b) / 120.0)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		buildings.append(["pylon", Vector3(p.x, ground_at(p), p.y), (b - a).angle(), Color(0.5, 0.5, 0.5), 0.0])


func _places() -> void:
	places = [
		["station", Vector3(STATION.x, 0, STATION.y), "The Old Station  -  our headquarters"],
		["farm", Vector3(FARM_M001.x, 0, FARM_M001.y), "The farmhouse  (M001)"],
		["lake", Vector3(LAKE_C.x, 0, LAKE_C.y), "Wren Lake"],
		["tower", Vector3(TOWER_POS.x, 0, TOWER_POS.y), "Pine Ridge transmitter"],
		["town_hall", Vector3(1500, 0, 1180), "Town hall"],
		["church", Vector3(1380, 0, 1090), "St. Brendan's"],
		["hospital", Vector3(1770, 0, 965), "County hospital"],
		["school", Vector3(1310, 0, 1378), "Consolidated school"],
		["mill", Vector3(1110, 0, 960), "The old mill"],
		["quarry", Vector3(QUARRY.x, 0, QUARRY.y), "Harmon quarry  (closed)"],
		["drive_in", Vector3(2280, 0, 1780), "Starlite drive-in  (closed)"],
		["chapel", Vector3(2120, 0, 1205), "Chapel and cemetery"],
		["holloway", Vector3(900, 0, 300), "The Holloway place"],
		["depot", Vector3(1420, 0, 1530), "Rail depot"],
		["factory", Vector3(1260, 0, 1660), "Cannery"],
	]
	for p in places:
		var v: Vector3 = p[1]
		v.y = ground_at(Vector2(v.x, v.z))
		p[1] = v


func _forest_trees() -> void:
	var protos := ["conifer_a", "conifer_b", "broad_a", "broad_b", "conifer_a", "bare"]
	var spacing := 10.5
	var y := 0.0
	while y < H * CELL:
		var x := 0.0
		while x < W * CELL:
			var p := Vector2(x + _rng.randf() * spacing, y + _rng.randf() * spacing)
			var c := cell_of(p)
			if in_bounds(c):
				var i := idx(c)
				var cv := cover[i]
				var dense := cv == C_FOREST
				var lone := (cv == C_GRASS or cv == C_MEADOW) and _rng.randf() < 0.012
				var hedge := cv == C_FIELD and (fmod(p.x + 37.0 * sin(p.y * 0.002), 170.0) < 6.0) and _rng.randf() < 0.25
				var bank := cv == C_MARSH and _rng.randf() < 0.3
				if (dense or lone or hedge or bank) and road[i] == R_NONE and water[i] == 0 and not _occupied.has(c):
					var north := p.y < 900.0 or p.distance_to(RIDGE) < 700.0
					var proto: String = protos[_rng.randi() % protos.size()]
					if north and _rng.randf() < 0.55:
						proto = "conifer_a" if _rng.randf() < 0.6 else "conifer_b"
					var tint := _autumn() if not proto.begins_with("conifer") else Color(0.42, 0.46, 0.4).lerp(Color(0.36, 0.42, 0.38), _rng.randf())
					trees.append([proto, Vector3(p.x, ground_at(p), p.y), 0.75 + _rng.randf() * 0.55, _rng.randf() * TAU, tint])
			x += spacing
		y += spacing
