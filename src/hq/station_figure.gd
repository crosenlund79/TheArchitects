class_name StationFigure
extends HumanoidRig
## M002: one of the organisation's people at the station (the M001 hunters,
## off duty and unarmed). SirensWentQuiet's HumanoidRig with its idle
## animation (breathing, glances, weight shifts) plus a held pose laid over
## it: "stand", "sit" (at a table), "sit_console" (leaning to the receivers,
## headphones on) or "lean" (both hands on a table). Cosmetic only.

var pose := "stand"
var _t2 := 0.0


func _init(l: Dictionary = {}) -> void:
	super(l)
	ready_look_only = true


func _ready() -> void:
	super()
	for mi in parts:
		mi.material_override = VoxelRig.look_material(true)
	if pose == "sit_console":
		var k := PropKit.new()
		StationModels.build("headphones", k)
		var hp := MeshInstance3D.new()
		hp.name = "Headphones"
		hp.mesh = k.mesh()
		hp.position = Vector3(0.0, 0.0, 0.0)
		head.add_child(hp)
	if pose != "stand":
		style["tempo"] = float(style.get("tempo", 1.0)) * 0.7
	animate(0.0)


## The experimental (selectively smoothed) parts and coarse shadow proxies,
## as the tactical game does for its hunters (V swaps the look).
func smooth_parts(look: Dictionary) -> void:
	var base := HumanoidSculpt.meshes(look, HumanoidRig.material_for(look))
	var smooth := VisualStyle.hunter_parts(look, VoxelRig.look_material(true))
	for mi in parts:
		for part in base:
			if base[part] == mi.mesh:
				VisualStyle.swap(mi, mi.mesh, smooth[part])
				var proxy := MeshInstance3D.new()
				proxy.name = "ShadowProxy"
				proxy.mesh = smooth["shadow:" + str(part)]
				proxy.transform = mi.transform
				proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				mi.get_parent().add_child(proxy)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				break


func _process(delta: float) -> void:
	if is_visible_in_tree():
		animate(delta)


func animate(delta: float) -> void:
	super(delta)
	if pelvis == null:
		return
	_t2 += delta
	match pose:
		"sit", "sit_console":
			_sit(pose == "sit_console")
		"lean":
			_lean()


func _sit(console: bool) -> void:
	var seat := 0.5
	pelvis.position = Vector3(0.0, seat - _hip.y, 0.06)
	pelvis.rotation = Vector3(0.0, 0.0, 0.0)
	for s in [-1.0, 1.0]:
		var thigh := leg_l if s < 0.0 else leg_r
		var shin := shin_l if s < 0.0 else shin_r
		var foot := foot_l if s < 0.0 else foot_r
		thigh.transform.basis = Basis(Vector3.RIGHT, PI * 0.5).rotated(Vector3.UP, s * 0.08)
		shin.transform.basis = Basis(Vector3.RIGHT, -PI * 0.5 + (0.12 if s < 0.0 else -0.05))
		foot.transform.basis = Basis()
	var breathe := sin(_t2 * 1.7)
	if console:
		# leaning in to the set, one hand on a dial, the other on the desk
		torso.rotation = Vector3(-0.32 - 0.01 * breathe, 0.05, 0.0)
		head.rotation = Vector3(0.18 + 0.05 * sin(_t2 * 0.4), 0.1 * sin(_t2 * 0.23), 0.06)
		arm_r.rotation = Vector3(0.95, 0.0, 0.12)
		forearm_r.rotation = Vector3(0.75 + 0.06 * sin(_t2 * 2.3), 0.0, 0.0)
		hand_r.rotation = Vector3(-0.3, 0.0, 0.0)
		arm_l.rotation = Vector3(0.7, 0.0, -0.2)
		forearm_l.rotation = Vector3(1.0, 0.0, 0.0)
		hand_l.rotation = Vector3(-0.2, 0.0, 0.0)
	else:
		# elbows on the table, a mug between the hands
		torso.rotation = Vector3(-0.18 - 0.01 * breathe, 0.0, 0.0)
		head.rotation = Vector3(0.1, 0.25 * sin(_t2 * 0.17), 0.0)
		for s in [-1.0, 1.0]:
			var up := arm_l if s < 0.0 else arm_r
			var lo := forearm_l if s < 0.0 else forearm_r
			up.rotation = Vector3(0.45, 0.0, s * 0.18)
			lo.rotation = Vector3(1.35, 0.0, -s * 0.25)


func _lean() -> void:
	# both hands on the map table, weight forward
	torso.rotation = Vector3(-0.55, 0.12 * sin(_t2 * 0.2), 0.0)
	head.rotation = Vector3(0.35, 0.15 * sin(_t2 * 0.31), 0.0)
	for s in [-1.0, 1.0]:
		var up := arm_l if s < 0.0 else arm_r
		var lo := forearm_l if s < 0.0 else forearm_r
		var hd := hand_l if s < 0.0 else hand_r
		up.rotation = Vector3(0.42, 0.0, s * 0.22)
		lo.rotation = Vector3(0.25, 0.0, 0.0)
		hd.rotation = Vector3(-0.9, 0.0, 0.0)
