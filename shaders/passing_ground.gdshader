shader_type spatial;
render_mode world_vertex_coords;
// The ground rushing by, with a gravel bed under each track.
uniform vec4 grass : source_color = vec4(0.06, 0.09, 0.15, 1.0);
uniform vec4 grass_b : source_color = vec4(0.08, 0.13, 0.19, 1.0);
uniform vec4 gravel : source_color = vec4(0.16, 0.13, 0.24, 1.0);
uniform float scroll = 0.0;
uniform float track_a = 0.0;
uniform float track_b = 21.0;
varying vec3 w;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float noise2(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { w = VERTEX; }
void fragment() {
	vec2 p = vec2(w.x, w.z - scroll);
	float n = noise2(p * vec2(0.11, 0.05)) * 0.7 + noise2(p * vec2(0.5, 0.2)) * 0.3;
	vec3 c = n > 0.52 ? grass_b.rgb : grass.rgb;
	float bed = min(abs(w.x - track_a), abs(w.x - track_b));
	if (bed < 7.5 + noise2(p * 0.6) * 1.6) c = gravel.rgb * (0.8 + 0.35 * step(0.5, noise2(p * vec2(2.2, 0.9))));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
