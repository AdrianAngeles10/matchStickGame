shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Loose wires. Landlines.gd writes where their points are into `points`, one wire per row.
uniform sampler2D points : filter_nearest, repeat_disable;
uniform int count = 12;
uniform float live = 0.0;       // 1: current runs through all of them
uniform vec4 ink : source_color = vec4(0.078, 0.051, 0.133, 1.0);
varying float half_w;
varying float full_w;
varying float along;
varying flat vec4 paint;
varying flat float row_;

vec3 pt(int i, int row) { return texelFetch(points, ivec2(clamp(i, 0, count - 1), row), 0).xyz; }
vec3 spline(float t, int row) {
	float k = clamp(t, 0.0, 1.0) * float(count - 1);
	int i = min(int(k), count - 2); float f = k - float(i);
	vec3 a = pt(i - 1, row), b = pt(i, row), c = pt(i + 1, row), d = pt(i + 2, row);
	if (i == 0) a = b * 2.0 - c;
	if (i == count - 2) d = c * 2.0 - b;
	return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
}
vec3 wound(float t, int row, float turns, float r) {
	vec3 p = spline(t, row);
	if (turns < 0.5) return p;
	vec3 d = normalize(spline(t + 0.02, row) - spline(t - 0.02, row) + vec3(0.0001));
	vec3 s = normalize(cross(d, abs(d.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))), u = cross(d, s);
	float a = t * turns * TAU, w = r * smoothstep(0.0, 0.04, t) * smoothstep(1.0, 0.96, t);
	return p + (s * cos(a) + u * sin(a)) * w;
}
void vertex() {
	int row = int(UV2.x + 0.5);
	float turns = UV2.y;
	vec4 first = texelFetch(points, ivec2(0, row), 0);
	half_w = first.a;
	vec3 p = wound(UV.x, row, turns, half_w * 3.2);
	float e = turns > 0.5 ? 0.12 / turns : 0.01;
	vec3 d = wound(min(UV.x + e, 1.0), row, turns, half_w * 3.2) - wound(max(UV.x - e, 0.0), row, turns, half_w * 3.2);
	vec3 to = CAMERA_POSITION_WORLD - p;
	vec3 side = normalize(cross(d, to) + vec3(0.00001));
	if (side.y < 0.0) side = -side;
	full_w = half_w + 0.030 + 0.0014 * max(length(to) - 8.0, 0.0);
	p += side * UV.y * full_w * step(0.001, half_w);
	along = UV.x; paint = COLOR; row_ = UV2.x;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float a = UV.y * full_w;
	vec3 c = pow(paint.rgb, vec3(2.2));
	c = a > half_w * 0.15 ? c * 1.25 : c * 0.72;
	// Current: short bright dashes that run along the wire.
	float run = fract(along * 1.6 - TIME * 1.9 + row_ * 0.37);
	float spark = step(0.93, run) * step(0.5, paint.a) * live;
	c = mix(c, vec3(0.75, 1.05, 0.92), max(spark, 0.0));
	ALBEDO = abs(a) > half_w ? ink.rgb : c;
}
