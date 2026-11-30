class_name StationProps
extends Node3D
## M002: furnishes The Old Station. Every model (StationModels, or the farm's
## Props by "farm:" name) is built once; the station's own models are built
## and smoothed in parallel on the WorkerThreadPool (grid, greedy mesh and
## the selectively smoothed mesh per model). Static props are merged into
## one mesh per level, look and shadow setting (a handful of draw calls per
## floor); lamps and glowing electronics keep their own instances so their
## light can be switched. Each level's props can be hidden for the cut views.
## The Listening Room's animated equipment (ListeningRoom) and the people
## (StationFigure) are added here too.

const L := preload("res://src/hq/station_layout.gd")
const G0 := 3.0
const U0 := 7.2
const B0 := 0.3
const R0 := 10.5
const OUT := 2.9
const TOP := 15.6           ## hose tower roof

## Models that keep their own instance: model -> light id ("" = always on, "-" = dark)
const GLOWING := ["tube_light", "bulb_shade", "desk_lamp", "console", "radio_rack", "receiver", "freq_display",
	"radio_charger", "street_lamp", "phone_booth", "police_lamp", "beacon", "fire_engine", "van"]
## Small things that cast no shadow
const NO_SHADOW := ["papers", "phone", "typewriter", "headphones", "pizza", "ashtray", "map_wall", "noticeboard",
	"corkboard", "whiteboard", "chalkboard", "pinboard_string", "patch_panel", "eye_chart", "foil", "blinds", "farm:mug",
	"farm:kettle", "farm:picture", "farm:mirror", "farm:calendar", "soldering", "jars", "microscope", "geiger", "flashlights",
	"thermos", "candles", "dartboard", "coffee_maker", "radio_kitchen", "farm:rug", "cable_run", "coil", "farm:plates",
	"sleeping_bag", "papers", "wire", "van_antenna_parts", "farm:book_open", "farm:mug_tipped"]

