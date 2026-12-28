shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
// Light around a sign: soft, and gone before it reaches the next house.
uniform vec4 tint : source_color = vec4(0.9, 0.3, 0.4, 1.0);
uniform float power = 0.5;
void vertex() {
	// It stands straight up like the sign, turns to you, and stays behind it.
	vec3 o = MODEL_MATRIX[3].xyz, to = CAMERA_POSITION_WORLD - o; to.y = 0.0; to = normalize(to); vec3 r = vec3(to.z, 0.0, -to.x);
	vec3 p = o + r * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0) - to * 1.6;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float r = max(1.0 - length(UV - 0.5) * 2.0, 0.0);
	ALBEDO = tint.rgb * power; ALPHA = r * r * 0.75;
}
