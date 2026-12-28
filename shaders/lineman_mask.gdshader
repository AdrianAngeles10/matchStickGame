shader_type spatial;
render_mode unshaded;
#define MASK
#include "lineman.gdshaderinc"
uniform sampler2D palette : source_color, filter_nearest;
uniform sampler2D palette_after : source_color, filter_nearest;
uniform float flash = 0.0;
uniform float dark = 0.0;
uniform float floor_y = 0.0;
uniform float burn_line = -2.0;     // his second colors are under this height
uniform vec3 moon = vec3(0.0, 0.35, 1.0);

#ifdef MASK
uniform sampler2D gold : filter_linear_mipmap, repeat_disable;   // how far it is to the nearest gold line, 0.5 is its edge
#endif

varying vec3 world;
varying float deep;

vec3 swatch(float col, float row, bool after) {
	vec2 at = vec2((clamp(col, 0.0, 3.0) + 0.5) / 4.0, (row + 0.5) / 8.0);
	return after ? textureLod(palette_after, at, 0.0).rgb : textureLod(palette, at, 0.0).rgb;
}
void vertex() {
	deep = -VERTEX.z;
#ifdef BENT
	vec3 v = VERTEX, n = NORMAL;
	bend(v, n);
	VERTEX = v; NORMAL = n;
#endif
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float row = floor(UV.y * 8.0), tone = floor(UV.x * 4.0 + 0.01) - 2.0;
	float up = world.y - floor_y;
	float edge = up - burn_line - 0.25 * sin(world.x * 5.0 + world.z * 4.0);
	bool after = edge < 0.0;
	vec3 n = normalize(NORMAL);
	float key = dot(n, normalize(vec3(-0.46, 0.64, 0.62)));
#ifdef MASK
	// The gold is painted on, from a picture of distances: a clean line at any size, and
	// nothing lies on top of anything.
	tone = 0.0;
	float g = max(texture(gold, UV).r, 0.5 + (0.17 - deep) * 2.0);     // and a gold edge all round
	float gw = max(fwidth(g), 0.004) * 0.7;
	float on_gold = smoothstep(0.5 - gw, 0.5 + gw, g);
	float line = smoothstep(0.455 - gw, 0.455 + gw, g) - on_gold;
	float raised = clamp((texture(gold, UV + vec2(0.006, 0.005)).r - texture(gold, UV - vec2(0.006, 0.005)).r) * 3.2, -0.8, 0.8);
	key += raised * on_gold;
	row = on_gold > 0.5 ? 1.0 : 0.0;
#endif
	float w = max(fwidth(key), 0.004) * 0.8;
	// Four flat steps with a clean edge. Each step is another hue, not only another brightness.
	vec3 c = swatch(0.0 + tone, row, after);
	c = mix(c, swatch(1.0 + tone, row, after), smoothstep(-0.46 - w, -0.46 + w, key));
	c = mix(c, swatch(2.0 + tone, row, after), smoothstep(0.10 - w, 0.10 + w, key));
	c = mix(c, swatch(3.0 + tone, row, after), smoothstep(0.93 - w, 0.93 + w, key));
#ifdef MASK
	c = mix(c, swatch(0.0, 1.0, after) * 0.55, line * 0.85);
#endif
	// The hue also drifts with height: cold violet at his feet, warm where his lamp shines.
	float h = clamp(up / 11.0, 0.0, 1.0);
	c *= mix(after ? vec3(0.86, 0.66, 0.86) : vec3(0.70, 0.72, 1.02), vec3(1.0, 0.985, 0.95), smoothstep(0.0, 0.75, h));
	// The moon behind him leaves a thin gold line on his far side.
	float rim = 1.0 - abs(dot(n, normalize(VIEW)));
	float side = dot((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz, normalize(moon));
	float rw = max(fwidth(rim), 0.004);
	c = mix(c, c * 0.35 + vec3(0.72, 0.42, 0.14), smoothstep(0.66 - rw, 0.66 + rw, rim) * smoothstep(0.10, 0.22, side) * (row > 2.5 && row < 3.5 ? 0.0 : 0.75));
	c *= 1.0 - dark;
	bool lit = burn_line > -1.5 && burn_line < 18.0 && abs(edge) < 0.22;
	c = lit ? (abs(edge) < 0.09 ? vec3(1.5, 1.35, 1.0) : vec3(1.0, 0.28, 0.10)) : c;
	ALBEDO = mix(c, vec3(1.3, 1.2, 1.05), flash);
}
