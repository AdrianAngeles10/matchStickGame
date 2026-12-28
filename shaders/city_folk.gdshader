shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// People out for the night, and what stands around in the street: flat, drawn, and
// turned toward you. INSTANCE_CUSTOM: which one, when, how fast.
uniform sampler2D folk : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 sheet = vec2(4.0, 2.0);
// 1 for somebody who rocks from foot to foot and gets out of his way.
uniform float alive = 1.0;
uniform vec3 hero = vec3(0.0, -999.0, 0.0);
uniform float bright = 0.95;
varying vec2 at;
void vertex() {
	float which = floor(INSTANCE_CUSTOM.r + 0.5);
	float t = TIME * (2.4 + INSTANCE_CUSTOM.b * 1.6) + INSTANCE_CUSTOM.g * 20.0;
	vec3 o = MODEL_MATRIX[3].xyz; vec3 to = CAMERA_POSITION_WORLD - o; float a = atan(to.x, to.z);
	float s = length(MODEL_MATRIX[1].xyz), w = length(MODEL_MATRIX[0].xyz);
	vec2 v = VERTEX.xy + vec2(0.0, 0.5);
	vec3 away = o - hero; away.y *= 0.6; float k = alive * (1.0 - smoothstep(1.2, 4.2, length(away)));
	away.y = 0.0; o += normalize(away + vec3(0.001)) * k * 1.9; o.y += abs(sin(TIME * 11.0 + INSTANCE_CUSTOM.g * 9.0)) * k * 0.55;
	float r = (sin(t) * 0.045 + sin(TIME * 22.0) * 0.06 * k) * alive; v = vec2(v.x * w / s + v.y * r, v.y + abs(sin(t)) * 0.018 * alive);
	vec3 p = o + vec3(cos(a), 0.0, -sin(a)) * v.x * s + vec3(0.0, v.y * s, 0.0);
	at = (vec2(mod(which, sheet.x), floor(which / sheet.x)) + UV) / sheet;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	vec4 c = texture(folk, at);
	float lamp = smoothstep(0.86, 0.95, c.r) * smoothstep(0.45, 0.7, c.g);
	ALBEDO = c.rgb * mix(vec3(0.62, 0.58, 0.80), vec3(1.1), lamp) * bright;
	ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5;
}
