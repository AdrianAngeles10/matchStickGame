shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// A column of light: strong at the floor, gone at the top.

uniform vec3 color : source_color = vec3(1.0, 0.42, 0.24);

void fragment() {
	float k = clamp(UV.y * 2.0, 0.0, 1.0);
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.4);
	ALBEDO = color;
	ALPHA = k * k * rim * 0.34;
}
