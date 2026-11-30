class_name StationLighting
extends Node3D
## The Old Station's light (M002, relit in M003). Day: a low, overcast autumn
## sun. Night: the station is home: warm practical lights in the rooms that
## are lived in (ceiling tubes and bulbs, pendants over the tables, desk and
## wall lamps, the garage high-bays, the screens' glow, lamps over the doors),
## the unconverted rooms left dark. No global brightening: every room is lit
## by the fixture you can see in it.
##
## Each light is an OmniLight3D placed from its fixture (StationProps
## FIXTURES / fixture_lights()). Only a few cast shadows (QUALITY decides);
## the rest are cheap clustered lights with short ranges. Lights belong to
## their floor and hide with it in the cut views (no light through floors).

## kind -> [energy, range, colour, shadow-capable]
const KINDS := {
	"tube": [3.0, 9.0, Color(0.86, 0.94, 1.0), true],
	"bulb": [2.8, 7.5, Color(1.0, 0.76, 0.48), true],
	"pendant": [2.6, 7.0, Color(1.0, 0.74, 0.44), true],
	"table": [1.5, 6.0, Color(1.0, 0.76, 0.5), true],      ## over the region model: kinder to its plaster
	"highbay": [4.2, 12.0, Color(1.0, 0.84, 0.64), true],
	"desk": [1.7, 4.5, Color(1.0, 0.72, 0.44), false],
	"wall": [2.0, 5.5, Color(1.0, 0.72, 0.46), false],
	"picture": [1.6, 3.8, Color(1.0, 0.82, 0.6), false],
	"dim": [1.0, 5.0, Color(1.0, 0.6, 0.32), false],
	"screen": [0.9, 4.0, Color(0.45, 0.95, 0.6), false],
	"amber": [0.8, 3.6, Color(1.0, 0.62, 0.25), false],
	"door": [3.2, 9.5, Color(1.0, 0.74, 0.46), false],
	"street": [6.0, 18.0, Color(1.0, 0.66, 0.34), true],
	"police": [1.8, 7.0, Color(0.35, 0.55, 1.0), false],
	"red": [0.6, 3.0, Color(1.0, 0.2, 0.15), false],
}

## [id, kind, position (Vector3.INF: from its fixture), on at night, shadow, on by day]
const LIGHTS := [
	["bay1_a", "highbay", Vector3.INF, true, false, false], ["bay1_b", "highbay", Vector3.INF, false, false, false],
	["workshop", "tube", Vector3.INF, true, true, true], ["workbench", "tube", Vector3.INF, true, false, true],
	["bay2_b", "highbay", Vector3.INF, true, false, false], ["tower", "bulb", Vector3.INF, false, false, false],
	["lobby", "bulb", Vector3.INF, true, false, false], ["lobby_wall", "wall", Vector3.INF, true, false, false],
	["stair", "wall", Vector3.INF, true, false, true],
	["corridor_a", "tube", Vector3.INF, true, false, true], ["corridor_b", "tube", Vector3.INF, true, false, true],
	["corridor_c", "tube", Vector3.INF, true, false, true], ["office_ceiling", "tube", Vector3.INF, false, false, false],
	["office", "desk", Vector3.INF, true, false, false],
	["listening_ceiling", "dim", Vector3.INF, true, false, true],
	["listening_a", "screen", Vector3(29.6, 4.4, 15.1), true, true, true],
	["listening_b", "amber", Vector3(26.95, 4.2, 16.25), true, false, true],
	["listening_desk", "desk", Vector3.INF, true, false, true],
	["infirmary", "tube", Vector3.INF, true, false, false], ["armory", "tube", Vector3.INF, false, false, false],
	["cellar", "bulb", Vector3.INF, true, false, true], ["cells", "bulb", Vector3.INF, true, false, false],
	["cell3", "bulb", Vector3.INF, false, false, false],
	["dorm_ceiling", "bulb", Vector3.INF, false, false, false], ["dorm", "desk", Vector3.INF, true, false, false],
	["kitchen", "pendant", Vector3.INF, true, true, false], ["lounge", "bulb", Vector3.INF, true, false, false],
	["cmd_a", "table", Vector3.INF, true, true, true], ["cmd_b", "table", Vector3.INF, true, false, true],
	["board", "picture", Vector3.INF, true, false, true], ["cmd_wall", "wall", Vector3.INF, true, false, false],
	["ops_lamp", "desk", Vector3.INF, true, false, false],
	["lab", "tube", Vector3.INF, true, false, false], ["lab_b", "tube", Vector3.INF, false, false, false],
	["founders", "desk", Vector3.INF, true, false, false], ["founders_ceiling", "bulb", Vector3.INF, false, false, false],
	["showers", "tube", Vector3.INF, false, false, false], ["washroom", "bulb", Vector3.INF, false, false, false],
	["ucorr_a", "bulb", Vector3.INF, true, false, true], ["ucorr_b", "bulb", Vector3.INF, true, false, true],
	["ucorr_c", "bulb", Vector3.INF, false, false, false], ["landing", "bulb", Vector3.INF, true, false, true],
	["dorm2", "bulb", Vector3.INF, false, false, false],
	["boiler", "bulb", Vector3.INF, true, false, true], ["archive", "bulb", Vector3.INF, true, false, true],
	["archive_b", "bulb", Vector3.INF, false, false, false], ["shelter", "bulb", Vector3.INF, false, false, false],
	["basement_corr", "bulb", Vector3.INF, true, false, true], ["landing_b", "bulb", Vector3.INF, true, false, true],
	["door_bay1", "door", Vector3.INF, true, false, false], ["door_bay2", "door", Vector3.INF, true, false, false],
	["door_back", "door", Vector3.INF, true, false, false],
	["police_lamp", "police", Vector3.INF, true, false, false],
	["street_w", "street", Vector3.INF, true, true, false], ["street_e", "street", Vector3.INF, true, false, false],
	["mast", "red", Vector3.INF, true, false, true],
]

