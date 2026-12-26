// Shared by toon.gdshader and toon_outline.gdshader so body and ink line bend together.
uniform float height = 1.6;
uniform vec3 lean = vec3(0.0);      // how far the top is dragged (springs)
uniform float squash = 0.0;         // + tall and thin, - flat and wide
uniform vec3 dent_pos = vec3(0.0);
uniform vec3 dent = vec3(0.0);      // local push at dent_pos

// A long body lying along Z, for the furnace slug. The front third and the tail
// swing and lift, and a wave runs through it while it crawls.
uniform bool long_body = false;
uniform vec2 head_turn = vec2(0.0); // yaw, pitch (radians)
uniform float tail_turn = 0.0;
uniform float crawl = 0.0;          // 0 still, 1 full stride
uniform float crawl_at = 0.0;
uniform float puff = 0.0;           // swells up around the middle

mat3 about_y(float a) {
	return mat3(vec3(cos(a), 0, -sin(a)), vec3(0, 1, 0), vec3(sin(a), 0, cos(a)));
}
mat3 about_x(float a) {
	return mat3(vec3(1, 0, 0), vec3(0, cos(a), sin(a)), vec3(0, -sin(a), cos(a)));
}
// How far along the neck a point is: the bend is spread out, not a hinge.
float neck(vec3 v) { float k = clamp((0.9 - v.z) / 3.2, 0.0, 1.0); return k * k * (3.0 - 2.0 * k); }
float rump(vec3 v) { float k = clamp((v.z - 0.6) / 4.6, 0.0, 1.0); return k * k * (3.0 - 2.0 * k); }

vec3 bend_body(vec3 v) {
	float wave = sin(-v.z * 1.15 - crawl_at);
	float grow = 1.0 + 0.09 * crawl * wave;
	v.y *= grow;
	v.x *= 1.0 - 0.05 * crawl * wave;
	v.z -= 0.22 * crawl * cos(-v.z * 1.15 - crawl_at);
	float mid = exp(-(v.z - 0.4) * (v.z - 0.4) / 4.8);
	v.x *= 1.0 + 0.30 * puff * mid;
	v.y *= 1.0 + 0.22 * puff * mid;
	float n = neck(v);
	vec3 pivot = vec3(0.0, 0.5, 0.9);
	v = pivot + about_y(head_turn.x * n) * (about_x(head_turn.y * n) * (v - pivot));
	float r = rump(v);
	pivot = vec3(0.0, 0.0, 0.6);
	return pivot + about_y(tail_turn * r) * (v - pivot);
}
vec3 bend_normal(vec3 n, vec3 v) {
	if (!long_body) return n;
	float k = neck(v);
	return about_y(tail_turn * rump(v)) * (about_y(head_turn.x * k) * (about_x(head_turn.y * k) * n));
}

vec3 soft(vec3 v) {
	if (long_body) v = bend_body(v);
	float h = clamp(v.y / height, 0.0, 1.3);
	float s = clamp(1.0 + squash, 0.35, 1.9);
	float fat = 1.0 / sqrt(s);
	// The belly bulges more than the top, like something full of water.
	v.xz *= mix(fat, 1.0, 0.35 * h);
	v.y *= s;
	v += lean * h * h;
	vec3 d = v - dent_pos;
	v += dent * exp(-dot(d, d) * 5.0);
	return v;
}