## [model, x, z, quarter turns (0: front faces -Z, 1: +X, 2: +Z, 3: -X), y, light id]
const PLACEMENTS := [
	# --- engine bay 1: the old pumper ------------------------------------------------------------
	["fire_engine", 5.4, 14.6, 2, G0, "-"], ["turnout", 2.62, 10.3, 1, G0], ["turnout", 2.62, 12.4, 1, G0],
	["hose_rack", 2.38, 17.0, 1, G0 + 2.0], ["tires", 3.0, 20.6, 0, G0], ["bulb_shade", 5.5, 14.0, 0, 6.1, "bay1"],
	["farm:boots", 3.2, 13.6, 1, G0],
	# --- engine bay 2: workshop and the van --------------------------------------------------------
	["van", 11.9, 14.6, 2, G0, "-"], ["workbench_big", 13.4, 3.75, 2, G0], ["tool_wall", 13.4, 3.33, 2, G0 + 1.6],
	["farm:shelves", 9.3, 5.0, 1, G0], ["drums", 14.0, 20.6, 1, G0], ["generator", 9.7, 19.6, 1, G0],
	["toolbox", 12.6, 3.8, 2, G0 + 0.92], ["van_antenna_parts", 10.0, 8.4, 0, G0], ["fire_pole", 13.0, 11.0, 0, G0],
	["tube_light", 11.8, 12.0, 1, 6.8, "workshop"], ["battery", 9.9, 7.5, 0, G0], ["crates", 9.6, 21.0, 0, G0],
	["farm:jerrycans", 14.3, 9.5, 1, G0],
	# --- hose tower: hoses hung to dry, the antenna feed climbing the shaft ----------------------
	["hose_rack", 2.4, 5.0, 1, 9.5], ["hose_rack", 5.0, 3.38, 2, 11.0],
	["coax", 5.6, 3.6, 0, G0], ["coax", 5.6, 3.6, 0, G0 + 3.2], ["coax", 5.6, 3.6, 0, G0 + 6.4], ["coax", 5.6, 3.6, 0, G0 + 9.4],
	# --- lobby -----------------------------------------------------------------------------------
	["counter", 18.45, 18.8, 3, G0], ["bench", 15.45, 19.2, 1, G0], ["noticeboard", 15.13, 16.4, 1, G0 + 1.6],
	["water_cooler", 15.5, 21.2, 1, G0], ["farm:coat_rack", 18.6, 21.3, 0, G0], ["bulb_shade", 17.0, 18.0, 0, 6.1, "lobby"],
	["tube_light", 28.0, 13.0, 0, 6.8, "corridor"], ["tube_light", 22.0, 13.0, 0, 6.8, "corridor"],
	# --- police office ----------------------------------------------------------------------------
	["desk_steel", 21.0, 19.5, 0, G0], ["office_chair", 21.0, 18.8, 2, G0], ["desk_steel", 24.0, 19.5, 0, G0],
	["office_chair", 24.2, 18.7, 2, G0], ["typewriter", 24.3, 19.55, 2, G0 + 0.76], ["phone", 21.5, 19.6, 2, G0 + 0.76],
	["papers", 20.6, 19.5, 0, G0 + 0.76], ["papers", 23.6, 19.4, 1, G0 + 0.76], ["desk_lamp", 20.5, 19.8, 2, G0 + 0.76, "office"],
	["filing_cabinet", 25.55, 15.0, 3, G0], ["filing_open", 25.55, 15.7, 3, G0], ["filing_cabinet", 25.55, 16.4, 3, G0],
	["farm:bookshelf", 20.2, 14.35, 2, G0], ["safe", 19.6, 21.2, 1, G0], ["wastebasket", 22.4, 19.9, 0, G0],
	["noticeboard", 22.6, 14.14, 2, G0 + 1.5], ["farm:wall_clock", 25.0, 14.13, 2, G0 + 2.2],
	# --- the Listening Room (screens, reels and lights: ListeningRoom) ---------------------------------
	["console", 29.0, 14.62, 2, G0, ""], ["console", 31.4, 14.62, 2, G0, ""],
	["radio_rack", 26.42, 15.6, 1, G0, "listening_b"], ["radio_rack", 26.42, 16.25, 1, G0, "listening_b"], ["radio_rack", 26.42, 16.9, 1, G0, ""],
	["crt", 28.2, 14.34, 2, G0 + 1.4], ["scope", 28.75, 14.34, 2, G0 + 1.4], ["crt", 29.35, 14.34, 2, G0 + 1.4],
	["receiver", 29.85, 14.36, 2, G0 + 1.4, ""], ["reel", 30.6, 14.36, 2, G0 + 1.4], ["scope", 31.15, 14.34, 2, G0 + 1.4],
	["crt", 31.72, 14.34, 2, G0 + 1.4], ["receiver", 32.25, 14.36, 2, G0 + 1.4, ""], ["receiver", 32.25, 14.36, 2, G0 + 1.62, ""],
	["freq_display", 29.95, 14.72, 2, G0 + 0.765, ""], ["headphones", 28.3, 14.8, 2, G0 + 0.765], ["papers", 29.3, 14.85, 1, G0 + 0.765],
	["ashtray", 30.7, 14.85, 0, G0 + 0.765], ["farm:mug", 31.0, 14.9, 0, G0 + 0.765], ["pizza", 32.05, 14.85, 0, G0 + 0.765],
	["patch_panel", 30.2, 14.13, 2, G0 + 2.25], ["coax", 32.65, 14.3, 0, G0 + 0.7],
	["office_chair", 28.6, 15.75, 0, G0], ["office_chair", 31.2, 15.9, 3, G0],
	["desk_steel", 32.35, 18.7, 3, G0], ["soldering", 32.3, 18.4, 3, G0 + 0.76], ["battery", 32.4, 19.2, 3, G0 + 0.76],
	["coil", 32.85, 20.3, 3, G0 + 1.7], ["desk_lamp", 32.2, 19.6, 3, G0 + 0.76, "listening_desk"], ["office_chair", 31.6, 18.6, 1, G0],
	["whiteboard", 32.86, 16.4, 3, G0 + 1.6], ["corkboard", 26.15, 19.6, 1, G0 + 1.6], ["toolbox", 27.0, 21.2, 0, G0],
	["sleeping_bag", 28.0, 19.8, 1, G0], ["blinds", 28.7, 21.62, 0, G0 + 0.98], ["blinds", 31.3, 21.62, 0, G0 + 0.98],
	["receiver", 26.6, 18.0, 1, G0 + 0.0, ""], ["crates", 27.3, 21.1, 0, G0],
	# --- infirmary -----------------------------------------------------------------------------------
	["hospital_bed", 36.4, 17.4, 0, G0], ["med_cabinet", 33.35, 19.6, 1, G0], ["iv_stand", 35.2, 16.6, 0, G0],
	["screen_fold", 35.6, 19.8, 0, G0], ["eye_chart", 35.6, 14.13, 2, G0 + 1.5], ["tube_light", 35.4, 18.0, 1, 6.8, "infirmary"],
	# --- equipment and armory -----------------------------------------------------------------
	["lockers", 20.6, 3.58, 2, G0], ["lockers", 22.3, 3.58, 2, G0], ["gun_rack", 19.17, 7.0, 1, G0 + 1.1],
	["cage", 24.6, 7.2, 0, G0], ["ammo", 24.8, 5.0, 0, G0], ["crates", 24.6, 4.0, 0, G0],
	["farm:shelves", 19.5, 10.2, 1, G0], ["desk_steel", 22.6, 10.9, 2, G0], ["radio_charger", 22.6, 10.9, 2, G0 + 0.76, ""],
	["flashlights", 23.2, 10.8, 0, G0 + 0.76], ["tube_light", 22.4, 7.5, 1, 6.8, "armory"],
	# --- cells: one of them lined with foil ------------------------------------------------------------
	["cot", 28.55, 4.4, 0, G0], ["cot", 31.95, 4.4, 0, G0], ["cot", 35.25, 4.4, 0, G0],
	["foil", 36.3, 3.36, 2, G0], ["foil", 34.86, 6.0, 1, G0], ["foil", 37.64, 6.0, 3, G0],
	["folding_chair", 36.3, 6.6, 2, G0], ["receiver", 36.9, 6.2, 3, G0, ""], ["headphones", 36.4, 7.1, 0, G0],
	["papers", 35.9, 7.4, 2, G0], ["bulb_shade", 31.0, 10.4, 0, 6.1, "cells"],
	# --- upper: dormitory ----------------------------------------------------------------------------
	["bunk", 7.4, 4.4, 0, U0], ["bunk", 9.1, 4.4, 0, U0], ["bunk", 10.8, 4.4, 0, U0], ["bunk", 3.4, 8.6, 1, U0],
	["footlocker", 7.4, 5.85, 0, U0], ["footlocker", 9.1, 5.85, 0, U0], ["footlocker", 10.8, 5.85, 0, U0],
	["footlocker", 5.0, 10.0, 1, U0], ["desk_lamp", 5.0, 9.9, 1, U0 + 0.47, "dorm"], ["duffel", 8.2, 6.6, 1, U0],
	["sleeping_bag", 3.5, 11.6, 1, U0], ["lockers", 14.6, 7.6, 3, U0], ["farm:clothes_pile", 12.0, 6.4, 0, U0],
	# --- upper: kitchen and common room ----------------------------------------------------------------
	["farm:fridge", 2.7, 14.0, 1, U0], ["farm:counter", 2.62, 15.0, 1, U0], ["farm:counter_sink", 2.62, 16.0, 1, U0],
	["farm:stove", 2.62, 17.0, 1, U0], ["farm:counter", 2.62, 18.0, 1, U0], ["farm:upper_cabinet", 2.45, 15.5, 1, U0 + 1.5],
	["coffee_maker", 2.6, 18.1, 1, U0 + 0.92], ["radio_kitchen", 2.6, 15.2, 1, U0 + 0.92], ["farm:kettle", 2.6, 17.2, 1, U0 + 0.92],
	["farm:dining_table", 6.6, 17.4, 0, U0], ["farm:chair", 6.0, 16.6, 2, U0], ["farm:chair", 7.2, 16.6, 2, U0],
	["farm:chair", 6.6, 18.25, 0, U0], ["farm:chair", 5.6, 17.4, 1, U0], ["farm:mug", 6.4, 17.8, 0, U0 + 0.76],
	["farm:mug", 7.0, 17.2, 0, U0 + 0.76], ["papers", 6.9, 17.6, 1, U0 + 0.76], ["farm:plates", 6.4, 17.3, 0, U0 + 0.76],
	["farm:sofa", 11.5, 20.7, 0, U0], ["farm:tv_stand", 11.5, 17.4, 2, U0], ["farm:crt_tv", 11.5, 17.4, 2, U0 + 0.5],
	["farm:armchair", 13.9, 19.0, 3, U0], ["farm:coffee_table", 11.5, 19.3, 0, U0], ["farm:rug", 11.5, 19.4, 0, U0],
	["dartboard", 14.86, 16.0, 3, U0 + 1.6], ["farm:bookshelf", 8.8, 21.42, 2, U0], ["bulb_shade", 8.5, 17.5, 0, 9.4, "kitchen"],
	["farm:calendar", 2.32, 19.0, 1, U0 + 1.5], ["farm:picture", 6.5, 21.66, 0, U0 + 1.6],
	# --- upper: operations -------------------------------------------------------------------------
	["ops_table", 24.5, 18.0, 0, U0], ["farm:chair", 23.3, 16.8, 2, U0], ["farm:chair", 25.7, 16.8, 2, U0],
	["farm:chair", 26.2, 19.3, 0, U0], ["pinboard_string", 26.0, 14.14, 2, U0 + 1.55], ["chalkboard", 19.14, 17.8, 1, U0 + 1.5],
	["map_wall", 25.7, 21.66, 0, U0 + 1.55], ["filing_cabinet", 29.55, 15.0, 3, U0], ["filing_cabinet", 29.55, 15.7, 3, U0],
	["projector", 22.0, 18.0, 1, U0 + 0.91], ["desk_steel", 28.6, 20.8, 2, U0], ["radio_charger", 28.6, 20.9, 2, U0 + 0.76, ""],
	["desk_lamp", 28.0, 20.7, 2, U0 + 0.76, "ops_lamp"], ["office_chair", 28.6, 20.1, 0, U0], ["farm:mug", 25.4, 17.6, 0, U0 + 0.92],
	["bulb_shade", 24.5, 17.8, 0, 9.4, "ops"], ["papers", 23.6, 18.4, 1, U0 + 0.92], ["farm:boxes", 20.0, 21.0, 0, U0],
	# --- upper: laboratory ----------------------------------------------------------------------------
	["lab_bench", 35.8, 14.62, 2, U0], ["fume_hood", 37.3, 17.6, 3, U0], ["specimen_shelf", 30.45, 15.6, 1, U0],
	["lab_bench", 33.6, 19.0, 0, U0], ["microscope", 33.0, 19.0, 0, U0 + 0.905], ["jars", 34.4, 19.0, 0, U0 + 0.905],
	["jars", 36.2, 14.6, 2, U0 + 0.905], ["geiger", 35.0, 14.7, 2, U0 + 0.905], ["eeg", 36.95, 20.6, 3, U0],
	["office_chair", 33.4, 19.8, 2, U0], ["farm:fridge", 31.0, 21.2, 2, U0], ["tube_light", 34.0, 17.8, 1, 10.1, "lab"],
	# --- upper: the founders' office -----------------------------------------------------------------
	["desk_wood", 21.8, 6.8, 0, U0], ["office_chair", 21.8, 6.05, 2, U0], ["safe", 24.35, 3.8, 2, U0],
	["farm:bookshelf", 20.0, 3.62, 2, U0], ["filing_cabinet", 22.8, 3.66, 2, U0], ["farm:sofa", 19.6, 9.9, 1, U0],
	["desk_lamp", 21.2, 6.95, 0, U0 + 0.79, "founders"], ["typewriter", 22.2, 6.8, 0, U0 + 0.79], ["phone", 22.8, 7.0, 0, U0 + 0.79],
	["papers", 21.6, 6.6, 0, U0 + 0.79], ["map_wall", 24.86, 8.0, 3, U0 + 1.5], ["farm:picture", 22.0, 11.84, 2, U0 + 1.6],
	# --- upper: showers, washroom ---------------------------------------------------------------------
	["shower", 25.75, 3.9, 2, U0], ["shower", 27.5, 3.9, 2, U0], ["farm:washbasin", 28.6, 8.5, 3, U0],
	["farm:washbasin", 28.6, 9.7, 3, U0], ["farm:mirror", 28.86, 9.1, 3, U0 + 1.25], ["farm:towel", 26.4, 9.0, 0, U0],
	["farm:toilet", 15.6, 20.9, 0, U0], ["farm:toilet", 16.6, 20.9, 0, U0], ["farm:washbasin", 18.6, 16.0, 3, U0],
	# --- upper: the second dormitory, not yet touched ----------------------------------------------------
	["bunk_bare", 30.4, 4.4, 0, U0], ["bunk_bare", 32.2, 4.4, 0, U0], ["bunk_bare", 35.8, 4.4, 0, U0],
	["dust_sheet", 34.0, 9.5, 1, U0], ["dust_sheet", 31.0, 10.3, 0, U0], ["paint_cans", 36.6, 10.6, 0, U0],
	["ladder", 37.4, 8.0, 3, U0], ["farm:boxes", 33.2, 7.0, 1, U0], ["crates", 36.4, 7.0, 1, U0],
	# --- basement ------------------------------------------------------------------------------------
	["boiler", 22.0, 6.4, 0, B0], ["pipes", 22.6, 11.4, 0, 2.2], ["pipes", 32.0, 11.6, 0, 2.2], ["fuse_panel", 25.75, 9.5, 3, B0 + 1.3],
	["generator", 24.3, 4.2, 0, B0], ["farm:propane", 19.8, 4.0, 0, B0], ["bulb_shade", 22.6, 7.6, 0, 1.9, "boiler"],
	["archive_shelf", 30.0, 4.0, 0, B0], ["archive_shelf", 32.6, 4.0, 0, B0], ["archive_shelf", 35.6, 4.0, 0, B0],
	["archive_shelf", 30.0, 7.0, 0, B0], ["archive_shelf", 32.6, 7.0, 0, B0], ["archive_shelf", 35.6, 7.0, 0, B0],
	["archive_shelf", 33.0, 10.2, 0, B0], ["farm:boxes", 29.0, 10.6, 0, B0], ["bulb_shade", 33.0, 8.6, 0, 1.9, "archive"],
	["crates", 20.4, 15.2, 0, B0], ["water_drums", 20.2, 20.6, 0, B0], ["cot", 26.8, 17.5, 0, B0 + 0.0],
	["cd_radio", 23.6, 14.7, 2, B0], ["farm:chair", 23.6, 15.4, 0, B0], ["crates", 26.8, 20.9, 1, B0],
	["bulb_shade", 23.6, 18.0, 0, 1.9, "shelter"], ["geiger", 23.1, 14.8, 2, B0 + 0.765],
	["farm:chair", 36.9, 14.7, 3, B0], ["coil", 37.66, 16.6, 3, B0 + 1.3], ["candles", 33.0, 18.0, 0, B0],
	["papers", 32.6, 17.4, 0, B0], ["papers", 34.0, 19.0, 2, B0], ["receiver", 33.4, 18.4, 1, B0, "-"],
	# --- roof -----------------------------------------------------------------------------------
	["mast", 4.0, 5.0, 0, TOP], ["beacon", 4.0, 5.0, 0, TOP + 9.5, "mast"],
	["dish", 30.4, 8.0, 0, R0], ["folding_chair", 31.5, 8.7, 3, R0], ["thermos", 31.5, 8.1, 0, R0],
	["hvac", 20.5, 6.0, 0, R0], ["vent", 25.0, 9.0, 0, R0], ["vent", 14.0, 6.0, 0, R0], ["vent", 35.0, 15.5, 0, R0],
	["hatch", 17.0, 4.4, 0, R0], ["siren", 36.4, 20.8, 0, R0],
	["pole", 8.6, 18.0, 0, R0], ["pole", 32.4, 18.0, 0, R0], ["wire", 20.5, 18.0, 0, R0 + 2.95],
	["cable_run", 9.0, 13.0, 1, R0], ["cable_run", 15.0, 13.0, 1, R0], ["cable_run", 21.0, 13.0, 1, R0], ["cable_run", 27.0, 13.0, 1, R0],
	["cable_run", 30.0, 16.0, 0, R0], ["cable_run", 30.0, 19.4, 0, R0], ["cable_run", 6.1, 9.0, 0, R0],
	# --- outside --------------------------------------------------------------------------------
	["coax", 30.0, 22.12, 0, 7.4], ["coax", 30.0, 22.12, 0, 6.3],
	["police_lamp", 18.45, 22.18, 2, G0 + 2.9, "police_lamp"], ["alarm_bell", 14.6, 22.08, 2, G0 + 3.0],
	["street_lamp", -1.0, 25.1, 2, OUT, "street_w"], ["street_lamp", 30.0, 25.1, 2, OUT, "street_e"],
	["hydrant", 15.4, 24.8, 0, OUT], ["phone_booth", 36.5, 24.2, 2, OUT, ""], ["mailbox", 19.6, 24.9, 2, OUT],
	["news_box", 20.3, 24.95, 2, OUT], ["bench", 24.0, 24.7, 2, OUT], ["trash_can", 26.2, 24.95, 0, OUT],
	["bike_rack", 33.0, 24.75, 0, OUT], ["car_a", 8.0, 26.8, 1, OUT], ["car_b", 43.0, 6.6, 0, OUT], ["car_a", 47.0, 16.6, 2, OUT],
	["dumpster", 36.0, 1.4, 0, OUT], ["drums", 32.6, 1.2, 0, OUT], ["chain_fence", 21.0, -4.6, 0, OUT],
	["chain_fence", 31.0, -4.6, 0, OUT], ["chain_fence", 52.2, 8.0, 1, OUT], ["chain_fence", 52.2, 18.0, 1, OUT],
	["guy_anchor", 1.0, 1.0, 0, OUT],
]

