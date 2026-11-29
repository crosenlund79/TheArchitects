// Smoothing experiment: one shader for all three variants so lighting is
// identical. COLOR = sRGB vertex colour + AO in alpha.
//  mode 0 (A): flat face normals as meshed.
//  mode 1 (C): smooth vertex normals blended with the flat face normal, and
//              a fake bevel: near a convex edge of the voxel face (CUSTOM0.w
//              mask, UV = position on the face) the normal leans toward the
//              edge, so each cube catches light like a rounded block.
//  mode 2 (D): smooth normals of the reconstructed surface.
//  mode 3 (E): selective: UV.x = sharpness; the shared smooth normal is
//              blended toward the flat facet normal where sharp (crisp
//              manufactured edges), and a matte, low-specular material.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, specular_schlick_ggx;

uniform int mode = 0;
uniform float bevel_width = 0.22;      // share of the face that is bevelled
uniform float bevel_tilt = 0.85;       // how far the normal leans at the edge
uniform float smooth_amount = 0.55;    // C: flat (0) .. smooth vertex normal (1)
uniform float roughness = 0.82;

varying vec3 v_flat;
varying vec3 v_u;
varying vec3 v_v;
varying float v_mask;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void vertex() {
	if (mode == 1) {
		vec3 fn = CUSTOM0.xyz;
		vec3 u = abs(fn.x) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
		vec3 v = abs(fn.z) > 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
		v_flat = normalize((MODELVIEW_MATRIX * vec4(fn, 0.0)).xyz);
		v_u = normalize((MODELVIEW_MATRIX * vec4(u, 0.0)).xyz);
		v_v = normalize((MODELVIEW_MATRIX * vec4(v, 0.0)).xyz);
		v_mask = CUSTOM0.w;
	}
}

void fragment() {
	ALBEDO = to_linear(COLOR.rgb);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.45;
	ROUGHNESS = roughness;
	SPECULAR = 0.35;
	if (mode == 3) {
		vec3 sn = normalize(NORMAL);
		vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		if (dot(fn, sn) < 0.0) fn = -fn;
		vec3 nn = normalize(mix(sn, fn, clamp(UV.x, 0.0, 1.0) * 0.9));
		float nv = dot(nn, VIEW);
		NORMAL = nv < 0.08 ? normalize(nn + VIEW * (0.08 - nv)) : nn;
		ROUGHNESS = 0.93;
		SPECULAR = 0.16;
		AO_LIGHT_AFFECT = 0.3;
	}
	if (mode == 2) {
		// interpolated smooth normals can face away from the camera at the
		// silhouette (specular spikes that bloom): keep them facing the viewer
		vec3 nn = normalize(NORMAL);
		float nv = dot(nn, VIEW);
		NORMAL = nv < 0.08 ? normalize(nn + VIEW * (0.08 - nv)) : nn;
	}
	if (mode == 1) {
		int m = int(v_mask + 0.5);
		vec3 n = v_flat;
		float w = bevel_width;
		vec2 f = UV;
		float edge = 1.0;
		if ((m & 1) != 0 && f.x < w) { float k = 1.0 - f.x / w; n -= v_u * k * bevel_tilt; edge = min(edge, f.x / w); }
		if ((m & 2) != 0 && f.x > 1.0 - w) { float k = (f.x - (1.0 - w)) / w; n += v_u * k * bevel_tilt; edge = min(edge, (1.0 - f.x) / w); }
		if ((m & 4) != 0 && f.y < w) { float k = 1.0 - f.y / w; n -= v_v * k * bevel_tilt; edge = min(edge, f.y / w); }
		if ((m & 8) != 0 && f.y > 1.0 - w) { float k = (f.y - (1.0 - w)) / w; n += v_v * k * bevel_tilt; edge = min(edge, (1.0 - f.y) / w); }
		n = normalize(n);
		// blend toward the smooth vertex normal on the flat middle of the face
		NORMAL = normalize(mix(n, normalize(NORMAL), smooth_amount * smoothstep(0.0, 1.0, edge)));
		float nv = dot(NORMAL, VIEW);
		NORMAL = nv < 0.08 ? normalize(NORMAL + VIEW * (0.08 - nv)) : NORMAL;
		// a hint of edge darkening (fades out when voxels get tiny on screen)
		float px = length(fwidth(UV));
		ALBEDO *= 1.0 - 0.12 * (1.0 - edge) * (1.0 - smoothstep(0.25, 0.6, px));
	}
}
