class_name SmoothRules
extends RefCounted
## M003: object-dependent smoothing, the project's visual direction. Each
## voxel of a model is classified by what it physically is (the model, its
## material kind, sometimes its colour):
##   - hard (wood, frames, shelves, desks, brick, steel boxes, glass, lamps):
##     kept as crisp greedy-meshed voxels (VoxelMesher, voxel_model shader);
##   - smoothed (upholstery, mattresses, cloth, foliage, pipes, cables, hoses,
##     tyres, rounded bodywork, ceramics): constrained surface nets
##     (SelectiveMesher variant E, voxel_smooth shader) at a sharpness that
##     keeps their shape (no wax, no melting).
## mesh() returns one ArrayMesh with up to two surfaces: 0 hard, 1 smoothed.
## People and creatures keep their own per-part rules (VisualStyle), the
## world structure (walls, floors) stays hard, vegetation stays organic.
## Thread-safe apart from the shared materials (created once, read-only).

const HARD := 1.0

## Defaults per material kind (VoxelModel ids)
const BY_KIND := {VoxelModel.RIGID: HARD, VoxelModel.LEAF: 0.2, VoxelModel.SOFT: 0.3, VoxelModel.GLOSSY: HARD, VoxelModel.EMISSIVE: HARD}

## Per-model overrides: {kind: sharpness}; "*" for every kind; "dark" for
## near-black voxels (tyres, rubber, cable sheaths).
const MODELS := {
	# round utility parts: pipes, cables, hoses, drums, cylinders
	"pipes": {"*": 0.35}, "coax": {"*": 0.3}, "cable_run": {"*": 0.3}, "wire": {"*": 0.3}, "hose_rack": {"*": 0.3},
	"drums": {VoxelModel.GLOSSY: 0.4}, "water_drums": {VoxelModel.GLOSSY: 0.45}, "tires": {"*": 0.3},
	"farm:propane": {VoxelModel.GLOSSY: 0.4}, "fire_pole": {"*": 0.35}, "coil": {"*": 0.35},
	"patch_panel": {"dark": HARD, VoxelModel.RIGID: 0.35},
	# mechanical equipment: selective
	"boiler": {VoxelModel.GLOSSY: 0.6}, "generator": {VoxelModel.GLOSSY: 0.75}, "siren": {VoxelModel.GLOSSY: 0.55},
	"water_cooler": {VoxelModel.GLOSSY: 0.5}, "crt": {VoxelModel.GLOSSY: 0.7}, "reel": {VoxelModel.GLOSSY: 0.75},
	"microscope": {VoxelModel.GLOSSY: 0.6}, "jars": {VoxelModel.GLOSSY: 0.45}, "thermos": {"*": 0.4},
	"dish": {VoxelModel.GLOSSY: 0.55}, "hydrant": {VoxelModel.GLOSSY: 0.5}, "beacon": {"*": HARD},
	# ceramics and kitchenware
	"farm:toilet": {VoxelModel.GLOSSY: 0.5}, "farm:washbasin": {VoxelModel.GLOSSY: 0.5}, "farm:bathtub": {VoxelModel.GLOSSY: 0.55},
	"farm:kettle": {VoxelModel.GLOSSY: 0.5}, "farm:mug": {"*": 0.5}, "farm:mug_tipped": {"*": 0.5}, "farm:plates": {VoxelModel.GLOSSY: 0.5},
	"farm:fridge": {VoxelModel.GLOSSY: 0.8}, "farm:washing_machine": {VoxelModel.GLOSSY: 0.8}, "farm:freezer": {VoxelModel.GLOSSY: 0.8},
	"farm:ball": {"*": 0.3}, "farm:apples": {"*": 0.3}, "farm:watering_can": {VoxelModel.GLOSSY: 0.5},
	# vehicles: rounded bodywork, round tyres, crisp glass, lights and trim
	"fire_engine": {VoxelModel.GLOSSY: 0.6, "dark": 0.3}, "van": {VoxelModel.GLOSSY: 0.6, "dark": 0.3},
	"car_a": {VoxelModel.GLOSSY: 0.55, "dark": 0.3}, "car_b": {VoxelModel.GLOSSY: 0.55, "dark": 0.3},
	"pickup": {VoxelModel.GLOSSY: 0.55, "dark": 0.3}, "estate": {VoxelModel.GLOSSY: 0.55, "dark": 0.3},
	"farm:wheelbarrow": {"dark": 0.3}, "farm:bicycle": {"dark": 0.35},
	# bags, laundry, bedding: soft (already by kind); paper stays crisp
	"farm:laundry": {VoxelModel.SOFT: 0.25}, "duffel": {"*": 0.3}, "sleeping_bag": {"*": 0.3}, "dust_sheet": {"*": 0.3},
	"headphones": {"*": 0.4},
}

