shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled, fog_disabled;
// Light round a lamp, in two flat steps with a hand-cut edge. It hangs behind the lamp,
// so it never washes over the posts in front.
instance uniform float power = 1.0;
instance uniform float wild = 0.0;
instance uniform float seed = 0.0;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, to = normalize(CAMERA_POSITION_WORLD - o);
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), to)), u = cross(to, r);
	vec3 p = o + (r * VERTEX.x + u * VERTEX.y) * length(MODEL_MATRIX[0].xyz) - to * 1.1;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = atan(q.y, q.x);
	float r = length(q) * (1.0 + 0.022 * sin(a * 3.0 + seed) + 0.014 * sin(a * 5.0 - seed * 1.7));
	float e = fwidth(r) + 0.004;
	float k = (1.0 - smoothstep(0.92 - e, 0.92 + e, r)) * 0.40 + (1.0 - smoothstep(0.60 - e, 0.60 + e, r)) * 0.60;
	ALBEDO = mix(vec3(0.62, 0.23, 0.07), vec3(0.16, 0.42, 0.38), wild) * k * power * 0.34;
}
