shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Last train, and the clock tower: one metal ink on midnight blue. No shadows, only
// flat shapes, and a thin bright edge where one stops and the next begins.
#include "city_box.gdshaderinc"
uniform vec4 night : source_color = vec4(0.055, 0.058, 0.17, 1.0);
uniform vec4 dusk : source_color = vec4(0.14, 0.075, 0.24, 1.0);
uniform vec4 metal : source_color = vec4(0.93, 0.68, 0.30, 1.0);
uniform vec4 other : source_color = vec4(0.80, 0.36, 0.36, 1.0);
varying vec3 v_line;
float ln(float d, float w, float aa) { return (1.0 - smoothstep(w - aa, w + aa, d)) * clamp(w * 1.6 / aa, 0.0, 1.0); }
// Fish scales with fans in them: x how far from the fan's hinge (0 to 0.5), y the angle.
vec2 fans(vec2 q) {
	q.y *= 2.0;
	for (int j = 1; j >= 0; j--) {
		float row = floor(q.y) - float(j); float off = mod(row, 2.0) * 0.5; float cx = floor(q.x - off) + 0.5 + off; vec2 d = vec2(q.x - cx, (q.y - row) * 0.5); float l = length(d);
		if (l < 0.5) return vec2(l, atan(d.x, d.y));
	}
	return vec2(0.5, 0.0);
}
void fragment() {
	bool top_face = no.y > 0.5, under = no.y < -0.5; float far = length(VERTEX); float aa = 0.0009 * far + 0.004;
	float t = p.x * no.z - p.z * no.x, wide = abs(no.x) > 0.5 ? size.z : size.x; float down = size.y * 0.5 - p.y, up = size.y - down;
	bool small = size.x + size.y + size.z - max(max(size.x, size.y), size.z) - min(min(size.x, size.y), size.z) < 2.2;
	vec3 gold = metal.rgb; if (abs(pick - 10.0) < 0.5 || abs(pick - 1.0) < 0.5) gold = other.rgb; if (abs(pick - 11.0) < 0.5) gold = mix(metal.rgb, vec3(1.0), 0.55);
	// Three papers: midnight, dusk, and one with a breath of metal in it.
	float drift = vn((top_face || under ? wp.xz : vec2(t + seed, wp.y)) * 0.05 + 3.0);
	vec3 a0 = mix(night.rgb, dusk.rgb, smoothstep(0.3, 0.9, drift) * 0.7), a1 = mix(dusk.rgb, night.rgb, smoothstep(0.3, 0.9, drift) * 0.4) * 1.25, a2 = mix(dusk.rgb, metal.rgb, 0.20);
	vec3 c = a0; float w = 0.045, l = 0.0; vec3 glow = vec3(0.0);
	if (is(CUTOUT)) {
		vec2 q = p.xy - vec2(0.0, size.y * 0.5); float r = length(q) / size.y; c = a2 * 1.2; c = mix(c, a1, crisp(r, 0.34)); c = mix(c, a2 * 1.6, crisp(r, 0.12)); l = max(crisp(0.5, rim), max(ln(abs(r - 0.34) * size.y, w * 0.7, aa), ln(abs(r - 0.12) * size.y, w * 0.7, aa)) * crisp(abs(pick - 9.0), 0.5));
	} else if (is(GLOW)) { float r = min(wide * 0.5 - abs(t), min(down, up)); glow = mix(vec3(1.0, 0.78, 0.40), vec3(1.0, 0.50, 0.28), down / size.y) * crisp(0.1, r); l = ln(r, 0.08, aa); }
	else if (is(MARK)) { vec2 q = size.xz * 0.5 - abs(p.xz); float r = min(q.x, q.y); c = r < 0.55 ? mix(a0, gold * 0.8, crisp(0.5, fract((p.x + p.z) * 0.45))) : a2; l = max(ln(abs(r - 0.55), 0.05, aa), ln(r, 0.06, aa)); }
	else if (top_face || under) {
		vec2 q = size.xz * 0.5 - abs(p.xz); float r = is(CAP) ? size.x * 0.5 - length(p.xz) : min(q.x, q.y);
		if (is(ROAD)) { c = night.rgb * 0.7; vec3 r3 = traffic(wp.xz, TIME); glow = metal.rgb * (r3.x + r3.z * r3.z * 0.35) + other.rgb * r3.y; }
		else if (small) { c = a2; l = ln(r, w, aa); }
		else if (is(CAP)) { c = mix(a1, a2, crisp(0.5, fract(r / 1.6))); l = ln(r, w * 1.4, aa); }
		else {
			// Big tiles, dark and darker, a compass rose in one out of four.
			vec2 g = p.xz / 5.0; vec2 id = floor(g); vec2 f = (fract(g) - 0.5) * 5.0; float odd = mod(id.x + id.y, 2.0); c = mix(a0, a1, odd * (under ? 0.45 : 0.8)); float cell = 2.5 - max(abs(f.x), abs(f.y));
			if (odd > 0.5 && mod(id.x, 2.0) < 0.5) { vec2 k = abs(f); vec2 e = abs(vec2(f.x + f.y, f.x - f.y)) * 0.707; float star = min(min(k.x + k.y * 5.0, k.y + k.x * 5.0) - 2.1, (min(e.x + e.y * 4.0, e.y + e.x * 4.0) - 1.35)) * 0.3; float half_ = crisp(0.0, f.x * f.y * (k.x - k.y)); c = mix(c, mix(a2, a2 * 1.8, half_), crisp(star, 0.0)); l = ln(abs(star), w * 0.6, aa) * 0.8; }
			l = max(l, ln(cell, w * 0.5, aa) * 0.45) * (1.0 - smoothstep(40.0, 120.0, far)); if (under) l *= 0.6; c = mix(c, a2, crisp(r, 0.5)); l = max(l, max(ln(r, w * 1.3, aa), ln(abs(r - 0.5), w * 0.8, aa)));
		}
	} else if (is(HOUSE) && wide > 4.0 && size.y > 7.0) {
		float n = max(floor((wide - 1.2) / 2.6), 1.0); float cw = (wide - 1.2) / n; vec2 g = vec2((t + (wide - 1.2) * 0.5) / cw, (down - 2.6) / 3.8); vec2 id = floor(g); vec2 q = (fract(g) - 0.5) * vec2(cw, 3.8);
		float edge = min(wide * 0.5 - abs(t), down); c = mix(a0, a1, mod(id.x, 2.0) * 0.7); c = mix(c, a2, crisp(down, 1.5)); l = max(ln(edge, w * 1.4, aa), ln(abs(down - 1.5), w, aa));
		if (g.x > 0.0 && g.x < n && g.y > 0.0) {
			float d = max(abs(q.x) - cw * 0.24, abs(q.y) - 1.25); float on = crisp(h2(id + seed * 7.0), awake); float who = h2(id * 1.3 + seed);
			vec3 warm = who < 0.75 ? vec3(1.0, 0.72, 0.32) : other.rgb * 1.3; vec3 pane = warm * (0.75 + 0.35 * crisp(0.0, q.y)); vec2 a = vec2(q.x / (cw * 0.48) + 0.5, 0.5 - q.y / 2.5); float pk = floor(h2(id * 2.7 + seed) * 26.0);
			if (pk < 16.0 && a.x > 0.01 && a.x < 0.99 && a.y > 0.01 && a.y < 0.99) pane = mix(pane, night.rgb, textureLod(people, (vec2(mod(pk, 4.0), floor(pk / 4.0)) + a) / 4.0, clamp(log2(far * 0.05), 0.0, 5.0)).a);
			glow = pane * on * (1.0 - smoothstep(-aa, aa, d)); l = max(l, ln(abs(d), w * 0.7, aa) * 0.8);
		}
	} else if (is(DECO)) {
		// The tower: ribs all the way up, a frieze every so often.
		float rib = wide / max(floor(wide / 4.0), 1.0); float x = (fract((t + wide * 0.5) / rib) - 0.5) * rib; float side = rib * 0.5 - abs(x); float storey = 7.5; float f = fract(up / storey) * storey; float band = f - (storey - 1.7);
		c = mix(a0, a1, crisp(0.45, side)); c = mix(c, a2, crisp(side, 0.45)); l = max(ln(side, w, aa) * 0.0, ln(abs(side - 0.45), w, aa));
		if (band > 0.0) { vec2 s = fans(vec2(t / 1.7, (band - 0.1) / 1.7)); float k = s.x * 4.0; c = mix(a1, a2 * 1.5, crisp(0.5, fract(k))); l = max(max(ln(band, w * 1.1, aa), ln(1.7 - band, w * 1.1, aa)), ln(abs(s.x - 0.48) * 1.7, w * 0.8, aa)); }
		else { float slit = max(abs(x) - 0.42, abs(f - 2.7) - 1.7); float r = h2(vec2(floor((t + wide * 0.5) / rib), floor(up / storey)) + seed); glow = vec3(1.0, 0.70, 0.30) * crisp(r, awake * 0.7) * (1.0 - smoothstep(-aa, aa, slit)); l = max(l, ln(abs(slit), w * 0.8, aa)); }
	} else if (is(ROOM) || is(STONE)) {
		// One sunrise to a panel, a plain foot, a row of fans under the ceiling.
		float n = max(floor(wide / 8.0), 1.0); float pw = wide / n; float x = (fract((t + wide * 0.5) / pw) - 0.5) * pw; float side = pw * 0.5 - abs(x); float h_ = clamp(size.y, 6.0, 15.0); float y = mod(up, h_); float foot = 1.2, head = h_ - 1.7;
		c = mix(a0, a1, clamp((y - foot) / (head - foot), 0.0, 1.0) * 0.8);
		if (y < foot) { c = a2; l = ln(abs(y - foot), w * 1.2, aa); }
		else if (y > head) { float b = y - head; vec2 s = fans(vec2(t / 1.7, (b - 0.1) / 1.7)); c = mix(a1, a2 * 1.35, crisp(0.5, fract(s.x * 4.0))); l = max(ln(b, w * 1.2, aa), ln(abs(s.x - 0.48) * 1.7, w * 0.7, aa)); }
		else {
			vec2 q = vec2(x, y - foot); float r = length(q); float a = atan(q.x, q.y); float R = min(pw * 0.5 - 0.9, (head - foot) * 0.60); float rays = crisp(0.5, fract(a * 3.8197 + 0.25));
			if (r < R) { c = mix(a1 * 0.9, a2 * 1.15, rays); if (r < R * 0.28) c = a2 * 1.8; l = ln(abs(r - R * 0.28), w * 0.8, aa); }
			l = max(l, ln(abs(r - R), w * 1.1, aa)); if (side < 0.4) c = a2; l = max(l, ln(abs(side - 0.4), w * 0.8, aa));
		}
	} else if (is(DOOR)) {
		float s = abs(t); float d = s / (wide * 0.5) + abs(p.y) / (size.y * 0.5); c = mix(a2 * 1.3, a2 * 2.2, crisp(d, 0.92)); c = mix(c, a1, crisp(d, 0.62)); if (d < 0.26) glow = vec3(1.0, 0.70, 0.30);
		l = max(ln(s, w * 1.2, aa), ln(min(wide * 0.5 - s, min(down, up)), w * 2.0, aa)); l = max(l, max(ln(abs(d - 0.92), 0.02, aa * 0.4), ln(abs(d - 0.62), 0.014, aa * 0.4)));
	} else if (is(PLANKS)) { float k = t / 1.2; c = mix(a1, a2, crisp(0.5, fract(k * 0.5))); float b = min(abs(down - size.y * 0.24), abs(down - size.y * 0.76)); c = mix(c, gold * 0.5, crisp(b, 0.2)); l = ln(abs(b - 0.2), w, aa); }
	else if (is(CRATE)) { float r = min(wide * 0.5 - abs(t), min(down, up)); float x = abs(abs(t) * size.y / wide - abs(p.y)) * 0.8; float k = min(r - 0.36, x - 0.2); c = mix(a1, a2 * 1.4, crisp(k, 0.0)); l = max(ln(r, w, aa), ln(abs(k), w * 0.7, aa)); }
	else { float r = min(wide * 0.5 - abs(t), min(down, up)); c = small ? a2 * 1.2 : mix(a1, a2, 0.4); l = max(ln(r, small ? min(w, wide * 0.10) : w * 1.3, aa), small ? 0.0 : ln(abs(r - 0.35), w * 0.6, aa) * 0.8); }
	// Gold leaf isn't even.
	float leaf = 0.72 + 0.35 * vn(vec2(t, wp.y) * 0.4 + seed) + 0.16 * sin(wp.y * 0.3 + wp.x * 0.17 + wp.z * 0.17);
	v_line = c; ALBEDO = vec3(1.0); ROUGHNESS = 1.0;
	EMISSION = mix(c * 0.72, gold * leaf * 0.80, clamp(l, 0.0, 1.0)) + glow;
}
void light() {
	float nl = is(CUTOUT) ? abs(dot(NORMAL, LIGHT)) : dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += v_line * 0.5 * smoothstep(0.0, 0.4, nl) * ATTENUATION;
	else { float a = ATTENUATION * (0.5 + 0.5 * clamp(nl, 0.0, 1.0)); DIFFUSE_LIGHT += (v_line * 1.5 + metal.rgb * 0.035) * (LIGHT_COLOR / PI) * (smoothstep(0.02, 0.05, a) * 0.22 + smoothstep(0.14, 0.18, a) * 0.28 + smoothstep(0.40, 0.46, a) * 0.30) * smoothstep(-0.05, 0.1, nl); }
}
