shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_opaque;
// The painted city on the horizon (models/city/*.png). Dark paint, bright
// windows, and the bottom of it sinks into the night haze.
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_disable;
// How much of the color is left in the dark, and what it fades into.
uniform float night : hint_range(0.0, 1.0) = 0.42;
uniform float haze : hint_range(0.0, 1.0) = 0.25;
uniform vec3 air : source_color = vec3(0.17, 0.17, 0.38);
// 0 hidden behind the haze, 1 all there.
uniform float show : hint_range(0.0, 1.0) = 1.0;
global uniform float house_light;

void fragment() {
	vec4 t = texture(paint, UV);
	// Lit windows and flames are the only things painted this yellow.
	float lamp = smoothstep(0.78, 0.92, t.r) * smoothstep(0.24, 0.42, t.g) * (1.0 - smoothstep(0.10, 0.30, t.b));
	vec3 dark = t.rgb * night * vec3(0.80, 0.86, 1.20);
	vec3 day = t.rgb * vec3(1.05, 0.86, 0.82);
	vec3 c = mix(dark, day, house_light);
	float low = smoothstep(0.45, 1.0, UV.y);
	c = mix(c, air, clamp(haze + low * 0.45, 0.0, 1.0));
	float twinkle = 0.88 + 0.12 * sin(TIME * 2.3 + UV.x * 190.0 + floor(UV.y * 40.0) * 1.7);
	c = mix(c, t.rgb * 1.55 * twinkle, lamp * (1.0 - low * 0.35));
	ALBEDO = mix(air, c, smoothstep(0.0, 0.8, show));
	ALPHA = t.a * smoothstep(0.0, 0.25, show);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
