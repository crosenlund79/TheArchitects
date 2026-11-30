// The Architects (M001): the ground. Adapted from SirensWentQuiet's
// voxel_ground shader: one texel per 0.1 m cell over the map (nearest
// filtering keeps the voxel grain), and beyond it a forest-floor swatch that
// darkens into the distance. A faint per-texel height bevel keeps it from
// reading as a flat plane.
shader_type spatial;
render_mode specular_schlick_ggx;

#include "res://src/voxel/shaders/indoor.gdshaderinc"

uniform sampler2D ground_tex : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec2 img_size = vec2(44.0, 44.0);
uniform vec2 img_origin = vec2(0.0, 0.0);   // M002: world xz of the image's corner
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
	vec2 uv = (wpos.xz - img_origin) / img_size;
	vec3 c;
	if (uv.x >= 0.0 && uv.y >= 0.0 && uv.x < 1.0 && uv.y < 1.0) {
		c = texture(ground_tex, uv).rgb;
	} else {
		vec2 cell = floor(wpos.xz / 0.1);
		float h = hash12(cell);
		float h2 = hash12(floor(wpos.xz / 0.7));
		c = far_color * (0.8 + 0.35 * h) * (0.85 + 0.3 * h2);
		vec2 d = max(max(img_origin - wpos.xz, wpos.xz - img_origin - img_size), vec2(0.0));
		c *= mix(1.0, 0.35, clamp(length(d) / 30.0, 0.0, 1.0));
	}
	// voxel grain: darken texel edges a touch (fades out when far)
	vec2 f = fract(wpos.xz / 0.1);
	vec2 e = min(f, 1.0 - f);
	float px = length(fwidth(wpos.xz / 0.1));
	c *= 1.0 - 0.12 * (1.0 - smoothstep(0.15, 0.5, px)) * (1.0 - smoothstep(0.0, 0.12, min(e.x, e.y)));
	ALBEDO = c;
	// refinement: fine relief, stronger in grass than on gravel, so raking
	// light (flashlights, the moon) shows a living surface, not a flat plane
	float green = clamp((c.g - max(c.r, c.b)) * 30.0, 0.0, 1.0);
	float amp = mix(0.35, 0.9, green);
	vec3 q = vec3(wpos.x, 0.0, wpos.z);
	float ee = 0.04;
	float h0 = vnoise(q * 9.0) + 0.5 * vnoise(q * 23.0);
	float hx = vnoise((q + vec3(ee, 0, 0)) * 9.0) + 0.5 * vnoise((q + vec3(ee, 0, 0)) * 23.0);
	float hz = vnoise((q + vec3(0, 0, ee)) * 9.0) + 0.5 * vnoise((q + vec3(0, 0, ee)) * 23.0);
	vec3 nw = normalize(vec3(-(hx - h0) / ee * 0.06 * amp, 1.0, -(hz - h0) / ee * 0.06 * amp));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ROUGHNESS = mix(0.9, 0.98, green);
	SPECULAR = mix(0.2, 0.12, green);
}
