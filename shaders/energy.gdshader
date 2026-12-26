shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, fog_disabled;
// Drawn over a monster while it transforms: glowing veins spread across the
// region that's about to change until it's solid light, then break up again.
uniform vec4 charge = vec4(0.0);    // how lit each region is (region = UV2.x)
uniform vec4 hot : source_color = vec4(1.0, 0.95, 0.75, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.6, 0.2, 1.0);
varying vec3 lp;
varying float lit;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }
float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lp = VERTEX;
	int r = int(clamp(floor(UV2.x * 4.0), 0.0, 3.0));
	lit = charge[r];
	VERTEX += NORMAL * 0.008;
}

void fragment() {
	float t = floor(TIME * 15.0) / 15.0;
	vec3 q = lp * 3.4 + vec3(0.0, -t * 1.1, t * 0.4);
	float n = noise3(q + noise3(q * 1.7) * 1.3);
	float vein = 1.0 - abs(n * 2.0 - 1.0);
	float edge = 1.0 - lit * 1.02;
	if (lit <= 0.01 || vein < edge) discard;
	// Hot where it faces you, cooler toward the edges, so the shape still reads.
	float facing = dot(NORMAL, VIEW) + (n - 0.5) * 0.35;
	bool core = vein > edge + 0.10 + 0.25 * (1.0 - lit) && facing > 0.62;
	ALBEDO = core ? hot.rgb * 1.25 : (facing > 0.30 ? mix(hot.rgb, mid.rgb, 0.55) * 1.15 : mid.rgb);
}
