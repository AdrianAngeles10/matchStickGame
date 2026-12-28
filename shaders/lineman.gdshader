shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "conductor.gdshaderinc"
// The Lineman's posts: white paint in three flat steps, white, lilac, violet. The hue
// shifts with every step. A live current climbs him when he changes (burn_line) and
// everything under it has his second colors.
uniform sampler2D palette : source_color, filter_nearest;
uniform sampler2D palette_after : source_color, filter_nearest;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(0.85, 1.0, 0.94, 1.0);
uniform float tall = 17.0;
uniform float dark = 0.0;           // 1: a shape in the night
uniform float hue_drift = 1.0;      // colder at his feet, warmer under his lamps

varying vec3 world;
varying vec3 local_pos;
varying vec3 v_deep;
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
	bool after = b > 0.0;
	float col = floor(UV.x * 4.0);
	float row = floor(UV.y * 8.0);
	v_deep = swatch(col - 2.0, row, after);
	v_shadow = swatch(col - 1.0, row, after);
	v_base = swatch(col, row, after);
	v_light = swatch(col + 1.0, row, after);
	float up = clamp((world.y - floor_y) / tall, 0.0, 1.0) * 3.0 + (b_noise(local_pos * vec3(1.6, 0.7, 1.6)) - 0.5) * 0.2;
	vec3 cast = mix(vec3(1.0), up < 0.55 ? vec3(0.80, 0.80, 1.06) : (up < 1.3 ? vec3(0.93, 0.91, 1.03) : vec3(1.0, 0.99, 0.96)), hue_drift) * (1.0 - dark);
	v_deep *= cast; v_shadow *= cast; v_base *= cast; v_light *= cast;
	// The current itself, only while it is on its way up.
	bool lit = burn_line > -1.5 && burn_line < tall + 2.0 && abs(b) < 0.34;
	if (lit) { v_deep = vec3(0.0); v_shadow = vec3(0.0); v_base = vec3(0.0); v_light = vec3(0.0); }
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	EMISSION = mix(lit ? (abs(b) < 0.14 ? vec3(1.3, 1.6, 1.45) : vec3(0.35, 0.95, 0.80)) : v_deep, flash_color.rgb * 1.4, flash);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		// Drawn light: it mostly comes from over your left shoulder, wherever the moon is,
		// so he stays white. The moon only bends the edge and throws the shadows.
		float key = dot(NORMAL, normalize(vec3(-0.50, 0.62, 0.60)));
		float edge = mix(nl, key, 0.78) + 0.05 * sin(local_pos.y * 2.6 + local_pos.x * 3.1);
		float mid = step(-0.32, edge);
		float lit = step(0.16, edge) * step(0.4, max(ATTENUATION, step(0.72, edge)));
		DIFFUSE_LIGHT += ((v_shadow - v_deep) * mid + (v_base - v_shadow) * lit) * (1.0 - flash);
	} else {
		float b = step(0.10, nl) * 0.6 + step(0.62, nl) * 0.4;
		DIFFUSE_LIGHT += v_light * (LIGHT_COLOR / PI) * b * smoothstep(0.02, 0.5, ATTENUATION) * 0.26 * (1.0 - flash);
	}
}
