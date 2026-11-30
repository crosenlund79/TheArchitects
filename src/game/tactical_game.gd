class_name TacticalGame
extends Node3D
## M001 - The First Encounter: the mission scene. Builds the farm, the
## grid and the units, then runs pure turns: the hunters' turn (2 actions
## each: move, move further, or shoot, which ends the hunter's turn), then
## the creature's turn. Exploration and combat use the same rules; ambience
## and cosmetic animation run on while the player thinks, but nothing
## tactical happens until an order is given or the turn ends.
## Rules are provisional (see docs/M001_REPORT.md).

enum Phase { LOADING, PLAYER, BUSY, ENEMY, OVER }

const MAP_CELLS := Vector2i(44, 44)
const REACH_INTERACT := 1.65

var phase := Phase.LOADING
var map: FarmMap
var grid: TacticalGrid
var perception: Perception
var camera: TacticalCamera
var overlay: TacticalOverlay
var hud: Hud
var sound: Soundscape
var ai: CreatureAI
var hunters: Array[Hunter] = []
var creature: Creature
var doors: Array[Door] = []
var switches := []                 ## [{id, pos}]
var selected := 0
var round_no := 0
var cut_mode := "auto"             ## auto | on | off
var rng := RandomNumberGenerator.new()

var _reach := {}
var _hover_cell := Vector2i(-1, -1)
var _hover := {}                   ## what the cursor points at: {"kind": ...}
var _mouse := Vector2.ZERO


func _ready() -> void:
	rng.randomize()
	# M003: the LoadingScreen covers the build; the farm and the hunters'
	# figures are built on worker threads while it animates
	LoadingScreen.open(get_tree(), "THE FARMHOUSE")
	hud = Hud.new()
	add_child(hud)
	hud.set_loading(false)
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	LoadingScreen.status("Establishing contact ...", 0.1)
	map = FarmMap.new()
	map.name = "Farm"
	await Bg.run(get_tree(), func() -> void:
		map.build()
		for i in HunterLooks.count():
			var look := HunterLooks.look(i)
			HumanoidSculpt.meshes(look, HumanoidRig.material_for(look))
			VisualStyle.hunter_parts(look, VoxelRig.look_material(true)))
	LoadingScreen.status("Signal detected ...", 0.85)
	await get_tree().process_frame
	_build()
	print("M003 mission load: %d ms" % (Time.get_ticks_msec() - t0))
	LoadingScreen.close()
	hud.set_mode_text("H  controls      V  visuals: %s" % ("object-smoothed" if VisualStyle.experimental else "raw voxels"))
	_start_player_turn()
	hud.banner("The First Encounter", UiStyle.ACCENT, 4.0)
	hud.message("The farmhouse. The lights are on. Nobody has answered the phone since dusk.", UiStyle.TEXT, 7.0)


