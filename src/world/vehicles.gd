class_name Vehicles
extends RefCounted
## M001: two voxel vehicles (5 cm voxels, PropKit): the hunters' pickup by
## the road (headlights on) and the residents' old estate car beside the
## house, its driver's door open and the dome light still on. Local space:
## the vehicle faces -Z, origin on the ground at its centre.

const R := VoxelModel.RIGID
const G := VoxelModel.GLOSSY
const E := VoxelModel.EMISSIVE

static var _models := {}
static var _models_e := {}
const SHARP := {VoxelModel.GLOSSY: 0.55, VoxelModel.RIGID: 0.3, VoxelModel.EMISSIVE: 0.8}


static func _wheel(k: PropKit, c: Vector3, radius: float, width: float) -> void:
	var step := PropKit.VS
	var dz := -radius
	while dz <= radius:
		var hh := sqrt(maxf(radius * radius - dz * dz, 0.0))
		k.add(Vector3(c.x - width * 0.5, c.y - hh, c.z + dz), Vector3(c.x + width * 0.5, c.y + hh, c.z + dz + step), R, 0x1c1c1c, 0.04)
		if absf(dz) < radius * 0.5:
			var hub := sqrt(maxf(radius * radius * 0.25 - dz * dz, 0.0))
			var sx := signf(c.x)
			k.add(Vector3(c.x + sx * width * 0.5 - sx * 0.02, c.y - hub, c.z + dz), Vector3(c.x + sx * width * 0.5 + sx * 0.02, c.y + hub, c.z + dz + step), G, 0x6a6c6a, 0.03)
		dz += step


static func _pickup(k: PropKit) -> void:
	var body := 0x3a4038
	var dark := 0x262a24
	# chassis and lower body
	k.add(Vector3(-0.92, 0.4, -2.65), Vector3(0.92, 0.95, 2.6), G, body, 0.04)
	k.add(Vector3(-0.9, 0.95, -2.6), Vector3(0.9, 1.05, -1.3), G, body, 0.04)          # bonnet
	# cab
	k.add(Vector3(-0.86, 0.95, -1.3), Vector3(0.86, 1.8, 0.1), G, body, 0.04)
	k.add(Vector3(-0.8, 1.15, -1.32), Vector3(0.8, 1.72, -1.25), G, 0x1a2024, 0.02)    # windscreen
	for s in [-1, 1]:
		k.add(Vector3(s * 0.87 - 0.02, 1.15, -1.1), Vector3(s * 0.87 + 0.02, 1.7, -0.05), G, 0x1a2024, 0.02)
	k.add(Vector3(-0.8, 1.2, 0.08), Vector3(0.8, 1.68, 0.12), G, 0x1a2024, 0.02)
	# bed with sides and a tarp-covered load
	k.add(Vector3(-0.92, 0.95, 0.15), Vector3(0.92, 1.3, 2.6), G, body, 0.04)
	k.carve(Vector3(-0.84, 1.0, 0.22), Vector3(0.84, 1.31, 2.52))
	k.add(Vector3(-0.6, 1.0, 0.5), Vector3(0.4, 1.45, 1.6), R, 0x3e4a36, 0.1)          # tarp
	k.add(Vector3(0.45, 1.0, 1.8), Vector3(0.8, 1.3, 2.4), R, 0x4a4c36, 0.05, 3)       # ammo crate
	# bumpers, grille, lights
	k.add(Vector3(-0.95, 0.4, -2.75), Vector3(0.95, 0.6, -2.62), G, 0x5a5c5c, 0.03)
	k.add(Vector3(-0.95, 0.4, 2.6), Vector3(0.95, 0.55, 2.72), G, 0x5a5c5c, 0.03)
	k.add(Vector3(-0.55, 0.65, -2.66), Vector3(0.55, 0.92, -2.62), G, dark, 0.03)
	for s in [-1, 1]:
		k.add(Vector3(s * 0.75 - 0.12, 0.72, -2.67), Vector3(s * 0.75 + 0.12, 0.88, -2.62), E, 0xf0e8d0, 0.0)
		k.add(Vector3(s * 0.8 - 0.08, 0.7, 2.62), Vector3(s * 0.8 + 0.08, 0.85, 2.66), G, 0x5a1a16, 0.0)
		k.add(Vector3(s * 0.92 - 0.06, 1.35, -1.25), Vector3(s * 0.92 + 0.06, 1.45, -1.1), G, 0x2a2a2a)   # mirrors
	# wheel arches carved, wheels
	for zc in [-1.75, 1.75]:
		for s in [-1, 1]:
			k.carve(Vector3(s * 0.93 - 0.3, 0.0, zc - 0.48), Vector3(s * 0.93 + 0.3, 0.8, zc + 0.48))
			_wheel(k, Vector3(s * 0.78, 0.4, zc), 0.4, 0.3)


