class_name StationModels
extends RefCounted
## M002: the station's furniture, equipment, vehicles and roof gear, built
## from boxes (PropKit, 5 cm voxels) once and shared by every placement.
## The farm's models (Props) are reused by name with a "farm:" prefix.
## Local space: origin on the floor at the footprint centre, -Z = the front.
## Era: municipal 1950s-70s furniture, the organisation's 1980s electronics.

const R := VoxelModel.RIGID
const G := VoxelModel.GLOSSY
const S := VoxelModel.SOFT
const E := VoxelModel.EMISSIVE
const LF := VoxelModel.LEAF

const STEEL_G := 0x5a6258        ## government-issue steel, grey-green
const STEEL_D := 0x3e4440
const BEIGE := 0x9a9480          ## 1980s equipment plastic
const BLACK := 0x1e1e20
const WOOD := 0x5e4632
const WOOD_D := 0x46342a
const PAPER := 0xc8c2b0
const CHROME := 0x8a8c8a
const FIRE_RED := 0x7a2620


static func build(name: String, k: PropKit) -> String:
	## Fills `k`; returns the material variant ("" or "plant").
	match name:
		# --- offices -----------------------------------------------------------------
		"desk_steel":
			k.cbox(Vector3(0, 0.735, 0), Vector3(1.5, 0.05, 0.75), G, 0x6a6e64)
			k.cbox(Vector3(0.45, 0.36, 0), Vector3(0.5, 0.7, 0.7), R, STEEL_G)
			k.cbox(Vector3(-0.68, 0.36, 0), Vector3(0.1, 0.7, 0.7), R, STEEL_G)
			for i in 3:
				k.cbox(Vector3(0.45, 0.15 + i * 0.22, -0.355), Vector3(0.44, 0.02, 0.02), R, STEEL_D)
				k.cbox(Vector3(0.45, 0.24 + i * 0.22, -0.36), Vector3(0.12, 0.03, 0.03), G, CHROME)
			k.cbox(Vector3(-0.15, 0.4, 0.33), Vector3(1.0, 0.6, 0.04), R, STEEL_G)
		"desk_wood":
			k.cbox(Vector3(0, 0.74, 0), Vector3(1.5, 0.05, 0.8), R, WOOD)
			for s in [-1, 1]:
				k.cbox(Vector3(s * 0.5, 0.36, 0), Vector3(0.45, 0.72, 0.75), R, WOOD_D)
				for i in 3:
					k.cbox(Vector3(s * 0.5, 0.15 + i * 0.22, -0.38), Vector3(0.35, 0.02, 0.02), R, 0x2e2218)
		"office_chair":
			k.cbox(Vector3(0, 0.03, 0), Vector3(0.6, 0.04, 0.08), R, BLACK)
			k.cbox(Vector3(0, 0.03, 0), Vector3(0.08, 0.04, 0.6), R, BLACK)
			k.cbox(Vector3(0, 0.25, 0), Vector3(0.05, 0.4, 0.05), G, CHROME)
			k.cbox(Vector3(0, 0.47, 0), Vector3(0.48, 0.08, 0.46), S, 0x3a3430)
			k.cbox(Vector3(0, 0.78, 0.22), Vector3(0.44, 0.5, 0.07), S, 0x3a3430)
		"filing_cabinet", "filing_open":
			k.cbox(Vector3(0, 0.665, 0), Vector3(0.47, 1.33, 0.62), G, STEEL_G)
			for i in 4:
				var y := 0.18 + i * 0.32
				k.cbox(Vector3(0, y + 0.13, -0.315), Vector3(0.43, 0.02, 0.02), R, STEEL_D)
				k.cbox(Vector3(0, y, -0.32), Vector3(0.14, 0.03, 0.03), G, CHROME)
				k.cbox(Vector3(0, y + 0.05, -0.315), Vector3(0.08, 0.04, 0.01), R, PAPER)
			if name == "filing_open":
				k.cbox(Vector3(0, 0.82, -0.55), Vector3(0.43, 0.28, 0.5), G, STEEL_G)
				k.cbox(Vector3(0, 0.93, -0.55), Vector3(0.38, 0.1, 0.45), R, 0xb8a888, 0.15, 1)
		"typewriter":
			k.cbox(Vector3(0, 0.06, 0), Vector3(0.44, 0.12, 0.36), G, 0x3a4a44)
			k.cbox(Vector3(0, 0.15, 0.1), Vector3(0.48, 0.07, 0.1), G, BLACK)
			k.cbox(Vector3(0, 0.2, 0.12), Vector3(0.24, 0.12, 0.01), R, PAPER)
		"phone":
			k.cbox(Vector3(0, 0.04, 0), Vector3(0.2, 0.08, 0.22), G, 0x2a2a28)
			k.cbox(Vector3(0, 0.1, 0), Vector3(0.22, 0.05, 0.06), G, 0x2a2a28)
		"papers":
			for i in 5:
				k.cbox(Vector3(sin(i * 2.1) * 0.15, 0.01 + i * 0.012, cos(i * 1.7) * 0.1), Vector3(0.22, 0.01, 0.3), R, PAPER if i % 2 else 0xb4ae9c)
		"counter":
			k.cbox(Vector3(0, 0.5, 0), Vector3(2.0, 1.0, 0.5), R, WOOD_D)
			k.cbox(Vector3(0, 1.03, -0.04), Vector3(2.04, 0.06, 0.62), R, WOOD)
			for i in 5:
				k.cbox(Vector3(-0.8 + i * 0.4, 0.5, -0.26), Vector3(0.3, 0.8, 0.02), R, 0x4e3a2c)
			k.cbox(Vector3(0.6, 1.1, 0), Vector3(0.3, 0.06, 0.2), G, 0x8a7a50)        # desk bell
			k.cbox(Vector3(-0.5, 1.08, 0.05), Vector3(0.35, 0.02, 0.25), R, PAPER)    # sign-in book
		"bench":
			k.cbox(Vector3(0, 0.44, 0), Vector3(1.8, 0.05, 0.42), R, WOOD, 0.08, 2)
			k.cbox(Vector3(0, 0.8, 0.2), Vector3(1.8, 0.35, 0.05), R, WOOD, 0.08, 2)
			for s in [-0.8, 0.8]:
				k.cbox(Vector3(s, 0.22, 0), Vector3(0.06, 0.44, 0.4), G, STEEL_D)
		"noticeboard":
			k.cbox(Vector3(0, 0, 0), Vector3(1.4, 0.95, 0.04), R, 0x7a5a3a, 0.15)
			k.cbox(Vector3(0, 0, 0.01), Vector3(1.5, 1.05, 0.03), R, WOOD_D)
			for i in 9:
				var c: int = [PAPER, 0xd8d0a0, 0xb8c4c8, 0xc8b0a0][i % 4]
				k.cbox(Vector3(-0.55 + (i % 4) * 0.36, 0.3 - (i / 4) * 0.32 + sin(i * 3.0) * 0.03, -0.025), Vector3(0.24, 0.3, 0.01), R, c)
		"water_cooler":
			k.cbox(Vector3(0, 0.45, 0), Vector3(0.36, 0.9, 0.36), G, 0xb0aca0)
			k.cbox(Vector3(0, 1.1, 0), Vector3(0.3, 0.42, 0.3), G, 0x6a8a9a, 0.05)
		"safe":
			k.cbox(Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 0.65), G, 0x2e3430)
			k.cbox(Vector3(0.1, 0.5, -0.33), Vector3(0.14, 0.14, 0.03), G, CHROME)
		"wastebasket":
			k.add(Vector3(-0.14, 0, -0.14), Vector3(0.14, 0.32, 0.14), G, STEEL_D)
			k.carve(Vector3(-0.11, 0.04, -0.11), Vector3(0.11, 0.33, 0.11))
			k.cbox(Vector3(0, 0.26, 0), Vector3(0.18, 0.06, 0.16), R, PAPER, 0.2)
		"desk_lamp":
			k.cbox(Vector3(0, 0.02, 0), Vector3(0.16, 0.04, 0.16), G, 0x2a3a2e)
			k.cbox(Vector3(0, 0.2, 0.04), Vector3(0.03, 0.36, 0.03), G, 0x2a3a2e)
			k.add(Vector3(-0.1, 0.32, -0.16), Vector3(0.1, 0.42, 0.04), G, 0x2a3a2e)
			k.cbox(Vector3(0, 0.33, -0.06), Vector3(0.12, 0.03, 0.12), E, 0xf0d8a0, 0.0)
		"tube_light":
			k.cbox(Vector3(0, 0.05, 0), Vector3(1.3, 0.06, 0.2), G, 0x8a8a84)
			k.cbox(Vector3(0, 0.0, 0), Vector3(1.2, 0.05, 0.08), E, 0xe0ecf0, 0.0)
		"bulb_shade":
			k.cbox(Vector3(0, 0.5, 0), Vector3(0.03, 0.6, 0.03), R, 0x2a2a2a)
			k.add(Vector3(-0.2, 0.08, -0.2), Vector3(0.2, 0.22, 0.2), G, 0x3a4a3e)
			k.carve(Vector3(-0.16, 0.08, -0.16), Vector3(0.16, 0.18, 0.16))
			k.cbox(Vector3(0, 0.12, 0), Vector3(0.1, 0.1, 0.1), E, 0xf0d8a8, 0.0)
		# --- M003 light fixtures --------------------------------------------------------
		"pendant":
			# an enamel shade on a cord (origin at its base; the cord reaches 0.9 m up)
			k.cbox(Vector3(0, 0.6, 0), Vector3(0.025, 0.6, 0.025), R, 0x1e1e1e)
			k.add(Vector3(-0.24, 0.04, -0.24), Vector3(0.24, 0.16, 0.24), G, 0x3e4a40)
			k.add(Vector3(-0.12, 0.16, -0.12), Vector3(0.12, 0.3, 0.12), G, 0x3e4a40)
			k.carve(Vector3(-0.2, 0.04, -0.2), Vector3(0.2, 0.12, 0.2))
			k.cbox(Vector3(0, 0.1, 0), Vector3(0.1, 0.08, 0.1), E, 0xf4dcb0, 0.0)
		"highbay":
			k.cbox(Vector3(0, 0.55, 0), Vector3(0.03, 0.7, 0.03), R, 0x1e1e1e)
			k.add(Vector3(-0.32, 0.0, -0.32), Vector3(0.32, 0.14, 0.32), G, 0x4a4e48)
			k.add(Vector3(-0.18, 0.14, -0.18), Vector3(0.18, 0.24, 0.18), G, 0x4a4e48)
			k.carve(Vector3(-0.28, 0.0, -0.28), Vector3(0.28, 0.08, 0.28))
			k.cbox(Vector3(0, 0.06, 0), Vector3(0.14, 0.1, 0.14), E, 0xf0d8a8, 0.0)
		"sconce":
			# a wall lamp: back plate on the wall (+Z), a frosted shade
			k.cbox(Vector3(0, 0, 0.05), Vector3(0.12, 0.2, 0.03), G, 0x6a5a3a)
			k.cbox(Vector3(0, -0.02, -0.06), Vector3(0.03, 0.03, 0.2), G, 0x6a5a3a)
			k.cbox(Vector3(0, 0.04, -0.17), Vector3(0.16, 0.16, 0.16), E, 0xe8d8b8, 0.0)
		"gooseneck":
			# an exterior barn light over a door: wall plate, curved arm, shade
			k.cbox(Vector3(0, 0, 0.04), Vector3(0.14, 0.2, 0.04), G, 0x2e3430)
			for i in 6:
				var a := i / 5.0
				k.cbox(Vector3(0, 0.1 * sin(a * PI) + a * -0.06, -a * 0.45), Vector3(0.04, 0.04, 0.1), G, 0x2e3430)
			k.add(Vector3(-0.2, -0.22, -0.75), Vector3(0.2, -0.08, -0.35), G, 0x2e3430)
			k.carve(Vector3(-0.16, -0.22, -0.71), Vector3(0.16, -0.14, -0.39))
			k.cbox(Vector3(0, -0.17, -0.55), Vector3(0.1, 0.08, 0.1), E, 0xf0d0a0, 0.0)
		"picture_light":
			# a brass picture lamp over the evidence board
			k.cbox(Vector3(0, 0, 0.03), Vector3(0.08, 0.1, 0.03), G, 0x8a7444)
			k.cbox(Vector3(0, 0.02, -0.1), Vector3(0.03, 0.03, 0.22), G, 0x8a7444)
			k.cbox(Vector3(0, 0, -0.22), Vector3(1.2, 0.07, 0.08), G, 0x8a7444)
			k.cbox(Vector3(0, -0.04, -0.22), Vector3(1.1, 0.02, 0.05), E, 0xf4e0b8, 0.0)
		# --- M003 the Command Center --------------------------------------------------
		"model_table":
			# a heavy work table, the region model sits on its top (0.82 m)
			k.cbox(Vector3(0, 0.79, 0), Vector3(3.4, 0.06, 2.8), R, 0x4e3a2a)
			k.cbox(Vector3(0, 0.7, -1.38), Vector3(3.4, 0.12, 0.04), R, 0x3e2e22)
			k.cbox(Vector3(0, 0.7, 1.38), Vector3(3.4, 0.12, 0.04), R, 0x3e2e22)
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					k.cbox(Vector3(sx * 1.6, 0.38, sz * 1.3), Vector3(0.1, 0.76, 0.1), R, 0x3e2e22)
			k.cbox(Vector3(0, 0.18, 0), Vector3(3.2, 0.04, 2.6), R, 0x46342a)          # lower shelf
			for i in 6:
				k.cbox(Vector3(-1.2 + i * 0.45, 0.25, 0.2 * sin(i)), Vector3(0.35, 0.1, 0.45), R, [0xb8b0a0, 0x9a8a6a, 0xa8a090][i % 3])   # rolled maps, folders
		"evidence_frame":
			# the frame round the evidence board (the board itself is a textured panel)
			k.cbox(Vector3(0, 0.0, 0.04), Vector3(5.8, 0.08, 0.06), R, 0x3a2c20)
			k.cbox(Vector3(0, 2.02, 0.04), Vector3(5.8, 0.08, 0.06), R, 0x3a2c20)
			for sx in [-2.86, 2.86]:
				k.cbox(Vector3(sx, 1.01, 0.04), Vector3(0.08, 2.1, 0.06), R, 0x3a2c20)
			k.cbox(Vector3(0, 1.01, 0.06), Vector3(5.7, 2.0, 0.02), R, 0x6e5236)        # cork backing
			k.cbox(Vector3(-2.3, -0.06, -0.06), Vector3(0.8, 0.04, 0.12), R, 0x3a2c20)  # a ledge with a few things on it
			k.cbox(Vector3(-2.5, -0.01, -0.06), Vector3(0.12, 0.06, 0.03), G, 0xa02a24)
			k.cbox(Vector3(-2.2, -0.01, -0.06), Vector3(0.14, 0.04, 0.06), R, 0xc8c0a8)
		"blinds":
			for i in 18:
				k.cbox(Vector3(0, 0.06 + i * 0.1, 0), Vector3(1.4, 0.03, 0.06), R, 0xa8a290, 0.04)
			k.cbox(Vector3(0, 1.85, 0), Vector3(1.44, 0.06, 0.08), R, 0x8a8478)
		"map_wall":
			k.cbox(Vector3(0, 0, 0.01), Vector3(1.6, 1.1, 0.02), R, 0xb8b4a0)
			_map_paint(k, Vector3(0, 0, -0.005), Vector2(1.5, 1.0), 0.01, false)
			for i in 7:
				k.cbox(Vector3(-0.6 + fmod(i * 0.37, 1.2), 0.35 - fmod(i * 0.23, 0.7), -0.02), Vector3(0.03, 0.03, 0.03), G, 0xc02a20)
		# --- the Listening Room --------------------------------------------------------
		"console":
			# a 1970s dispatch console: desk, a sloped panel of switches and dials
			k.cbox(Vector3(0, 0.74, 0.05), Vector3(2.4, 0.05, 0.85), G, 0x4a4e48)
			k.cbox(Vector3(0, 0.36, 0.32), Vector3(2.36, 0.72, 0.3), R, 0x50544c)
			for s in [-1.15, 1.15]:
				k.cbox(Vector3(s, 0.36, 0.0), Vector3(0.06, 0.72, 0.8), R, 0x50544c)
			k.cbox(Vector3(0, 1.0, 0.38), Vector3(2.4, 0.5, 0.18), G, 0x5a5e56)
			k.cbox(Vector3(0, 1.3, 0.42), Vector3(2.4, 0.12, 0.12), G, 0x4a4e48)
			k.cbox(Vector3(0, 1.38, 0.28), Vector3(2.4, 0.04, 0.46), G, 0x4a4e48)                   # equipment shelf
			for s in [-1.15, 1.15]:
				k.cbox(Vector3(s, 1.2, 0.28), Vector3(0.05, 0.36, 0.4), G, 0x4a4e48)
			for i in 16:
				var x := -1.05 + i * 0.14
				k.cbox(Vector3(x, 0.92, 0.28), Vector3(0.04, 0.06, 0.04), G, [0xd8d4c0, BLACK, 0x8a2a20, 0xd8d4c0][i % 4])
				k.cbox(Vector3(x, 1.08, 0.28), Vector3(0.05, 0.05, 0.03), G, BLACK)
			for i in 3:
				k.cbox(Vector3(-0.7 + i * 0.7, 1.18, 0.285), Vector3(0.22, 0.1, 0.02), E, 0xd8b060, 0.0)   # meter faces
			k.cbox(Vector3(0.75, 0.8, -0.05), Vector3(0.16, 0.06, 0.12), G, BLACK)                    # desk mic base
			k.cbox(Vector3(0.75, 0.95, 0.0), Vector3(0.02, 0.28, 0.02), G, CHROME)
			k.cbox(Vector3(0.75, 1.1, -0.06), Vector3(0.05, 0.08, 0.1), G, 0x3a3a3a)
		"radio_rack":
			k.add(Vector3(-0.3, 0, -0.25), Vector3(0.3, 1.9, 0.25), G, 0x3a3e3a)
			k.carve(Vector3(-0.26, 0.06, -0.26), Vector3(0.26, 1.86, 0.2))
			var units := [[0.2, 0x5a5a54], [0.35, BEIGE], [0.25, 0x2e302e], [0.3, 0x6a665a], [0.25, 0x2e302e], [0.3, BEIGE]]
			var y := 0.08
			for u in units:
				var h: float = u[0]
				k.cbox(Vector3(0, y + h * 0.5, 0.0), Vector3(0.5, h - 0.02, 0.42), G, u[1])
				k.cbox(Vector3(-0.1, y + h * 0.55, -0.215), Vector3(0.18, h * 0.4, 0.01), E, 0xd89848 if int(y * 10) % 2 == 0 else 0x88c888, 0.0)
				for j in 3:
					k.cbox(Vector3(0.08 + j * 0.06, y + h * 0.4, -0.22), Vector3(0.035, 0.035, 0.02), G, BLACK)
				y += h
		"receiver":
			k.cbox(Vector3(0, 0.11, 0), Vector3(0.48, 0.22, 0.34), G, 0x5e5a50)
			k.cbox(Vector3(-0.08, 0.13, -0.17), Vector3(0.24, 0.08, 0.01), E, 0xd89a48, 0.0)
			k.cbox(Vector3(0.16, 0.11, -0.18), Vector3(0.08, 0.08, 0.03), G, BLACK)
			k.cbox(Vector3(-0.2, 0.22, 0.1), Vector3(0.01, 0.4, 0.01), G, CHROME)                   # telescopic antenna
		"scope":
			k.cbox(Vector3(0, 0.15, 0), Vector3(0.36, 0.3, 0.42), G, 0x7a7e78)
			k.cbox(Vector3(-0.06, 0.16, -0.21), Vector3(0.2, 0.18, 0.01), R, 0x101410)
			for j in 4:
				k.cbox(Vector3(0.12, 0.08 + j * 0.05, -0.22), Vector3(0.03, 0.03, 0.02), G, BLACK)
		"crt":
			k.cbox(Vector3(0, 0.2, 0.04), Vector3(0.42, 0.38, 0.42), G, BEIGE)
			k.cbox(Vector3(0, 0.2, 0.24), Vector3(0.3, 0.26, 0.1), G, 0x8a8472)
			k.cbox(Vector3(0, 0.2, -0.17), Vector3(0.34, 0.28, 0.01), R, 0x0e100e)
			k.cbox(Vector3(0, 0.005, 0.04), Vector3(0.3, 0.01, 0.3), G, 0x7a7462)
		"reel":
			k.cbox(Vector3(0, 0.1, 0), Vector3(0.5, 0.2, 0.42), G, 0x4a4a46)
			k.cbox(Vector3(0, 0.25, 0.12), Vector3(0.5, 0.3, 0.06), G, 0x3a3a38)
			for s in [-0.12, 0.12]:
				k.cbox(Vector3(s, 0.205, 0.0), Vector3(0.05, 0.02, 0.05), G, CHROME)
		"patch_panel":
			k.cbox(Vector3(0, 0, 0.02), Vector3(1.0, 0.6, 0.05), G, 0x3a3c3a)
			for r in 4:
				for c in 12:
					k.cbox(Vector3(-0.44 + c * 0.08, 0.2 - r * 0.13, -0.01), Vector3(0.03, 0.03, 0.02), G, BLACK)
			# dangling patch cords
			for i in 7:
				var x := -0.4 + i * 0.13
				var col: int = [0xa83a2a, 0xc8b040, 0x3a5a8a, 0xb8b4a8][i % 4]
				k.cbox(Vector3(x, -0.3 - (i % 3) * 0.1, -0.04), Vector3(0.02, 0.5 + (i % 3) * 0.2, 0.02), R, col)
		"coax":
			for i in 5:
				k.cbox(Vector3(i * 0.035 - 0.07, 1.6, 0), Vector3(0.025, 3.2, 0.025), R, [BLACK, 0x2a2a2a, 0x3a3a34][i % 3])
			for i in 6:
				k.cbox(Vector3(0, 0.4 + i * 0.5, 0), Vector3(0.22, 0.03, 0.05), R, 0x6a6a60)   # cable ties
		"headphones":
			k.cbox(Vector3(0, 0.18, 0), Vector3(0.16, 0.03, 0.04), R, BLACK)
			for s in [-0.09, 0.09]:
				k.cbox(Vector3(s, 0.1, 0), Vector3(0.04, 0.1, 0.08), S, 0x2a2a2a)
		"corkboard":
			k.cbox(Vector3(0, 0, 0.02), Vector3(2.2, 1.2, 0.04), R, 0x7a5a3a, 0.15)
			for i in 18:
				var x := -0.95 + fmod(i * 0.47, 1.9)
				var y := 0.42 - fmod(i * 0.31, 0.85)
				k.cbox(Vector3(x, y, -0.005), Vector3(0.2, 0.26, 0.01), R, [PAPER, 0xd8d0a0, 0xa8b4b8, 0xb8a080][i % 4])
				# handwritten lines
				for ln in 4:
					k.cbox(Vector3(x, y + 0.08 - ln * 0.05, -0.012), Vector3(0.14 - (ln % 2) * 0.04, 0.008, 0.005), R, 0x3a3a50)
		"whiteboard":
			k.cbox(Vector3(0, 0, 0.02), Vector3(1.8, 1.1, 0.03), G, 0xd4d4cc)
			k.cbox(Vector3(0, 0, 0.03), Vector3(1.86, 1.16, 0.02), R, 0x8a8a84)
			# a frequency plot and columns of figures, in red and black marker
			for i in 30:
				var x := -0.8 + i * 0.05
				var y := 0.1 + 0.18 * sin(i * 0.7) * exp(-absf(i - 15) * 0.08)
				k.cbox(Vector3(x, y, -0.005), Vector3(0.05, 0.02, 0.01), R, 0xa02a24)
			k.cbox(Vector3(-0.05, 0.1, -0.005), Vector3(1.6, 0.01, 0.01), R, 0x2a2a2a)
			for ln in 6:
				k.cbox(Vector3(0.55, -0.15 - ln * 0.06, -0.005), Vector3(0.5, 0.012, 0.01), R, 0x2a2a3a)
				k.cbox(Vector3(-0.45, -0.15 - ln * 0.06, -0.005), Vector3(0.35 - (ln % 3) * 0.08, 0.012, 0.01), R, 0x2a2a3a)
		"freq_display":
			k.cbox(Vector3(0, 0.08, 0), Vector3(0.5, 0.16, 0.3), G, 0x2a2a2a)
			k.cbox(Vector3(0, 0.09, -0.155), Vector3(0.4, 0.08, 0.01), E, 0xe03020, 0.0)
		"pizza":
			k.cbox(Vector3(0, 0.025, 0), Vector3(0.4, 0.05, 0.4), R, 0xa8946a)
		"ashtray":
			k.cbox(Vector3(0, 0.02, 0), Vector3(0.12, 0.04, 0.12), G, 0x4a5a5a)
			k.cbox(Vector3(0.02, 0.045, 0), Vector3(0.06, 0.01, 0.015), R, 0xd8d0c0)
		"sleeping_bag":
			k.cbox(Vector3(0, 0.07, 0), Vector3(0.7, 0.14, 1.8), S, 0x3a4a3a, 0.1, 3)
			k.cbox(Vector3(0, 0.1, -0.8), Vector3(0.45, 0.12, 0.3), S, 0x8a8478)
		"soldering":
			k.cbox(Vector3(0, 0.05, 0), Vector3(0.22, 0.1, 0.16), G, 0x3a4a5a)
			k.cbox(Vector3(0.18, 0.08, 0), Vector3(0.12, 0.12, 0.08), G, 0x5a5a5a)
			k.cbox(Vector3(-0.25, 0.01, 0.05), Vector3(0.3, 0.02, 0.2), G, 0x2a5a3a)                 # a circuit board
		"battery":
			k.cbox(Vector3(0, 0.1, 0), Vector3(0.3, 0.2, 0.18), G, 0x2a2a2a)
			k.cbox(Vector3(-0.1, 0.21, 0), Vector3(0.03, 0.03, 0.03), G, 0xa02a24)
		"toolbox":
			k.cbox(Vector3(0, 0.1, 0), Vector3(0.5, 0.2, 0.22), G, 0x8a2a20)
			k.cbox(Vector3(0, 0.22, 0), Vector3(0.3, 0.04, 0.04), G, BLACK)
		# --- operations ------------------------------------------------------------------
		"ops_table":
			k.cbox(Vector3(0, 0.88, 0), Vector3(3.0, 0.06, 1.8), R, WOOD)
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					k.cbox(Vector3(sx * 1.4, 0.43, sz * 0.8), Vector3(0.08, 0.86, 0.08), R, WOOD_D)
			_map_paint(k, Vector3(0, 0.915, 0), Vector2(2.6, 1.5), 0.01, true)
			# markers, pins, a coffee ring, a magnifier, photos on the map
			for i in 12:
				k.cbox(Vector3(-1.1 + fmod(i * 0.83, 2.2), 0.95, -0.6 + fmod(i * 0.47, 1.2)), Vector3(0.03, 0.06, 0.03), G, [0xc02a20, 0x2a5aa0, 0xd8b020][i % 3])
			for i in 4:
				k.cbox(Vector3(-0.9 + i * 0.55, 0.925, 0.55 - (i % 2) * 0.2), Vector3(0.15, 0.01, 0.1), R, 0xb8b0a0)
		"pinboard_string":
			k.cbox(Vector3(0, 0, 0.02), Vector3(3.0, 1.4, 0.04), R, 0x7a5a3a, 0.15)
			var pts := []
			for i in 14:
				var p := Vector3(-1.3 + fmod(i * 0.61, 2.6), 0.5 - fmod(i * 0.37, 1.0), -0.01)
				pts.append(p)
				var c: int = [0x9a9a92, PAPER, 0x6a7a7a, 0xb8a888][i % 4]
				k.cbox(p, Vector3(0.18, 0.22 if i % 3 else 0.14, 0.01), R, c)       # photos, cuttings
				k.cbox(p + Vector3(0, 0.1, -0.01), Vector3(0.03, 0.03, 0.02), G, 0xc02a20)
			for i in pts.size() - 1:
				if i % 3 == 2:
					continue
				var a: Vector3 = pts[i] + Vector3(0, 0.1, -0.02)
				var b: Vector3 = pts[(i * 5 + 3) % pts.size()] + Vector3(0, 0.1, -0.02)
				var n := int(a.distance_to(b) / 0.04)
				for j in n:
					k.cbox(a.lerp(b, float(j) / n), Vector3(0.025, 0.025, 0.01), R, 0xb02a24, 0.0)
		"chalkboard":
			k.cbox(Vector3(0, 0, 0.02), Vector3(2.4, 1.2, 0.04), R, 0x26302a)
			k.cbox(Vector3(0, -0.62, -0.02), Vector3(2.4, 0.04, 0.08), R, WOOD_D)
			for i in 40:
				var x := -1.05 + fmod(i * 0.29, 2.1)
				var y := 0.45 - fmod(i * 0.13, 0.95)
				k.cbox(Vector3(x, y, -0.003), Vector3(0.1 + fmod(i * 0.07, 0.2), 0.012, 0.01), R, 0xa8aca4)
			for i in 24:
				var a := i * TAU / 24.0
				k.cbox(Vector3(0.65 + cos(a) * 0.25, 0.1 + sin(a) * 0.25, -0.003), Vector3(0.03, 0.03, 0.01), R, 0xb8bcb4)
		"projector":
			k.cbox(Vector3(0, 0.15, 0), Vector3(0.4, 0.3, 0.4), G, 0x8a8a84)
			k.cbox(Vector3(0, 0.55, -0.1), Vector3(0.04, 0.5, 0.04), G, 0x4a4a48)
			k.cbox(Vector3(0, 0.78, -0.15), Vector3(0.16, 0.12, 0.16), G, 0x3a3a38)
		"radio_charger":
			k.cbox(Vector3(0, 0.05, 0), Vector3(0.8, 0.1, 0.25), G, 0x2a2a2a)
			for i in 6:
				k.cbox(Vector3(-0.32 + i * 0.13, 0.22, 0), Vector3(0.07, 0.26, 0.05), G, 0x1a1a1a)
				k.cbox(Vector3(-0.32 + i * 0.13, 0.11, -0.13), Vector3(0.02, 0.02, 0.01), E, 0x30d040 if i % 2 else 0xe03020, 0.0)
		# --- laboratory -------------------------------------------------------------------
		"lab_bench":
			k.cbox(Vector3(0, 0.88, 0), Vector3(2.4, 0.05, 0.75), G, 0x1e2020)
			k.cbox(Vector3(0, 0.43, 0.02), Vector3(2.36, 0.86, 0.7), R, 0x6a7064)
			for i in 4:
				k.cbox(Vector3(-0.9 + i * 0.6, 0.5, -0.34), Vector3(0.5, 0.7, 0.02), R, 0x5a6058)
			k.cbox(Vector3(0.8, 1.05, 0.25), Vector3(0.04, 0.3, 0.04), G, CHROME)                   # tap
			k.cbox(Vector3(-0.6, 0.98, 0.1), Vector3(0.1, 0.14, 0.1), G, 0x2a2a6a)                  # bunsen
		"fume_hood":
			k.cbox(Vector3(0, 0.45, 0.05), Vector3(1.4, 0.9, 0.75), R, 0x6a7064)
			k.add(Vector3(-0.7, 0.9, -0.3), Vector3(0.7, 2.2, 0.4), G, 0xa8aca4)
			k.carve(Vector3(-0.6, 0.95, -0.31), Vector3(0.6, 1.9, 0.35))
			k.cbox(Vector3(0, 1.5, -0.27), Vector3(1.2, 0.8, 0.02), G, 0x8a9aa0)
			k.cbox(Vector3(0, 2.5, 0.05), Vector3(0.4, 0.6, 0.4), G, 0x8a8a84)
		"microscope":
			k.cbox(Vector3(0, 0.03, 0), Vector3(0.16, 0.06, 0.2), G, BLACK)
			k.cbox(Vector3(0, 0.18, 0.06), Vector3(0.05, 0.3, 0.05), G, BLACK)
			k.cbox(Vector3(0, 0.3, 0.0), Vector3(0.05, 0.16, 0.05), G, 0xb8b8b0)
		"jars":
			for i in 8:
				k.cbox(Vector3(-0.35 + i * 0.1, 0.08, sin(i * 1.3) * 0.04), Vector3(0.07, 0.16, 0.07), G, [0x6a8a6a, 0x8a7a4a, 0x9aa8a8, 0x5a3a3a][i % 4])
		"specimen_shelf":
			k.add(Vector3(-0.5, 0, -0.2), Vector3(0.5, 1.9, 0.2), R, 0x6a6e66)
			k.carve(Vector3(-0.46, 0.05, -0.21), Vector3(0.46, 1.86, 0.17))
			for sh in 4:
				var y := 0.42 + sh * 0.45
				k.cbox(Vector3(0, y, 0), Vector3(0.92, 0.03, 0.36), R, 0x6a6e66)
				for j in 6:
					if VoxelMesher.hash3(j, sh, 4) > 0.25:
						k.cbox(Vector3(-0.38 + j * 0.15, y + 0.1, -0.02), Vector3(0.09, 0.16, 0.09), G, [0x7a9a8a, 0xb8b090, 0x6a5a4a, 0x9aa4a8][(j + sh) % 4])
		"eeg":
			k.cbox(Vector3(0, 0.45, 0), Vector3(0.6, 0.9, 0.5), G, 0xb8b4a4)
			k.cbox(Vector3(0, 1.1, 0.05), Vector3(0.45, 0.4, 0.4), G, 0xa8a494)
			k.cbox(Vector3(0, 1.1, -0.16), Vector3(0.34, 0.28, 0.01), R, 0x0e100e)
			k.cbox(Vector3(0, 0.95, -0.27), Vector3(0.5, 0.04, 0.12), R, PAPER)                     # chart paper
		"geiger":
			k.cbox(Vector3(0, 0.07, 0), Vector3(0.26, 0.14, 0.14), G, 0xc8b040)
			k.cbox(Vector3(0.18, 0.04, 0), Vector3(0.2, 0.04, 0.04), G, 0x5a5a5a)
		# --- bays, workshop ------------------------------------------------------------
		"fire_engine": _fire_engine(k)
		"van": _van(k)
		"car_a": _car(k, 0x5a5a4a, false)
		"car_b": _car(k, 0x3a4250, true)
		"tool_wall":
			k.cbox(Vector3(0, 0, 0.02), Vector3(2.0, 1.2, 0.03), R, 0x8a7a5a, 0.05)
			for i in 14:
				var x := -0.85 + fmod(i * 0.37, 1.7)
				var y := 0.4 - fmod(i * 0.29, 0.8)
				k.cbox(Vector3(x, y, -0.02), Vector3(0.04 + (i % 3) * 0.04, 0.2 + (i % 4) * 0.06, 0.03), G, [0x5a5c5e, 0x8a2a20, 0x6a5038, 0x2a2a2a][i % 4])
		"tires":
			for i in 3:
				k.add(Vector3(-0.35, i * 0.24, -0.35), Vector3(0.35, i * 0.24 + 0.22, 0.35), R, 0x1e1e1e)
				k.carve(Vector3(-0.17, i * 0.24, -0.17), Vector3(0.17, i * 0.24 + 0.23, 0.17))
		"drums":
			for i in 3:
				var p := Vector3((i - 1) * 0.6, 0.45, (i % 2) * 0.3)
				k.cbox(p, Vector3(0.56, 0.9, 0.56), G, [0x3a4a5a, 0x6a3a2a, 0x4a4a3a][i])
				k.cbox(p + Vector3(0, 0.15, 0), Vector3(0.58, 0.03, 0.58), G, 0x2a2a2a)
		"hose_rack":
			k.cbox(Vector3(0, 0, 0.05), Vector3(1.8, 0.05, 0.1), G, 0x5a5a5a)
			for i in 5:
				k.cbox(Vector3(-0.72 + i * 0.36, -0.4, 0.0), Vector3(0.3, 0.8, 0.18), S, [0xb8b0a0, 0xa8a090][i % 2], 0.05, 2)
		"turnout":
			# fire crew lockers: coats, helmets, boots, kept as they were
			for i in 4:
				var x := -0.75 + i * 0.5
				k.cbox(Vector3(x, 1.0, 0.1), Vector3(0.46, 2.0, 0.05), R, 0x4a4e48)
				k.cbox(Vector3(x, 1.25, -0.05), Vector3(0.36, 0.8, 0.22), S, 0x3a3428 if i != 2 else 0x5a4a30, 0.08)
				k.cbox(Vector3(x, 1.25, -0.17), Vector3(0.32, 0.06, 0.01), R, 0xb8b040)               # reflective band
				k.cbox(Vector3(x, 1.85, -0.05), Vector3(0.3, 0.16, 0.3), G, [0x2a2a2a, 0x8a2a20, 0x2a2a2a, 0xb8b0a0][i])
				k.cbox(Vector3(x, 0.16, -0.05), Vector3(0.3, 0.32, 0.22), R, 0x1e1e1e)
		"fire_pole":
			k.cbox(Vector3(0, 3.65, 0), Vector3(0.09, 7.3, 0.09), G, 0x9a8450)
		"workbench_big":
			k.cbox(Vector3(0, 0.88, 0), Vector3(2.4, 0.07, 0.8), R, 0x6a5a44)
			for sx in [-1.1, 1.1]:
				k.cbox(Vector3(sx, 0.43, 0), Vector3(0.08, 0.86, 0.7), G, STEEL_D)
			k.cbox(Vector3(0, 0.2, 0), Vector3(2.2, 0.04, 0.7), R, 0x5a4a38)
			k.cbox(Vector3(-0.8, 0.98, 0.15), Vector3(0.3, 0.14, 0.2), G, 0x3a3a3a)               # a vice
			k.cbox(Vector3(0.3, 0.95, -0.05), Vector3(0.5, 0.08, 0.35), G, 0x2a5a3a)              # a chassis being rebuilt
			k.cbox(Vector3(0.7, 0.98, 0.2), Vector3(0.2, 0.12, 0.2), G, BEIGE)
		"van_antenna_parts":
			k.cbox(Vector3(0, 0.03, 0), Vector3(1.6, 0.04, 0.04), G, CHROME)
			for i in 5:
				k.cbox(Vector3(-0.6 + i * 0.3, 0.03, 0), Vector3(0.03, 0.04, 0.6 - i * 0.06), G, CHROME)
		# --- equipment, armory, cells, infirmary -----------------------------------------
		"lockers":
			for i in 4:
				var x := -0.6 + i * 0.4
				k.cbox(Vector3(x, 0.925, 0), Vector3(0.38, 1.85, 0.5), G, 0x4e5a54 if i != 1 else 0x56625a)
				for v in 3:
					k.cbox(Vector3(x, 1.6 - v * 0.04, -0.255), Vector3(0.25, 0.015, 0.01), R, STEEL_D)
				k.cbox(Vector3(x + 0.12, 1.0, -0.26), Vector3(0.03, 0.1, 0.02), G, CHROME)
		"gun_rack":
			k.cbox(Vector3(0, 0.0, 0.05), Vector3(1.4, 0.08, 0.12), R, WOOD_D)
			k.cbox(Vector3(0, 1.1, 0.05), Vector3(1.4, 0.08, 0.12), R, WOOD_D)
			for i in 5:
				k.cbox(Vector3(-0.56 + i * 0.28, 0.6, 0.0), Vector3(0.05, 1.2, 0.07), G, 0x2a2420)
			k.cbox(Vector3(0, -0.4, 0.04), Vector3(1.4, 0.8, 0.12), R, WOOD_D)
		"cage":
			for i in 13:
				k.cbox(Vector3(-1.2 + i * 0.2, 1.1, 0), Vector3(0.03, 2.2, 0.03), G, 0x4a4c48)
			for y in 5:
				k.cbox(Vector3(0, 0.05 + y * 0.53, 0), Vector3(2.4, 0.03, 0.03), G, 0x4a4c48)
		"ammo":
			for i in 4:
				k.cbox(Vector3((i % 2) * 0.32, 0.1 + (i / 2) * 0.2, 0), Vector3(0.3, 0.19, 0.16), G, 0x4a5236)
		"flashlights":
			for i in 6:
				k.cbox(Vector3(-0.25 + i * 0.1, 0.04, 0), Vector3(0.05, 0.05, 0.26), G, [0x2a2a2a, 0x8a2a20][i % 2])
		"cot":
			k.cbox(Vector3(0, 0.5, 0), Vector3(0.7, 0.1, 1.9), S, 0x6a6458, 0.08)
			k.cbox(Vector3(0, 0.58, 0.3), Vector3(0.72, 0.08, 1.2), S, 0x4a4e5a, 0.1, 3)
		"foil":
			k.cbox(Vector3(0, 1.4, 0), Vector3(2.9, 2.8, 0.02), G, 0xa8acb0, 0.25, 3)
		"hospital_bed":
			k.cbox(Vector3(0, 0.55, 0), Vector3(0.9, 0.15, 2.0), S, 0xc8c4b8, 0.04)
			k.cbox(Vector3(0, 0.38, 0), Vector3(0.95, 0.06, 2.05), G, 0xa8aca8)
			for sx in [-0.45, 0.45]:
				for sz in [-0.95, 0.95]:
					k.cbox(Vector3(sx, 0.2, sz), Vector3(0.04, 0.4, 0.04), G, 0xa8aca8)
			k.cbox(Vector3(0, 0.85, 1.0), Vector3(0.95, 0.6, 0.05), G, 0xa8aca8)
			k.cbox(Vector3(0, 0.65, -0.7), Vector3(0.5, 0.1, 0.35), S, 0xe0dcd0)
			k.cbox(Vector3(0, 0.66, 0.4), Vector3(0.9, 0.08, 1.1), S, 0x8a9aa8, 0.06, 3)
		"med_cabinet":
			k.cbox(Vector3(0, 0.95, 0), Vector3(0.9, 1.9, 0.4), G, 0xc8c8c0)
			k.cbox(Vector3(0, 1.3, -0.205), Vector3(0.8, 1.0, 0.01), G, 0x8a9aa0)
			for sh in 3:
				for j in 5:
					k.cbox(Vector3(-0.3 + j * 0.15, 0.95 + sh * 0.32, -0.08), Vector3(0.08, 0.14, 0.08), G, [0xd8d4c8, 0x8a6a4a, 0x6a8aa0][(j + sh) % 3])
		"iv_stand":
			k.cbox(Vector3(0, 0.03, 0), Vector3(0.4, 0.05, 0.4), G, CHROME)
			k.cbox(Vector3(0, 0.95, 0), Vector3(0.03, 1.9, 0.03), G, CHROME)
			k.cbox(Vector3(0.08, 1.75, 0), Vector3(0.1, 0.2, 0.05), G, 0xb8c8c8)
		"screen_fold":
			for i in 3:
				k.cbox(Vector3(-0.55 + i * 0.55, 0.9, sin(i * 1.4) * 0.12), Vector3(0.5, 1.7, 0.03), S, 0xb8bca8, 0.05, 4)
		"eye_chart":
			k.cbox(Vector3(0, 0, 0.01), Vector3(0.5, 0.8, 0.01), R, 0xd8d8d0)
			for r in 7:
				k.cbox(Vector3(0, 0.3 - r * 0.09, -0.002), Vector3(0.36 - r * 0.045, 0.05 - r * 0.005, 0.005), R, 0x1a1a1a)
		# --- living quarters ------------------------------------------------------------
		"bunk":
			for lv in [0.3, 1.35]:
				k.cbox(Vector3(0, lv, 0), Vector3(0.95, 0.08, 2.0), G, 0x4a524a)
				k.cbox(Vector3(0, lv + 0.1, 0), Vector3(0.88, 0.12, 1.94), S, 0xa8a494, 0.04)
				k.cbox(Vector3(0, lv + 0.2, 0.35), Vector3(0.9, 0.08, 1.2), S, [0x4a523e, 0x5a4a3a][int(lv)], 0.08, 3)
				k.cbox(Vector3(0, lv + 0.22, -0.8), Vector3(0.5, 0.1, 0.3), S, 0xd0ccc0)
			for sx in [-0.46, 0.46]:
				for sz in [-0.98, 0.98]:
					k.cbox(Vector3(sx, 0.85, sz), Vector3(0.05, 1.7, 0.05), G, 0x4a524a)
		"bunk_bare":
			for lv in [0.3, 1.35]:
				k.cbox(Vector3(0, lv, 0), Vector3(0.95, 0.08, 2.0), G, 0x4a4e48)
				for i in 8:
					k.cbox(Vector3(0, lv + 0.04, -0.9 + i * 0.26), Vector3(0.9, 0.02, 0.03), G, 0x5a5e58)
			for sx in [-0.46, 0.46]:
				for sz in [-0.98, 0.98]:
					k.cbox(Vector3(sx, 0.85, sz), Vector3(0.05, 1.7, 0.05), G, 0x4a4e48)
		"footlocker":
			k.cbox(Vector3(0, 0.22, 0), Vector3(0.85, 0.44, 0.45), R, 0x4a5236, 0.05)
			k.cbox(Vector3(0, 0.45, 0), Vector3(0.87, 0.03, 0.47), G, 0x3a4028)
		"duffel":
			k.cbox(Vector3(0, 0.16, 0), Vector3(0.75, 0.32, 0.34), S, 0x3a4234, 0.08)
		"dust_sheet":
			k.cbox(Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 0.9), S, 0xa8a496, 0.06, 5)
			k.cbox(Vector3(0.3, 1.05, 0.1), Vector3(0.8, 0.3, 0.6), S, 0xb0ac9e, 0.06, 5)
		"paint_cans":
			for i in 4:
				k.cbox(Vector3(-0.2 + i * 0.14, 0.1, sin(i * 2.0) * 0.08), Vector3(0.12, 0.2, 0.12), G, [0x8a8a7a, 0x6a7a6a, 0xb8b4a8, 0x5a5a5a][i])
		"ladder":
			for s in [-0.22, 0.22]:
				k.cbox(Vector3(s, 1.3, 0.0), Vector3(0.05, 2.6, 0.06), R, 0x8a7a5a)
			for i in 8:
				k.cbox(Vector3(0, 0.2 + i * 0.3, 0.0), Vector3(0.44, 0.04, 0.04), R, 0x8a7a5a)
		"shower":
			k.cbox(Vector3(0, 1.05, 0.45), Vector3(0.9, 2.1, 0.05), G, 0xa8b0ac)
			for s in [-0.45, 0.45]:
				k.cbox(Vector3(s, 1.05, 0.0), Vector3(0.05, 2.1, 0.9), G, 0xa8b0ac)
			k.cbox(Vector3(0, 2.0, 0.3), Vector3(0.12, 0.06, 0.2), G, CHROME)
			k.cbox(Vector3(0, 1.0, -0.43), Vector3(0.85, 1.8, 0.02), S, 0x7a8a8a, 0.06, 2)       # curtain
		"coffee_maker":
			k.cbox(Vector3(0, 0.16, 0.03), Vector3(0.2, 0.32, 0.2), G, 0x2a2a2a)
			k.cbox(Vector3(0, 0.06, -0.06), Vector3(0.14, 0.12, 0.12), G, 0x4a3a2a)
		"dartboard":
			k.cbox(Vector3(0, 0, 0.02), Vector3(0.45, 0.45, 0.04), R, 0x2a2a24)
			k.cbox(Vector3(0, 0, 0.0), Vector3(0.3, 0.3, 0.02), R, 0x6a2a20)
			k.cbox(Vector3(0, 0, -0.01), Vector3(0.1, 0.1, 0.02), R, 0x2a5a2a)
		"radio_kitchen":
			k.cbox(Vector3(0, 0.1, 0), Vector3(0.36, 0.2, 0.16), G, 0x8a6a4a)
			k.cbox(Vector3(-0.06, 0.11, -0.085), Vector3(0.16, 0.1, 0.01), R, 0x3a3428)
		# --- basement -------------------------------------------------------------------
		"boiler":
			k.cbox(Vector3(0, 0.8, 0), Vector3(1.6, 1.6, 1.2), G, 0x3a3a36)
			k.cbox(Vector3(0, 1.7, 0.2), Vector3(0.4, 0.3, 0.4), G, 0x2e2e2a)
			k.cbox(Vector3(0, 1.95, 0.2), Vector3(0.24, 0.6, 0.24), G, 0x4a4842)                 # flue
			k.cbox(Vector3(-0.3, 0.5, -0.61), Vector3(0.4, 0.4, 0.03), G, 0x2a2a28)              # fire door
			k.cbox(Vector3(0.4, 1.2, -0.62), Vector3(0.16, 0.16, 0.03), G, 0xc8c4b0)             # gauge
			for i in 3:
				k.cbox(Vector3(0.65, 1.0 + i * 0.25, 0.3), Vector3(0.12, 0.12, 1.4), G, 0x6a5a44)
		"pipes":
			for i in 3:
				k.cbox(Vector3(0, i * 0.18, 0), Vector3(6.0, 0.12, 0.12), G, [0x6a5a44, 0x5a5e5a, 0x7a6a50][i])
			for i in 6:
				k.cbox(Vector3(-2.5 + i, 0.18, 0), Vector3(0.05, 0.5, 0.18), G, 0x3a3a3a)
		"fuse_panel":
			k.cbox(Vector3(0, 0, 0.05), Vector3(1.2, 1.4, 0.15), G, 0x6a6e66)
			for r in 6:
				for c in 4:
					k.cbox(Vector3(-0.42 + c * 0.28, 0.5 - r * 0.2, -0.03), Vector3(0.18, 0.08, 0.02), G, 0x2a2a2a)
		"generator":
			k.cbox(Vector3(0, 0.45, 0), Vector3(1.4, 0.7, 0.8), G, 0x5a6a3a)
			k.cbox(Vector3(0, 0.05, 0), Vector3(1.5, 0.1, 0.9), G, 0x2a2a2a)
			k.cbox(Vector3(0.4, 0.95, 0), Vector3(0.3, 0.3, 0.3), G, 0x3a3a3a)
		"archive_shelf":
			k.add(Vector3(-1.0, 0, -0.25), Vector3(1.0, 2.2, 0.25), G, 0x5a5e5a)
			k.carve(Vector3(-0.96, 0.05, -0.26), Vector3(0.96, 2.16, 0.26))
			for sh in 5:
				var y := 0.08 + sh * 0.43
				k.cbox(Vector3(0, y, 0), Vector3(1.96, 0.03, 0.5), G, 0x5a5e5a)
				for j in 6:
					if VoxelMesher.hash3(j, sh, 2) > 0.18:
						var c: int = [0x9a8a6a, 0x8a7a5a, 0xa8987a, 0x7a6a4e][(j * 3 + sh) % 4]
						k.cbox(Vector3(-0.8 + j * 0.32, y + 0.15, 0), Vector3(0.3, 0.27, 0.42), R, c, 0.08)
						k.cbox(Vector3(-0.8 + j * 0.32, y + 0.2, -0.215), Vector3(0.12, 0.06, 0.01), R, PAPER)
		"crates":
			for i in 5:
				var p := Vector3((i % 3) * 0.62 - 0.6, 0.25 + (i / 3) * 0.5, (i % 2) * 0.1)
				k.cbox(p, Vector3(0.58, 0.48, 0.48), R, 0x5a5a3a if i % 2 else 0x6a6444, 0.06, 3)
		"water_drums":
			for i in 4:
				k.cbox(Vector3((i % 2) * 0.5 - 0.25, 0.35, (i / 2) * 0.5 - 0.25), Vector3(0.44, 0.7, 0.44), G, 0x4a5a4a)
				k.cbox(Vector3((i % 2) * 0.5 - 0.25, 0.4, (i / 2) * 0.5 - 0.47), Vector3(0.2, 0.15, 0.01), R, 0xd8c040)
		"cd_radio":
			# the civil-defence radio set on its table, dials still set
			k.cbox(Vector3(0, 0.74, 0), Vector3(1.2, 0.05, 0.6), R, 0x5a5a4a)
			for sx in [-0.55, 0.55]:
				k.cbox(Vector3(sx, 0.36, 0), Vector3(0.05, 0.72, 0.55), R, 0x4a4a3a)
			k.cbox(Vector3(0, 1.0, 0.1), Vector3(0.8, 0.5, 0.35), G, 0x4a5236)
			k.cbox(Vector3(-0.15, 1.05, -0.08), Vector3(0.3, 0.12, 0.01), R, 0x8a7a50)
			for j in 4:
				k.cbox(Vector3(0.12 + j * 0.07, 0.92, -0.08), Vector3(0.05, 0.05, 0.02), G, BLACK)
			k.cbox(Vector3(0.45, 0.8, -0.1), Vector3(0.12, 0.1, 0.18), G, BLACK)                  # handset
		"coil":
			# a coil of copper wire wound round a frame on the wall
			for i in 36:
				var a := i * TAU / 12.0
				var r := 0.45 - i * 0.01
				k.cbox(Vector3(cos(a) * r, sin(a) * r, 0), Vector3(0.04, 0.04, 0.03), G, 0x9a6a3a)
		"candles":
			for i in 7:
				var a := i * TAU / 7.0
				k.cbox(Vector3(cos(a) * 0.9, 0.04 + (i % 3) * 0.02, sin(a) * 0.9), Vector3(0.05, 0.08 + (i % 3) * 0.04, 0.05), R, 0xc8c0a0)
		# --- roof ------------------------------------------------------------------------
		"mast": _mast(k)
		"dish":
			k.cbox(Vector3(0, 0.6, 0), Vector3(0.1, 1.2, 0.1), G, 0x5a5a5a)
			for r in 6:
				var rad := 0.25 + r * 0.12
				for i in 14:
					var a := i * TAU / 14.0
					k.cbox(Vector3(cos(a) * rad, 1.3 + r * r * 0.012, sin(a) * rad), Vector3(0.14, 0.04, 0.14), G, 0x9a9a94)
			k.cbox(Vector3(0, 1.75, 0), Vector3(0.05, 0.6, 0.05), G, 0x5a5a5a)
			k.cbox(Vector3(0, 2.05, 0), Vector3(0.12, 0.12, 0.12), G, 0x3a3a3a)
		"hvac":
			k.cbox(Vector3(0, 0.6, 0), Vector3(2.0, 1.2, 1.2), G, 0x8a8a84)
			for i in 2:
				k.cbox(Vector3(-0.5 + i, 1.21, 0), Vector3(0.7, 0.02, 0.7), R, 0x2a2a2a)
			for i in 10:
				k.cbox(Vector3(0, 0.3 + i * 0.07, -0.61), Vector3(1.8, 0.02, 0.02), G, 0x6a6a64)
		"siren":
			k.cbox(Vector3(0, 1.5, 0), Vector3(0.14, 3.0, 0.14), G, 0x5a5a54)
			k.cbox(Vector3(0, 3.15, 0), Vector3(0.7, 0.3, 0.7), G, 0x6a6e64)
			k.cbox(Vector3(0, 3.35, 0), Vector3(0.9, 0.12, 0.9), G, 0x5a5e56)
			for s in [-1, 1]:
				k.cbox(Vector3(s * 0.45, 3.15, 0), Vector3(0.2, 0.26, 0.5), G, 0x4a4e46)
		"vent":
			k.cbox(Vector3(0, 0.4, 0), Vector3(0.3, 0.8, 0.3), G, 0x6a6a64)
			k.cbox(Vector3(0, 0.85, 0), Vector3(0.5, 0.1, 0.5), G, 0x5a5a54)
		"hatch":
			k.cbox(Vector3(0, 0.3, 0), Vector3(1.0, 0.6, 1.0), G, 0x5a5e5a)
			k.cbox(Vector3(0, 0.62, 0.0), Vector3(0.95, 0.06, 0.95), G, 0x4a4e48)
		"pole":
			k.cbox(Vector3(0, 1.5, 0), Vector3(0.08, 3.0, 0.08), G, 0x6a6a64)
			k.cbox(Vector3(0, 2.95, 0), Vector3(0.12, 0.1, 0.12), G, 0xc8c4b0)                    # insulator
		"wire":
			# the long-wire dipole, sagging between its poles (along x, 24 m)
			for i in 96:
				var t := i / 95.0
				var sag := 0.9 * 4.0 * t * (1.0 - t)
				k.cbox(Vector3(-12.0 + t * 24.0, -sag, 0), Vector3(0.26, 0.02, 0.02), G, 0x6a5a3a, 0.0)
		"cable_run":
			for i in 3:
				k.cbox(Vector3(i * 0.04, 0.02, 0), Vector3(0.03, 0.03, 6.0), R, BLACK)
		"folding_chair":
			k.cbox(Vector3(0, 0.45, 0), Vector3(0.42, 0.04, 0.4), G, 0x5a6a5a)
			k.cbox(Vector3(0, 0.75, 0.2), Vector3(0.42, 0.3, 0.03), G, 0x5a6a5a)
			for s in [-0.2, 0.2]:
				k.cbox(Vector3(s, 0.22, 0), Vector3(0.03, 0.45, 0.4), G, 0x4a4a4a)
		"thermos":
			k.cbox(Vector3(0, 0.15, 0), Vector3(0.09, 0.3, 0.09), G, 0x3a5a4a)
		"beacon":
			k.cbox(Vector3(0, 0, 0), Vector3(0.16, 0.16, 0.16), E, 0xe02818, 0.0)
		# --- street ------------------------------------------------------------------------
		"street_lamp":
			k.cbox(Vector3(0, 3.6, 0), Vector3(0.16, 7.2, 0.16), G, 0x4a4c48)
			k.cbox(Vector3(0, 7.15, -1.0), Vector3(0.1, 0.1, 2.0), G, 0x4a4c48)
			k.cbox(Vector3(0, 7.1, -2.0), Vector3(0.36, 0.16, 0.7), G, 0x5a5c58)
			k.cbox(Vector3(0, 7.0, -2.0), Vector3(0.28, 0.04, 0.55), E, 0xf0b060, 0.0)
		"hydrant":
			k.cbox(Vector3(0, 0.35, 0), Vector3(0.24, 0.7, 0.24), G, 0x8a2a20)
			k.cbox(Vector3(0, 0.74, 0), Vector3(0.18, 0.1, 0.18), G, 0x8a2a20)
			k.cbox(Vector3(0, 0.45, 0), Vector3(0.42, 0.1, 0.1), G, 0x8a2a20)
		"phone_booth":
			k.cbox(Vector3(0, 1.1, 0), Vector3(0.9, 2.2, 0.9), G, 0x6a7078)
			k.carve(Vector3(-0.4, 0.1, -0.46), Vector3(0.4, 2.0, 0.4))
			k.cbox(Vector3(0, 1.05, -0.43), Vector3(0.8, 1.9, 0.02), G, 0x5a6a74)
			k.cbox(Vector3(0, 1.4, 0.3), Vector3(0.3, 0.4, 0.15), G, 0x3a3a3a)
			k.cbox(Vector3(0, 2.15, -0.46), Vector3(0.6, 0.12, 0.02), E, 0xd8e0e8, 0.0)
		"police_lamp":
			k.cbox(Vector3(0, 0, 0.1), Vector3(0.1, 0.1, 0.25), G, 0x2a2a2a)
			k.cbox(Vector3(0, 0.05, -0.1), Vector3(0.3, 0.38, 0.3), E, 0x5080d0, 0.0)
			k.cbox(Vector3(0, 0.27, -0.1), Vector3(0.34, 0.06, 0.34), G, 0x2a2a2a)
		"alarm_bell":
			k.cbox(Vector3(0, 0, 0.05), Vector3(0.36, 0.36, 0.12), G, 0x8a2a20)
			k.cbox(Vector3(0, 0, -0.03), Vector3(0.1, 0.1, 0.06), G, 0x3a3a3a)
		"mailbox":
			k.cbox(Vector3(0, 0.55, 0), Vector3(0.5, 0.9, 0.45), G, 0x2a3a5a)
			for s in [-0.2, 0.2]:
				k.cbox(Vector3(s, 0.05, 0), Vector3(0.06, 0.1, 0.4), G, 0x1e1e1e)
		"news_box":
			k.cbox(Vector3(0, 0.45, 0), Vector3(0.45, 0.9, 0.4), G, 0x8a6a2a)
			k.cbox(Vector3(0, 0.7, -0.205), Vector3(0.36, 0.25, 0.01), G, 0x8a9aa0)
		"trash_can":
			k.cbox(Vector3(0, 0.45, 0), Vector3(0.5, 0.9, 0.5), G, 0x3a4a3a, 0.05, 2)
		"bike_rack":
			for i in 4:
				k.add(Vector3(-0.6 + i * 0.4, 0, -0.02), Vector3(-0.3 + i * 0.4, 0.8, 0.02), G, 0x5a5a58)
				k.carve(Vector3(-0.56 + i * 0.4, 0, -0.03), Vector3(-0.34 + i * 0.4, 0.74, 0.03))
		"dumpster":
			k.cbox(Vector3(0, 0.65, 0), Vector3(1.9, 1.2, 1.1), G, 0x3a5a3a, 0.05, 3)
			k.cbox(Vector3(0, 1.28, 0.05), Vector3(1.95, 0.08, 1.15), G, 0x2a2a2a)
		"chain_fence":
			for i in 11:
				k.cbox(Vector3(-5.0 + i, 1.0, 0), Vector3(0.06, 2.0, 0.06), G, 0x5a5c5a)
			k.cbox(Vector3(0, 1.98, 0), Vector3(10.0, 0.05, 0.05), G, 0x5a5c5a)
			for y in 9:
				k.cbox(Vector3(0, 0.1 + y * 0.22, 0), Vector3(10.0, 0.015, 0.015), G, 0x6a6c6a, 0.0)
		"guy_anchor":
			k.cbox(Vector3(0, 0.1, 0), Vector3(0.4, 0.2, 0.4), R, 0x6a6862)
			k.cbox(Vector3(0, 0.3, 0), Vector3(0.05, 0.25, 0.05), G, 0x5a5a5a)
		_:
			k.cbox(Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 0.5), R, 0x808080)
	return ""


