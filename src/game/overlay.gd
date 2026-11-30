class_name TacticalOverlay
extends Node3D
## M001: tactical markings drawn on the floor (unshaded, so they read in the
## dark without lighting the scene): the selected hunter's reach (one
## action: cold white-blue; two actions: amber), the hovered path, the
## selection ring and interaction markers. Rebuilt only when the selection,
## hover cell or reach changes.

const C_ONE := Color(0.35, 0.48, 0.62, 0.035)
const C_TWO := Color(0.55, 0.42, 0.24, 0.022)
const C_EDGE_ONE := Color(0.62, 0.78, 0.95, 0.42)
const C_EDGE_TWO := Color(0.95, 0.7, 0.38, 0.3)
const C_PATH := Color(0.85, 0.92, 1.0, 0.6)
const C_SELECT := Color(0.95, 0.93, 0.86, 0.65)

var _range_mi: MeshInstance3D
var _path_mi: MeshInstance3D
var _ring_mi: MeshInstance3D
var _target_mi: MeshInstance3D
var _mat: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.no_depth_test = false
	_mat.render_priority = 1
	for n in ["_range_mi", "_path_mi", "_ring_mi", "_target_mi"]:
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = _mat
		add_child(mi)
		set(n, mi)


static func _quad(st: SurfaceTool, c: Vector3, hx: float, hz: float, col: Color) -> void:
	var a := c + Vector3(-hx, 0, -hz)
	var b := c + Vector3(hx, 0, -hz)
	var d := c + Vector3(-hx, 0, hz)
	var e := c + Vector3(hx, 0, hz)
	for p in [a, b, e, a, e, d]:
		st.set_color(col)
		st.add_vertex(p)


func show_range(cost: Dictionary, one_ap: float, grid: TacticalGrid) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for c: Vector2i in cost:
		var v: float = cost[c]
		if v <= 0.0:
			continue
		var p := grid.center(c) + Vector3(0, 0.03, 0)
		var two := v > one_ap + 1e-4
		_quad(st, p, 0.5, 0.5, C_TWO if two else C_ONE)
		# edges toward cells outside this band
		for d in 4:
			var n: Vector2i = c + TacticalGrid.DIRS[d]
			var nv: float = cost.get(n, INF)
			var out := (nv > one_ap + 1e-4) if not two else not cost.has(n)
			if out:
				var off := Vector3(TacticalGrid.DIRS[d].x, 0, TacticalGrid.DIRS[d].y) * 0.49
				var hx := 0.01 if d < 2 else 0.5
				var hz := 0.5 if d < 2 else 0.01
				_quad(st, p + off, hx, hz, C_EDGE_TWO if two else C_EDGE_ONE)
		any = true
	_range_mi.mesh = st.commit() if any else null


func clear_range() -> void:
	_range_mi.mesh = null
	_path_mi.mesh = null


func show_path(points: Array, color := C_PATH) -> void:
	if points.size() < 2:
		_path_mi.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, points.size()):
		var a: Vector3 = points[i - 1] + Vector3(0, 0.06, 0)
		var b: Vector3 = points[i] + Vector3(0, 0.06, 0)
		var steps := int(a.distance_to(b) / 0.3)
		for s in steps:
			_quad(st, a.lerp(b, float(s) / steps), 0.025, 0.025, color)
	# destination: a thin square outline
	var e: Vector3 = points[-1] + Vector3(0, 0.06, 0)
	for k in 4:
		var dv: Vector2i = TacticalGrid.DIRS[k]
		var o := Vector3(dv.x, 0, dv.y) * 0.24
		_quad(st, e + o, 0.012 if k < 2 else 0.25, 0.25 if k < 2 else 0.012, color)
	_path_mi.mesh = st.commit()


func clear_path() -> void:
	_path_mi.mesh = null


var _ring_key := ""


func show_ring(p: Vector3, radius := 0.45, col := C_SELECT) -> void:
	var key := "%s/%s" % [radius, col]
	if key == _ring_key and _ring_mi.mesh != null:
		_ring_mi.position = p + Vector3(0, 0.05, 0)
		_ring_mi.visible = true
		return
	_ring_key = key
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var r0 := radius
		var r1 := radius - 0.028
		var pts := [Vector3(cos(a0) * r0, 0, sin(a0) * r0), Vector3(cos(a1) * r0, 0, sin(a1) * r0),
			Vector3(cos(a1) * r1, 0, sin(a1) * r1), Vector3(cos(a0) * r1, 0, sin(a0) * r1)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.add_vertex(pts[k])
	_ring_mi.mesh = st.commit()
	_ring_mi.position = p + Vector3(0, 0.05, 0)
	_ring_mi.visible = true


func hide_ring() -> void:
	_ring_mi.visible = false


func show_target(p: Vector3, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var a := k * PI * 0.5 + PI * 0.25
		var c := Vector3(cos(a), 0, sin(a)) * 0.6
		_quad(st, c, 0.12, 0.12, col)
	_target_mi.mesh = st.commit()
	_target_mi.position = p + Vector3(0, 0.06, 0)
	_target_mi.visible = true


func hide_target() -> void:
	_target_mi.visible = false


func _process(delta: float) -> void:
	_t += delta
	if _target_mi.visible:
		_target_mi.rotation.y = _t * 1.2
