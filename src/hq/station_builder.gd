class_name StationBuilder
extends RefCounted
## M002: fills WorldVoxels (0.1 m) with The Old Station from StationLayout:
## a brick shell with stone bands and a parapet, three storeys (basement
## under the east wing only), the hose tower, engine bay doors, steel
## municipal windows, interior walls painted two-tone (dado and upper wall),
## floors per room, two stairs, the fire-pole hole, holding cells with bars,
## the cornice lettering and a 1958 cornerstone. Props, figures, lights and
## the roof antenna are separate (StationProps, StationLighting).

const W := preload("res://src/world/world_voxels.gd")
const L := preload("res://src/hq/station_layout.gd")

const BRICK_COL := 0x6e4638
const BRICK_PAINTED := 0x8c8878
const STONE_COL := 0x9a958a
const PLINTH_COL := 0x56544e
const CEILING := 0x8e8c82
const STEEL_FRAME := 0x3a4038
const SILL := 0x8a857a
const GLASS_COL := 0x5e6e78
const BAY_RED := 0x6a2e28
const BAY_RED2 := 0x5a2622
const DOOR_WOOD := 0x4a3426
const SOIL_DARK := 0x241f1a
const TRIM_WOOD := 0x3e3024

## Wall paint per room: [dado (to 1.1 m), upper wall]
const PAINT := {
	"bay1": [0x5a3a30, 0x8e8a7a], "bay2": [0x5a3a30, 0x8e8a7a], "tower": [0x5a3a30, 0x8a8676],
	"lobby": [0x3e5048, 0x9a9680], "stair": [0x3e5048, 0x9a9680], "corridor": [0x3e5048, 0x9a9680],
	"office": [0x4a5444, 0x8a8a78], "listening": [0x343c38, 0x62665e], "infirmary": [0x748482, 0xa4aca6],
	"armory": [0x4e5048, 0x76766c], "cellar_stair": [0x4e5048, 0x7a7a70], "cells": [0x484c48, 0x86867e],
	"dorm": [0x5a5a4e, 0x8a8470], "kitchen": [0x6a5a3e, 0x9e9880], "ops": [0x3a4650, 0x80827a],
	"lab": [0x7a8882, 0xa6aea6], "founders": [0x4a3a2c, 0x857a64], "showers": [0x8a9898, 0x9aa6a6],
	"dorm2": [0x5a564c, 0x767266], "washroom": [0x8a9898, 0x9aa6a6],
	"boiler": [0x4e4c46, 0x64625a], "archive": [0x52524c, 0x6a6a62], "shelter": [0x4a5044, 0x6e7066],
	"sealed": [0x302e2a, 0x3c3a36],
}

## Floors per room: [material, colour a, colour b, pattern]
const FLOORS := {
	"bay1": [W.FLOOR_CONC, 0x5a5852, 0x504e48, "slab"], "bay2": [W.FLOOR_CONC, 0x5c5a54, 0x524f49, "slab"],
	"tower": [W.FLOOR_CONC, 0x55534d, 0x4c4a44, "slab"], "lobby": [W.FLOOR_TILE, 0x8a8678, 0x3e3c36, "checker"],
	"stair": [W.FLOOR_TILE, 0x7a766a, 0x6e6a5e, "terrazzo"], "corridor": [W.FLOOR_TILE, 0x6e6a5c, 0x5e5a4e, "checker"],
	"office": [W.FLOOR_TILE, 0x5e5a4a, 0x54503e, "tiles"], "listening": [W.FLOOR_TILE, 0x4a4a42, 0x403f38, "tiles"],
	"infirmary": [W.FLOOR_TILE, 0x8a8e88, 0x7e827c, "tiles"], "armory": [W.FLOOR_CONC, 0x56544e, 0x4e4c46, "slab"],
	"cellar_stair": [W.FLOOR_CONC, 0x56544e, 0x4e4c46, "slab"], "cells": [W.FLOOR_CONC, 0x5a5852, 0x52504a, "slab"],
	"dorm": [W.FLOOR, 0x5c4634, 0x4e3b2c, "planks"], "kitchen": [W.FLOOR_TILE, 0x8a8676, 0x4e4c46, "checker"],
	"ops": [W.FLOOR, 0x5a4432, 0x4c3a2a, "planks"], "lab": [W.FLOOR_TILE, 0x7e827a, 0x72766e, "tiles"],
	"founders": [W.FLOOR, 0x4e3a2a, 0x423226, "planks"], "showers": [W.FLOOR_TILE, 0x9aa2a2, 0x8a9292, "tiles"],
	"dorm2": [W.FLOOR, 0x56473a, 0x4a3d32, "planks"], "washroom": [W.FLOOR_TILE, 0x9aa2a2, 0x8a9292, "tiles"],
	"boiler": [W.FLOOR_CONC, 0x4e4c46, 0x46443e, "slab"], "archive": [W.FLOOR_CONC, 0x52504a, 0x4a4842, "slab"],
	"shelter": [W.FLOOR_CONC, 0x4e4e48, 0x464640, "slab"], "sealed": [W.FLOOR_CONC, 0x403e3a, 0x383632, "slab"],
}

## Interior walls: [level, axis ("x": along x at z = pos, "z": along z at x = pos), pos, from, to]
const WALLS := [
	# ground
	["ground", "z", 15.0, 3.3, 21.7], ["ground", "z", 6.0 - 0.1, 3.3, 7.0], ["ground", "x", 7.0 - 0.1, 2.3, 6.0],
	["ground", "x", 12.0, 19.0, 37.7], ["ground", "x", 14.0, 19.0, 37.7],
	["ground", "z", 19.0, 3.3, 12.0], ["ground", "z", 19.0, 14.0, 21.7],
	["ground", "z", 25.9, 3.3, 12.0], ["ground", "z", 28.0, 3.3, 12.0],
	["ground", "z", 26.0, 14.0, 21.7], ["ground", "z", 33.0, 14.0, 21.7],
	["ground", "z", 31.4, 3.3, 8.6], ["ground", "z", 34.7, 3.3, 8.6],
	["ground", "z", 17.1, 6.0, 10.6],
	# upper
	["upper", "z", 15.0, 3.3, 21.7], ["upper", "z", 6.0 - 0.1, 3.3, 7.0], ["upper", "x", 7.0 - 0.1, 2.3, 6.0],
	["upper", "x", 13.0, 2.3, 15.0], ["upper", "x", 12.0, 19.0, 37.7], ["upper", "x", 14.0, 15.0, 37.7],
	["upper", "z", 19.0, 14.0, 21.7], ["upper", "z", 19.0, 3.3, 5.9],
	["upper", "z", 25.0, 3.3, 12.0], ["upper", "z", 29.0, 3.3, 12.0], ["upper", "z", 30.0, 14.0, 21.7],
	# basement
	["basement", "x", 12.0, 19.3, 37.7], ["basement", "x", 14.0, 19.3, 37.7],
	["basement", "z", 26.0, 3.3, 12.0], ["basement", "z", 28.0, 3.3, 12.0], ["basement", "z", 28.0, 14.0, 21.7],
]

