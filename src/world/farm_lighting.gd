class_name FarmLighting
extends Node3D
## M001: the night. Environment and moon after SirensWentQuiet's night
## palette (filmic tonemap, SSAO, dark blue fog, soft glow), pushed darker:
## the yard reads only as moonlit silhouettes, interiors are lit only by
## their practical lamps. Practical lights (FarmLayout.LIGHTS) are OmniLights
## (the yard lamp and porch light, the floor lamp, the kitchen bulb ...);
## shadows only where they matter (QUALITY decides how many). Lamp meshes'
## emissive voxels follow their light. A TV flickers and the kitchen bulb
## stutters now and then: cosmetic only, the gameplay light level of a
## source never changes while it is on.
##
## Gameplay reads sources() (positions, ranges, on/off) to compute light
## levels (Illumination). set_on(id, bool) is the switch.

signal light_changed(id: String, on: bool)

## kind -> [energy, range, colour, shadow-capable]
const KINDS := {
	"floor_lamp": [2.4, 6.5, Color(1.0, 0.7, 0.42), true],
	"table_lamp": [1.5, 4.8, Color(1.0, 0.68, 0.4), true],
	"ceiling": [2.2, 6.5, Color(1.0, 0.84, 0.62), true],
	"bare_bulb": [2.0, 6.0, Color(1.0, 0.8, 0.55), true],
	"porch": [1.8, 6.5, Color(1.0, 0.76, 0.48), true],
	"tv": [0.9, 4.2, Color(0.6, 0.72, 0.98), false],
	"yard": [3.0, 12.0, Color(1.0, 0.7, 0.4), true],
	"dome": [0.45, 2.2, Color(1.0, 0.85, 0.6), false],
}

var environment: Environment
var moon: DirectionalLight3D
var lights := {}            ## id -> OmniLight3D
var on := {}                ## id -> bool
var kinds := {}             ## id -> kind
var lamp_meshes := {}       ## id -> Array[GeometryInstance3D] (emissive voxels)
var headlights: Array[SpotLight3D] = []
var _flicker := {}          ## id -> phase
var _t := 0.0
var _stutter := 0.0
var shadow_budget := 6      ## practical lights allowed to cast shadows
## Visual pass (performance): lamps, headlights and flashlights take shadows
## only from render layer 1; the trees' shadow proxies sit on layer 2 and
## shadow only the moon (they were most of each lamp's shadow pass).
const SHADOW_CASTERS := 1
const TREE_SHADOW_LAYER := 2


func _ready() -> void:
	_environment()
	_moon()
	for l in FarmLayout.LIGHTS:
		_practical(l)
	# M003: the map may be built off the tree (on a worker); lamps registered
	# then get their glow now
	for id in lamp_meshes:
		_apply_emit(id)


func _environment() -> void:
	var we := WorldEnvironment.new()
	environment = Environment.new()
	var e := environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.008, 0.01, 0.016)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.32, 0.38, 0.55)
	e.ambient_light_energy = 0.13
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.25
	e.tonemap_white = 6.0
	e.ssao_enabled = true
	e.ssao_radius = 0.8
	e.ssao_intensity = 1.8
	e.ssao_power = 1.4
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_light_color = Color(0.03, 0.04, 0.065)
	e.fog_density = 0.012
	e.fog_sky_affect = 1.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 0.82
	e.adjustment_contrast = 1.06
	we.environment = e
	add_child(we)


func _moon() -> void:
	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Color(0.55, 0.65, 0.92)
	moon.light_energy = 0.55
	moon.rotation_degrees = Vector3(-38.0, 152.0, 0.0)
	moon.shadow_enabled = true
	moon.shadow_blur = 1.5
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 55.0
	moon.shadow_bias = 0.05
	moon.shadow_normal_bias = 1.4
	add_child(moon)


func _practical(l: Array) -> void:
	var id: String = l[0]
	var kind: String = l[1]
	var k: Array = KINDS[kind]
	var o := OmniLight3D.new()
	o.name = "light_" + id
	o.position = l[2]
	o.light_color = k[2]
	o.light_energy = k[0]
	o.omni_range = k[1]
	o.omni_attenuation = 1.4
	o.light_size = 0.05
	o.shadow_enabled = bool(l[4]) and bool(k[3])
	o.shadow_caster_mask = SHADOW_CASTERS
	o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	o.shadow_bias = 0.06
	o.shadow_normal_bias = 1.2
	o.light_specular = 0.3
	add_child(o)
	lights[id] = o
	kinds[id] = kind
	on[id] = bool(l[3])
	o.visible = on[id]
	if kind == "tv" or kind == "ceiling" and id == "kitchen":
		_flicker[id] = randf() * 10.0


