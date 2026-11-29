class_name Soundscape
extends Node3D
## M001: the night's sound. Every sound is loaded through AssetResolver
## (so a file in custom/audio/<logical>.ogg|.wav replaces it after a
## restart). Layers (after SirensWentQuiet's ambience design):
##  - beds: the forest at night and a low wind, looping, on the Ambient bus;
##  - distant life: owls, a far-off dog, wild animals, odd noises, at random
##    points beyond the tree line every half minute or so;
##  - the house: creaks inside every now and then; the fridge and the kitchen
##    bulb hum, the TV hisses (3D loops that follow their switches);
##  - events: footsteps, doors, switches, guns, the creature.
## No music; a single sting and a low drone when the creature is first seen.
## Runs on its own timers (cosmetic: never advances tactical time).

const VARIANTS := {
	"ambient/owl": 3, "ambient/wildlife": 2, "ambient/dog": 2, "ambient/creak": 4, "ambient/disturbance": 2,
	"door/open": 2, "door/close": 2, "step/wood": 4, "step/outdoor": 4, "step/creature": 4,
	"creature/vocal": 4, "creature/knock": 2,
}

var _beds := []
var _loops := {}                 ## id -> AudioStreamPlayer3D
var _timers := {}                ## kind -> seconds until next
var _pool: Array[AudioStreamPlayer3D] = []
var _pool_i := 0
var _tension: AudioStreamPlayer
var _tension_t := 0.0
var _rng := RandomNumberGenerator.new()
var _last := {}                  ## base logical -> last variant index
var center := Vector3(22, 0, 22)


func _ready() -> void:
	_rng.randomize()
	_bed("ambient/forest_bed", -9.0)
	_bed("ambient/wind", -17.0)
	for i in 16:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"SFX"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.max_distance = 80.0
		add_child(p)
		_pool.append(p)
	_tension = AudioStreamPlayer.new()
	_tension.bus = &"Music"
	_tension.stream = _looping(AssetResolver.get_audio("ambient/tension"))
	_tension.volume_db = -80.0
	add_child(_tension)
	_timers = {"owl": _rng.randf_range(6, 18), "dog": _rng.randf_range(20, 45), "wildlife": _rng.randf_range(40, 80),
		"disturbance": _rng.randf_range(30, 70), "creak": _rng.randf_range(10, 25)}


static func _looping(s: AudioStream) -> AudioStream:
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)
	return s


func _bed(logical: String, db: float) -> void:
	var s := AssetResolver.get_audio(logical)
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = _looping(s)
	p.volume_db = db
	p.bus = &"Ambient"
	add_child(p)
	p.play()
	_beds.append(p)


## A looping 3D source (hum, TV static) that can be switched on and off.
func add_loop(id: String, logical: String, pos: Vector3, db: float, unit_size := 2.0) -> void:
	var s := AssetResolver.get_audio(logical)
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _looping(s)
	p.position = pos
	p.volume_db = db
	p.unit_size = unit_size
	p.max_distance = 18.0
	p.bus = &"Ambient"
	add_child(p)
	_loops[id] = p


func set_loop(id: String, on: bool) -> void:
	var p: AudioStreamPlayer3D = _loops.get(id)
	if p == null:
		return
	if on and not p.playing:
		p.play(_rng.randf() * maxf(p.stream.get_length() - 0.1, 0.0))
	elif not on:
		p.stop()


## Resolves "base" to a random variant "base_N" (never the same twice).
func _pick(logical: String) -> String:
	if not VARIANTS.has(logical):
		return logical
	var n: int = VARIANTS[logical]
	var i := _rng.randi_range(1, n)
	if n > 1 and i == int(_last.get(logical, -1)):
		i = i % n + 1
	_last[logical] = i
	return "%s_%d" % [logical, i]


## One-shot at a world position.
func play_at(logical: String, pos: Vector3, db := 0.0, pitch := 1.0, unit_size := 6.0) -> void:
	var s := AssetResolver.get_audio(_pick(logical))
	if s == null:
		return
	var p := _pool[_pool_i]
	_pool_i = (_pool_i + 1) % _pool.size()
	p.stop()
	p.stream = s
	p.position = pos
	p.volume_db = db
	p.pitch_scale = pitch * _rng.randf_range(0.96, 1.04)
	p.unit_size = unit_size
	p.play()


func footstep(pos: Vector3, creature := false) -> void:
	if creature:
		play_at("step/creature", pos, -6.0, 0.75, 3.0)
		return
	var inside := FarmLayout.in_house(pos.x, pos.z) or pos.y > 0.25
	play_at("step/wood" if inside else "step/outdoor", pos, -4.0 if inside else -8.0, 1.0, 3.5)


## The creature's first sighting: a sting, then a low drone that fades away.
func reveal() -> void:
	var s := AssetResolver.get_audio("stinger/reveal")
	if s != null:
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = &"Music"
		p.volume_db = -6.0
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)
	_tension_t = 45.0
	if not _tension.playing:
		_tension.play()


func _process(delta: float) -> void:
	for k in _timers.keys():
		_timers[k] = float(_timers[k]) - delta
		if float(_timers[k]) > 0.0:
			continue
		match k:
			"owl":
				_timers[k] = _rng.randf_range(25, 60)
				play_at("ambient/owl", _far_point(30.0, 42.0), -8.0, _rng.randf_range(0.9, 1.05), 16.0)
			"dog":
				_timers[k] = _rng.randf_range(45, 110)
				play_at("ambient/dog", _far_point(45.0, 60.0), -12.0, _rng.randf_range(1.05, 1.2), 18.0)
			"wildlife":
				_timers[k] = _rng.randf_range(70, 160)
				play_at("ambient/wildlife", _far_point(45.0, 60.0), -14.0, 1.0, 18.0)
			"disturbance":
				_timers[k] = _rng.randf_range(60, 140)
				play_at("ambient/disturbance", _far_point(28.0, 40.0), -16.0, _rng.randf_range(0.8, 1.0), 12.0)
			"creak":
				_timers[k] = _rng.randf_range(20, 55)
				var h := FarmLayout.HOUSE
				var p := Vector3(_rng.randf_range(h.position.x, h.end.x), 1.5, _rng.randf_range(h.position.y, h.end.y))
				play_at("ambient/creak", p, -10.0, _rng.randf_range(0.9, 1.05), 4.0)
	# the drone after the reveal: in, hold, out
	if _tension_t > 0.0:
		_tension_t -= delta
		var k := clampf(minf((45.0 - _tension_t) / 4.0, _tension_t / 15.0), 0.0, 1.0)
		_tension.volume_db = linear_to_db(maxf(k * 0.35, 0.0001))
		if _tension_t <= 0.0:
			_tension.stop()


func _far_point(rmin: float, rmax: float) -> Vector3:
	var a := _rng.randf() * TAU
	var r := _rng.randf_range(rmin, rmax)
	return center + Vector3(cos(a) * r, 2.0, sin(a) * r)