func _build() -> void:
	GameSettings.apply()
	# SWQ's character shader: the cool readability rim at full night strength
	for m in [VoxelRig.shared_material(), VoxelRig.look_material(true), VoxelRig.look_material(false)]:
		m.set_shader_parameter("night", 0.45)
	if map == null:
		map = FarmMap.new()
		map.name = "Farm"
		map.build()
	add_child(map)
	grid = TacticalGrid.new(map.world, MAP_CELLS)
	perception = Perception.new(map.world, grid)
	for spec in FarmLayout.DOORS:
		if not bool(spec[4]):
			continue
		var d := Door.new()
		map.add_child(d)
		d.setup(spec, map.world)
		d.toggled.connect(_on_door_toggled)
		doors.append(d)
	for l in FarmLayout.LIGHTS:
		if str(l[0]) != "car_dome":
			switches.append({"id": l[0], "pos": l[5]})
	map.lighting.light_changed.connect(_on_light_changed)
	for i in HunterLooks.count():
		var h := Hunter.new()
		h.setup(i, grid)
		add_child(h)
		h.place_at(FarmLayout.HUNTER_SPAWNS[i])
		h.rotation.y = -PI * 0.25 + 0.15 * (i - 1.5)
		h._yaw_goal = h.rotation.y
		h.stepped.connect(_on_stepped)
		hunters.append(h)
		_smooth_hunter(h, i)
	creature = Creature.new()
	creature.setup(grid)
	# visual pass: the creature's organic, heavily smoothed parts, built alongside
	CreatureRig.alt_builder = func(_name: String, g: VoxelGrid) -> Mesh:
		return VisualStyle.smooth_mesh(g, {1: 0.05, 4: 0.1}, VisualStyle.material("creature"), 12, 0.65)
	add_child(creature)
	CreatureRig.alt_builder = Callable()
	for mi in creature.creature_rig._parts:
		if CreatureRig.alt_of.has(mi.mesh):
			VisualStyle.swap(mi, mi.mesh, CreatureRig.alt_of[mi.mesh])
	creature.place_at(FarmLayout.CREATURE_SPAWN)
	creature.rotation.y = PI
	creature._yaw_goal = PI
	creature.visible = false
	creature.stepped.connect(_on_stepped)
	ai = CreatureAI.new(self)
	camera = TacticalCamera.new()
	add_child(camera)
	camera.focus_on(hunters[0].position, true)
	overlay = TacticalOverlay.new()
	add_child(overlay)
	sound = Soundscape.new()
	add_child(sound)
	sound.add_loop("fridge", "ambient/hum", Vector3(27.5, 1.2, 20.5), -16.0, 1.5)
	sound.add_loop("freezer", "ambient/hum", Vector3(27.3, 0.9, 19.5), -20.0, 1.0)
	sound.set_loop("freezer", true)
	sound.add_loop("kitchen", "ambient/hum", Vector3(25.5, 2.7, 22.5), -20.0, 1.2)
	sound.add_loop("tv", "ambient/tv_static", Vector3(20.6, 1.2, 20.5), -12.0, 2.0)
	sound.set_loop("fridge", true)
	sound.set_loop("kitchen", map.lighting.is_on("kitchen"))
	sound.set_loop("tv", map.lighting.is_on("tv"))
	_apply_quality()
	hud.end_turn_pressed.connect(_end_player_turn)
	hud.flashlight_pressed.connect(_toggle_flashlight)
	hud.hunter_clicked.connect(_select)
	hud.restart_pressed.connect(func() -> void: GameFlow.go(get_tree(), GameFlow.MISSION, "THE FARMHOUSE", "Establishing contact ..."))
	hud.menu_pressed.connect(func() -> void: GameFlow.main_menu(get_tree()))
	hud.home_pressed.connect(func() -> void: GameFlow.return_home(get_tree()))
	print("M001 build: ", map.stats)


## Visual pass: a hunter's selectively smoothed part meshes (swapped by V).
func _smooth_hunter(h: Hunter, i: int) -> void:
	var look := HunterLooks.look(i)
	var base := HumanoidSculpt.meshes(look, HumanoidRig.material_for(look))
	var smooth := VisualStyle.hunter_parts(look, VoxelRig.look_material(true))
	for mi in h.hunter_rig.parts:
		for part in base:
			if base[part] == mi.mesh:
				VisualStyle.swap(mi, mi.mesh, smooth[part])
				# shadows from a 2x coarser proxy (both looks): ~4x fewer
				# triangles in every flashlight / lamp / moon shadow pass
				var proxy := MeshInstance3D.new()
				proxy.name = "ShadowProxy"
				proxy.mesh = smooth["shadow:" + str(part)]
				proxy.transform = mi.transform
				proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				mi.get_parent().add_child(proxy)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				break


func _apply_quality() -> void:
	var q := GameSettings.quality()
	var vp := get_viewport()
	vp.scaling_3d_scale = float(q["scale"])
	vp.msaa_3d = q["msaa"]
	map.lighting.apply_quality(bool(q["practical_shadows"]), bool(q["ssao"]), bool(q["glow"]))
	for n in map.get_node("Vegetation").get_children():
		if str(n.name).begins_with("veg_grass"):
			(n as Node3D).visible = bool(q["grass"])


# --- turns -------------------------------------------------------------------------------------

func _start_player_turn() -> void:
	round_no += 1
	for h in hunters:
		if h.alive:
			h.ap = h.max_ap
	phase = Phase.PLAYER
	if round_no > 1:
		hud.banner("Round %d  -  Hunters" % round_no, UiStyle.TEXT, 2.0)
		sound.play_at("ui/turn", camera.focus, -10.0, 1.0, 50.0)
	if not hunters[selected].alive or hunters[selected].ap == 0:
		_select_next()
	else:
		_select(selected)
	_update_visibility()
	_refresh()


