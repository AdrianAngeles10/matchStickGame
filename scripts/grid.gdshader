shader_type spatial;
// World-space checker so you can judge speed and distance on placeholder shapes.
uniform vec3 base_color : source_color = vec3(0.25);
uniform float cell = 2.0;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 uv = n.y > 0.5 ? world_pos.xz : (n.x > n.z ? world_pos.zy : world_pos.xy);
	vec2 c = floor(uv / cell);
	float check = mod(c.x + c.y, 2.0);
	vec2 f = abs(fract(uv / cell) - 0.5);
	float line = step(0.48, max(f.x, f.y));
	ALBEDO = base_color * (0.85 + 0.15 * check) + vec3(line * 0.08);
	ROUGHNESS = 0.95;
}
