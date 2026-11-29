extends SceneTree
## Dev tool: times each map build step headlessly.
##   godot --headless --path . --script tools/bench_build.gd

func _initialize() -> void:
	var t := Time.get_ticks_msec()
	var w := WorldVoxels.new(FarmLayout.SIZE)
	print("alloc ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	FarmBuilder.new(w).build()
	print("structure ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	Ground.paint()
	print("ground ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	var root := Node3D.new()
	get_root().add_child(root)
	Props.place_all(root, w)
	print("props ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	Vehicles.place(root, w)
	print("vehicles ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	for n in ["spruce_a", "birch_a", "oak_a", "bush_a", "dead_a", "grass_a"]:
		Vegetation.model(n)
		print("  veg ", n, " ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	var vs := Vegetation.plant(root, w)
	print("vegetation ", Time.get_ticks_msec() - t, " ", vs); t = Time.get_ticks_msec()
	var m := ShaderMaterial.new()
	var r := w.build_meshes(root, m, m, m)
	print("meshes ", Time.get_ticks_msec() - t, " tris ", r["tris"]); t = Time.get_ticks_msec()
	var g := TacticalGrid.new(w, Vector2i(44, 44))
	print("grid ", Time.get_ticks_msec() - t); t = Time.get_ticks_msec()
	quit()
