// AMEND-Q: spatial port of scripts/client/platform.gdshader (same uniforms, same math, same contract):
// the platform is cut at the SERVER radius (pixel/fragment centre test), grass variant per world tile,
// rim strip, N-QC1/N-QC2 telegraph ramp computed on display (sRGB) values, ring_fx cracks.
// Textures are sampled WITHOUT source_color so the maths runs on the same sRGB values as the 2D shader;
// the result is converted to linear once for ALBEDO, so an unshaded render displays the 2D values exactly.
uniform sampler2D floor_tiles : filter_nearest;
uniform int floor_variants = 6;
uniform vec2 floor_size = vec2(96.0, 32.0);
uniform vec3 wet_sand = vec3(0.478, 0.416, 0.314);
uniform float wet_hue_mix = 0.25;
uniform float end_luma_frac = 0.55;
uniform sampler2D rim_strip : filter_nearest;
uniform sampler2D ring_fx : filter_nearest;
uniform float tile = 16.0;
uniform vec2 center = vec2(320.0, 180.0);
uniform float start_radius = 120.0;
uniform float radius = 120.0;
uniform float ring_w = 12.0;
uniform int telegraph_t = -1;
uniform int flash_half_period = 10;
uniform int out_mode = 0;   // 0 colour; 1 ID pass (proof only): R = crack texel, G = doomed band, B = platform
varying vec2 wp;

vec4 over(vec4 base, vec4 top) { return top.a > 0.5 ? vec4(top.rgb, 1.0) : base; }
vec3 srgb_to_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

// returns display (sRGB) colour; a < 0.5 = no platform here (caller discards)
vec4 platform_color(vec2 px, out float crack, out float band) {
	crack = 0.0; band = 0.0;
	vec2 rel = px - center;
	float d = length(rel);
	if (d > radius) { return vec4(0.0); }
	float u = mod(floor((atan(rel.y, rel.x) + PI) * d), 64.0);
	float inward = radius - d;
	ivec2 t16 = ivec2(floor(px / tile));
	int k = ((t16.x * 73856093) ^ (t16.y * 19349663)) % floor_variants;
	if (k < 0) { k += floor_variants; }
	vec4 c = texture(floor_tiles, (vec2(float(k) * tile, 0.0) + mod(floor(px), tile) + 0.5) / floor_size);
	if (inward < 8.0) {
		float row = radius < start_radius ? 2.0 : 0.0;
		vec4 r = texture(rim_strip, vec2(u + 0.5, row * 8.0 + floor(inward) + 0.5) / vec2(64.0, 24.0));
		if (r.a < 0.5) { if (telegraph_t < 0) { return vec4(0.0); } } else { c = vec4(r.rgb, 1.0); }
	}
	if (telegraph_t >= 0 && inward < ring_w) {
		band = 1.0;
		float f = float(telegraph_t + 1) / 60.0;
		float kk = 1.0 - (1.0 - end_luma_frac) * f;
		vec3 lw = vec3(0.2126, 0.7152, 0.0722);
		vec3 hue = wet_sand * (dot(c.rgb, lw) / max(dot(wet_sand, lw), 1e-4));
		c.rgb = mix(c.rgb, hue, wet_hue_mix * f) * kk;
		float v = floor(inward) + 0.5;
		float crow = (telegraph_t / flash_half_period) % 2 == 0 ? 0.0 : 1.0;
		vec4 fx = texture(ring_fx, vec2(u + 0.5, crow * 12.0 + v) / vec2(64.0, 48.0));
		if (fx.a > 0.5) { crack = 1.0; }
		c = over(c, fx);
	}
	return c;
}
