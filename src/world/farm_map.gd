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


func set_cutaway(v: bool) -> void:
	if v == cutaway:
		return
	cutaway = v
	var y := CUT_HEIGHT if v else 100.0
	_world_mat.set_shader_parameter("cut_y", y)
	_glass_mat.set_shader_parameter("cut_y", y)
	for mi: MeshInstance3D in chunks.get("roof", []):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if v else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