func _end_player_turn() -> void:
	if phase != Phase.PLAYER:
		return
	phase = Phase.ENEMY
	overlay.clear_range()
	overlay.hide_ring()
	overlay.hide_target()
	hud.tooltip("", Vector2.ZERO)
	for h in hunters:
		h.hunter_rig.aiming = false
	hud.banner("...", UiStyle.DIM, 1.5)
	_refresh()
	await get_tree().create_timer(0.8).timeout
	if creature.alive:
		await ai.take_turn()
	if phase == Phase.OVER:
		return
	_start_player_turn()


func _check_auto_end() -> void:
	if phase != Phase.PLAYER:
		return
	for h in hunters:
		if h.alive and h.ap > 0:
			return
	await get_tree().create_timer(0.7).timeout
	_end_player_turn()


func _check_over() -> bool:
	if not creature.alive:
		phase = Phase.OVER
		overlay.clear_range()
		overlay.hide_ring()
		overlay.hide_target()
		hud.show_end(true, "Round %d. Whatever it was lies still on the floor. Nobody will believe the report." % round_no)
		return true
	var any := false
	for h in hunters:
		any = any or h.alive
	if not any:
		phase = Phase.OVER
		overlay.clear_range()
		overlay.hide_ring()
		hud.show_end(false, "Round %d. The farmhouse is quiet again. The porch light is still on." % round_no)
		return true
	return false


# --- selection and reach ---------------------------------------------------------------------

func _select(i: int) -> void:
	if i < 0 or i >= hunters.size() or not hunters[i].alive:
		return
	selected = i
	camera.focus_on(hunters[i].position)
	_recompute_reach()
	_refresh()


func _select_next() -> void:
	for k in hunters.size():
		var i := (selected + 1 + k) % hunters.size()
		if hunters[i].alive and hunters[i].ap > 0:
			_select(i)
			return
	for k in hunters.size():
		if hunters[k].alive:
			selected = k
			_recompute_reach()
			_refresh()
			return


func _occupied(except: Unit) -> Dictionary:
	var out := {}
	for h in hunters:
		if h != except and h.alive:
			out[h.cell] = true
	if creature != except and creature.alive:
		out[creature.cell] = true
	return out


func _recompute_reach() -> void:
	var h := hunters[selected]
	if phase != Phase.PLAYER or not h.alive or h.ap <= 0:
		_reach = {}
		overlay.clear_range()
	else:
		_reach = grid.reachable(h.cell, h.ap * h.move_per_ap, _occupied(h))
		overlay.show_range(_reach["cost"], h.move_per_ap if h.ap == 2 else 0.0, grid)
	if h.alive:
		overlay.show_ring(h.position, 0.45, TacticalOverlay.C_SELECT if h.ap > 0 else Color(0.5, 0.5, 0.5, 0.6))


func _refresh() -> void:
	hud.update_hunters(hunters, selected, phase == Phase.PLAYER)


# --- input ------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if phase == Phase.LOADING:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).physical_keycode
		match kc:
			KEY_ESCAPE:
				hud.toggle_pause()
				camera.enabled = not hud.is_paused()
			KEY_F3:
				hud.toggle_fps()
			KEY_H:
				hud.toggle_help()
			KEY_C:
				cut_mode = {"auto": "on", "on": "off", "off": "auto"}[cut_mode]
				hud.message("House cutaway: %s" % cut_mode, UiStyle.DIM, 2.0)
			KEY_V:
				VisualStyle.set_experimental(not VisualStyle.experimental)
				hud.message("Visuals: %s" % ("experimental (smoothed)" if VisualStyle.experimental else "original M001"), UiStyle.ACCENT, 2.5)
				hud.set_mode_text("H  controls      V  visuals: %s" % ("object-smoothed" if VisualStyle.experimental else "raw voxels"))
		if hud.is_paused() or phase != Phase.PLAYER:
			return
		match kc:
			KEY_ENTER, KEY_KP_ENTER:
				_end_player_turn()
			KEY_F:
				_toggle_flashlight()
			KEY_TAB:
				_select_next()
			KEY_1, KEY_2, KEY_3, KEY_4:
				_select(kc - KEY_1)
	elif event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		_update_hover()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and phase == Phase.PLAYER and not hud.is_paused():
			_mouse = mb.position
			_update_hover()
			_click(mb.shift_pressed)


