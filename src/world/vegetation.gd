class_name Vegetation
extends RefCounted
## M001: woodland around the farm. Tree and bush models are voxel-sculpted
## in code (0.1 m voxels; trunks = rigid, foliage = leaf for the wind sway of
## Crusoe's voxel_model shader) and drawn with one MultiMeshInstance3D per
## model (Crusoe's lesson: few draw calls, no node per tree). Trees outside
## the playable map use a 2x downsampled model and cast no shadows. Trunks
## inside the map stamp hidden occupancy (they block movement and sight).

const L := preload("res://src/world/farm_layout.gd")
const VS := 0.14

const SPRUCE := [0x1f2b1c, 0x263322, 0x2c3a27, 0x1a2418]
const BIRCH_LEAF := [0x48522e, 0x3e4a2a, 0x56603a]
const OAK_LEAF := [0x2a3a22, 0x324428, 0x26331e]

static var _models := {}
static var _models_e := {}
static var _grids := {}


static func _grid(size_m: Vector3, origin: Vector3) -> VoxelGrid:
	return VoxelGrid.new(Vector3i((size_m / VS).ceil()), VS, origin)


static func _spruce(seed: int, h: float) -> VoxelGrid:
	## Whorls of solid branch arms (angular sectors, drooping at the tips),
	## a few flat colours per whorl: the greedy mesher merges them well, the
	## shader adds the per-voxel grain. ~10-20k triangles per tree.
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var rad := h * 0.26
	var g := _grid(Vector3(rad * 2 + 0.6, h + 0.3, rad * 2 + 0.6), Vector3(-rad - 0.3, 0, -rad - 0.3))
	var n := g.size()
	var cx := n.x / 2
	var cz := n.z / 2
	var ny := int(h / VS)
	for y in ny:
		g.set_v(cx, y, cz, 1, VoxelModel.c(0x3a2e24))
		if y < ny * 0.5:
			g.set_v(cx + 1, y, cz, 1, VoxelModel.c(0x33291f))
	var y := int(ny * 0.16)
	var whorl := 0
	while y < ny - 2:
		var fy := float(y) / ny
		var R := rad * pow(1.0 - fy, 0.95) + 0.2
		var rr := int(R / VS)
		var arms := 5 + r.randi() % 3
		var ph := r.randf() * TAU
		var col := VoxelModel.c(SPRUCE[whorl % SPRUCE.size()])
		var dead := fy < 0.28 and r.randf() < 0.35
		for z in range(-rr, rr + 1):
			for x in range(-rr, rr + 1):
				var d := sqrt(float(x * x + z * z)) * VS
				if d > R or d < 0.05:
					continue
				var a := atan2(float(z), float(x))
				var arm := cos(arms * a + ph + d * 0.8)
				if arm < -0.15 - 0.35 * (1.0 - d / R):
					continue
				var droop := int(d * 0.4 / VS / 2.0) * 2
				var c := col.darkened(0.12) if arm < 0.3 else col
				if dead and d > R * 0.4:
					c = VoxelModel.c(0x4a3a2a)
				g.set_v(cx + x, y - droop, cz + z, 2, c)
				if d < R * 0.6:
					g.set_v(cx + x, y - droop + 1, cz + z, 2, c)
		y += 3 + int(r.randf() * 2.0)
		whorl += 1
	for k in 4:
		g.set_v(cx, ny - 4 + k, cz, 2, VoxelModel.c(SPRUCE[1]))
	return g


