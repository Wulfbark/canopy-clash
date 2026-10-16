shader_type canvas_item;
// Server-radius ring cut per art/SPRITE_SPEC.md "Shrinking rings" (G1-AC8/AC11/AC12).
// Lethality comes only from the sim radius; this shader only displays it.
uniform sampler2D tiles : filter_nearest;      // legacy jungle tiles (unused for the floor since AMEND-N)
uniform sampler2D floor_tiles : filter_nearest; // AMEND-N: 96x32 grass floor sheet, row 0 = g0..g5
uniform int floor_variants = 6;
uniform vec2 floor_size = vec2(96.0, 32.0);
uniform vec3 wet_sand = vec3(0.478, 0.416, 0.314);
uniform float wet_ramp_max = 0.45;             // G1-AC38 value ramp toward wet sand over the 60 ticks
uniform sampler2D rim_strip : filter_nearest;   // 64x24: rim_intact, seam, rim_broken
uniform sampler2D ring_fx : filter_nearest;     // 64x48: crack_0, crack_1, flash_0, flash_1
uniform vec2 atlas_size = vec2(80.0, 16.0);
uniform float tile = 16.0;
uniform vec2 view_size = vec2(640.0, 360.0);
uniform vec2 center = vec2(320.0, 180.0);      // world
uniform vec2 origin = vec2(0.0, 0.0);          // world position of the rect's top-left (Amend G camera)
varying vec2 wp;
void vertex() { wp = VERTEX + origin; }      // interpolates to the exact world position of each pixel centre
uniform float start_radius = 120.0;
uniform float radius = 120.0;
uniform float ring_w = 12.0;
uniform int telegraph_t = -1;            // 0..59 while telegraphing, -1 off
uniform int flash_half_period = 10;
uniform int crack_half = 30;

vec4 over(vec4 base, vec4 top) { return top.a > 0.5 ? vec4(top.rgb, 1.0) : base; }

void fragment() {
	vec2 px = wp;
	vec2 rel = px - center;
	float d = length(rel);
	if (d > radius) { discard; }   // Amend F: nothing past the server radius (pixel centre test, same as QA)
	float u = mod(floor((atan(rel.y, rel.x) + PI) * d), 64.0);
	float inward = radius - d;
	// AMEND-N G1-AC11/39: grass variant per world tile, art/spec.json floor.pick hash (no seams, no ring lines)
	ivec2 t16 = ivec2(floor(px / tile));
	int k = ((t16.x * 73856093) ^ (t16.y * 19349663)) % floor_variants;
	if (k < 0) { k += floor_variants; }
	vec4 c = texture(floor_tiles, (vec2(float(k) * tile, 0.0) + mod(floor(px), tile) + 0.5) / floor_size);
	if (inward < 8.0) {
		float row = radius < start_radius ? 2.0 : 0.0;             // rim_broken after first drop
		vec4 r = texture(rim_strip, vec2(u + 0.5, row * 8.0 + floor(inward) + 0.5) / vec2(64.0, 24.0));
		// Jagged rim gaps show water, except during the telegraph, which follows the true server ring.
		if (r.a < 0.5) { if (telegraph_t < 0) { discard; } }  // keep platform_fill so the band reaches r else { c = vec4(r.rgb, 1.0); }
	}   // AMEND-N: no ring seams; the rim seam row (V 8..15) is never sampled
	if (telegraph_t >= 0 && inward < ring_w) {
		float v = floor(inward) + 0.5;
		c.rgb = mix(c.rgb, wet_sand, wet_ramp_max * float(telegraph_t + 1) / 60.0);   // G1-AC38 value ramp
		float crow = telegraph_t < crack_half ? 0.0 : 1.0;
		float frow = (telegraph_t / flash_half_period) % 2 == 0 ? 2.0 : 3.0;
		c = over(c, texture(ring_fx, vec2(u + 0.5, frow * 12.0 + v) / vec2(64.0, 48.0)));
		c = over(c, texture(ring_fx, vec2(u + 0.5, crow * 12.0 + v) / vec2(64.0, 48.0)));
	}
	if (c.a < 0.5) { discard; }
	COLOR = c;
}