static var _mats := {}


## Sharpness of one voxel (>= 0.99 means: keep it a hard voxel).
static func sharpness(model: String, kind: int, col: Color) -> float:
	var o: Dictionary = MODELS.get(model, {})
	if not o.is_empty():
		if o.has("dark") and col.v < 0.16:
			return float(o["dark"])
		if o.has(kind):
			return float(o[kind])
		if o.has("*"):
			return float(o["*"])
	return float(BY_KIND.get(kind, HARD))


## Mixed mesh arrays of a VoxelGrid: [hard arrays, smoothed arrays] (either
## may be empty). Thread-safe (no resources).
static func arrays(g: VoxelGrid, model: String, coarse_soft := false) -> Array:
	var n := g.mat.size()
	var hard := g.copy()
	var soft := g.copy()
	var sharp := PackedFloat32Array()
	sharp.resize(n)
	var any_soft := false
	var any_hard := false
	for i in n:
		var m := g.mat[i]
		if m == 0:
			continue
		var c := Color.hex((g.col[i] << 8) | 0xff) if g.col[i] >= 0 else Color.BLACK
		var s := sharpness(model, m, c)
		sharp[i] = s
		if s >= 0.99:
			soft.mat[i] = 0
			any_hard = true
		else:
			hard.mat[i] = 15             # occludes the hard faces it touches, no faces of its own
			any_soft = true
	var out := [[], []]
	if any_hard:
		out[0] = VoxelMesher.build_arrays(hard, Vector3.ZERO, 0.0, 15)
	if any_soft:
		var sg := soft
		var ssharp := sharp
		if coarse_soft:
			sg = VoxelMesher.downsample(soft, 2)
			ssharp = PackedFloat32Array()
		var v := VoxelVolume.from_crusoe(sg, {})
		if ssharp.size() == sg.mat.size():
			v.sharp = ssharp
		else:
			v.sharp.resize(sg.mat.size())
			for i in sg.mat.size():
				if sg.mat[i] != 0:
					v.sharp[i] = sharpness(model, sg.mat[i], Color.hex((sg.col[i] << 8) | 0xff))
		out[1] = SelectiveMesher.build(v, 10, 0.6)
	return out


## The ArrayMesh from arrays(): surface 0 hard (voxel_model), 1 smoothed (voxel_smooth).
static func mesh_from(a: Array, variant := "") -> ArrayMesh:
	var m := ArrayMesh.new()
	if not (a[0] as Array).is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a[0])
		m.surface_set_material(m.get_surface_count() - 1, VoxelModel.material(variant))
	if not (a[1] as Array).is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a[1])
		m.surface_set_material(m.get_surface_count() - 1, VisualStyle.material(variant))
	return m


static func mesh(g: VoxelGrid, model: String, variant := "", coarse_soft := false) -> ArrayMesh:
	return mesh_from(arrays(g, model, coarse_soft), variant)


## Merges [mesh, transform] items into one mesh, one surface per material.
static func merge(items: Array) -> ArrayMesh:
	var tools := {}          ## material -> SurfaceTool
	var order := []
	for it in items:
		var m: Mesh = it[0]
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s)
			if not tools.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[mat] = st
				order.append(mat)
			(tools[mat] as SurfaceTool).append_from(m, s, it[1])
	var out := ArrayMesh.new()
	for mat in order:
		(tools[mat] as SurfaceTool).commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out
