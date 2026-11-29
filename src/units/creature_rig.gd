class_name CreatureRig
extends Node3D
## M001: the unidentified creature (provisional, not a canonical design).
## A tall, emaciated, too-long figure that moves low on four limbs: a narrow
## ribbed torso, long forelimbs ending in hooked digits, a smooth eyeless
## head with a split along its length, skin like wet bark. Sculpted from
## signed distance functions into 2.5 cm voxels (Crusoe's grid and greedy
## mesher), one mesh per body part on simple pivots; procedural crawl,
## idle breathing / head twitches, a lunge and a collapse.
## Faces -Z like the hunters.

const VS := 0.025
const SKIN := Color8(0x2c, 0x2a, 0x26)
const SKIN_D := Color8(0x1a, 0x19, 0x17)
const PALE := Color8(0x6a, 0x64, 0x5a)
const WET := Color8(0x3a, 0x22, 0x20)

static var _meshes := {}
## Smoothing experiment hook: when valid, (part name, VoxelGrid) -> Mesh
## replaces the normal meshing (and the cache). Unused by the game.
static var part_hook := Callable()
## Visual pass: when valid, (part name, VoxelGrid) -> Mesh builds an
## alternative mesh per part, found by alt_of[original mesh].
static var alt_builder := Callable()
static var alt_of := {}

var torso: Node3D
var head: Node3D
var limbs := {}          ## name -> [upper pivot, lower pivot]
var dead := false
var moving := false
var lunge := 0.0         ## 1 -> 0 while attacking
var hit := 0.0           ## 1 -> 0 after being shot
var _t := 0.0
var _phase := 0.0
var _collapse := 0.0
var _twitch := 0.0
var _twitch_t := 2.0
var _parts: Array[MeshInstance3D] = []


static func _sd_capsule(p: Vector3, a: Vector3, b: Vector3, r: float) -> float:
	var pa := p - a
	var ba := b - a
	var hh := clampf(pa.dot(ba) / ba.dot(ba), 0.0, 1.0)
	return (pa - ba * hh).length() - r


static func _sd_ell(p: Vector3, c: Vector3, r: Vector3) -> float:
	var q := (p - c) / r
	return (q.length() - 1.0) * minf(r.x, minf(r.y, r.z))


static func _smin(a: float, b: float, k: float) -> float:
	var hh := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, hh) - k * hh * (1.0 - hh)


## Builds a part from an SDF callable over the box [lo, hi] (metres).
static func _part(name: String, lo: Vector3, hi: Vector3, sdf: Callable) -> ArrayMesh:
	if _meshes.has(name) and not part_hook.is_valid() and (not alt_builder.is_valid() or alt_of.has(_meshes[name])):
		return _meshes[name]
	var n := Vector3i(((hi - lo) / VS).ceil())
	var g := VoxelGrid.new(n, VS, lo)
	for y in n.y:
		for z in n.z:
			for x in n.x:
				var p := lo + (Vector3(x, y, z) + Vector3(0.5, 0.5, 0.5)) * VS
				var d: float = sdf.call(p)
				if d > 0.0:
					continue
				var hsh := VoxelMesher.hash3(x, y, z)
				var c := SKIN.lerp(SKIN_D, hsh * 0.7)
				if d > -VS * 1.2 and hsh > 0.82:
					c = c.lerp(PALE, 0.35)              # dry flaking ridges
				g.set_v(x, y, z, 1 if hsh < 0.97 else 4, c)
	if part_hook.is_valid():
		return part_hook.call(name, g)
	if not _meshes.has(name):
		_meshes[name] = VoxelModel.mesh(g)
	if alt_builder.is_valid():
		alt_of[_meshes[name]] = alt_builder.call(name, g)
	return _meshes[name]