## Interior doorways: [level, axis of the wall, pos, from, to, height]
const DOORWAYS := [
	["ground", "z", 15.0, 12.2, 13.3, 2.2], ["ground", "z", 15.0, 18.2, 19.3, 2.2], ["ground", "x", 7.0 - 0.1, 3.4, 4.5, 2.2],
	["ground", "x", 12.0, 21.5, 22.5, 2.1], ["ground", "x", 12.0, 26.2, 27.7, 2.3], ["ground", "x", 12.0, 29.0, 30.1, 2.1],
	["ground", "x", 14.0, 24.4, 25.4, 2.1], ["ground", "x", 14.0, 26.8, 27.8, 2.1], ["ground", "x", 14.0, 33.8, 34.8, 2.1],
	["ground", "z", 19.0, 15.8, 17.6, 2.3],
	["upper", "z", 15.0, 12.1, 12.8, 2.1], ["upper", "z", 15.0, 13.2, 13.9, 2.1], ["upper", "x", 13.0, 9.8, 11.0, 2.1],
	["upper", "x", 12.0, 21.0, 22.0, 2.1], ["upper", "x", 12.0, 26.5, 27.4, 2.1], ["upper", "x", 12.0, 32.0, 33.0, 2.1],
	["upper", "x", 14.0, 16.6, 17.5, 2.1], ["upper", "x", 14.0, 21.8, 23.4, 2.2], ["upper", "x", 14.0, 33.0, 34.0, 2.1],
	["upper", "z", 30.0, 17.0, 18.0, 2.1],
	["basement", "x", 12.0, 23.0, 24.0, 2.0], ["basement", "x", 12.0, 30.0, 31.0, 2.0], ["basement", "x", 14.0, 22.0, 23.0, 2.0], ["basement", "x", 14.0, 31.0, 32.0, 2.0],
	["basement", "z", 26.0, 4.0, 5.0, 2.0], ["basement", "z", 28.0, 4.0, 5.0, 2.0],
]

## Exterior windows: [side S|N|E|W, from, to, sill y, head y, style]
const WINDOWS := [
	["S", 20.2, 21.6, 4.0, 6.0, "steel"], ["S", 23.4, 24.8, 4.0, 6.0, "steel"],
	["S", 28.0, 29.4, 4.0, 6.0, "steel"], ["S", 30.6, 32.0, 4.0, 6.0, "steel"], ["S", 34.6, 36.0, 4.0, 6.0, "steel"],
	["S", 3.4, 5.0, 8.1, 9.7, "steel"], ["S", 6.6, 8.2, 8.1, 9.7, "steel"], ["S", 9.8, 11.4, 8.1, 9.7, "steel"], ["S", 12.6, 14.2, 8.1, 9.7, "steel"],
	["S", 16.2, 17.8, 8.1, 9.7, "steel"], ["S", 20.2, 21.6, 8.1, 9.7, "steel"], ["S", 23.4, 24.8, 8.1, 9.7, "steel"],
	["S", 26.6, 28.0, 8.1, 9.7, "steel"], ["S", 31.0, 32.4, 8.1, 9.7, "steel"], ["S", 34.6, 36.0, 8.1, 9.7, "steel"],
	["N", 10.6, 11.6, 5.6, 6.4, "steel"], ["N", 29.4, 30.2, 5.7, 6.3, "high"], ["N", 32.6, 33.4, 5.7, 6.3, "high"],
	["N", 35.8, 36.6, 5.7, 6.3, "high"], ["N", 26.4, 27.4, 5.0, 6.2, "steel"],
	["N", 8.0, 9.4, 8.1, 9.7, "steel"], ["N", 11.6, 13.0, 8.1, 9.7, "steel"], ["N", 21.0, 22.4, 8.1, 9.7, "steel"],
	["N", 26.4, 27.4, 8.3, 9.5, "steel"], ["N", 31.0, 32.4, 8.1, 9.7, "steel"], ["N", 34.6, 36.0, 8.1, 9.7, "steel"],
	["E", 16.6, 18.0, 4.0, 6.0, "steel"], ["E", 12.4, 13.6, 4.2, 6.0, "steel"], ["E", 5.2, 6.0, 5.7, 6.3, "high"],
	["E", 6.2, 7.6, 8.1, 9.7, "steel"], ["E", 9.4, 10.8, 8.1, 9.7, "steel"], ["E", 16.2, 17.6, 8.1, 9.7, "steel"], ["E", 19.0, 20.4, 8.1, 9.7, "steel"],
	["W", 9.0, 10.4, 4.3, 5.9, "steel"], ["W", 14.0, 15.4, 4.3, 5.9, "steel"], ["W", 18.0, 19.4, 4.3, 5.9, "steel"],
	["W", 8.6, 10.0, 8.1, 9.7, "steel"], ["W", 11.2, 12.6, 8.1, 9.7, "steel"], ["W", 15.6, 17.0, 8.1, 9.7, "steel"], ["W", 18.6, 20.0, 8.1, 9.7, "steel"],
	# the hose tower: tall slits on three sides, louvred near the top
	["S", 3.4, 4.6, 12.0, 14.6, "slit"], ["E", 4.4, 5.6, 12.0, 14.6, "slit"], ["W", 4.4, 5.6, 12.0, 14.6, "slit"],
]

