shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#define BENT
#include "lineman.gdshaderinc"
// The ink line: the same shape a little bigger, inside out. Never thinner than a pixel
// and a half on screen, so it doesn't crawl or break up far away.
uniform float width = 0.035;
uniform float flash = 0.0;
uniform float sink = 0.18;            // how much deeper it lies than what it goes round
uniform vec4 ink : source_color = vec4(0.078, 0.047, 0.141, 1.0);
void vertex() {
	vec3 v = VERTEX, n = NORMAL;
#ifdef BENT
	bend(v, n);
#endif
	vec3 w = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	vec3 wn = normalize(MODEL_NORMAL_MATRIX * n);
	float far = length(CAMERA_POSITION_WORLD - w);
	float pixel = far * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	w += wn * clamp(width, pixel * 1.4, pixel * 4.5);
	// Drawn as if it lay a bit deeper: the line shows round him and where one piece hangs
	// in front of another, but never fights with the surface it touches.
	vec4 c = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	vec4 deep = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w + normalize(w - CAMERA_POSITION_WORLD) * sink, 1.0);
	POSITION = vec4(c.xy, deep.z / deep.w * c.w, c.w);
}
void fragment() { ALBEDO = mix(ink.rgb, vec3(1.2), flash); }
