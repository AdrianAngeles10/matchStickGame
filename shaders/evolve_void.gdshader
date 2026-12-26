shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
// Where the monsters go to change: flat ink-edged streams of energy rushing
// upward all round. `flow` is driven by the script so it stops when paused.
uniform float flow = 0.0;
uniform float heat = 0.0;
uniform vec4 c0 : source_color;
uniform vec4 c1 : source_color;
uniform vec4 c2 : source_color;
uniform vec4 c3 : source_color;
varying vec3 dir;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }
float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() { dir = VERTEX; }

void fragment() {
	vec3 d = normalize(dir);
	vec2 around = normalize(d.xz + 0.0001);
	float up = d.y / max(length(d.xz), 0.35);
	// Two sheets of long licks, bent sideways so they curl round the middle.
	float bend = noise3(vec3(around * 1.6, up * 0.9 - flow * 0.5)) * 1.6;
	float a = noise3(vec3(around * 5.0 + bend, up * 0.8 - flow * 1.3));
	float b = noise3(vec3(around * 13.0 - bend * 0.7, up * 0.55 - flow * 2.6));
	float v = a * 0.68 + b * 0.32 + heat * 0.12 - 0.10 * abs(up);
	vec3 c = c0.rgb;
	if (v > 0.47) c = c1.rgb;
	if (v > 0.60) c = c2.rgb;
	if (v > 0.70) c = c3.rgb;
	// Pen line where the hot part starts.
	if (abs(v - 0.60) < 0.007) c = vec3(0.012, 0.005, 0.025);
	// Thin fast sparks.
	float s = noise3(vec3(around * 46.0, up * 0.5 - flow * 5.0));
	if (s > 0.86 - heat * 0.05) c = c3.rgb * 1.3;
	ALBEDO = c;
}