const BAY_DOORS := [[3.2, 7.2, 0.0], [9.4, 13.4, 1.7]]      ## [x0, x1, raised by (m)]
const ENTRANCE := [16.2, 17.8, 5.4]                       ## x0, x1, head y
const BAY_HEAD := 6.3

## 3 x 5 pixel letters for the cornice (top row first)
const FONT := {
	"F": ["###", "#..", "##.", "#..", "#.."], "I": ["###", ".#.", ".#.", ".#.", "###"], "R": ["##.", "#.#", "##.", "#.#", "#.#"],
	"E": ["###", "#..", "##.", "#..", "###"], "S": [".##", "#..", ".#.", "..#", "##."], "T": ["###", ".#.", ".#.", ".#.", ".#."],
	"A": [".#.", "#.#", "###", "#.#", "#.#"], "O": [".#.", "#.#", "#.#", "#.#", ".#."], "N": ["#.#", "###", "###", "#.#", "#.#"],
	"P": ["##.", "#.#", "##.", "#..", "#.."], "L": ["#..", "#..", "#..", "#..", "###"], "C": [".##", "#..", "#..", "#..", ".##"],
	"1": [".#.", "##.", ".#.", ".#.", "###"], "9": ["###", "#.#", "###", "..#", "##."], "5": ["###", "#..", "##.", "..#", "##."],
	"8": ["###", "#.#", "###", "#.#", "###"], " ": ["...", "...", "...", "...", "..."], "U": ["#.#", "#.#", "#.#", "#.#", "###"],
	"M": ["#.#", "###", "###", "#.#", "#.#"], "D": ["##.", "#.#", "#.#", "#.#", "##."], "G": [".##", "#..", "#.#", "#.#", ".##"],
}

var w: WorldVoxels
var _rooms := {}          ## level -> PackedInt32Array (0.1 m cells, room index or -1)
var _names: Array = []


func _init(world: WorldVoxels) -> void:
	w = world
	_names = L.ROOMS.keys()
	for lvl in L.LEVELS:
		var a := PackedInt32Array()
		a.resize(w.nx * w.nz)
		a.fill(-1)
		_rooms[lvl] = a
	for i in _names.size():
		var r: Array = L.ROOMS[_names[i]]
		var rect: Rect2 = r[0]
		var a: PackedInt32Array = _rooms[r[1]]
		for z in range(maxi(_v(rect.position.y), 0), mini(_v(rect.end.y), w.nz)):
			for x in range(maxi(_v(rect.position.x), 0), mini(_v(rect.end.x), w.nx)):
				a[z * w.nx + x] = i


## Room at a point (metres), from the rasterised plan.
func _room(p: Vector3) -> String:
	var x := floori(p.x / W.VS)
	var z := floori(p.z / W.VS)
	if x < 0 or z < 0 or x >= w.nx or z >= w.nz:
		return ""
	var i: int = (_rooms[L.level_at(p.y)] as PackedInt32Array)[z * w.nx + x]
	return "" if i < 0 else str(_names[i])


func build() -> void:
	_ground_and_basement()
	_slabs()
	_exterior()
	_tower()
	for wl in WALLS:
		_interior_wall(wl)
	for d in DOORWAYS:
		_doorway(d)
	for win in WINDOWS:
		_window(win)
	_bay_doors()
	_entrance()
	_back_door()
	_stairs()
	_cells()
	_fire_pole_hole()
	_lettering("FIRE STATION", 8.3, 6.35)
	_lettering("POLICE", 17.0, 6.45)
	_cornerstone()
	_stains()


# --- helpers -----------------------------------------------------------------------------

func _v(m: float) -> int:
	return roundi(m / W.VS)


func _paint(room: String, y_rel: float, x: int, y: int, z: int) -> int:
	var p: Array = PAINT.get(room, [0x5a5a52, 0x86847a])
	var c: int = p[0] if y_rel < 1.1 else p[1]
	if absf(y_rel - 1.1) < 0.06:
		c = TRIM_WOOD if room not in ["showers", "washroom", "infirmary", "lab"] else 0x6a7270
	if y_rel < 0.12 and room not in ["showers", "washroom"]:
		c = VoxelArt.scale(p[0], 0.7)               # skirting
	if room == "dorm2" or room == "sealed":
		# peeling, stained paint
		if VoxelMesher.hash3(x / 3, y / 2, z / 3) > 0.86:
			c = VoxelArt.scale(c, 0.78)
	return c


func _level_base(level: String) -> float:
	return {"basement": L.B0, "ground": L.G0, "upper": L.U0}[level]


func _level_top(level: String) -> float:
	return {"basement": L.G0 - 0.3, "ground": L.U0 - 0.3, "upper": L.R0 - 0.3}[level]


## Room whose face a wall voxel shows (probing either side of the wall).
func _face_room(px: float, py: float, pz: float) -> String:
	for o: Vector3 in [Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0), Vector3(0, 0, -0.15), Vector3(0, 0, 0.15)]:
		var r := _room(Vector3(px, py, pz) + o)
		if r != "":
			return r
	return ""


# --- foundations, slabs ---------------------------------------------------------------