static func _broadleaf(seed: int, h: float, birch: bool) -> VoxelGrid:
	## Trunk, a few limbs and solid noisy foliage blobs (one colour per blob).
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var crown := h * (0.3 if birch else 0.36)
	var g := _grid(Vector3(crown * 2 + 1.0, h + 0.4, crown * 2 + 1.0), Vector3(-crown - 0.5, 0, -crown - 0.5))
	var n := g.size()
	var cx := n.x / 2
	var cz := n.z / 2
	var ny := int(h / VS)
	var trunk_top := int(ny * (0.5 if birch else 0.42))
	var lean := Vector2(r.randf_range(-0.5, 0.5), r.randf_range(-0.5, 0.5))
	for y in trunk_top + 6:
		var fy := float(y) / ny
		var ox := int(lean.x * fy * 4.0)
		var oz := int(lean.y * fy * 4.0)
		var tw := 1 if birch else (2 if fy < 0.25 else 1)
		for dz in range(-tw + 1, tw + (0 if birch else 1)):
			for dx in range(-tw + 1, tw + (0 if birch else 1)):
				var c := 0x3e3228
				if birch:
					c = 0xb0aca2 if VoxelMesher.hash3(dx, y / 2, dz + seed) > 0.25 else 0x2a2622
				g.set_v(cx + dx + ox, y, cz + dz + oz, 1, VoxelModel.c(c))
	var blobs := []
	for b in (4 if birch else 5):
		var a := r.randf() * TAU
		var dist := r.randf_range(0.15, 0.6) * crown
		var by := r.randf_range(trunk_top * VS + crown * 0.35, h - crown * 0.45)
		blobs.append([Vector3(cos(a) * dist, by, sin(a) * dist), r.randf_range(0.45, 0.7) * crown])
	for bl in blobs:
		var c: Vector3 = bl[0]
		var from := Vector3(lean.x * 0.4, trunk_top * VS, lean.y * 0.4)
		for s in 14:
			var p := from.lerp(c, float(s) / 14)
			g.set_v(cx + int(p.x / VS), int(p.y / VS), cz + int(p.z / VS), 1, VoxelModel.c(0x3a3026 if not birch else 0x9a968c))
	var pal: Array = BIRCH_LEAF if birch else OAK_LEAF
	for bi in blobs.size():
		var bl: Array = blobs[bi]
		var bc: Vector3 = bl[0]
		var br: float = bl[1]
		var col := VoxelModel.c(pal[bi % pal.size()])
		var R := int(br / VS) + 2
		for y in range(-R, R + 1):
			for z in range(-R, R + 1):
				for x in range(-R, R + 1):
					var q := Vector3(x, y * 1.25, z) * VS
					var d := q.length() / br
					var nz := (VoxelMesher.hash3((x + int(bc.x / VS)) / 2, (y + int(bc.y / VS)) / 2, (z + seed) / 2) - 0.5) * 0.45
					if d > 1.0 + nz:
						continue
					var vx := cx + int(bc.x / VS) + x
					var vy := int(bc.y / VS) + y
					var vz := cz + int(bc.z / VS) + z
					g.set_v(vx, vy, vz, 2, col.darkened(0.15) if y < -R / 3 else col)
	return g


static func _bush(seed: int) -> VoxelGrid:
	var g := _grid(Vector3(1.8, 1.3, 1.8), Vector3(-0.9, 0, -0.9))
	var n := g.size()
	for y in n.y:
		for z in n.z:
			for x in n.x:
				var p := Vector3((x - n.x * 0.5) / (n.x * 0.5), (y - 1.0) / n.y, (z - n.z * 0.5) / (n.z * 0.5))
				var d := Vector2(p.x, p.z).length() + absf(p.y - 0.45) * 1.3
				if d > 0.95 + (VoxelMesher.hash3(x, y, z + seed) - 0.5) * 0.4:
					continue
				if VoxelMesher.hash3(x + seed, y, z) < 0.45:
					continue
				g.set_v(x, y, z, 2, VoxelModel.c(OAK_LEAF[(x + y + z) % 3]))
	return g


static func _dead(seed: int, h: float) -> VoxelGrid:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var g := _grid(Vector3(5, h + 0.3, 5), Vector3(-2.5, 0, -2.5))
	var n := g.size()
	var cx := n.x / 2
	var cz := n.z / 2
	var ny := int(h / VS)
	for y in ny:
		for dz in 2:
			for dx in 2:
				if y > ny * 0.7 and (dx + dz) > 0:
					continue
				g.set_v(cx + dx, y, cz + dz, 1, VoxelModel.c(0x3a3430 if y % 3 else 0x2e2824))
	for b in 9:
		var a := r.randf() * TAU
		var by := r.randf_range(0.35, 0.9) * h
		var len := r.randf_range(0.8, 2.1) * (1.0 - by / h * 0.5)
		var rise := r.randf_range(0.2, 0.9)
		for s in int(len / VS):
			var t := s * VS
			var p := Vector3(cos(a) * t, by + t * rise, sin(a) * t)
			g.set_v(cx + int(p.x / VS), int(p.y / VS), cz + int(p.z / VS), 1, VoxelModel.c(0x34302a))
			if s > 4 and s % 5 == 0:
				var a2 := a + r.randf_range(-0.9, 0.9)
				for s2 in 6:
					var q := p + Vector3(cos(a2), 0.7, sin(a2)) * s2 * VS
					g.set_v(cx + int(q.x / VS), int(q.y / VS), cz + int(q.z / VS), 1, VoxelModel.c(0x2e2a26))
	return g


