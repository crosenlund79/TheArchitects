// M002 town map: buildings, trees and street furniture (MultiMesh voxel
// models at 0.5 m). Vertex colour is the albedo, COLOR.a baked AO, UV.x the
// voxel kind: 1 painted wall (takes the instance tint), 2 foliage (takes the
// tint, sways a little), 3 bare material, 4 glossy (metal, glass), 5
// window (lit at night, per window and instance), 6 lamp (always glows at
// night), 7 beacon (blinks). INSTANCE_CUSTOM = (tint rgb, light seed).
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_schlick_ggx;

#include "res://src/town/shaders/town_common.gdshaderinc"

uniform vec3 window_light : source_color = vec3(1.0, 0.7, 0.4);
uniform float window_energy = 2.6;
uniform float lit_share = 0.45;
uniform float sway = 0.0;

varying vec3 v_world;
varying vec4 v_custom;
varying float v_kind;
varying vec3 v_local;

void vertex() {
	v_custom = INSTANCE_CUSTOM;
	v_kind = UV.x;
	v_local = VERTEX;
	if (sway > 0.0 && UV.x > 1.5 && UV.x < 2.5) {
		vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float w = sin(TIME * 0.9 + o.x * 0.05 + o.z * 0.07) * sway * max(VERTEX.y, 0.0);
		VERTEX.x += w;
	}
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float h31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec3 c = to_linear(COLOR.rgb);
	float k = v_kind;
	vec3 em = vec3(0.0);
	float rough = 0.9;
	float spec = 0.2;
	if (k < 1.5 || (k > 1.5 && k < 2.5)) {
		c *= mix(vec3(1.0), v_custom.rgb * 2.0, 0.85);
	} else if (k > 3.5 && k < 4.5) {
		rough = 0.4;
		spec = 0.45;
	} else if (k > 4.5 && k < 5.5) {
		// a window: dark glass by day; at night some rooms are lit
		rough = 0.25;
		spec = 0.6;
		c *= 0.7;
		float lit = step(h31(floor(v_local * 0.5) + v_custom.a * 97.0), lit_share + 0.4 * step(0.98, v_custom.a));
		em = window_light * window_energy * lit * night * (0.75 + 0.25 * h31(floor(v_local) + 3.0));
	} else if (k > 5.5 && k < 6.5) {
		em = vec3(1.0, 0.68, 0.36) * 3.5 * night;
	} else if (k > 6.5) {
		em = vec3(1.0, 0.15, 0.1) * 6.0 * step(0.5, fract(TIME * 0.5 + v_custom.a));
	}
	c *= 1.0 - cloud_shadow_at(v_world);
	float fk = edge_fog_at(v_world);
	ALBEDO = c * (1.0 - fk);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = em * (1.0 - fk) + fog_color * fk;
}
