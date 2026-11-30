class_name Props
extends RefCounted
## M001: furniture and yard objects. Each model is built once from boxes
## (PropKit, 5 cm voxels) and shared by every placement. place() puts a
## MeshInstance3D in the scene and stamps hidden occupancy into the world
## (PROP_LOW: blocks movement only; PROP_TALL: also blocks sight).
## Placements are [model, x, z, yaw quarter turns, y (default floor), occupancy].

const R := VoxelModel.RIGID
const G := VoxelModel.GLOSSY
const S := VoxelModel.SOFT
const E := VoxelModel.EMISSIVE

const WOOD := 0x5e4632
const WOOD_D := 0x46342a
const WOOD_L := 0x7a6248
const FAB_SOFA := 0x4e5446
const FAB_CHAIR := 0x6a4a3a
const WHITE_GOODS := 0xb4b2a8
const STEEL := 0x6a6c6e
const CERAMIC := 0xc4c4bc

static var _models := {}
static var _grids := {}
static var _models_e := {}
## Visual pass: sharpness per material kind for the experimental props.
const SHARP := {VoxelModel.RIGID: 0.75, VoxelModel.SOFT: 0.28, VoxelModel.GLOSSY: 0.7, VoxelModel.EMISSIVE: 0.6, VoxelModel.LEAF: 0.2}
static var _sizes := {}

const F := 0.4   ## house floor height

## [model, x, z, quarter turns (0: front faces -Z), y, occupancy (0 none, 1 low, 2 tall)]
const PLACEMENTS := [
	# living room (doorways kept clear: front (20,24), bedroom (18,20), bath (22,20), arch (22,22))
	["sofa", 20.6, 22.9, 2, F, 1], ["coffee_table", 20.6, 21.7, 0, F, 1], ["rug", 20.6, 22.1, 0, F, 0],
	["tv_stand", 20.6, 20.4, 2, F, 1], ["crt_tv", 20.6, 20.42, 2, F + 0.5, 0],
	["armchair", 17.2, 21.9, 1, F, 1], ["side_table", 16.5, 23.5, 0, F, 1], ["phone_off_hook", 16.5, 23.5, 0, F + 0.55, 0],
	["floor_lamp", 16.6, 24.5, 0, F, 1], ["bookshelf", 16.3, 20.75, 1, F, 2], ["coat_rack", 22.6, 24.6, 0, F, 1],
	["boots", 21.4, 24.7, 0, F, 0], ["picture", 20.6, 20.12, 2, F + 1.55, 0],
	# kitchen
	["fridge", 27.55, 20.5, 3, F, 2], ["counter_sink", 27.6, 22.0, 3, F, 1], ["counter", 27.6, 23.2, 3, F, 1],
	["stove", 27.6, 24.2, 3, F, 1], ["upper_cabinet", 27.78, 24.2, 3, F + 1.5, 0], ["upper_cabinet", 27.78, 20.45, 3, F + 1.75, 0],
	["dining_table", 25.0, 23.0, 1, F, 1], ["chair", 24.35, 22.6, 1, F, 1], ["chair", 25.65, 22.6, 3, F, 1],
	["chair", 25.65, 23.5, 3, F, 1], ["chair_fallen", 24.2, 23.9, 1, F, 1],
	["plates", 25.0, 23.0, 1, F + 0.76, 0], ["ceiling_lamp", 25.5, 22.5, 0, F + 2.1, 0],
	# bedroom (door cell (18,19) clear)
	["bed", 18.0, 17.15, 0, F, 1], ["bedside", 16.55, 16.4, 0, F, 1], ["table_lamp", 16.6, 16.55, 0, F + 0.55, 0],
	["wardrobe", 20.55, 17.0, 3, F, 2], ["clothes_pile", 19.4, 19.3, 0, F, 0],
	# bathroom
	["bathtub", 21.95, 16.5, 0, F, 1], ["toilet", 23.6, 16.45, 0, F, 1], ["washbasin", 23.7, 18.6, 3, F, 1],
	["mirror", 23.88, 18.6, 3, F + 1.25, 0], ["ceiling_lamp_flat", 22.5, 18.0, 0, F + 2.45, 0],
	# utility (doors (25,19) and back door (26,16) clear)
	["washing_machine", 27.6, 16.45, 0, F, 1], ["shelves", 24.3, 17.6, 1, F, 2], ["freezer", 27.3, 19.5, 0, F, 1],
	["workbench", 27.65, 17.9, 3, F, 1], ["boxes", 24.4, 19.5, 0, F, 1], ["bare_bulb", 26.0, 18.0, 0, F + 2.25, 0],
	# porch and yard
	["porch_bench", 18.6, 25.45, 2, F, 1], ["porch_lamp", 21.5, 25.12, 2, F + 1.85, 0],
	["mailbox", 22.3, 33.1, 1, 0.0, 1], ["lamp_post", 14.2, 30.5, 0, 0.0, 1],
	["clothesline_post", 23.4, 29.0, 1, 0.0, 1], ["clothesline_post", 23.4, 33.0, 1, 0.0, 1], ["laundry", 23.4, 31.0, 1, 0.0, 0],
	["wheelbarrow", 32.2, 31.0, 1, 0.0, 1], ["trash_bins", 15.4, 25.9, 0, 0.0, 1], ["chopping_block", 30.6, 11.4, 0, 0.0, 1],
	["propane", 28.6, 17.6, 0, 0.0, 1], ["dog_bowl", 13.6, 27.9, 0, 0.0, 0], ["chain", 14.2, 27.5, 0, 0.0, 0],
	["crate", 10.2, 36.6, 0, 0.0, 1], ["jerrycans", 4.4, 33.4, 0, 0.0, 1],
	# refinement: everyday life, interrupted (small, never blocking)
	["grocery_bag", 20.55, 24.35, 1, F, 0], ["apples", 20.9, 23.95, 0, F, 0],
	["blanket", 21.35, 22.9, 2, F + 0.32, 0], ["book_open", 20.15, 22.8, 2, F + 0.5, 0],
	["fallen_photo", 16.95, 21.55, 0, F, 0], ["wall_clock", 17.4, 20.12, 2, F + 1.75, 0],
	["kettle", 27.6, 24.0, 3, F + 0.92, 0], ["mug", 27.62, 22.9, 3, F + 0.92, 0],
	["mug_tipped", 25.2, 23.35, 1, F + 0.76, 0], ["calendar", 23.12, 21.0, 1, F + 1.45, 0],
	["suitcase_open", 16.75, 18.95, 1, F, 0], ["slippers", 19.1, 18.55, 0, F, 0],
	["towel", 22.45, 19.0, 0, F, 0], ["laundry_basket", 25.6, 16.6, 0, F, 0],
	["fuse_box", 24.12, 17.2, 1, F + 1.4, 0], ["newspapers", 19.0, 26.45, 0, F, 0],
	["bicycle", 17.4, 30.6, 1, 0.0, 0], ["rake", 24.85, 30.3, 1, 0.0, 0],
	["watering_can", 27.6, 31.6, 0, 0.0, 0], ["ball", 16.3, 31.8, 0, 0.0, 0],
]


