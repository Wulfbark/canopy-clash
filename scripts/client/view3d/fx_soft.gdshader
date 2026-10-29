// Addendum E soft FX quads (Compatibility renderer, no post-processing). Display only.
// Per-instance COLOR (MultiMesh use_colors) and INSTANCE_CUSTOM: x = mode, y = phase/seed, z = param, w = screen angle.
// mode 0 soft radial puff (alpha falls off to 0 at the edge, exponent z), 1 swirl sphere (white-hot core -> c_mid -> c_edge,
// outline rim at rim_alpha), 2 ragged ground decal (outline ragged edge, z = crack count), 3 flame tongue (teardrop, w = angle).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform bool billboard = true;
uniform vec4 rim : source_color = vec4(0.078, 0.047, 0.110, 1.0);
uniform float rim_alpha = 0.4;
uniform vec4 c_core : source_color = vec4(1.0);
uniform vec4 c_mid : source_color = vec4(1.0, 0.824, 0.247, 1.0);
uniform vec4 c_edge : source_color = vec4(1.0, 0.482, 0.227, 1.0);
varying vec4 cust;
varying vec4 icol;
void vertex() {
	cust = INSTANCE_CUSTOM;
	icol = COLOR;
	if (billboard) {
		mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]) * length(MODEL_MATRIX[0].xyz), normalize(INV_VIEW_MATRIX[1]) * length(MODEL_MATRIX[1].xyz), normalize(INV_VIEW_MATRIX[2]) * length(MODEL_MATRIX[2].xyz), MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = VIEW_MATRIX * mw;
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	int mode = int(cust.x + 0.5);
	vec3 c = icol.rgb;
	float a = icol.a;
	if (mode == 0) {
		if (r > 1.0) discard;
		a *= pow(1.0 - r, cust.z > 0.0 ? cust.z : 1.5);
	} else if (mode == 1) {
		float ang = atan(p.y, p.x) + cust.y;
		float sw = r + 0.07 * sin(3.0 * ang + r * 8.0) * r;
		if (sw > 1.0) discard;
		c = sw < 0.34 ? c_core.rgb : (sw < 0.66 ? c_mid.rgb : c_edge.rgb);
		if (sw > 0.88) c = mix(c, rim.rgb, rim_alpha);
		a = 1.0;
	} else if (mode == 2) {
		float ang = atan(p.y, p.x);
		float n = 0.86 + 0.08 * sin(ang * 7.0 + cust.y) + 0.05 * sin(ang * 13.0 + cust.y * 2.3);
		if (r > n) discard;
		if (r > n - 0.12) c = rim.rgb;
		if (cust.z > 0.0 && r > 0.25 && abs(sin(ang * cust.z * 0.5 + cust.y)) < 0.07) c = rim.rgb;
	} else {
		float s = sin(cust.w); float co = cos(cust.w);
		vec2 q = vec2(co * p.x + s * p.y, -s * p.x + co * p.y);
		float d = length(vec2(q.x < 0.0 ? q.x * 1.6 : q.x * 0.75, q.y * (1.5 + max(q.x, 0.0) * 2.0)));
		if (d > 1.0) discard;
		a *= pow(1.0 - d, 0.8);
	}
	ALBEDO = c;
	ALPHA = a;
}
