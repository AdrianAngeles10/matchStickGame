class_name LooseMatches
extends RefCounted
## The loose matches in the pause menu. A small physics world of its own, because
## the real one stands still while the game is paused. Every match is two ends
## that stay the same distance apart, and nothing may go through anything.
## Units are the ones of the matchbox: 1 is 100 pixels, y goes up.

const LONG := 2.0
const THICK := 0.105
const HEAD := 0.17
const PULL := 42.0
const STEP := 1.0 / 240.0
## How much of its speed one keeps when it hits something.
const BOUNCE := 0.42
const GRIP := 0.5

## Walls and floor.
var left := -8.0
var right := 3.0
var ground := -4.5
var deep := 0.36
## Off when the menu closes: they fall out of the picture.
var has_ground := true

var heads: Array[Vector3] = []
var tails: Array[Vector3] = []
var _vh: Array[Vector3] = []
var _vt: Array[Vector3] = []
var rolls: Array[float] = []
var _still := 0.0
var _nudges := 0
var _left_over := 0.0
## How hard something landed since you last asked, for the sound.
var knock := 0.0

func clear() -> void:
	heads.clear()
	tails.clear()
	_vh.clear()
	_vt.clear()
	rolls.clear()
	has_ground = true
	_still = 0.0
	_nudges = 0
	knock = 0.0

func add(head: Vector3, along: Vector3, speed: Vector3, spin: Vector3) -> void:
	var way := along.normalized() * LONG
	heads.append(head)
	tails.append(head + way)
	_vh.append(speed - spin.cross(way) * 0.5)
	_vt.append(speed + spin.cross(way) * 0.5)
	rolls.append(0.0)
	_still = 0.0

## One came to rest standing up, in front of the words.
func _in_the_way() -> bool:
	for i in heads.size():
		if maxf(heads[i].y, tails[i].y) > ground + 1.05:
			return true
	return false

func resting() -> bool:
	return _still > 0.4

## Something shook the box.
func jolt(power: float) -> void:
	_still = 0.0
	for i in heads.size():
		var up := Vector3(randf_range(-0.35, 0.35), randf_range(0.5, 1.0), randf_range(-0.2, 0.2)) * power
		_vh[i] += up * randf_range(0.7, 1.0)
		_vt[i] += up * randf_range(0.9, 1.4)

## The menu closes: down and out.
func drop() -> void:
	has_ground = false
	_still = 0.0
	for i in heads.size():
		var down := Vector3(randf_range(2.0, 9.0), randf_range(-16.0, -9.0), 0.0)
		_vh[i] = down
		_vt[i] = down * randf_range(0.6, 1.3)

## A hand goes through them. `at` and `speed` are in the same units.
func poke(at: Vector2, speed: Vector2) -> void:
	if speed.length() < 0.5:
		return
	for i in heads.size():
		var a := Vector2(heads[i].x, heads[i].y)
		var b := Vector2(tails[i].x, tails[i].y)
		var k := clampf((at - a).dot(b - a) / maxf((b - a).length_squared(), 0.01), 0.0, 1.0)
		if a.lerp(b, k).distance_to(at) < 0.32:
			_still = 0.0
			var push := Vector3(speed.x, maxf(speed.y, 0.0) + absf(speed.x) * 0.35 + 1.0, 0.0).limit_length(17.0) * 0.55
			_vh[i] = _vh[i].lerp(push, 0.5 * (1.0 - k) + 0.15)
			_vt[i] = _vt[i].lerp(push, 0.5 * k + 0.15)

func update(delta: float) -> void:
	if resting() and has_ground:
		if _nudges < 8 and _in_the_way():
			_nudges += 1
			jolt(randf_range(4.0, 7.0))
		return
	_left_over = minf(_left_over + delta, STEP * 10.0)
	while _left_over >= STEP:
		_left_over -= STEP
		_step(STEP)
	var fastest := 0.0
	for i in heads.size():
		fastest = maxf(fastest, maxf(_vh[i].length_squared(), _vt[i].length_squared()))
	_still = _still + delta if fastest < 0.16 else 0.0

