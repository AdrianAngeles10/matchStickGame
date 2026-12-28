// The Lineman's look. Define BENT first for the posts: they are modeled straight, along y,
// and bent here along a curve through p0 to p3. Everything is drawn light: it comes from
// over your left shoulder, so no shadow can flicker on him.
instance uniform vec3 p0 : instance_index(0);
instance uniform vec3 p1 : instance_index(1);
instance uniform vec3 p2 : instance_index(2);
instance uniform vec3 p3 : instance_index(3);
instance uniform float long : instance_index(4) = 1.0;
instance uniform float thick : instance_index(5) = 1.0;
instance uniform vec3 across : instance_index(9) = vec3(1.0, 0.0, 0.0);   // across the curve, so it never twists over

vec3 curve(float t) { float u = 1.0 - t; return p0 * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + p3 * (t * t * t); }
vec3 slope(float t) { float u = 1.0 - t; return (p1 - p0) * (3.0 * u * u) + (p2 - p1) * (6.0 * u * t) + (p3 - p2) * (3.0 * t * t); }

void bend(inout vec3 v, inout vec3 n) {
	float t = clamp(v.y / long, 0.0, 1.0);
	vec3 d = slope(t);
	float speed = max(length(d), 0.001);
	d /= speed;
	vec3 c = curve(t) + d * (v.y - t * long);
	vec3 x = normalize(across - d * dot(across, d)), z = cross(x, d);
	// Pulled long it gets thinner, pushed together it gets fatter.
	float fat = thick * clamp(pow(long / speed, 0.35), 0.75, 1.25);
	v = c + (x * v.x + z * v.z) * fat;
	n = normalize(x * n.x + d * n.y + z * n.z);
}
