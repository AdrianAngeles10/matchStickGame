shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "conductor.gdshaderinc"
// Same uneven ink line as toon_outline.gdshader, burning away with whatever it goes round.
uniform vec4 ink : source_color = vec4(0.078, 0.051, 0.133, 1.0);
uniform float width = 0.034;
varying vec3 world;
varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float pen = 0.72 + 0.55 * sin(VERTEX.x * 4.0 + VERTEX.y * 3.0) * sin(VERTEX.z * 3.5 + 1.0);
	v.xyz += n * (width + 0.0018 * max(-v.z - 8.0, 0.0)) * pen;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	float b = burnt(world, local_pos);
	if ((burn == 1 && b > 0.0) || (burn == 2 && b < 0.0)) discard;
	ALBEDO = ink.rgb;
}