## [tree model, x, z]
const TREES := [["oak_a", 5.0, 35.6], ["birch_a", 22.0, 35.6], ["oak_b", 40.0, 35.6], ["oak_a", -6.0, -1.5],
	["birch_a", 45.0, -3.0], ["oak_b", 55.0, 26.0], ["oak_a", -10.0, 14.0]]

var stats := {}
var levels := {}             ## level -> Node3D holding everything on it
var lighting: StationLighting
var figures: Array[StationFigure] = []
var listening: ListeningRoom
var _meshes := {}         ## model -> [original, experimental]


static func level_of(y: float) -> String:
	if y < L.OUTSIDE_Y - 0.5:
		return "basement"
	if y < U0 - 0.2:
		return "ground"
	if y < R0 - 0.2:
		return "upper"
	return "roof"


func build(l: StationLighting) -> void:
	lighting = l
	for lvl in ["basement", "ground", "upper", "roof", "outside", "basement_hi", "ground_hi", "upper_hi"]:
		var n := Node3D.new()
		n.name = "level_" + lvl
		add_child(n)
		levels[lvl] = n
	var t0 := Time.get_ticks_msec()
	_build_models()
	var t1 := Time.get_ticks_msec()
	var groups := {}           ## "level|shadow" -> [[model, transform]]
	var count := 0
	for p in PLACEMENTS:
		var name: String = p[0]
		var pos := Vector3(p[1], p[4], p[2])
		var lvl := level_of(pos.y)
		if pos.y >= OUT - 0.05 and (pos.z > L.BLD.end.y + 0.05 or pos.z < L.BLD.position.y - 0.05 or pos.x < L.BLD.position.x - 0.05 or pos.x > L.BLD.end.x + 0.05):
			lvl = "outside"
		if name == "mast" or name == "beacon":
			lvl = "outside"         # stays when the roof is off: it is the landmark
		elif lvl in ["basement", "ground", "upper"] and (pos.y > float(L.LEVEL_Y[lvl]) + 2.3 or name == "blinds"):
			lvl += "_hi"            # ceiling lamps, high shelves: hidden in that level's cut view
		var t := Transform3D(Basis(Vector3.UP, -int(p[3]) * PI * 0.5), pos)
		count += 1
		if name in GLOWING:
			var mi := MeshInstance3D.new()
			mi.name = name
			mi.transform = t
			(levels[lvl] as Node3D).add_child(mi)
			VisualStyle.swap(mi, _meshes[name][0], _meshes[name][1])
			var id: String = p[5] if p.size() > 5 else ""
			if id == "":
				mi.set_instance_shader_parameter("emit", 1.6)
			elif id != "-":
				lighting.register_lamp(id, mi)
			continue
		var shadow := name not in NO_SHADOW
		# merged per level and 8 m cell: lamps' shadow passes and culling only
		# touch the cells near them
		var key := "%s|%s|%d|%d" % [lvl, str(shadow), floori(pos.x / 8.0), floori(pos.z / 8.0)]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append([name, t])
	for key: String in groups:
		var parts := key.split("|")
		_merge(parts[0], parts[1] == "true", groups[key], parts[2] + "_" + parts[3])
	_trees()
	var t2 := Time.get_ticks_msec()
	listening = ListeningRoom.new()
	listening.name = "ListeningRoom"
	(levels["ground"] as Node3D).add_child(listening)
	var t3 := Time.get_ticks_msec()
	_figures()
	var t4 := Time.get_ticks_msec()
	lighting.set_night(lighting.night)
	stats = {"props": count, "models": _meshes.size(), "models_ms": t1 - t0, "place_ms": t2 - t1, "figures_ms": t4 - t3}