## The truck's headlights (made by the game once the vehicle is placed).
func add_headlights(truck: Node3D) -> void:
	for s in [-1, 1]:
		var sl := SpotLight3D.new()
		sl.light_color = Color(1.0, 0.92, 0.78)
		sl.light_energy = 4.0
		sl.spot_range = 20.0
		sl.spot_angle = 28.0
		sl.spot_attenuation = 1.1
		sl.shadow_enabled = s > 0
		sl.shadow_caster_mask = SHADOW_CASTERS
		sl.shadow_bias = 0.05
		truck.add_child(sl)
		sl.position = Vector3(s * 0.75, 0.8, -2.75)
		sl.rotation = Vector3(-0.06, 0.0, 0.0)
		headlights.append(sl)


func register_lamp(id: String, mesh: GeometryInstance3D) -> void:
	if not lamp_meshes.has(id):
		lamp_meshes[id] = []
	(lamp_meshes[id] as Array).append(mesh)
	_apply_emit(id)


func is_on(id: String) -> bool:
	return bool(on.get(id, false))


func set_on(id: String, v: bool) -> void:
	if not lights.has(id) or bool(on[id]) == v:
		return
	on[id] = v
	(lights[id] as OmniLight3D).visible = v
	_apply_emit(id)
	light_changed.emit(id, v)


func toggle(id: String) -> void:
	set_on(id, not is_on(id))


func _apply_emit(id: String) -> void:
	var e := 0.0
	if is_on(id):
		e = 2.2 if kinds[id] != "tv" else 1.4
	for m: GeometryInstance3D in lamp_meshes.get(id, []):
		m.set_instance_shader_parameter("emit", e)


## Gameplay light sources: [{pos, range, strength, dir (Vector3.ZERO = omni), cos_half}]
func sources() -> Array:
	var out := []
	for id in lights:
		if not is_on(id):
			continue
		var o: OmniLight3D = lights[id]
		var k: Array = KINDS[kinds[id]]
		out.append({"id": id, "pos": o.global_position, "range": float(k[1]), "strength": float(k[0]), "dir": Vector3.ZERO, "cos_half": -1.0})
	for sl in headlights:
		if sl.visible and sl.is_inside_tree():
			out.append({"id": "headlight", "pos": sl.global_position, "range": sl.spot_range, "strength": 3.0,
				"dir": -sl.global_transform.basis.z, "cos_half": cos(deg_to_rad(sl.spot_angle))})
	return out


## Quality: how many practicals may cast shadows (the rest stay lit, unshadowed).
func apply_quality(practical_shadows: bool, ssao: bool, glow: bool) -> void:
	for l in FarmLayout.LIGHTS:
		var id: String = l[0]
		var k: Array = KINDS[kinds[id]]
		(lights[id] as OmniLight3D).shadow_enabled = practical_shadows and bool(l[4]) and bool(k[3])
	for i in headlights.size():
		headlights[i].shadow_enabled = practical_shadows and i == 1
	environment.ssao_enabled = ssao
	environment.glow_enabled = glow


func _process(delta: float) -> void:
	_t += delta
	# TV: restless blue-white flicker
	if _flicker.has("tv") and is_on("tv"):
		var tv: OmniLight3D = lights["tv"]
		var f := 0.75 + 0.25 * sin(_t * 13.0) * sin(_t * 7.3 + 1.0) + 0.15 * sin(_t * 31.0)
		tv.light_energy = 0.9 * f
		for m: GeometryInstance3D in lamp_meshes.get("tv", []):
			m.set_instance_shader_parameter("emit", 1.4 * f)
	# kitchen bulb: steady, but every few seconds a stutter
	if _flicker.has("kitchen") and is_on("kitchen"):
		var kl: OmniLight3D = lights["kitchen"]
		_stutter -= delta
		var e := 2.2
		if _stutter < 0.0:
			if _stutter < -0.35:
				_stutter = randf_range(4.0, 11.0)
			else:
				e = 2.2 * (0.25 if int(_t * 24.0) % 3 == 0 else 0.9)
		kl.light_energy = e
		for m: GeometryInstance3D in lamp_meshes.get("kitchen", []):
			m.set_instance_shader_parameter("emit", e)
