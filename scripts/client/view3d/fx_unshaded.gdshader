// Game Art Director spec 2026-10-28, Shader A (all FX). Display only.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float alpha = 1.0;          // animated by script / particle color ramp
uniform bool use_vertex_color = false; // CPUParticles3D color ramp
uniform bool circle = false;          // builder addition (Addendum A4.3): round quad (smoke), UV circle cut
uniform bool billboard = false;        // builder addition: camera-facing quads/cards (particles, stars); off = spec Shader A
void vertex() {
	if (billboard) {
		mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]) * length(MODEL_MATRIX[0].xyz), normalize(INV_VIEW_MATRIX[1]) * length(MODEL_MATRIX[1].xyz), normalize(INV_VIEW_MATRIX[2]) * length(MODEL_MATRIX[2].xyz), MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = VIEW_MATRIX * mw;
	}
}
void fragment() {
	if (circle && length(UV - vec2(0.5)) > 0.5) discard;
	vec4 c = use_vertex_color ? COLOR : col;
	ALBEDO = c.rgb;
	ALPHA = c.a * alpha;
}