## A painted map of the region on a flat surface (the ops table, a wall map):
## fields, woods, the river and lake, roads, the town in the middle.
static func _map_paint(k: PropKit, c: Vector3, size: Vector2, th: float, horizontal: bool) -> void:
	var nx := int(size.x / 0.05)
	var ny := int(size.y / 0.05)
	for j in ny:
		for i in nx:
			var u := (i + 0.5) / nx
			var v := (j + 0.5) / ny
			var col := 0xb8b090
			var f := sin(u * 7.0 + v * 3.0) * cos(v * 5.0 - u * 2.0)
			if f > 0.35:
				col = 0x7a8a5a                                      # woods
			elif f < -0.4:
				col = 0xa8a070                                      # fields
			var river := absf(v - 0.55 - 0.12 * sin(u * 6.0))
			if river < 0.025:
				col = 0x5a7a8a
			if Vector2(u - 0.78, (v - 0.28) * 1.4).length() < 0.1:
				col = 0x5a7a8a                                      # the lake
			if Vector2(u - 0.45, v - 0.5).length() < 0.12:
				col = 0x9a948a if (i + j) % 3 else 0x7a7468          # the town
			if absf(u - 0.45) < 0.012 or absf(v - 0.5) < 0.012:
				col = 0x5a5650                                      # roads
			var p: Vector3
			if horizontal:
				p = c + Vector3((u - 0.5) * size.x, 0, (v - 0.5) * size.y)
				k.cbox(p, Vector3(0.05, th, 0.05), R, col, 0.0)
			else:
				p = c + Vector3((u - 0.5) * size.x, (0.5 - v) * size.y, 0)
				k.cbox(p, Vector3(0.05, 0.05, th), R, col, 0.0)


