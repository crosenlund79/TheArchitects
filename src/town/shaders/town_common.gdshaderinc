// M002 town map: shared by its surface, building and water shaders. Adapted
// from SirensWentQuiet's map_common (exp013): one drifting cloud field
// darkens the ground (cloud shadows shifted along the sun), and the region
// dissolves into fog at its edge. Scaled to metres (the town map is 1:1).

uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 cloud_offset = vec2(0.0);
uniform float cloud_scale = 1400.0;
uniform float cloud_cover = 0.6;
uniform float cloud_softness = 0.08;
uniform float cloud_y = 600.0;
uniform vec2 sun_shift = vec2(0.35, 0.55);
uniform float cloud_shadow = 0.3;
uniform vec2 region_size = vec2(3000.0, 2400.0);
uniform float edge_width = 160.0;
uniform vec3 fog_color : source_color = vec3(0.55, 0.57, 0.58);
uniform float night = 0.0;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float cloud_raw(vec2 p) {
	float a = texture(cloud_tex, (p + cloud_offset) / cloud_scale).r;
	float b = texture(cloud_tex, (p + cloud_offset * 1.35 + vec2(370.0, 110.0)) / (cloud_scale * 0.42)).r;
	return a * 0.72 + b * 0.28;
}

float cloud_shadow_at(vec3 w) {
	vec2 p = w.xz + sun_shift * (cloud_y - w.y);
	return smoothstep(cloud_cover - cloud_softness, cloud_cover + cloud_softness, cloud_raw(p)) * cloud_shadow * (1.0 - night);
}

float edge_fog_at(vec3 w) {
	vec2 p = w.xz;
	float d = min(min(p.x, p.y), min(region_size.x - p.x, region_size.y - p.y));
	float n = texture(cloud_tex, p / 520.0 + vec2(0.31, 0.77)).r - 0.5;
	return 1.0 - smoothstep(0.0, edge_width, d + n * 120.0 - 10.0);
}
