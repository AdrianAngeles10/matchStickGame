shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Puddle on the floor: slaps down, sits, then dries up from the edges.
uniform float progress = 0.0;
uniform float seed = 0.0;
uniform vec4 color : source_color = vec4(0.97, 0.89, 0.71, 1.0);
uniform vec4 dark : source_color = vec4(0.87, 0.54, 0.47, 1.0);
uniform vec4 hot : source_color = vec4(0.96, 0.97, 0.92, 1.0);
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float a = atan(p.y, p.x);
	float r = length(p);
	float arms = pow(abs(cos(a * 3.5 + seed)), 1.6) * 0.13 + pow(abs(cos(a * 2.0 - seed * 1.3)), 2.0) * 0.13;
	float wob = sin(a * 5.0 + seed) * 0.04 + sin(a * 9.0 - seed) * 0.025;
	float size = (1.0 - pow(1.0 - min(progress * 9.0, 1.0), 3.0)) * (1.0 - smoothstep(0.65, 1.0, progress));
	float d = r - (0.42 + arms + wob) * size;
	// Loose drops around it.
	for (int i = 0; i < 6; i++) {
		float q = float(i) * 1.047 + seed + sin(seed * float(i + 1)) * 0.4;
		vec2 c = vec2(cos(q), sin(q)) * (0.70 + 0.16 * sin(seed * 3.0 + float(i) * 2.0)) * min(size * 1.3, 1.0);
		d = min(d, length(p - c) - (0.05 + 0.035 * sin(float(i) * 5.0 + seed)) * size);
	}
	if (d > 0.0) discard;
	float shine = length((p - vec2(-0.14, -0.16) * size) * vec2(1.0, 1.7)) - 0.13 * size;
	ALBEDO = d > -0.055 ? dark.rgb : (shine < 0.0 ? hot.rgb : color.rgb);
}
