shader_type spatial;
// Top-down shoreline proof copy (G1-AC39): unshaded, writes display values (same SubViewport note as DEVIATIONS Q-3).
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://scripts/client/view3d/water3d.gdshaderinc"
void fragment() {
	float f;
	ALBEDO = water_color(wpw, f);
}
