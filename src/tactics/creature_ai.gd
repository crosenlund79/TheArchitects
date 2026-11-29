class_name CreatureAI
extends RefCounted
## M001: the creature's turn. Deliberately simple (provisional):
##  - Unaware: it prowls the dark. It may put out a lamp in the room it is
##    in (a quiet disturbance the hunters notice: the light goes out), knock
##    on something, or slink a few cells to an unlit spot.
##  - It becomes aware when it sees a hunter (a lit hunter or one with a
##    flashlight on from far; any hunter close by in the dark), hears a shot,
##    or is hurt.
##  - Aware: it closes in on the nearest hunter, preferring dark cells, and
##    attacks when adjacent (an attack ends its turn).

var g: TacticalGame
var rng := RandomNumberGenerator.new()


func _init(game: TacticalGame) -> void:
	g = game
	rng.randomize()


func _notices() -> bool:
	var c := g.creature
	var src := g.light_sources()
	for h in g.hunters:
		if not h.alive:
			continue
		var d := Vector2(h.position.x - c.position.x, h.position.z - c.position.z).length()
		var conspicuous := h.flashlight or g.perception.is_lit(h.chest(), src)
		var rng_max := Perception.SIGHT_RANGE if conspicuous else Perception.DARK_SIGHT
		if d <= rng_max and g.perception.can_see_body(c.global_position + Vector3(0, 1.0, 0), h.global_position, rng_max):
			return true
	return false


func take_turn() -> void:
	var c := g.creature
	c.ap = c.max_ap
	if not c.aware and _notices():
		c.aware = true
		g.sound.play_at("creature/vocal", c.chest(), -2.0, 0.68, 9.0)
	if not c.aware:
		await _prowl()
		if _notices():
			c.aware = true
		return
	while c.ap > 0 and c.alive:
		var target := _nearest_hunter()
		if target == null:
			return
		if _adjacent(c.cell, target.cell):
			await _attack(target)
			return
		var moved := await _approach(target)
		c.ap -= 1
		if not moved:
			return


func _nearest_hunter() -> Hunter:
	var c := g.creature
	var res := g.grid.reachable(c.cell, 60.0, g._occupied(c))
	var best: Hunter = null
	var best_d := INF
	for h in g.hunters:
		if not h.alive:
			continue
		# path distance to any free cell next to the hunter
		var d := INF
		for dv in TacticalGrid.DIRS:
			var n: Vector2i = h.cell + dv
			if (res["cost"] as Dictionary).has(n):
				d = minf(d, float(res["cost"][n]))
		if d == INF:
			d = 100.0 + Vector2(h.cell).distance_to(Vector2(c.cell))
		if d < best_d:
			best_d = d
			best = h
	return best


func _adjacent(a: Vector2i, b: Vector2i) -> bool:
	return maxi(absi(a.x - b.x), absi(a.y - b.y)) == 1 and (g.grid.can_step(a, b) or g.grid.can_step(b, a))


func _approach(target: Hunter) -> bool:
	var c := g.creature
	var blocked := g._occupied(c)
	var reach := g.grid.reachable(c.cell, c.move_per_ap, blocked)
	var b2 := blocked.duplicate()
	b2.erase(target.cell)
	var field := g.grid.reachable(target.cell, 80.0, b2)
	var fc: Dictionary = field["cost"]
	var src := g.light_sources()
	var cands := []
	for cell: Vector2i in reach["cost"]:
		if fc.has(cell):
			cands.append([float(fc[cell]), cell])
	if cands.is_empty():
		return false
	cands.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var best: Vector2i = cands[0][1]
	var best_s := INF
	for i in mini(cands.size(), 14):
		var cell: Vector2i = cands[i][1]
		var s: float = cands[i][0]
		if s > 1.6 and g.perception.is_lit(g.grid.center(cell) + Vector3(0, 0.9, 0), src):
			s += 1.5                                   # it prefers to stay in the dark
		if s < best_s:
			best_s = s
			best = cell
	if best == c.cell:
		return false
	var path := TacticalGrid.path_to(reach, best)
	c.walk(path, g._before_step)
	await c.move_finished
	return true


func _attack(h: Hunter) -> void:
	var c := g.creature
	c.face(h.position)
	c.visible = true
	if not c.revealed:
		c.revealed = true
		g.sound.reveal()
	g.camera.focus_on(h.position)
	await g.get_tree().create_timer(0.35).timeout
	c.creature_rig.lunge = 1.0
	g.sound.play_at("creature/attack", c.chest(), 0.0, 0.8, 8.0)
	await g.get_tree().create_timer(0.3).timeout
	var dmg := rng.randi_range(Creature.ATTACK_DMG.x, Creature.ATTACK_DMG.y)
	h.take_damage(dmg)
	g._float_text("-%d" % dmg, h.chest() + Vector3(0, 0.6, 0), UiStyle.DANGER)
	if h.alive:
		g.sound.play_at("hunter/hurt", h.chest(), 0.0, 1.0, 8.0)
		g.hud.message("%s is hurt: %d damage." % [h.display_name, dmg], UiStyle.DANGER, 3.5)
	else:
		g.sound.play_at("hunter/death", h.chest(), 0.0, 1.0, 8.0)
		g.hud.message("%s is down." % h.display_name, UiStyle.DANGER, 4.0)
	c.ap = 0
	await g.get_tree().create_timer(0.8).timeout
	g._update_visibility()
	g._refresh()
	g._check_over()


func _prowl() -> void:
	var c := g.creature
	# a light in its room may go out
	var room := FarmLayout.room_at(c.position.x, c.position.z)
	if room != "":
		for l in FarmLayout.LIGHTS:
			var lp: Vector3 = l[2]
			if FarmLayout.room_at(lp.x, lp.z) == room and g.map.lighting.is_on(l[0]) and rng.randf() < 0.6:
				g.map.lighting.set_on(l[0], false)
				g.sound.play_at("switch/toggle", l[5], -4.0, 0.9, 4.0)
				await g.get_tree().create_timer(0.6).timeout
				break
	if rng.randf() < 0.45:
		g.sound.play_at("creature/knock", c.chest(), -6.0, rng.randf_range(0.85, 1.0), 5.0)
		await g.get_tree().create_timer(0.5).timeout
	if rng.randf() < 0.55:
		return
	# slink to a dark cell nearby (staying in or close to the house)
	var reach := g.grid.reachable(c.cell, 5.0, g._occupied(c))
	var src := g.light_sources()
	var opts := []
	for cell: Vector2i in reach["cost"]:
		var p := g.grid.center(cell)
		if not FarmLayout.HOUSE.grow(4.0).has_point(Vector2(p.x, p.z)):
			continue
		if g.perception.is_lit(p + Vector3(0, 0.9, 0), src):
			continue
		opts.append(cell)
	if opts.is_empty():
		return
	var dest: Vector2i = opts[rng.randi() % opts.size()]
	c.walk(TacticalGrid.path_to(reach, dest), g._before_step)
	await c.move_finished
