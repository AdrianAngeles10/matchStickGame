shader_type spatial;
render_mode unshaded, shadows_disabled;
// Lamp glass in flat steps, like the drawn ones. Every lamp has its own `lit`.
instance uniform float lit = 1.0;
instance uniform float wild = 0.0;
uniform float flash = 0.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float kind = floor(UV.x * 4.0);         // 1 round glass, 2 the dark side of a box, 3 its bright side
	vec3 n = normalize(NORMAL);
	float spot = dot(n, normalize(vec3(-0.42, 0.50, 0.75)));
	vec3 deep = mix(vec3(0.541, 0.290, 0.204), vec3(0.247, 0.443, 0.525), wild);
	vec3 mid = mix(vec3(0.851, 0.541, 0.227), vec3(0.561, 0.737, 0.690), wild);
	vec3 hot = mix(vec3(1.0, 0.851, 0.541), vec3(0.847, 0.953, 0.894), wild);
	vec3 on = kind < 1.5 ? (spot > 0.80 ? hot : (spot > 0.02 ? mid : deep)) : (kind < 2.5 ? mid : hot);
	vec3 off = kind < 1.5 ? (spot > 0.86 ? vec3(0.278, 0.290, 0.525) : (spot > 0.1 ? vec3(0.169, 0.165, 0.333) : vec3(0.10, 0.08, 0.20))) : (kind < 2.5 ? vec3(0.169, 0.165, 0.333) : vec3(0.278, 0.290, 0.525));
	vec3 c = lit < 0.25 ? off : (lit < 0.7 ? mix(off, on, 0.55) : on);
	c = pow(c, vec3(2.2)) * (lit > 0.7 ? 1.0 + 0.35 * step(1.05, lit) : 1.0);
	ALBEDO = mix(c, vec3(1.2), flash);
}
