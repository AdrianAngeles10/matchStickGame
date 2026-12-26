shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Painted rooms: the characters' flat, hue-shifted shading plus normal maps.
// Each color is a shadow / base / light trio. Shadows lean blue, lights lean yellow.
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;   // R tone, G second color, B ink
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bump = 1.0;
uniform float tone_power = 1.0;
uniform vec4 shadow_a : source_color;
uniform vec4 base_a : source_color;
uniform vec4 light_a : source_color;
uniform vec4 shadow_b : source_color;
uniform vec4 base_b : source_color;
uniform vec4 light_b : source_color;
uniform float glow = 0.0;
// 0 = dusk, nobody home. 1 = every candle lit. Set while playing.
global uniform float house_light;
// How dark the evening is: 0 is bright, 1 is nearly night.
global uniform float house_dark;

varying vec3 v_shadow;
varying vec3 v_base;
varying vec3 v_light;
varying vec3 v_candle;
varying float v_tone;

void fragment() {
	vec3 t = texture(detail, UV).rgb;
	float m = smoothstep(0.4, 0.6, t.g);
	float tone = (t.r - 0.5) * 2.0 * tone_power + (COLOR.b - 0.5) * 0.9;
	vec3 s = mix(shadow_a.rgb, shadow_b.rgb, m);
	vec3 b = mix(base_a.rgb, base_b.rgb, m);
	vec3 l = mix(light_a.rgb, light_b.rgb, m);
	// Loose steps of paint instead of a smooth blend.
	b = mix(b, l, smoothstep(0.24, 0.32, tone) * 0.45);
	b = mix(b, s, smoothstep(0.22, 0.30, -tone) * 0.38);
	// Corners fall into shadow with a brushy edge.
	float ao = smoothstep(-0.12, 0.12, COLOR.r - 0.5 + tone * 0.30);
	b = mix(mix(s, b, 0.35), b, ao);
	l = mix(b, l, ao);
	s = mix(s * vec3(0.80, 0.82, 0.95), s, ao);
	b = mix(b, s * 0.8, t.b * 0.75);
	l = mix(l, s, t.b * 0.75);
	s = mix(s, s * vec3(0.62, 0.60, 0.75), t.b * 0.75);
	// Painted temperature drift: green channel below half cools, above warms.
	float w = COLOR.g - 0.5;
	vec3 cool = vec3(0.10, 0.13, 0.33);
	vec3 warm = vec3(1.0, 0.62, 0.30);
	b = mix(b, w < 0.0 ? cool : warm, abs(w) * 0.5);
	s = mix(s, w < 0.0 ? cool * 0.7 : vec3(0.35, 0.12, 0.22), abs(w) * 0.5);
	// Candles and his own flame show the paint's true color, whatever the hour.
	v_candle = l;
	// Evening grade: deep blue shadows, muted lights. Morning lifts it.
	float d = house_dark * (1.0 - house_light);
	s *= mix(vec3(1.0), vec3(0.09, 0.12, 0.28), d);
	b *= mix(vec3(0.97), vec3(0.15, 0.18, 0.34), d);
	l *= mix(vec3(0.97), vec3(0.30, 0.28, 0.42), d);
	v_shadow = s;
	v_base = b;
	v_light = l;
	v_tone = tone;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = bump;
	EMISSION = mix(s, light_a.rgb * mix(vec3(1.1), vec3(0.62, 0.42, 0.32), d), glow);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(0.02, 0.14, nl + v_tone * 0.06) * smoothstep(0.35, 0.55, ATTENUATION);
		float hot = smoothstep(0.86, 0.90, nl + v_tone * 0.12) * lit;
		DIFFUSE_LIGHT += ((v_base - v_shadow) * lit + (v_light - v_base) * hot) * (1.0 - glow);
	} else {
		// Candlelight falls off in soft painted rings.
		float a = ATTENUATION * (0.75 + 0.5 * clamp(nl, 0.0, 1.0)) + v_tone * 0.02;
		float ring = smoothstep(0.03, 0.06, a) * 0.35 + smoothstep(0.14, 0.19, a) * 0.35 + smoothstep(0.42, 0.50, a) * 0.3;
		DIFFUSE_LIGHT += v_candle * (LIGHT_COLOR / PI) * ring * smoothstep(0.0, 0.12, nl) * 0.52 * (1.0 - glow);
	}
}