## Builds every model used (in parallel for the station's own models).
func _build_models() -> void:
	var names := []
	for p in PLACEMENTS:
		if not _meshes.has(p[0]) and not (p[0] as String).begins_with("farm:") and not names.has(p[0]):
			names.append(p[0])
	var jobs := []
	for n in names:
		jobs.append({"name": n, "orig": [], "exp": []})
	var task := WorkerThreadPool.add_group_task(_model_job.bind(jobs), jobs.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(task)
	for j in jobs:
		var o := ArrayMesh.new()
		if not (j["orig"] as Array).is_empty():
			o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, j["orig"])
			o.surface_set_material(0, VoxelModel.material(""))
		var e := ArrayMesh.new()
		if not (j["exp"] as Array).is_empty():
			e.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, j["exp"])
			e.surface_set_material(0, VisualStyle.material(""))
		_meshes[j["name"]] = [o, e]
	for p in PLACEMENTS:
		var n: String = p[0]
		if n.begins_with("farm:") and not _meshes.has(n):
			var fn := n.trim_prefix("farm:")
			_meshes[n] = [Props.model(fn), Props.model_e(fn)]


## Large models are smoothed from 2x coarser voxels (10 cm): rounded and a
## quarter of the triangles; detail at that size reads from the shapes.
const COARSE := ["fire_engine", "van", "car_a", "car_b", "dumpster", "hvac", "boiler", "phone_booth", "fume_hood"]