static func model(name: String) -> ArrayMesh:
	if not _models.has(name):
		var k := PropKit.new()
		var variant := ""
		match name:
			"sofa": _sofa(k)
			"coffee_table": _table(k, Vector3(1.1, 0.45, 0.6), WOOD, 0.05)
			"rug":
				k.add(Vector3(-1.2, 0, -0.85), Vector3(1.2, 0.05, 0.85), S, 0x5a3a32, 0.08, 3)
				k.add(Vector3(-1.05, 0.0, -0.7), Vector3(1.05, 0.05, 0.7), S, 0x6e4a3c, 0.08, 3)
			"tv_stand": _table(k, Vector3(1.2, 0.5, 0.45), WOOD_D, 0.05, true)
			"crt_tv": _tv(k)
			"armchair": _armchair(k)
			"side_table": _table(k, Vector3(0.45, 0.55, 0.45), WOOD, 0.05)
			"phone_off_hook":
				k.cbox(Vector3(0, 0.04, 0), Vector3(0.2, 0.08, 0.2), G, 0x3a3634)
				k.cbox(Vector3(0.18, 0.02, 0.12), Vector3(0.2, 0.05, 0.06), G, 0x3a3634)
			"floor_lamp": _floor_lamp(k)
			"bookshelf": _bookshelf(k)
			"coat_rack": _coat_rack(k)
			"boots":
				for s in [-0.12, 0.12]:
					k.cbox(Vector3(s, 0.05, 0), Vector3(0.12, 0.1, 0.28), R, 0x2e2620)
					k.cbox(Vector3(s, 0.17, 0.06), Vector3(0.12, 0.22, 0.12), R, 0x2e2620)
				k.cbox(Vector3(0.12, 0.05, 0.4), Vector3(0.12, 0.1, 0.28), R, 0x2a2622)          # one kicked aside
			"picture":
				k.cbox(Vector3(0, 0, 0), Vector3(0.7, 0.5, 0.05), R, 0x3e3024)
				k.cbox(Vector3(0, 0, -0.03), Vector3(0.6, 0.4, 0.02), R, 0x55604e, 0.2)
			"fridge":
				k.cbox(Vector3(0, 0.9, 0), Vector3(0.7, 1.8, 0.65), G, WHITE_GOODS, 0.03)
				k.cbox(Vector3(0, 1.25, -0.33), Vector3(0.66, 0.02, 0.02), R, 0x8a8880)
				k.cbox(Vector3(0.28, 1.0, -0.35), Vector3(0.04, 0.3, 0.04), G, STEEL)
				k.cbox(Vector3(0.28, 1.5, -0.35), Vector3(0.04, 0.2, 0.04), G, STEEL)
			"counter", "counter_sink": _counter(k, name == "counter_sink")
			"stove": _stove(k)
			"upper_cabinet":
				k.cbox(Vector3(0, 0.35, 0), Vector3(1.0, 0.7, 0.35), R, WOOD_L, 0.05)
				k.cbox(Vector3(0, 0.35, -0.18), Vector3(0.02, 0.66, 0.02), R, WOOD_D)
			"dining_table": _table(k, Vector3(1.4, 0.76, 0.9), WOOD_L, 0.07)
			"chair": _chair(k, false)
			"chair_fallen": _chair(k, true)
			"plates": _plates(k)
			"ceiling_lamp":
				k.cbox(Vector3(0, 0.55, 0), Vector3(0.03, 0.4, 0.03), R, 0x2a2a2a)
				k.add(Vector3(-0.22, 0.2, -0.22), Vector3(0.22, 0.35, 0.22), G, 0x6a6e5a)
				k.carve(Vector3(-0.17, 0.2, -0.17), Vector3(0.17, 0.3, 0.17))
				k.cbox(Vector3(0, 0.25, 0), Vector3(0.1, 0.1, 0.1), E, 0xf0e0b0, 0.0)
			"ceiling_lamp_flat":
				k.cbox(Vector3(0, 0.05, 0), Vector3(0.4, 0.1, 0.4), E, 0xdcdcd0, 0.0)
			"bare_bulb":
				k.cbox(Vector3(0, 0.45, 0), Vector3(0.02, 0.5, 0.02), R, 0x2a2a2a)
				k.cbox(Vector3(0, 0.15, 0), Vector3(0.1, 0.12, 0.1), E, 0xf0e0b8, 0.0)
			"bed": _bed(k)
			"bedside": _table(k, Vector3(0.5, 0.55, 0.45), WOOD, 0.05, true)
			"table_lamp":
				k.cbox(Vector3(0, 0.03, 0), Vector3(0.16, 0.06, 0.16), G, 0x4a4036)
				k.cbox(Vector3(0, 0.2, 0), Vector3(0.04, 0.3, 0.04), G, 0x4a4036)
				k.add(Vector3(-0.15, 0.3, -0.15), Vector3(0.15, 0.5, 0.15), E, 0xb8a888, 0.04)
				k.carve(Vector3(-0.1, 0.3, -0.1), Vector3(0.1, 0.5, 0.1))
			"wardrobe": _wardrobe(k)
			"clothes_pile":
				k.cbox(Vector3(0, 0.05, 0), Vector3(0.6, 0.1, 0.4), S, 0x5a4e5c, 0.15, 2)
				k.cbox(Vector3(0.1, 0.12, 0.05), Vector3(0.35, 0.08, 0.25), S, 0x3c4a5a, 0.15)
			"bathtub": _bathtub(k)
			"toilet":
				k.cbox(Vector3(0, 0.2, 0.05), Vector3(0.38, 0.4, 0.5), G, CERAMIC, 0.03)
				k.cbox(Vector3(0, 0.6, 0.27), Vector3(0.4, 0.4, 0.18), G, CERAMIC, 0.03)
				k.carve(Vector3(-0.13, 0.25, -0.15), Vector3(0.13, 0.41, 0.17))
			"washbasin":
				k.cbox(Vector3(0, 0.4, 0.1), Vector3(0.14, 0.8, 0.14), G, CERAMIC)
				k.add(Vector3(-0.28, 0.75, -0.2), Vector3(0.28, 0.88, 0.22), G, CERAMIC)
				k.carve(Vector3(-0.2, 0.8, -0.12), Vector3(0.2, 0.89, 0.14))
				k.cbox(Vector3(0, 0.95, 0.18), Vector3(0.04, 0.12, 0.04), G, STEEL)
			"mirror":
				k.cbox(Vector3(0, 0, 0), Vector3(0.5, 0.65, 0.04), G, 0x2a3036, 0.02)
				k.cbox(Vector3(0, 0, 0.01), Vector3(0.56, 0.71, 0.03), R, 0x8a8880)
			"washing_machine":
				k.cbox(Vector3(0, 0.43, 0), Vector3(0.6, 0.86, 0.6), G, WHITE_GOODS, 0.03)
				k.cbox(Vector3(0, 0.45, -0.31), Vector3(0.36, 0.36, 0.03), G, 0x3a4048)
			"shelves": _shelves(k)
			"freezer":
				k.cbox(Vector3(0, 0.42, 0), Vector3(1.1, 0.84, 0.65), G, WHITE_GOODS, 0.03)
				k.cbox(Vector3(0, 0.9, 0.08), Vector3(1.1, 0.06, 0.65), G, 0xa8a69c)       # lid ajar
			"workbench": _workbench(k)
			"boxes":
				k.cbox(Vector3(0, 0.2, 0), Vector3(0.5, 0.4, 0.4), R, 0x8a7458, 0.08)
				k.cbox(Vector3(0.05, 0.55, 0.0), Vector3(0.4, 0.3, 0.35), R, 0x7a6448, 0.08)
				k.cbox(Vector3(0.45, 0.15, 0.1), Vector3(0.35, 0.3, 0.35), R, 0x8a7458, 0.08)
			"porch_bench": _bench(k)
			"porch_lamp":
				k.cbox(Vector3(0, 0.0, 0.05), Vector3(0.12, 0.2, 0.06), G, 0x2a2a28)
				k.cbox(Vector3(0, -0.05, -0.06), Vector3(0.16, 0.22, 0.16), E, 0xd8c8a0, 0.02)
				k.cbox(Vector3(0, 0.1, -0.06), Vector3(0.2, 0.04, 0.2), G, 0x2a2a28)
			"mailbox":
				k.cbox(Vector3(0, 0.5, 0), Vector3(0.08, 1.0, 0.08), R, WOOD_D)
				k.cbox(Vector3(0, 1.1, 0), Vector3(0.24, 0.24, 0.45), G, 0x4a5048, 0.05)
				k.cbox(Vector3(0.14, 1.15, 0.12), Vector3(0.03, 0.2, 0.04), G, 0x6a2a24)
			"lamp_post": _lamp_post(k)
			"clothesline_post":
				k.cbox(Vector3(0, 1.0, 0), Vector3(0.1, 2.0, 0.1), R, WOOD_D)
				k.cbox(Vector3(0, 1.95, 0), Vector3(1.2, 0.08, 0.08), R, WOOD_D)
			"laundry": _laundry(k)
			"wheelbarrow": _wheelbarrow(k)
			"trash_bins":
				for s in [-0.36, 0.36]:
					k.cbox(Vector3(s, 0.5, 0), Vector3(0.6, 1.0, 0.65), G, 0x30342e, 0.05, 2)
					k.cbox(Vector3(s, 1.03, 0.0), Vector3(0.64, 0.06, 0.7), G, 0x262a24)
			"chopping_block":
				k.cbox(Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 0.5), R, 0x6a5440, 0.1)
				k.cbox(Vector3(0, 0.51, 0), Vector3(0.46, 0.02, 0.46), R, 0x8a7458, 0.1)
				k.cbox(Vector3(0.05, 0.62, 0.05), Vector3(0.05, 0.25, 0.04), R, 0x7a5a3a)   # axe handle
				k.cbox(Vector3(0.05, 0.53, 0.05), Vector3(0.05, 0.06, 0.16), G, 0x4a4c4e)
			"propane":
				k.cbox(Vector3(0, 0.6, 0), Vector3(0.36, 1.2, 0.36), G, 0x9a9890, 0.03)
				k.cbox(Vector3(0, 1.25, 0), Vector3(0.14, 0.1, 0.14), G, 0x6a6a60)
			"dog_bowl":
				k.add(Vector3(-0.12, 0, -0.12), Vector3(0.12, 0.08, 0.12), G, 0x7a2a24)
				k.carve(Vector3(-0.08, 0.03, -0.08), Vector3(0.08, 0.09, 0.08))
			"chain":
				for i in 12:
					k.cbox(Vector3(-0.6 + i * 0.1, 0.02, sin(i * 0.9) * 0.08), Vector3(0.06, 0.04, 0.04), G, 0x5a5856)
				k.cbox(Vector3(0.6, 0.05, 0.05), Vector3(0.14, 0.06, 0.1), R, 0x3a2a20)       # snapped collar
			"crate":
				k.cbox(Vector3(0, 0.3, 0), Vector3(1.0, 0.6, 0.6), R, 0x4a4c36, 0.05, 3)
				k.cbox(Vector3(0, 0.62, 0), Vector3(1.02, 0.04, 0.62), R, 0x3c3e2c)
			"jerrycans":
				for s in [-0.2, 0.2]:
					k.cbox(Vector3(s, 0.32, 0), Vector3(0.18, 0.64, 0.46), G, 0x3e4a36, 0.04)
			"grocery_bag":
				k.cbox(Vector3(0, 0.12, 0), Vector3(0.3, 0.24, 0.18), S, 0x9a8a6a, 0.08)
				k.cbox(Vector3(0.18, 0.04, 0.05), Vector3(0.12, 0.08, 0.1), G, 0xd8d0c0)          # milk carton on its side
			"apples":
				for i in 7:
					var a := i * 1.7
					var d := 0.12 + i * 0.09
					k.cbox(Vector3(cos(a) * d, 0.04, sin(a) * d * 0.6 - i * 0.04), Vector3(0.08, 0.08, 0.08), G, 0x7a2a20 if i % 3 else 0x8a6a24, 0.1)
			"blanket":
				k.cbox(Vector3(0, 0.2, 0), Vector3(0.8, 0.05, 0.6), S, 0x5a3a3a, 0.08, 3)
				k.cbox(Vector3(0.38, -0.05, 0.25), Vector3(0.05, 0.45, 0.4), S, 0x5a3a3a, 0.08, 3)
			"book_open":
				k.cbox(Vector3(0, 0.02, 0), Vector3(0.3, 0.04, 0.2), R, 0xd8d0bc)
				k.cbox(Vector3(0, 0.0, 0), Vector3(0.32, 0.02, 0.22), R, 0x3a4a5a)
			"fallen_photo":
				k.cbox(Vector3(0, 0.02, 0), Vector3(0.35, 0.03, 0.28), R, 0x3e3024)
				k.cbox(Vector3(0, 0.035, 0), Vector3(0.27, 0.01, 0.2), R, 0x8a7a68, 0.25)
				for i in 6:
					k.cbox(Vector3(0.25 + i * 0.06, 0.01, -0.1 + sin(i * 2.1) * 0.15), Vector3(0.05, 0.02, 0.04), G, 0xa8b4b8)
			"wall_clock":
				k.cbox(Vector3(0, 0, 0), Vector3(0.3, 0.3, 0.05), R, 0x4a3a2a)
				k.cbox(Vector3(0, 0, -0.03), Vector3(0.24, 0.24, 0.02), G, 0xd8d4c4)
				k.cbox(Vector3(0, 0.04, -0.045), Vector3(0.02, 0.1, 0.01), R, 0x1a1a1a)
				k.cbox(Vector3(0.04, 0, -0.045), Vector3(0.08, 0.02, 0.01), R, 0x1a1a1a)
			"kettle":
				k.cbox(Vector3(0, 0.08, 0), Vector3(0.2, 0.16, 0.2), G, 0x6a6c6e)
				k.cbox(Vector3(0, 0.2, 0), Vector3(0.06, 0.06, 0.16), G, 0x1a1a1a)
				k.cbox(Vector3(0, 0.1, -0.13), Vector3(0.04, 0.04, 0.08), G, 0x6a6c6e)
			"mug":
				k.cbox(Vector3(0, 0.05, 0), Vector3(0.1, 0.1, 0.1), G, 0xc8c0a8)
			"mug_tipped":
				k.cbox(Vector3(0, 0.05, 0), Vector3(0.1, 0.1, 0.12), G, 0x8a3a2a)
				k.cbox(Vector3(0.05, 0.0, -0.22), Vector3(0.3, 0.02, 0.3), G, 0x3a2418, 0.05)      # a dried coffee spill
			"calendar":
				k.cbox(Vector3(0, 0, 0), Vector3(0.3, 0.42, 0.02), R, 0xd8d4c8)
				k.cbox(Vector3(0, 0.1, -0.015), Vector3(0.26, 0.16, 0.01), R, 0x6a7a5a, 0.2)
			"suitcase_open":
				k.cbox(Vector3(0, 0.08, 0), Vector3(0.7, 0.16, 0.45), R, 0x4a3a30)
				k.carve(Vector3(-0.3, 0.06, -0.18), Vector3(0.3, 0.17, 0.18))
				k.cbox(Vector3(-0.1, 0.1, 0.0), Vector3(0.35, 0.06, 0.3), S, 0x6a7a8a, 0.15, 2)    # folded shirts
				k.cbox(Vector3(0, 0.3, 0.3), Vector3(0.7, 0.45, 0.05), R, 0x4a3a30)                # the open lid
			"slippers":
				for s in [-0.08, 0.1]:
					k.cbox(Vector3(s, 0.03, s * 0.8), Vector3(0.1, 0.06, 0.26), S, 0x7a5a6a)
			"towel":
				k.cbox(Vector3(0, 0.03, 0), Vector3(0.6, 0.06, 0.4), S, 0x8a9aa8, 0.1, 2)
			"laundry_basket":
				k.add(Vector3(-0.25, 0, -0.18), Vector3(0.25, 0.35, 0.18), R, 0xa89a7a, 0.08, 2)
				k.carve(Vector3(-0.21, 0.04, -0.14), Vector3(0.21, 0.36, 0.14))
				k.cbox(Vector3(0, 0.26, 0), Vector3(0.4, 0.12, 0.26), S, 0x9aa0a8, 0.15, 2)
			"fuse_box":
				k.cbox(Vector3(0, 0, 0), Vector3(0.36, 0.48, 0.1), G, 0x8a8c88)
				k.cbox(Vector3(0, 0, -0.051), Vector3(0.28, 0.36, 0.01), R, 0x2a2a2a)
				for r in 3:
					k.cbox(Vector3(-0.08, 0.12 - r * 0.1, -0.06), Vector3(0.18, 0.05, 0.02), G, 0xd8d4c8)
				k.cbox(Vector3(0.36, 0, -0.2), Vector3(0.02, 0.48, 0.34), G, 0x8a8c88)             # the door hangs open
			"newspapers":
				for i in 3:
					k.cbox(Vector3(i * 0.05, 0.03 + i * 0.03, i * 0.08), Vector3(0.3, 0.03, 0.2), R, 0xb8b4a8 if i % 2 else 0xa8a498, 0.1)
			"bicycle":
				# lying on its side in the grass
				for w in [-0.55, 0.55]:
					k.add(Vector3(w - 0.33, 0, -0.33), Vector3(w + 0.33, 0.05, 0.33), R, 0x1e1e1e)
					k.carve(Vector3(w - 0.27, 0, -0.27), Vector3(w + 0.27, 0.06, 0.27))
				k.cbox(Vector3(0, 0.06, 0), Vector3(1.0, 0.05, 0.05), G, 0x2a4a6a)
				k.cbox(Vector3(-0.15, 0.06, 0.15), Vector3(0.05, 0.05, 0.35), G, 0x2a4a6a)
				k.cbox(Vector3(0.45, 0.06, -0.25), Vector3(0.05, 0.05, 0.4), G, 0x5a5c5e)          # handlebar
			"rake":
				k.cbox(Vector3(0, 0.75, 0.1), Vector3(0.04, 1.5, 0.04), R, 0x6a5038)
				k.cbox(Vector3(0, 1.48, 0.12), Vector3(0.4, 0.04, 0.06), G, 0x5a5c5e)
			"watering_can":
				k.cbox(Vector3(0, 0.12, 0), Vector3(0.24, 0.24, 0.16), G, 0x4a6a5a)
				k.cbox(Vector3(0.18, 0.18, 0), Vector3(0.16, 0.04, 0.04), G, 0x4a6a5a)
			"ball":
				k.cbox(Vector3(0, 0.1, 0), Vector3(0.2, 0.2, 0.2), G, 0x8a2a24)
			_:
				k.cbox(Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 0.5), R, 0x808080)
		if name in ["laundry"]:
			variant = "plant"
		_sizes[name] = k.size()
		var g := k.grid()
		_grids[name] = g
		_models[name] = VoxelModel.mesh(g, Vector3.ZERO, variant)
	return _models[name]


