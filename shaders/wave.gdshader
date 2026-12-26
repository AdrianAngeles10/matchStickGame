shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// A shockwave you can jump: a low ragged wall that runs outwards at one steady speed.
uniform float radius = 1.0;
uniform float width = 1.3;
uniform float tall = 0.95;
uniform float fade = 0.0;
uniform vec4 front : source_color = vec4(1.0, 0.843, 0.4, 1.0);
uniform vec4 back : source_color = vec4(0.784, 0.212, 0.184, 1.0);
varying float up;

void vertex() {
	float a = UV.x * TAU;
	float crest = 1.0 - abs(UV.y * 2.0 - 1.0);
	float t = floor(TIME * 15.0) / 15.0;
	float ragged = 0.72 + 0.20 * sin(a * 23.0 + t * 9.0) + 0.16 * sin(a * 41.0 - t * 13.0);
	float r = max(radius - UV.y * width, 0.05);
	VERTEX = vec3(cos(a) * r, crest * tall * ragged * (1.0 - fade), sin(a) * r);
	up = crest;
}

void fragment() {
	vec3 c = UV.y < 0.5 ? front.rgb : back.rgb;
	if (up < 0.16) c = vec3(0.078, 0.051, 0.133);
	ALBEDO = c * 1.15;
}
