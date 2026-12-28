shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Episode 2: the street as a cheap printed comic. Flat inks, fat lines, light and
// shadow in a few clean steps, and the color never quite where the line is.
#include "city_palette.gdshaderinc"
#include "city_box.gdshaderinc"
const vec3 INK = vec3(0.0070, 0.0040, 0.0160);
const vec3 LAMP = vec3(1.0, 0.571, 0.073);
const vec3 LAMP2 = vec3(0.888, 0.147, 0.107);
const vec3 TEAL = vec3(0.047, 0.342, 0.342);
const vec3 CREAM = vec3(0.847, 0.672, 0.393);
varying vec3 v_lit;
// How much of the darker or lighter ink: flat steps with a clean edge, no dots.
float tone(float x) { float k = clamp(1.58 * x * abs(x), 0.0, 1.0); return smoothstep(0.10, 0.13, k) * 0.34 + smoothstep(0.40, 0.44, k) * 0.33 + smoothstep(0.74, 0.79, k) * 0.33; }

void fragment() {
	int row = int(pick + 0.5) * 4;
	vec3 fill = PRINT[row], shade = PRINT[row + 1], lit = PRINT[row + 2], deep = PRINT[row + 3];
	bool top_face = no.y > 0.5, under = no.y < -0.5;
	float far = length(VERTEX);
	float t = p.x * no.z - p.z * no.x, wide = abs(no.x) > 0.5 ? size.z : size.x;
	float down = size.y * 0.5 - p.y, up = wp.y - street_y;
	float wob = (vn(vec2(t, p.y) * 0.7 + seed) - 0.5) * 0.22;
	float lw = clamp(0.09 + far * 0.0012, 0.09, 0.26);
	bool small = size.x + size.y + size.z - max(max(size.x, size.y), size.z) - min(min(size.x, size.y), size.z) < 2.2 && !is(HOUSE) && !is(ROOM) && !is(CRATE) && !is(DOOR) && !is(GLOW);
	// The street throws its light up the houses.
	float low = 1.0 - smoothstep(0.0, 26.0, up + wob * 6.0);
	vec3 c = mix(fill, shade, tone(smoothstep(0.15, 1.0, 1.0 - low) * 1.02));
	c = mix(c, lit, tone((low - 0.42) * 1.5));
	if (small) c = mix(shade, fill, tone(0.35 + 0.4 * low + 0.25 * p.y / size.y));
	vec3 glow = vec3(0.0); float line = 0.0;
	if (is(CUTOUT)) {
		c = mix(fill, shade, tone(0.95 - p.y / size.y * 0.9)); line = crisp(0.5, rim);
	} else if (is(MARK)) {
		vec2 q = size.xz * 0.5 - abs(p.xz); float r = min(q.x, q.y); c = LAMP * 0.75; line = max(crisp(abs(r - 0.6), 0.10), crisp(r, 0.12)); c = mix(c, INK, crisp(r, 0.6) * crisp(0.5, fract((p.x + p.z) * 0.45)));
	} else if (top_face && is(ROAD)) {
		// Wet tarmac: whatever hangs over the street stands on its head in it.
		vec2 r = p.xz; float streak = vn(vec2(r.x * 1.1, r.y * 0.05)) * 0.7 + vn(vec2(r.x * 3.1, r.y * 0.12)) * 0.3;
		float which = vn(vec2(r.x * 0.12 + 7.0, r.y * 0.03));
		vec3 neon = which < 0.40 ? lit : (which < 0.62 ? LAMP : TEAL);
		c = mix(shade * 0.42, shade * 0.95, tone(vn(r * 0.05) * 0.8));
		if (size.x < 60.0) {
			float puddle = smoothstep(0.48, 0.52, vn(r * vec2(0.13, 0.09) + 3.0));
			c = mix(c, neon * 0.85, tone((streak - 0.52) * 2.6) * mix(0.55, 1.0, puddle));
			float bx = abs(p.x); float dash = crisp(fract(r.y / 7.0), 0.55);
			c = mix(c, CREAM, crisp(abs(bx - 14.0), 0.16 + wob * 0.1) * dash);
			c = mix(c, LAMP * 0.85, crisp(abs(bx - 3.6), 0.14));
		} else { vec3 r3 = traffic(wp.xz, TIME); c = mix(c, LAMP * 0.8, tone(r3.z * 0.8)); glow = LAMP * crisp(0.5, r3.x) + LAMP2 * crisp(0.5, r3.y); c *= 1.0 - crisp(0.5, r3.x + r3.y); }
	} else if (top_face) {
		bool cap = is(CAP);
		c = mix(shade, fill, 0.45 + 0.25 * tone(vn(p.xz * 0.08 + seed) * 0.9));
		vec2 q = size.xz * 0.5 - abs(p.xz); float r = cap ? size.x * 0.5 - length(p.xz) : min(q.x, q.y);
		if (is(BOARDS)) { float b = p.x / 1.3; vec2 f = vec2(abs(fract(b) - 0.5), abs(fract(p.z / 7.0 + h1(floor(b))) - 0.5)); line = crisp(0.462, f.x) * 0.8 + crisp(0.494, f.y) * 0.8; c = mix(c, lit * 0.5, 0.25 * crisp(0.6, h2(vec2(floor(b), floor(p.z / 7.0 + h1(floor(b))))))); }
		else if (!small) {
			// Slabs, a few of them wet.
			vec2 s = p.xz / 3.2; vec2 f = abs(fract(s) - 0.5); line = crisp(0.5 - 0.016 - (vn(p.xz * 0.8) - 0.5) * 0.02, max(f.x, f.y)) * 0.6;
			float wet = vn(p.xz * vec2(0.11, 0.08) + seed); if (is(PAVING) && wet > 0.60) { float streak = vn(vec2(p.x * 1.6, p.z * 0.16)); c = mix(shade * 0.55, mix(lit, LAMP, crisp(0.55, vn(p.xz * 0.06 + 9.0))) * 0.9, tone((streak - 0.42) * 2.2)); line *= 0.4; line = max(line, crisp(abs(wet - 0.60), 0.006)); }
			else if (is(PAVING)) c = mix(c, deep, crisp(h2(floor(s)), 0.16));
		}
		if (!is(PAVING) || !small) {
			float e = small ? 0.16 : 0.42; c = mix(c, lit, crisp(r, e + wob * 0.3) * (is(PAVING) || is(BOARDS) ? 0.0 : 1.0)); line = max(line, crisp(abs(r - e - 0.04), 0.05) * (is(PAVING) || is(BOARDS) ? 0.0 : 1.0)); line = max(line, crisp(r, is(PAVING) || is(BOARDS) ? 0.0 : 0.05));
		}
	} else if (under) {
		c = mix(shade, deep, tone(0.6)) * 0.8; vec2 q = size.xz * 0.5 - abs(p.xz); line = crisp(min(q.x, q.y), lw);
		if (!small) { vec2 f = abs(fract(p.xz / 4.5) - 0.5); line = max(line, crisp(0.47, max(f.x, f.y)) * 0.8); }
	} else if (is(GLOW)) {
		vec2 q = vec2(t, p.y); glow = mix(LAMP, LAMP2, tone(down / size.y * 0.7)); c = vec3(0.0); line = max(crisp(abs(t), 0.06), crisp(abs(down - size.y * 0.4), 0.05));
	} else if (is(DOOR)) {
		float mid = abs(abs(t) - wide * 0.25); c = mix(PRINT[32], PRINT[34], tone(0.75 - down / size.y)); line = crisp(abs(t), lw * 0.8);
		float a = max(mid - wide * 0.17, abs(p.y - size.y * 0.16) - size.y * 0.24); float b = max(mid - wide * 0.17, abs(p.y + size.y * 0.28) - size.y * 0.12); float k = min(a, b);
		c = mix(c, mix(PRINT[33], PRINT[32], tone(0.5)), crisp(k, 0.0)); line = max(line, crisp(abs(k), lw * 0.7)); line = max(line, crisp(length(vec2(abs(t) - 0.5, p.y + size.y * 0.06)), 0.20));
	} else if (is(PLANKS)) {
		float k = t / 1.2; c = mix(c, shade, crisp(h2(vec2(floor(k), seed)), 0.35) * 0.6); line = crisp(0.45, abs(fract(k) - 0.5));
		float band = min(abs(down - size.y * 0.24), abs(down - size.y * 0.76)); c = mix(c, PRINT[28], crisp(band, 0.28)); line = max(line * crisp(0.28, band), crisp(abs(band - 0.28), 0.07));
	} else if (is(CRATE)) {
		float r = min(wide * 0.5 - abs(t), min(down, size.y - down)); float x = abs(abs(t) * size.y / wide - abs(p.y)) * 0.8; float a = min(r - 0.36, x - 0.26);
		c = mix(mix(shade, fill, 0.4), mix(fill, lit, tone(0.35)), crisp(a, 0.0)); line = crisp(abs(a), 0.06); line = max(line, crisp(0.0, a) * crisp(0.45, abs(fract(down / 0.85) - 0.5)));
	} else if (is(BRICKS) || (is(ROOM) && !small)) {
		vec2 b = vec2(t / 1.5, down / 0.7); b.x += floor(b.y) * 0.5; vec2 f = abs(fract(b) - 0.5); float some = is(BRICKS) ? 1.0 : smoothstep(0.50, 0.52, vn(vec2(t, p.y) * 0.2 + seed));
		c = mix(c, deep, crisp(h2(floor(b) + seed), 0.25) * some); line = crisp(0.455, max(f.x, f.y * 0.98)) * some * crisp(far, 80.0) * 0.85;
	} else if (is(HOUSE) && wide > 5.0) {
		vec2 cell = vec2(3.3 + h1(seed) * 0.8, 4.0);
		float n = max(floor((wide - 1.6) / cell.x), 1.0); cell.x = (wide - 1.6) / n;
		float shop = 6.4; vec2 off = vec2(0.16, 0.11);   // the color plate slipped this far
		if (up > shop + 0.6) {
			vec2 g = vec2((t + n * cell.x * 0.5) / cell.x, (up - shop - 0.8) / cell.y); vec2 id = floor(g);
			if (g.x > 0.0 && g.x < n && down > 2.2 + 0.0 && (id.y + 1.0) * cell.y + shop + 0.8 < up + down - 1.6 && size.y - down > 0.6) {
				vec2 q = (fract(g) - 0.5) * cell + wob * 0.4; vec2 h = vec2(cell.x * 0.27, cell.y * 0.31);
				float r = h2(id + seed * 11.0), who = h2(id * 1.9 + seed * 3.0);
				float d = box(q, h), df = box(q - off, h);
				if (r < awake) {
					vec3 l = who < 0.66 ? LAMP : LAMP2;
					vec3 w = mix(l, mix(l, LAMP2, 0.75), tone(clamp((q.y / h.y) * -0.6 + 0.25, 0.0, 1.0)));
					vec2 a = vec2(q.x / (h.x * 2.0) + 0.5, 0.5 - q.y / (h.y * 2.0)); float pk = floor(h2(id * 3.3 + seed) * 24.0);
					a.x += sin(TIME * (0.8 + who) + r * 50.0) * 0.02;
					float s = 0.0; if (pk < 16.0 && a.x > 0.01 && a.x < 0.99 && a.y > 0.01 && a.y < 0.99) s = textureLod(people, (vec2(mod(pk, 4.0), floor(pk / 4.0)) + a) / 4.0, clamp(log2(far * 0.05), 0.0, 5.0)).a;
					glow = mix(glow, w * 1.05, crisp(df, 0.0)); c = mix(c, vec3(0.0), crisp(df, 0.0));
					glow = mix(glow, INK, s * crisp(d, 0.0));
				} else c = mix(c, mix(INK * 1.5, shade * 0.9, crisp(q.x + q.y, -0.25)), crisp(df, 0.0));
				line = max(line, crisp(abs(d), lw * 0.6));
				line = max(line, crisp(min(abs(q.x), abs(q.y - h.y * 0.2)), lw * 0.32) * crisp(d, 0.0));
				line = max(line, crisp(abs(q.y + h.y + 0.22), lw * 0.55) * crisp(abs(q.x), h.x + 0.28));
			}
			// A few bricks, where somebody bothered to draw them.
			vec2 b = vec2(t / 1.1, up / 0.5); b.x += floor(b.y) * 0.5; vec2 bf = abs(fract(b) - 0.5);
			if (vn(vec2(t, up) * 0.17 + seed) > 0.66 && line < 0.5 && glow.r < 0.01) c = mix(c, INK, crisp(0.44, max(bf.x, bf.y)) * 0.55 * crisp(far, 70.0));
		} else if (up > 0.0 && size.y > 8.0) {
			// Shops: an awning, a big window, a door.
			float sw = wide / max(floor(wide / 9.0), 1.0); float si = floor((t + wide * 0.5) / sw); float sx = fract((t + wide * 0.5) / sw) * sw - sw * 0.5; float r = h1(si + seed * 3.0);
			vec3 cloth = r < 0.35 ? lit : (r < 0.7 ? vec3(0.040, 0.233, 0.264) : LAMP * 0.9);
			float scal = up - 4.3 + abs(sin(sx * 2.6)) * 0.34 + wob * 0.3;
			c = shade * 0.75;
			if (scal > 0.0 && up < 5.9) { c = mix(cloth, CREAM, crisp(0.5, fract(sx / 1.6 + 0.02))); c = mix(c, c * 0.55, tone((4.9 - up) * 1.1)); line = max(line, crisp(scal, lw * 0.8)); }
			else if (up < 5.9) {
				float win = box(vec2(sx + 1.1, up - 2.3) , vec2(sw * 0.5 - 2.2, 1.7)); float dr = box(vec2(sx - sw * 0.5 + 1.7, up - 1.7), vec2(0.8, 1.7));
				vec3 warm = r < 0.55 ? LAMP * 0.82 : (r < 0.75 ? vec3(0.88, 0.25, 0.16) : vec3(0.10, 0.46, 0.44));
				vec3 l = mix(warm, warm * vec3(0.75, 0.30, 0.45), tone(clamp(0.95 - up * 0.26, 0.0, 1.0)));
				if (h1(si * 1.7 + seed * 2.3) < 0.30) {
					// Closed: the shutter's down.
					if (win < 0.0) { c = mix(shade * 0.9, fill * 0.7, crisp(0.5, fract(up / 0.42))); line = max(line, crisp(abs(fract(up / 0.42) - 0.5), 0.10)); }
					if (dr < 0.0) c = fill * 0.45;
				} else if (min(win, dr) < 0.0) { glow = l * 0.9; c = vec3(0.0); float a = vn(vec2(sx * 1.6, 3.0 + si)) * 1.6 + 0.4 + 0.5 * crisp(0.5, fract(sx * 0.7)); if (win < 0.0 && up < 0.7 + a) glow = INK * 1.3; }
				line = max(line, crisp(abs(min(win, dr)), lw * 0.7));
			}
			line = max(line, crisp(abs(up - 5.95), lw)); line = max(line, crisp(sw * 0.5 - abs(sx), lw * 0.7));
		}
		// Roof line and corners.
		line = max(line, crisp(abs(down - 1.5 + wob), lw * 0.7)); c = mix(c, lit, crisp(down, 1.4 - wob) * tone(0.62));
	} else c = mix(c, lit, tone(0.55 - down / size.y));
	if (abs(no.y) < 0.5 && !is(CUTOUT)) line = max(line, crisp(min(wide * 0.5 - abs(t), min(down, size.y - down)), small ? min(lw * 0.8, min(wide, size.y) * 0.16) : lw + wob * 0.25));
	c = mix(c, INK, min(line, 1.0)); glow *= 1.0 - min(line, 1.0);
	ALBEDO = vec3(1.0); ROUGHNESS = 1.0;
	EMISSION = c * 0.62 + glow;
	v_lit = c;
}

void light() {
	float nl = is(CUTOUT) ? abs(dot(NORMAL, LIGHT)) : dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float k = smoothstep(0.0, 0.7, nl) * ATTENUATION;
		DIFFUSE_LIGHT += v_lit * 0.42 * tone(k * 1.5);
	} else {
		float a = ATTENUATION * (0.5 + 0.5 * clamp(nl, 0.0, 1.0));
		DIFFUSE_LIGHT += v_lit * (LIGHT_COLOR / PI) * 1.4 * tone(a * 2.6);
	}
}