## Visual pass: the selectively smoothed version of a model (cached).
static func model_e(name: String) -> ArrayMesh:
	if not _models_e.has(name):
		model(name)
		# M003: object-dependent smoothing (SmoothRules): hard parts stay voxels
		_models_e[name] = SmoothRules.mesh(_grids[name], "farm:" + name, "plant" if name == "laundry" else "")
	return _models_e[name]


## Places every PLACEMENTS entry under `parent`; returns {name: [nodes]}
## for the lights (lamp meshes get their emissive voxels driven by Lights).
static func place_all(parent: Node3D, world: WorldVoxels) -> Dictionary:
	var out := {}
	for p in PLACEMENTS:
		var mi := place(parent, world, p[0], Vector3(p[1], p[4], p[2]), int(p[3]), int(p[5]))
		if not out.has(p[0]):
			out[p[0]] = []
		(out[p[0]] as Array).append(mi)
	return out


static func place(parent: Node3D, world: WorldVoxels, name: String, pos: Vector3, quarter: int, occ: int) -> MeshInstance3D:
	var m := model(name)
	var mi := VoxelModel.instance(m, name not in ["rug", "plates", "phone_off_hook", "dog_bowl", "chain", "clothes_pile", "picture", "mirror",
		"apples", "book_open", "fallen_photo", "wall_clock", "mug", "mug_tipped", "calendar", "slippers", "towel", "newspapers", "ball"])
	mi.name = name
	mi.position = pos
	mi.rotation.y = -quarter * PI * 0.5
	parent.add_child(mi)
	if occ > 0 and world != null:
		var aabb := m.get_aabb()
		var t := Transform3D(Basis(Vector3.UP, mi.rotation.y), pos)
		var wa := t * aabb
		var a := wa.position + Vector3(0.05, 0.0, 0.05)
		var b := wa.end - Vector3(0.05, 0.0, 0.05)
		a.y = maxf(a.y, pos.y)
		b.y = maxf(b.y, a.y + 0.2)
		world.stamp(a, b, WorldVoxels.PROP_TALL if occ == 2 else WorldVoxels.PROP_LOW)
	return mi


