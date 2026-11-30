// The Architects (visual pass): selectively smoothed voxel models (props,
// vehicles, vegetation, the creature) from SelectiveMesher (variant E).
// UV.x = sharpness (0 smooth .. 1 keep crisp facets), UV.y = material kind
// (1 rigid, 2 leaf, 3 soft, 4 glossy, 5 emissive). COLOR = sRGB colour of
// the quad's own voxel + AO in alpha. Keeps voxel_model's features: wind
// sway for leaves, trees dissolving between camera and focus, `emit` for
// lamps, `shake` / `fade` for hits. Matte by default.
shader_type spatial;
render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;

#include "res://src/voxel/shaders/indoor.gdshaderinc"

global uniform float wind_strength;
global uniform vec2 wind_dir;
global uniform vec3 view_eye;
global uniform vec3 view_focus;

uniform float bend = 0.0;
uniform float flutter = 0.0;
uniform float see_through = 0.0;
uniform float facet = 0.9;          // how far sharp parts use the flat facet normal
uniform float jitter = 0.05;        // a little per-face value variation

instance uniform float shake = 0.0;
instance uniform float fade = 1.0;
instance uniform float emit = 0.0;
uniform vec3 emit_color : source_color = vec3(1.0, 0.78, 0.5);

varying vec3 wpos;
varying float v_kind;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[y * 4 + x]) + 0.5) / 16.0;
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void vertex() {
	v_kind = UV.y;
	float leaf = step(1.5, UV.y) * step(UV.y, 2.5);
	if (bend > 0.0 || flutter > 0.0) {
		vec3 o = MODEL_MATRIX[3].xyz;
		float ph = o.x * 0.37 + o.z * 0.23;
		float w = clamp(wind_strength, 0.0, 1.4);
		float h = max(VERTEX.y, 0.0);
		vec3 wd = (inverse(MODEL_MATRIX) * vec4(wind_dir.x, 0.0, wind_dir.y, 0.0)).xyz;
		vec2 wdir = normalize(wd.xz + vec2(0.0001));
		float gust = 0.55 + 0.45 * sin(TIME * (0.6 + w * 0.9) + ph) + 0.2 * sin(TIME * 2.3 + ph * 1.7);
		VERTEX.xz += wdir * (0.08 + w * w) * gust * bend * h * h;
		float fl = flutter * (0.15 + w * 1.2) * leaf;
		VERTEX += vec3(sin(TIME * 7.1 + VERTEX.x * 4.0 + ph), sin(TIME * 8.3 + VERTEX.z * 4.0) * 0.6, cos(TIME * 7.7 + VERTEX.y * 4.0 + ph)) * fl;
	}
	if (shake > 0.0) {
		VERTEX.xz += vec2(sin(TIME * 38.0), cos(TIME * 31.0)) * shake * 0.04;
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	if (fade < 0.99 && bayer4(FRAGCOORD.xy) > fade) {
		discard;
	}
	vec3 c = to_linear(COLOR.rgb);
	// per-face value variation (the merged models lost the per-voxel grain)
	c *= 1.0 + (hash13(floor(wpos * 20.0)) - 0.5) * 2.0 * jitter;
	bool leafy = v_kind > 1.5 && v_kind < 2.5;
	bool soft = v_kind > 2.5 && v_kind < 3.5;
	bool glossy = v_kind > 3.5 && v_kind < 4.5;
	// wood: rigid surfaces in brown hues get fine grain
	float maxc = max(COLOR.r, max(COLOR.g, COLOR.b));
	float minc = min(COLOR.r, min(COLOR.g, COLOR.b));
	bool woody = !leafy && !soft && !glossy && v_kind < 1.5 && COLOR.r > COLOR.g && COLOR.g > COLOR.b && (maxc - minc) > 0.08;
	float rough = 0.9;
	float spec = 0.18;
	if (woody) {
		float g = vnoise(vec3(dot(wpos, vec3(1.0, 0.2, 0.7)) * 2.0, wpos.y * 35.0, wpos.z * 35.0 - wpos.x * 20.0));
		c *= 0.88 + 0.22 * g;
		rough = 0.7; spec = 0.3;
	} else if (soft) {
		// fabric: a soft woven variation and no hard highlight
		c *= 0.95 + 0.08 * vnoise(wpos * 60.0);
		rough = 1.0; spec = 0.08;
		RIM = 0.1;
		RIM_TINT = 0.9;
	} else if (glossy) {
		rough = 0.38; spec = 0.5;
	} else if (leafy) {
		rough = 0.85; spec = 0.25;
	}
	ALBEDO = c;
	float ind = indoor_factor(wpos);
	AO = COLOR.a * ind;
	AO_LIGHT_AFFECT = 0.35 * mix(1.0, 0.2, 1.0 - ind);
	vec3 sn = normalize(NORMAL);
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(fn, sn) < 0.0) fn = -fn;
	vec3 nn = normalize(mix(sn, fn, clamp(UV.x, 0.0, 1.0) * facet));
	float nv = dot(nn, VIEW);
	NORMAL = nv < 0.08 ? normalize(nn + VIEW * (0.08 - nv)) : nn;
	ROUGHNESS = rough;
	SPECULAR = spec;
	if (leafy) {
		BACKLIGHT = c * 0.5;
	}
	if (v_kind > 4.5 && v_kind < 5.5) {
		EMISSION = mix(c, emit_color, 0.6) * emit;
	}
}
