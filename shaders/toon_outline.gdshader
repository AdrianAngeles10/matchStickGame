shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "toon.gdshaderinc"
uniform vec4 ink : source_color = vec4(0.078, 0.051, 0.133, 1.0);
uniform float width = 0.016;

void vertex() {
	vec3 p = soft(VERTEX);
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(bend_normal(NORMAL, VERTEX), 0.0)).xyz);
	vec4 v = MODELVIEW_MATRIX * vec4(p, 1.0);
	// Uneven pen pressure, and a minimum thickness when far away.
	float pen = 0.75 + 0.5 * sin(p.x * 9.0 + p.y * 7.0) * sin(p.z * 8.0 + 1.0);
	v.xyz += n * (width + 0.0018 * max(-v.z - 4.0, 0.0)) * pen;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	ALBEDO = ink.rgb;
}
