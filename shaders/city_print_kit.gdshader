shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// The small moving things of episode 2: the same as flat_toon, but printed.
uniform vec4 color : source_color = vec4(0.88, 0.71, 0.51, 1.0);
uniform float glow = 0.0;
instance uniform vec3 whole = vec3(0.0);
varying vec3 lp;
varying vec3 ln;
varying vec3 b;
// How much of the darker or lighter ink: flat steps with a clean edge, no dots.
float tone(float x) { float k = clamp(1.58 * x * abs(x), 0.0, 1.0); return smoothstep(0.10, 0.13, k) * 0.34 + smoothstep(0.40, 0.44, k) * 0.33 + smoothstep(0.74, 0.79, k) * 0.33; }
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 a = abs(ln); vec2 q = a.y > 0.5 ? lp.xz : (a.x > 0.5 ? lp.zy : lp.xy); float r = 9.0; float lw = clamp(0.05 + length(VERTEX) * 0.0014, 0.05, 0.2);
	if (whole.z > 0.0) { vec2 h = (a.y > 0.5 ? whole.xz : (a.x > 0.5 ? whole.zy : whole.xy)) * 0.5; vec2 e = h - abs(q); r = min(e.x, e.y); lw = min(lw, min(h.x, h.y) * 0.32); }
	else if (whole.x > 0.0) { r = a.y > 0.5 ? whole.x - length(lp.xz) : whole.y * 0.5 - abs(lp.y); lw = min(lw, min(whole.x, whole.y) * 0.3); }
	vec3 c = color.rgb; vec3 low = mix(c * vec3(0.30, 0.20, 0.42), vec3(0.012, 0.010, 0.045), 0.25);
	b = c;
	vec3 e = mix(low, c, tone(0.45 + 0.3 * NORMAL.y)); e = mix(e, c * 1.2, step(0.3, glow) * clamp(glow * 1.4, 0.0, 1.0));
	float ink = step(r, lw); e = mix(e, vec3(0.007, 0.004, 0.016), ink); b *= 1.0 - ink;
	ALBEDO = vec3(1.0); ROUGHNESS = 1.0; EMISSION = e * 0.8;
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += b * 0.45 * tone(smoothstep(0.0, 0.6, nl) * ATTENUATION * 1.5) * (1.0 - glow);
	else DIFFUSE_LIGHT += b * (LIGHT_COLOR / PI) * 0.9 * tone(ATTENUATION * (0.5 + 0.5 * clamp(nl, 0.0, 1.0)) * 2.6) * (1.0 - glow);
}
