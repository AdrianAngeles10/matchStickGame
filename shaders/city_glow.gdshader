shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Warm light over the city, strongest just above the roofs.
uniform vec3 color : source_color = vec3(0.95, 0.42, 0.24);
uniform float power = 0.5;

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.72)) * vec2(2.0, 2.6);
	float k = exp(-dot(p, p) * 3.2) * smoothstep(1.0, 0.86, UV.y) * smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x);
	ALBEDO = color * k * power;
}
