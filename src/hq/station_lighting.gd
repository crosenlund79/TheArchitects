class_name StationLighting
extends Node3D
## M002: daylight and night for The Old Station. Day: a low, overcast
## autumn sun, a muted sky. Night: the town's sodium glow in the fog, a cold
## moon, and the station's own practical lights: some rooms lit, some left
## dark (the unconverted dormitory, the bricked-up room, the cells), the
## Listening Room glowing with its screens, a blue police lamp at the door.
## Practicals are OmniLights; only a few cast shadows (QUALITY). Cosmetic
## flicker only (a failing tube in the workshop, the screens).

## kind -> [energy, range, colour, shadow-capable]
const KINDS := {
	"tube": [1.6, 8.0, Color(0.86, 0.94, 1.0), true],
	"bulb": [1.5, 6.0, Color(1.0, 0.78, 0.5), true],
	"desk": [1.1, 4.0, Color(1.0, 0.72, 0.44), false],
	"screen": [0.7, 3.6, Color(0.45, 0.95, 0.6), false],
	"amber": [0.6, 3.2, Color(1.0, 0.62, 0.25), false],
	"street": [6.0, 18.0, Color(1.0, 0.66, 0.34), true],
	"police": [1.4, 6.0, Color(0.35, 0.55, 1.0), false],
	"red": [0.6, 3.0, Color(1.0, 0.2, 0.15), false],
}

## [id, kind, position, on at night, shadow]
const LIGHTS := [
	["workshop", "tube", Vector3(11.8, 6.65, 12.0), true, true],
	["bay1", "bulb", Vector3(5.5, 6.12, 14.0), false, false],
	["lobby", "bulb", Vector3(17.0, 6.12, 18.0), true, false],
	["corridor", "tube", Vector3(25.0, 6.65, 13.0), true, false],
	["office", "desk", Vector3(20.5, 4.15, 19.7), true, false],
	["listening_a", "screen", Vector3(29.6, 4.4, 15.1), true, true],
	["listening_b", "amber", Vector3(26.95, 4.2, 16.25), true, false],
	["listening_desk", "desk", Vector3(32.1, 4.15, 19.6), true, false],
	["infirmary", "tube", Vector3(35.4, 6.65, 18.0), false, false],
	["armory", "tube", Vector3(22.4, 6.65, 7.5), false, false],
	["cells", "bulb", Vector3(31.0, 6.12, 10.4), true, false],
	["kitchen", "bulb", Vector3(8.5, 9.45, 17.5), true, true],
	["dorm", "desk", Vector3(5.0, 8.0, 9.9), true, false],
	["ops", "bulb", Vector3(24.5, 9.45, 17.8), true, true],
	["ops_lamp", "desk", Vector3(28.0, 8.3, 20.7), true, false],
	["lab", "tube", Vector3(34.0, 9.95, 17.8), true, false],
	["founders", "desk", Vector3(21.2, 8.32, 6.95), true, false],
	["boiler", "bulb", Vector3(22.6, 1.95, 7.6), true, false],
	["archive", "bulb", Vector3(33.0, 1.95, 8.6), false, false],
	["shelter", "bulb", Vector3(23.6, 1.95, 18.0), false, false],
	["police_lamp", "police", Vector3(18.45, 5.95, 22.55), true, false],
	["street_w", "street", Vector3(-1.0, 9.8, 27.1), true, true],
	["street_e", "street", Vector3(30.0, 9.8, 27.1), true, false],
	["mast", "red", Vector3(4.0, 25.1, 5.0), true, false],
]

var environment: Environment
var sun: DirectionalLight3D
var lights := {}
var kinds := {}
var night := true
var lamp_meshes := {}
var _t := 0.0
var _stutter := 2.0
var _sky: ProceduralSkyMaterial


func _ready() -> void:
	var we := WorldEnvironment.new()
	environment = Environment.new()
	we.environment = environment
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 80.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	for l in LIGHTS:
		var k: Array = KINDS[l[1]]
		var o := OmniLight3D.new()
		o.name = "light_" + str(l[0])
		o.position = l[2]
		o.light_color = k[2]
		o.light_energy = k[0]
		o.omni_range = k[1]
		o.omni_attenuation = 1.3
		o.light_size = 0.05
		o.shadow_enabled = bool(l[4]) and bool(k[3])
		o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		o.shadow_bias = 0.06
		o.shadow_normal_bias = 1.2
		o.light_specular = 0.25
		add_child(o)
		lights[l[0]] = o
		kinds[l[0]] = l[1]
	set_night(true)


