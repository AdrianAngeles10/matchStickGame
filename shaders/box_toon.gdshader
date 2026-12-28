shader_type spatial;
render_mode unshaded, shadows_disabled;
// Everything in the pause menu's matchbox. Four flat colors, from nearly dark to
// lit, and one light: the match that's burning.
uniform vec4 deep : source_color = vec4(0.10, 0.06, 0.16, 1.0);
uniform vec4 shade : source_color = vec4(0.25, 0.14, 0.28, 1.0);
uniform vec4 base : source_color = vec4(0.6, 0.4, 0.3, 1.0);
uniform vec4 bright : source_color = vec4(0.9, 0.8, 0.6, 1.0);
uniform vec3 flame_at = vec3(0.0);
uniform float flame = 0.0;          // 0 out, 1 burning
uniform float reach = 6.0;          // how far its light goes
uniform float ember = 0.0;          // a head that has just gone out
uniform int pattern = 0;            // 1: the strip you strike on
varying vec3 at;
varying vec3 out_way;
varying vec3 own;

void vertex() {
	own = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(out_way);
	// The room: barely any light, from above and in front.
	float room = dot(n, normalize(vec3(-0.35, 0.85, 0.45)));
	float level = room > 0.55 ? 1.35 : (room > 0.0 ? 1.0 : 0.35);
	// The match: rings of light that jump a little, a few times a second.
	float t = floor(TIME * 12.0);
	vec3 to = flame_at - at;
	float far = length(to) / (reach * (1.0 + 0.045 * sin(t * 2.4) + 0.03 * sin(t * 5.1)));
	float facing = dot(n, normalize(to + vec3(0.0, 0.0, 0.6)));
	float near = max(1.0 - far, 0.0) * smoothstep(-0.35, 0.25, facing);
	level += flame * (step(0.10, near) + step(0.45, near) * 0.75 + step(0.76, near) * 0.75);
	if (pattern == 1) {
		vec2 p = vec2(own.x * 5.2, own.z * 6.4);
		p.x += 0.5 * mod(floor(p.y), 2.0);
		level += 0.8 * (1.0 - step(0.30, length(fract(p) - 0.5)));
	}
	vec3 c = level < 0.8 ? deep.rgb : (level < 1.7 ? shade.rgb : (level < 2.6 ? base.rgb : bright.rgb));
	ALBEDO = mix(c, vec3(1.0, 0.46, 0.14), clamp(ember, 0.0, 1.0) * 0.85);
}
