shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// The small moving things of the canal: flat color, rubbed thin, one dark line.
uniform vec4 color : source_color = vec4(0.88, 0.71, 0.51, 1.0);
uniform float glow = 0.0;
instance uniform vec3 whole = vec3(0.0);
varying vec3 lp;
varying vec3 ln;
varying vec3 b;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 a = abs(ln); vec2 q = a.y > 0.5 ? lp.xz : (a.x > 0.5 ? lp.zy : lp.xy); float r = 9.0; float aa = 0.0009 * length(VERTEX) + 0.004; float w = 0.05; float k = 0.5;
	if (whole.z > 0.0) { vec2 h = (a.y > 0.5 ? whole.xz : (a.x > 0.5 ? whole.zy : whole.xy)) * 0.5; vec2 e = h - abs(q); r = min(e.x, e.y); w = min(w, min(h.x, h.y) * 0.25); k = lp.y / whole.y + 0.5; }
	else if (whole.x > 0.0) { r = a.y > 0.5 ? whole.x - length(lp.xz) : whole.y * 0.5 - abs(lp.y); w = min(w, min(whole.x, whole.y) * 0.2); k = lp.y / whole.y + 0.5; }
	vec3 c = mix(mix(color.rgb, vec3(1.0, 0.85, 0.62), 0.18), color.rgb * vec3(0.42, 0.40, 0.60), smoothstep(0.35, 1.0, k)); float l = 1.0 - smoothstep(w - aa, w + aa, r); c = mix(c, vec3(0.007, 0.010, 0.033), l);
	b = c; ALBEDO = vec3(1.0); ROUGHNESS = 1.0; EMISSION = mix(c * vec3(0.34, 0.36, 0.54), mix(color.rgb * 1.2, vec3(0.007, 0.010, 0.033), l), glow);
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += b * 0.4 * smoothstep(0.0, 0.4, nl) * ATTENUATION * (1.0 - glow);
	else { float k = ATTENUATION * (0.5 + 0.5 * clamp(nl, 0.0, 1.0)); DIFFUSE_LIGHT += b * (LIGHT_COLOR / PI) * (smoothstep(0.0, 0.5, k) * 0.6 + step(0.3, k) * 0.15) * (1.0 - glow); }
}