# --- furniture ------------------------------------------------------------------------------

static func _table(k: PropKit, s: Vector3, col: int, top: float, closed := false) -> void:
	k.cbox(Vector3(0, s.y - top * 0.5, 0), Vector3(s.x, top, s.z), R, col, 0.06, 0)
	if closed:
		k.cbox(Vector3(0, (s.y - top) * 0.5 + 0.03, 0), Vector3(s.x - 0.04, s.y - top - 0.06, s.z - 0.04), R, VoxelArt.scale(col, 0.85), 0.05)
		k.cbox(Vector3(0, (s.y - top) * 0.5 + 0.03, -s.z * 0.5 + 0.02), Vector3(s.x * 0.8, 0.02, 0.02), R, VoxelArt.scale(col, 0.6))
	else:
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				k.cbox(Vector3(sx * (s.x * 0.5 - 0.05), (s.y - top) * 0.5, sz * (s.z * 0.5 - 0.05)), Vector3(0.05, s.y - top, 0.05), R, VoxelArt.scale(col, 0.85))
		k.cbox(Vector3(0, s.y - top - 0.04, 0), Vector3(s.x - 0.1, 0.05, s.z - 0.1), R, VoxelArt.scale(col, 0.8))


static func _sofa(k: PropKit) -> void:
	var c := FAB_SOFA
	k.cbox(Vector3(0, 0.22, 0.02), Vector3(2.0, 0.24, 0.85), S, c, 0.06)                   # base
	k.cbox(Vector3(0, 0.05, 0), Vector3(1.9, 0.1, 0.8), R, WOOD_D)
	for i in 3:
		k.cbox(Vector3(-0.6 + i * 0.6, 0.42, -0.02), Vector3(0.58, 0.14, 0.66), S, VoxelArt.scale(c, 1.06), 0.07)
		k.cbox(Vector3(-0.6 + i * 0.6, 0.66, 0.3), Vector3(0.58, 0.42, 0.18), S, VoxelArt.scale(c, 1.03), 0.07)
	k.cbox(Vector3(0, 0.5, 0.39), Vector3(2.0, 0.7, 0.12), S, VoxelArt.scale(c, 0.92))
	for s in [-1, 1]:
		k.cbox(Vector3(s * 0.95, 0.42, 0.02), Vector3(0.14, 0.42, 0.85), S, VoxelArt.scale(c, 0.95))
	k.cbox(Vector3(-0.55, 0.58, -0.05), Vector3(0.4, 0.2, 0.16), S, 0x6a5a44, 0.1)         # a cushion knocked askew


