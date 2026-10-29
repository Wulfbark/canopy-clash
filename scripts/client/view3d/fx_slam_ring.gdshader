// Addendum E7.2 Canopy Slam outline: paired ring only (no fill). PlaneMesh 2 x rmax; r = 0..1 of the half-size.
// Dark under-stroke (under_col at under_a) with a dashed gold line on top (gold_col at gold_a), slow rotation.
// Widths in UV with a screen-pixel floor (fwidth) so the strokes stay visible at the top edge. Display only.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform float r = 1.0;
uniform vec4 under_col : source_color = vec4(0.078, 0.047, 0.110, 1.0);
uniform float under_a = 0.4;
uniform float under_w = 0.01;
uniform float under_px = 3.0;
uniform vec4 gold_col : source_color = vec4(0.878, 0.722, 0.376, 1.0);
uniform float gold_a = 0.55;
uniform float gold_w = 0.005;
uniform float gold_px = 1.5;
uniform float dashes = 24.0;
uniform float duty = 0.6;
uniform float rot = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float fw = fwidth(d);
	float e = abs(d - r);
	float uw = max(under_w, under_px * fw) * 0.5;
	float gw = max(gold_w, gold_px * fw) * 0.5;
	if (e > uw) discard;
	bool on = fract((atan(p.y, p.x) + rot) / 6.2832 * dashes) < duty;
	if (e <= gw && on) { ALBEDO = gold_col.rgb; ALPHA = gold_a; }
	else { ALBEDO = under_col.rgb; ALPHA = under_a; }
}
