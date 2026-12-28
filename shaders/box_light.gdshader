shader_type canvas_item;
render_mode blend_premul_alpha;
// Lies over the printed front of the matchbox: dark far from the match, warm near it.
uniform vec2 area = vec2(1080.0, 760.0);
uniform vec2 flame_at = vec2(-400.0, 100.0);
uniform float flame = 1.0;
uniform float dim = 0.34;
void fragment() {
	vec2 px = UV * area;
	float jump = floor(TIME * 12.0);
	float far = length(px - flame_at) / (760.0 * (1.0 + 0.045 * sin(jump * 2.4) + 0.03 * sin(jump * 5.1)));
	float ring = flame * (smoothstep(1.51, 1.49, far) * 0.34 + smoothstep(1.01, 0.99, far) * 0.33 + smoothstep(0.66, 0.64, far) * 0.33);
	vec3 add = vec3(0.20, 0.055, 0.02) * flame * (smoothstep(1.01, 0.99, far) * 0.25 + smoothstep(0.66, 0.64, far) * 0.45);
	COLOR = vec4(add, dim * (1.0 - ring));
}
