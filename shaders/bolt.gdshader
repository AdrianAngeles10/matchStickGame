shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Drawn lightning: white in the middle, mint around it, an ink edge.
varying vec2 w;
void vertex() { w = UV2; }
void fragment() {
	float a = abs(UV.y) * w.y;
	ALBEDO = a > w.x ? vec3(0.007, 0.004, 0.016) : (a > w.x * 0.55 ? vec3(0.28, 0.75, 0.62) : vec3(1.25, 1.5, 1.4));
}
