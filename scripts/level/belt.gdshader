shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Conveyor belt: rubber slats and painted chevrons that crawl the way it
// carries you. Lit like the painted rooms (see shaders/house.gdshader).
uniform vec3 base_color : source_color = vec3(0.2);
uniform vec3 mark_color : source_color = vec3(0.96, 0.58, 0.16);
uniform float speed = 8.0;
global uniform float house_light;
global uniform float house_dark;
varying vec3 local_pos;
varying vec3 local_normal;
varying vec3 v_shadow;
varying vec3 v_base;
varying vec3 v_light;
varying vec3 v_candle;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 b = base_color;
	vec3 glow = vec3(0.0);
	if (local_normal.y > 0.5) {
		float along = -local_pos.z - TIME * speed;
		// Slats, each a slightly different shade, with a dark gap.
		float slat = fract(along * 0.8);
		float shade = fract(sin(floor(along * 0.8) * 12.9) * 43.7);
		b *= 0.90 + 0.22 * shade;
		b = mix(b, vec3(0.92, 0.56, 0.60) * 0.5, smoothstep(0.80, 0.86, slat) * 0.35);
		b *= 1.0 - 0.62 * step(0.93, slat);
		float v = fract((along + abs(fract(local_pos.x / 4.0) - 0.5) * 3.0) / 4.0);
		// Worn paint: the marks break up a little.
		float worn = step(0.12, fract(sin(floor(local_pos.x * 5.0) * 7.1 + floor(along * 0.8) * 3.3) * 91.7));
		float mark = step(0.80, v) * worn;
		b = mix(b, mark_color, mark * 0.85);
		glow = mark_color * mark * 0.16;
	}
	vec3 s = mix(b, vec3(0.10, 0.09, 0.30), 0.55);
	vec3 l = mix(b, vec3(1.0, 0.80, 0.55), 0.30);
	v_candle = l;
	float d = house_dark * (1.0 - house_light);
	v_shadow = s * mix(vec3(1.0), vec3(0.14, 0.16, 0.32), d);
	v_base = b * mix(vec3(1.0), vec3(0.20, 0.22, 0.38), d);
	v_light = l * mix(vec3(1.0), vec3(0.32, 0.30, 0.44), d);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	EMISSION = v_shadow + glow;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(0.02, 0.14, nl) * smoothstep(0.35, 0.55, ATTENUATION);
		DIFFUSE_LIGHT += (v_base - v_shadow) * lit;
	} else {
		float a = ATTENUATION * (0.75 + 0.5 * clamp(nl, 0.0, 1.0));
		float ring = smoothstep(0.03, 0.06, a) * 0.35 + smoothstep(0.14, 0.19, a) * 0.35 + smoothstep(0.42, 0.50, a) * 0.3;
		DIFFUSE_LIGHT += v_candle * (LIGHT_COLOR / PI) * ring * smoothstep(0.0, 0.12, nl) * 0.52;
	}
}
