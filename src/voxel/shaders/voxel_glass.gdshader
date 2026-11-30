// The Architects (M001): window glass for greedy-meshed voxels. Adapted from
// SirensWentQuiet's voxel_glass shader: tinted, reflective at grazing angles,
// follows the world cutaway (cut_y / cut_box, see voxel_world.gdshader).
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_schlick_ggx;

uniform float cut_y = 100.0;
uniform bool cut_shadows = false;   // M002: day cutaways let the sun into the rooms
uniform vec4 cut_box = vec4(0.0, 0.0, 0.0, 0.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (wpos.y > cut_y && wpos.x > cut_box.x && wpos.x < cut_box.z && wpos.z > cut_box.y && wpos.z < cut_box.w) {
		discard;
	}
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * 0.5;
	ROUGHNESS = 0.06;
	SPECULAR = 0.9;
	ALPHA = clamp(0.22 + fres * 0.55, 0.0, 0.85);
}
