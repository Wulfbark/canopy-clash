// Game Art Director spec 2026-10-28, Shader A opaque variant. Display only.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform bool use_vertex_color = false;
void fragment() {
	vec4 c = use_vertex_color ? COLOR : col;
	ALBEDO = c.rgb;
}
