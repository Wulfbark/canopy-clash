// Addendum E soft FX quads (Compatibility renderer, no post-processing). Display only.
// Per-instance COLOR (MultiMesh use_colors) and INSTANCE_CUSTOM: x = mode, y = phase/seed, z = param, w = screen angle.
// mode 0 soft radial puff (alpha falls off to 0 at the edge, exponent z), 1 swirl sphere (white-hot core -> c_mid -> c_edge,
// outline rim at rim_alpha), 2 ragged ground decal (outline ragged edge, z = crack count), 3 flame tongue (teardrop, w = angle).
// Addendum F: mode 1 = spiral of swirl_bands flame bands curling into an off-centre white core, flame-licked edge;
// mode 3 = long wavy lobed tongue, root at the quad centre-left (q.x = -1) to the tip (q.x = +1): c_mid root -> c_edge
// -> alpha 0, c_core only while life (z) < white_k; mode 4 = solid quad (slam cracks).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform bool billboard = true;
uniform vec4 rim : source_color = vec4(0.078, 0.047, 0.110, 1.0);
uniform float rim_alpha = 0.4;
uniform vec4 c_core : source_color = vec4(1.0);
uniform vec4 c_mid : source_color = vec4(1.0, 0.824, 0.247, 1.0);
uniform vec4 c_edge : source_color = vec4(1.0, 0.482, 0.227, 1.0);
uniform float swirl_bands = 3.5;
uniform vec2 core_off = vec2(0.22, -0.16);
uniform float core_r = 0.3;
uniform float edge_lick = 0.12;
uniform float tongue_w = 0.32;
uniform float tongue_lobes = 2.5;
uniform float tongue_wave = 0.22;
uniform float white_k = 0.15;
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
		float edge = 0.84 + edge_lick * (0.6 * sin(5.0 * ang + cust.y * 2.0) + 0.4 * sin(11.0 * ang - cust.y * 3.0));
		if (r > edge) discard;
		vec2 pc = p - core_off;
		float rc = length(pc);
		float ac = atan(pc.y, pc.x) + cust.y;
		float band = fract(rc * swirl_bands * 0.9 - ac / 6.2832);   // logarithmic-ish spiral around the off-centre core
		float depth = clamp(rc / 1.1, 0.0, 1.0);
		c = depth < 0.45 ? (band < 0.5 ? c_core.rgb : c_mid.rgb) : (band < 0.5 ? c_mid.rgb : c_edge.rgb);
		if (depth > 0.8) c = c_edge.rgb;
		if (rc < core_r) c = c_core.rgb;
		if (r > edge - 0.1) c = mix(c, rim.rgb, rim_alpha);
		a = 1.0;
	} else if (mode == 2) {
		float ang = atan(p.y, p.x);
		float n = 0.86 + 0.08 * sin(ang * 7.0 + cust.y) + 0.05 * sin(ang * 13.0 + cust.y * 2.3);
		if (r > n) discard;
		if (r > n - 0.12) c = rim.rgb;
		if (cust.z > 0.0 && r > 0.25 && abs(sin(ang * cust.z * 0.5 + cust.y)) < 0.07) c = rim.rgb;
	} else if (mode == 3) {
		float s = sin(cust.w); float co = cos(cust.w);
		vec2 q = vec2(co * p.x + s * p.y, -s * p.x + co * p.y);
		float u = (q.x + 1.0) * 0.5;                       // 0 root -> 1 tip
		float yy = q.y - tongue_wave * sin(u * 9.0 + cust.y) * u;
		float w = tongue_w * (1.0 - u * 0.85) * (0.75 + 0.25 * sin(u * 6.2832 * tongue_lobes + cust.y));
		w *= smoothstep(0.0, 0.08, u);
		if (u < 0.0 || u > 1.0 || abs(yy) > w) discard;
		c = mix(c_mid.rgb, c_edge.rgb, smoothstep(0.15, 0.5, u));
		if (cust.z < white_k && u < 0.25) c = c_core.rgb;
		a *= (1.0 - smoothstep(0.45, 1.0, u)) * (1.0 - pow(abs(yy) / max(w, 1e-4), 3.0) * 0.5);
	} else {
		if (abs(p.x) > 1.0 || abs(p.y) > 1.0) discard;
	}
	ALBEDO = c;
	ALPHA = a;
}
