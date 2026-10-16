shader_type spatial;
// Top-down orthographic proof render (G1-AC8 a, G1-AC38, G1-AC39): unshaded, no shadows, fixed lighting baked
// into the material colour (= the 2D display values). out_mode 1 = render-layer ID pass for the AC38 mask.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://scripts/client/view3d/platform3d.gdshaderinc"
void fragment() {
	float cr; float bd;
	vec4 c = platform_color(wp, cr, bd);
	if (c.a < 0.5) { discard; }
	// Engine note (4.7.2 Compatibility): an offscreen SubViewport render target stores the shaded value without the
	// final sRGB encode, so the proof copy writes the DISPLAY (sRGB) values directly; the proof log checks that the
	// base frame equals the floor-sheet texels exactly (DEVIATIONS Q-3).
	ALBEDO = out_mode == 1 ? vec3(cr, bd, 1.0) : c.rgb;
}
