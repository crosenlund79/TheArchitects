// M002: indicator lamps on the consoles and racks (one MultiMesh). Each
// instance's colour is its lamp colour; INSTANCE_CUSTOM = (phase, rate,
// duty, steady): steady lamps glow, the others blink at their own pace.
shader_type spatial;
render_mode unshaded;

varying vec4 info;
varying vec3 lamp;

void vertex() {
	info = INSTANCE_CUSTOM;
	lamp = COLOR.rgb;
}

void fragment() {
	float on = step(fract(TIME * info.y + info.x), info.z);
	on = max(on, info.w);
	ALBEDO = vec3(0.0);
	EMISSION = lamp * mix(0.08, 3.0, on);
}
