class_name Creature
extends Unit
## M001: the unidentified creature as a unit. Starts unaware and unseen.
## Its behaviour (CreatureAI) is deliberately simple. Numbers provisional.

const ATTACK_DMG := Vector2i(3, 5)

var creature_rig: CreatureRig
var aware := false
var revealed := false          ## the squad has seen it at least once
var seen_now := false          ## visible to the squad right now
var last_known := Vector2i(-1, -1)


func setup(g: TacticalGrid) -> void:
	grid = g
	team = "creature"
	display_name = "Unknown"
	max_hp = 16
	hp = max_hp
	move_per_ap = 7.0
	walk_speed = 2.4
	creature_rig = CreatureRig.new()
	rig = creature_rig
	add_child(creature_rig)
	name = "Creature"


func _set_moving(v: bool) -> void:
	creature_rig.moving = v


func _animate(delta: float) -> void:
	# cosmetic only; hidden it still breathes, nobody sees it
	if visible:
		creature_rig.animate(delta)


func chest() -> Vector3:
	return global_position + Vector3(0, 0.9, 0)


func take_damage(n: int) -> void:
	super(n)
	creature_rig.hit = 1.0
	if not alive:
		creature_rig.dead = true
