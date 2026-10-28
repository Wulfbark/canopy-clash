// AMEND-Q G1-AC39 shoreline: water plane colour with a foam band hugging the SERVER radius (display only).
// Palette ids (art/palette.json): water #2a6a9a, water_deep #173a5e, foam #e6f4f1. Foam: solid 0..2.5 WU outside
// the radius, broken 2.5..6 WU (dashes that drift with the tick, deterministic), deep water from radius + 60.
uniform vec2 center = vec2(320.0, 180.0);
uniform float radius = 120.0;
uniform int tick = 0;
const vec3 WATER = vec3(0.1647, 0.4157, 0.6039);
const vec3 WATER_DEEP = vec3(0.0902, 0.2275, 0.3686);
const vec3 FOAM = vec3(0.902, 0.9569, 0.9451);
varying vec2 wpw;
vec3 srgb_to_linear_w(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
void vertex() { wpw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
// display (sRGB) colour; foam_id = 1 on foam
vec3 water_color(vec2 px, out float foam_id) {
	vec2 rel = px - center;
	float d = length(rel);
	float o = d - radius;
	foam_id = 0.0;
	vec3 c = mix(WATER, WATER_DEEP, 0.6 * clamp((o - 60.0) / 120.0, 0.0, 1.0));
	if (o >= 0.0 && o < 2.5) { foam_id = 1.0; return FOAM; }
	if (o >= 2.5 && o < 6.0) {
		float u = floor((atan(rel.y, rel.x) + PI) * d / 5.0 + float(tick) / 15.0);
		if (mod(u, 3.0) < 1.0) { foam_id = 1.0; return FOAM; }
	}
	return c;
}