var environment: Environment
var sun: DirectionalLight3D
var lights := {}            ## id -> OmniLight3D
var kinds := {}
var level := {}             ## id -> "basement" | "ground" | "upper" | "outside"
var on := {}                ## id -> currently switched on
var night := true
var lamp_meshes := {}
var _hidden_levels := {}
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
	var from_fixtures := StationProps.fixture_lights()
	for l in LIGHTS:
		var id: String = l[0]
		var k: Array = KINDS[l[1]]
		var pos: Vector3 = l[2]
		if pos == Vector3.INF:
			pos = from_fixtures.get(id, Vector3(0, -100, 0))
		var o := OmniLight3D.new()
		o.name = "light_" + id
		o.position = pos
		o.light_color = k[2]
		o.light_energy = k[0]
		o.omni_range = k[1]
		o.omni_attenuation = 0.9
		o.light_size = 0.05
		o.shadow_enabled = bool(l[4]) and bool(k[3])
		o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		o.shadow_bias = 0.06
		o.shadow_normal_bias = 1.2
		o.light_specular = 0.25
		add_child(o)
		lights[id] = o
		kinds[id] = l[1]
		var lv := StationProps.level_of(pos.y)
		if pos.z > StationLayout.BLD.end.y or pos.z < StationLayout.BLD.position.y or lv == "roof":
			lv = "outside"
		level[id] = lv
	set_night(true)


func register_lamp(id: String, mesh: GeometryInstance3D) -> void:
	if not lamp_meshes.has(id):
		lamp_meshes[id] = []
	(lamp_meshes[id] as Array).append(mesh)


func is_on(id: String) -> bool:
	return bool(on.get(id, false))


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
		e.adjustment_saturation = 0.88
		e.adjustment_contrast = 1.06
		sun.light_color = Color(0.55, 0.65, 0.92)
		sun.light_energy = 0.32
		sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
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
		e.adjustment_saturation = 0.8
		e.adjustment_contrast = 1.04
		sun.light_color = Color(1.0, 0.9, 0.76)
		sun.light_energy = 1.7
		sun.rotation_degrees = Vector3(-34.0, 32.0, 0.0)
	for l in LIGHTS:
		var id: String = l[0]
		on[id] = bool(l[3]) if v else bool(l[5])
		_apply(id)


func _apply(id: String) -> void:
	var o: OmniLight3D = lights[id]
	o.visible = is_on(id) and not _hidden_levels.get(level[id], false)
	_apply_emit(id, (3.0 if kinds[id] in ["red"] else 2.2) if is_on(id) else 0.0)


func _apply_emit(id: String, e: float) -> void:
	for m: GeometryInstance3D in lamp_meshes.get(id, []):
		if is_instance_valid(m):
			m.set_instance_shader_parameter("emit", e)


## The cut views hide a floor: its lights go with it.
func set_level_visible(lvl: String, v: bool) -> void:
	_hidden_levels[lvl] = not v
	for id in lights:
		if level[id] == lvl:
			_apply(id)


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
		var e := 3.0
		if _stutter < 0.0:
			if _stutter < -0.5:
				_stutter = randf_range(5.0, 13.0)
			else:
				e = 3.0 * (0.15 if int(_t * 30.0) % 4 == 0 else 0.85)
		tube.light_energy = e
		_apply_emit("workshop", e * 0.75)
	var a: OmniLight3D = lights["listening_a"]
	if a.visible:
		a.light_energy = 0.9 * (0.85 + 0.15 * sin(_t * 9.0) * sin(_t * 3.1))
	var red: OmniLight3D = lights["mast"]
	var blink := fmod(_t, 2.0) < 1.0
	red.visible = blink and not _hidden_levels.get("outside", false)
	_apply_emit("mast", 3.0 if blink else 0.2)