static func _wheel(k: PropKit, c: Vector3, radius: float, width: float) -> void:
	k.cbox(c, Vector3(width, radius * 2.0, radius * 1.4), R, 0x1a1a1a)
	k.cbox(c, Vector3(width, radius * 1.4, radius * 2.0), R, 0x1a1a1a)
	k.cbox(c + Vector3(signf(c.x) * 0.02, 0, 0), Vector3(width, radius * 0.9, radius * 0.9), G, 0x8a8a84)


## A 1950s pumper, kept as the fire department left it: dull red, chrome
## gone milky, hoses in the bed, a ladder on top, one tyre soft.
static func _fire_engine(k: PropKit) -> void:
	var red := FIRE_RED
	k.cbox(Vector3(0, 0.55, 0), Vector3(1.8, 0.3, 7.2), R, 0x2a2a28)                           # chassis
	k.cbox(Vector3(0, 1.1, -2.6), Vector3(2.3, 0.9, 1.8), G, red)                                 # bonnet + cab
	k.cbox(Vector3(0, 1.95, -2.35), Vector3(2.3, 0.85, 1.3), G, red)
	k.cbox(Vector3(0, 2.05, -3.0), Vector3(2.1, 0.55, 0.02), G, 0x4a5a64)                         # windscreen
	for s in [-1.16, 1.16]:
		k.cbox(Vector3(s, 2.05, -2.3), Vector3(0.02, 0.5, 0.9), G, 0x4a5a64)
	k.cbox(Vector3(0, 0.9, -3.5), Vector3(1.6, 0.6, 0.06), G, 0x9a9a92)                           # grille
	k.cbox(Vector3(0, 0.55, -3.6), Vector3(2.4, 0.18, 0.12), G, CHROME)                           # bumper
	for s in [-0.85, 0.85]:
		k.cbox(Vector3(s, 1.25, -3.52), Vector3(0.22, 0.22, 0.04), E, 0xd8d0b0, 0.0)
	k.cbox(Vector3(0, 2.45, -2.9), Vector3(0.3, 0.14, 0.2), E, 0xb02010, 0.0)                    # beacon
	k.cbox(Vector3(0.95, 1.55, -3.3), Vector3(0.2, 0.2, 0.2), G, 0x9a8450)                        # bell
	k.cbox(Vector3(0, 1.4, 1.2), Vector3(2.3, 1.3, 4.6), G, red)                                  # body
	k.carve(Vector3(-1.0, 1.8, -0.9), Vector3(1.0, 2.1, 3.4))                                    # hose bed
	for i in 4:
		k.cbox(Vector3(-0.75 + i * 0.5, 1.95, 1.2), Vector3(0.45, 0.2, 4.2), S, 0xb0a890, 0.05, 2)
	for side in [-1.16, 1.16]:
		for i in 3:
			k.cbox(Vector3(side, 1.35, -0.3 + i * 1.3), Vector3(0.02, 0.9, 1.1), G, VoxelArt.scale(red, 0.85))   # lockers
		k.cbox(Vector3(side, 0.95, 1.2), Vector3(0.04, 0.06, 4.6), G, CHROME)
	k.cbox(Vector3(0.7, 2.25, 1.0), Vector3(0.4, 0.1, 6.0), G, 0x8a8a84)                         # ladder
	for i in 15:
		k.cbox(Vector3(0.7, 2.3, -1.8 + i * 0.4), Vector3(0.4, 0.04, 0.04), G, 0x8a8a84)
	k.cbox(Vector3(-0.8, 1.2, 3.55), Vector3(0.5, 0.6, 0.12), G, CHROME)                          # pump panel
	for p in [Vector3(-1.0, 0.5, -2.4), Vector3(1.0, 0.5, -2.4), Vector3(-1.0, 0.5, 2.2), Vector3(1.0, 0.5, 2.2), Vector3(-1.0, 0.5, 2.95), Vector3(1.0, 0.5, 2.95)]:
		_wheel(k, p, 0.5 if p.z < 0 else 0.48, 0.35)
	k.cbox(Vector3(1.0, 0.08, 2.2), Vector3(0.4, 0.14, 0.9), R, 0x1a1a1a)                         # the soft tyre


