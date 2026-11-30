class_name StationGround
extends RefCounted
## M002: the ground around The Old Station, painted once into an image (one
## texel per 0.1 m): Main Street in front (worn asphalt, a faded centre
## line, patched cracks), the sidewalk slabs and curbs, the concrete apron
## of the engine bays, Elm Street to the west, the gravel back yard and the
## parking lot to the east, verges of tired grass. One plane with a hole
## over the building (so the basement can be seen in section). The image is
## replaceable: graphics/hq/ground.png (680 x 480) in custom/.

const L := preload("res://src/hq/station_layout.gd")
const ORIGIN := Vector2(-14.0, -6.0)
const SIZE := Vector2(68.0, 48.0)
const RES := 10

const ASPHALT := Color8(0x3a, 0x3a, 0x3a)
const ASPHALT_L := Color8(0x48, 0x47, 0x45)
const CONCRETE := Color8(0x6a, 0x68, 0x62)
const CONCRETE_D := Color8(0x5a, 0x58, 0x52)
const GRASS := Color8(0x3e, 0x46, 0x30)
const GRASS_DRY := Color8(0x55, 0x52, 0x3a)
const GRAVEL := Color8(0x5a, 0x56, 0x4e)
const LINE := Color8(0x8a, 0x7a, 0x44)
const WHITE := Color8(0x8a, 0x8a, 0x84)


static func surface(p: Vector2) -> String:
	if p.y > 25.5 and p.y < 33.0:
		return "street"
	if p.x > -9.0 and p.x < -2.5 and p.y < 25.5:
		return "street"
	if p.y >= 22.0 and p.y <= 25.5 and p.x > 2.0 and p.x < 15.0:
		return "apron"
	if p.y >= 21.8 and p.y <= 25.5 and p.x >= -2.5:
		return "sidewalk"
	if p.y >= 33.0 and p.y < 35.0:
		return "sidewalk"
	if p.x >= -2.5 and p.x < -0.5 and p.y < 25.5:
		return "sidewalk"
	if p.x > 39.0 and p.x < 52.0 and p.y > 2.0 and p.y < 21.0:
		return "lot"
	if p.x > 1.0 and p.x < 39.0 and p.y > -4.5 and p.y < 3.0:
		return "gravel"
	if p.x > 38.0 and p.x < 39.0 and p.y > 2.0 and p.y < 22.0:
		return "gravel"
	return "grass"


