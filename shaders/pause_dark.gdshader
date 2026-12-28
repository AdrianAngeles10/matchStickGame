shader_type canvas_item;
// Behind the pause menu. The match swings across and the game goes dark behind
// it, out of focus. What's left of the light comes from the match in the box.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 area = vec2(1600.0, 900.0);
uniform vec2 pivot = vec2(0.0, -900.0);   // what the match swings from, in pixels from the middle
uniform float angle = -2.0;               // where it is now
uniform float amount = 1.0;               // 0: nothing at all
uniform vec2 flame_at = vec2(0.0);
uniform float flame = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = (UV - 0.5) * area;
	vec2 d = px - pivot;
	// Angle from straight down, right is positive. Behind the match: larger.
	float a = atan(d.x, d.y);
	float t = floor(TIME * 24.0);
	float ragged = (soft_noise(px / 46.0 + t * 0.37) - 0.5) * 90.0 + (soft_noise(px / 15.0 - t * 0.61) - 0.5) * 26.0;
	float past = (a - angle) * length(d) + ragged;
	float inside = step(0.0, past) * step(0.001, amount);
	vec3 sharp = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec3 col = sharp;
	if (inside > 0.5) {
		float deep_in = clamp(past / 260.0, 0.0, 1.0);
		vec2 step_ = SCREEN_PIXEL_SIZE * 6.0 * deep_in;
		vec3 c = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float k = float(i) * 0.7854;
			c += textureLod(screen, SCREEN_UV + vec2(cos(k), sin(k)) * step_, 3.4 * deep_in).rgb;
		}
		c *= 0.125;
		float grey = dot(c, vec3(0.3, 0.55, 0.15));
		vec3 night = mix(vec3(grey), c, 0.55) * vec3(0.30, 0.24, 0.46) + vec3(0.012, 0.006, 0.026);
		// Rings of light around the match, like the ones on the box.
		float jump = floor(TIME * 12.0);
		float far = length(px - flame_at) / (640.0 * (1.0 + 0.045 * sin(jump * 2.4) + 0.03 * sin(jump * 5.1)));
		float lit = flame * (smoothstep(1.02, 0.98, far) * 0.20 + smoothstep(0.68, 0.65, far) * 0.22 + smoothstep(0.38, 0.35, far) * 0.26);
		vec3 warm = c * vec3(1.25, 0.86, 0.60) + vec3(0.055, 0.020, 0.010);
		col = mix(night, warm, lit);
		col *= 1.0 - 0.35 * smoothstep(0.45, 1.05, length(px / area) * 1.5);
		// Still burning at the edge.
		col = mix(vec3(0.49, 0.10, 0.23), col, smoothstep(0.0, 1.0, step(58.0, past)));
		col = mix(vec3(0.96, 0.576, 0.165), col, step(34.0, past));
		col = mix(vec3(1.0, 0.90, 0.55), col, step(14.0, past));
	}
	COLOR = vec4(mix(sharp, col, amount), 1.0);
}
