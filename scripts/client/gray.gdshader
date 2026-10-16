shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
void fragment() { vec3 c = texture(screen_tex, SCREEN_UV).rgb; float g = dot(c, vec3(0.299, 0.587, 0.114)); COLOR = vec4(vec3(g), 1.0); }
