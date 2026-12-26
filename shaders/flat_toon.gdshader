shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Plain color version of the character shading, for props.
uniform vec4 color : source_color = vec4(0.88, 0.71, 0.51, 1.0);
uniform float glow = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	EMISSION = mix(color.rgb * vec3(0.42, 0.34, 0.62), color.rgb * 1.3, glow);
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	vec3 dark = color.rgb * vec3(0.42, 0.34, 0.62);
	if (LIGHT_IS_DIRECTIONAL) {
		float lines = sin((lp.x * 0.8 + lp.y * 1.5 - lp.z * 0.6) * 30.0);
		float lit = step(0.02, nl - 0.12 * (0.5 + 0.5 * lines)) * step(0.4, ATTENUATION);
		DIFFUSE_LIGHT += (color.rgb - dark) * lit * (1.0 - glow);
	} else {
		DIFFUSE_LIGHT += color.rgb * (LIGHT_COLOR / PI) * step(0.05, nl) * smoothstep(0.02, 0.5, ATTENUATION) * 0.35;
	}
}
