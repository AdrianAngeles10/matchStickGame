shader_type sky;
// The same night, printed: four flat inks. The only dots left are round the moon.
uniform vec3 moon = vec3(-0.35, 0.42, -0.84);
uniform vec4 ink : source_color = vec4(0.055, 0.04, 0.12, 1.0);
uniform vec4 blue : source_color = vec4(0.13, 0.12, 0.33, 1.0);
uniform vec4 plum : source_color = vec4(0.33, 0.14, 0.38, 1.0);
uniform vec4 rose : source_color = vec4(0.78, 0.30, 0.40, 1.0);
uniform vec4 bone : source_color = vec4(0.97, 0.88, 0.68, 1.0);
float h2(vec2 n) { return fract(sin(dot(n, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
// How much of the darker or lighter ink: flat steps with a clean edge, no dots.
float tone(float x) { float k = clamp(1.58 * x * abs(x), 0.0, 1.0); return smoothstep(0.10, 0.13, k) * 0.34 + smoothstep(0.40, 0.44, k) * 0.33 + smoothstep(0.74, 0.79, k) * 0.33; }
void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(ink.rgb, blue.rgb, tone(1.15 - y * 1.5));
	c = mix(c, plum.rgb, tone(1.05 - y * 3.4));
	c = mix(c, rose.rgb, tone(0.85 - y * 6.5));
	vec3 m = normalize(moon), u = normalize(cross(vec3(0.0, 1.0, 0.0), m)), v = cross(m, u);
	vec2 q = vec2(dot(EYEDIR, u), dot(EYEDIR, v)); float d = dot(EYEDIR, m) > 0.0 ? length(q) : 9.0;
	vec2 g = mat2(vec2(0.883, 0.469), vec2(-0.469, 0.883)) * q * 46.0;
	c = mix(c, rose.rgb, (1.0 - smoothstep(-0.05, 0.05, length(fract(g) - 0.5) * 1.41 - (0.78 - d * 2.1))) * step(0.13, d) * 0.55);
	float dm = length(q - vec2(0.006, -0.005));
	if (dm < 0.13) c = mix(bone.rgb, bone.rgb * vec3(0.85, 0.62, 0.55), tone(smoothstep(-0.02, 0.14, q.x - q.y) * 0.9));
	c = mix(c, ink.rgb, step(abs(d - 0.13), 0.0036));
	// Long torn clouds with a line round them.
	vec2 a = normalize(EYEDIR.xz + 0.00001);
	float cl = vn(a * 2.4 + vec2(TIME * 0.004, y * 9.0) + 20.0) * 0.65 + vn(a * 6.0 + vec2(TIME * 0.007, y * 26.0) + 50.0) * 0.35;
	float band = smoothstep(0.08, 0.2, y) * (1.0 - smoothstep(0.55, 0.8, y));
	float k = cl * band;
	c = mix(c, mix(plum.rgb, blue.rgb, tone(0.6)), step(0.52, k)); c = mix(c, ink.rgb, step(abs(k - 0.52), 0.010));
	COLOR = c;
}
