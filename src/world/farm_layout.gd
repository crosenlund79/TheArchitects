class_name FarmLayout
extends RefCounted
## M001: the hand-made map "the farmhouse" in one place: sizes, rooms,
## doors, windows, lights, spawns. Metres; x east, z south, y up. The
## tactical grid has 1 m cells; cell (i, j) covers [i, i+1) x [j, j+1).
## The builder (FarmBuilder) and the game read only these numbers, so the
## map can be rearranged here.

const SIZE := Vector3(44.0, 7.2, 44.0)
const FLOOR_Y := 0.4                 ## house floor top
const WALL_TOP := 3.0
const HOUSE := Rect2(16, 16, 12, 9)  ## x 16..28, z 16..25 (exterior wall centre lines)

## Rooms: name -> [rect, wall paint, floor kind]
const ROOMS := {
	"living": [Rect2(16, 20, 7, 5), 0x6e7464, "planks"],
	"kitchen": [Rect2(23, 20, 5, 5), 0x8c8466, "lino"],
	"bedroom": [Rect2(16, 16, 5, 4), 0x5e6872, "planks"],
	"bath": [Rect2(21, 16, 3, 4), 0x9a9c94, "tiles"],
	"utility": [Rect2(24, 16, 4, 4), 0x726c60, "concrete"],
}

## Wall segments (centre lines): [from, to] on the xz plane.
const INTERIOR_WALLS := [
	[Vector2(16, 20), Vector2(28, 20)],
	[Vector2(23, 20), Vector2(23, 25)],
	[Vector2(21, 16), Vector2(21, 20)],
	[Vector2(24, 16), Vector2(24, 20)],
]

## Doorways: [id, wall axis "x" (wall runs along x, at z = pos) or "z",
## line position, start, leaf?, open at start?, hinge side (+1 / -1), swing (+1 into +normal)]
const DOORS := [
	["front", "x", 25.0, 20.0, true, true, -1, -1],
	["back", "x", 16.0, 26.0, true, false, 1, 1],
	["bedroom", "x", 20.0, 18.0, true, false, -1, -1],
	["bath", "x", 20.0, 22.0, true, true, 1, -1],
	["utility", "x", 20.0, 25.0, true, false, 1, -1],
	["arch", "z", 23.0, 22.0, false, true, 1, 1],
]

## Windows: [wall axis, line position, start, width, broken?]
const WINDOWS := [
	["x", 25.0, 17.0, 2.0, false],   # living, south
	["z", 16.0, 22.0, 2.0, false],   # living, west
	["z", 16.0, 17.0, 2.0, false],   # bedroom, west
	["x", 16.0, 18.0, 2.0, true],    # bedroom, north (broken)
	["x", 16.0, 22.0, 1.0, false],   # bath, north
	["z", 28.0, 17.0, 2.0, false],   # utility, east
	["z", 28.0, 21.0, 2.0, false],   # kitchen, east
	["x", 25.0, 25.0, 2.0, false],   # kitchen, south
]

const PORCH := Rect2(18, 25, 5, 2)

## Practical lights: [id, kind, position, on at start, casts shadows, switch position]
## kinds: floor_lamp, table_lamp, ceiling, bare_bulb, porch, tv, yard, dome
const LIGHTS := [
	["living_lamp", "floor_lamp", Vector3(16.6, 1.75, 24.5), true, true, Vector3(19.85, 1.3, 24.85)],
	["tv", "tv", Vector3(20.6, 1.0, 20.75), true, false, Vector3(20.6, 0.9, 20.6)],
	["kitchen", "ceiling", Vector3(25.5, 2.75, 22.5), true, true, Vector3(23.25, 1.3, 23.5)],
	["bedroom", "table_lamp", Vector3(16.6, 1.15, 16.55), false, true, Vector3(17.6, 1.3, 19.75)],
	["bath", "ceiling", Vector3(22.5, 2.75, 18.0), false, false, Vector3(21.3, 1.3, 19.75)],
	["utility", "bare_bulb", Vector3(26.0, 2.6, 18.0), false, true, Vector3(24.3, 1.3, 19.75)],
	["porch", "porch", Vector3(21.5, 2.45, 25.25), true, true, Vector3(21.4, 1.3, 25.25)],
	["yard", "yard", Vector3(14.2, 4.2, 30.5), true, true, Vector3(14.2, 1.3, 30.75)],
	["car_dome", "dome", Vector3(12.95, 1.35, 22.5), true, false, Vector3(12.95, 1.0, 22.5)],
]

## Hunters' start cells and the creature's.
const HUNTER_SPAWNS := [Vector2i(11, 31), Vector2i(12, 32), Vector2i(10, 32), Vector2i(11, 33)]
const CREATURE_SPAWN := Vector2i(19, 18)

## The hunters' pickup (centre, yaw) and the residents' car (centre, yaw).
const TRUCK := [Vector3(7.5, 0, 34.5), PI * 0.5]
const CAR := [Vector3(12.6, 0, 22.0), PI]

const SHED := Rect2(33, 8, 4, 4)
const GARDEN := Rect2(25, 29, 6, 4)

## Where trees may not grow (yard, road, buildings): rects (with margins).
const CLEARINGS := [
	Rect2(13, 13, 18.5, 21), Rect2(0, 31.5, 26, 6), Rect2(30.5, 6.5, 8, 8), Rect2(24, 28, 9, 6),
	Rect2(9, 18, 7, 16), Rect2(26, 12, 8, 6),
]


static func room_at(x: float, z: float) -> String:
	for n in ROOMS:
		var r: Rect2 = ROOMS[n][0]
		if x >= r.position.x and x < r.end.x and z >= r.position.y and z < r.end.y:
			return n
	return ""


static func in_house(x: float, z: float) -> bool:
	return x >= HOUSE.position.x and x < HOUSE.end.x and z >= HOUSE.position.y and z < HOUSE.end.y


static func in_clearing(x: float, z: float) -> bool:
	for r: Rect2 in CLEARINGS:
		if r.has_point(Vector2(x, z)):
			return true
	return false