func _screen_dist(p: Vector3) -> float:
	if camera.is_position_behind(p):
		return INF
	return camera.unproject_position(p).distance_to(_mouse)


func _update_hover() -> void:
	if phase != Phase.PLAYER or hud.is_paused():
		return
	var h := hunters[selected]
	_hover = {}
	overlay.hide_target()
	# 1. the creature (only if the squad sees it right now)
	if creature.alive and creature.seen_now and _screen_dist(creature.chest()) < 50.0:
		var info := shot_info(h)
		_hover = {"kind": "shoot", "info": info}
		if info["ok"]:
			overlay.show_target(creature.position, Color(1.0, 0.35, 0.3, 0.85))
			var extra := ""
			if info["cover"]:
				extra += "  -  in cover"
			if not info["lit"]:
				extra += "  -  barely visible"
			hud.tooltip("Shoot (%s): %d%%%s\nEnds %s's turn" % [h.weapon_info()["name"], info["chance"], extra, h.display_name], _mouse, UiStyle.DANGER)
		else:
			hud.tooltip(str(info["why"]), _mouse, UiStyle.DIM)
		overlay.clear_path()
		return
	# 2. a door or a light switch
	var best := 32.0
	var hit := {}
	for d in doors:
		var sd := _screen_dist(d.interact_point())
		if sd < best:
			best = sd
			hit = {"kind": "door", "door": d, "pos": d.interact_point()}
	for s in switches:
		var sd := _screen_dist(s["pos"])
		if sd < best:
			best = sd
			hit = {"kind": "switch", "id": s["id"], "pos": s["pos"]}
	if not hit.is_empty():
		_hover = hit
		var near := _can_reach_point(h, hit["pos"])
		var what := ""
		if hit["kind"] == "door":
			what = "Close door" if (hit["door"] as Door).is_open else "Open door"
		else:
			what = ("Switch off: " if map.lighting.is_on(hit["id"]) else "Switch on: ") + str(hit["id"]).replace("_", " ")
		hud.tooltip(what + ("   (free)" if near else "\nStand next to it first"), _mouse, UiStyle.TEXT if near else UiStyle.DIM)
		overlay.clear_path()
		return
	# 3. a floor cell
	var fp := camera.floor_point(_mouse, grid)
	if fp == Vector3.INF:
		hud.tooltip("", _mouse)
		return
	var c := TacticalGrid.cell_of(fp)
	_hover_cell = c
	var costs: Dictionary = _reach.get("cost", {})
	if costs.has(c) and c != h.cell and h.ap > 0:
		var cost: float = costs[c]
		var need := 1 if cost <= h.move_per_ap + 1e-4 else 2
		_hover = {"kind": "move", "cell": c, "need": need}
		var path := TacticalGrid.path_to(_reach, c)
		var pts := [h.position]
		for pc in path:
			pts.append(grid.center(pc))
		overlay.show_path(pts, TacticalOverlay.C_PATH if need == 1 else Color(1.0, 0.75, 0.4, 0.85))
		hud.tooltip("Move: %d action%s" % [need, "" if need == 1 else "s (dash)"], _mouse, UiStyle.COLD if need == 1 else UiStyle.ACCENT)
	else:
		overlay.clear_path()
		hud.tooltip("", _mouse)


func _can_reach_point(h: Hunter, p: Vector3) -> bool:
	var d := Vector2(h.position.x - p.x, h.position.z - p.z).length()
	return d <= REACH_INTERACT and absf(h.position.y - (p.y - 1.0)) < 1.2


func _click(shift: bool) -> void:
	var h := hunters[selected]
	# select another hunter by clicking it
	for i in hunters.size():
		if hunters[i].alive and _screen_dist(hunters[i].chest()) < 34.0 and i != selected:
			_select(i)
			return
	if shift:
		var fp := camera.floor_point(_mouse, grid)
		if fp != Vector3.INF and h.alive:
			h.face(fp)
			await get_tree().create_timer(0.3).timeout
			_update_visibility()
		return
	match _hover.get("kind", ""):
		"shoot":
			if _hover["info"]["ok"]:
				_shoot(h)
		"door":
			if _can_reach_point(h, _hover["pos"]):
				var d: Door = _hover["door"]
				d.set_open(not d.is_open)
				h.face(_hover["pos"])
				_update_visibility()
			else:
				hud.message("%s is too far away." % h.display_name, UiStyle.DIM, 2.0)
		"switch":
			if _can_reach_point(h, _hover["pos"]):
				map.lighting.toggle(_hover["id"])
				sound.play_at("switch/toggle", _hover["pos"], -6.0, 1.0, 3.0)
				h.face(_hover["pos"])
			else:
				hud.message("%s is too far away." % h.display_name, UiStyle.DIM, 2.0)
		"move":
			_move(h, _hover["cell"], _hover["need"])


