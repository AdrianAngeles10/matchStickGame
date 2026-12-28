shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// The small moving things of episode 1: the same as flat_toon, but paper.
uniform vec4 color : source_color = vec4(0.88, 0.71, 0.51, 1.0);
uniform float glow = 0.0;
// Size of the box, or (radius, height, 0) of something round. All zero: no edges.
instance uniform vec3 whole = vec3(0.0);
varying vec3 lp;
varying vec3 ln;
varying vec3 b;
float h2(vec2 n) { return fract(sin(dot(n, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 a = abs(ln); vec2 q = a.y > 0.5 ? lp.xz : (a.x > 0.5 ? lp.zy : lp.xy); float r = 9.0;
	if (whole.z > 0.0) { vec2 h = (a.y > 0.5 ? whole.xz : (a.x > 0.5 ? whole.zy : whole.xy)) * 0.5; vec2 e = h - abs(q); r = min(e.x, e.y); r /= clamp(min(h.x, h.y) * 1.6, 0.25, 1.0); }
	else if (whole.x > 0.0) r = a.y > 0.5 ? whole.x - length(lp.xz) : whole.y * 0.5 - abs(lp.y);
	vec3 c = color.rgb * (1.0 + (vn(q * 9.0) - 0.5) * 0.18);
	c = mix(c, mix(c, vec3(1.0, 0.78, 0.66), 0.55), 1.0 - smoothstep(0.045, 0.07, r));
	b = c;
	ALBEDO = vec3(1.0); ROUGHNESS = 1.0;
	EMISSION = mix(c * vec3(0.32, 0.29, 0.52), c * 1.2, glow);
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += b * vec3(0.50, 0.50, 0.42) * smoothstep(0.02, 0.1, nl) * smoothstep(0.35, 0.55, ATTENUATION) * (1.0 - glow);
	else { float k = ATTENUATION * (0.75 + 0.5 * clamp(nl, 0.0, 1.0)); DIFFUSE_LIGHT += b * (LIGHT_COLOR / PI) * (smoothstep(0.03, 0.05, k) * 0.35 + smoothstep(0.14, 0.17, k) * 0.65) * smoothstep(0.0, 0.12, nl) * 0.7 * (1.0 - glow); }
}
