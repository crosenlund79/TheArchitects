// The Architects (refinement): shared by the voxel shaders. Inside the
// farmhouse (indoor_min .. indoor_max) the sky's ambient light is mostly
// shut out: AO scales the ambient term only, so rooms with their lamps off
// fall to near-black while lamps, flashlights and moonlight through the
// windows (direct light) still read in full. Returns the ambient factor.
global uniform vec3 indoor_min;
global uniform vec3 indoor_max;
global uniform float indoor_ambient;

float indoor_factor(vec3 p) {
	vec3 a = smoothstep(indoor_min - 0.25, indoor_min + 0.05, p);
	vec3 b = 1.0 - smoothstep(indoor_max - 0.05, indoor_max + 0.25, p);
	float inside = a.x * a.y * a.z * b.x * b.y * b.z;
	return mix(1.0, indoor_ambient, inside);
}

// cheap value noise (material detail)
float vhash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(vhash(i), vhash(i + vec3(1, 0, 0)), f.x), mix(vhash(i + vec3(0, 1, 0)), vhash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(vhash(i + vec3(0, 0, 1)), vhash(i + vec3(1, 0, 1)), f.x), mix(vhash(i + vec3(0, 1, 1)), vhash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
