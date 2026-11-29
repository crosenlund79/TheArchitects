class_name Door
extends Node3D
## M001: a hinged door leaf in one of FarmLayout.DOORS' doorways. Closed, it
## stamps hidden DOOR voxels into the world (blocks sight; pathing ignores
## it: units open doors by walking through). `cells` are the two tactical
## cells it connects.

signal toggled(door: Door, open: bool)

const W := 0.9
const H := 2.1

static var _mesh: ArrayMesh

var id := ""
var is_open := false
var cells: Array[Vector2i] = []
var world: WorldVoxels
var _leaf: Node3D
var _angle := 0.0
var _goal := 0.0
var _swing := 1.0
var _stamp_a := Vector3.ZERO
var _stamp_b := Vector3.ZERO


static func leaf_mesh() -> ArrayMesh:
	if _mesh == null:
		var k := PropKit.new()
		var c := 0x5a4a3a
		# leaf from the hinge (x = 0) to x = 0.9, 5 cm thick, four panels
		k.add(Vector3(0.0, 0.0, -0.025), Vector3(0.9, 2.1, 0.025), VoxelModel.RIGID, c, 0.05)
		for px in [0.12, 0.5]:
			for py in [0.15, 1.15]:
				k.add(Vector3(px, py, -0.03), Vector3(px + 0.28, py + 0.8, -0.025), VoxelModel.RIGID, VoxelArt.scale(c, 0.85), 0.04)
				k.add(Vector3(px, py, 0.025), Vector3(px + 0.28, py + 0.8, 0.03), VoxelModel.RIGID, VoxelArt.scale(c, 0.85), 0.04)
		k.add(Vector3(0.78, 1.0, -0.08), Vector3(0.83, 1.05, 0.08), VoxelModel.GLOSSY, 0xa08a50, 0.0)
		_mesh = k.mesh()
	return _mesh


## spec: FarmLayout.DOORS entry.
func setup(spec: Array, w: WorldVoxels) -> void:
	world = w
	id = spec[0]
	var axis: String = spec[1]
	var pos: float = spec[2]
	var start: float = spec[3]
	var hinge: int = spec[6]
	_swing = float(spec[7])
	var y := FarmLayout.FLOOR_Y
	_leaf = Node3D.new()
	add_child(_leaf)
	var mi := VoxelModel.instance(leaf_mesh())
	_leaf.add_child(mi)
	if axis == "x":
		# wall along x at z = pos; opening x in [start + 0.05, start + 0.95]
		var hx := start + 0.05 if hinge < 0 else start + 0.95
		position = Vector3(hx, y, pos)
		rotation.y = 0.0 if hinge < 0 else PI
		cells = [Vector2i(int(start), int(pos) - 1), Vector2i(int(start), int(pos))]
		_stamp_a = Vector3(start + 0.05, y, pos - 0.05)
		_stamp_b = Vector3(start + 0.95, y + H, pos + 0.05)
	else:
		var hz := start + 0.05 if hinge < 0 else start + 0.95
		position = Vector3(pos, y, hz)
		rotation.y = -PI * 0.5 if hinge < 0 else PI * 0.5
		cells = [Vector2i(int(pos) - 1, int(start)), Vector2i(int(pos), int(start))]
		_stamp_a = Vector3(pos - 0.05, y, start + 0.05)
		_stamp_b = Vector3(pos + 0.05, y + H, start + 0.95)
	is_open = not bool(spec[5])
	set_open(bool(spec[5]), true)


func connects(a: Vector2i, b: Vector2i) -> bool:
	return (a == cells[0] and b == cells[1]) or (a == cells[1] and b == cells[0])


## A point to click / interact with (the middle of the doorway, waist high).
func interact_point() -> Vector3:
	return (_stamp_a + _stamp_b) * 0.5 + Vector3(0, -0.2, 0)


func set_open(v: bool, instant := false) -> void:
	if v == is_open:
		return
	is_open = v
	_goal = 1.6 * _swing if v else 0.0
	if instant:
		_angle = _goal
		_leaf.rotation.y = _angle
	if v:
		world.unstamp(_stamp_a, _stamp_b, WorldVoxels.DOOR)
	else:
		world.stamp(_stamp_a, _stamp_b, WorldVoxels.DOOR)
	if not instant:
		toggled.emit(self, v)


func _process(delta: float) -> void:
	if absf(_angle - _goal) > 0.001:
		_angle = move_toward(_angle, _goal, delta * 3.2)
		_leaf.rotation.y = _angle
