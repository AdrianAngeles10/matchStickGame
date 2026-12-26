shader_type sky;
// Painted golden-hour sky with torn, layered clouds. house_light brings the morning.
uniform vec4 top : source_color = vec4(0.08, 0.10, 0.27, 1.0);
uniform vec4 middle : source_color = vec4(0.21, 0.21, 0.43, 1.0);
uniform vec4 low : source_color = vec4(0.55, 0.36, 0.48, 1.0);
uniform vec4 horizon : source_color = vec4(0.90, 0.62, 0.47, 1.0);
uniform float morning = 0.0;
uniform float seam = 1.0;           // -1 puts the seam in the clouds behind you when you head for -Z
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(12.9, 78.2))) * 43758.5), b = fract(sin(dot(i + vec2(1, 0), vec2(12.9, 78.2))) * 43758.5);
	float c = fract(sin(dot(i + vec2(0, 1), vec2(12.9, 78.2))) * 43758.5), d = fract(sin(dot(i + vec2(1, 1), vec2(12.9, 78.2))) * 43758.5);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float wobble(vec2 p) {
	return (n(p * 1.7) - 0.5) * 0.10 + (n(p * vec2(1.0, 4.0)) - 0.5) * 0.06;
}
float clouds(vec2 p, float t) {
	return n(p * vec2(0.9, 2.6) + vec2(t * 0.01, 0.0)) * 0.6 + n(p * vec2(2.2, 6.0) + vec2(t * 0.016, 3.0)) * 0.4;
}
void sky() {
	float y = EYEDIR.y;
	float a = atan(EYEDIR.x * seam, EYEDIR.z * seam);
	// The far end of the painting fades into its start, so there is no seam.
	float back = smoothstep(2.0, 3.14159, a);
	vec2 p = vec2(a * 3.0, y * 7.0), q = vec2((a - 6.28318) * 3.0, y * 7.0);
	float wob = mix(wobble(p), wobble(q), back);
	float k = y + wob;
	vec3 c = mix(horizon.rgb, low.rgb, smoothstep(0.02, 0.10, k));
	c = mix(c, middle.rgb, smoothstep(0.16, 0.24, k));
	c = mix(c, top.rgb, smoothstep(0.42, 0.52, k));
	float cl = mix(clouds(p, TIME), clouds(q, TIME), back);
	float band = smoothstep(0.03, 0.2, y) * (1.0 - smoothstep(0.45, 0.8, y));
	c = mix(c, mix(low.rgb, horizon.rgb, 0.35), smoothstep(0.56, 0.585, cl) * band * 0.75);
	c = mix(c, horizon.rgb, smoothstep(0.66, 0.68, cl) * band * 0.7);
	c = mix(c, vec3(0.99, 0.90, 0.72) * (0.86 + 0.14 * clamp(y * 2.0, 0.0, 1.0)), morning * 0.75);
	COLOR = c;
}
