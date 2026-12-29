shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;
// Telephone wires high over the city. A flat ribbon that always faces you, never thinner
// than a line on the page, so it doesn't flicker from far away.
// UV: metres along the line, side. UV2: how far it sways, which lamp feeds it (0: none).
// COLOR: where in its sway it is, how thick.
uniform vec4 ink : source_color = vec4(0.065, 0.045, 0.13, 1.0);
uniform vec4 sheen : source_color = vec4(0.50, 0.36, 0.66, 1.0);
uniform vec4 warm : source_color = vec4(0.93, 0.47, 0.22, 1.0);
uniform vec4 bright : source_color = vec4(1.0, 0.86, 0.50, 1.0);
// How far up its line the light of each lamp has come, 0 to 1.
uniform vec4 fed = vec4(0.0);
uniform float longest = 130.0;
varying float along;
varying float reach;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 0.7 + COLOR.r * 40.0;
	p += vec3(sin(t), 0.25 * sin(t * 1.7), cos(t * 0.8)) * UV2.x;
	vec3 d = mat3(MODEL_MATRIX) * NORMAL, to = CAMERA_POSITION_WORLD - p;
	vec3 side = normalize(cross(d, to) + vec3(0.00001));
	if (side.y < 0.0) side = -side;
	p += side * UV.y * max(COLOR.g * 0.5, 0.0017 * length(to));
	along = UV.x;
	int who = int(UV2.y + 0.5);
	reach = who > 0 ? fed[who - 1] * longest : -1.0;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	// The moon on its back, ink below.
	vec3 c = UV.y > -0.2 ? sheen.rgb : ink.rgb;
	if (along < reach) {
		c = mix(warm.rgb, bright.rgb, step(0.1, UV.y) * 0.35);
		// A bright bit runs up to the tower, one after the other.
		float run = fract(along / 34.0 - TIME * 0.5);
		c = mix(c, bright.rgb * 1.5, smoothstep(0.86, 0.97, run) * step(run, 0.985));
	}
	ALBEDO = c;
}