func _ready() -> void:
	var torso_m := _part("torso", Vector3(-0.22, -0.2, -0.75), Vector3(0.22, 0.25, 0.35), func(p: Vector3) -> float:
		var d := _sd_capsule(p, Vector3(0, 0.02, 0.25), Vector3(0, 0.06, -0.6), 0.1)
		d = _smin(d, _sd_ell(p, Vector3(0, 0.03, -0.42), Vector3(0.16, 0.13, 0.22)), 0.06)    # ribcage
		# ribs: shallow grooves
		var rib := absf(sin(p.z * 34.0)) * 0.012
		d += rib * float(p.z < -0.22 and p.z > -0.6)
		d = _smin(d, _sd_capsule(p, Vector3(0, 0.12, 0.2), Vector3(0, 0.16, -0.55), 0.035), 0.03)   # spine ridge
		return d)
	var head_m := _part("head", Vector3(-0.12, -0.14, -0.42), Vector3(0.12, 0.14, 0.08), func(p: Vector3) -> float:
		var d := _sd_ell(p, Vector3(0, 0.0, -0.14), Vector3(0.085, 0.1, 0.2))
		d = _smin(d, _sd_capsule(p, Vector3(0, -0.02, 0.05), Vector3(0, 0.0, -0.1), 0.05), 0.04)
		# the long split down the front of the head
		if absf(p.x) < 0.012 and p.z < -0.1 and p.y < 0.04:
			d = maxf(d, 0.01)
		return d)
	torso = _pivot(self, Vector3(0, 0.95, 0.1), torso_m, "torso")
	head = _pivot(torso, Vector3(0, 0.1, -0.68), head_m, "head")
	var upper := _part("fore_upper", Vector3(-0.07, -0.62, -0.07), Vector3(0.07, 0.05, 0.07), func(p: Vector3) -> float:
		return _sd_capsule(p, Vector3.ZERO, Vector3(0, -0.56, 0), 0.04) - 0.012 * float(p.y > -0.12))
	var lower := _part("fore_lower", Vector3(-0.09, -0.78, -0.14), Vector3(0.09, 0.04, 0.07), func(p: Vector3) -> float:
		var d := _sd_capsule(p, Vector3.ZERO, Vector3(0, -0.66, 0), 0.03)
		for k in 3:
			var a := (k - 1) * 0.55
			d = minf(d, _sd_capsule(p, Vector3(0, -0.66, 0), Vector3(sin(a) * 0.06, -0.74, -0.1), 0.012))
		return d)
	var hind_u := _part("hind_upper", Vector3(-0.09, -0.5, -0.09), Vector3(0.09, 0.05, 0.09), func(p: Vector3) -> float:
		return _sd_capsule(p, Vector3.ZERO, Vector3(0, -0.45, 0), 0.055))
	var hind_l := _part("hind_lower", Vector3(-0.08, -0.55, -0.16), Vector3(0.08, 0.04, 0.06), func(p: Vector3) -> float:
		var d := _sd_capsule(p, Vector3.ZERO, Vector3(0, -0.48, 0), 0.035)
		return minf(d, _sd_capsule(p, Vector3(0, -0.48, 0), Vector3(0, -0.5, -0.13), 0.025)))
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0 else "r"
		var fu := _pivot(torso, Vector3(s * 0.13, -0.02, -0.5), upper, "fore_u_" + side)
		var fl := _pivot(fu, Vector3(0, -0.56, 0), lower, "fore_l_" + side)
		limbs["fore_" + side] = [fu, fl]
		var hu := _pivot(torso, Vector3(s * 0.11, -0.05, 0.25), hind_u, "hind_u_" + side)
		var hl := _pivot(hu, Vector3(0, -0.45, 0), hind_l, "hind_l_" + side)
		limbs["hind_" + side] = [hu, hl]
	_pose(0.0)


func _pivot(parent: Node3D, pos: Vector3, mesh: Mesh, nm: String) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	n.position = pos
	parent.add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	n.add_child(mi)
	_parts.append(mi)
	return n


func set_flash(v: float) -> void:
	for mi in _parts:
		mi.set_instance_shader_parameter("emit", 0.0)
		mi.set_instance_shader_parameter("shake", v)


func animate(delta: float) -> void:
	_t += delta
	lunge = maxf(lunge - delta * 1.6, 0.0)
	hit = maxf(hit - delta * 2.5, 0.0)
	if moving:
		_phase = fposmod(_phase + delta * 1.5, 1.0)
	_twitch_t -= delta
	if _twitch_t < 0.0:
		_twitch_t = randf_range(1.5, 5.0)
		_twitch = 1.0
	_twitch = maxf(_twitch - delta * 5.0, 0.0)
	if dead:
		_collapse = minf(_collapse + delta * 1.8, 1.0)
	_pose(delta)
	set_flash(hit)


func _pose(_delta: float) -> void:
	if torso == null:
		return
	var m := 1.0 if moving else 0.0
	var breathe := sin(_t * 1.3)
	var ph := _phase * TAU
	var c := smoothstep(0.0, 1.0, _collapse)
	torso.position = Vector3(0, lerpf(0.95 + 0.03 * breathe + 0.05 * sin(ph * 2.0) * m, 0.25, c), 0.1)
	torso.rotation = Vector3(lerpf(0.18 + 0.05 * breathe - 0.4 * lunge, 0.05, c), 0.06 * sin(ph) * m, lerpf(0.0, 1.2, c))
	head.rotation = Vector3(-0.35 + 0.1 * sin(_t * 0.7) + 0.6 * lunge, 0.25 * sin(_t * 0.37) + 0.9 * _twitch * sin(_t * 41.0) * 0.3, 0.4 * _twitch)
	for side in ["l", "r"]:
		var s := -1.0 if side == "l" else 1.0
		var off := 0.0 if side == "l" else 0.5
		var fp := (fposmod(_phase + off, 1.0)) * TAU
		var hp := (fposmod(_phase + off + 0.5, 1.0)) * TAU
		var fore: Array = limbs["fore_" + side]
		var hind: Array = limbs["hind_" + side]
		# forelimbs: reach forward, the elbow bent backwards like a mantis
		(fore[0] as Node3D).rotation = Vector3(lerpf(-0.55 + 0.45 * sin(fp) * m - 1.3 * lunge, -1.4, c), 0.0, s * 0.18)
		(fore[1] as Node3D).rotation = Vector3(lerpf(0.75 + 0.35 * maxf(cos(fp), 0.0) * m - 0.5 * lunge, 0.2, c), 0.0, 0.0)
		(hind[0] as Node3D).rotation = Vector3(lerpf(0.5 + 0.4 * sin(hp) * m, 1.3, c), 0.0, s * 0.12)
		(hind[1] as Node3D).rotation = Vector3(lerpf(-1.0 - 0.3 * maxf(cos(hp), 0.0) * m, -0.2, c), 0.0, 0.0)
