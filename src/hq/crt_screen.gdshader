// M002: an old CRT or oscilloscope face in the Listening Room. Cosmetic
// patterns only: 0 oscilloscope trace, 1 spectrum waterfall (with the
// signal: a narrow carrier that keys a slow, regular pattern), 2 scrolling
// text log, 3 sweep display, 4 spectrum bars. Phosphor colour per screen;
// barrel curve, scanlines, flicker and a vignette.
shader_type spatial;
render_mode unshaded, cull_back;

uniform int mode = 0;
uniform vec3 tint : source_color = vec3(0.35, 1.0, 0.5);
uniform float seed = 0.0;
uniform float bright = 2.2;
uniform float lines = 120.0;

float h21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float n21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

// the signal: on for a few seconds, then quiet; keys a regular pattern
float keyed(float t) {
	float cycle = mod(t, 23.0);
	float on = step(cycle, 9.0);
	float bit = step(0.5, fract(t * 1.3)) * step(0.3, h21(vec2(floor(t * 1.3), 7.0)));
	return on * mix(0.35, 1.0, bit);
}

void fragment() {
	vec2 uv = vec2(UV.x, UV.y);
	vec2 c = uv * 2.0 - 1.0;
	c *= 1.0 + 0.07 * dot(c, c);
	uv = c * 0.5 + 0.5;
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float t = TIME + seed * 17.0;
	float v = 0.0;
	if (mode == 0) {
		float y = 0.5 + 0.22 * sin(uv.x * 11.0 + t * 2.7) * sin(t * 0.6 + uv.x * 2.3);
		y += 0.05 * (n21(vec2(uv.x * 60.0, t * 8.0)) - 0.5);
		y += 0.18 * keyed(t) * sin(uv.x * 90.0 + t * 20.0) * exp(-pow((uv.x - 0.6) * 5.0, 2.0));
		v = exp(-abs(uv.y - y) * 70.0) * 1.2;
		vec2 g = abs(fract(uv * vec2(10.0, 8.0)) - 0.5);
		v += 0.12 * (step(0.47, g.x) + step(0.47, g.y));
	} else if (mode == 1) {
		float row = floor((uv.y + t * 0.08) * 70.0);
		float col = uv.x * 160.0;
		float noise = n21(vec2(col * 0.5, row * 0.9));
		v = 0.25 * noise * noise;
		float sig = exp(-pow((uv.x - 0.618) * 120.0, 2.0)) * keyed(t + uv.y * 12.5);
		v += 1.3 * sig;
		v += 0.4 * exp(-pow((uv.x - 0.3 - 0.02 * sin(row * 0.3)) * 60.0, 2.0)) * 0.5;
		v = clamp(v, 0.0, 1.6);
	} else if (mode == 2) {
		float row = floor(uv.y * 18.0 + t * 0.7);
		float ch = floor(uv.x * 42.0);
		float len = 10.0 + 30.0 * h21(vec2(row, seed));
		vec2 cell = fract(vec2(uv.x * 42.0, uv.y * 18.0 + t * 0.7));
		float glyph = step(0.2, cell.x) * step(cell.x, 0.8) * step(0.25, cell.y) * step(cell.y, 0.8);
		glyph *= step(0.35, h21(vec2(ch, row) + floor(cell * 3.0)));
		v = glyph * step(ch, len) * 0.9;
		if (h21(vec2(row, 3.0)) > 0.85) {
			v *= 1.6;
		}
	} else if (mode == 3) {
		vec2 p = (uv - 0.5) * 2.0;
		float a = atan(p.y, p.x);
		float r = length(p);
		float sweep = mod(t * 1.2, 6.2832) - 3.1416;
		float d = mod(sweep - a + 6.2832, 6.2832);
		v = exp(-d * 2.5) * 0.7 * step(r, 0.95);
		v += 0.15 * step(abs(fract(r * 4.0) - 0.5), 0.02);
		vec2 blip = vec2(0.42, -0.31);
		v += 1.4 * exp(-length(p - blip) * 40.0) * exp(-mod(sweep - atan(blip.y, blip.x) + 6.2832, 6.2832) * 0.6);
	} else {
		float bar = floor(uv.x * 32.0);
		float hgt = 0.15 + 0.5 * n21(vec2(bar * 0.7, t * 3.0));
		hgt += 0.5 * keyed(t) * exp(-pow((bar - 20.0) * 0.6, 2.0));
		v = step(1.0 - uv.y, hgt) * step(0.15, fract(uv.x * 32.0)) * 0.9;
	}
	v *= 0.78 + 0.22 * sin(uv.y * lines * 3.1416);
	v *= 0.96 + 0.04 * sin(t * 57.0);
	float vig = smoothstep(1.25, 0.55, length(c));
	vec3 col = tint * (v * bright + 0.05) * vig * inside;
	ALBEDO = vec3(0.0);
	EMISSION = col;
}
