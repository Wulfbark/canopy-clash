shader_type spatial;
// Gameplay view: lit by the fixed sun (Q-A5), receives the one directional shadow.
render_mode cull_disabled;
#include "res://scripts/client/view3d/platform3d.gdshaderinc"
void fragment() {
	float cr; float bd;
	vec4 c = platform_color(wp, cr, bd);
	if (c.a < 0.5) { discard; }
	ALBEDO = srgb_to_linear(c.rgb);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
