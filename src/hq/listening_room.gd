class_name ListeningRoom
extends Node3D
## M002: the Listening Room's living equipment, laid over the static props
## (StationProps places the consoles, racks, receivers, scopes and CRTs):
## animated CRT and oscilloscope faces (crt_screen.gdshader: a waterfall
## with a keyed carrier, a scrolling log, scope traces, a sweep, spectrum
## bars), blinking indicator lamps on the consoles and racks (one
## MultiMesh, led.gdshader) and the tape recorder's turning reels. The lab's
## old EEG cart gets a screen too. Purely cosmetic; nothing listens.

const G0 := 3.0
const U0 := 7.2
const GREEN := Color(0.35, 1.0, 0.5)
const AMBER := Color(1.0, 0.62, 0.22)
const CYAN := Color(0.45, 0.9, 1.0)

## [mode, centre, size, facing (+1 +Z, 2 -X), tint, seed]
const SCREENS := [
	[1, Vector3(28.2, G0 + 1.6, 14.518), Vector2(0.32, 0.26), 1, GREEN, 0.1],
	[0, Vector3(28.81, G0 + 1.56, 14.556), Vector2(0.19, 0.17), 1, GREEN, 0.4],
	[2, Vector3(29.35, G0 + 1.6, 14.518), Vector2(0.32, 0.26), 1, AMBER, 0.7],
	[0, Vector3(31.21, G0 + 1.56, 14.556), Vector2(0.19, 0.17), 1, CYAN, 1.3],
	[4, Vector3(31.72, G0 + 1.6, 14.518), Vector2(0.32, 0.26), 1, GREEN, 1.9],
	[3, Vector3(36.95 - 0.168, U0 + 1.1, 20.6), Vector2(0.32, 0.26), 2, GREEN, 2.5],
]

var night := true
var _reels: Array[Node3D] = []
var _t := 0.0


func _ready() -> void:
	var shader := load("res://src/hq/crt_screen.gdshader") as Shader
	for s in SCREENS:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = s[2]
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("mode", s[0])
		m.set_shader_parameter("tint", s[4])
		m.set_shader_parameter("seed", s[5])
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = s[1]
		if int(s[3]) == 2:
			mi.rotation.y = -PI * 0.5
		add_child(mi)
	_leds()
	_reel_pair(Vector3(30.6, G0 + 1.67, 14.268))


func _leds() -> void:
	var specs := []      ## [position, colour, phase, rate, duty, steady]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1958
	for cx: float in [29.0, 31.4]:
		for i in 16:
			var x := cx + 1.05 - i * 0.14 - 0.07
			var col: Color = [Color(1.0, 0.25, 0.15), Color(0.3, 1.0, 0.35), Color(1.0, 0.7, 0.2)][i % 3]
			specs.append([Vector3(x, G0 + 1.0, 14.345), col, rng.randf(), rng.randf_range(0.2, 1.6), rng.randf_range(0.2, 0.8), 1.0 if rng.randf() < 0.3 else 0.0])
			if i % 2 == 0:
				specs.append([Vector3(x, G0 + 0.84, 14.37), Color(0.3, 1.0, 0.35), rng.randf(), rng.randf_range(0.5, 3.0), 0.5, 0.0])
	for rz: float in [15.6, 16.25, 16.9]:
		for i in 6:
			var col: Color = [Color(1.0, 0.25, 0.15), Color(0.3, 1.0, 0.35), Color(1.0, 0.7, 0.2)][(i + int(rz * 3.0)) % 3]
			specs.append([Vector3(26.68, G0 + 0.35 + i * 0.27, rz + 0.17), col, rng.randf(), rng.randf_range(0.1, 2.0), 0.6, 1.0 if i % 3 == 0 else 0.0])
	# the tape recorder's REC lamp, the frequency counter's gate lamp
	specs.append([Vector3(30.82, G0 + 1.48, 14.2 + 0.36), Color(1.0, 0.15, 0.1), 0.0, 0.5, 0.5, 0.0])
	specs.append([Vector3(29.78, G0 + 0.83, 14.72 + 0.16), Color(0.3, 1.0, 0.35), 0.3, 1.0, 0.1, 0.0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var box := BoxMesh.new()
	box.size = Vector3(0.022, 0.022, 0.012)
	mm.mesh = box
	mm.instance_count = specs.size()
	for i in specs.size():
		var s: Array = specs[i]
		var basis := Basis() if (s[0] as Vector3).x > 26.8 else Basis(Vector3.UP, PI * 0.5)
		mm.set_instance_transform(i, Transform3D(basis, s[0]))
		mm.set_instance_color(i, s[1])
		mm.set_instance_custom_data(i, Color(s[2], s[3], s[4], s[5]))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Lamps"
	mmi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://src/hq/led.gdshader")
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _reel_pair(at: Vector3) -> void:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.55, 0.56, 0.56)
	metal.metallic = 0.6
	metal.roughness = 0.35
	var tape := StandardMaterial3D.new()
	tape.albedo_color = Color(0.16, 0.11, 0.08)
	tape.roughness = 0.6
	for s in [-1.0, 1.0]:
		var hub := Node3D.new()
		hub.position = at + Vector3(s * 0.12, 0.0, 0.0)
		add_child(hub)
		var disc := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.1
		cyl.bottom_radius = 0.1
		cyl.height = 0.01
		cyl.radial_segments = 20
		disc.mesh = cyl
		disc.material_override = metal
		disc.rotation.x = PI * 0.5
		hub.add_child(disc)
		var pack := MeshInstance3D.new()
		var c2 := CylinderMesh.new()
		c2.top_radius = 0.07 if s < 0.0 else 0.045
		c2.bottom_radius = c2.top_radius
		c2.height = 0.012
		c2.radial_segments = 16
		pack.mesh = c2
		pack.material_override = tape
		pack.rotation.x = PI * 0.5
		pack.position.z = 0.004
		hub.add_child(pack)
		for k in 3:
			var spoke := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.012, 0.085, 0.006)
			spoke.mesh = b
			spoke.material_override = metal
			spoke.position = Vector3(0, 0, 0.012)
			spoke.rotation.z = k * TAU / 3.0
			hub.add_child(spoke)
		_reels.append(hub)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	# the reels turn while the carrier is keyed (the recorder is voice-activated)
	var rolling := 1.0 if fmod(_t, 23.0) < 11.0 else 0.15
	for i in _reels.size():
		_reels[i].rotation.z -= delta * rolling * (1.6 if i == 0 else 2.3)