func _step(h: float) -> void:
	var n := heads.size()
	var was_h := heads.duplicate()
	var was_t := tails.duplicate()
	var fell_h := _vh.duplicate()
	var fell_t := _vt.duplicate()
	for i in n:
		# The head is the heavy end.
		_vh[i] += Vector3(0, -PULL, 0) * h
		_vt[i] += Vector3(0, -PULL * 0.94, 0) * h
		heads[i] += _vh[i] * h
		tails[i] += _vt[i] * h
	var hits := []
	for again in 3:
		for i in n:
			for j in range(i + 1, n):
				if again == 0 or again == 2:
					_apart(i, j)
			var way := tails[i] - heads[i]
			var off := way.length()
			if off > 0.001:
				var fix := way * ((off - LONG) / off) * 0.5
				heads[i] += fix
				tails[i] -= fix
			_keep_in(i, hits if again == 0 else null)
	for i in n:
		_vh[i] = (heads[i] - was_h[i]) / h
		_vt[i] = (tails[i] - was_t[i]) / h
		# Air.
		_vh[i] *= 0.9992
		_vt[i] *= 0.9992
	# Landing: back up, and slower sideways.
	for q: Array in hits:
		var i: int = q[0]
		var way: Vector3 = q[2]
		var before: Vector3 = fell_h[i] if q[1] else fell_t[i]
		var into := -before.dot(way)
		var now: Vector3 = _vh[i] if q[1] else _vt[i]
		var side := now - way * now.dot(way)
		now = side * (1.0 - GRIP * minf(0.12 + into * 0.05, 1.0)) + way * maxf(now.dot(way), into * BOUNCE if into > 1.6 else 0.0)
		if q[1]:
			_vh[i] = now
		else:
			_vt[i] = now
		if into > 2.0:
			knock = maxf(knock, into)

func _keep_in(i: int, hits: Variant) -> void:
	for is_head: bool in [true, false]:
		var p := heads[i] if is_head else tails[i]
		var r := HEAD if is_head else THICK
		if has_ground and p.y < ground + r:
			p.y = ground + r
			if hits != null:
				hits.append([i, is_head, Vector3.UP])
		if p.x < left + r:
			p.x = left + r
			if hits != null:
				hits.append([i, is_head, Vector3.RIGHT])
		elif p.x > right - r:
			p.x = right - r
			if hits != null:
				hits.append([i, is_head, Vector3.LEFT])
		p.z = clampf(p.z, -deep + r, deep - r)
		if is_head:
			heads[i] = p
		else:
			tails[i] = p

func _apart(i: int, j: int) -> void:
	var a := heads[i]
	var b := tails[i]
	var c := heads[j]
	var d := tails[j]
	# Too far off to touch.
	if (a + b - c - d).length_squared() > 4.0 * (LONG + 0.4) * (LONG + 0.4):
		return
	var two := Geometry3D.get_closest_points_between_segments(a, b, c, d)
	var ki := clampf(a.distance_to(two[0]) / LONG, 0.0, 1.0)
	var kj := clampf(c.distance_to(two[1]) / LONG, 0.0, 1.0)
	var room := (HEAD if ki < 0.1 else THICK) + (HEAD if kj < 0.1 else THICK)
	var way := two[1] - two[0]
	var gap := way.length()
	if gap >= room:
		return
	way = way / gap if gap > 0.001 else Vector3(0, 0, 1)
	var wi := 1.0 - ki
	var wj := 1.0 - kj
	var push := way * ((room - gap) / (wi * wi + ki * ki + wj * wj + kj * kj)) * 0.8
	heads[i] = a - push * wi
	tails[i] = b - push * ki
	heads[j] = c + push * wj
	tails[j] = d + push * kj
