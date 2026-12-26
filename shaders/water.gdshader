shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Flat inky water. `sheet` makes it fall instead of ripple.
uniform bool sheet = false;
global uniform float house_light;
global uniform float house_dark;
uniform vec4 deep : source_color = vec4(0.27, 0.36, 0.64, 1.0);
uniform vec4 mid : source_color = vec4(0.40, 0.53, 0.77, 1.0);
uniform vec4 foam : source_color = vec4(0.80, 0.88, 0.92, 1.0);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = floor(TIME * 10.0) / 10.0;
	vec2 p = sheet ? vec2((w.x + w.z) * 1.3, w.y * 0.35 + t * 3.0) : w.xz * 0.45;
	float a = sin(p.x * 3.1 + sin(p.y * 2.3 + t * 0.9) * 1.7) + sin(p.y * 2.7 - t * 0.7 + sin(p.x * 1.9) * 1.4);
	if (sheet && a < -0.9) discard;
	ALBEDO = (a > 1.35 ? foam.rgb : (a > 0.2 ? mid.rgb : deep.rgb)) * mix(vec3(1.0), vec3(0.12, 0.17, 0.34), house_dark * (1.0 - house_light));
}