static func paint() -> Image:
	var n := Vector2i(int(SIZE.x * RES), int(SIZE.y * RES))
	var img := Image.create(n.x, n.y, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 21
	noise.frequency = 0.09
	var fine := FastNoiseLite.new()
	fine.seed = 5
	fine.frequency = 0.7
	for j in n.y:
		for i in n.x:
			var p := ORIGIN + Vector2((i + 0.5) / RES, (j + 0.5) / RES)
			var nv := noise.get_noise_2dv(p) * 0.5 + 0.5
			var fv := fine.get_noise_2dv(p) * 0.5 + 0.5
			var h := VoxelMesher.hash3(i, j, 3)
			var c: Color
			match surface(p):
				"street":
					c = ASPHALT.lerp(ASPHALT_L, smoothstep(0.4, 0.8, nv) * 0.6)
					# a faded centre line, patched cracks, tyre polish in the lanes
					if p.y > 25.5 and absf(p.y - 29.25) < 0.07 and fmod(p.x + 40.0, 6.0) < 3.0:
						c = c.lerp(LINE, 0.55 * (0.6 + 0.4 * fv))
					if p.y > 25.5 and (absf(p.y - 27.4) < 0.5 or absf(p.y - 31.1) < 0.5):
						c = c.darkened(0.06)
					if absf(noise.get_noise_2d(p.x * 3.0, p.y * 3.0)) < 0.015:
						c = c.darkened(0.3)
					if p.x < -2.5 and absf(p.x + 5.75) < 0.07 and fmod(p.y + 40.0, 6.0) < 3.0:
						c = c.lerp(LINE, 0.5)
					# a crosswalk to the station door
					if p.y > 25.6 and p.y < 32.9 and p.x > 15.5 and p.x < 18.5 and fmod(p.y, 0.9) < 0.45:
						c = c.lerp(WHITE, 0.4)
				"apron":
					c = CONCRETE.lerp(CONCRETE_D, h * 0.6)
					if fmod(p.x - 2.0, 3.25) < 0.05 or fmod(p.y, 3.5) < 0.05:
						c = c.darkened(0.25)
					# oil and tyre marks where the engines came and went
					for tx: float in [4.4, 6.0, 10.6, 12.2]:
						if absf(p.x - tx) < 0.2:
							c = c.darkened(0.12 * (0.5 + fv))
				"sidewalk":
					c = CONCRETE.lerp(CONCRETE_D, h * 0.5 + nv * 0.3)
					if fmod(p.x + 40.0, 1.5) < 0.04 or fmod(p.y + 40.0, 1.5) < 0.04:
						c = c.darkened(0.22)
					# curbs
					if absf(p.y - 25.45) < 0.12 or absf(p.y - 33.05) < 0.12 or absf(p.x + 2.45) < 0.12:
						c = Color8(0x78, 0x76, 0x6e)
					# grass in the joints and leaves blown into the corners
					if fv > 0.82:
						c = c.lerp(GRASS, 0.35)
				"lot":
					c = ASPHALT.lerp(ASPHALT_L, nv * 0.5)
					if absf(fmod(p.x - 39.0, 2.6)) < 0.08 and p.y > 4.0 and p.y < 9.0:
						c = c.lerp(WHITE, 0.45)
					if absf(fmod(p.x - 39.0, 2.6)) < 0.08 and p.y > 14.0 and p.y < 19.0:
						c = c.lerp(WHITE, 0.45)
					if absf(noise.get_noise_2d(p.x * 2.0, p.y * 2.0)) < 0.02:
						c = c.lerp(GRASS, 0.5)
				"gravel":
					c = GRAVEL.lerp(GRAVEL.darkened(0.25), h).lerp(GRASS, smoothstep(0.65, 0.9, nv) * 0.6)
				_:
					c = GRASS.lerp(GRASS_DRY, smoothstep(0.45, 0.85, nv)).lerp(GRAVEL, smoothstep(0.75, 0.95, fv) * 0.3)
			c = c * (0.9 + 0.2 * h)
			img.set_pixel(i, j, c)
	return img


## The plane (with a hole over the building) as a MeshInstance3D.
static func build() -> MeshInstance3D:
	var img: Image = null
	if FileAccess.file_exists(AssetResolver.override_path("hq/ground")):
		var tex := AssetResolver.get_texture("hq/ground")
		if tex != null:
			img = tex.get_image()
	if img == null or img.get_width() < 8:
		img = paint()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := L.OUTSIDE_Y
	var far := 400.0
	var b := L.BLD
	# eight rectangles around the footprint, out to the horizon
	var xs := [-far, b.position.x, b.end.x, far]
	var zs := [-far, b.position.y, b.end.y, far]
	for zi in 3:
		for xi in 3:
			if xi == 1 and zi == 1:
				continue
			var a := Vector3(xs[xi], y, zs[zi])
			var c := Vector3(xs[xi + 1], y, zs[zi + 1])
			st.set_normal(Vector3.UP)
			for v: Vector3 in [a, Vector3(c.x, y, a.z), c, a, c, Vector3(a.x, y, c.z)]:
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://src/voxel/shaders/voxel_ground.gdshader")
	m.set_shader_parameter("ground_tex", ImageTexture.create_from_image(img))
	m.set_shader_parameter("img_size", SIZE)
	m.set_shader_parameter("img_origin", ORIGIN)
	m.set_shader_parameter("far_color", Color(0.2, 0.21, 0.16))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
