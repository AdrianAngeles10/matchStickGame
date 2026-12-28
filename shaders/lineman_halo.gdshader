shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled;
// Soft light round a lamp. It melts away where something stands in it, so
// there is never a hard cut through his posts.
instance uniform float power : instance_index(8) = 1.0;
instance uniform float wild : instance_index(7) = 0.0;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
varying float far;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, to = normalize(CAMERA_POSITION_WORLD - o);
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), to)), u = cross(to, r);
	vec3 p = o + (r * VERTEX.x + u * VERTEX.y) * length(MODEL_MATRIX[0].xyz);
	far = -(VIEW_MATRIX * vec4(o, 1.0)).z;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float e = fwidth(r) + 0.01;
	float k = pow(max(1.0 - r, 0.0), 1.6) + 0.10 * (1.0 - smoothstep(0.50 - e, 0.50, r));
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth, SCREEN_UV).r, 1.0);
	float behind = -v.z / v.w - far;
	ALBEDO = mix(vec3(0.62, 0.25, 0.07), vec3(0.62, 0.10, 0.06), wild) * k * power * 0.62 * smoothstep(0.4, 3.0, behind);
}