func _ground_and_basement() -> void:
	var b := L.BLD
	var e := L.EAST
	# under the bays: a dark earth bed and the foundation wall (seen in section only)
	w.box_m(Vector3(b.position.x, 0, b.position.y), Vector3(e.position.x, 0.3, b.end.y), W.SOIL, SOIL_DARK)
	for seg in [[Vector2(b.position.x, b.position.y), Vector2(e.position.x, b.position.y + 0.3)],
			[Vector2(b.position.x, b.end.y - 0.3), Vector2(e.position.x, b.end.y)],
			[Vector2(b.position.x, b.position.y), Vector2(b.position.x + 0.3, b.end.y)]]:
		w.box_m(Vector3(seg[0].x, 0, seg[0].y), Vector3(seg[1].x, L.G0 - 0.3, seg[1].y), W.FOUNDATION, PLINTH_COL)
	# the basement: floor and concrete outer walls
	for z in range(_v(e.position.y), _v(e.end.y)):
		for x in range(_v(e.position.x), _v(e.end.x)):
			var c := 0x4e4c46 if VoxelMesher.hash3(x / 12, z / 12, 3) > 0.5 else 0x4a4842
			for y in range(0, _v(L.B0)):
				w.set_v(x, y, z, W.FLOOR_CONC, c)
	var t := 0.3
	for seg in [[e.position, Vector2(e.end.x, e.position.y + t)], [Vector2(e.position.x, e.end.y - t), e.end],
			[e.position, Vector2(e.position.x + t, e.end.y)], [Vector2(e.end.x - t, e.position.y), e.end]]:
		w.box_m(Vector3(seg[0].x, 0, seg[0].y), Vector3(seg[1].x, L.G0 - 0.3, seg[1].y), W.FOUNDATION, 0x5a5852)
	# basement rooms paint on the inner face of the concrete
	for z in range(_v(e.position.y), _v(e.end.y)):
		for x in range(_v(e.position.x), _v(e.end.x)):
			var inner := x == _v(e.position.x + t) - 1 or x == _v(e.end.x - t) or z == _v(e.position.y + t) - 1 or z == _v(e.end.y - t)
			if not inner:
				continue
			for y in range(_v(L.B0), _v(L.G0 - 0.3)):
				if w.get_m(x, y, z) != W.FOUNDATION:
					continue
				var px := (x + 0.5) * W.VS
				var pz := (z + 0.5) * W.VS
				var room := _face_room(px, (y + 0.5) * W.VS, pz)
				if room != "":
					w.set_v(x, y, z, W.WALL_IN, _paint(room, (y + 0.5) * W.VS - L.B0, x, y, z))


func _floor_col(room: String, x: int, z: int) -> Array:
	var f: Array = FLOORS.get(room, [W.FLOOR_CONC, 0x56544e, 0x4e4c46, "slab"])
	var a: int = f[1]
	var b: int = f[2]
	var c := a
	match f[3]:
		"checker":
			c = a if ((x / 3) + (z / 3)) % 2 == 0 else b
		"tiles":
			c = a if ((x / 3) + (z / 3)) % 2 == 0 else VoxelArt.mix(a, b, 0.5)
			if x % 3 == 0 or z % 3 == 0:
				c = VoxelArt.scale(c, 0.92)
		"terrazzo":
			c = a if VoxelMesher.hash3(x / 4, 1, z / 4) > 0.5 else VoxelArt.scale(a, 0.94)
		"planks":
			var board := x / 2
			var seg := (z + board * 7) / 18
			c = a if (board + seg) % 3 != 0 else b
			c = VoxelArt.jitter(c, board, seg, 1, 0.08)
			if (z + board * 7) % 18 == 0:
				c = VoxelArt.scale(c, 0.7)
		_:
			# poured slabs with saw joints every 1.5 m
			c = a if VoxelMesher.hash3(x / 15, z / 15, 1) > 0.5 else b
			if x % 15 == 0 or z % 15 == 0:
				c = VoxelArt.scale(c, 0.8)
	return [f[0], c]


func _slab(y_top: float, level: String, holes: Array) -> void:
	var b := L.BLD
	var yt := _v(y_top) - 1
	for z in range(_v(b.position.y + 0.3), _v(b.end.y - 0.3)):
		for x in range(_v(b.position.x + 0.3), _v(b.end.x - 0.3)):
			var p := Vector2((x + 0.5) * W.VS, (z + 0.5) * W.VS)
			var skip := false
			for h: Rect2 in holes:
				if h.has_point(p):
					skip = true
			if skip:
				continue
			var room := _room(Vector3(p.x, y_top + 0.5, p.y))
			var fc := _floor_col(room, x, z) if room != "" else [W.FLOOR_CONC, 0x5a5850]
			w.set_v(x, yt, z, fc[0], fc[1])
			for y in range(yt - 2, yt):
				w.set_v(x, y, z, W.FOUNDATION, CEILING)
	var _l := level


func _slabs() -> void:
	# ground floor: over the basement and the bays' earth; the cellar stair opens it
	_slab(L.G0, "ground", [Rect2(26.0, 7.4, 1.9, 4.1)])
	# upper floor: the main stair well, the fire pole, the hose tower shaft
	_slab(L.U0, "upper", [Rect2(15.1, 5.9, 3.9, 4.7), Rect2(12.7, 10.7, 0.6, 0.6), Rect2(2.3, 3.3, 3.6, 3.6)])
	# roof (roof layer: hidden for the inside view, still casting shadows)
	var b := L.BLD
	for z in range(_v(b.position.y + 0.2), _v(b.end.y - 0.2)):
		for x in range(_v(b.position.x + 0.2), _v(b.end.x - 0.2)):
			var px := (x + 0.5) * W.VS
			var pz := (z + 0.5) * W.VS
			if L.TOWER.grow(-0.2).has_point(Vector2(px, pz)):
				continue
			# felt laid in 1 m strips, a few patched repairs
			var c := 0x34363a if (z / 10) % 2 == 0 else 0x38393b
			if VoxelMesher.hash3(x / 25, z / 15, 9) > 0.86:
				c = 0x2c2d2f
			w.set_v(x, _v(L.R0) - 1, z, W.ROOF_TAR, c)
			for y in range(_v(L.R0) - 3, _v(L.R0) - 1):
				w.set_v(x, y, z, W.ROOF_TRIM, CEILING)


# --- shell --------------------------------------------------------------------------------

func _brick_col(_x: int, y: int, _z: int, base := BRICK_COL) -> int:
	# per-brick tone and mortar come from the shader; here only weathering:
	# darker near the ground
	if y * W.VS < L.OUTSIDE_Y + 0.6:
		return VoxelArt.scale(base, 0.88)
	return base