## The team's van: an 80s panel van, two-tone, roof rack, antennas, the
## back doors open on a bench of equipment.
static func _van(k: PropKit) -> void:
	var body := 0x4a5a4a
	var stripe := 0x9a9480
	k.cbox(Vector3(0, 0.45, 0), Vector3(1.7, 0.25, 4.8), R, 0x1e1e1e)
	k.cbox(Vector3(0, 1.25, 0.3), Vector3(1.9, 1.5, 4.0), G, body)
	k.cbox(Vector3(0, 1.0, -2.0), Vector3(1.9, 0.9, 0.8), G, body)                               # bonnet
	k.cbox(Vector3(0, 1.75, -1.6), Vector3(1.86, 0.55, 0.02), G, 0x3a4a54)                      # windscreen
	k.cbox(Vector3(0, 1.1, 0.3), Vector3(1.92, 0.12, 4.0), G, stripe)
	for s in [-0.96, 0.96]:
		k.cbox(Vector3(s, 1.7, -1.2), Vector3(0.02, 0.45, 0.6), G, 0x3a4a54)
	k.carve(Vector3(-0.85, 0.6, 2.2), Vector3(0.85, 1.95, 2.35))                                 # back doors open
	for s in [-1.0, 1.0]:
		k.cbox(Vector3(s * 1.25, 1.25, 2.55), Vector3(0.05, 1.3, 0.8), G, body)
	k.cbox(Vector3(0.4, 1.0, 1.7), Vector3(0.7, 0.5, 0.8), G, BEIGE)                             # gear inside
	k.cbox(Vector3(-0.4, 0.9, 1.6), Vector3(0.6, 0.3, 0.9), G, 0x3a3a3a)
	k.cbox(Vector3(0, 2.05, 0.4), Vector3(1.6, 0.06, 3.2), G, 0x3a3a3a)                         # roof rack
	k.cbox(Vector3(0.6, 2.6, 1.2), Vector3(0.03, 1.1, 0.03), G, CHROME)
	k.cbox(Vector3(-0.5, 2.2, -0.2), Vector3(0.3, 0.25, 0.3), G, 0xb8b8b0)
	k.cbox(Vector3(0, 0.65, -2.45), Vector3(1.95, 0.16, 0.1), G, 0x8a8a84)
	for s in [-0.7, 0.7]:
		k.cbox(Vector3(s, 1.05, -2.42), Vector3(0.24, 0.16, 0.04), E, 0xd8d0b0, 0.0)
	for p in [Vector3(-0.85, 0.38, -1.6), Vector3(0.85, 0.38, -1.6), Vector3(-0.85, 0.38, 1.5), Vector3(0.85, 0.38, 1.5)]:
		_wheel(k, p, 0.36, 0.25)


