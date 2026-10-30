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
uniform float soft_edge = 0.22;
uniform float core_heat = 0.74;
uniform float tongue_curve = 0.35;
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
		// Addendum I2: painterly swirl, curling flame arms (low-frequency spiral, not a toothed cog) round an
		// off-centre white-hot core; soft alpha edge, no outline (rim tinted with a flame colour).
		float ang = atan(p.y, p.x) + cust.y;
		float arm = 0.5 + 0.5 * sin(swirl_bands * ang - r * 5.5);
		float edge = 0.7 + edge_lick * arm;
		if (r > edge) discard;
		vec2 pc = p - core_off;
		float rc = length(pc);
		float ac = atan(pc.y, pc.x) + cust.y;
		float band = 0.5 + 0.5 * sin(swirl_bands * ac - rc * 7.0);
		float heat = clamp(1.0 - rc / 1.05 + (band - 0.5) * 0.45, 0.0, 1.0);
		c = heat > core_heat ? c_core.rgb : (heat > 0.36 ? c_mid.rgb : c_edge.rgb);
		if (rc < core_r) c = c_core.rgb;
		float e = clamp((edge - r) / max(soft_edge, 1e-3), 0.0, 1.0);
		if (e < 0.35) c = mix(c, rim.rgb, rim_alpha);
		a = icol.a * smoothstep(0.0, 1.0, e);
	} else if (mode == 2) {
		float ang = atan(p.y, p.x);
		float n = 0.86 + 0.08 * sin(ang * 7.0 + cust.y) + 0.05 * sin(ang * 13.0 + cust.y * 2.3);
		if (r > n) discard;
		if (r > n - 0.12) c = rim.rgb;
		if (cust.z > 0.0 && r > 0.25 && abs(sin(ang * cust.z * 0.5 + cust.y)) < 0.07) c = rim.rgb;
	} else if (mode == 3) {
		float s = sin(cust.w); float co = cos(cust.w);
		vec2 q = vec2(co * p.x + s * p.y, -s * p.x + co * p.y);
		// Steer P: quad centred ON the ball, root at q.x = 0 (ball centre, hidden by the sphere so the lick grows out of the
		// surface with no gap), tip at q.x = 1. Alternating S-bend (side from cust.z >= 2), phase cust.y; colour fx_bolt root ->
		// fx_swipe orange, alpha -> 0 at the tip (no white/cream anywhere in the tongue).
		float u = q.x;
		float side = cust.z >= 2.0 ? -1.0 : 1.0;
		float yy = q.y - side * tongue_curve * sin(u * 5.5 + cust.y) * u - tongue_wave * sin(u * 11.0 + cust.y * 1.3) * u * u;
		float w = tongue_w * (1.0 - u * 0.9) * (0.8 + 0.2 * sin(u * 6.2832 * tongue_lobes + cust.y));
		float ey = abs(yy) / max(w, 1e-4);
		if (u < 0.0 || u > 1.0 || ey > 1.0 || r > 1.0) discard;
		c = mix(c_mid.rgb, c_edge.rgb, smoothstep(0.1, 0.35, u));
		a *= (1.0 - smoothstep(0.35, 0.95, u)) * (1.0 - smoothstep(0.55, 1.0, ey));
	} else if (mode == 6) {
		// Steer Q smoke wisp: vertical teardrop (narrow tip up, round belly down), soft edge, slightly darker core.
		float yy = p.y;                                   // UV y down: -1 top tip, +1 bottom
		float hw = mix(0.12, 0.55, smoothstep(-1.0, 0.5, yy)) * (1.0 - smoothstep(0.55, 1.0, yy) * 0.6);
		float d = length(vec2(p.x / max(hw, 1e-3), (yy > 0.6 ? (yy - 0.6) / 0.4 : 0.0)));
		if (d > 1.0 || abs(yy) > 1.0) discard;
		c = mix(c * 0.72, c, smoothstep(0.0, 0.8, d));
		a *= (1.0 - smoothstep(0.45, 1.0, d)) * (1.0 - smoothstep(-1.0, -0.6, -yy) * 0.0) * smoothstep(-1.0, -0.7, yy);
	} else if (mode == 5) {
		// Addendum K2 glow ring: clear over the crater (r < cust.y) so its earth-dark centre stays opaque,
		// full alpha at the rim, fading to 0 at the quad edge with exponent cust.z.
		if (r > 1.0 || r < cust.y) discard;
		a *= pow(1.0 - (r - cust.y) / max(1.0 - cust.y, 1e-4), cust.z);
	} else {
		if (abs(p.x) > 1.0 || abs(p.y) > 1.0) discard;
	}
	ALBEDO = c;
	ALPHA = a;
}
