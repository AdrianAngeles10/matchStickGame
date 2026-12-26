shader_type canvas_item;
// Edges of the screen go dusky blue while everything is in slow motion.

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color : source_color = vec3(0.10, 0.11, 0.30);

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float edge = smoothstep(0.35, 1.45, length(p * vec2(0.92, 1.0)));
	COLOR = vec4(color, edge * 0.72 * amount);
}