static func _car(k: PropKit, col: int, wagon: bool) -> void:
	k.cbox(Vector3(0, 0.55, 0), Vector3(1.75, 0.5, 4.7), G, col)
	var roof_len := 2.6 if wagon else 2.0
	k.cbox(Vector3(0, 1.05, 0.25 if wagon else 0.0), Vector3(1.6, 0.5, roof_len), G, col)
	k.cbox(Vector3(0, 1.05, -0.95 if not wagon else -0.7), Vector3(1.5, 0.42, 0.06), G, 0x3a4650)
	for s in [-0.81, 0.81]:
		k.cbox(Vector3(s, 1.05, 0.2), Vector3(0.02, 0.36, roof_len - 0.3), G, 0x3a4650)
	k.cbox(Vector3(0, 0.42, -2.38), Vector3(1.8, 0.12, 0.08), G, CHROME)
	k.cbox(Vector3(0, 0.42, 2.38), Vector3(1.8, 0.12, 0.08), G, CHROME)
	for s in [-0.6, 0.6]:
		k.cbox(Vector3(s, 0.65, -2.36), Vector3(0.3, 0.12, 0.04), G, 0xc8c4b0)
		k.cbox(Vector3(s, 0.65, 2.36), Vector3(0.3, 0.12, 0.04), G, 0x7a2a20)
	for p in [Vector3(-0.8, 0.32, -1.45), Vector3(0.8, 0.32, -1.45), Vector3(-0.8, 0.32, 1.45), Vector3(0.8, 0.32, 1.45)]:
		_wheel(k, p, 0.31, 0.22)


