shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// A painted moon with rings of haze around it. Always faces you.
global uniform float house_light;
uniform vec4 pale : source_color = vec4(1.0, 0.93, 0.76, 1.0);
uniform vec4 shade : source_color = vec4(0.86, 0.68, 0.62, 1.0);
uniform vec4 haze : source_color = vec4(0.42, 0.44, 0.78, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float blob(vec2 p, vec2 at, float r) {
	vec2 d = p - at;
	float a = atan(d.y, d.x);
	return smoothstep(r, r - 0.018, length(d) * (1.0 + 0.07 * sin(a * 3.0 + at.x * 20.0) + 0.04 * sin(a * 7.0)));
}

void fragment() {
	vec2 p = (UV - 0.5) * 4.6;
	float r = length(p);
	float a = atan(p.y, p.x);
	float edge = 1.0 + 0.012 * sin(a * 5.0) + 0.008 * sin(a * 11.0 + 1.0);
	float disc = smoothstep(edge, edge - 0.02, r);
	// Seas and craters, and a soft step of shadow down one side.
	float sea = max(max(blob(p, vec2(-0.28, -0.30), 0.34), blob(p, vec2(0.22, -0.02), 0.26)), max(blob(p, vec2(-0.10, 0.42), 0.20), blob(p, vec2(0.52, 0.38), 0.13)));
	sea = max(sea, max(blob(p, vec2(-0.62, 0.16), 0.12), blob(p, vec2(0.44, -0.50), 0.15)));
	float side = smoothstep(0.02, 0.05, length(p - vec2(-0.24, -0.20)) - 0.98 + 0.03 * sin(a * 6.0));
	vec3 c = mix(pale.rgb, shade.rgb, sea * 0.55);
	c = mix(c, c * vec3(0.74, 0.66, 0.84), side * 0.8);
	// Three steps of glow.
	float ring = smoothstep(1.32, 1.28, r) * 0.20 + smoothstep(1.72, 1.66, r) * 0.13 + smoothstep(2.26, 2.18, r) * 0.08;
	ALBEDO = mix(haze.rgb, c, disc);
	// Gone by morning.
	ALPHA = max(disc, ring) * (1.0 - smoothstep(0.1, 0.8, house_light));
}
