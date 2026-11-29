// The Architects (M001): the ground. Adapted from SirensWentQuiet's
// voxel_ground shader: one texel per 0.1 m cell over the map (nearest
// filtering keeps the voxel grain), and beyond it a forest-floor swatch that
// darkens into the distance. A faint per-texel height bevel keeps it from
// reading as a flat plane.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D ground_tex : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec2 img_size = vec2(44.0, 44.0);
uniform vec3 far_color : source_color = vec3(0.16, 0.17, 0.13);

varying vec3 wpos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz / img_size;
	vec3 c;
	if (uv.x >= 0.0 && uv.y >= 0.0 && uv.x < 1.0 && uv.y < 1.0) {
		c = texture(ground_tex, uv).rgb;
	} else {
		vec2 cell = floor(wpos.xz / 0.1);
		float h = hash12(cell);
		float h2 = hash12(floor(wpos.xz / 0.7));
		c = far_color * (0.8 + 0.35 * h) * (0.85 + 0.3 * h2);
		vec2 d = max(max(-wpos.xz, wpos.xz - img_size), vec2(0.0));
		c *= mix(1.0, 0.35, clamp(length(d) / 30.0, 0.0, 1.0));
	}
	// voxel grain: darken texel edges a touch (fades out when far)
	vec2 f = fract(wpos.xz / 0.1);
	vec2 e = min(f, 1.0 - f);
	float px = length(fwidth(wpos.xz / 0.1));
	c *= 1.0 - 0.12 * (1.0 - smoothstep(0.15, 0.5, px)) * (1.0 - smoothstep(0.0, 0.12, min(e.x, e.y)));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
