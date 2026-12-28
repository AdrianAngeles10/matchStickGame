shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Paper birds in a loose flock, going round and round. INSTANCE_CUSTOM: when, how wide, how high, how fast.
uniform vec4 tint : source_color = vec4(0.16, 0.10, 0.26, 1.0);
uniform vec4 rim : source_color = vec4(0.80, 0.55, 0.62, 1.0);
varying float edge;
void vertex() {
	float t = TIME * (0.10 + INSTANCE_CUSTOM.a * 0.03) + INSTANCE_CUSTOM.r * 0.9;
	float r = 46.0 + INSTANCE_CUSTOM.g * 22.0 + sin(t * 2.3) * 9.0;
	float flap = sin(TIME * (7.0 + INSTANCE_CUSTOM.a * 3.0) + INSTANCE_CUSTOM.r * 40.0) * (0.35 + 0.65 * step(0.0, sin(TIME * 0.7 + INSTANCE_CUSTOM.g * 9.0)));
	vec3 v = VERTEX; edge = UV.x; v.y += abs(v.x) * flap * 0.7;
	vec3 at = vec3(cos(t) * r, INSTANCE_CUSTOM.b * 12.0 + sin(t * 3.1) * 4.0, sin(t) * r * 0.8);
	vec3 f = normalize(vec3(-sin(t), 0.0, cos(t) * 0.8)); vec3 s = normalize(cross(vec3(0.0, 1.0, 0.0), f)); vec3 u = normalize(vec3(0.0, 1.0, 0.0) - s * 0.35);
	VERTEX = at + s * v.x + u * v.y + f * v.z;
}
void fragment() { ALBEDO = mix(tint.rgb, rim.rgb, step(0.86, edge)); }