static func _model_job(i: int, jobs: Array) -> void:
	var j: Dictionary = jobs[i]
	var k := PropKit.new()
	StationModels.build(str(j["name"]), k)
	var g := k.grid()
	j["orig"] = VoxelMesher.build_arrays(g)
	if str(j["name"]) in COARSE:
		g = VoxelMesher.downsample(g, 2)
	var v := VoxelVolume.from_crusoe(g, Props.SHARP)
	j["exp"] = SelectiveMesher.build(v, 10, 0.6)


func _merge(lvl: String, shadows: bool, items: Array, cell: String) -> void:
	var merged := []
	for style in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := false
		for it in items:
			var m: ArrayMesh = _meshes[it[0]][style]
			if m.get_surface_count() > 0:
				st.append_from(m, 0, it[1])
				any = true
		var mesh: ArrayMesh = st.commit() if any else ArrayMesh.new()
		if mesh.get_surface_count() > 0:
			mesh.surface_set_material(0, VoxelModel.material("") if style == 0 else VisualStyle.material(""))
		var mi := MeshInstance3D.new()
		mi.name = "props_%s_%s_%s_%s" % [lvl, cell, "shadow" if shadows else "flat", "original" if style == 0 else "experimental"]
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(levels[lvl] as Node3D).add_child(mi)
		merged.append(mi)
	VisualStyle.pair(merged[0], merged[1])


