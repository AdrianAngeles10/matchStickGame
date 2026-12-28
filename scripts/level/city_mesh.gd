class_name CityMesh
## Puts lots of boxes and cut-outs into one mesh for the looks of the city
## (shaders/city_paper, city_print, ...). Every corner carries which box it's from,
## so one material can draw each house its own way, in one go.

enum Kind { PLAIN, HOUSE, ROAD, PAVING, CAP, PLANKS, ROOM, BOARDS, CEILING, BRICKS, CUTOUT, MARK, CRATE, DOOR, GLOW, DECO, STONE }
## The block-out's colors, as rows in the color tables of the shaders.
const ROWS := {"6a3260": 0, "8a4a5c": 1, "7a3b45": 1, "3f4a80": 2, "3f5a5a": 3, "1f4a55": 3, "1d3350": 2, "35234d": 4, "7d3f46": 5, "8a4a3c": 5, "2f3560": 6, "2b2a55": 6, "33305c": 6, "1b1734": 6, "1b1430": 6, "50588f": 7, "3d3a66": 7, "7a4a3a": 8, "bd7446": 8, "a9825c": 8, "ffc64a": 9, "a03038": 10, "e0b582": 11}
const _FACES := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _box := PackedFloat32Array()
var _size := PackedFloat32Array()
var _info := PackedFloat32Array()
var _i := PackedInt32Array()

static func row(c: Color) -> int:
	var k := c.to_html(false)
	if ROWS.has(k):
		return ROWS[k]
	# Something in between: the one that's nearest.
	var best := 6
	var off := 9.0
	for q: String in ROWS:
		var o := Color(q)
		var d := absf(o.r - c.r) + absf(o.g - c.g) + absf(o.b - c.b)
		if d < off:
			off = d
			best = ROWS[q]
	return best

func empty() -> bool:
	return _v.is_empty()

## `at` is the real place, `p` the place in its own box.
func _corner(at: Vector3, n: Vector3, p: Vector3, own: float, s: Vector3, kind: float, face: float, rim: float, pick: float, street: float) -> void:
	_v.append(at)
	_n.append(n)
	_box.append_array([p.x, p.y, p.z, own])
	_size.append_array([s.x, s.y, s.z, kind])
	_info.append_array([face, rim, pick, street])

## While this is on, boxes and drums wait in `held` until somebody has made sure that
## no two of them have a side in the very same place (that flickers).
var hold := false
var held := []

## `cut`: how much every side is pulled in, in the order of _FACES.
func box(x: Transform3D, s: Vector3, own: float, kind: int, pick: int, street := 0.0, cut := PackedFloat32Array()) -> void:
	if hold:
		held.append([x, s, own, kind, pick, street, false])
		return
	var hi := s * 0.5
	var lo := -hi
	if cut.size() == 6:
		hi -= Vector3(cut[0], cut[2], cut[4])
		lo += Vector3(cut[1], cut[3], cut[5])
	for f in 6:
		var n: Vector3 = _FACES[f]
		var a := Vector3.UP if absf(n.y) < 0.5 else Vector3.BACK
		var b := a.cross(n)
		var first := _v.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var k := n + b * q.x + a * q.y
			var p := Vector3(hi.x if k.x > 0.0 else lo.x, hi.y if k.y > 0.0 else lo.y, hi.z if k.z > 0.0 else lo.z)
			_corner(x * p, (x.basis * n).normalized(), p, own, s, kind, f, 0.0, pick, street)
		_i.append_array([first, first + 2, first + 1, first, first + 3, first + 2])

## A drum standing on its end. Its side is one long wall, bent.
func drum(x: Transform3D, s: Vector3, own: float, kind: int, pick: int, street := 0.0, sides := 24) -> void:
	if hold:
		held.append([x, s, own, kind, pick, street, true])
		return
	var r := s.x * 0.5
	var around := TAU * r
	var flat := Vector3(around, s.y, s.x)
	for k in sides:
		var a := TAU * k / sides
		var b := TAU * (k + 1) / sides
		var first := _v.size()
		for q: Array in [[a, -1.0], [b, -1.0], [b, 1.0], [a, 1.0]]:
			var n := Vector3(sin(q[0]), 0, cos(q[0]))
			var y: float = q[1] * s.y * 0.5
			_corner(x * (n * r + Vector3(0, y, 0)), (x.basis * n).normalized(), Vector3(q[0] * r - around * 0.5, y, 0), own, flat, kind, 4, 0.0, pick, street)
		_i.append_array([first, first + 2, first + 1, first, first + 3, first + 2])
	for e: float in [1.0, -1.0]:
		var mid := _v.size()
		var up := (x.basis * Vector3(0, e, 0)).normalized()
		_corner(x * Vector3(0, e * s.y * 0.5, 0), up, Vector3(0, e * s.y * 0.5, 0), own, s, Kind.CAP, 2 if e > 0 else 3, 0.0, pick, street)
		for k in sides + 1:
			var p := Vector3(sin(TAU * k / sides) * r, e * s.y * 0.5, cos(TAU * k / sides) * r)
			_corner(x * p, up, p, own, s, Kind.CAP, 2 if e > 0 else 3, 0.0, pick, street)
		for k in sides:
			_i.append_array([mid, mid + 2 + k, mid + 1 + k] if e > 0 else [mid, mid + 1 + k, mid + 2 + k])

## A shape cut out of something thick (points, where each outline ends, triangles).
## It looks toward +Z of `x` and -Z. `sway`: 2 it hangs in the wind, 4 it stands in it.
func cutout(x: Transform3D, shape: Dictionary, thick: float, own: float, pick: int, street := 0.0, sway := 0.0) -> void:
	var flat: Array = shape.p
	var ends: Array = shape.e
	var tri: Array = shape.t
	var pts := PackedVector2Array()
	var tall := 0.1
	for i in range(0, flat.size(), 2):
		pts.append(Vector2(flat[i], flat[i + 1]))
		tall = maxf(tall, flat[i + 1])
	var s := Vector3(tall, tall, thick)
	for e: float in [1.0, -1.0]:
		var first := _v.size()
		for q in pts:
			_corner(x * Vector3(q.x, q.y, e * thick * 0.5), (x.basis * Vector3(0, 0, e)).normalized(), Vector3(q.x, q.y, 0), own, s, Kind.CUTOUT, 4 if e > 0 else 5, sway, pick, street)
		for i in range(0, tri.size(), 3):
			var a := int(tri[i])
			var b := int(tri[i + 1])
			var c := int(tri[i + 2])
			var turn := (pts[b] - pts[a]).cross(pts[c] - pts[a]) > 0.0
			_i.append_array([first + a, first + c, first + b] if turn == (e > 0) else [first + a, first + b, first + c])
	var from := 0
	for end: int in ends:
		var n := end - from
		for i in n:
			var a := pts[from + i]
			var b := pts[from + (i + 1) % n]
			var out := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
			var first := _v.size()
			for q: Array in [[a, 1.0], [b, 1.0], [b, -1.0], [a, -1.0]]:
				var c: Vector2 = q[0]
				_corner(x * Vector3(c.x, c.y, q[1] * thick * 0.5), (x.basis * out).normalized(), Vector3(c.x, c.y, 0), own, s, Kind.CUTOUT, 4, sway + 1.0, pick, street)
			_i.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
		from = end

func commit() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_CUSTOM0] = _box
	a[Mesh.ARRAY_CUSTOM1] = _size
	a[Mesh.ARRAY_CUSTOM2] = _info
	a[Mesh.ARRAY_INDEX] = _i
	var f := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (f << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (f << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (f << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
	return m
