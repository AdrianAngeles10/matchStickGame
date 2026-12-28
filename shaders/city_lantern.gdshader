shader_type spatial;
render_mode unshaded, shadows_disabled;
// Paper lanterns on a string. COLOR is the paper, the light is inside.
varying vec3 p;
varying vec3 tint;
varying vec3 vn;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float a = sin(TIME * 1.1 + o.x * 0.7 + o.z * 0.9) * 0.10;
	VERTEX.xy += vec2(-VERTEX.y, 0.0) * a;
	p = VERTEX; tint = COLOR.rgb; vn = NORMAL;
}
void fragment() {
	float rib = abs(fract(p.y * 3.2) - 0.5) * 2.0;
	float cap = step(0.62, abs(p.y));
	float mid = 1.0 - abs(p.y) * 1.1;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 hot = mix(tint, vec3(1.0, 0.90, 0.62), 0.55 * mid * face);
	vec3 c = mix(tint * vec3(0.62, 0.36, 0.42), hot * 1.12, smoothstep(0.15, 0.75, face * 0.6 + mid * 0.5));
	c *= mix(0.74, 1.0, smoothstep(0.0, 0.35, rib));
	ALBEDO = mix(c, vec3(0.12, 0.06, 0.16), cap);
}
