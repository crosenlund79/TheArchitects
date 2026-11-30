// M002 town map: the terrain columns (adapted from SWQ's map_surface).
// Vertex colour (sRGB) is the albedo, COLOR.a baked AO, UV.y = 1 draws
// faint edges between columns and height steps and strata on the sides.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_schlick_ggx;

#include "res://src/town/shaders/town_common.gdshaderinc"

uniform float bevel = 0.14;
uniform vec3 cell = vec3(5.0, 0.5, 5.0);
// M002: places that matter get a soft amber ring on the ground (the
// station, the farmhouse of M001); after SWQ's selection ring
uniform vec3 mark_a = vec3(-9999.0, 0.0, 0.0);
uniform vec3 mark_b = vec3(-9999.0, 0.0, 0.0);
uniform float mark_radius = 34.0;
uniform vec3 mark_color : source_color = vec3(0.95, 0.62, 0.22);

varying vec3 v_world;
varying vec3 v_nrm;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = to_linear(COLOR.rgb);
	vec3 q = v_world / cell;
	if (UV.y > 0.5) {
		vec3 f = fract(q);
		vec3 an = abs(v_nrm);
		vec2 uvf = an.x > 0.5 ? f.yz : (an.y > 0.5 ? f.xz : f.xy);
		vec2 e = min(uvf, 1.0 - uvf);
		float px = length(fwidth(q));
		float show = 1.0 - smoothstep(0.1, 0.45, px);
		c *= 1.0 - bevel * show * (1.0 - smoothstep(0.0, 0.07, min(e.x, e.y)));
		if (an.y < 0.5) {
			float layer = floor(v_world.y / cell.y + 0.001);
			c *= 0.93 + 0.12 * fract(sin(layer * 12.9898 + floor(v_world.x * 0.05) * 3.1) * 43758.5453);
		}
	}
	// fine grain on the ground when close (grass tufts, gravel)
	float g = fract(sin(dot(floor(v_world.xz * 2.0), vec2(12.9898, 78.233))) * 43758.5453);
	float gpx = length(fwidth(v_world.xz * 2.0));
	c *= 1.0 + (g - 0.5) * 0.12 * (1.0 - smoothstep(0.3, 1.0, gpx));
	c *= 1.0 - cloud_shadow_at(v_world);
	vec3 em = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		vec3 m = i == 0 ? mark_a : mark_b;
		float d = length(v_world.xz - m.xz);
		float ring = smoothstep(mark_radius - 3.0, mark_radius - 0.5, d) * (1.0 - smoothstep(mark_radius - 0.5, mark_radius + 1.5, d));
		float pulse = 0.75 + 0.25 * sin(TIME * 1.6);
		em += mark_color * ring * pulse * mix(0.35, 1.2, night) * step(0.5, v_nrm.y);
	}
	float fk = edge_fog_at(v_world);
	ALBEDO = c * (1.0 - fk);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = 0.94;
	SPECULAR = 0.2;
	EMISSION = em * (1.0 - fk) + fog_color * fk;
}