## The outer wall band: 0.2 m brick outside, 0.1 m painted plaster inside.
func _exterior() -> void:
	var b := L.BLD
	var y0 := _v(L.OUTSIDE_Y)
	var y1 := _v(L.R0 - 0.3)
	for z in range(_v(b.position.y), _v(b.end.y)):
		for x in range(_v(b.position.x), _v(b.end.x)):
			var dx := mini(x - _v(b.position.x), _v(b.end.x) - 1 - x)
			var dz := mini(z - _v(b.position.y), _v(b.end.y) - 1 - z)
			var d := mini(dx, dz)
			if d > 2:
				continue
			for y in range(y0, y1):
				var py := (y + 0.5) * W.VS
				if d < 2:
					w.set_v(x, y, z, W.BRICK, _brick_col(x, y, z))
				else:
					# the plaster face; at slab height the slab meets the wall
					var room := _face_room((x + 0.5) * W.VS, py, (z + 0.5) * W.VS)
					if room == "":
						w.set_v(x, y, z, W.BRICK, _brick_col(x, y, z))
					else:
						var base := _level_base(L.level_at(py))
						w.set_v(x, y, z, W.WALL_IN, _paint(room, py - base, x, y, z))
	# plinth, stone band at the upper floor, cornice, parapet with coping
	_band(L.OUTSIDE_Y, L.G0 + 0.4, 0.1, W.FOUNDATION, PLINTH_COL)
	_band(L.U0 - 0.3, L.U0, 0.1, W.STONE, STONE_COL)
	_band(L.R0 - 0.3, L.R0, 0.15, W.ROOF_TRIM, STONE_COL)
	for z in range(_v(b.position.y), _v(b.end.y)):
		for x in range(_v(b.position.x), _v(b.end.x)):
			var dx := mini(x - _v(b.position.x), _v(b.end.x) - 1 - x)
			var dz := mini(z - _v(b.position.y), _v(b.end.y) - 1 - z)
			if mini(dx, dz) > 1:
				continue
			for y in range(_v(L.R0), _v(L.R0 + 0.7)):
				w.set_v(x, y, z, W.BRICK_ROOF, _brick_col(x, y, z))
	_band(L.R0 + 0.7, L.R0 + 0.82, 0.05, W.ROOF_TRIM, STONE_COL, 0.25)


## A horizontal band proud of the facade by `proud` metres (and `depth` deep).
func _band(ya: float, yb: float, proud: float, m: int, col: int, depth := 0.3) -> void:
	var b := L.BLD.grow(proud)
	var inner := L.BLD.grow(-depth)
	for y in range(_v(ya), _v(yb)):
		for z in range(_v(b.position.y), _v(b.end.y)):
			for x in range(_v(b.position.x), _v(b.end.x)):
				var p := Vector2((x + 0.5) * W.VS, (z + 0.5) * W.VS)
				if inner.has_point(p):
					continue
				var cur := w.get_m(x, y, z)
				if cur == W.WALL_IN and m != W.ROOF_TRIM:
					continue
				w.set_v(x, y, z, m, col)


func _tower() -> void:
	var t := L.TOWER
	for z in range(_v(t.position.y), _v(t.end.y)):
		for x in range(_v(t.position.x), _v(t.end.x)):
			var d := mini(mini(x - _v(t.position.x), _v(t.end.x) - 1 - x), mini(z - _v(t.position.y), _v(t.end.y) - 1 - z))
			if d > 1:
				# the open shaft: no ceilings
				for y in range(_v(L.G0), _v(L.TOWER_TOP)):
					if w.get_m(x, y, z) != W.AIR and y >= _v(L.G0):
						w.set_v(x, y, z, W.AIR, 0)
				continue
			var outer := x < _v(t.position.x) + 2 or z < _v(t.position.y) + 2
			for y in range(_v(L.G0), _v(L.TOWER_TOP)):
				var py := (y + 0.5) * W.VS
				if py < L.R0 - 0.3:
					if not outer:
						w.set_v(x, y, z, W.BRICK, _brick_col(x, y, z, BRICK_PAINTED))
				else:
					w.set_v(x, y, z, W.BRICK_ROOF, _brick_col(x, y, z))
			# parapet and roof slab of the tower
			for y in range(_v(L.TOWER_TOP), _v(L.TOWER_TOP + 0.5)):
				w.set_v(x, y, z, W.BRICK_ROOF, _brick_col(x, y, z))
	for z in range(_v(t.position.y + 0.2), _v(t.end.y - 0.2)):
		for x in range(_v(t.position.x + 0.2), _v(t.end.x - 0.2)):
			for y in range(_v(L.TOWER_TOP - 0.3), _v(L.TOWER_TOP)):
				w.set_v(x, y, z, W.ROOF_TAR if y == _v(L.TOWER_TOP) - 1 else W.ROOF_TRIM, 0x363838)
	# stone bands around the tower top
	for y in range(_v(L.TOWER_TOP - 0.3), _v(L.TOWER_TOP)):
		for z in range(_v(t.position.y - 0.1), _v(t.end.y + 0.1)):
			for x in range(_v(t.position.x - 0.1), _v(t.end.x + 0.1)):
				if t.grow(-0.2).has_point(Vector2((x + 0.5) * W.VS, (z + 0.5) * W.VS)):
					continue
				w.set_v(x, y, z, W.ROOF_TRIM, STONE_COL)


func _interior_wall(spec: Array) -> void:
	var level: String = spec[0]
	var axis: String = spec[1]
	var pos: float = spec[2]
	var a: float = spec[3]
	var b: float = spec[4]
	var y0 := _level_base(level)
	var y1 := _level_top(level)
	var lo: Vector3
	var hi: Vector3
	if axis == "x":
		lo = Vector3(a, y0, pos - 0.1)
		hi = Vector3(b, y1, pos + 0.1)
	else:
		lo = Vector3(pos - 0.1, y0, a)
		hi = Vector3(pos + 0.1, y1, b)
	for y in range(_v(lo.y), _v(hi.y)):
		var py := (y + 0.5) * W.VS
		for z in range(_v(lo.z), _v(hi.z)):
			for x in range(_v(lo.x), _v(hi.x)):
				var room := _face_room((x + 0.5) * W.VS, py, (z + 0.5) * W.VS)
				if level == "ground" and absf(pos - 17.1) < 0.01:
					# the spine wall between the stair flights: a solid parapet
					if py > L.U0 + 1.0:
						continue
					room = "stair"
				w.set_v(x, y, z, W.WALL_IN, _paint(room, py - y0, x, y, z))


