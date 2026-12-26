shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float progress = 0.0;
uniform float twist = 1.0;
uniform float cut = 0.40;
uniform vec4 c_core : source_color = vec4(1.0, 0.843, 0.4, 1.0);
uniform vec4 c_mid : source_color = vec4(0.96, 0.576, 0.165, 1.0);
uniform vec4 c_edge : source_color = vec4(0.784, 0.212, 0.184, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
float noise(vec2 p, float wrap) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, wrap); float x1 = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(x0, i.y)), hash(vec2(x1, i.y)), f.x), mix(hash(vec2(x0, i.y + 1.0)), hash(vec2(x1, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	float t = floor(TIME * 18.0) / 18.0;
	float h = 1.0 - UV.y;
	float w = 1.0 + 0.16 * sin(h * 14.0 - t * 16.0) + 0.5 * pow(1.0 - h, 4.0);
	// Pinches shut instead of falling apart.
	VERTEX.xz *= w * (1.0 - 0.85 * smoothstep(0.55, 1.0, progress));
	VERTEX.x += sin(h * 6.0 - t * 9.0) * 0.22 * h;
}

void fragment() {
	float t = floor(TIME * 18.0) / 18.0;
	float h = 1.0 - UV.y;
	float x = UV.x * 8.0 + h * 5.0 * twist;
	float n = noise(vec2(x, h * 6.0 - t * 8.0), 8.0) * 0.5 + noise(vec2(x * 2.0, h * 13.0 - t * 14.0), 16.0) * 0.5;
	float top = smoothstep(0.55, 1.0, h) * 0.45;
	float v = n - top - smoothstep(0.45, 1.0, progress) * 0.42;
	if (v < cut * 0.55 || h > smoothstep(0.0, 0.10, progress) * 1.3) discard;
	vec3 c = v > cut + 0.16 ? c_core.rgb * 1.4 : (v > cut ? c_mid.rgb * 1.2 : c_edge.rgb);
	ALBEDO = c;
}