static func _grass_tuft(seed: int) -> VoxelGrid:
	var vs := 0.04
	var g := VoxelGrid.new(Vector3i(10, 9, 10), vs, Vector3(-0.2, 0, -0.2))
	var r := RandomNumberGenerator.new()
	r.seed = seed
	for b in 7:
		var x := r.randi_range(1, 8)
		var z := r.randi_range(1, 8)
		var hgt := r.randi_range(3, 8)
		var c := Color8(0x3e, 0x4a, 0x2e).lerp(Color8(0x5a, 0x58, 0x3a), r.randf())
		for y in hgt:
			# two flat tones per blade (merges into few quads; the shader adds grain)
			g.set_v(x, y, z, 2, c.darkened(0.22) if y < hgt / 2 else c)
	return g


## The model `name` (cached): {"mesh", "far"} (far = 2x downsampled).
static func model(name: String) -> Dictionary:
	if _models.has(name):
		return _models[name]
	var g: VoxelGrid
	var variant := "plant"
	match name:
		"spruce_a": g = _spruce(11, 9.5)
		"spruce_b": g = _spruce(23, 7.5)
		"spruce_c": g = _spruce(37, 11.5)
		"birch_a": g = _broadleaf(41, 8.0, true)
		"oak_a": g = _broadleaf(53, 8.5, false)
		"oak_b": g = _broadleaf(67, 7.0, false)
		"bush_a": g = _bush(3)
		"bush_b": g = _bush(9)
		"dead_a": g = _dead(71, 7.5)
		"grass_a":
			g = _grass_tuft(5)
			variant = "grass"
		"grass_b":
			g = _grass_tuft(15)
			variant = "grass"
	_grids[name] = g
	var m := VoxelModel.mesh(g, Vector3.ZERO, variant)
	var far := m
	if not name.begins_with("grass") and not name.begins_with("bush"):
		far = VoxelModel.mesh(VoxelMesher.downsample(g, 2), Vector3.ZERO, variant)
	_models[name] = {"mesh": m, "far": far}
	return _models[name]


static func _clearing_dist(p: Vector2) -> float:
	var best := INF
	for r: Rect2 in L.CLEARINGS:
		var dx := maxf(maxf(r.position.x - p.x, 0.0), p.x - r.end.x)
		var dz := maxf(maxf(r.position.y - p.y, 0.0), p.y - r.end.y)
		best = minf(best, Vector2(dx, dz).length())
	return best


## Visual pass: trees smoothed from their 2x coarser voxels (natural,
## rounded canopy masses at a fraction of the triangles), bushes from full
## resolution; organic: low sharpness, trunks a little firmer.
static func model_e(name: String) -> ArrayMesh:
	if not _models_e.has(name):
		model(name)
		var g: VoxelGrid = _grids[name]
		var tree := not name.begins_with("bush") and not name.begins_with("grass")
		if tree:
			g = VoxelMesher.downsample(g, 2)
		_models_e[name] = VisualStyle.smooth_mesh(g, {1: 0.45, 2: 0.05}, VisualStyle.material("plant"), 12, 0.65)
	return _models_e[name]


