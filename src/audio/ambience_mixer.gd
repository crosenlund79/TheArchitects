class_name AmbienceMixer
extends Node3D
## M002: a small ambience player for the visual prototypes (after M001's
## Soundscape): looping beds (2D), looping 3D sources at fixed points, and
## occasional one-shots at random intervals, either at a fixed point or at a
## random spot around the listener. Every sound goes through AssetResolver,
## so custom/audio/<logical>.ogg|.wav replaces it after a restart. Beds and
## events are tagged "day", "night" or "" (always) and follow set_night().
## Cosmetic only.

var night := true
var _beds := []            ## [player, tag, db]
var _loops := []           ## [player, tag, db]
var _events := []          ## {logical, variants, every: Vector2, tag, at: Vector3 or INF, spread, db, unit, t}
var _pool: Array[AudioStreamPlayer3D] = []
var _pool_i := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for i in 10:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"Ambient"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.max_distance = 4000.0
		add_child(p)
		_pool.append(p)


func bed(logical: String, db: float, tag := "") -> void:
	var s := AssetResolver.get_audio(logical)
	if s == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = Soundscape._looping(s)
	p.bus = &"Ambient"
	p.volume_db = db
	add_child(p)
	_beds.append([p, tag, db])
	_apply(p, tag)


func loop_at(logical: String, pos: Vector3, db: float, unit := 3.0, tag := "", max_dist := 40.0) -> void:
	var s := AssetResolver.get_audio(logical)
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = Soundscape._looping(s)
	p.position = pos
	p.volume_db = db
	p.unit_size = unit
	p.max_distance = max_dist
	p.bus = &"Ambient"
	add_child(p)
	_loops.append([p, tag, db])
	_apply(p, tag)


func event(logical: String, variants: int, every: Vector2, db: float, tag := "", at := Vector3.INF, spread := 0.0, unit := 8.0) -> void:
	_events.append({"logical": logical, "variants": variants, "every": every, "tag": tag, "at": at, "spread": spread,
		"db": db, "unit": unit, "t": _rng.randf_range(every.x * 0.3, every.y)})


func set_night(v: bool) -> void:
	night = v
	for b in _beds + _loops:
		_apply(b[0], b[1])


func _active(tag: String) -> bool:
	return tag == "" or (tag == "night") == night


func _apply(p: Node, tag: String) -> void:
	var on := _active(tag)
	if p is AudioStreamPlayer:
		var a := p as AudioStreamPlayer
		if on and not a.playing:
			a.play(_rng.randf() * maxf(a.stream.get_length() - 0.1, 0.0))
		elif not on:
			a.stop()
	elif p is AudioStreamPlayer3D:
		var a3 := p as AudioStreamPlayer3D
		if on and not a3.playing:
			a3.play(_rng.randf() * maxf(a3.stream.get_length() - 0.1, 0.0))
		elif not on:
			a3.stop()


func _listener() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam is TacticalCamera:
		return (cam as TacticalCamera).focus
	return cam.global_position if cam != null else Vector3.ZERO


func _process(delta: float) -> void:
	for e in _events:
		e["t"] = float(e["t"]) - delta
		if float(e["t"]) > 0.0:
			continue
		var ev: Vector2 = e["every"]
		e["t"] = _rng.randf_range(ev.x, ev.y)
		if not _active(str(e["tag"])):
			continue
		var name := str(e["logical"])
		if int(e["variants"]) > 1:
			name += "_%d" % _rng.randi_range(1, int(e["variants"]))
		var s := AssetResolver.get_audio(name)
		if s == null:
			continue
		var pos: Vector3 = e["at"]
		if pos == Vector3.INF:
			var a := _rng.randf() * TAU
			var r := float(e["spread"]) * _rng.randf_range(0.4, 1.0)
			pos = _listener() + Vector3(cos(a) * r, 4.0, sin(a) * r)
		var p := _pool[_pool_i]
		_pool_i = (_pool_i + 1) % _pool.size()
		p.stream = s
		p.position = pos
		p.volume_db = float(e["db"])
		p.unit_size = float(e["unit"])
		p.pitch_scale = _rng.randf_range(0.94, 1.06)
		p.play()