func _doorway(d: Array) -> void:
	var level: String = d[0]
	var axis: String = d[1]
	var pos: float = d[2]
	var a: float = d[3]
	var b: float = d[4]
	var h: float = d[5]
	var y0 := _level_base(level)
	var lo := Vector3(a, y0, pos - 0.15) if axis == "x" else Vector3(pos - 0.15, y0, a)
	var hi := Vector3(b, y0 + h, pos + 0.15) if axis == "x" else Vector3(pos + 0.15, y0 + h, b)
	# a dark wooden frame, then the opening
	var flo := lo - (Vector3(0.1, 0, 0) if axis == "x" else Vector3(0, 0, 0.1))
	var fhi := hi + (Vector3(0.1, 0.1, 0) if axis == "x" else Vector3(0, 0.1, 0.1))
	for y in range(_v(flo.y), _v(fhi.y)):
		for z in range(_v(flo.z), _v(fhi.z)):
			for x in range(_v(flo.x), _v(fhi.x)):
				if w.get_m(x, y, z) == W.WALL_IN:
					w.set_v(x, y, z, W.TRIM, TRIM_WOOD if level != "basement" else 0x4a4c48)
	w.box_m(lo, hi, W.AIR, 0)


# --- openings in the shell -------------------------------------------------------------------

## The opening across the outer wall of `side`, from..to along the wall.
func _side_box(side: String, a: float, b: float, y0: float, y1: float, depth0 := -0.05, depth1 := 0.35) -> Array:
	var bl := L.BLD
	match side:
		"S":
			return [Vector3(a, y0, bl.end.y - depth1), Vector3(b, y1, bl.end.y - depth0)]
		"N":
			return [Vector3(a, y0, bl.position.y + depth0), Vector3(b, y1, bl.position.y + depth1)]
		"E":
			return [Vector3(bl.end.x - depth1, y0, a), Vector3(bl.end.x - depth0, y1, b)]
	return [Vector3(bl.position.x + depth0, y0, a), Vector3(bl.position.x + depth1, y1, b)]


func _window(win: Array) -> void:
	var side: String = win[0]
	var a: float = win[1]
	var b: float = win[2]
	var y0: float = win[3]
	var y1: float = win[4]
	var style: String = win[5]
	var o := _side_box(side, a, b, y0, y1)
	w.box_m(o[0], o[1], W.AIR, 0)
	# stone sill (proud) and lintel
	var s := _side_box(side, a - 0.1, b + 0.1, y0 - 0.12, y0, -0.12, 0.2)
	w.box_m(s[0], s[1], W.STONE, SILL)
	var li := _side_box(side, a - 0.1, b + 0.1, y1, y1 + 0.2, 0.0, 0.2)
	w.box_m(li[0], li[1], W.STONE, STONE_COL)
	# glass in the middle of the wall's depth, steel frame bars on a grid
	var g := _side_box(side, a, b, y0, y1, 0.1, 0.2)
	var along_x := side == "S" or side == "N"
	var gw := b - a
	var cols := maxi(2, roundi(gw / 0.45)) if style != "slit" else 2
	var rows := maxi(2, roundi((y1 - y0) / 0.4)) if style != "high" else 1
	for y in range(_v(g[0].y), _v(g[1].y)):
		for z in range(_v(g[0].z), _v(g[1].z)):
			for x in range(_v(g[0].x), _v(g[1].x)):
				var u := ((x if along_x else z) + 0.5) * W.VS - a
				var v := (y + 0.5) * W.VS - y0
				var cu := absf(u * cols / gw - roundf(u * cols / gw)) * gw / cols < 0.05
				var cv := absf(v * rows / (y1 - y0) - roundf(v * rows / (y1 - y0))) * (y1 - y0) / rows < 0.05
				if style == "high" and int(u / 0.1) % 2 == 0:
					w.set_v(x, y, z, W.BARS, 0x2a2c2a)             # cell window bars
				elif style == "slit" and int(v / 0.1) % 3 == 0:
					w.set_v(x, y, z, W.METAL, 0x3a3c38)            # louvres
				elif cu or cv:
					w.set_v(x, y, z, W.TRIM, STEEL_FRAME)
				else:
					var gc := GLASS_COL
					if VoxelMesher.hash3(x, y, z) > 0.97:
						gc = 0x4a5258                                # a grimy pane here and there
					w.set_v(x, y, z, W.GLASS, gc)


func _bay_doors() -> void:
	for d in BAY_DOORS:
		var x0: float = d[0]
		var x1: float = d[1]
		var raised: float = d[2]
		var o := _side_box("S", x0, x1, L.G0, BAY_HEAD)
		w.box_m(o[0], o[1], W.AIR, 0)
		# stone surround
		var f := _side_box("S", x0 - 0.2, x1 + 0.2, L.G0, BAY_HEAD + 0.2, -0.1, 0.0)
		w.box_m(f[0], f[1], W.STONE, STONE_COL)
		var hole := _side_box("S", x0, x1, L.G0, BAY_HEAD, -0.2, 0.05)
		w.box_m(hole[0], hole[1], W.AIR, 0)
		# sectional door leaves in the wall plane, from the raised edge up
		var leaf := _side_box("S", x0, x1, L.G0 + raised, BAY_HEAD, 0.1, 0.2)
		for y in range(_v(leaf[0].y), _v(leaf[1].y)):
			var v := (y + 0.5) * W.VS - L.G0 - raised
			var panel := int(v / 0.55)
			var seam := fmod(v, 0.55) < 0.1
			for z in range(_v(leaf[0].z), _v(leaf[1].z)):
				for x in range(_v(leaf[0].x), _v(leaf[1].x)):
					var u := (x + 0.5) * W.VS - x0
					var c := BAY_RED if panel % 2 == 0 else BAY_RED2
					var m := W.METAL
					if panel == 3 and not seam and fmod(u, 0.8) > 0.12 and u > 0.2 and u < x1 - x0 - 0.2:
						m = W.GLASS
						c = 0x56646c
					elif seam:
						c = VoxelArt.scale(c, 0.7)
					if VoxelMesher.hash3(x / 2, y, z) > 0.9:
						c = VoxelArt.mix(c, 0x6a5a4a, 0.5)     # flaking paint, rust
					w.set_v(x, y, z, m, c)
		if raised > 0.0:
			# the raised leaves run back under the ceiling
			var back := Vector3(x0 + 0.05, L.U0 - 0.45, L.BLD.end.y - 0.3 - raised)
			w.box_m(back, Vector3(x1 - 0.05, L.U0 - 0.38, L.BLD.end.y - 0.3), W.METAL, BAY_RED2, 0.06)
		# the apron lip: concrete ramp from the street
		var ramp := _side_box("S", x0 - 0.3, x1 + 0.3, L.OUTSIDE_Y, L.G0, -1.2, -0.05)
		w.box_m(ramp[0], ramp[1], W.FLOOR_CONC, 0x5e5c56)


