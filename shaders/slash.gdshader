shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Brush-stroke slash. UV.x runs along the cut, UV.y from the outer edge inward.
uniform float progress = 0.0;       // 0..1 over its life
uniform vec4 c_hot : source_color = vec4(1.0);
uniform vec4 c_mid : source_color = vec4(1.0, 0.843, 0.4, 1.0);
uniform vec4 c_edge : source_color = vec4(0.96, 0.576, 0.165, 1.0);
uniform float ragged = 0.35;
uniform float glow = 1.2;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.55); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float head = smoothstep(0.0, 0.38, progress) * 1.15;
	float tail = smoothstep(0.25, 1.0, progress) * 1.1;
	float x = UV.x;
	if (x > head) discard;
	float bristle = noise(vec2(x * 5.0 - progress * 3.0, UV.y * 13.0));
	float gone = tail + (bristle - 0.5) * ragged * 1.8;
	if (x < gone) discard;
	float inner = 0.80 - bristle * ragged - progress * 0.35;
	if (UV.y > inner) discard;
	float v = UV.y / max(inner, 0.05);
	vec3 c = v < 0.34 ? c_hot.rgb : (v < 0.72 ? c_mid.rgb : c_edge.rgb);
	ALBEDO = c * glow;
}
