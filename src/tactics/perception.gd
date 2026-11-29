class_name Perception
extends RefCounted
## M001: light level, line of sight and who sees whom. Provisional rules
## (to be judged in playtesting):
##  - Light at a point: the sum of every source that reaches it unblocked,
##    strength * (1 - d / range)^2 (spot lights only inside their cone),
##    plus a little moonlight outdoors. >= LIT counts as lit.
##  - A hunter sees the creature when a line from the hunter's eyes reaches
##    its body (doors and walls block, windows do not), within SIGHT_RANGE,
##    and the creature is lit or within CLOSE_RANGE (shapes in the dark).
##  - The creature sees in the dark (DARK_SIGHT); lit hunters (their own
##    flashlights count) are seen from SIGHT_RANGE.
## Evaluated only when something changes (a move step, a light switch, a
## turn), never per frame.

const LIT := 0.22
const MOON := 0.08                 ## outdoors, under the open sky
const SIGHT_RANGE := 22.0
const CLOSE_RANGE := 2.6
const DARK_SIGHT := 7.0
const EYE := 1.55

var world: WorldVoxels
var grid: TacticalGrid


func _init(w: WorldVoxels, g: TacticalGrid) -> void:
	world = w
	grid = g


func outdoors(p: Vector3) -> bool:
	return not FarmLayout.in_house(p.x, p.z) and not FarmLayout.SHED.has_point(Vector2(p.x, p.z))


## Light level at `p` from `sources` (FarmLighting.sources() + flashlights).
func light_at(p: Vector3, sources: Array) -> float:
	var lv := MOON if outdoors(p) else 0.0
	for s in sources:
		var sp: Vector3 = s["pos"]
		var d := sp.distance_to(p)
		var rng: float = s["range"]
		if d >= rng:
			continue
		var dir: Vector3 = s["dir"]
		if dir != Vector3.ZERO and d > 0.3:
			if dir.dot((p - sp) / d) < float(s["cos_half"]):
				continue
		var f := 1.0 - d / rng
		var contrib := float(s["strength"]) * f * f
		if contrib < 0.02:
			continue
		# shadowed? start just outside the fixture
		var from := sp + (p - sp).normalized() * minf(0.35, d * 0.5)
		if not world.sight_clear(from, p):
			continue
		lv += contrib
	return lv


func is_lit(p: Vector3, sources: Array) -> bool:
	return light_at(p, sources) >= LIT


## Line of sight from an eye point to a body standing on `feet`.
func can_see_body(eye: Vector3, feet: Vector3, max_range: float) -> bool:
	if eye.distance_to(feet) > max_range:
		return false
	for hgt in [1.25, 1.6, 0.7]:
		if world.sight_clear(eye, feet + Vector3(0, hgt, 0)):
			return true
	return false


## Cover between a shooter and the target: a blocking voxel in the last
## 1.2 m of the line at knee-to-chest height = half cover (provisional).
func target_in_cover(from: Vector3, feet: Vector3) -> bool:
	var to := feet + Vector3(0, 0.75, 0)
	var dir := (to - from)
	dir.y = 0.0
	if dir.length() < 1.6:
		return false
	dir = dir.normalized()
	for hgt in [0.55, 0.9]:
		var a := feet + Vector3(0, hgt, 0) - dir * 1.2
		var b := feet + Vector3(0, hgt, 0) - dir * 0.35
		if not world.move_clear(a, b):
			return true
	return false
