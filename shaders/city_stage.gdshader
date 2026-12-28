shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// The store at night: a toy theater. Everything's painted on cardboard with a big
// brush: the wallpaper, the curtains, even the shadows under them.
#include "city_palette.gdshaderinc"
#include "city_box.gdshaderinc"
varying vec3 v_dark;
varying vec3 v_mid;
varying vec3 v_light;
varying float v_brush;
float soft(float d, float w) { return 1.0 - smoothstep(-w, w, d); }
float star(vec2 q, float r) { float a = atan(q.x, q.y); return length(q) - r * mix(1.0, 0.42, abs(fract(a * 0.79577 + 0.5) - 0.5) * 2.0); }
void fragment() {
	int row = int(pick + 0.5) * 4; vec3 own = STAGE[row], dark = STAGE[row + 1], light_ = STAGE[row + 2], gold = STAGE[row + 3];
	bool top_face = no.y > 0.5, under = no.y < -0.5; float far = length(VERTEX); float s = 0.02 + far * 0.0012;
	float t = p.x * no.z - p.z * no.x, wide = abs(no.x) > 0.5 ? size.z : size.x; float down = size.y * 0.5 - p.y, up = size.y - down;
	bool small = size.x + size.y + size.z - max(max(size.x, size.y), size.z) - min(min(size.x, size.y), size.z) < 2.2;
	vec2 at = top_face || under ? p.xz : vec2(t, p.y);
	// The brush: long strokes, dry at the end.
	float b1 = vn(at * vec2(0.9, 7.0) + seed), b2 = vn(at * vec2(2.6, 22.0) + seed * 2.0), wob = (vn(at * 0.8 + seed) - 0.5) * 0.24;
	if (!(top_face || under)) { b1 = vn(at.yx * vec2(0.8, 6.0) + seed); b2 = vn(at.yx * vec2(2.4, 20.0) + seed * 2.0); }
	float brush = b1 * 0.65 + b2 * 0.35; vec3 c = own; vec3 glow = vec3(0.0);
	if (is(CUTOUT)) { c = mix(mix(own, dark, 0.35), light_, smoothstep(0.35, 0.95, p.y / size.y + (brush - 0.5) * 0.8) * 0.6); c = mix(c, STAGE[32] * 1.3, crisp(0.5, rim)); }
	else if (is(GLOW)) { float r = min(wide * 0.5 - abs(t), min(down, up)); glow = mix(vec3(1.0, 0.76, 0.36), vec3(1.0, 0.46, 0.26), down / size.y) * crisp(0.1, r); c = gold * crisp(r, 0.1); }
	else if (is(MARK)) { vec2 q = size.xz * 0.5 - abs(p.xz); float r = min(q.x, q.y); c = r < 0.5 ? mix(STAGE[36], STAGE[40], crisp(0.5, fract((p.x + p.z) * 0.45))) : STAGE[37]; }
	else if (top_face) {
		float r = is(CAP) ? size.x * 0.5 - length(p.xz) : min(size.x * 0.5 - abs(p.x), size.z * 0.5 - abs(p.z));
		if (is(BOARDS) || is(PAVING)) {
			// The stage.
			float k = p.x / 1.5; float id = floor(k); float z = p.z / 6.5 + h1(id + seed); float cut = floor(z); float n = h2(vec2(id, cut) + seed);
			c = mix(STAGE[32], STAGE[33], 0.32 + n * 0.42); c = mix(c, STAGE[34], 0.30 * smoothstep(0.55, 0.9, brush)); c = mix(c, STAGE[4], 0.16);
			float gap = max(crisp(0.465, abs(fract(k) - 0.5)), crisp(0.492, abs(fract(z) - 0.5))); c = mix(c, STAGE[33] * 0.45, gap * crisp(far, 90.0));
			vec2 nail = vec2(abs(abs(fract(k) - 0.5) - 0.3) * 1.5, (0.5 - abs(fract(z) - 0.5)) * 6.5 - 0.3); c = mix(c, STAGE[33] * 0.4, soft(length(nail) - 0.055, 0.02) * crisp(far, 25.0));
		} else { c = mix(own, light_, 0.25 + 0.35 * brush); c = mix(c, gold, soft(abs(r - 0.18) - 0.05, s) * (small ? 0.0 : 0.8)); c = mix(c, light_, soft(r - 0.07, s) * 0.8); }
	} else if (under) {
		// The ceiling's a painted sky.
		c = mix(STAGE[24], STAGE[17], smoothstep(0.35, 0.75, vn(p.xz * 0.12 + seed) + (brush - 0.5) * 0.3)) * 0.8;
		vec2 g = p.xz / 3.4; vec2 id = floor(g); vec2 q = (fract(g) - 0.5) * 3.4 - (vec2(h2(id), h2(id + 5.0)) - 0.5) * 1.8; float r = 0.18 + 0.34 * h2(id + 9.0); if (h2(id + 2.0) > 0.35 && !small) { float d = star(q, r); c = mix(c, STAGE[38], soft(d, 0.02)); glow = STAGE[36] * soft(d, 0.02) * 0.35; }
	} else if (is(ROOM) || is(HOUSE) || is(STONE)) {
		// Wallpaper, wainscot, and a curtain rail all the way round.
		float k = t / 1.7; float id = floor(k); float odd = mod(id, 2.0); c = mix(own, mix(own, light_, 0.42), odd); c = mix(c, dark, 0.34 * smoothstep(0.45, 0.85, brush));
		vec2 q = vec2((fract(k) - 0.5) * 1.7, (fract(up / 2.3 + odd * 0.5) - 0.5) * 2.3); float m = min(abs(q.x) * 1.5 + abs(q.y) - 0.42, length(vec2(q.x, abs(q.y) - 0.72)) - 0.10); vec3 motif = odd > 0.5 ? own * 0.9 : mix(gold, own, 0.45); c = mix(c, motif, soft(m + wob * 0.2, s * 0.8)); c = mix(c, dark, soft(abs(fract(k + 0.5) - 0.5) * 1.7 - 0.035, s) * 0.6);
		if (up < 2.9 && size.y > 4.0) {
			float pn = (fract(t / 2.6) - 0.5) * 2.6; float d = max(abs(pn) - 0.95, abs(up - 1.35) - 0.8); vec3 wood = mix(STAGE[32], STAGE[33], 0.25 + 0.5 * brush); c = mix(wood, wood * 0.62, soft(d, s)); c = mix(c, STAGE[34], soft(abs(d) - 0.05, s) * (pn + up * 0.4 < 0.6 ? 0.85 : 0.15)); c = mix(c, STAGE[33] * 0.55, soft(abs(d - 0.12) - 0.04, s) * 0.7); c = mix(c, STAGE[35], soft(abs(up - 2.75) - 0.13, s) * 0.9); c = mix(c, STAGE[33] * 0.5, soft(abs(up - 2.56) - 0.05, s)); c = mix(c, STAGE[33] * 0.6, soft(up - 0.35, s));
		}
		if (size.y > 6.0 && down < 3.4) {
			float sw = wide / max(floor(wide / 5.0), 1.0); float x = (fract((t + wide * 0.5) / sw) - 0.5) * 2.0; float hem = 2.3 - x * x * 1.35 + wob * 0.6; float d = down - hem; vec3 cloth = STAGE[40]; float fold = sin(x * 14.0 / (0.55 + down * 0.24)) * 0.5 + 0.5;
			cloth = mix(STAGE[41], mix(STAGE[40], STAGE[42], 0.35), smoothstep(0.2, 0.9, fold * 0.8 + brush * 0.4)); c = mix(c, c * 0.45, (1.0 - smoothstep(0.0, 0.7, d)) * crisp(0.0, d)); c = mix(c, cloth, soft(d, s)); float fr = 0.16 + 0.10 * crisp(0.5, fract(t * 3.0)); c = mix(c, STAGE[36], soft(abs(d + 0.02) - fr, s)); c = mix(c, STAGE[37], soft(abs(fract(t * 3.0) - 0.5) * 0.33 - 0.03, s) * soft(abs(d + 0.02) - fr, s)); c = mix(c, STAGE[36], soft(down - 0.35, s));
		}
	} else if (is(CRATE)) {
		// Building blocks.
		float r = min(wide * 0.5 - abs(t), min(down, up)); float f = floor(h1(seed + no.x * 3.0 + no.z * 5.0) * 3.0); int r2 = int(mod(pick + f * 3.0 + 1.0, 6.0)) * 4; float R = min(wide, size.y) * 0.27; vec2 q = vec2(t, p.y);
		float d = f < 0.5 ? length(q) - R : (f < 1.5 ? star(q, R * 1.25) : abs(q.x) + abs(q.y) - R * 1.2); c = mix(STAGE[44], STAGE[45], 0.25 * brush); c = mix(c, STAGE[r2], soft(d + wob * 0.3, s)); c = mix(c, STAGE[r2 + 2], soft(d + R * 0.45 + wob, s) * 0.5); c = mix(c, own, soft(r - 0.34 + wob * 0.2, s)); c = mix(c, light_, soft(r - 0.08, s) * 0.7);
	} else if (is(DOOR)) {
		float a = abs(t); float mid = abs(a - wide * 0.25); c = mix(STAGE[40], STAGE[41], 0.15 + 0.5 * brush); float d = min(max(mid - wide * 0.16, abs(p.y - size.y * 0.18) - size.y * 0.22), max(mid - wide * 0.16, abs(p.y + size.y * 0.27) - size.y * 0.13)); c = mix(c, STAGE[41] * 0.8, soft(d, s)); c = mix(c, STAGE[36], soft(abs(d) - 0.07, s)); c = mix(c, STAGE[41] * 0.4, soft(a - 0.05, s)); c = mix(c, STAGE[38], soft(length(vec2(a - 0.45, p.y + size.y * 0.06)) - 0.17, s)); c = mix(c, STAGE[36], soft(min(wide * 0.5 - a, min(down, up)) - 0.16, s));
	} else { float r = min(wide * 0.5 - abs(t), min(down, up)); c = mix(own, dark, 0.5 * brush); if (!small) { c = mix(c, gold, soft(abs(r - 0.35) - 0.06, s) * 0.8); } c = mix(c, light_, soft(r - min(0.07, min(wide, size.y) * 0.12), s) * 0.7); }
	c *= 0.90 + 0.22 * brush; v_brush = brush;
	v_dark = c * vec3(0.30, 0.23, 0.42); v_mid = c * vec3(0.66, 0.55, 0.66); v_light = c * vec3(1.02, 0.90, 0.80);
	ALBEDO = vec3(1.0); ROUGHNESS = 1.0; EMISSION = v_dark * 1.1 + glow;
}
void light() {
	float nl = is(CUTOUT) ? abs(dot(NORMAL, LIGHT)) : dot(NORMAL, LIGHT); float edge = (v_brush - 0.5) * 0.35;
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += (v_mid - v_dark) * smoothstep(0.0, 0.25, nl + edge * 0.5) * smoothstep(0.35, 0.55, ATTENUATION);
	else { float a = ATTENUATION * (0.45 + 0.55 * clamp(nl, 0.0, 1.0)); a = a * (1.0 + edge * 1.2); vec3 k = LIGHT_COLOR / PI; DIFFUSE_LIGHT += (v_mid * smoothstep(0.03, 0.10, a) * 0.42 + v_light * (smoothstep(0.16, 0.24, a) * 0.32 + smoothstep(0.44, 0.56, a) * 0.30)) * k * smoothstep(-0.1, 0.15, nl); }
}
