shader_type spatial;
render_mode unshaded, shadows_disabled;
// Water the way it's cut in wood: waves like fish scales, and foam with fingers.
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h2(vec2 n) { return fract(sin(dot(n, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float scale_(vec2 q) { q.y *= 2.0; for (int j = 1; j >= 0; j--) { float row = floor(q.y) - float(j); float off = mod(row, 2.0) * 0.5; vec2 d = vec2(q.x - floor(q.x - off) - 0.5 - off, (q.y - row) * 0.5); float l = length(d); if (l < 0.5) return l; } return 0.5; }
void fragment() {
	float aa = 0.0016 * length(VERTEX) + 0.01; vec2 q = wp.xz + vec2(sin(TIME * 0.6 + wp.z * 0.5), sin(TIME * 0.5 + wp.x * 0.4)) * 0.16;
	float s = scale_(q / 2.4 + vec2(0.0, TIME * 0.02)); float d = abs(fract(s * 6.0) - 0.5) / 6.0 * 2.4; float where = vn(wp.xz * 0.16 + TIME * 0.05);
	vec3 c = mix(vec3(0.007, 0.028, 0.095), vec3(0.030, 0.140, 0.260), smoothstep(0.2, 0.9, where)); vec3 pale = vec3(0.26, 0.47, 0.52);
	c = mix(c, pale, (1.0 - smoothstep(0.045 - aa, 0.045 + aa, d)) * (0.30 + 0.55 * smoothstep(0.35, 0.75, where)) * clamp(0.07 / aa, 0.0, 1.0));
	float foam = vn(wp.xz * vec2(0.5, 0.9) + vec2(TIME * 0.25, 0.0)) + 0.35 * vn(wp.xz * 3.1); c = mix(c, vec3(0.80, 0.78, 0.62), smoothstep(1.06, 1.08, foam)); c = mix(c, vec3(0.007, 0.010, 0.033), smoothstep(0.03, 0.0, abs(foam - 1.06)) * 0.8);
	ALBEDO = c;
}