func _toggle_flashlight() -> void:
	if phase != Phase.PLAYER:
		return
	var h := hunters[selected]
	if not h.alive:
		return
	h.set_flashlight(not h.flashlight)
	sound.play_at("switch/toggle", h.position + Vector3(0, 1.2, 0), -12.0, 1.6, 2.0)
	_update_visibility()
	_refresh()


# --- actions ------------------------------------------------------------------------------------

func _move(h: Hunter, target: Vector2i, need: int) -> void:
	var path := TacticalGrid.path_to(_reach, target)
	if path.is_empty():
		return
	h.ap -= need
	phase = Phase.BUSY
	overlay.clear_range()
	overlay.clear_path()
	overlay.hide_ring()
	hud.tooltip("", _mouse)
	_refresh()
	h.walk(path, _before_step)
	await h.move_finished
	if _check_over():
		return
	phase = Phase.PLAYER
	_recompute_reach()
	_update_hover()
	_refresh()
	if h.ap == 0:
		_select_next()
	_check_auto_end()


## Opens a closed door a unit is about to walk through.
func _before_step(_u: Unit, from: Vector2i, to: Vector2i) -> void:
	for d in doors:
		if not d.is_open and d.connects(from, to):
			d.set_open(true)


func _on_door_toggled(d: Door, open: bool) -> void:
	sound.play_at("door/open" if open else "door/close", d.interact_point(), -2.0, 1.0, 5.0)


func _on_light_changed(id: String, on: bool) -> void:
	if id == "kitchen" or id == "tv":
		sound.set_loop(id, on)
	_update_visibility()


func _on_stepped(u: Unit, _from: Vector2i, _to: Vector2i) -> void:
	if u == creature:
		if creature.visible:
			sound.footstep(u.grid.center(u.cell), true)
		elif rng.randf() < 0.35:
			sound.footstep(u.grid.center(u.cell), true)          # heard, not seen
	else:
		sound.footstep(u.grid.center(u.cell))
	var was := creature.seen_now
	_update_visibility()
	if u is Hunter and creature.seen_now and not was:
		u.stop()                                                 # something is there: stop


## What a shot from `h` at the creature would be.
func shot_info(h: Hunter) -> Dictionary:
	if h.ap <= 0:
		return {"ok": false, "why": "%s has no actions left" % h.display_name}
	if not perception.can_see_body(h.eye(), creature.global_position, Perception.SIGHT_RANGE):
		return {"ok": false, "why": "%s has no line of sight" % h.display_name}
	var dist := Vector2(h.position.x - creature.position.x, h.position.z - creature.position.z).length()
	var lit := perception.is_lit(creature.chest(), light_sources())
	var cover := perception.target_in_cover(h.eye(), creature.global_position)
	return {"ok": true, "chance": CombatRules.hit_chance(h.weapon_info(), dist, cover, lit), "cover": cover, "lit": lit, "dist": dist}


