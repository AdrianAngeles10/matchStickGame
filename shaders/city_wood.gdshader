shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// The canal: a woodblock print. Flat color rubbed thin toward one edge, the grain
// of the plank showing through, and one thin dark line round everything.
#include "city_palette.gdshaderinc"
#include "city_box.gdshaderinc"
const vec3 KEY = vec3(0.0070, 0.0100, 0.0330);
varying vec3 v_dark;
varying vec3 v_mid;
varying vec3 v_light;
varying float v_aa;
float ln(float d, float w, float aa) { return (1.0 - smoothstep(w - aa, w + aa, d)) * clamp(w * 1.8 / aa, 0.0, 1.0); }
// Grain of a board: long lines that swim round knots.
float grain(vec2 q) { float bend = vn(q * vec2(0.16, 0.55)) * 5.0 + vn(q * vec2(0.05, 0.22) + 9.0) * 7.0; float k = fract(q.y * 2.6 + bend); return smoothstep(0.0, 0.35, k) * smoothstep(1.0, 0.55, k); }
float scale_(vec2 q) { q.y *= 2.0; for (int j = 1; j >= 0; j--) { float row = floor(q.y) - float(j); float off = mod(row, 2.0) * 0.5; vec2 d = vec2(q.x - floor(q.x - off) - 0.5 - off, (q.y - row) * 0.5); float l = length(d); if (l < 0.5) return l; } return 0.5; }
void fragment() {
	int row = int(pick + 0.5) * 4; vec3 own = WOOD[row], deep = WOOD[row + 1], pale = WOOD[row + 2], accent = WOOD[row + 3];
	bool top_face = no.y > 0.5, under = no.y < -0.5; float far = length(VERTEX); float aa = 0.0009 * far + 0.004; v_aa = aa;
	float t = p.x * no.z - p.z * no.x, wide = abs(no.x) > 0.5 ? size.z : size.x; float down = size.y * 0.5 - p.y, up = size.y - down;
	bool small = size.x + size.y + size.z - max(max(size.x, size.y), size.z) - min(min(size.x, size.y), size.z) < 2.2;
	vec2 at = top_face || under ? p.zx : vec2(t, p.y); float g = far < 80.0 ? grain(at + seed) : 0.5; float wob = (vn(at * 0.6 + seed) - 0.5) * 0.10;
	float w = 0.040 + wob * 0.12, l = 0.0; vec3 glow = vec3(0.0);
	// Bokashi: dark at the top, washed out toward the foot.
	float fade = smoothstep(0.0, 1.0, down / max(size.y, 1.0)); vec3 c = mix(deep, own, smoothstep(0.0, 0.55, fade)); c = mix(c, pale, smoothstep(0.62, 1.05, fade) * 0.55);
	if (is(CUTOUT)) { c = mix(pale, mix(own, deep, 0.3), smoothstep(0.0, 0.8, p.y / size.y)); l = crisp(0.5, rim); }
	else if (is(GLOW)) { float r = min(wide * 0.5 - abs(t), min(down, up)); glow = mix(vec3(1.0, 0.80, 0.46), vec3(1.0, 0.52, 0.30), down / size.y); vec2 q = abs(fract(vec2(t / 0.55, p.y / 0.7)) - 0.5); l = max(ln(r, 0.06, aa), ln(0.5 - max(q.x, q.y), 0.04, aa)); }
	else if (is(MARK)) { vec2 q = size.xz * 0.5 - abs(p.xz); float r = min(q.x, q.y); c = r < 0.5 ? mix(WOOD[36], WOOD[40], crisp(0.5, fract((p.x + p.z) * 0.45))) : WOOD[37]; l = ln(abs(r - 0.5), 0.05, aa); }
	else if (top_face) {
		float r = is(CAP) ? size.x * 0.5 - length(p.xz) : min(size.x * 0.5 - abs(p.x), size.z * 0.5 - abs(p.z)); c = mix(own, deep, 0.25 + 0.45 * vn(p.xz * 0.06 + seed));
		if (is(ROAD)) { vec3 r3 = traffic(wp.xz, TIME); c = deep; glow = WOOD[36] * r3.x + WOOD[40] * r3.y + WOOD[38] * r3.z * r3.z * 0.3; }
		else if (is(BOARDS)) { float k = p.x / 1.5; float id = floor(k); float z = p.z / 7.0 + h1(id + seed); c = mix(WOOD[32], WOOD[33], 0.40 + 0.35 * h2(vec2(id, floor(z)))); c = mix(c, WOOD[2 * 4], 0.18); l = max(ln((0.5 - abs(fract(k) - 0.5)) * 1.5, w * 0.8, aa), ln((0.5 - abs(fract(z) - 0.5)) * 7.0, w * 0.8, aa)); }
		else if (!small && !is(CAP)) { vec2 s = p.xz / vec2(4.2, 3.0) + vec2(vn(p.xz * 0.3 + seed), vn(p.zx * 0.3 + seed)) * 0.22; s.x += floor(s.y) * 0.5; vec2 f = 0.5 - abs(fract(s) - 0.5); c = mix(c, mix(c, pale, 0.30), crisp(0.62, h2(floor(s) + seed))); l = ln(min(f.x * 4.2, f.y * 3.0), w * 0.9, aa); }
		l = max(l, ln(r, w * 1.4, aa)); if (!small) c = mix(c, pale, ln(abs(r - 0.22), 0.10, aa) * 0.5);
	} else if (under) { c = mix(deep, own, 0.25 + 0.2 * vn(p.xz * 0.08)); vec2 f = 0.5 - abs(fract(p.xz / vec2(2.0, 9.0)) - 0.5); l = small ? 0.0 : ln(f.x * 2.0, w * 0.9, aa); if (!small) c = mix(c, c * 0.5, crisp(0.42, abs(fract(p.z / 9.0) - 0.5))); }
	else if (is(STONE)) {
		// The canal wall: big stones, no two the same, weed at the foot.
		vec2 s = vec2(t / 3.2, p.y / 1.7); s += vec2(vn(vec2(t, p.y) * 0.35 + seed), vn(vec2(p.y, t) * 0.35 + 4.0)) * 0.34; s.x += h1(floor(s.y)) * 0.9; vec2 id = floor(s); vec2 f = 0.5 - abs(fract(s) - 0.5); float n = h2(id + seed); c = mix(c, mix(own, pale, 0.35), crisp(0.68, n) * 0.7); c = mix(c, deep, crisp(n, 0.2) * 0.5); float d = min(f.x * 3.2, f.y * 1.7); l = ln(d, w * 1.2, aa); c = mix(c, pale, ln(abs(d - 0.16), 0.05, aa) * crisp(0.5, fract(s.y)) * 0.55); float weed = vn(vec2(t * 1.3, 2.0)) * 1.8 + 0.3; c = mix(c, WOOD[12], crisp(up, weed) * 0.8); l = max(l, ln(abs(up - weed), w, aa));
	} else if (is(ROOM)) {
		// Planks, up and down, posts and a lintel in front of them.
		float k = t / 1.1; float id = floor(k); float n = h2(vec2(id, seed)); c = mix(c, deep, 0.45 * crisp(n, 0.33)); c = mix(c, pale, 0.18 * crisp(0.75, n)); l = ln((0.5 - abs(fract(k) - 0.5)) * 1.1, w * 0.8, aa);
		float pw = wide / max(floor(wide / 6.5), 1.0); float x = abs(fract((t + wide * 0.5) / pw) - 0.5) * pw; float post = pw * 0.5 - x - 0.42; float beam = min(abs(down - 1.0) - 0.42, abs(up - 0.45) - 0.45); if (size.y > 13.0) beam = min(beam, abs(up - 6.4) - 0.35); float d = min(post, beam); if (d < 0.0) { c = mix(WOOD[34], WOOD[32], 0.55 + 0.4 * fade) * 0.72; l = 0.0; } c *= 1.0 - (1.0 - smoothstep(0.0, 0.5, d)) * crisp(0.0, d) * 0.45; l = max(l, ln(abs(d), w * 1.1, aa));
	} else if (is(HOUSE) && wide > 4.0) {
		float n = max(floor((wide - 1.0) / 3.6), 1.0); float cw = (wide - 1.0) / n; vec2 q0 = vec2((t + (wide - 1.0) * 0.5) / cw, (down - 2.4) / 4.4); vec2 id = floor(q0); vec2 q = (fract(q0) - 0.5) * vec2(cw, 4.4); float tiles = scale_(vec2(t / 1.1, down / 1.1)); if (down < 1.7) { c = mix(deep, own, 0.4); l = ln(abs(tiles - 0.46) * 1.1, w * 0.8, aa); } l = max(l, ln(abs(down - 1.75), w * 1.5, aa));
		if (q0.x > 0.0 && q0.x < n && q0.y > 0.0 && (id.y + 1.0) * 4.4 + 2.4 < size.y) { float d = max(abs(q.x) - cw * 0.34, abs(q.y) - 1.35); float on = crisp(h2(id + seed * 5.0), awake); vec2 k = 0.5 - abs(fract(vec2(q.x / 0.62, q.y / 0.9)) - 0.5); if (d < 0.0) { glow = mix(vec3(1.0, 0.76, 0.42), vec3(1.0, 0.48, 0.28), 0.5 - q.y / 2.7) * on; c = mix(deep * 0.8, vec3(0.0), on); l = max(l, ln(min(k.x * 0.62, k.y * 0.9), w * 0.7, aa) * 0.85); vec2 a = vec2(q.x / (cw * 0.68) + 0.5, 0.5 - q.y / 2.7); float pk = floor(h2(id * 2.1 + seed) * 30.0); if (pk < 16.0 && a.x > 0.01 && a.x < 0.99 && a.y > 0.01 && a.y < 0.99) glow = mix(glow, vec3(0.16, 0.05, 0.12), textureLod(people, (vec2(mod(pk, 4.0), floor(pk / 4.0)) + a) / 4.0, clamp(log2(far * 0.05), 0.0, 5.0)).a * 0.85 * on); } l = max(l, ln(abs(d), w * 1.3, aa)); }
	} else if (is(CRATE)) { float r = min(wide * 0.5 - abs(t), min(down, up)); float x = abs(abs(t) * size.y / wide - abs(p.y)) * 0.8; float a = min(r - 0.36, x - 0.26); c = mix(mix(deep, own, 0.45), mix(own, pale, 0.25 + 0.2 * fade), crisp(a, 0.0)); l = max(ln(abs(a), w, aa), crisp(0.0, a) * ln((0.5 - abs(fract(down / 0.85) - 0.5)) * 0.85, w * 0.7, aa)); }
	else if (is(DOOR)) { float a = abs(t); c = mix(WOOD[40], WOOD[41], 0.25 + 0.45 * (1.0 - fade)); vec2 k = 0.5 - abs(fract(vec2(t / 1.1, p.y / 1.4)) - 0.5); l = ln(min(k.x * 1.1, k.y * 1.4), w * 0.8, aa) * 0.8; float d = length(vec2(t, p.y)) - min(wide, size.y) * 0.26; if (d < 0.0) { c = WOOD[46]; l = 0.0; glow = WOOD[46] * 0.12; } l = max(l, max(ln(abs(d), w * 1.4, aa), ln(a, w * 1.4, aa))); }
	else if (is(BRICKS) || is(PLANKS)) { float k = t / 1.0; l = ln(0.5 - abs(fract(k) - 0.5), w * 0.8, aa); c = mix(c, deep, 0.4 * crisp(h1(floor(k) + seed), 0.4)); }
	if (abs(no.y) < 0.5 && !is(CUTOUT) && !is(GLOW)) l = max(l, ln(min(wide * 0.5 - abs(t), min(down, up)), small ? min(w * 1.3, wide * 0.14) : w * 1.6, aa));
	c = mix(c, mix(c, pale, 0.20), g * 0.42 * (1.0 - smoothstep(25.0, 70.0, far))); c *= 0.94 + 0.12 * vn(at * 6.0);
	c = mix(c, KEY, l); glow *= 1.0 - l;
	v_dark = c * vec3(0.26, 0.28, 0.43); v_mid = c * vec3(0.52, 0.53, 0.68); v_light = c * vec3(1.0, 0.94, 0.90);
	ALBEDO = vec3(1.0); ROUGHNESS = 1.0; EMISSION = v_dark * 1.05 + glow;
}
void light() {
	float nl = is(CUTOUT) ? abs(dot(NORMAL, LIGHT)) : dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += (v_mid - v_dark) * smoothstep(0.0, 0.4, nl) * ATTENUATION;
	else { float a = ATTENUATION * (0.5 + 0.5 * clamp(nl, 0.0, 1.0)); DIFFUSE_LIGHT += mix(v_mid, v_light, smoothstep(0.1, 0.5, a)) * (LIGHT_COLOR / PI) * (smoothstep(0.0, 0.5, a) * 0.6 + step(0.30, a) * 0.16) * smoothstep(-0.05, 0.2, nl); }
}
