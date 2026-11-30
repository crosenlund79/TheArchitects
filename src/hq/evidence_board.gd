class_name EvidenceBoard
extends Node3D
## M003: the Command Center's evidence board. The board is one textured
## panel (graphics/hq/evidence_board, drawn by
## tools/branding/make_evidence_board.py; replaceable through custom/),
## 5.6 x 1.9 m, in the wooden frame StationModels builds. The pins and the
## red threads between them are real geometry (they catch the picture
## light and cast small shadows). Purely visual storytelling.
## Origin: the board's centre, facing +Z.

const SIZE := Vector2(5.6, 1.9)
const PIN_COLOURS := {"red": Color(0.62, 0.16, 0.12), "yellow": Color(0.78, 0.66, 0.2), "white": Color(0.85, 0.84, 0.8)}


func _ready() -> void:
	var panel := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = SIZE
	panel.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = AssetResolver.get_texture("hq/evidence_board", true)
	m.roughness = 0.92
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	panel.material_override = m
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)
	var heads := []
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sphere := SphereMesh.new()
	sphere.radius = 0.016
	sphere.height = 0.03
	sphere.radial_segments = 8
	sphere.rings = 4
	mm.mesh = sphere
	mm.instance_count = EvidencePins.PINS.size()
	for i in EvidencePins.PINS.size():
		var p: Array = EvidencePins.PINS[i]
		var pos := Vector3((float(p[0]) - 0.5) * SIZE.x, (0.5 - float(p[1])) * SIZE.y, 0.03)
		heads.append(pos)
		mm.set_instance_transform(i, Transform3D(Basis(), pos))
		mm.set_instance_color(i, PIN_COLOURS.get(p[2], Color.WHITE))
	var pins := MultiMeshInstance3D.new()
	pins.multimesh = mm
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.vertex_color_is_srgb = true
	pm.roughness = 0.35
	pins.material_override = pm
	add_child(pins)
	# red wool threads, each sagging a little between its pins
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in EvidencePins.THREADS:
		var a: Vector3 = heads[int(t[0])] + Vector3(0, 0, 0.005)
		var b: Vector3 = heads[int(t[1])] + Vector3(0, 0, 0.005)
		var n := 8
		var sag := 0.02 + a.distance_to(b) * 0.012
		var prev := a
		for k in range(1, n + 1):
			var u := float(k) / n
			var p := a.lerp(b, u) + Vector3(0, -sag * 4.0 * u * (1.0 - u), 0.004 * sin(u * PI))
			_segment(st, prev, p, 0.0045)
			prev = p
	st.generate_normals()
	var threads := MeshInstance3D.new()
	threads.mesh = st.commit()
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.58, 0.14, 0.12)
	tm.roughness = 0.9
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	threads.material_override = tm
	add_child(threads)


## A thin square tube from a to b (the thread).
static func _segment(st: SurfaceTool, a: Vector3, b: Vector3, r: float) -> void:
	var d := (b - a).normalized()
	var side := d.cross(Vector3(0, 0, 1)).normalized() * r
	var up := Vector3(0, 0, 1) * r
	var ring := [side + up, -side + up, -side - up, side - up]
	for i in 4:
		var p0: Vector3 = ring[i]
		var p1: Vector3 = ring[(i + 1) % 4]
		for v: Vector3 in [a + p0, b + p0, b + p1, a + p0, b + p1, a + p1]:
			st.add_vertex(v)
