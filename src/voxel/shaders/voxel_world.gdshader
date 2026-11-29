// The Architects (M001): static world voxels (house, shed, porch, fences).
// Based on Crusoe's voxel_model shader (greedy-meshed faces; per-voxel jitter
// and bevel from UV2; baked AO in COLOR.a) plus SirensWentQuiet's cutaway
// idea: inside `cut_box` (xz rect) everything above `cut_y` is not drawn
// (shadows still are), and looking into a cut wall shows a dark section.
shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform float bevel = 0.22;
uniform float jitter = 0.07;
uniform float cut_y = 100.0;
uniform vec4 cut_box = vec4(0.0, 0.0, 0.0, 0.0);   // x0, z0, x1, z1
uniform vec3 section_color : source_color = vec3(0.07, 0.065, 0.06);

varying vec3 wpos;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (!IN_SHADOW_PASS && wpos.y > cut_y && wpos.x > cut_box.x && wpos.x < cut_box.z && wpos.z > cut_box.y && wpos.z < cut_box.w) {
		discard;
	}
	if (!FRONT_FACING) {
		ALBEDO = section_color;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	} else {
		vec3 c = to_linear(COLOR.rgb);
		float kind = UV.x;
		float rnd = hash13(vec3(floor(UV2), UV.y));
		c *= 1.0 + (rnd - 0.5) * 2.0 * jitter;
		vec2 fc = fract(UV2);
		vec2 e2 = min(fc, 1.0 - fc);
		float edge = min(e2.x, e2.y);
		float px = length(fwidth(UV2));
		float show = 1.0 - smoothstep(0.15, 0.5, px);
		c *= 1.0 - bevel * show * (1.0 - smoothstep(0.0, 0.12, edge));
		ALBEDO = c;
		AO = COLOR.a;
		AO_LIGHT_AFFECT = 0.55;
		ROUGHNESS = kind > 3.5 ? 0.35 : 0.88;
		SPECULAR = kind > 3.5 ? 0.5 : 0.28;
	}
}
