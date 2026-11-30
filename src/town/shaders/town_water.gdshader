// M002 town map water: the river, Wren Lake, the mill pond. Adapted from
// SWQ's map_water (without its ice). COLOR.r depth, COLOR.g shore (foam),
// COLOR.b = 1 for the lake; UV.y = 1 on falls (a weir, the mill race).
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_schlick_ggx;

#include "res://src/town/shaders/town_common.gdshaderinc"

uniform vec3 shallow : source_color = vec3(0.34, 0.42, 0.4);
uniform vec3 deep : source_color = vec3(0.12, 0.19, 0.22);
uniform vec3 river : source_color = vec3(0.26, 0.33, 0.32);
uniform vec3 foam : source_color = vec3(0.78, 0.8, 0.78);
uniform float shimmer = 0.7;

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world.xz;
	float t = TIME;
	float depth = COLOR.r;
	float shore = COLOR.g;
	float lake = COLOR.b;
	vec3 c = mix(mix(shallow, river, 1.0 - lake), deep, smoothstep(0.05, 1.0, depth));
	float n1 = texture(cloud_tex, p / 90.0 + vec2(t * 0.004, t * 0.003)).r;
	float n2 = texture(cloud_tex, p / 55.0 - vec2(t * 0.003, -t * 0.005)).r;
	float r1 = texture(cloud_tex, p / 9.0 + vec2(t * 0.02, t * 0.013)).r;
	float r2 = texture(cloud_tex, p / 6.0 - vec2(t * 0.015, -t * 0.022)).r;
	vec3 nrm = normalize(vec3((r1 - 0.5) * 0.25, 1.0, (r2 - 0.5) * 0.25));
	float f = shore * smoothstep(0.45, 0.75, n1 * 0.7 + n2 * 0.3 + 0.15 * sin(t * 1.1 + p.x * 0.2 + p.y * 0.13));
	if (UV.y > 0.5) {
		float s = texture(cloud_tex, vec2(p.x * 0.1 + p.y * 0.1, v_world.y * 0.5 + t * 0.9) * 0.35).r;
		f = 0.45 + 0.55 * smoothstep(0.35, 0.6, s);
		nrm = vec3(0.0, 1.0, 0.0);
	}
	c = mix(c, foam, clamp(f, 0.0, 1.0) * 0.6);
	c *= 1.0 - cloud_shadow_at(v_world);
	float band = smoothstep(0.5, 0.66, n1 * 0.55 + n2 * 0.45);
	c += vec3(0.02, 0.025, 0.028) * band * shimmer * (1.0 - night * 0.8);
	float fk = edge_fog_at(v_world);
	NORMAL = (VIEW_MATRIX * vec4(nrm, 0.0)).xyz;
	ALBEDO = c * (1.0 - fk);
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	EMISSION = fog_color * fk;
}
