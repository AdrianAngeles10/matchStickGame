shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Arrows over the crane yard. A bright pulse runs along them, the way the crate will go.
void fragment() {
	float run = fract(UV.x * 0.10 - TIME * 0.9);
	float k = step(0.72, run);
	ALBEDO = mix(vec3(0.80, 0.36, 0.05), vec3(1.0, 0.76, 0.24), k);
}
