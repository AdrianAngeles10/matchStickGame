shader_type spatial;
render_mode world_vertex_coords, ambient_light_disabled, specular_disabled;
// Things beside the track. Each one starts at INSTANCE_CUSTOM.x along Z and is
// carried past by `scroll`; when it leaves behind you it comes round in front.
// Painted in vertex colors: shadows lean blue, moonlight leans pale. Alpha 0 is
// a lit window.
uniform float scroll = 0.0;
uniform float span = 600.0;
uniform float center = 0.0;
// How much of the color is left in the dark.
uniform float night : hint_range(0.0, 1.0) = 0.33;
// 0 is night, 1 is morning. Set while playing.
global uniform float house_light;
varying vec3 paint;
varying float lamp;

void vertex() {
	float z = INSTANCE_CUSTOM.x + scroll - center + span * 0.5;
	VERTEX.z += z - floor(z / span) * span - span * 0.5 + center;
	paint = pow(COLOR.rgb, vec3(2.2));
	// Every one a slightly different hue.
	paint *= mix(vec3(0.82, 0.90, 1.12), vec3(1.12, 1.02, 0.92), INSTANCE_CUSTOM.y);
	lamp = 1.0 - COLOR.a;
}

void fragment() {
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	vec3 dark = paint * mix(night * vec3(0.78, 0.84, 1.10), vec3(1.15, 1.0, 0.95), house_light);
	EMISSION = mix(dark, paint * 1.5, lamp * (1.0 - house_light * 0.6));
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = step(0.10, dot(NORMAL, LIGHT)) * step(0.4, ATTENUATION);
		DIFFUSE_LIGHT += paint * mix(vec3(0.36, 0.43, 0.62), vec3(0.95, 0.78, 0.55), house_light) * lit * (1.0 - lamp);
	}
}
