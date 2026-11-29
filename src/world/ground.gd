class_name Ground
extends RefCounted
## M001: the ground plane. The map area gets a painted image, one texel per
## 0.1 m (grass, forest floor, the gravel road and driveway, dirt paths);
## beyond it the shader continues a dark forest floor. A single large plane:
## one draw call. The image is replaceable: graphics/ground/ground.png
## (440 x 440, one pixel per 0.1 m) in custom/ overrides the painted one.

const L := preload("res://src/world/farm_layout.gd")
const RES := 10                     ## texels per metre

const GRASS := Color8(0x33, 0x3e, 0x2a)
const GRASS_DRY := Color8(0x4a, 0x4b, 0x34)
const MOSS := Color8(0x26, 0x30, 0x22)
const NEEDLES := Color8(0x35, 0x2e, 0x24)
const GRAVEL := Color8(0x5c, 0x58, 0x50)
const GRAVEL_D := Color8(0x45, 0x42, 0x3c)
const DIRT := Color8(0x45, 0x3a, 0x2e)


static func road_dist(p: Vector2) -> float:
	# the road along z ~ 34.7 from the west edge to x 21, then the driveway
	# north to the porch steps
	var d1 := absf(p.y - 34.7) if p.x <= 21.5 else Vector2(p.x - 21.5, p.y - 34.7).length()
	var d2 := absf(p.x - 20.5) if (p.y >= 28.0 and p.y <= 34.7) else 99.0
	return minf(d1, d2)


static func path_dist(p: Vector2) -> float:
	# trodden paths: back door -> shed, porch -> kennel
	return minf(_seg(p, Vector2(26.5, 14.5), Vector2(35.0, 12.6)), _seg(p, Vector2(19.5, 28.0), Vector2(13.8, 27.6)))


static func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func paint() -> Image:
	var n := int(L.SIZE.x) * RES
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.08
	var fine := FastNoiseLite.new()
	fine.seed = 11
	fine.frequency = 0.6
	for j in n:
		for i in n:
			var p := Vector2((i + 0.5) / RES, (j + 0.5) / RES)
			var nv := noise.get_noise_2dv(p) * 0.5 + 0.5
			var fv := fine.get_noise_2dv(p) * 0.5 + 0.5
			var h := VoxelMesher.hash3(i, j, 1)
			var c := GRASS.lerp(GRASS_DRY, smoothstep(0.55, 0.8, nv)).lerp(MOSS, smoothstep(0.45, 0.2, nv) * 0.7)
			if not L.in_clearing(p.x, p.y):
				c = c.lerp(NEEDLES, 0.75 * smoothstep(0.2, 0.7, fv))
			var rd := road_dist(p)
			if rd < 1.4:
				var g := GRAVEL.lerp(GRAVEL_D, h)
				# wheel ruts and a grassy crown
				var lat := absf(p.y - 34.7) if p.x <= 21.5 else absf(p.x - 20.5)
				if absf(lat - 0.75) < 0.18:
					g = g.darkened(0.18)
				if lat < 0.22 and fv > 0.4:
					g = g.lerp(GRASS, 0.7)
				c = c.lerp(g, smoothstep(1.4, 1.0 - 0.3 * fv, rd))
			var pd := path_dist(p)
			if pd < 0.55:
				c = c.lerp(DIRT, smoothstep(0.55, 0.25, pd) * (0.7 + 0.3 * fv))
			# trodden earth along the house walls and under the porch eaves
			var hr: Rect2 = L.HOUSE.grow(0.6)
			if hr.has_point(p) and not L.HOUSE.grow(0.15).has_point(p):
				c = c.lerp(DIRT, 0.6)
			c = c * (0.88 + 0.24 * h)
			img.set_pixel(i, j, c)
	return img


static func build() -> MeshInstance3D:
	var img: Image = null
	if FileAccess.file_exists(AssetResolver.override_path("ground/ground")):
		var tex := AssetResolver.get_texture("ground/ground")
		if tex != null:
			img = tex.get_image()
	if img == null or img.get_width() < 8:
		img = paint()
	var gt := ImageTexture.create_from_image(img)
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	var pm := PlaneMesh.new()
	pm.size = Vector2(220, 220)
	mi.mesh = pm
	mi.position = Vector3(L.SIZE.x * 0.5, 0.0, L.SIZE.z * 0.5)
	var m := ShaderMaterial.new()
	m.shader = load("res://src/voxel/shaders/voxel_ground.gdshader")
	m.set_shader_parameter("ground_tex", gt)
	m.set_shader_parameter("img_size", Vector2(L.SIZE.x, L.SIZE.z))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