func _entrance() -> void:
	var x0: float = ENTRANCE[0]
	var x1: float = ENTRANCE[1]
	var head: float = ENTRANCE[2]
	var o := _side_box("S", x0, x1, L.G0, head + 0.9)
	w.box_m(o[0], o[1], W.AIR, 0)
	var f := _side_box("S", x0 - 0.3, x1 + 0.3, L.G0, head + 1.1, -0.15, 0.0)
	w.box_m(f[0], f[1], W.STONE, STONE_COL)
	var hole := _side_box("S", x0, x1, L.G0, head + 0.9, -0.2, 0.05)
	w.box_m(hole[0], hole[1], W.AIR, 0)
	# two wooden leaves with glazed upper halves, the transom above
	var leaf := _side_box("S", x0, x1, L.G0, head, 0.15, 0.25)
	for y in range(_v(leaf[0].y), _v(leaf[1].y)):
		var v := (y + 0.5) * W.VS - L.G0
		for z in range(_v(leaf[0].z), _v(leaf[1].z)):
			for x in range(_v(leaf[0].x), _v(leaf[1].x)):
				var u := (x + 0.5) * W.VS - x0
				var lu := fmod(u, (x1 - x0) * 0.5)
				var glazed := v > 1.1 and v < head - L.G0 - 0.15 and lu > 0.12 and lu < (x1 - x0) * 0.5 - 0.12
				if glazed:
					w.set_v(x, y, z, W.GLASS, GLASS_COL)
				else:
					var c := DOOR_WOOD if absf(u - (x1 - x0) * 0.5) > 0.05 else 0x2e2218
					w.set_v(x, y, z, W.TRIM, c)
	var tr := _side_box("S", x0, x1, head + 0.1, head + 0.9, 0.15, 0.25)
	for y in range(_v(tr[0].y), _v(tr[1].y)):
		for z in range(_v(tr[0].z), _v(tr[1].z)):
			for x in range(_v(tr[0].x), _v(tr[1].x)):
				var u := (x + 0.5) * W.VS - x0
				var bar := absf(fmod(u, 0.4) - 0.2) > 0.16
				w.set_v(x, y, z, W.TRIM if bar else W.GLASS, STEEL_FRAME if bar else GLASS_COL)
	var tb := _side_box("S", x0, x1, head, head + 0.1, 0.1, 0.3)
	w.box_m(tb[0], tb[1], W.TRIM, STEEL_FRAME)
	# a concrete step
	var st := _side_box("S", x0 - 0.4, x1 + 0.4, L.OUTSIDE_Y, L.G0, -0.6, -0.05)
	w.box_m(st[0], st[1], W.FLOOR_CONC, 0x66645c)


func _back_door() -> void:
	var o := _side_box("N", 10.6, 11.6, L.G0, L.G0 + 2.2)
	w.box_m(o[0], o[1], W.AIR, 0)
	var leaf := _side_box("N", 10.6, 11.6, L.G0, L.G0 + 2.2, 0.0, 0.1)
	w.box_m(leaf[0], leaf[1], W.METAL, 0x4a4e48)
	# the small window above it was bricked: remove that glazing (keep it a dark recess)
	var win := _side_box("N", 10.6, 11.6, 5.6, 6.4, 0.1, 0.2)
	w.box_m(win[0], win[1], W.BRICK, 0x5e3e32)


# --- stairs, cells, pole ---------------------------------------------------------------------

## A straight flight along z from z_a (at y_a) to z_b (at y_b), solid underneath.
func _flight(x0: float, x1: float, z_a: float, z_b: float, y_a: float, y_b: float, steps: int, base: float) -> void:
	var run := (z_b - z_a) / steps
	var rise := (y_b - y_a) / steps
	for i in steps:
		var za := z_a + run * i
		var zb := za + run
		var top := y_a + rise * (i + 1)
		var lo := Vector3(x0, base, minf(za, zb))
		var hi := Vector3(x1, top, maxf(za, zb))
		for y in range(_v(lo.y), _v(hi.y)):
			for z in range(_v(lo.z), _v(hi.z)):
				for x in range(_v(lo.x), _v(hi.x)):
					var c := 0x6a665a
					if y == _v(hi.y) - 1:
						c = 0x7a766a if z != (_v(zb) if run > 0 else _v(za)) else 0x4a4840     # nosing
					w.set_v(x, y, z, W.FLOOR_TILE if y == _v(hi.y) - 1 else W.FOUNDATION, c)


func _stairs() -> void:
	# main stair: flight 1 north to the landing, flight 2 back south to the upper floor
	_flight(15.1, 17.0, 10.6, 7.8, L.G0, L.G0 + 2.1, 10, L.G0)
	w.box_m(Vector3(15.1, L.G0, 5.9), Vector3(19.0 - 0.1, L.G0 + 2.1, 7.8), W.FOUNDATION, 0x6a665a)
	w.box_m(Vector3(15.1, L.G0 + 2.0, 5.9), Vector3(18.9, L.G0 + 2.1, 7.8), W.FLOOR_TILE, 0x7a766a)
	_flight(17.2, 18.9, 7.8, 10.6, L.G0 + 2.1, L.U0, 10, L.G0)
	# a steel railing round the well on the upper floor
	for seg in [[Vector3(15.1, L.U0, 5.85), Vector3(19.0, L.U0 + 1.0, 5.95)], [Vector3(15.1, L.U0, 5.9), Vector3(15.2, L.U0 + 1.0, 10.6)]]:
		_railing(seg[0], seg[1])
	# cellar stair: down from the ground floor (south end) to the basement landing
	_flight(26.0, 27.9, 11.4, 7.5, L.G0, L.B0, 13, L.B0)
	_railing(Vector3(26.0, L.G0, 7.3), Vector3(27.9, L.G0 + 1.0, 7.4))


