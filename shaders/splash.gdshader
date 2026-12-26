shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// A crown of liquid thrown up in a ring. The mesh is an open tube: UV.x goes
// around, UV.y goes up. Thick tongues for wax, thin ones for water.
uniform float progress = 0.0;
uniform float seed = 0.0;
uniform float radius = 1.6;
uniform float height = 1.8;
uniform float tongues = 9.0;
uniform float flare = 0.5;
uniform vec4 color : source_color = vec4(0.97, 0.89, 0.71, 1.0);
uniform vec4 dark : source_color = vec4(0.87, 0.54, 0.47, 1.0);
uniform vec4 hot : source_color = vec4(0.96, 0.97, 0.92, 1.0);
varying float tongue;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float tip(float a) {
	float t = pow(abs(cos(a * tongues * 0.5 + seed)), 1.6);
	return t * (0.62 + 0.38 * sin(a * 3.0 + seed * 2.0) * sin(a * 2.0 - seed));
}
void vertex() {
	float a = UV.x * TAU;
	float out_ = 1.0 - pow(1.0 - progress, 2.6);
	float rise = sin(PI * pow(progress, 0.55));
	float v = UV.y;
	tongue = tip(a);
	float r = radius * mix(0.22, 1.0, out_) * (1.0 + flare * v * v * (0.4 + tongue));
	float h = height * rise * (0.22 + 0.78 * tongue);
	VERTEX = vec3(cos(a) * r, h * v, sin(a) * r);
}
void fragment() {
	float a = UV.x * TAU;
	float t = tip(a);
	// Holes tear it apart from the bottom as it falls.
	float n = noise(vec2(cos(a), sin(a)) * tongues * 0.55 + vec2(seed, UV.y * 2.5 - progress * 2.0));
	if (n < (progress - 0.42) * 1.9 * (1.2 - 0.5 * UV.y)) discard;
	float k = t * 0.55 + UV.y * 0.6 + (n - 0.5) * 0.35;
	ALBEDO = k > 0.82 ? hot.rgb : (k > 0.40 ? color.rgb : dark.rgb);
}
