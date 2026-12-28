shader_type spatial;
render_mode unshaded, shadows_disabled;
// Lamp glass in flat steps: pale in the middle, gold, then orange at the edge.
instance uniform float lit : instance_index(6) = 1.0;
instance uniform float wild : instance_index(7) = 0.0;
uniform float flash = 0.0;
void fragment() {
	bool under = UV.x < 0.4;            // the inside of a shade: only lit by its bulb
	vec3 n = normalize(NORMAL);
	float f = under ? 0.55 + 0.35 * smoothstep(0.2, 0.9, dot(n, normalize(VIEW))) : dot(n, normalize(vec3(-0.12, 0.10, 1.0)));
	float w = max(fwidth(f), 0.004) * 0.8;
	vec3 deep = mix(vec3(0.74, 0.26, 0.05), vec3(0.62, 0.05, 0.08), wild);
	vec3 mid = mix(vec3(1.0, 0.56, 0.10), vec3(1.0, 0.25, 0.08), wild);
	vec3 hot = mix(vec3(1.0, 0.90, 0.56), vec3(1.0, 0.72, 0.38), wild);
	vec3 on = mix(deep, mid, smoothstep(0.36 - w, 0.36 + w, f));
	on = under ? on : mix(on, hot, smoothstep(0.74 - w, 0.74 + w, f));
	vec3 off = mix(vec3(0.045, 0.028, 0.14), vec3(0.11, 0.08, 0.30), smoothstep(0.55 - w, 0.55 + w, f));
	vec3 c = mix(off, on, smoothstep(0.1, 0.9, lit)) * (1.0 + 0.4 * max(lit - 1.0, 0.0));
	ALBEDO = mix(c, vec3(1.2), flash);
}
