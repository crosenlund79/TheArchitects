// M003: the main menu's background. Charcoal; the faint contour lines of a
// survey map drifting very slowly; an oscilloscope trace low across the
// screen that now and then keys a short burst; scanlines, grain, a vignette.
shader_type canvas_item;

uniform vec3 charcoal : source_color = vec3(0.125, 0.145, 0.129);
uniform vec3 sage : source_color = vec3(0.537, 0.612, 0.525);
uniform vec3 red : source_color = vec3(0.592, 0.341, 0.298);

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * n21(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 p = vec2(uv.x * aspect, uv.y);
	float t = TIME;
	vec3 c = charcoal;
	// survey contours
	float h = fbm(p * 2.2 + vec2(t * 0.004, -t * 0.002));
	float lines = abs(fract(h * 14.0) - 0.5);
	float w = fwidth(h * 14.0);
	float contour = 1.0 - smoothstep(0.0, w * 1.4, lines);
	c = mix(c, sage, contour * 0.055);
	// the trace
	float y0 = 0.78;
	float burst_c = fract(t * 0.045) * 1.6 - 0.3;
	float env = exp(-pow((uv.x - burst_c) * 7.0, 2.0));
	float key = step(0.34, fract(uv.x * 38.0 - t * 2.0));
	float wave = y0 + 0.004 * sin(uv.x * 90.0 + t * 3.0) + 0.002 * sin(uv.x * 260.0 - t * 7.0) + 0.035 * sin(uv.x * 420.0 - t * 30.0) * env * key;
	float d = abs(uv.y - wave);
	float trace = exp(-d * 900.0) + 0.25 * exp(-d * 120.0);
	c += sage * trace * 0.35 * smoothstep(0.0, 0.1, uv.x) * smoothstep(1.0, 0.9, uv.x);
	c += red * exp(-length(vec2((uv.x - burst_c) * aspect, uv.y - (y0 - 0.06))) * 220.0) * step(0.05, burst_c) * step(burst_c, 0.95) * 0.8;
	// scanlines, grain, vignette
	c *= 0.97 + 0.03 * sin(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y * 1.6);
	c += (h21(SCREEN_UV / SCREEN_PIXEL_SIZE + fract(t) * 100.0) - 0.5) * 0.018;
	float vig = smoothstep(1.25, 0.35, length((uv - vec2(0.42, 0.5)) * vec2(aspect, 1.0) * 0.9));
	c *= mix(0.55, 1.0, vig);
	COLOR = vec4(c, 1.0);
}
