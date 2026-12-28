shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// The ink line around the parts of the matchbox.
uniform vec4 ink : source_color = vec4(0.078, 0.051, 0.133, 1.0);
uniform float width = 0.05;
uniform bool boxy = true;           // corners stay closed on a box
void vertex() {
	VERTEX += (boxy ? sign(VERTEX) : normalize(NORMAL)) * width * (0.85 + 0.3 * sin(VERTEX.x * 3.0 + VERTEX.y * 5.0));
}
void fragment() { ALBEDO = ink.rgb; }