static func _armchair(k: PropKit) -> void:
	var c := FAB_CHAIR
	k.cbox(Vector3(0, 0.22, 0.02), Vector3(0.85, 0.26, 0.8), S, c, 0.06)
	k.cbox(Vector3(0, 0.42, -0.03), Vector3(0.6, 0.14, 0.66), S, VoxelArt.scale(c, 1.06))
	k.cbox(Vector3(0, 0.7, 0.32), Vector3(0.6, 0.6, 0.16), S, VoxelArt.scale(c, 1.02))
	for s in [-1, 1]:
		k.cbox(Vector3(s * 0.36, 0.45, 0.02), Vector3(0.13, 0.42, 0.8), S, VoxelArt.scale(c, 0.94))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			k.cbox(Vector3(sx * 0.36, 0.04, sz * 0.32), Vector3(0.06, 0.08, 0.06), R, WOOD_D)


static func _tv(k: PropKit) -> void:
	k.cbox(Vector3(0, 0.24, 0.05), Vector3(0.62, 0.48, 0.5), G, 0x2c2a28, 0.03)
	k.cbox(Vector3(0, 0.26, -0.21), Vector3(0.5, 0.36, 0.03), E, 0x8a96a0, 0.12)            # screen
	k.cbox(Vector3(0.22, 0.08, -0.21), Vector3(0.06, 0.04, 0.03), G, 0x5a5a56)
	k.cbox(Vector3(0.05, 0.52, 0.1), Vector3(0.02, 0.1, 0.02), G, 0x8a8a86)
	k.cbox(Vector3(-0.07, 0.55, 0.1), Vector3(0.02, 0.14, 0.02), G, 0x8a8a86)


