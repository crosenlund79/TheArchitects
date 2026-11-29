class_name WeaponModels
extends RefCounted
## M001: voxel weapon models (1.5 cm voxels, like the characters). Gun space
## follows SirensWentQuiet's EliRig: the barrel points along -Y, +Z is "down"
## (the grips hang below the bore), the butt plate is at +Y ~0.33 m and the
## trigger grip at the origin. muzzle(kind) gives the muzzle point.

const VS := 0.015
const WOOD := 0x5a3c26
const WOOD_D := 0x46301e
const STEEL := 0x2a2b2e
const STEEL_L := 0x3c3e42
const RUBBER := 0x1a1a1a
const TORCH := 0x303234

static var _cache := {}


static func muzzle(kind: String) -> Vector3:
	match kind:
		"rifle": return Vector3(0.0, -0.74, 0.0)
		"shotgun": return Vector3(0.0, -0.66, 0.0)
		"revolver": return Vector3(0.0, -0.2, -0.01)
	return Vector3(0.0, -0.6, 0.0)


## Where the weapon light sits (gun space), shining along -Y.
static func light_mount(kind: String) -> Vector3:
	match kind:
		"rifle": return Vector3(0.0, -0.5, 0.045)
		"shotgun": return Vector3(0.0, -0.46, 0.05)
		"revolver": return Vector3(0.0, -0.12, 0.04)
	return Vector3(0.0, -0.4, 0.04)


static func two_handed(kind: String) -> bool:
	return kind != "revolver"


## A Node3D with the weapon mesh (shared per kind).
static func make(kind: String) -> Node3D:
	if not _cache.has(kind):
		_cache[kind] = _build(kind)
	var n := Node3D.new()
	n.name = "Weapon"
	var mi := VoxelModel.instance(_cache[kind])
	n.add_child(mi)
	return n


## Voxel helper: a box given in metres (gun space), centre + half size.
static func _b(g: VoxelGrid, o: Vector3, centre: Vector3, half: Vector3, m: int, col: int, jit := 0.06) -> void:
	var lo := Vector3i(((centre - half - o) / VS).round())
	var hi := Vector3i(((centre + half - o) / VS).round()) - Vector3i.ONE
	VoxelModel.box(g, lo, hi, m, col, jit)


static func _build(kind: String) -> ArrayMesh:
	var o := Vector3(-0.06, -0.8, -0.08)            # grid origin (gun space)
	var g := VoxelGrid.new(Vector3i(8, 80, 18), VS, o)
	match kind:
		"rifle":
			# bolt-action hunting rifle with a scope and a weapon light
			_b(g, o, Vector3(0, 0.2, 0.03), Vector3(0.022, 0.14, 0.045), 1, WOOD)          # butt stock
			_b(g, o, Vector3(0, 0.33, 0.035), Vector3(0.024, 0.01, 0.05), 1, RUBBER)       # butt pad
			_b(g, o, Vector3(0, 0.02, 0.055), Vector3(0.016, 0.03, 0.04), 1, WOOD_D)       # grip
			_b(g, o, Vector3(0, -0.2, 0.012), Vector3(0.022, 0.22, 0.022), 1, WOOD)        # fore stock
			_b(g, o, Vector3(0, -0.12, -0.012), Vector3(0.015, 0.16, 0.015), 4, STEEL)     # receiver
			_b(g, o, Vector3(0, -0.56, -0.008), Vector3(0.008, 0.2, 0.008), 4, STEEL)      # barrel
			_b(g, o, Vector3(0.022, -0.06, -0.01), Vector3(0.012, 0.008, 0.008), 4, STEEL_L)  # bolt handle
			_b(g, o, Vector3(0, -0.1, -0.048), Vector3(0.016, 0.13, 0.016), 4, STEEL)      # scope
			_b(g, o, Vector3(0, -0.24, -0.048), Vector3(0.02, 0.015, 0.02), 4, STEEL)      # objective bell
			_b(g, o, Vector3(0, 0.03, -0.048), Vector3(0.018, 0.012, 0.018), 4, STEEL)     # eyepiece
			_b(g, o, Vector3(0, -0.5, 0.045), Vector3(0.014, 0.05, 0.014), 4, TORCH)       # light
			_b(g, o, Vector3(0, -0.555, 0.045), Vector3(0.012, 0.006, 0.012), 5, 0xe8e0c8, 0.0)
		"shotgun":
			_b(g, o, Vector3(0, 0.2, 0.035), Vector3(0.022, 0.13, 0.042), 1, WOOD_D)
			_b(g, o, Vector3(0, 0.33, 0.04), Vector3(0.024, 0.01, 0.05), 1, RUBBER)
			_b(g, o, Vector3(0, 0.0, 0.03), Vector3(0.02, 0.07, 0.03), 4, STEEL)          # receiver
			_b(g, o, Vector3(0, -0.36, -0.006), Vector3(0.011, 0.3, 0.011), 4, STEEL)     # barrel
			_b(g, o, Vector3(0, -0.3, 0.02), Vector3(0.01, 0.24, 0.01), 4, STEEL_L)       # magazine tube
			_b(g, o, Vector3(0, -0.3, 0.025), Vector3(0.022, 0.07, 0.022), 1, WOOD)       # pump
			_b(g, o, Vector3(0, 0.05, 0.075), Vector3(0.014, 0.025, 0.03), 1, WOOD_D)     # grip
			_b(g, o, Vector3(0, -0.46, 0.05), Vector3(0.014, 0.05, 0.014), 4, TORCH)
			_b(g, o, Vector3(0, -0.515, 0.05), Vector3(0.012, 0.006, 0.012), 5, 0xe8e0c8, 0.0)
		"revolver":
			_b(g, o, Vector3(0, -0.1, -0.005), Vector3(0.008, 0.1, 0.009), 4, STEEL)      # barrel
			_b(g, o, Vector3(0, -0.01, 0.0), Vector3(0.017, 0.025, 0.018), 4, STEEL_L)    # cylinder
			_b(g, o, Vector3(0, 0.02, 0.055), Vector3(0.014, 0.022, 0.045), 1, WOOD_D)    # grip
			_b(g, o, Vector3(0, -0.12, 0.04), Vector3(0.012, 0.035, 0.012), 4, TORCH)
			_b(g, o, Vector3(0, -0.158, 0.04), Vector3(0.01, 0.005, 0.01), 5, 0xe8e0c8, 0.0)
	return VoxelModel.mesh(g)