## Street trees and the trees behind the station (the farm's models; one
## MultiMesh per model and look).
func _trees() -> void:
	var per := {}
	for t in TREES:
		if not per.has(t[0]):
			per[t[0]] = []
		(per[t[0]] as Array).append(Transform3D(Basis(Vector3.UP, float(t[1]) * 1.7), Vector3(t[1], OUT, t[2])))
	for name: String in per:
		var pair := []
		for style in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = Vegetation.model(name)["mesh"] if style == 0 else Vegetation.model_e(name)
			var xs: Array = per[name]
			mm.instance_count = xs.size()
			for i in xs.size():
				mm.set_instance_transform(i, xs[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "tree_%s_%d" % [name, style]
			mmi.multimesh = mm
			(levels["outside"] as Node3D).add_child(mmi)
			pair.append(mmi)
		VisualStyle.pair(pair[0], pair[1])


## The people: four of the organisation's members, off duty and at work.
func _figures() -> void:
	var specs := [
		[2, Vector3(28.6, G0, 15.85), 0.0, "sit_console"],       # Ade at the receivers, headphones on
		[0, Vector3(24.6, U0, 19.25), 0.15, "lean"],             # Ruth over the map table
		[1, Vector3(11.7, G0, 10.2), PI, "stand"],               # Tomas at the van's back doors
		[3, Vector3(6.6, U0, 18.3), 0.0, "sit"],                 # Harald at the kitchen table
	]
	for s in specs:
		var look := HunterLooks.look(int(s[0]))
		var f := StationFigure.new(look)
		f.pose = s[3]
		f.position = s[1]
		f.rotation.y = s[2]
		(levels[level_of((s[1] as Vector3).y)] as Node3D).add_child(f)
		f.smooth_parts(look)
		figures.append(f)


func set_level_visible(lvl: String, v: bool, ceiling := true) -> void:
	if levels.has(lvl):
		(levels[lvl] as Node3D).visible = v
	if levels.has(lvl + "_hi"):
		(levels[lvl + "_hi"] as Node3D).visible = v and ceiling


func set_night(v: bool) -> void:
	if listening != null:
		listening.night = v
