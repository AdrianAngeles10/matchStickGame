// What every look of the city has in common: one big mesh out of many boxes, and
// each corner knows which box it's from (see scripts/level/city_mesh.gd).
uniform float awake : hint_range(0.0, 1.0) = 0.5;
uniform sampler2D people : filter_linear_mipmap, repeat_disable;
// The middle of the square. The streets run every 46 m from here.
uniform vec2 hub = vec2(0.0);
varying vec3 p;
varying vec3 wp;
varying float rim;
varying flat vec3 size;
varying flat vec3 no;
varying flat float seed;
varying flat float kind;
varying flat float pick;
varying flat float street_y;
// Kinds of box.
const float PLAIN = 0.0; const float HOUSE = 1.0; const float ROAD = 2.0; const float PAVING = 3.0; const float CAP = 4.0; const float PLANKS = 5.0;
const float ROOM = 6.0; const float BOARDS = 7.0; const float CEILING = 8.0; const float BRICKS = 9.0; const float CUTOUT = 10.0; const float MARK = 11.0; const float CRATE = 12.0; const float DOOR = 13.0; const float GLOW = 14.0; const float DECO = 15.0; const float STONE = 16.0;
bool is(float k) { return abs(kind - k) < 0.5; }

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 n) { return fract(sin(dot(n, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 q) {
	vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float box(vec2 q, vec2 h) { vec2 d = abs(q) - h; return max(d.x, d.y); }
// Cars far below: x how bright a headlight is here, y a tail light, z a street lamp's pool.
vec3 traffic(vec2 at, float t) {
	vec2 g = (at - hub) / 46.0; vec2 cell = floor(g + 0.5); vec2 q = (g - cell) * 46.0;
	vec3 r = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		float across = k == 0 ? q.x : q.y; float along = k == 0 ? at.y : at.x; float line = k == 0 ? cell.x : cell.y + 50.0;
		if (abs(across) > 8.0) continue;
		float s = sign(across); float v = 9.0 + 7.0 * h1(line * 1.7 + s);
		float u = along * s + t * v + h1(line + s * 3.0) * 60.0; float id = floor(u / 19.0); float f = (fract(u / 19.0) - 0.5) * 19.0;
		if (h2(vec2(id, line * 2.0 + s)) < 0.42) {
			float d = abs(abs(across) - 3.4 - 0.0);
			float two = abs(d - 0.8);
			r.x = max(r.x, (1.0 - smoothstep(0.30, 0.45, length(vec2(two, f + 2.4)))) + (1.0 - smoothstep(0.0, 1.0, d * 0.35 + max(-(f + 2.4), 0.0) * 0.12 + step(-2.4, f))) * 0.35);
			r.y = max(r.y, 1.0 - smoothstep(0.28, 0.42, length(vec2(two, f - 2.4))));
		}
		vec2 l = vec2(abs(across) - 7.0, (fract(along / 23.0) - 0.5) * 23.0);
		r.z = max(r.z, 1.0 - smoothstep(0.0, 6.5, length(l)));
	}
	return r;
}
const vec3 NORMALS[6] = {vec3(1, 0, 0), vec3(-1, 0, 0), vec3(0, 1, 0), vec3(0, -1, 0), vec3(0, 0, 1), vec3(0, 0, -1)};
void vertex() {
	p = CUSTOM0.xyz; seed = CUSTOM0.w; size = CUSTOM1.xyz; kind = CUSTOM1.w; no = NORMALS[int(CUSTOM2.x + 0.5)]; rim = mod(CUSTOM2.y, 2.0); pick = CUSTOM2.z; street_y = CUSTOM2.w;
	// Paper in the wind: 2 hangs from the top, 4 stands on its foot.
	float way = CUSTOM2.y - rim;
	if (way > 1.0) { float k = way < 3.0 ? size.y - p.y : p.y; VERTEX += vec3(sin(TIME * 1.7 + seed * 5.0 + VERTEX.y * 0.6), 0.0, cos(TIME * 1.3 + seed * 3.0 + VERTEX.y * 0.5)) * k * (way < 3.0 ? 0.075 : 0.022); }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// step(), but the edge is as soft as one pixel. Thin lines far away don't crawl.
float crisp(float e, float x) { float w = max(fwidth(x - e), 0.00001); return clamp((x - e) / w + 0.5, 0.0, 1.0); }
