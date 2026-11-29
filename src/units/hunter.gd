class_name Hunter
extends Unit
## M001: one of the four hunters: a HunterRig figure, a weapon and the
## weapon light (flashlight). Weapon numbers are provisional.

## kind -> {aim %, optimal range (cells), falloff % per cell beyond, damage}
const WEAPONS := {
	"rifle": {"name": "Hunting rifle", "aim": 72, "optimal": 12.0, "falloff": 2.0, "dmg": Vector2i(4, 6), "close": 0},
	"shotgun": {"name": "Pump shotgun", "aim": 74, "optimal": 4.0, "falloff": 6.0, "dmg": Vector2i(5, 8), "close": 10},
	"revolver": {"name": "Revolver", "aim": 66, "optimal": 6.0, "falloff": 3.0, "dmg": Vector2i(3, 5), "close": 5},
}
const HP := [9, 11, 8, 8]

var index := 0
var weapon := "rifle"
var flashlight := true
var hunter_rig: HunterRig


func setup(i: int, g: TacticalGrid) -> void:
	index = i
	grid = g
	team = "hunter"
	var look := HunterLooks.look(i)
	display_name = str(look["name"])
	weapon = str(look.get("weapon", "rifle"))
	max_hp = HP[i]
	hp = max_hp
	walk_speed = 1.9
	hunter_rig = HunterRig.new(look)
	rig = hunter_rig
	add_child(hunter_rig)
	name = "Hunter%d" % i


func weapon_info() -> Dictionary:
	return WEAPONS[weapon]


func set_flashlight(v: bool) -> void:
	flashlight = v
	if hunter_rig.light != null:
		hunter_rig.light.visible = v
		var lens := hunter_rig.weapon.get_child(0) as GeometryInstance3D
		if lens != null:
			lens.set_instance_shader_parameter("emit", 3.0 if v else 0.0)


## The flashlight as a gameplay light source (Perception), or {}.
func light_source() -> Dictionary:
	if not flashlight or not alive or hunter_rig.light == null or not hunter_rig.light.is_inside_tree():
		return {}
	var l := hunter_rig.light
	return {"id": "flashlight", "pos": l.global_position, "range": l.spot_range * 0.85, "strength": 2.6,
		"dir": -l.global_transform.basis.z, "cos_half": cos(deg_to_rad(l.spot_angle))}


func _set_moving(v: bool) -> void:
	hunter_rig.speed = 1.6 if v else 0.0


func _animate(delta: float) -> void:
	if hunter_rig.dead:
		return
	hunter_rig.animate(delta)


func take_damage(n: int) -> void:
	super(n)
	if not alive:
		hunter_rig.dead = true
		set_flashlight(false)
		# fall: a simple tip-over (the rig's own collapse is for enemies)
		var tw := create_tween()
		tw.tween_property(hunter_rig, "rotation", Vector3(-PI * 0.48, 0.0, 0.25), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(hunter_rig, "position", Vector3(0, 0.12, 0.35), 0.7)
