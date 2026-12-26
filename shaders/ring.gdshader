shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform int shape = 0;              // 0 shock ring, 1 impact star, 2 scorch mark
uniform float progress = 0.0;
uniform float seed = 0.0;
uniform bool billboard = false;
uniform vec4 color : source_color = vec4(1.0, 0.843, 0.4, 1.0);
uniform vec4 color2 : source_color = vec4(0.96, 0.576, 0.165, 1.0);
uniform float glow = 1.2;

void vertex() {
	if (billboard) {
		float size = length(MODEL_MATRIX[0].xyz);
		vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
		c.xy += VERTEX.xy * size;
		c.z += 0.6;   // draw in front of whatever was hit
		POSITION = PROJECTION_MATRIX * c;
	}
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float a = atan(p.y, p.x);
	float r = length(p);
	float wob = sin(a * 5.0 + seed) * 0.05 + sin(a * 11.0 - seed * 2.0) * 0.035 + sin(a * 23.0 + seed) * 0.02;
	if (shape == 0) {
		float e = 1.0 - pow(1.0 - progress, 3.0);
		float outer = e * 0.92 + wob * 0.6;
		float thick = (1.0 - progress) * (0.30 + 0.12 * sin(a * 3.0 + seed));
		if (r > outer || r < outer - thick) discard;
		ALBEDO = (r > outer - thick * 0.45 ? color.rgb : color2.rgb) * glow;
	} else if (shape == 1) {
		float spikes = pow(abs(cos(a * 2.5 + seed)), 7.0) * 0.75 + pow(abs(cos(a * 4.0 + seed * 1.7)), 9.0) * 0.4;
		float lim = (0.16 + spikes) * (1.0 - progress * progress) + wob * 0.4;
		if (r > lim || r < progress * 0.55) discard;
		ALBEDO = (r < lim * 0.62 ? color.rgb : color2.rgb) * glow;
	} else {
		float lim = 0.78 + wob * 2.0;
		if (r > lim * (1.0 - smoothstep(0.7, 1.0, progress))) discard;
		float ember = step(0.0, sin(a * 7.0 + seed + r * 12.0) - 0.35 - progress * 2.2) * step(lim * 0.55, r);
		ALBEDO = mix(vec3(0.007, 0.004, 0.016), color2.rgb * glow, ember);
	}
}