func register_lamp(id: String, mesh: GeometryInstance3D) -> void:
	if not lamp_meshes.has(id):
		lamp_meshes[id] = []
	(lamp_meshes[id] as Array).append(mesh)


func is_on(id: String) -> bool:
	var o: OmniLight3D = lights.get(id)
	return o != null and o.visible


func set_night(v: bool) -> void:
	night = v
	var e := environment
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	e.ssao_radius = 0.9
	e.ssao_intensity = 1.6
	e.ssao_power = 1.3
	e.glow_enabled = true
	e.glow_hdr_threshold = 1.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.adjustment_enabled = true
	if v:
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.012, 0.014, 0.022)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.34, 0.38, 0.52)
		e.ambient_light_energy = 0.16
		e.tonemap_exposure = 1.25
		e.tonemap_white = 6.0
		e.glow_intensity = 0.8
		e.glow_bloom = 0.04
		e.fog_light_color = Color(0.05, 0.05, 0.07)
		e.fog_density = 0.008
		e.adjustment_saturation = 0.85
		e.adjustment_contrast = 1.06
		sun.light_color = Color(0.55, 0.65, 0.92)
		sun.light_energy = 0.32
		sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
		RenderingServer.global_shader_parameter_set("indoor_ambient", 0.22)
	else:
		_sky = ProceduralSkyMaterial.new()
		_sky.sky_top_color = Color(0.36, 0.42, 0.5)
		_sky.sky_horizon_color = Color(0.66, 0.67, 0.66)
		_sky.ground_horizon_color = Color(0.5, 0.5, 0.48)
		_sky.ground_bottom_color = Color(0.22, 0.22, 0.2)
		_sky.sun_angle_max = 20.0
		var sky := Sky.new()
		sky.sky_material = _sky
		e.background_mode = Environment.BG_SKY
		e.sky = sky
		e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		e.ambient_light_energy = 0.75
		e.tonemap_exposure = 1.05
		e.tonemap_white = 6.0
		e.glow_intensity = 0.35
		e.glow_bloom = 0.0
		e.fog_light_color = Color(0.6, 0.62, 0.63)
		e.fog_density = 0.0035
		e.adjustment_saturation = 0.78
		e.adjustment_contrast = 1.04
		sun.light_color = Color(1.0, 0.9, 0.76)
		sun.light_energy = 1.7
		sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
		RenderingServer.global_shader_parameter_set("indoor_ambient", 0.42)
	for l in LIGHTS:
		var on: bool = bool(l[3]) if v else (l[1] in ["screen", "amber", "red"])
		(lights[l[0]] as OmniLight3D).visible = on
		_apply_emit(l[0], 2.2 if on else 0.0)


func _apply_emit(id: String, e: float) -> void:
	for m: GeometryInstance3D in lamp_meshes.get(id, []):
		if is_instance_valid(m):
			m.set_instance_shader_parameter("emit", e)


func apply_quality(practical_shadows: bool, ssao: bool, glow: bool) -> void:
	for l in LIGHTS:
		var k: Array = KINDS[l[1]]
		(lights[l[0]] as OmniLight3D).shadow_enabled = practical_shadows and bool(l[4]) and bool(k[3])
	environment.ssao_enabled = ssao
	environment.glow_enabled = glow


func _process(delta: float) -> void:
	_t += delta
	# the workshop tube: steady, then a buzzing stutter every few seconds
	var tube: OmniLight3D = lights["workshop"]
	if tube.visible:
		_stutter -= delta
		var e := 1.6
		if _stutter < 0.0:
			if _stutter < -0.5:
				_stutter = randf_range(5.0, 13.0)
			else:
				e = 1.6 * (0.15 if int(_t * 30.0) % 4 == 0 else 0.85)
		tube.light_energy = e
		_apply_emit("workshop", e * 1.4)
	# the screens breathe a little
	var a: OmniLight3D = lights["listening_a"]
	if a.visible:
		a.light_energy = 0.7 * (0.85 + 0.15 * sin(_t * 9.0) * sin(_t * 3.1))
	var red: OmniLight3D = lights["mast"]
	red.visible = fmod(_t, 2.0) < 1.0
	_apply_emit("mast", 3.0 if red.visible else 0.2)
