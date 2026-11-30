// The Architects (M001): static world voxels (house, shed, porch, fences).
// Based on Crusoe's voxel_model shader (greedy-meshed faces; per-voxel jitter
// and bevel from UV2; baked AO in COLOR.a) plus SirensWentQuiet's cutaway
// idea: inside `cut_box` (xz rect) everything above `cut_y` is not drawn
// (shadows still are), and looking into a cut wall shows a dark section.
shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, specular_schlick_ggx;

#include "res://src/voxel/shaders/indoor.gdshaderinc"

uniform float bevel = 0.12;
uniform float jitter = 0.07;
uniform float cut_y = 100.0;
uniform bool cut_shadows = false;   // M002: day cutaways let the sun into the rooms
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
	if ((!IN_SHADOW_PASS || cut_shadows) && wpos.y > cut_y && wpos.x > cut_box.x && wpos.x < cut_box.z && wpos.z > cut_box.y && wpos.z < cut_box.w) {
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
		float rough = 0.88;
		float spec = 0.28;
		float metal = 0.0;
		float bev = bevel;
		if (kind < 1.5) {
			// paint (walls, trim): soft mottling, almost no grain
			c *= 0.97 + 0.06 * vnoise(wpos * 1.7);
			rough = 0.86; spec = 0.3; bev *= 0.35;
		} else if (kind < 2.5) {
			// wood (floors, deck, fences): fine grain streaks along the boards
			vec3 an = abs(NORMAL);
			float along = dot(wpos, vec3(1.0, 0.0, 0.35));
			float grain = vnoise(vec3(along * 1.5, wpos.y * 30.0, wpos.z * 30.0 + wpos.x * 4.0));
			c *= 0.9 + 0.2 * grain;
			rough = 0.72; spec = 0.32;
		} else if (kind < 3.5) {
			// lino / ceramic tiles: smooth and a little glossy
			rough = 0.32; spec = 0.5; bev *= 0.6;
		} else if (kind < 4.5) {
			// sheet metal
			rough = 0.42; spec = 0.5; metal = 0.35;
		} else if (kind < 6.5) {
			// concrete / stone: speckled, very rough
			c *= 0.88 + 0.12 * vnoise(wpos * 9.0) + 0.06 * (vhash(floor(wpos * 40.0)) - 0.5);
			rough = 0.97; spec = 0.12;
		} else if (kind < 7.5) {
			// roofing felt / shingles: rough, granular
			c *= 0.92 + 0.12 * vhash(floor(wpos * 25.0));
			rough = 0.95; spec = 0.15;
		} else if (kind < 8.5) {
			// glass shards on a floor: glinting
			rough = 0.08; spec = 0.9;
		} else if (kind > 9.5) {
			// M002 brick: courses and mortar drawn at real brick scale
			// (0.225 x 0.075 m, stretcher bond), each brick its own tone;
			// fades to the mean colour where the pattern would alias
			vec3 wn = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
			float along = wn.x > wn.z ? wpos.z : wpos.x;
			float course = floor(wpos.y / 0.075);
			float u = along / 0.225 + 0.5 * mod(course, 2.0);
			float bi = floor(u);
			vec2 f = vec2(fract(u), fract(wpos.y / 0.075));
			float mortar = (1.0 - step(0.05, f.x) * step(f.x, 0.97)) + (1.0 - step(0.14, f.y));
			float bpx = length(fwidth(vec2(u, wpos.y / 0.075)));
			float detail = 1.0 - smoothstep(0.25, 0.7, bpx);
			float tone = vhash(vec3(bi, course, floor(dot(wpos, wn) * 3.0)));
			vec3 brick = c * (0.82 + 0.3 * tone) * (0.94 + 0.12 * vnoise(wpos * 14.0));
			vec3 mort = mix(c, vec3(0.42, 0.4, 0.37), 0.75);
			if (wn.y > 0.7) {
				mortar = 0.0;   // copings and sills: no bond on top faces
			}
			c = mix(c * 0.97, mix(brick, mort, clamp(mortar, 0.0, 1.0)), detail);
			rough = 0.93; spec = 0.16; bev *= 0.3;
		} else {
			// soil: damp, uneven
			c *= 0.8 + 0.3 * vnoise(wpos * 6.0);
			rough = 0.98; spec = 0.1;
		}
		c *= 1.0 - bev * show * (1.0 - smoothstep(0.0, 0.12, edge));
		ALBEDO = c;
		float ind = indoor_factor(wpos);
		AO = COLOR.a * ind;
		AO_LIGHT_AFFECT = 0.55 * mix(1.0, 0.2, 1.0 - ind);
		ROUGHNESS = rough;
		SPECULAR = spec;
		METALLIC = metal;
	}
}
