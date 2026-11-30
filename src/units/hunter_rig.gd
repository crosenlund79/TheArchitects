class_name HunterRig
extends HumanoidRig
## M001: a hunter's figure. SirensWentQuiet's HumanoidRig (sculpted body,
## procedural walk / idle) plus a long gun or revolver held in both hands
## (two-bone IK from EliRig, Eli's gun-space conventions) in two poses:
## low ready (walking, idle) and shouldered (`aiming`). `light` is the
## hunter's flashlight (a SpotLight3D along the hunter's facing).

var weapon_kind := "rifle"
var weapon: Node3D
var light: SpotLight3D
var recoil_t := 0.0                ## 1 -> 0 after a shot
var _aim := 0.0                    ## 0 low ready .. 1 shouldered
var _aim_yaw := 0.0                ## extra yaw of the aim (rad, around the chest)


func _init(l: Dictionary = {}) -> void:
	super(l)
	weapon_kind = str(l.get("weapon", "rifle"))
	# a calm, steady person (not an infected): no tics
	ready_look_only = true


func _ready() -> void:
	super()
	weapon = WeaponModels.make(weapon_kind)
	torso.add_child(weapon)
	light = SpotLight3D.new()
	light.name = "WeaponLight"
	light.light_color = Color(1.0, 0.93, 0.8)
	light.light_energy = 4.2
	light.spot_range = 13.0
	light.spot_angle = 24.0
	light.spot_angle_attenuation = 1.6
	light.spot_attenuation = 1.5
	light.shadow_enabled = true
	light.shadow_caster_mask = FarmLighting.SHADOW_CASTERS
	light.light_projector = flashlight_cookie()
	light.spot_angle_attenuation = 0.6
	light.spot_angle = 27.0
	light.shadow_bias = 0.05
	light.shadow_normal_bias = 1.0
	light.light_size = 0.03
	# the beam follows the hunter's facing, a little downward (not the gun:
	# a low-ready gun would light the boots); it starts near the gun's light
	add_child(light)
	light.position = Vector3(0.12, 1.32, -0.42)
	light.rotation = Vector3(-0.14, 0.0, 0.0)
	for mi in parts:
		mi.material_override = VoxelRig.look_material(true)
	animate(0.0)


static var _cookie: ImageTexture


## The beam's pattern: a hot centre, a soft falloff, a faint brighter ring
## from the reflector and a slightly uneven, dusty edge (generated once).
static func flashlight_cookie() -> ImageTexture:
	if _cookie != null:
		return _cookie
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.09
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5) / (n * 0.5)
			var r := p.length()
			var a := atan2(p.y, p.x)
			var edge := 0.92 + 0.05 * noise.get_noise_2d(cos(a) * 40.0, sin(a) * 40.0)
			var v := 0.0
			if r < edge:
				var t := r / edge
				v = 0.42 + 0.58 * exp(-t * t * 5.5)                   # hotspot over a broad spill
				v += 0.16 * exp(-pow((t - 0.78) / 0.06, 2.0))          # reflector ring
				v *= 1.0 - smoothstep(0.85, 1.0, t)                    # soft rim
				v *= 0.94 + 0.06 * noise.get_noise_2d(x * 1.0, y * 1.0)
			v = clampf(v, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v * 0.97, v * 0.9, 1.0))
	_cookie = ImageTexture.create_from_image(img)
	return _cookie


func muzzle_global() -> Vector3:
	if weapon == null or not weapon.is_inside_tree():
		return global_position + Vector3(0, 1.4, 0)
	return weapon.global_transform * WeaponModels.muzzle(weapon_kind)


func animate(delta: float) -> void:
	super(delta)
	if pelvis == null or dead or weapon == null:
		return
	_aim = move_toward(_aim, 1.0 if aiming else 0.0, delta * 4.0)
	recoil_t = maxf(recoil_t - delta * 5.0, 0.0)
	_hold()


## Gun placement (chest space) and both hands on it.
func _hold() -> void:
	var a := smoothstep(0.0, 1.0, _aim)
	var two := WeaponModels.two_handed(weapon_kind)
	var chest_rig := pelvis.transform * torso.transform
	var k := _k
	# rig-space aim: shouldered = level forward; low ready = tilted down and across
	var pitch := lerpf(-0.62, 0.0, a) + 0.25 * recoil_t
	var yaw := lerpf(0.42 if two else 0.1, 0.0, a)
	var aim := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5 + pitch)
	var gb := chest_rig.basis.inverse() * aim
	var gun_t: Transform3D
	if two:
		var pocket := Vector3(_shoulder.x * 0.72, _shoulder.y - 0.02 * k, -0.11 * k)
		pocket = pocket.lerp(Vector3(_shoulder.x * 0.45, _shoulder.y - 0.17 * k, -0.17 * k), 1.0 - a)
		pocket.z += 0.03 * recoil_t
		gun_t = Transform3D(gb, pocket - gb * Vector3(0.0, 0.33, 0.035))
	else:
		var pivot := Vector3(0.04 * k, _shoulder.y - 0.02 * k, -0.02 * k)
		var off := Vector3(0.0, lerpf(-0.3, -0.44, a) * k, 0.015)
		gun_t = Transform3D(gb, pivot + gb * off)
	weapon.transform = gun_t
	var r_grip := Vector3(0.0, 0.0, 0.075) if two else Vector3(0.0, -0.0, 0.062)
	var l_grip := Vector3(-0.004, -0.32, 0.05) if weapon_kind == "rifle" else (Vector3(-0.004, -0.3, 0.05) if two else Vector3(-0.03, 0.005, 0.07))
	var r_b := Basis(Vector3.RIGHT, -0.55) if two else Basis(Vector3.RIGHT, -0.3)
	var l_b := (Basis(Vector3.BACK, 0.5) * Basis(Vector3.UP, PI * 0.5)) if two else (Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, 0.25))
	_reach(arm_r, forearm_r, hand_r, 1.0, gun_t, r_grip, r_b)
	_reach(arm_l, forearm_l, hand_l, -1.0, gun_t, l_grip, l_b)


func _reach(up: Node3D, lo: Node3D, hand: Node3D, s: float, gun_t: Transform3D, grip: Vector3, hb: Basis) -> void:
	var hand_basis := gun_t.basis * hb
	var wrist := gun_t * grip - hand_basis * Vector3(-0.012 * s, -0.085 * _k, 0.0)
	var sh := Vector3(_shoulder.x * s, _shoulder.y, _shoulder.z)
	var pole := Vector3(0.9 * s, -0.7, 0.5)
	var r := EliRig._ik(sh, wrist, _ua, _fa, pole, -1.0)
	up.transform.basis = r[0]
	lo.transform.basis = (r[0] as Basis).inverse() * (r[1] as Basis)
	hand.transform.basis = (r[1] as Basis).inverse() * hand_basis
