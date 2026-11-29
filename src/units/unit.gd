class_name Unit
extends Node3D
## M001: a unit on the tactical grid (a hunter or the creature). Holds its
## cell, health and action points, and walks a path cell by cell (a
## presentation of an already decided move: tactical time does not pass while
## it animates). Emits `stepped` at every cell for footsteps, doors and
## visibility updates. Its figure (`rig`) animates every frame (cosmetic).

signal stepped(unit: Unit, from: Vector2i, to: Vector2i)
signal move_finished(unit: Unit)

var team := "hunter"
var display_name := ""
var cell := Vector2i.ZERO
var hp := 10
var max_hp := 10
var ap := 2
var max_ap := 2
var move_per_ap := 6.0
var walk_speed := 1.9
var alive := true
var rig: Node3D
var grid: TacticalGrid

var _path: Array[Vector2i] = []
var _seg_from := Vector3.ZERO
var _seg_to := Vector3.ZERO
var _seg_t := 1.0
var _seg_len := 1.0
var _yaw_goal := 0.0
var _before_step: Callable          ## (unit, from, to) -> void: opens doors


func place_at(c: Vector2i) -> void:
	cell = c
	position = grid.center(c)


func is_moving() -> bool:
	return not _path.is_empty() or _seg_t < 1.0


func walk(path: Array[Vector2i], before_step: Callable = Callable()) -> void:
	_path = path.duplicate()
	_before_step = before_step
	if _path.is_empty():
		move_finished.emit.call_deferred(self)       # callers always await it
		return
	_next_segment()


## Stops after the step in progress.
func stop() -> void:
	_path.clear()


func _next_segment() -> void:
	if _path.is_empty():
		_seg_t = 1.0
		_set_moving(false)
		move_finished.emit(self)
		return
	var nxt: Vector2i = _path.pop_front()
	var from := cell
	if _before_step.is_valid():
		_before_step.call(self, from, nxt)
	_seg_from = position
	_seg_to = grid.center(nxt)
	_seg_len = maxf(_seg_from.distance_to(_seg_to), 0.01)
	_seg_t = 0.0
	var d := _seg_to - _seg_from
	if Vector2(d.x, d.z).length() > 0.01:
		_yaw_goal = atan2(-d.x, -d.z)
	cell = nxt
	_set_moving(true)
	stepped.emit(self, from, nxt)


func _set_moving(_v: bool) -> void:
	pass


## Faces a world point (yaw only).
func face(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		_yaw_goal = atan2(-d.x, -d.z)


func facing_dir() -> Vector3:
	return Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))


func _process(delta: float) -> void:
	if _seg_t < 1.0:
		_seg_t = minf(_seg_t + delta * walk_speed / _seg_len, 1.0)
		var p := _seg_from.lerp(_seg_to, _seg_t)
		position = p
		if _seg_t >= 1.0:
			_next_segment()
	rotation.y = lerp_angle(rotation.y, _yaw_goal, 1.0 - exp(-delta * 9.0))
	_animate(delta)


func _animate(_delta: float) -> void:
	pass


func eye() -> Vector3:
	return global_position + Vector3(0, Perception.EYE, 0)


func chest() -> Vector3:
	return global_position + Vector3(0, 1.2, 0)


func take_damage(n: int) -> void:
	hp = maxi(hp - n, 0)
	if hp == 0:
		alive = false
