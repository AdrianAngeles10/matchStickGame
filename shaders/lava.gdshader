shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "toon.gdshaderinc"
// Slow lava in five flat colors that shift hue as they cool: gold, orange, red,
// wine, violet. The palette column of a face sets how hot it starts.
uniform float heat = 0.0;           // -1 almost out, 0 normal, 1 raging
uniform float flash = 0.0;
uniform vec4 c0 : source_color = vec4(1.0, 0.90, 0.60, 1.0);
uniform vec4 c1 : source_color = vec4(1.0, 0.76, 0.29, 1.0);
uniform vec4 c2 : source_color = vec4(0.96, 0.50, 0.14, 1.0);
uniform vec4 c3 : source_color = vec4(0.78, 0.18, 0.18, 1.0);
uniform vec4 c4 : source_color = vec4(0.36, 0.07, 0.26, 1.0);
varying vec3 lp;
varying float base;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }
float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lp = VERTEX;
	base = floor(UV.x * 4.0) / 3.0;
	NORMAL = bend_normal(NORMAL, VERTEX);
	VERTEX = soft(VERTEX);
}

void fragment() {
	float t = floor(TIME * 12.0) / 12.0;
	vec3 q = lp * 1.25 + vec3(0.0, t * 0.55, t * 0.25);
	float n = noise3(q + noise3(q * 0.8 + 7.0) * 1.6) * 0.65 + noise3(q * 2.7 - t * 0.5) * 0.35;
	float hot = base * 0.62 + (n - 0.5) * 1.15 + 0.22 + heat * 0.42;
	vec3 c = hot > 0.98 ? c0.rgb : hot > 0.72 ? c1.rgb : hot > 0.44 ? c2.rgb : hot > 0.22 ? c3.rgb : c4.rgb;
	ALBEDO = mix(c * (hot > 0.72 ? 1.35 : 1.1), vec3(1.6, 1.5, 1.2), flash);
}
