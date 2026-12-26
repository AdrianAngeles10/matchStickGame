shader_type canvas_item;
// Behind the pause menu: the game, out of focus and gone plum.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform vec4 tint : source_color = vec4(0.047, 0.027, 0.086, 1.0);

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 5.0 * amount;
	vec3 c = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		c += textureLod(screen, SCREEN_UV + vec2(cos(a), sin(a)) * px, 3.0 * amount).rgb;
	}
	c *= 0.125;
	// Darker toward the left, where the words are.
	float side = mix(0.78, 0.50, smoothstep(0.0, 0.9, SCREEN_UV.x));
	COLOR = vec4(mix(c, tint.rgb, side * amount), 1.0);
}
