shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float progress = 0.0;
uniform vec4 color : source_color = vec4(0.96, 0.576, 0.165, 1.0);
uniform vec4 color2 : source_color = vec4(0.49, 0.1, 0.235, 1.0);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// Dissolves in diagonal ink strokes.
	float s = 0.5 + 0.5 * sin((w.x + w.y * 1.6 + w.z) * 26.0);
	if (s < progress * 1.1) discard;
	ALBEDO = mix(color.rgb, color2.rgb, step(0.35, progress));
}
