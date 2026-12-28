shader_type spatial;
render_mode unshaded, shadows_disabled;
// The flame in the pause menu: one flat color per layer, redrawn 15 times a
// second, like his hair.
uniform vec4 color : source_color = vec4(0.96, 0.576, 0.165, 1.0);
uniform vec3 wind = vec3(0.0);
uniform float layer = 0.0;
void vertex() {
	float t = floor(TIME * 15.0) / 15.0;
	float h = clamp((VERTEX.y - 0.10) / 1.1, 0.0, 1.0);
	VERTEX.x += (sin(VERTEX.y * 5.6 - t * 13.0 + layer) * 0.13 + sin(VERTEX.y * 11.0 - t * 23.0) * 0.05) * h;
	VERTEX.x += sign(VERTEX.x) * sin(VERTEX.y * 9.0 - t * 17.0 + layer * 2.0) * 0.045 * h * (1.0 - h);
	VERTEX.y += (sin(t * 17.0 + layer) * 0.10 + sin(t * 9.7) * 0.06) * h;
	VERTEX += wind * (h * h + 0.25 * h);
}
void fragment() { ALBEDO = color.rgb; }