func _railing(lo: Vector3, hi: Vector3) -> void:
	for y in range(_v(lo.y), _v(hi.y)):
		for z in range(_v(lo.z), _v(hi.z)):
			for x in range(_v(lo.x), _v(hi.x)):
				var top := y >= _v(hi.y) - 1
				var post := (x + z) % 6 == 0
				if top or post or y == _v(lo.y) + 4:
					w.set_v(x, y, z, W.BARS, 0x2e3230)


func _cells() -> void:
	var z_bars := 8.6
	for x in range(_v(28.1), _v(37.7)):
		var px := (x + 0.5) * W.VS
		# cell doors: x 29.2..30.2, 32.5..33.5, 35.8..36.8 (the middle one stands open)
		var door := -1
		for i in 3:
			var dx: float = [29.2, 32.5, 35.8][i]
			if px > dx and px < dx + 1.0:
				door = i
		for y in range(_v(L.G0), _v(L.U0 - 0.3)):
			var v := (y + 0.5) * W.VS - L.G0
			for z in range(_v(z_bars), _v(z_bars + 0.1)):
				if v > 2.4:
					w.set_v(x, y, z, W.WALL_IN, _paint("cells", v, x, y, z))
					continue
				if door == 1:
					continue                                     # standing open
				var bar := x % 2 == 0
				var band := absf(v - 0.15) < 0.06 or absf(v - 1.2) < 0.06 or v > 2.3
				if door >= 0 and (absf(px - [29.2, 32.5, 35.8][door]) < 0.06):
					band = true                                  # door stile
				if bar or band:
					w.set_v(x, y, z, W.BARS, 0x2c2e2c)
	# the open door, swung into the cell block corridor
	for y in range(_v(L.G0 + 0.05), _v(L.G0 + 2.3)):
		for z in range(_v(z_bars + 0.1), _v(z_bars + 1.0)):
			var x := _v(32.5)
			if z % 2 == 0 or y % 11 == 0:
				w.set_v(x, y, z, W.BARS, 0x2c2e2c)
	# bunks: concrete benches along the cell walls
	for cx: float in [28.2, 31.6, 34.9]:
		w.box_m(Vector3(cx, L.G0, 3.3), Vector3(cx + 0.7, L.G0 + 0.45, 5.5), W.FOUNDATION, 0x6a6860)


func _fire_pole_hole() -> void:
	# a brass ring round the hole in the dormitory floor
	for z in range(_v(10.5), _v(11.5)):
		for x in range(_v(12.5), _v(13.5)):
			var p := Vector2((x + 0.5) * W.VS, (z + 0.5) * W.VS)
			if Rect2(12.7, 10.7, 0.6, 0.6).has_point(p):
				continue
			w.set_v(x, _v(L.U0) - 1, z, W.METAL, 0x8a7444)
	# a low rail on two sides
	_railing(Vector3(12.5, L.U0, 10.5), Vector3(13.5, L.U0 + 0.9, 10.6))
	_railing(Vector3(13.4, L.U0, 10.5), Vector3(13.5, L.U0 + 0.9, 11.5))


# --- details -------------------------------------------------------------------------------

## Raised stone letters on the facade, 0.1 m pixels, centred on x.
func _lettering(text: String, cx: float, y0: float) -> void:
	var width := text.length() * 4 - 1
	var x0 := _v(cx) - width / 2
	var z := _v(L.BLD.end.y)
	for i in text.length():
		var glyph: Array = FONT.get(text[i], FONT[" "])
		for row in 5:
			var line: String = glyph[row]
			for col in 3:
				if line[col] == "#":
					var x := x0 + i * 4 + col
					var y := _v(y0) + 4 - row
					w.set_v(x, y, z, W.STONE, 0xb0aa9c)


func _cornerstone() -> void:
	var z := _v(L.BLD.end.y)
	w.box_m(Vector3(37.0, L.G0 + 0.4, 22.0), Vector3(38.0, L.G0 + 1.1, 22.1), W.STONE, 0x9a958a)
	var text := "1958"
	for i in text.length():
		var glyph: Array = FONT[text[i]]
		for row in 5:
			for col in 3:
				if (glyph[row] as String)[col] == "#":
					w.set_v(_v(37.1) + i * 2 + col / 2, _v(L.G0 + 0.5) + 4 - row, z + 1, W.STONE, 0x6a665c)


## Oil stains on the bay floors, a scorched patch where something burned.
func _stains() -> void:
	for spot: Vector3 in [Vector3(5.2, 0, 14.0), Vector3(11.5, 0, 12.5), Vector3(11.0, 0, 16.5)]:
		for z in range(_v(spot.z - 1.2), _v(spot.z + 1.2)):
			for x in range(_v(spot.x - 0.9), _v(spot.x + 0.9)):
				var d := Vector2((x + 0.5) * W.VS - spot.x, ((z + 0.5) * W.VS - spot.z) * 0.75).length()
				if d < 0.8 + 0.3 * VoxelMesher.hash3(x / 2, z / 2, 5):
					var y := _v(L.G0) - 1
					w.set_v(x, y, z, W.FLOOR_CONC, 0x3a3833)
	# in the sealed room: a scorched ring on the floor
	for z in range(_v(15.0), _v(21.0)):
		for x in range(_v(30.0), _v(36.0)):
			var d := Vector2((x + 0.5) * W.VS - 33.0, (z + 0.5) * W.VS - 18.0).length()
			if absf(d - 1.9) < 0.12 or absf(d - 1.3) < 0.06:
				var y := _v(L.B0) - 1
				w.set_v(x, y, z, W.FLOOR_CONC, 0x1e1c1a)
	# the bricked-up doorway (basement corridor -> sealed room): a gap at the top
	w.box_m(Vector3(31.0, L.B0, 13.9), Vector3(32.0, L.B0 + 1.7, 14.1), W.BRICK, 0x5e4a3e)
