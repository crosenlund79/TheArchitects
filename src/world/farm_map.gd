class_name FarmMap
extends Node3D
## M001: the whole map as one node. build() makes the voxel structure
## (FarmBuilder -> WorldVoxels -> chunk meshes), ground, props, vegetation,
## vehicles and lights, and stamps everything that blocks movement / sight
## into `world`. Everything is built once at load; nothing runs per frame
## except cosmetic light flicker (FarmLighting).
##
## set_cutaway(true): roofs hidden (still casting shadows) and house walls
## cut at CUT_HEIGHT so the rooms can be read from above.

const CUT_HEIGHT := FarmLayout.FLOOR_Y + 1.15

var world: WorldVoxels
var lighting: FarmLighting
var props := {}
var vehicles := {}
var chunks := {}
var stats := {}
var cutaway := false
var _world_mat: ShaderMaterial
var _roof_mat: ShaderMaterial
var _glass_mat: ShaderMaterial


func build() -> void:
	var t0 := Time.get_ticks_msec()
	VisualStyle.reset()
	world = WorldVoxels.new(FarmLayout.SIZE)
	FarmBuilder.new(world).build()
	var t1 := Time.get_ticks_msec()
	add_child(Ground.build())
	var t2 := Time.get_ticks_msec()
	var prop_root := Node3D.new()
	prop_root.name = "Props"
	add_child(prop_root)
	props = Props.place_all(prop_root, world)
	vehicles = Vehicles.place(prop_root, world)
	_merge_props(prop_root)
	var t3 := Time.get_ticks_msec()
	var veg := Node3D.new()
	veg.name = "Vegetation"
	add_child(veg)
	var vs := Vegetation.plant(veg, world)
	var t4 := Time.get_ticks_msec()
	_world_mat = ShaderMaterial.new()
	_world_mat.shader = load("res://src/voxel/shaders/voxel_world.gdshader")
	_roof_mat = _world_mat.duplicate()
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = load("res://src/voxel/shaders/voxel_glass.gdshader")
	var h := FarmLayout.HOUSE.grow(0.25)
	for m in [_world_mat, _glass_mat]:
		m.set_shader_parameter("cut_box", Vector4(h.position.x, h.position.y, h.end.x, h.end.y))
	var vox := Node3D.new()
	vox.name = "Structure"
	add_child(vox)
	chunks = world.build_meshes(vox, _world_mat, _roof_mat, _glass_mat)
	var t5 := Time.get_ticks_msec()
	lighting = FarmLighting.new()
	lighting.name = "Lighting"
	add_child(lighting)
	for spec in [["floor_lamp", "living_lamp"], ["crt_tv", "tv"], ["ceiling_lamp", "kitchen"], ["table_lamp", "bedroom"],
			["ceiling_lamp_flat", "bath"], ["bare_bulb", "utility"], ["porch_lamp", "porch"], ["lamp_post", "yard"]]:
		for mi in props.get(spec[0], []):
			lighting.register_lamp(spec[1], mi)
	lighting.register_lamp("car_dome", vehicles["estate"])
	lighting.add_headlights(vehicles["pickup"])
	(vehicles["pickup"] as GeometryInstance3D).set_instance_shader_parameter("emit", 2.5)
	stats = {"structure_ms": t1 - t0, "ground_ms": t2 - t1, "props_ms": t3 - t2, "vegetation_ms": t4 - t3,
		"mesh_ms": t5 - t4, "structure_tris": chunks.get("tris", 0), "vegetation": vs,
		"chunks": (chunks["main"] as Array).size() + (chunks["roof"] as Array).size() + (chunks["glass"] as Array).size()}


## Lamps keep their own instances (their glow follows the switches).
const LAMPS := ["floor_lamp", "crt_tv", "ceiling_lamp", "table_lamp", "ceiling_lamp_flat", "bare_bulb", "porch_lamp", "lamp_post", "laundry"]


## Visual pass (performance): every other static prop is merged into one
## mesh per style and shadow setting (~70 instances -> 4 draws per pass);
## the original look and the experimental one are toggled as a pair.
func _merge_props(root: Node3D) -> void:
	var groups := {true: [], false: []}
	for name in props:
		for mi: MeshInstance3D in props[name]:
			if name in LAMPS:
				VisualStyle.swap(mi, Props.model(name), Props.model_e(name))
				continue
			var shadows := mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(groups[shadows] as Array).append([name, mi.transform])
			mi.queue_free()
	for shadows in groups:
		var items: Array = groups[shadows]
		if items.is_empty():
			continue
		var merged := []
		for style in 2:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for it in items:
				var m: ArrayMesh = Props.model(it[0]) if style == 0 else Props.model_e(it[0])
				if m.get_surface_count() > 0:
					st.append_from(m, 0, it[1])
			var mesh := st.commit()
			if mesh.get_surface_count() > 0:
				mesh.surface_set_material(0, VoxelModel.material("") if style == 0 else VisualStyle.material(""))
			var mi := MeshInstance3D.new()
			mi.name = "props_%s_%s" % ["shadow" if shadows else "flat", "original" if style == 0 else "experimental"]
			mi.mesh = mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
			merged.append(mi)
		VisualStyle.pair(merged[0], merged[1])
	for name in props.keys():
		if name not in LAMPS:
			props.erase(name)


func set_cutaway(v: bool) -> void:
	if v == cutaway:
		return
	cutaway = v
	var y := CUT_HEIGHT if v else 100.0
	_world_mat.set_shader_parameter("cut_y", y)
	_glass_mat.set_shader_parameter("cut_y", y)
	for mi: MeshInstance3D in chunks.get("roof", []):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if v else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
