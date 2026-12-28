shader_type sky;
// Episode 3: a woodblock sky. A moon as big as a house, and bands of cloud.
uniform vec3 moon = vec3(0.30, 0.50, -0.80);
float h2(vec2 n) { return fract(sin(dot(n, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void sky() {
	float y = EYEDIR.y; vec3 c = mix(vec3(0.21, 0.25, 0.33), vec3(0.022, 0.058, 0.16), smoothstep(-0.02, 0.35, y)); c = mix(c, vec3(0.006, 0.012, 0.048), smoothstep(0.30, 0.95, y)); c = mix(c, vec3(0.55, 0.20, 0.12), (1.0 - smoothstep(0.0, 0.16, y)) * 0.55);
	vec3 m = normalize(moon); float d = acos(clamp(dot(EYEDIR, m), -1.0, 1.0)); c = mix(c, vec3(0.86, 0.74, 0.50) * mix(0.72, 1.0, smoothstep(-0.2, 0.2, EYEDIR.y - m.y)), 1.0 - smoothstep(0.239, 0.241, d)); c = mix(c, vec3(0.007, 0.010, 0.033), 1.0 - smoothstep(0.002, 0.003, abs(d - 0.241)));
	vec2 a = normalize(EYEDIR.xz + 0.00001);
	for (int j = 0; j < 5; j++) { float at = 0.12 + float(j) * 0.13; float len = vn(a * (1.7 + float(j) * 0.3) + float(j) * 7.0 + TIME * 0.006); float band = abs(y - at - (vn(a * 1.2 + float(j)) - 0.5) * 0.05); float th = (len - 0.50) * 0.11; float e = band - th; if (th > 0.0) { c = mix(c, mix(vec3(0.16, 0.24, 0.32), vec3(0.36, 0.40, 0.42), smoothstep(-0.02, 0.02, y - at)), 1.0 - smoothstep(-0.001, 0.001, e)); c = mix(c, vec3(0.007, 0.010, 0.033), 1.0 - smoothstep(0.0014, 0.0024, abs(e))); } }
	float k = fract((y + vn(a * 3.0) * 0.03) * 60.0); c *= 0.95 + 0.07 * smoothstep(0.0, 0.4, k); COLOR = mix(c * 0.62, c, 1.0 - smoothstep(0.239, 0.241, d));
}