## Scatters the woods, bushes and grass under `parent`. Returns stats.
static func plant(parent: Node3D, world: WorldVoxels) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 1979
	var groups := {}           ## model#lod -> Array[Transform3D]
	var tree_names := ["spruce_a", "spruce_b", "spruce_c", "spruce_a", "spruce_b", "birch_a", "oak_a", "oak_b"]
	var placed: Array[Vector2] = []
	var count := 0
	# a jittered grid over the map and a ring beyond it
	var step := 3.4
	var y := -7.0
	while y < L.SIZE.z + 7.0:
		var x := -7.0
		while x < L.SIZE.x + 7.0:
			var p := Vector2(x + r.randf_range(-1.0, 1.0), y + r.randf_range(-1.0, 1.0))
			x += step
			var inside := p.x > 0.5 and p.y > 0.5 and p.x < L.SIZE.x - 0.5 and p.y < L.SIZE.z - 0.5
			if L.in_clearing(p.x, p.y) or Ground.road_dist(p) < 2.2:
				continue
			# thinner woods near the yard, denser at the edges
			var edge := minf(minf(p.x, p.y), minf(L.SIZE.x - p.x, L.SIZE.z - p.y))
			if inside and edge > 6.0 and r.randf() < 0.45:
				continue
			var too_close := false
			for q in placed:
				if q.distance_squared_to(p) < 3.2:
					too_close = true
					break
			if too_close:
				continue
			placed.append(p)
			var nm: String = tree_names[r.randi() % tree_names.size()]
			if inside and r.randf() < 0.05:
				nm = "dead_a"
			# full detail only near the open ground the camera looks at
			var lod := "near" if inside and _clearing_dist(p) < 6.0 else "far"
			var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.15)), Vector3(p.x, 0, p.y))
			var key := nm + "#" + lod
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(t)
			count += 1
			if inside and world != null:
				world.stamp(Vector3(p.x - 0.2, 0, p.y - 0.2), Vector3(p.x + 0.2, 3.0, p.y + 0.2), WorldVoxels.PROP_TALL)
		y += step
	# bushes along the woods' edge and the fence
	var bushes := 0
	for i in 140:
		var p := Vector2(r.randf_range(1.0, L.SIZE.x - 1.0), r.randf_range(1.0, L.SIZE.z - 1.0))
		if L.HOUSE.grow(1.5).has_point(p) or Ground.road_dist(p) < 1.8 or L.SHED.grow(1.0).has_point(p) or L.GARDEN.grow(0.6).has_point(p):
			continue
		if L.in_clearing(p.x, p.y):
			continue
		var nm := "bush_a" if i % 2 else "bush_b"
		var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1, r.randf_range(0.7, 1.2), 1) * r.randf_range(0.7, 1.3)), Vector3(p.x, 0, p.y))
		var key := nm + "#near"
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(t)
		bushes += 1
		if world != null:
			world.stamp(Vector3(p.x - 0.45, 0, p.y - 0.45), Vector3(p.x + 0.45, 0.9, p.y + 0.45), WorldVoxels.PROP_LOW)
	# grass tufts in the open
	var tufts := 0
	for i in 0:   # voxel grass tufts read as sticks at tactical distance: off (see report)
		var p := Vector2(r.randf_range(0.0, L.SIZE.x), r.randf_range(0.0, L.SIZE.z))
		if L.HOUSE.grow(0.3).has_point(p) or Ground.road_dist(p) < 1.0 or Ground.path_dist(p) < 0.4 or L.SHED.grow(0.2).has_point(p) or L.PORCH.grow(0.3).has_point(p):
			continue
		var nm := "grass_a" if i % 2 else "grass_b"
		var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.5)), Vector3(p.x, 0, p.y))
		var key := nm + "#near"
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(t)
		tufts += 1
	var tris := 0
	for key in groups:
		var parts: PackedStringArray = str(key).split("#")
		var md := model(parts[0])
		var mesh: ArrayMesh = md["mesh"] if parts[1] == "near" else md["far"]
		var ts: Array = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = ts.size()
		for i in ts.size():
			mm.set_instance_transform(i, ts[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "veg_" + str(key)
		mmi.multimesh = mm
		# Crusoe's lesson: shadows from a low-detail proxy, never the full tree
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)
		# the experimental look of the same instances
		var mm_e := MultiMesh.new()
		mm_e.transform_format = MultiMesh.TRANSFORM_3D
		mm_e.mesh = model_e(parts[0])
		mm_e.instance_count = ts.size()
		for i in ts.size():
			mm_e.set_instance_transform(i, ts[i])
		var mmi_e := MultiMeshInstance3D.new()
		mmi_e.name = "vegE_" + str(key)
		mmi_e.multimesh = mm_e
		mmi_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi_e)
		VisualStyle.pair(mmi, mmi_e)
		if parts[1] == "near" and not parts[0].begins_with("grass"):
			var proxy := MultiMesh.new()
			proxy.transform_format = MultiMesh.TRANSFORM_3D
			proxy.mesh = md["far"]
			proxy.instance_count = ts.size()
			for i in ts.size():
				proxy.set_instance_transform(i, ts[i])
			var pmi := MultiMeshInstance3D.new()
			pmi.name = "shadow_" + str(key)
			pmi.multimesh = proxy
			pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			pmi.layers = FarmLighting.TREE_SHADOW_LAYER
			parent.add_child(pmi)
		if mesh.get_surface_count() > 0:
			tris += mesh.surface_get_array_index_len(0) / 3 * ts.size()
	var tris_e := 0
	for key in groups:
		var me := model_e(str(key).split("#")[0])
		if me.get_surface_count() > 0:
			tris_e += me.surface_get_array_index_len(0) / 3 * (groups[key] as Array).size()
	return {"trees": count, "bushes": bushes, "grass": tufts, "tris": tris, "tris_experimental": tris_e}
