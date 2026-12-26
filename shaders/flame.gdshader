shader_type spatial;
render_mode unshaded, shadows_disabled;
// The Matchstick's hair. Three flat bands, redrawn 15 times a second.
uniform float heat = 0.5;           // 0 ember, 0.5 flame, 1 blaze
uniform vec3 wind = vec3(0.0);      // local-space drag from moving
uniform vec4 c_core : source_color = vec4(1.0, 0.843, 0.4, 1.0);
uniform vec4 c_mid : source_color = vec4(0.96, 0.576, 0.165, 1.0);
uniform vec4 c_edge : source_color = vec4(0.784, 0.212, 0.184, 1.0);
varying float h;
varying vec3 lp;

void vertex() {
	float t = floor(TIME * 15.0) / 15.0;
	lp = VERTEX;
	h = clamp((VERTEX.y - 0.15) / 1.0, 0.0, 1.0);
	float s = h * h;
	VERTEX.x += sin(VERTEX.y * 7.0 - t * 13.0) * 0.10 * h;
	VERTEX.z += cos(VERTEX.y * 6.0 - t * 11.0) * 0.07 * h;
	VERTEX += NORMAL * sin(VERTEX.y * 16.0 - t * 21.0 + VERTEX.x * 9.0) * 0.022;
	VERTEX.y += sin(t * 17.0 + VERTEX.x * 12.0) * 0.07 * h;
	VERTEX += wind * (s + 0.25 * h);
}

void fragment() {
	float t = floor(TIME * 15.0) / 15.0;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float wob = sin(lp.x * 22.0 + t * 9.0) * sin(lp.y * 17.0 - t * 16.0) * 0.10;
	float v = h * 0.75 + rim * 0.62 + wob - (heat - 0.5) * 0.35;
	vec3 c = v < 0.42 ? c_core.rgb : (v < 0.80 ? c_mid.rgb : c_edge.rgb);
	float hot = v < 0.42 ? 1.5 : (v < 0.80 ? 1.15 : 1.0);
	ALBEDO = c * mix(0.75, hot * 1.15, heat);
}
