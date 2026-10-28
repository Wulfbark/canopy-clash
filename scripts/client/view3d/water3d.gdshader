shader_type spatial;
// Gameplay water (lit, receives the sun shadow), shoreline foam per water3d.gdshaderinc.
#include "res://scripts/client/view3d/water3d.gdshaderinc"
void fragment() {
	float f;
	ALBEDO = srgb_to_linear_w(water_color(wpw, f));
	ROUGHNESS = 0.35;
}
