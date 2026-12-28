shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// The small moving things of the last train and the tower: dark metal, bright edges.
uniform vec4 color : source_color = vec4(0.88, 0.71, 0.51, 1.0);
uniform float glow = 0.0;
instance uniform vec3 whole = vec3(0.0);
varying vec3 lp;
varying vec3 ln;
varying vec3 b;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 a = abs(ln); vec2 q = a.y > 0.5 ? lp.xz : (a.x > 0.5 ? lp.zy : lp.xy); float r = 9.0; float aa = 0.0009 * length(VERTEX) + 0.003; float w = 0.035;
	if (whole.z > 0.0) { vec2 h = (a.y > 0.5 ? whole.xz : (a.x > 0.5 ? whole.zy : whole.xy)) * 0.5; vec2 e = h - abs(q); r = min(e.x, e.y); w = min(w, min(h.x, h.y) * 0.25); }
	else if (whole.x > 0.0) { r = a.y > 0.5 ? whole.x - length(lp.xz) : whole.y * 0.5 - abs(lp.y); w = min(w, min(whole.x, whole.y) * 0.2); }
	vec3 metal = mix(color.rgb, vec3(0.85, 0.47, 0.10), 0.35) * 1.15; float l = (1.0 - smoothstep(w - aa, w + aa, r)); float h = abs(fract((q.x * 0.55 + q.y) * 5.0) - 0.5) * 2.0;
	vec3 dark = mix(vec3(0.010, 0.010, 0.040), color.rgb * vec3(0.30, 0.24, 0.42), 0.55); vec3 c = mix(dark, metal * 0.35, (1.0 - smoothstep(0.2, 0.3, h)) * 0.35);
	b = color.rgb; ALBEDO = vec3(1.0); ROUGHNESS = 1.0; EMISSION = mix(mix(c, color.rgb * 1.2, glow), metal, l * (1.0 - glow * 0.6));
}
void light() { float nl = dot(NORMAL, LIGHT); if (!LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += b * (LIGHT_COLOR / PI) * smoothstep(0.0, 0.6, ATTENUATION * (0.5 + 0.5 * clamp(nl, 0.0, 1.0))) * 0.35 * (1.0 - glow); }
