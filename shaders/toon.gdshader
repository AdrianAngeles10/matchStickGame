shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "toon.gdshaderinc"
// Flat, hue-shifted shading from one palette (models/textures/palette.png).
// Each palette row is deep / shadow / base / light. Shadows go violet, lights go yellow.
uniform sampler2D palette : source_color, filter_nearest;
uniform sampler2D drawn : source_color, filter_linear_mipmap;
uniform int mode = 0;               // 0 palette, 1 drawn face, 2 drawn pattern (wings)
uniform float expression = 0.0;     // 0 normal, 1 blink, 2 hurt, 3 attack
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.93, 0.7, 1.0);
uniform float hatch = 1.0;
uniform float gloom = 0.0;          // 1: only lit by lamps, for scenes in the dark

varying vec3 local_pos;
varying vec3 v_shadow;
varying vec3 v_base;
varying vec3 v_light;

vec3 swatch(float col, float row) {
	return textureLod(palette, vec2((clamp(col, 0.0, 3.0) + 0.5) / 4.0, (row + 0.5) / 8.0), 0.0).rgb;
}

void vertex() {
	local_pos = VERTEX;
	NORMAL = bend_normal(NORMAL, VERTEX);
	VERTEX = soft(VERTEX);
}

void fragment() {
	if (mode == 0) {
		float col = floor(UV.x * 4.0);
		float row = floor(UV.y * 8.0);
		v_shadow = swatch(col - 1.0, row);
		v_base = swatch(col, row);
		v_light = swatch(col + 1.0, row);
	} else if (mode == 1) {
		// Line boil: the drawing jitters a little, like hand-drawn frames.
		float f = floor(TIME * 7.0);
		vec2 j = (fract(sin(vec2(f * 12.9, f * 78.2)) * 43758.5) - 0.5) * 0.004;
		vec4 t = texture(drawn, UV + j + vec2(expression * 0.25, 0.0));
		if (t.a < 0.5) discard;
		v_base = t.rgb * (1.0 + 0.7 * smoothstep(0.35, 0.8, t.r));
		v_shadow = v_base;
		v_light = v_base;
	} else {
		v_base = texture(drawn, UV).rgb;
		v_shadow = v_base * vec3(0.42, 0.34, 0.62) + vec3(0.012, 0.004, 0.03);
		v_light = min(v_base * vec3(1.35, 1.2, 1.0) + vec3(0.03, 0.01, 0.0), vec3(1.0));
	}
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	EMISSION = mix(v_shadow * (1.0 - gloom * (mode == 1 ? 0.35 : 1.0)), flash_color.rgb * 1.5, flash);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		// Ink-hatched edge between light and shadow.
		float lines = sin((local_pos.x * 0.8 + local_pos.y * 1.5 - local_pos.z * 0.6) * 62.0);
		float edge = nl - hatch * 0.14 * (0.5 + 0.5 * lines);
		float lit = step(0.02, edge) * step(0.4, ATTENUATION);
		float hot = step(0.72, nl) * lit;
		DIFFUSE_LIGHT += ((v_base - v_shadow) * lit + (v_light - v_base) * hot) * (1.0 - flash);
	} else {
		float b = step(0.08, nl) * 0.6 + step(0.6, nl) * 0.4;
		DIFFUSE_LIGHT += v_light * (LIGHT_COLOR / PI) * b * smoothstep(0.02, 0.5, ATTENUATION) * 0.3 * (1.0 - flash);
	}
}