func _shoot(h: Hunter) -> void:
	var info := shot_info(h)
	if not info["ok"]:
		return
	phase = Phase.BUSY
	overlay.clear_range()
	overlay.hide_target()
	hud.tooltip("", _mouse)
	h.face(creature.position)
	h.hunter_rig.aiming = true
	await get_tree().create_timer(0.6).timeout
	var hit := rng.randi_range(1, 100) <= int(info["chance"])
	var muzzle := h.hunter_rig.muzzle_global()
	_muzzle_flash(muzzle)
	h.hunter_rig.recoil_t = 1.0
	sound.play_at("weapon/" + h.weapon, muzzle, 2.0, 1.0, 25.0)
	creature.aware = true
	h.ap = 0
	await get_tree().create_timer(0.12).timeout
	if hit:
		var dmg := CombatRules.damage(h.weapon_info(), float(info["dist"]), rng)
		creature.take_damage(dmg)
		sound.play_at("impact/flesh", creature.chest(), -2.0)
		sound.play_at("creature/death" if not creature.alive else "creature/hurt", creature.chest(), 0.0, 0.7, 8.0)
		_float_text("-%d" % dmg, creature.chest() + Vector3(0, 0.5, 0), UiStyle.DANGER)
		hud.message("%s hits (%d%%): %d damage." % [h.display_name, info["chance"], dmg], UiStyle.TEXT, 3.0)
	else:
		var miss := creature.chest() + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.6, 0.4), rng.randf_range(-0.8, 0.8))
		sound.play_at("impact/wood" if FarmLayout.in_house(miss.x, miss.z) else "impact/ground", miss, -4.0)
		_float_text("miss", creature.chest() + Vector3(0, 0.5, 0), UiStyle.DIM)
		hud.message("%s misses (%d%%)." % [h.display_name, info["chance"]], UiStyle.DIM, 3.0)
	await get_tree().create_timer(0.7).timeout
	h.hunter_rig.aiming = false
	if _check_over():
		return
	phase = Phase.PLAYER
	_recompute_reach()
	_refresh()
	_select_next()
	_check_auto_end()


func _muzzle_flash(p: Vector3) -> void:
	var o := OmniLight3D.new()
	o.light_color = Color(1.0, 0.8, 0.5)
	o.light_energy = 6.0
	o.omni_range = 6.0
	o.shadow_enabled = false
	add_child(o)
	o.global_position = p
	var tw := create_tween()
	tw.tween_property(o, "light_energy", 0.0, 0.09)
	tw.tween_callback(o.queue_free)


func _float_text(t: String, p: Vector3, col: Color) -> void:
	var l := Label3D.new()
	l.text = t
	l.modulate = col
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.outline_size = 12
	l.font_size = 64
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	add_child(l)
	l.global_position = p
	var tw := create_tween()
	tw.tween_property(l, "global_position", p + Vector3(0, 0.8, 0), 1.4)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.4).set_delay(0.4)
	tw.tween_callback(l.queue_free)


# --- perception --------------------------------------------------------------------------------

func light_sources() -> Array:
	var s := map.lighting.sources()
	for h in hunters:
		var ls := h.light_source()
		if not ls.is_empty():
			s.append(ls)
	return s


## Who sees the creature right now (event-driven: steps, switches, turns).
func _update_visibility() -> void:
	if creature == null or not creature.alive:
		return
	var src := light_sources()
	var lit := perception.is_lit(creature.chest(), src)
	var seen := false
	for h in hunters:
		if not h.alive:
			continue
		var d := Vector2(h.position.x - creature.position.x, h.position.z - creature.position.z).length()
		if not (lit or d <= Perception.CLOSE_RANGE):
			continue
		if perception.can_see_body(h.eye(), creature.global_position, Perception.SIGHT_RANGE):
			seen = true
			break
	creature.seen_now = seen
	creature.visible = seen or not creature.alive
	if seen:
		creature.last_known = creature.cell
		if not creature.revealed:
			creature.revealed = true
			sound.reveal()
			sound.play_at("creature/vocal", creature.chest(), 0.0, 0.7, 10.0)
			hud.banner("Something is in here with us.", UiStyle.DANGER, 4.0)


func _process(_delta: float) -> void:
	if phase == Phase.LOADING or map == null:
		return
	# house cutaway: automatic when the selected hunter is inside, or the
	# camera looks closely at the house
	var on := cut_mode == "on"
	if cut_mode == "auto":
		var h := hunters[selected]
		var hr := FarmLayout.HOUSE.grow(1.0)
		on = (h.alive and FarmLayout.in_house(h.position.x, h.position.z)) \
			or (hr.has_point(Vector2(camera.focus.x, camera.focus.z)) and camera.distance < 26.0)
	map.set_cutaway(on)
	if phase == Phase.PLAYER and hunters[selected].alive and not hunters[selected].is_moving():
		overlay.show_ring(hunters[selected].position, 0.45, TacticalOverlay.C_SELECT if hunters[selected].ap > 0 else Color(0.5, 0.5, 0.5, 0.6))
