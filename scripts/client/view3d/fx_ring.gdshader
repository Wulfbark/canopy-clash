// Game Art Director spec 2026-10-28, Shader B (ground rings and disks on a PlaneMesh of size 2 x radius). Display only.
// Added for the spec's scorch fade "by dither discard in steps": dither (0 = none .. 1 = all discarded), 4x4 Bayer.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform vec4 rim : source_color = vec4(0.078,0.047,0.110,1.0); // outline #140c1c
uniform float r_outer = 1.0;   // 0..1 of plane half-size
uniform float thickness = 0.2; // 0..1; 1 = filled disk
uniform float dashes = 0.0;    // 0 = solid, N = dashed ring with N dashes
uniform float alpha = 1.0;
uniform float dither = 0.0;
uniform float rim_px = 0.0;    // Addendum B: >0 = outer rim of rim_px screen pixels (fwidth), else the 0.02 UV rim
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float r_in = r_outer * (1.0 - thickness);
	if (d > r_outer || d < r_in) discard;
	if (dashes > 0.0 && fract(atan(p.y, p.x) / 6.2832 * dashes) > 0.5) discard;
	if (dither > 0.0) {
		int x = int(mod(FRAGCOORD.x, 4.0)); int y = int(mod(FRAGCOORD.y, 4.0));
		float b[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
		if ((b[y * 4 + x] + 0.5) / 16.0 < dither) discard;
	}
	float edge = (r_outer - d) < (rim_px > 0.0 ? rim_px * fwidth(d) : 0.02) ? 1.0 : 0.0;   // dark rim for grayscale
	ALBEDO = mix(col.rgb, rim.rgb, edge);
	ALPHA = alpha;
}
