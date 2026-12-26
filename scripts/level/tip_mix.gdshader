shader_type spatial;
render_mode unshaded;
// Red match-tip mix: thick, slow swirls with blobs that well up and settle.
uniform vec3 deep : source_color = vec3(0.42, 0.08, 0.24);
uniform vec3 mid : source_color = vec3(0.72, 0.17, 0.18);
uniform vec3 hot : source_color = vec3(0.95, 0.42, 0.22);
varying vec3 p;
void vertex() { p = VERTEX; }
float hash(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5); }
void fragment() {
	vec2 q = p.xz * 0.9;
	q += 0.5 * vec2(sin(q.y * 1.7 + TIME * 0.6), cos(q.x * 1.5 - TIME * 0.5));
	float n = sin(q.x * 1.6 + sin(q.y * 2.1 + TIME * 0.4)) * 0.5 + 0.5;
	vec3 c = mix(deep, mid, smoothstep(0.30, 0.36, n));
	c = mix(c, hot, smoothstep(0.86, 0.90, n) * 0.8);
	// Slow bubbles.
	vec2 cell = floor(p.xz * 0.8);
	vec2 f = fract(p.xz * 0.8) - 0.5 - (vec2(hash(cell), hash(cell + 7.0)) - 0.5) * 0.4;
	float t = fract(TIME * 0.35 + hash(cell + 3.0));
	float r = 0.30 * smoothstep(0.0, 0.8, t) * step(t, 0.86);
	float d = length(f);
	c = mix(c, hot, (1.0 - smoothstep(r - 0.02, r, d)) * step(0.45, hash(cell + 11.0)));
	c = mix(c, vec3(1.0, 0.76, 0.42), (1.0 - smoothstep(0.03, 0.05, length(f + vec2(r * 0.35)))) * step(0.12, r) * step(0.45, hash(cell + 11.0)));
	ALBEDO = p.y > 0.0 ? c : deep;
}
