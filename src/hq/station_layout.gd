class_name StationLayout
extends RefCounted
## M002: The Old Station, a 1950s combined fire and police station on Main
## Street, now being taken over by the organisation. Metres, world space:
## x runs along the street, +z faces the street (the front). The voxel world
## covers the building (SIZE); the street, yard and roof gear are props.
##
## Levels (walking surfaces): basement B0, ground G0, upper U0, roof R0.
## Plan (ground floor):
##   x 2..15   two engine bays (bay 1: the old engine; bay 2: workshop, van)
##             with the hose tower in the back corner (x 2..6, z 3..7)
##   x 15..19  lobby and front entrance; the main stair behind it
##   x 19..38  corridor z 12..14; front: police office, the Listening Room
##             (old dispatch), infirmary; back: armory, cellar stair, cells
## Upper: dormitory and kitchen over the bays; operations room, laboratory,
## office, showers and an unconverted dormitory over the east wing.
## Basement (east wing only): boiler room, evidence archive, the old
## civil-defence shelter and a room that was bricked up.

const SIZE := Vector3(40.0, 16.4, 25.0)
const BLD := Rect2(2.0, 3.0, 36.0, 19.0)          ## building footprint (x, z)
const EAST := Rect2(19.0, 3.0, 19.0, 19.0)        ## east wing (has the basement)
const TOWER := Rect2(2.0, 3.0, 4.0, 4.0)          ## hose tower

const OUTSIDE_Y := 2.9      ## street and yard level
const B0 := 0.3
const G0 := 3.0
const U0 := 7.2
const R0 := 10.5
const TOWER_TOP := 15.6

const LEVELS := ["basement", "ground", "upper", "roof"]
const LEVEL_Y := {"basement": B0, "ground": G0, "upper": U0, "roof": R0}

## Rooms: name -> [rect (x, z), level, caption]
const ROOMS := {
	"bay1": [Rect2(2.3, 7.0, 6.6, 14.7), "ground", "Engine bay 1  -  the old pumper, kept as it was found"],
	"bay2": [Rect2(8.9, 3.3, 6.0, 18.4), "ground", "Engine bay 2  -  now the workshop and the team's van"],
	"tower": [Rect2(2.3, 3.3, 3.7, 3.7), "ground", "Hose tower  -  the antenna feed runs up its shaft"],
	"lobby": [Rect2(15.1, 14.0, 3.9, 7.7), "ground", "Front lobby  -  the old police counter"],
	"stair": [Rect2(15.1, 3.3, 3.9, 8.7), "ground", "Main stair"],
	"office": [Rect2(19.1, 14.1, 6.8, 7.6), "ground", "Former police office  -  half the desks still municipal property"],
	"listening": [Rect2(26.1, 14.1, 6.8, 7.6), "ground", "The Listening Room  -  former dispatch, where the signals were first heard"],
	"infirmary": [Rect2(33.1, 14.1, 4.6, 7.6), "ground", "Infirmary  -  the old interview room"],
	"armory": [Rect2(19.1, 3.3, 6.7, 8.6), "ground", "Equipment storage and armory"],
	"cellar_stair": [Rect2(26.0, 3.3, 1.9, 8.6), "ground", "Stair to the basement"],
	"cells": [Rect2(28.1, 3.3, 9.6, 8.6), "ground", "Holding cells  -  one of them lined with foil"],
	"corridor": [Rect2(19.0, 12.1, 18.7, 1.8), "ground", "Corridor"],
	"dorm": [Rect2(2.3, 3.3, 12.6, 9.6), "upper", "Dormitory  -  the old crew bunks, slept in again"],
	"kitchen": [Rect2(2.3, 13.1, 12.6, 8.6), "upper", "Kitchen and common room"],
	"ops": [Rect2(19.1, 14.1, 10.8, 7.6), "upper", "Operations room  -  the map of the region and its red string"],
	"lab": [Rect2(30.1, 14.1, 7.6, 7.6), "upper", "Laboratory  -  a school lab's worth of borrowed equipment"],
	"founders": [Rect2(19.1, 3.3, 5.8, 8.6), "upper", "The founders' office"],
	"showers": [Rect2(25.1, 3.3, 3.8, 8.6), "upper", "Showers"],
	"dorm2": [Rect2(29.1, 3.3, 8.6, 8.6), "upper", "Second dormitory  -  not yet touched"],
	"washroom": [Rect2(15.1, 14.1, 3.9, 7.6), "upper", "Washroom"],
	"boiler": [Rect2(19.3, 3.3, 6.6, 8.7), "basement", "Boiler room"],
	"archive": [Rect2(28.1, 3.3, 9.6, 8.7), "basement", "Evidence archive  -  forty years of police boxes"],
	"shelter": [Rect2(19.3, 14.1, 8.6, 7.6), "basement", "Civil-defence shelter"],
	"sealed": [Rect2(28.1, 14.1, 9.6, 7.6), "basement", "The bricked-up room  -  nobody knows who sealed it, or why"],
	"roof": [Rect2(2.3, 3.3, 35.4, 18.4), "roof", "The roof  -  the modified antenna"],
}


static func room_at(p: Vector3) -> String:
	var lvl := level_at(p.y)
	for n in ROOMS:
		var r: Array = ROOMS[n]
		if r[1] == lvl and (r[0] as Rect2).has_point(Vector2(p.x, p.z)):
			return n
	return ""


static func level_at(y: float) -> String:
	if y < G0 - 0.2:
		return "basement"
	if y < U0 - 0.2:
		return "ground"
	if y < R0 - 0.2:
		return "upper"
	return "roof"