## The antenna mast on the hose tower: a three-legged lattice, a Yagi on
## top, a home-wound helical antenna below it (the modification), a red
## beacon. 8.6 m tall.
static func _mast(k: PropKit) -> void:
	var h := 8.6
	var r := 0.22
	var legs := []
	for i in 3:
		var a := i * TAU / 3.0
		legs.append(Vector2(cos(a), sin(a)) * r)
	for l: Vector2 in legs:
		k.cbox(Vector3(l.x, h * 0.5, l.y), Vector3(0.05, h, 0.05), G, 0x8a8a84)
	for y in int(h / 0.6):
		for i in 3:
			var a: Vector2 = legs[i]
			var b: Vector2 = legs[(i + 1) % 3]
			for j in 6:
				var t := j / 5.0
				var p := a.lerp(b, t)
				k.cbox(Vector3(p.x, y * 0.6 + t * 0.6, p.y), Vector3(0.04, 0.04, 0.04), G, 0x8a8a84, 0.0)
	# the Yagi: a boom with elements, pointing north-east
	k.cbox(Vector3(0, h + 0.2, 0), Vector3(0.05, 0.4, 0.05), G, 0x8a8a84)
	k.cbox(Vector3(0, h + 0.4, 0), Vector3(0.05, 0.05, 3.0), G, 0x9a9a94)
	for i in 7:
		var w := 1.3 - i * 0.08
		k.cbox(Vector3(0, h + 0.4, -1.4 + i * 0.45), Vector3(w, 0.03, 0.03), G, 0x9a9a94)
	# the helical antenna: copper wound round a pole, a home-made reflector disc
	var base := h * 0.55
	k.cbox(Vector3(0.0, base, -0.6), Vector3(0.05, 0.05, 0.9), G, 0x8a8a84)
	k.cbox(Vector3(0.0, base, -1.05), Vector3(0.9, 0.9, 0.03), G, 0x7a7a74)
	for i in 60:
		var a := i * TAU / 12.0
		k.cbox(Vector3(cos(a) * 0.18, base + sin(a) * 0.18, -1.05 - i * 0.03), Vector3(0.035, 0.035, 0.035), G, 0xb07040, 0.0)
	k.cbox(Vector3(0, h + 0.75, 0), Vector3(0.05, 0.3, 0.05), G, 0x8a8a84)
