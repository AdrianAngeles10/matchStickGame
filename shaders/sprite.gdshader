shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Cel-drawn billboard for particles: a torn blob that gets eaten away as it ages.
uniform int shape = 0;              // 0 puff, 1 flame lick, 2 drop, 3 bubble, 4 twinkle
uniform float glow = 1.0;
varying float age;
varying float seed;
varying vec4 tint;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	seed = fract(sin(float(INSTANCE_ID) * 17.31) * 951.7) * 40.0;
	tint = COLOR;
	float size = length(MODEL_MATRIX[0].xyz);
	vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	// Right in front of the lens it would cover half the picture.
	size *= clamp((-c.z - 0.6) / 4.5, 0.12, 1.0);
	c.xy += VERTEX.xy * size;
	POSITION = PROJECTION_MATRIX * c;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	if (shape == 3) {
		// Soap bubble: thin rim, a shine, and a tiny pop at the end.
		float r = length(p);
		float ang = atan(p.y, p.x);
		if (age > 0.90) {
			if (r < 0.55 + (age - 0.9) * 3.0 || r > 0.95 || cos(ang * 7.0 + seed) < 0.55) discard;
		} else {
			bool rim = r > 0.74 && r < 0.90;
			bool shine = r > 0.44 && r < 0.62 && abs(ang + 2.3) < 0.42;
			if (!rim && !shine) discard;
		}
		ALBEDO = tint.rgb * glow;
	} else if (shape == 4) {
		// Four-pointed glint that blinks.
		float s = (0.55 + 0.45 * sin(age * 26.0 + seed)) * (1.0 - age * age);
		if (sqrt(abs(p.x)) + sqrt(abs(p.y)) > 1.0 * s) discard;
		ALBEDO = mix(tint.rgb, vec3(1.0, 0.98, 0.88), step(length(p), 0.2)) * glow;
	} else {
	float n = noise(p * 2.6 + seed + vec2(0.0, age * 3.0));
	float d;
	if (shape == 1) {
		vec2 q = p; q.y = -q.y;
		q.x += sin(q.y * 4.0 + seed + age * 9.0) * 0.18 * (q.y + 1.0) * 0.5;
		d = length(vec2(q.x * (1.25 + 1.1 * max(q.y + 0.35, 0.0)), q.y * 0.95 + 0.05));
	} else if (shape == 2) {
		d = length(p) * 1.25;
	} else {
		d = length(p) * 1.05;
	}
	float body = 1.0 - d + (n - 0.5) * (shape == 2 ? 0.2 : 0.75) - age * age * 0.75;
	if (body < 0.12) discard;
	vec3 dark = tint.rgb * vec3(0.62, 0.42, 0.62);
	vec3 hot = min(tint.rgb * vec3(1.35, 1.45, 1.25) + vec3(0.10, 0.07, 0.0), vec3(1.0));
	float k = body - age * 0.22;
	ALBEDO = (k > 0.48 ? hot : (k > 0.24 ? tint.rgb : dark)) * glow;
	}
}
