shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The fire around a match, drawn flat: a few tongues in three colors on a card that
// always stands behind whoever it belongs to.
uniform vec2 size = vec2(3.0, 4.0);
// How wide and tall the thing inside it is.
uniform vec2 inside = vec2(0.5, 1.0);
uniform float behind = 0.5;
uniform float strength = 1.0;
uniform vec3 trail = vec3(0.0);   // where the tips are blown to
uniform float seed = 0.0;
uniform vec4 rim : source_color = vec4(0.72, 0.10, 0.26, 1.0);
uniform vec4 mid : source_color = vec4(0.98, 0.40, 0.14, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.78, 0.30, 1.0);
varying vec2 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 to = normalize(CAMERA_POSITION_WORLD - o);
	vec3 r = normalize(cross(vec3(0, 1, 0), to));
	vec3 u = normalize(mix(vec3(0, 1, 0), cross(to, r), 0.75));
	at = VERTEX.xy * size;
	float high = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	// Far away it gets a little bigger, so he never gets lost.
	float grow = 1.0 + clamp((distance(CAMERA_POSITION_WORLD, o) - 12.0) * 0.022, 0.0, 1.1);
	vec3 p = o + (r * at.x + u * at.y) * grow + trail * high * high - to * behind;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	// Distance to a standing capsule, pulled up into tongues by noise that climbs.
	float t = floor(TIME * 14.0) / 14.0 + seed;
	vec2 p = at;
	float up = clamp((p.y + inside.y) / (inside.y * 2.0), -0.3, 1.8);
	float wob = noise(vec2(p.x * 2.1 + seed, p.y * 1.3 - t * 3.4)) * 0.62 + noise(vec2(p.x * 4.6 - seed, p.y * 2.6 - t * 5.2)) * 0.38;
	p.x += (noise(vec2(seed, p.y * 1.1 - t * 2.4)) - 0.5) * 0.5 * max(up, 0.0);
	float y = p.y - clamp(p.y, -inside.y, inside.y);
	if (y > 0.0) y *= 0.50;
	float d = length(vec2(max(abs(p.x) - inside.x * mix(1.0, 0.45, clamp(up, 0.0, 1.0)), 0.0), y));
	float f = d - (wob - 0.30) * mix(0.35, 1.05, clamp(up, 0.0, 1.0));
	float edge = max(fwidth(f), 0.004);
	// Thin at the foot, so it never ends in a straight line on the floor.
	f += smoothstep(0.55, -0.15, up) * 0.55;
	// And done before the card is, or the tips look cut off.
	f += smoothstep(0.60, 0.94, length(at / size * vec2(1.7, 1.9))) * 1.1;
	float a = 1.0 - smoothstep(0.34 - edge, 0.34 + edge, f);
	float b = 1.0 - smoothstep(0.17 - edge, 0.17 + edge, f);
	float c = 1.0 - smoothstep(0.02 - edge, 0.02 + edge, f);
	ALBEDO = mix(mix(rim.rgb, mid.rgb, b), core.rgb, c);
	ALPHA = a * mix(mix(0.42, 0.62, b), 0.74, c) * strength;
}
