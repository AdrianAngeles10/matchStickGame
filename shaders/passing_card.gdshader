shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled;
// The painted trees beside the track (models/train/trees.png). Flat cards that
// always turn to face you. They're carried past like everything in
// passing.gdshader: INSTANCE_CUSTOM is where along Z, which hue, which of the
// 16 trees, and how it sways.
uniform sampler2D trees : source_color, filter_linear_mipmap, repeat_disable;
uniform float scroll = 0.0;
uniform float span = 700.0;
uniform float center = 0.0;
// How much of the color is left in the dark.
uniform float night : hint_range(0.0, 1.0) = 0.40;
// What far trees fade into at night and in the morning.
uniform vec3 far_night : source_color = vec3(0.20, 0.20, 0.42);
uniform vec3 far_day : source_color = vec3(0.86, 0.60, 0.60);
// 0 is night, 1 is morning. Set while playing.
global uniform float house_light;
varying vec3 tint;
varying float haze;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	float z = INSTANCE_CUSTOM.x + scroll - center + span * 0.5;
	root.z += z - floor(z / span) * span - span * 0.5 + center;
	vec3 to_eye = CAMERA_POSITION_WORLD - root;
	vec2 d = normalize(to_eye.xz + vec2(0.0001));
	vec3 right = vec3(d.y, 0.0, -d.x);
	// x runs -0.5..0.5 across the card, y runs 0..1 up it.
	vec2 at = vec2(UV.x - 0.5, 1.0 - UV.y);
	float sway = sin(TIME * (1.1 + INSTANCE_CUSTOM.w) + INSTANCE_CUSTOM.x) * 0.5 + sin(TIME * 2.7 + INSTANCE_CUSTOM.x * 1.7) * 0.2;
	at.x += sway * 0.022 * at.y * at.y;
	VERTEX = root + right * at.x * size.x + vec3(0.0, at.y * size.y, 0.0);
	NORMAL = vec3(d.x, 0.0, d.y);
	float cell = floor(INSTANCE_CUSTOM.z * 15.99);
	UV = (vec2(mod(cell, 4.0), floor(cell / 4.0)) + clamp(UV, 0.004, 0.996)) / 4.0;
	// Every one a slightly different hue.
	tint = mix(vec3(0.84, 0.90, 1.12), vec3(1.12, 1.00, 0.90), INSTANCE_CUSTOM.y);
	haze = smoothstep(60.0, 420.0, length(to_eye.xz));
}

void fragment() {
	vec4 t = texture(trees, UV);
	// Lit windows are the only thing painted this yellow.
	float lamp = smoothstep(0.80, 0.95, t.r) * smoothstep(0.35, 0.55, t.g) * (1.0 - smoothstep(0.10, 0.22, t.b));
	vec3 paint = t.rgb * tint;
	vec3 dark = paint * night * vec3(0.78, 0.86, 1.18);
	vec3 day = paint * vec3(1.12, 0.96, 0.88);
	vec3 c = mix(dark, day, house_light);
	c = mix(c, mix(far_night, far_day, house_light), haze * 0.55);
	ALBEDO = mix(c, t.rgb * 1.7, lamp * (1.0 - house_light * 0.5));
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
