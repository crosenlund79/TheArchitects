// The Architects (M001): copied from Crusoe; adds emissive voxels (UV.x = 5)
// that glow by the instance uniform `emit` (lamp shades, bulbs, eyes).
// Crusoe: voxel models (vegetation, wreckage, props, characters). Based on
// VoxelRacing's voxel_model shader: sRGB vertex colour -> linear, baked
// vertex AO, a bevel per voxel face that fades out with distance, wind sway.
// Crusoe additions: sway and leaf flutter driven by the shared weather
// (global wind_strength / wind_dir), back-lit translucent leaves, and a
// `shake` instance uniform for hit reactions.
// UV.x = model material id (1 rigid, 2 leaf, 3 flower/soft, 4 wet/glossy),
// UV.y = face layer, UV2 = face coordinates in voxel units (the greedy
// mesher merges faces, so the per-voxel jitter and bevel come from these).
shader_type spatial;
render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;

#include "res://src/voxel/shaders/indoor.gdshaderinc"

global uniform float wind_strength;
global uniform vec2 wind_dir;
// The Architects: trees between the camera and its focus dissolve
global uniform vec3 view_eye;
global uniform vec3 view_focus;
uniform float see_through = 0.0;
varying vec3 wpos;

uniform float bevel = 0.2;
uniform float jitter = 0.08;
// sway displacement (m) per metre^2 of height at full wind
uniform float bend = 0.0;
// flutter amplitude (m) of leaf voxels at full wind
uniform float flutter = 0.0;
// fronds: extra up/down flap per metre^2 of distance from the trunk axis
uniform float flap = 0.0;
uniform vec3 axis_top = vec3(0.0, 0.0, 0.0);

instance uniform float shake = 0.0;
instance uniform float fade = 1.0;
instance uniform float emit = 0.0;
uniform vec3 emit_color : source_color = vec3(1.0, 0.78, 0.5);

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float ph = o.x * 0.37 + o.z * 0.23;
	float w = clamp(wind_strength, 0.0, 1.4);
	float t = TIME;
	float h = max(VERTEX.y, 0.0);
	float leaf = step(1.5, UV.x) * step(UV.x, 3.5);
	// wind in model space
	vec3 wd = (inverse(MODEL_MATRIX) * vec4(wind_dir.x, 0.0, wind_dir.y, 0.0)).xyz;
	vec2 wdir = normalize(wd.xz + vec2(0.0001));
	float gust = 0.55 + 0.45 * sin(t * (0.6 + w * 0.9) + ph) + 0.2 * sin(t * 2.3 + ph * 1.7);
	float push = (0.08 + w * w * 1.0) * gust;
	vec2 b = wdir * push * bend * h * h;
	// a little cross-wind wobble so it never looks rigid
	b += vec2(-wdir.y, wdir.x) * sin(t * 1.3 + ph) * bend * h * h * 0.15 * (0.2 + w);
	VERTEX.xz += b;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (flap > 0.0) {
		vec2 r = VERTEX.xz - axis_top.xz;
		float rr = dot(r, r);
		VERTEX.y += sin(t * (1.6 + w * 2.5) + ph + rr * 0.08) * flap * rr * (0.15 + w * 0.9) * leaf;
		VERTEX.xz += wdir * flap * rr * w * w * 0.5 * leaf;
	}
	float fl = flutter * (0.15 + w * 1.2) * leaf;
	VERTEX += vec3(sin(t * 7.1 + VERTEX.x * 4.0 + ph), sin(t * 8.3 + VERTEX.z * 4.0) * 0.6, cos(t * 7.7 + VERTEX.y * 4.0 + ph)) * fl;
	if (shake > 0.0) {
		VERTEX.xz += vec2(sin(t * 38.0), cos(t * 31.0)) * shake * 0.04 * (0.3 + h * 0.15);
	}
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[y * 4 + x]) + 0.5) / 16.0;
}

void fragment() {
	if (see_through > 0.5 && !IN_SHADOW_PASS) {
		vec3 a = view_focus + vec3(0.0, 1.0, 0.0);
		vec3 ab = view_eye - a;
		float t = clamp(dot(wpos - a, ab) / dot(ab, ab), 0.0, 1.0);
		float d = length(wpos - (a + ab * t));
		float k = smoothstep(4.5, 2.5, d) * step(0.06, t) * smoothstep(0.8, 2.0, wpos.y - view_focus.y);
		if (bayer4(FRAGCOORD.xy) < k * 0.92) {
			discard;
		}
	}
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
	float ind = indoor_factor(wpos);
	AO = COLOR.a * ind;
	AO_LIGHT_AFFECT = 0.5 * mix(1.0, 0.2, 1.0 - ind);
	bool is_leaf = kind > 1.5 && kind < 3.5;
	ROUGHNESS = is_leaf ? 0.55 : (kind > 3.5 ? 0.3 : 0.85);
	SPECULAR = is_leaf ? 0.45 : 0.3;
	if (kind > 4.5 && kind < 5.5) {
		EMISSION = mix(c, emit_color, 0.6) * emit;
	}
	if (is_leaf) {
		BACKLIGHT = c * 0.6;
	}
	if (fade < 0.99) {
		// dissolve (harvested plants, fading props)
		if (rnd > fade) discard;
	}
}
