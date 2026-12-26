// Shared by the Conductor's skin and his ink line. When he changes, a burning line
// climbs him from the hooves to the antlers. Below it he has his second colors.
uniform float burn_line = -2.0;     // metres above his hooves
uniform float floor_y = 0.0;
uniform int burn = 0;               // 0 changes color, 1 burns away (coat, hat), 2 only there afterwards (rags)

float b_hash(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }
float b_noise(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(b_hash(i), b_hash(i + vec3(1, 0, 0)), f.x), mix(b_hash(i + vec3(0, 1, 0)), b_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(b_hash(i + vec3(0, 0, 1)), b_hash(i + vec3(1, 0, 1)), f.x), mix(b_hash(i + vec3(0, 1, 1)), b_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// Above zero: the line has already passed this spot.
float burnt(vec3 world, vec3 local) {
	return burn_line - (world.y - floor_y) + (b_noise(local * 2.6) - 0.5) * 1.5;
}
