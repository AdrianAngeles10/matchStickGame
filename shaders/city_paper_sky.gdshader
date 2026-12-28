shader_type sky;
// The night behind the paper city: a stack of dark sheets with bigger and bigger
// holes in them, one behind the other, down to the light the moon is made of.
uniform vec3 moon = vec3(-0.35, 0.42, -0.84);
uniform vec4 s0 : source_color = vec4(0.045, 0.045, 0.13, 1.0);
uniform vec4 s1 : source_color = vec4(0.075, 0.07, 0.20, 1.0);
uniform vec4 s2 : source_color = vec4(0.13, 0.10, 0.29, 1.0);
uniform vec4 s3 : source_color = vec4(0.18, 0.11, 0.32, 1.0);
uniform vec4 s4 : source_color = vec4(0.27, 0.13, 0.36, 1.0);
uniform vec4 s5 : source_color = vec4(0.40, 0.18, 0.39, 1.0);
uniform vec4 s6 : source_color = vec4(0.55, 0.27, 0.42, 1.0);
uniform vec4 bone : source_color = vec4(0.98, 0.89, 0.70, 1.0);
float h2(vec2 n) { return fract(sin(dot(n, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 q) {
	vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
// A row of cloud bumps along an edge. x runs along it, in bumps.
float bumps(float x, float s) {
	float i = floor(x), f = fract(x) - 0.5;
	float r = 0.36 + 0.26 * h2(vec2(i, s));
	return sqrt(max(r * r * 1.6 - f * f, 0.0));
}
void sky() {
	vec3 m = normalize(moon);
	vec3 u = normalize(cross(vec3(0.0, 1.0, 0.0), m)), v = cross(m, u);
	float d = acos(clamp(dot(EYEDIR, m), -1.0, 1.0));
	float a = atan(dot(EYEDIR, v), dot(EYEDIR, u));
	vec3 cols[7] = {s6.rgb, s5.rgb, s4.rgb, s3.rgb, s2.rgb, s1.rgb, s0.rgb};
	float at[7] = {0.115, 0.25, 0.38, 0.55, 0.78, 1.08, 1.48};
	// The moon: a plain round hole, with a few thumbprints on the light behind it.
	vec2 at_moon = vec2(dot(EYEDIR, u), dot(EYEDIR, v)) / 0.115;
	vec3 c = bone.rgb * 0.94;
	float sea = 0.0;
	sea = max(sea, 1.0 - smoothstep(0.30, 0.33, length(at_moon - vec2(-0.34, 0.26)) + (vn(at_moon * 3.0) - 0.5) * 0.14));
	sea = max(sea, 1.0 - smoothstep(0.20, 0.23, length(at_moon - vec2(0.28, -0.30)) + (vn(at_moon * 4.0) - 0.5) * 0.12));
	sea = max(sea, 1.0 - smoothstep(0.11, 0.13, length(at_moon - vec2(0.42, 0.36))));
	sea = max(sea, 1.0 - smoothstep(0.09, 0.11, length(at_moon - vec2(-0.30, -0.44))));
	c = mix(c, bone.rgb * vec3(0.86, 0.74, 0.70), sea);
	for (int i = 0; i < 7; i++) {
		// Sheet i has a hole of radius at[i], cut by hand. Outside of the hole it covers what's behind.
		float r = i == 0 ? at[0] + sin(a * 5.0) * 0.0012 : at[i] * (1.0 + 0.045 * sin(a * 2.0 + float(i) * 2.1) + 0.022 * sin(a * 5.0 + float(i) * 4.0));
		float dd = d - r;
		// Its shadow on the sheet behind.
		vec2 sh = vec2(dot(EYEDIR, u), dot(EYEDIR, v));
		c *= 1.0 - (1.0 - smoothstep(0.0, 0.045 + 0.01 * float(i), -dd)) * step(dd, 0.0) * 0.42;
		float w = fwidth(dd) * 1.2;
		float rim = (1.0 - smoothstep(0.0025, 0.0045, dd)) * step(0.0, dd);
		float paper = (vn(EYEDIR.xy * 90.0 + EYEDIR.z * 40.0) - 0.5) * 0.05;
		vec3 sheet = cols[i] * (1.0 + paper) + cols[i] * 0.55 * rim;
		c = mix(c, sheet, smoothstep(-w, w, dd));
	}
	// Stars: little cuts in the darkest sheets.
	vec2 g = vec2(atan(EYEDIR.x, -EYEDIR.z) * 9.0, asin(clamp(EYEDIR.y, -1.0, 1.0)) * 11.0);
	vec2 id = floor(g); vec2 q = fract(g) - 0.5 - (vec2(h2(id), h2(id + 9.0)) - 0.5) * 0.6;
	float size = 0.05 + 0.09 * h2(id + 3.0);
	float star = pow(abs(q.x), 0.55) + pow(abs(q.y), 0.55);
	float on = step(0.45, h2(id + 5.0)) * step(0.62, d) * step(0.05, EYEDIR.y);
	float tw = 0.75 + 0.25 * sin(TIME * 1.6 + h2(id) * 40.0);
	c = mix(c, bone.rgb * tw, (1.0 - smoothstep(pow(size, 0.55) * 0.92, pow(size, 0.55), star)) * on);
	// Banks of cloud in front of it, each one its own sheet, the nearest the darkest.
	float az = atan(EYEDIR.x, -EYEDIR.z), up = asin(clamp(EYEDIR.y, -1.0, 1.0)); vec2 flat_ = normalize(EYEDIR.xz + 0.00001);
	float near = 1.0 - smoothstep(0.15, 1.5, d);
	for (int j = 0; j < 4; j++) {
		float n = 34.0 - float(j) * 5.0; float x = fract((az + TIME * (0.0016 + 0.0012 * float(j)) + float(j) * 1.3) / 6.28318) * n;
		float i = floor(x), t = fract(x) - 0.5; float hill = vn(flat_ * (2.6 + 0.5 * float(j)) + 30.0 + float(j) * 7.0);
		// Two rows of round bumps, so no two clouds are alike.
		float top = 0.50 - 0.095 * float(j) + (hill - 0.66) * 0.52 - 0.13 * (1.0 - smoothstep(0.1, 0.55, abs(fract((az - atan(m.x, -m.z)) / 6.28318 + 0.5) - 0.5) * 6.28318));
		float x2 = fract(x + 0.5 * step(0.5, h2(vec2(float(j), 2.0))) + 0.37) - 0.5, i2 = floor(x + 0.37);
		float e = max(sqrt(max(0.27 - t * t, 0.0)) * (0.07 + 0.17 * h2(vec2(i, float(j)))), sqrt(max(0.27 - x2 * x2, 0.0)) * (0.07 + 0.22 * h2(vec2(i2, float(j) + 8.0))));
		float dd = top + e - up; float w = fwidth(up) * 1.2;
		c *= 1.0 - (1.0 - smoothstep(0.0, 0.035, -dd)) * step(dd, 0.0) * 0.34;
		vec3 k = mix(mix(s2.rgb, s1.rgb, float(j) / 3.0), mix(s5.rgb, s3.rgb, float(j) / 3.0), near);
		float rim = (1.0 - smoothstep(0.003, 0.0055, dd)) * step(0.0, dd);
		c = mix(c, k * (1.0 + (vn(EYEDIR.xy * 90.0 + EYEDIR.z * 40.0) - 0.5) * 0.05) * (1.0 - 0.22 * smoothstep(0.0, 0.25, dd)) + k * 0.7 * rim, smoothstep(-w, w, dd));
	}
	// Down at the houses it's all one warm haze.
	float low = 1.0 - smoothstep(-0.02, 0.16, EYEDIR.y);
	c = mix(c, s5.rgb * 0.92, low * 0.75);
	COLOR = c;
}
