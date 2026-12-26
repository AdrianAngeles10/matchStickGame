shader_type canvas_item;
uniform float strength = 0.0;

float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.78, 1.0);
	float angle = atan(p.y, p.x) * 40.0;
	float ray = hash(floor(angle) + floor(TIME * 24.0) * 17.0);
	float thin = 1.0 - abs(fract(angle) - 0.5) * 2.0;
	float edge = smoothstep(0.35, 0.85, length(p));
	COLOR = vec4(1.0, 0.95, 0.85, step(0.78, ray) * thin * edge * strength * 0.55);
}