static func _floor_lamp(k: PropKit) -> void:
	k.cbox(Vector3(0, 0.03, 0), Vector3(0.3, 0.06, 0.3), G, 0x3a3630)
	k.cbox(Vector3(0, 0.75, 0), Vector3(0.04, 1.4, 0.04), G, 0x3a3630)
	k.add(Vector3(-0.22, 1.35, -0.22), Vector3(0.22, 1.65, 0.22), E, 0xc0a880, 0.04)
	k.carve(Vector3(-0.16, 1.35, -0.16), Vector3(0.16, 1.65, 0.16))


static func _bookshelf(k: PropKit) -> void:
	var c := WOOD_D
	k.add(Vector3(-0.5, 0, -0.16), Vector3(0.5, 1.9, 0.16), R, c, 0.05)
	k.carve(Vector3(-0.45, 0.05, -0.16), Vector3(0.45, 1.85, 0.12))
	var cols := [0x5a2e2a, 0x2e3e4a, 0x4a4a2e, 0x6a5a3a, 0x3a2e3e, 0x7a6e5a, 0x2a3a2e]
	for sh in 4:
		var y := 0.05 + sh * 0.46
		k.cbox(Vector3(0, y + 0.43, -0.02), Vector3(0.9, 0.04, 0.28), R, c)
		var x := -0.43
		var i := sh * 5
		while x < 0.4:
			var w := 0.05 + 0.05 * float(i % 3 == 0)
			var h := 0.26 + 0.08 * VoxelMesher.hash3(i, sh, 3)
			if VoxelMesher.hash3(i, sh, 1) > 0.15:
				k.add(Vector3(x, y, -0.13), Vector3(x + w, y + h, 0.1), R, cols[i % cols.size()], 0.1)
			x += w
			i += 1