static func _estate(k: PropKit) -> void:
	var body := 0x7e7666
	k.add(Vector3(-0.86, 0.3, -2.35), Vector3(0.86, 0.85, 2.35), G, body, 0.04)
	k.add(Vector3(-0.8, 0.85, -1.15), Vector3(0.8, 1.42, 1.95), G, body, 0.04)
	# glass all round, the driver's (left) door open: a gap in the side
	k.add(Vector3(-0.74, 0.95, -1.2), Vector3(0.74, 1.35, -1.12), G, 0x1c2226, 0.02)
	for s in [-1, 1]:
		k.add(Vector3(s * 0.8 - 0.02, 0.95, -1.0), Vector3(s * 0.8 + 0.02, 1.36, 1.8), G, 0x1c2226, 0.02)
	k.add(Vector3(-0.74, 0.95, 1.92), Vector3(0.74, 1.35, 1.98), G, 0x1c2226, 0.02)
	k.carve(Vector3(-0.9, 0.35, -0.95), Vector3(-0.7, 1.38, 0.05))
	# interior: seats and a dashboard
	k.add(Vector3(-0.65, 0.4, -0.5), Vector3(-0.1, 0.95, 0.05), R, 0x3a3430, 0.06)
	k.add(Vector3(0.1, 0.4, -0.5), Vector3(0.65, 0.95, 0.05), R, 0x3a3430, 0.06)
	k.add(Vector3(-0.7, 0.75, -1.1), Vector3(0.7, 0.95, -0.9), R, 0x2a2624)
	k.add(Vector3(-0.08, 1.38, -0.3), Vector3(0.08, 1.41, -0.15), E, 0xf0e0b0, 0.0)  # dome light
	# the open door, swung out
	k.add(Vector3(-1.75, 0.35, -1.2), Vector3(-1.7, 1.38, -0.25), G, body, 0.04)
	k.add(Vector3(-1.76, 0.95, -1.15), Vector3(-1.69, 1.35, -0.3), G, 0x1c2226, 0.02)
	k.add(Vector3(-0.9, 0.35, -1.25), Vector3(-0.85, 0.9, -1.15), G, body)
	# bumpers and lights
	k.add(Vector3(-0.88, 0.3, -2.45), Vector3(0.88, 0.48, -2.33), G, 0x6a6c6a)
	k.add(Vector3(-0.88, 0.3, 2.33), Vector3(0.88, 0.48, 2.45), G, 0x6a6c6a)
	for s in [-1, 1]:
		k.add(Vector3(s * 0.65 - 0.14, 0.6, -2.38), Vector3(s * 0.65 + 0.14, 0.74, -2.34), G, 0xb8b4a0, 0.0)
		k.add(Vector3(s * 0.72 - 0.1, 0.62, 2.34), Vector3(s * 0.72 + 0.1, 0.76, 2.38), G, 0x5a1a16, 0.0)
	for zc in [-1.5, 1.45]:
		for s in [-1, 1]:
			k.carve(Vector3(s * 0.87 - 0.25, 0.0, zc - 0.4), Vector3(s * 0.87 + 0.25, 0.7, zc + 0.4))
			_wheel(k, Vector3(s * 0.74, 0.32, zc), 0.32, 0.24)


static func model(name: String) -> ArrayMesh:
	if not _models.has(name):
		var k := PropKit.new()
		if name == "pickup":
			_pickup(k)
		else:
			_estate(k)
		_models[name] = k.mesh()
		_models_e[name] = VisualStyle.smooth_mesh(k.grid(), SHARP, VisualStyle.material(""))
	return _models[name]


## Places both vehicles; returns {"pickup": MeshInstance3D, "estate": ...}.
static func place(parent: Node3D, world: WorldVoxels) -> Dictionary:
	var out := {}
	for spec in [["pickup", FarmLayout.TRUCK], ["estate", FarmLayout.CAR]]:
		var name: String = spec[0]
		var at: Array = spec[1]
		var mi := VoxelModel.instance(model(name))
		mi.name = name
		mi.position = at[0]
		mi.rotation.y = at[1]
		parent.add_child(mi)
		VisualStyle.swap(mi, model(name), _models_e[name])
		out[name] = mi
		if world != null:
			var wa := mi.transform * model(name).get_aabb()
			world.stamp(wa.position + Vector3(0.1, 0, 0.1), Vector3(wa.end.x - 0.1, 1.9, wa.end.z - 0.1), WorldVoxels.PROP_TALL)
	return out
