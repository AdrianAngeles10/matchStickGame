shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// One long lock of his flame, whipping in the wind. Grows along +Y.
uniform float tall = 2.0;
uniform float phase = 0.0;
uniform float whip = 0.32;
uniform float fade = 0.0;
varying float h;
varying float s;

void vertex() {
	float t = floor(TIME * 24.0) / 24.0;
	h = VERTEX.y / tall + 0.5;
	float a = pow(h, 1.25) * whip;
	VERTEX.x += (sin(h * 5.6 - t * 15.0 + phase) + 0.45 * sin(h * 11.0 - t * 23.0 + phase * 2.0)) * a;
	VERTEX.z += cos(h * 4.7 - t * 13.0 + phase * 1.7) * a * 0.75;
	s = UV.x;
}

void fragment() {
	float t = floor(TIME * 24.0) / 24.0;
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float v = h * 0.80 + rim * 0.42 + sin(h * 21.0 - t * 19.0 + phase) * 0.05 + fade;
	vec3 c = v < 0.26 ? vec3(1.0, 0.80, 0.34) * 1.1 : (v < 0.68 ? vec3(0.96, 0.52, 0.14) * 1.1 : vec3(0.78, 0.18, 0.16));
	if (v > 1.12) discard;
	ALBEDO = c;
}