static func _coat_rack(k: PropKit) -> void:
	k.cbox(Vector3(0, 0.9, 0), Vector3(0.05, 1.8, 0.05), R, WOOD_D)
	k.cbox(Vector3(0, 0.03, 0), Vector3(0.4, 0.05, 0.4), R, WOOD_D)
	k.cbox(Vector3(0.08, 1.35, 0), Vector3(0.18, 0.6, 0.24), S, 0x3a3e46, 0.08, 2)            # a coat
	k.cbox(Vector3(-0.06, 1.55, 0.05), Vector3(0.1, 0.25, 0.14), S, 0x5a3a2a, 0.08)


static func _counter(k: PropKit, sink: bool) -> void:
	k.cbox(Vector3(0, 0.43, 0), Vector3(1.0, 0.86, 0.58), R, WOOD_L, 0.05)
	k.cbox(Vector3(0, 0.89, 0), Vector3(1.0, 0.05, 0.62), G, 0x6a6a62, 0.04)
	k.cbox(Vector3(0, 0.45, -0.3), Vector3(0.02, 0.8, 0.02), R, WOOD_D)
	k.cbox(Vector3(0, 0.05, -0.27), Vector3(1.0, 0.1, 0.05), R, 0x2a2622)
	if sink:
		k.carve(Vector3(-0.3, 0.75, -0.2), Vector3(0.3, 0.92, 0.2))
		k.cbox(Vector3(0, 0.76, 0), Vector3(0.6, 0.02, 0.4), G, STEEL)
		k.cbox(Vector3(0, 1.0, 0.24), Vector3(0.04, 0.18, 0.04), G, STEEL)
		k.cbox(Vector3(0, 1.08, 0.16), Vector3(0.04, 0.04, 0.16), G, STEEL)
	else:
		k.cbox(Vector3(-0.25, 0.96, 0.05), Vector3(0.22, 0.1, 0.3), G, 0x8a2a20, 0.05)       # a bread bin
		k.cbox(Vector3(0.28, 0.98, 0.1), Vector3(0.1, 0.14, 0.1), G, 0xc8c0a8)               # jar


static func _stove(k: PropKit) -> void:
	k.cbox(Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.6), G, WHITE_GOODS, 0.03)
	k.cbox(Vector3(0, 0.4, -0.31), Vector3(0.48, 0.42, 0.02), G, 0x2a2a2a)
	for sx in [-0.14, 0.14]:
		for sz in [-0.14, 0.14]:
			k.cbox(Vector3(sx, 0.91, sz), Vector3(0.16, 0.02, 0.16), G, 0x1e1e1e)
	k.cbox(Vector3(0.14, 0.97, -0.12), Vector3(0.24, 0.12, 0.24), G, 0x6a6c6a)             # a pot left on the hob


static func _chair(k: PropKit, fallen: bool) -> void:
	var c := WOOD_L
	if not fallen:
		k.cbox(Vector3(0, 0.45, 0), Vector3(0.44, 0.05, 0.44), R, c)
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				k.cbox(Vector3(sx * 0.19, 0.22, sz * 0.19), Vector3(0.05, 0.45, 0.05), R, VoxelArt.scale(c, 0.85))
		k.cbox(Vector3(-0.19, 0.7, 0.19), Vector3(0.05, 0.5, 0.05), R, VoxelArt.scale(c, 0.85))
		k.cbox(Vector3(0.19, 0.7, 0.19), Vector3(0.05, 0.5, 0.05), R, VoxelArt.scale(c, 0.85))
		k.cbox(Vector3(0, 0.85, 0.19), Vector3(0.44, 0.14, 0.04), R, c)
	else:
		# on its back: the seat vertical, the backrest on the floor
		k.cbox(Vector3(0, 0.22, 0.0), Vector3(0.44, 0.44, 0.05), R, c)
		for sx in [-1, 1]:
			for sy in [0, 1]:
				k.cbox(Vector3(sx * 0.19, 0.03 + sy * 0.38, -0.22), Vector3(0.05, 0.05, 0.45), R, VoxelArt.scale(c, 0.85))
		k.cbox(Vector3(0, 0.05, 0.4), Vector3(0.44, 0.06, 0.45), R, c)


static func _plates(k: PropKit) -> void:
	for p in [Vector3(-0.4, 0, -0.25), Vector3(0.4, 0, -0.25), Vector3(0.4, 0, 0.25)]:
		k.cbox(p + Vector3(0, 0.01, 0), Vector3(0.24, 0.02, 0.24), G, CERAMIC, 0.03)
		k.cbox(p + Vector3(0, 0.03, 0), Vector3(0.1, 0.02, 0.1), R, 0x6a4a2a, 0.2)
	k.cbox(Vector3(-0.35, 0.06, 0.25), Vector3(0.08, 0.12, 0.08), G, 0x9aa8a8, 0.03)       # a glass
	k.cbox(Vector3(0, 0.08, 0), Vector3(0.26, 0.16, 0.26), G, 0x5a5c5e, 0.03)              # pot


static func _bed(k: PropKit) -> void:
	k.cbox(Vector3(0, 0.2, 0), Vector3(1.6, 0.3, 2.05), R, WOOD, 0.05)
	k.cbox(Vector3(0, 0.45, 0.05), Vector3(1.5, 0.2, 1.95), S, 0xb0aca0, 0.04)              # mattress
	k.cbox(Vector3(0, 0.6, 0.35), Vector3(1.55, 0.12, 1.4), S, 0x4e5a6a, 0.08, 4)           # duvet, thrown back
	k.cbox(Vector3(0.45, 0.6, -0.55), Vector3(0.5, 0.12, 0.3), S, 0xc8c4b8)
	k.cbox(Vector3(-0.45, 0.6, -0.55), Vector3(0.5, 0.12, 0.3), S, 0xc8c4b8)
	k.cbox(Vector3(0, 0.6, -1.02), Vector3(1.64, 1.0, 0.08), R, WOOD_D, 0.05)               # headboard
	k.cbox(Vector3(0.75, 0.25, 1.1), Vector3(0.3, 0.05, 0.5), S, 0x4e5a6a, 0.08)            # duvet slid to the floor


