extends SceneTree
## Dev tool: renders the four hunters (and the creature, once it exists) to
## a PNG for a visual check. Run (needs a display; software Vulkan works):
##   godot --path . --script tools/shot_characters.gd -- out.png

var _frames := 0
var _out := "user://characters.png"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	var root3d := Node3D.new()
	get_root().add_child(root3d)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.055, 0.06)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.52, 0.55)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root3d.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	root3d.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(10, 10)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.2, 0.21, 0.19)
	floor_mi.material_override = fm
	root3d.add_child(floor_mi)
	var t0 := Time.get_ticks_msec()
	for i in HunterLooks.count():
		var rig := HunterRig.new(HunterLooks.look(i))
		rig.position = Vector3(-1.8 + i * 1.2, 0, 0)
		rig.rotation.y = -0.35 + 0.2 * i
		root3d.add_child(rig)
		rig.aiming = i % 2 == 1
	if ClassDB.class_exists("Node") and ResourceLoader.exists("res://src/units/creature_rig.gd"):
		var cr: Node3D = load("res://src/units/creature_rig.gd").new()
		cr.position = Vector3(3.2, 0, 0.3)
		cr.rotation.y = PI + 0.6
		root3d.add_child(cr)
	print("built in %d ms" % (Time.get_ticks_msec() - t0))
	var cam := Camera3D.new()
	cam.fov = 32
	root3d.add_child(cam)
	cam.look_at_from_position(Vector3(0.6, 1.6, -6.2), Vector3(0.6, 0.95, 0), Vector3.UP)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 30:
		var img := get_root().get_texture().get_image()
		img.save_png(_out)
		print("saved ", _out)
		return true
	return false
