shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "conductor.gdshaderinc"
// The Conductor's skin: the same flat palette shading as toon.gdshader, plus a drawn
// ink pattern on the second UVs. A stroke doesn't darken the color, it moves it one
// step along the palette row, so the hue shifts with it.
uniform sampler2D palette : source_color, filter_nearest;
uniform sampler2D palette_after : source_color, filter_nearest;
uniform sampler2D pattern : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ink = 1.0;            // 0: no pattern
uniform float spots = 0.0;          // fawn spots, they glow once he has changed
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.93, 0.7, 1.0);
uniform float tall = 10.0;
uniform float dark = 0.0;           // 1: a shape in the night
uniform float hue_drift = 1.0;      // colder towards the hooves, warmer towards the head

varying vec3 world;
varying vec3 local_pos;
varying vec3 v_shadow;
varying vec3 v_base;
varying vec3 v_light;

vec3 swatch(float col, float row, bool after) {
	vec2 at = vec2((clamp(col, 0.0, 3.0) + 0.5) / 4.0, (row + 0.5) / 8.0);
	return after ? textureLod(palette_after, at, 0.0).rgb : textureLod(palette, at, 0.0).rgb;
}

void vertex() {
	local_pos = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float b = burnt(world, local_pos);
	if ((burn == 1 && b > 0.0) || (burn == 2 && b < 0.0)) discard;
	bool after = burn != 1 && b > 0.0;
	float col = floor(UV.x * 4.0);
	float row = floor(UV.y * 8.0);
	vec3 p = texture(pattern, vec2(UV2.x, UV2.y)).rgb * ink;
	if (p.r > 0.5) col -= 1.0;
	else if (p.g > 0.5) col += 1.0;
	bool spot = spots > 0.5 && row < 0.5 && p.b > 0.5;
	if (spot) { row = after ? 6.0 : 2.0; col = after ? 3.0 : 2.0; }
	v_shadow = swatch(col - 1.0, row, after);
	v_base = swatch(col, row, after);
	v_light = swatch(col + 1.0, row, after);
	// Three broad steps of hue from hooves to head, with a brushed edge.
	float up = clamp((world.y - floor_y) / tall, 0.0, 1.0) * 3.0 + (b_noise(local_pos * vec3(2.0, 0.8, 2.0)) - 0.5) * 0.25;
	vec3 cast = mix(vec3(1.0), up < 0.8 ? vec3(0.74, 0.66, 1.12) : (up < 1.7 ? vec3(0.90, 0.84, 1.06) : vec3(1.04, 1.0, 0.94)), hue_drift);
	cast *= 1.0 - dark;
	v_shadow *= cast; v_base *= cast; v_light *= cast;
	vec3 glow = vec3(0.0);
	if (spot && after) glow = vec3(1.0, 0.66, 0.22) * 1.3;
	// The line itself: gold, ember, red, then charred.
	float d = burn == 1 ? -b : b;
	if (burn_line > -1.5 && d >= 0.0 && d < 0.55) glow = d < 0.12 ? vec3(1.6, 1.25, 0.6) : (d < 0.30 ? vec3(1.2, 0.50, 0.10) : vec3(0.62, 0.10, 0.10));
	bool lit = glow.r > 0.0;
	if (lit) { v_shadow = vec3(0.0); v_base = vec3(0.0); v_light = vec3(0.0); }
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	EMISSION = mix(lit ? glow : v_shadow, flash_color.rgb * 1.5, flash);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float lines = sin((local_pos.x * 0.8 + local_pos.y * 1.5 - local_pos.z * 0.6) * 11.0);
		float edge = nl - 0.14 * (0.5 + 0.5 * lines);
		float lit = step(0.02, edge) * step(0.4, ATTENUATION);
		float hot = step(0.72, nl) * lit;
		DIFFUSE_LIGHT += ((v_base - v_shadow) * lit + (v_light - v_base) * hot) * (1.0 - flash);
	} else {
		float b = step(0.08, nl) * 0.6 + step(0.6, nl) * 0.4;
		DIFFUSE_LIGHT += v_light * (LIGHT_COLOR / PI) * b * smoothstep(0.02, 0.5, ATTENUATION) * 0.3 * (1.0 - flash);
	}
}