static func _wardrobe(k: PropKit) -> void:
	k.cbox(Vector3(0, 1.0, 0), Vector3(1.1, 2.0, 0.58), R, WOOD, 0.05)
	k.cbox(Vector3(0, 1.0, -0.29), Vector3(0.02, 1.85, 0.02), R, WOOD_D)
	k.cbox(Vector3(-0.08, 1.05, -0.31), Vector3(0.03, 0.12, 0.03), G, 0x8a7a50)
	k.cbox(Vector3(0.08, 1.05, -0.31), Vector3(0.03, 0.12, 0.03), G, 0x8a7a50)


static func _bathtub(k: PropKit) -> void:
	k.add(Vector3(-0.85, 0, -0.38), Vector3(0.85, 0.55, 0.38), G, CERAMIC, 0.03)
	k.carve(Vector3(-0.75, 0.15, -0.28), Vector3(0.75, 0.56, 0.28))
	k.cbox(Vector3(0, 0.2, 0), Vector3(1.48, 0.06, 0.54), G, 0x3a4a4e, 0.1)                 # dark water
	k.cbox(Vector3(-0.78, 0.75, -0.33), Vector3(0.05, 0.4, 0.05), G, STEEL)


static func _shelves(k: PropKit) -> void:
	k.add(Vector3(-0.5, 0, -0.2), Vector3(0.5, 1.9, 0.2), R, 0x5a5e5a, 0.04)
	k.carve(Vector3(-0.46, 0.04, -0.2), Vector3(0.46, 1.86, 0.18))
	for sh in 4:
		var y := 0.4 + sh * 0.45
		k.cbox(Vector3(0, y, -0.01), Vector3(0.92, 0.03, 0.36), R, 0x5a5e5a)
		for j in 5:
			if VoxelMesher.hash3(j, sh, 8) > 0.3:
				var c: int = [0x9a7a3a, 0x6a3a2a, 0xa8a090, 0x3a5a3a][j % 4]
				k.cbox(Vector3(-0.35 + j * 0.17, y + 0.09, -0.03), Vector3(0.1, 0.16, 0.1), G, c, 0.05)


static func _workbench(k: PropKit) -> void:
	_table(k, Vector3(1.4, 0.9, 0.6), 0x6a5a44, 0.06)
	k.cbox(Vector3(-0.3, 0.97, 0), Vector3(0.3, 0.1, 0.2), G, 0x8a2a20)                     # toolbox
	k.cbox(Vector3(0.35, 0.93, 0.05), Vector3(0.3, 0.04, 0.05), G, 0x5a5c5e)
	k.cbox(Vector3(0, 1.4, 0.28), Vector3(1.3, 0.9, 0.04), R, 0x6a5a44, 0.06)              # pegboard


static func _bench(k: PropKit) -> void:
	k.cbox(Vector3(0, 0.45, 0), Vector3(1.4, 0.05, 0.4), R, 0x6a5440, 0.08, 2)
	k.cbox(Vector3(0, 0.75, 0.18), Vector3(1.4, 0.35, 0.05), R, 0x6a5440, 0.08, 2)
	for s in [-0.6, 0.6]:
		k.cbox(Vector3(s, 0.22, 0), Vector3(0.06, 0.45, 0.36), R, 0x4a3a2c)


static func _lamp_post(k: PropKit) -> void:
	k.cbox(Vector3(0, 2.1, 0), Vector3(0.14, 4.2, 0.14), R, 0x3a3228, 0.06)
	k.cbox(Vector3(0, 4.15, -0.3), Vector3(0.06, 0.06, 0.65), G, 0x2a2a2a)
	k.cbox(Vector3(0, 4.05, -0.6), Vector3(0.3, 0.1, 0.36), G, 0x2a2a2a)
	k.cbox(Vector3(0, 3.98, -0.6), Vector3(0.22, 0.04, 0.26), E, 0xe0c090, 0.0)


static func _laundry(k: PropKit) -> void:
	k.cbox(Vector3(-0.5, 1.95, 0), Vector3(0.02, 0.02, 4.0), R, 0x8a8a80, 0.0)
	k.cbox(Vector3(0.5, 1.95, 0), Vector3(0.02, 0.02, 4.0), R, 0x8a8a80, 0.0)
	# sheets and shirts hanging still in the dark
	k.cbox(Vector3(-0.5, 1.4, -1.0), Vector3(0.04, 1.1, 1.4), S, 0xa8a49a, 0.05)
	k.cbox(Vector3(0.5, 1.55, 0.6), Vector3(0.04, 0.8, 0.6), S, 0x6a7a8a, 0.08)
	k.cbox(Vector3(0.5, 1.6, 1.3), Vector3(0.04, 0.7, 0.5), S, 0x8a6a5a, 0.08)
	k.cbox(Vector3(-0.5, 1.5, 1.2), Vector3(0.04, 0.9, 1.0), S, 0xb8b4a8, 0.05)


static func _wheelbarrow(k: PropKit) -> void:
	k.add(Vector3(-0.35, 0.3, -0.5), Vector3(0.35, 0.65, 0.4), G, 0x4a5a4a, 0.08)
	k.carve(Vector3(-0.3, 0.36, -0.45), Vector3(0.3, 0.66, 0.35))
	k.cbox(Vector3(0, 0.18, -0.6), Vector3(0.08, 0.36, 0.36), R, 0x1e1e1e)
	for s in [-0.25, 0.25]:
		k.cbox(Vector3(s, 0.45, 0.6), Vector3(0.05, 0.05, 0.7), R, WOOD_D)
		k.cbox(Vector3(s, 0.15, 0.25), Vector3(0.05, 0.3, 0.05), R, 0x3a3a3a)


static func _plates_unused() -> void:
	pass
