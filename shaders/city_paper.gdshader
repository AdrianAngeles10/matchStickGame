shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Episode 1: a city cut out of paper, lit from behind. Walls are layers of paper
// with windows cut in them, and there's somebody behind the windows.
#include "city_palette.gdshaderinc"
#include "city_box.gdshaderinc"
const float glow_height = 34.0;
varying vec3 v_shadow;
varying vec3 v_base;
varying vec3 v_light;
// The hole for a window: straight, round-topped or pointed, never quite even.
float hole(vec2 q, vec2 half_, float k) {
	vec2 d = abs(q) - half_; float b = max(d.x, d.y);
	if (k < 0.40) return b;
	float cy = q.y - (half_.y - half_.x);
	float arch = cy > 0.0 ? (k < 0.75 ? length(vec2(q.x, cy)) - half_.x : (abs(q.x) + cy * 0.75) - half_.x) : b;
	return max(arch, -q.y - half_.y);
}

void fragment() {
	int row = int(pick + 0.5) * 4;
	vec3 own = PAPER[row], high = PAPER[row + 1], street = PAPER[row + 2], edge = PAPER[row + 3];
	bool top_face = abs(no.y) > 0.5;
	float far = length(VERTEX);
	float t = p.x * no.z - p.z * no.x, wide = abs(no.x) > 0.5 ? size.z : size.x;
	float down = size.y * 0.5 - p.y;
	vec2 grain_at = top_face ? p.xz + seed : vec2(t + seed, p.y);
	float near = 1.0 - smoothstep(20.0, 60.0, far);
	float grain = near > 0.0 ? ((vn(grain_at * vec2(9.0, 7.0)) - 0.5) * 0.5 + (vn(grain_at * vec2(1.3, 38.0)) - 0.5) * 0.25) * near : 0.0;
	float blot = vn(grain_at * 0.16 + seed);
	// Down the wall the color drifts: moonlight, its own, the glow of the street.
	float low = 1.0 - smoothstep(0.0, glow_height, wp.y - street_y + (blot - 0.5) * 8.0);
	float hi = smoothstep(size.y * 0.45, 0.0, down);
	vec3 c = mix(own, high, hi * 0.42);
	c = mix(c, street, low * low * 0.85);
	vec3 glow = street * low * low * 0.42;
	bool small = size.x + size.y + size.z - max(max(size.x, size.y), size.z) - min(min(size.x, size.y), size.z) < 2.2 && !is(HOUSE) && !is(CRATE) && !is(DOOR) && !is(GLOW);

	if (is(CUTOUT)) {
		c = mix(mix(own, street, 0.30), mix(own, high, 0.35), smoothstep(0.0, size.y * 0.8, p.y)) * (0.96 + 0.16 * blot); glow = c * 0.10;
		c = mix(c, edge, crisp(0.5, rim) * 0.85);
	} else if (is(MARK)) {
		vec2 q = size.xz * 0.5 - abs(p.xz); float r = min(q.x, q.y); float stripe = crisp(0.5, fract((p.x + p.z) * 0.45));
		c = r < 0.5 ? mix(PAPER[36], PAPER[24], stripe) : PAPER[36] * 0.55; glow = c * 0.35 * crisp(r, 0.5);
	} else if (top_face && is(ROAD)) {
		// Seventy meters down: a dark sheet with little lights running over it.
		c = mix(PAPER[24], PAPER[2], 0.22 + blot * 0.2) * 0.62; vec3 r = traffic(wp.xz, TIME);
		glow = PAPER[2] * 0.20 + PAPER[37] * r.z * r.z * 0.75 + vec3(1.0, 0.80, 0.45) * r.x * 1.1 + vec3(1.0, 0.18, 0.12) * r.y;
	} else if (top_face) {
		c = mix(own, high, 0.45 + (blot - 0.5) * 0.7); c = mix(c, PAPER[0], smoothstep(0.25, 0.85, vn(wp.xz * 0.045)) * 0.75); c = mix(c, PAPER[5], smoothstep(0.55, 0.95, vn(wp.zx * 0.03 + 7.0)) * 0.4); glow = vec3(0.0);
		vec2 q = size.xz * 0.5 - abs(p.xz); float r = is(CAP) ? size.x * 0.5 - length(p.xz) : min(q.x, q.y);
		if (!small) {
			// Sheets, laid a little crooked, and the cut edge of the roof.
			vec2 s = p.xz / vec2(7.0, 5.0) + vec2(vn(p.xz * 0.21 + seed) * 0.10, vn(p.zx * 0.21 + seed) * 0.10);
			s.x += floor(s.y) * 0.37; vec2 f = fract(s); float seam = min(f.x * 7.0, f.y * 5.0);
			c *= 0.93 + 0.12 * h2(floor(s) + seed);
			c = mix(c, c * 0.62, (1.0 - smoothstep(0.05, 0.34, seam)) * 0.8);
			c = mix(c, mix(c, edge, 0.5), (1.0 - smoothstep(0.02, 0.05, seam)) * crisp(far, 60.0));
			r += (vn(p.xz * 1.1 + seed) - 0.5) * 0.12;
			c = mix(c, edge, 1.0 - smoothstep(0.16, 0.20, r));
		} else c = mix(c, edge, (1.0 - smoothstep(0.05, 0.08, r)) * 0.8 * crisp(far, 90.0));
	} else if (is(GLOW)) {
		// A lit pane: a train, a box office.
		float r = min(wide * 0.5 - abs(t), min(down, size.y - down)); vec3 lamp = mix(vec3(1.0, 0.70, 0.28), vec3(1.0, 0.45, 0.28), smoothstep(0.0, 1.0, down / size.y) * 0.6);
		c = mix(c, edge, 0.4) * crisp(r, 0.12); glow = lamp * 1.05 * crisp(0.12, r) * (1.0 - crisp(abs(t), 0.06) * 0.7) * (1.0 - crisp(abs(down - size.y * 0.4), 0.05) * 0.7);
	} else if (is(DOOR)) {
		// Three sheets: the frame, the leaf, and light coming through the cuts.
		float r = min(wide * 0.5 - abs(t), min(down, size.y - down)); float mid = abs(abs(t) - wide * 0.25);
		float a = min(r - 0.55, abs(t) - 0.22); c = mix(own, high, smoothstep(size.y, 0.0, down) * 0.3);
		c = mix(c * 1.18, c * 0.80, crisp(0.0, a)); c *= 1.0 - (1.0 - smoothstep(0.0, 0.4, a)) * crisp(0.0, a) * 0.5; c = mix(c, edge, crisp(abs(a), 0.045) * 0.7);
		vec2 q = vec2(mid, p.y - size.y * 0.14); float arch = max(q.x - wide * 0.09, abs(q.y) - size.y * 0.20 + q.x * 1.4); float low_ = max(mid - wide * 0.09, abs(p.y + size.y * 0.26) - size.y * 0.08);
		float cut = min(arch, low_); glow = vec3(1.0, 0.62, 0.24) * (1.0 - smoothstep(-0.02, 0.02, cut)) * 0.9 + vec3(1.0, 0.45, 0.2) * exp(-max(cut, 0.0) * 5.0) * 0.18; c = mix(c, edge, crisp(abs(cut - 0.05), 0.035) * 0.7);
	} else if (small) {
		// Strips and posts: one sheet with a pale cut edge.
		float r = min(wide * 0.5 - abs(t), min(down, size.y - down));
		c = mix(c, edge, (1.0 - smoothstep(0.045, 0.07, r)) * 0.6 * crisp(far, 80.0));
	} else {
		float wob = (vn(vec2(t, p.y) * 0.9 + seed) - 0.5) * 0.14;
		if (is(PLANKS)) {
			// A tank: strips of paper side by side, two bands round it.
			float k = t / 1.15; float id = floor(k); float f = abs(fract(k) - 0.5);
			c *= 0.80 + 0.36 * h2(vec2(id, seed)); c = mix(c, c * 0.45, smoothstep(0.42, 0.47, f));
			float band = min(abs(down - size.y * 0.24), abs(down - size.y * 0.76)); c = mix(c, PAPER[28] * 0.9, crisp(band, 0.26 + wob)); c = mix(c, edge, crisp(abs(band - 0.27 - wob), 0.03) * 0.7);
		} else if (is(BRICKS)) {
			vec2 b = vec2(t / 1.5, down / 0.7); b.x += floor(b.y) * 0.5; vec2 f = abs(fract(b) - 0.5); float k = h2(floor(b) + seed);
			c = mix(c, mix(c, edge, 0.16), crisp(0.66, k)); c = mix(c, c * 0.72, crisp(k, 0.22)); c = mix(c, c * 0.55, smoothstep(0.43, 0.47, max(f.x * 1.0, f.y * 0.96)) * crisp(far, 90.0));
		} else if (is(CRATE)) {
			float r = min(wide * 0.5 - abs(t), min(down, size.y - down)); float x = abs(abs(t) * size.y / wide - abs(p.y)) * 0.8;
			float slat = abs(fract(down / 0.85) - 0.5); c = mix(c * 0.72, c * 0.50, crisp(0.45, slat)); float top = crisp(min(r - 0.36, x - 0.26), 0.0); c = mix(c, mix(own, high, hi * 0.3) * 1.12, top); c = mix(c, edge, crisp(abs(min(r - 0.36, x - 0.26)), 0.03) * 0.6);
		}
		// The top layer: a border along the roof with a cut lower edge.
		float cut_ = h1(seed + 3.0);
		float tooth = cut_ < 0.35 ? abs(sin(t * 1.57)) * 0.55 : (cut_ < 0.7 ? abs(fract(t * 0.5) - 0.5) * 1.1 : crisp(0.5, fract(t * 0.4)) * 0.45);
		float big = clamp(size.y / 9.0, 0.35, 1.0);
		float border = (1.1 + tooth) * big + wob;
		float strip = wide * 0.5 - abs(t) - 0.75 * min(big, clamp(wide / 8.0, 0.2, 1.0)) + wob * 0.7;
		if (is(CRATE)) { border = -1.0; strip = 9.0; }
		float over = min(down - border, strip);        // > 0: the sheet underneath
		vec3 sheet = mix(own, high, hi * 0.42); sheet = mix(sheet, street, low * low * 0.85);
		c = mix(mix(sheet, edge, 0.10) * 1.12, c, crisp(0.0, over));
		c *= 1.0 - (1.0 - smoothstep(0.0, 0.55, over)) * crisp(0.0, over) * 0.55;
		c = mix(c, edge, (1.0 - smoothstep(0.035, 0.06, abs(over + 0.05))) * 0.55 * crisp(far, 90.0));
		if (is(HOUSE) && wide > 5.0 && size.y > 7.0) {
			vec2 cell = vec2(3.0 + h1(seed) * 1.0, 3.9 + h1(seed + 1.0) * 0.6);
			float n = floor((wide - 2.2) / cell.x);
			cell.x = (wide - 2.2) / max(n, 1.0);
			vec2 g = vec2((t + n * cell.x * 0.5) / cell.x, (down - 2.4) / cell.y);
			vec2 id = floor(g);
			if (g.x > 0.0 && g.x < n && g.y > 0.0 && down < size.y - 1.0 && fract(g.y) + floor(g.y) < floor((size.y - 3.0) / cell.y)) {
				vec2 q = (fract(g) - 0.5) * cell * vec2(1.0, -1.0) + wob * 0.55;
				vec2 h = vec2(cell.x * 0.29, cell.y * 0.33);
				float shape = h1(seed + 7.0);
				float d = hole(q, h, shape);
				float r = h2(id + seed * 17.0);
				float who = h2(id * 1.7 + seed * 5.0);
				bool on = r < awake + (h1(seed + 2.0) - 0.5) * 0.35 * crisp(awake, 0.99);
				vec3 lamp = who < 0.62 ? vec3(1.0, 0.74, 0.30) : (who < 0.86 ? vec3(1.0, 0.50, 0.32) : vec3(0.46, 0.80, 0.74));
				// Paper around a lit window glows a bit.
				if (on) glow += lamp * vec3(0.9, 0.5, 0.45) * exp(-max(d, 0.0) * 4.2) * 0.26 * crisp(0.0, d);
				c = mix(c, edge, (1.0 - smoothstep(0.06, 0.09, abs(d - 0.05))) * 0.75 * crisp(far, 110.0));
				float cut = 1.0 - smoothstep(-0.02, 0.02, d);
				if (cut > 0.0) {
					vec3 view = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD; vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; vec3 ax = normalize(cross(vec3(0.0, 1.0, 0.0), wn));
					vec2 slant = vec2(dot(view, ax), view.y) / max(-dot(view, wn), 0.25);
					vec2 back = q + slant * 1.0;
					vec2 mid = q + slant * 0.45;
					// Somebody's room.
					vec3 room;
					float bars = min(abs(q.x + wob * 0.3), abs(q.y - h.y * 0.25));
					if (on) {
						float warm = length((back - vec2(0.0, h.y * 0.35)) / h) * 0.62;
						room = mix(lamp * 1.25, mix(lamp, vec3(0.70, 0.20, 0.30), 0.62), smoothstep(0.15, 1.25, warm));
						room = mix(room, room * vec3(0.80, 0.55, 0.62), crisp(back.y, -h.y * 0.62));
						vec2 a = vec2(mid.x / (h.x * 2.0) + 0.5, 0.5 - mid.y / (h.y * 2.0));
						float someone = floor(h2(id * 3.1 + seed) * 22.0);
						a.x += sin(TIME * (0.7 + who) + r * 40.0) * 0.018 * crisp(0.5, fract(someone * 0.5));
						if (someone < 16.0 && a.x > 0.01 && a.x < 0.99 && a.y > 0.01 && a.y < 0.99) {
							vec2 at = (vec2(mod(someone, 4.0), floor(someone / 4.0)) + a) / 4.0;
							room = mix(room, vec3(0.20, 0.07, 0.20), textureLod(people, at, clamp(log2(far * 0.05), 0.0, 5.0)).a);
						}
					} else {
						room = mix(vec3(0.045, 0.045, 0.13), vec3(0.11, 0.12, 0.29), smoothstep(-h.y, h.y, back.y + back.x));
						bars = min(bars, abs(q.y + h.y * 0.35));
					}
					// The sheet in front throws its shadow in.
					float inner = hole(q + vec2(0.14, -0.16), h, shape);
					room *= mix(0.42, 1.0, smoothstep(0.0, 0.16, -inner));
					float bar = 1.0 - smoothstep(0.055, 0.075, bars);
					vec3 e = mix(room, c * 0.55 + (on ? lamp * 0.10 : vec3(0.0)), bar);
					glow = mix(glow, e, cut);
					c = mix(c, vec3(0.0), cut);
				}
			}
		}
	}
	c *= 1.0 + grain * 0.34;
	v_shadow = c * vec3(0.27, 0.27, 0.46);
	v_base = c * vec3(0.60, 0.60, 0.80);
	v_light = c * vec3(0.92, 0.86, 0.96);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	EMISSION = v_shadow + glow;
}

void light() {
	float nl = is(CUTOUT) ? abs(dot(NORMAL, LIGHT)) : dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float lit = smoothstep(0.02, 0.10, nl) * smoothstep(0.35, 0.55, ATTENUATION);
		float hot = smoothstep(0.62, 0.66, nl) * lit;
		DIFFUSE_LIGHT += (v_base - v_shadow) * lit + (v_light - v_base) * hot;
	} else {
		float a = ATTENUATION * (0.75 + 0.5 * clamp(nl, 0.0, 1.0));
		float ring = smoothstep(0.03, 0.05, a) * 0.35 + smoothstep(0.14, 0.17, a) * 0.35 + smoothstep(0.42, 0.46, a) * 0.3;
		DIFFUSE_LIGHT += v_light * (LIGHT_COLOR / PI) * ring * smoothstep(0.0, 0.12, nl) * 0.75;
	}
}
