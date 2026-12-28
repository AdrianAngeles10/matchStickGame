shader_type sky;
// The last episode: gold on midnight. Rays from the moon, and stars on a grid
// nobody else can see.
uniform vec3 moon = vec3(-0.35, 0.42, -0.84);
uniform vec4 metal : source_color = vec4(0.93, 0.68, 0.30, 1.0);
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 n) { return fract(sin(dot(n, vec2(127.1, 311.7))) * 43758.5453); }
float ln(float d, float w) { return 1.0 - smoothstep(w * 0.6, w * 1.4, d); }
void sky() {
	vec3 m = normalize(moon), u = normalize(cross(vec3(0.0, 1.0, 0.0), m)), v = cross(m, u); float d = acos(clamp(dot(EYEDIR, m), -1.0, 1.0)); float a = atan(dot(EYEDIR, v), dot(EYEDIR, u));
	vec3 c = mix(vec3(0.030, 0.012, 0.060), vec3(0.005, 0.006, 0.026), smoothstep(-0.05, 0.55, EYEDIR.y)); vec3 g = metal.rgb;
	float n = 48.0; float k = fract(a / 6.28318 * n + TIME * 0.02) - 0.5; float id = floor(a / 6.28318 * n + TIME * 0.02); float reach = 0.42 + 0.26 * abs(fract(id * 0.25) - 0.5) * 2.0 + 0.20 * step(0.5, fract(id * 0.125));
	float ray = ln(abs(k) * 6.28318 / n * sin(d), 0.0016) * step(0.19, d) * (1.0 - smoothstep(reach - 0.10, reach, d)); c = mix(c, g * 0.75, ray); c = mix(c, c * 2.2 + g * 0.02, step(0.5, fract(id * 0.5)) * (1.0 - smoothstep(0.16, reach, d)) * 0.5);
	for (int j = 0; j < 3; j++) c = mix(c, g, ln(abs(d - 0.150 - float(j) * 0.013), 0.0014 + 0.0008 * float(2 - j)));
	c = mix(c, vec3(0.98, 0.86, 0.58) * (0.94 - 0.18 * step(0.0, sin(EYEDIR.y * 160.0)) * smoothstep(m.y + 0.02, m.y - 0.12, EYEDIR.y)), 1.0 - smoothstep(0.131, 0.133, d));
	vec2 s = vec2(atan(EYEDIR.x, -EYEDIR.z) * 7.0, asin(clamp(EYEDIR.y, -1.0, 1.0)) * 8.0); vec2 i = floor(s); vec2 q = fract(s) - 0.5; float r = 0.05 + 0.13 * h2(i + 3.0); float st = min(abs(q.x) + abs(q.y) * 6.0, abs(q.y) + abs(q.x) * 6.0) - r; st = min(st, length(q) - r * 0.16);
	c = mix(c, g * (0.7 + 0.3 * sin(TIME * 1.4 + h2(i) * 30.0)), (1.0 - smoothstep(-0.01, 0.01, st)) * step(0.55, h2(i + 7.0)) * step(0.72, d) * step(0.06, EYEDIR.y));
	COLOR = c;
}
