class_name CombatRules
extends RefCounted
## M001: the provisional numbers of a shot, kept in one place (and tested).
## Hit chance = weapon aim, -falloff per cell beyond its optimal range,
## + close bonus when adjacent, -20 if the target is in cover, -10 if it is
## only seen as a shape in the dark (unlit, close). Clamped 5..95.

const COVER := 20
const DARK := 10
const MIN_CHANCE := 5
const MAX_CHANCE := 95


static func hit_chance(weapon: Dictionary, dist: float, in_cover: bool, lit: bool) -> int:
	var c := float(weapon["aim"])
	var over := dist - float(weapon["optimal"])
	if over > 0.0:
		c -= over * float(weapon["falloff"])
	if dist <= 1.6:
		c += float(weapon.get("close", 0))
	if in_cover:
		c -= COVER
	if not lit:
		c -= DARK
	return clampi(int(round(c)), MIN_CHANCE, MAX_CHANCE)


## Damage of a hit; shotguns lose a point per 2 cells beyond 5.
static func damage(weapon: Dictionary, dist: float, rng: RandomNumberGenerator) -> int:
	var d: Vector2i = weapon["dmg"]
	var n := rng.randi_range(d.x, d.y)
	if str(weapon.get("name", "")) == "Pump shotgun" and dist > 5.0:
		n -= int((dist - 5.0) / 2.0)
	return maxi(n, 1)
