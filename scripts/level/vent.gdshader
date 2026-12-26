shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Streaks of hot air. Fades out toward the top.
uniform float tall = 14.0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float h = p.y / tall + 0.5;
	float x = p.x + p.z;
	float lane = floor(x * 1.6);
	float r = fract(sin(lane * 91.7) * 4375.5);
	float s = fract(h * 1.7 - TIME * (0.9 + r * 0.7) + r * 7.0);
	float streak = smoothstep(0.62, 0.66, s) * step(0.25, fract(x * 1.6)) * step(fract(x * 1.6), 0.6);
	ALBEDO = mix(vec3(0.96, 0.58, 0.16), vec3(1.0, 0.84, 0.4), streak);
	ALPHA = (0.07 + streak * 0.35) * (1.0 - smoothstep(0.55, 1.0, h));
	if (abs(NORMAL.y) > 0.9) ALPHA *= 0.0;
}
