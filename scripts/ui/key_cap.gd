class_name KeyCap
## Draws a key, a mouse button or a controller button, in the game's own ink.
## Used by the pause menu for anything you can press.

const AQUA := Color("5fb0a4")
const RED := Color("d8483f")
const BLUE := Color("7f93d8")
const ROSE := Color("dd8a9c")
const FACE := Color("3a2150")

## Draws `e` on `c` with its left edge at `at`, `h` tall. Returns how wide it is.
static func paint(c: CanvasItem, e: InputEvent, at: Vector2, h: float, bright := true) -> float:
	if e == null:
		_text(c, "none", at, h, h * 1.6, Color(UIStyle.BONE, 0.45))
		return h * 1.6
	var ink := UIStyle.GOLD if bright else UIStyle.BONE
	if e is InputEventMouseButton and e.button_index <= 3:
		return _mouse(c, e.button_index, at, h, ink)
	if e is InputEventJoypadButton and e.button_index <= 3:
		return _face(c, e.button_index, at, h)
	if e is InputEventJoypadMotion and e.axis < JOY_AXIS_TRIGGER_LEFT:
		return _stick(c, "L" if e.axis <= JOY_AXIS_LEFT_Y else "R", at, h, ink)
	if e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK]:
		return _stick(c, Settings.name_of(e), at, h, ink)
	if e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		return _cross(c, e.button_index, at, h)
	return cap(c, Settings.name_of(e), at, h, ink)

## Just the width, without drawing.
static func width(e: InputEvent, h: float) -> float:
	if e == null:
		return h * 1.6
	if e is InputEventMouseButton and e.button_index <= 3:
		return h * 0.8
	if e is InputEventJoypadButton and (e.button_index <= 3 or e.button_index in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]) or (e is InputEventJoypadMotion and e.axis < JOY_AXIS_TRIGGER_LEFT):
		return h
	return _cap_width(Settings.name_of(e), h)

static func _cap_width(text: String, h: float) -> float:
	var f: Font = load(UIStyle.SERIF)
	return maxf(h, f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.52)).x + h * 0.56)

## A plain key with words on it.
static func cap(c: CanvasItem, text: String, at: Vector2, h: float, ink := UIStyle.GOLD) -> float:
	var w := _cap_width(text, h)
	c.draw_colored_polygon(_round(Rect2(at, Vector2(w, h)), h * 0.24), UIStyle.INK)
	c.draw_colored_polygon(_round(Rect2(at + Vector2(3, 2), Vector2(w - 6, h - 8)), h * 0.18), FACE)
	c.draw_line(at + Vector2(h * 0.3, 3.5), at + Vector2(w - h * 0.3, 3.5), Color("7a5da0"), 1.5, true)
	_text(c, text, at + Vector2(0, -2), h, w, ink)
	return w

static func _text(c: CanvasItem, text: String, at: Vector2, h: float, w: float, color: Color) -> void:
	var f: Font = load(UIStyle.SERIF)
	var size := int(h * 0.52)
	var y := at.y + (h - f.get_height(size)) * 0.5 + f.get_ascent(size)
	c.draw_string(f, Vector2(at.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, color)

static func _round(r: Rect2, k: float) -> PackedVector2Array:
	k = minf(k, minf(r.size.x, r.size.y) * 0.5 - 0.5)
	var p := PackedVector2Array()
	for q in [[r.end.x - k, r.end.y - k, 0.0], [r.position.x + k, r.end.y - k, 0.5], [r.position.x + k, r.position.y + k, 1.0], [r.end.x - k, r.position.y + k, 1.5]]:
		for i in 6:
			p.append(Vector2(q[0], q[1]) + Vector2.from_angle((q[2] + i / 10.0) * PI) * k)
	return p

static func _face(c: CanvasItem, n: int, at: Vector2, h: float) -> float:
	var mid := at + Vector2.ONE * h * 0.5
	var r := h * 0.5
	c.draw_circle(mid, r, UIStyle.INK, true, -1.0, true)
	var kind := Settings.pad_kind()
	if kind == "playstation":
		c.draw_circle(mid, r - 3.0, FACE, true, -1.0, true)
		var k := r * 0.46
		var t := maxf(h * 0.085, 2.0)
		match n:
			0:
				for s: float in [-1.0, 1.0]:
					c.draw_line(mid + Vector2(-k, -k * s) * 0.9, mid + Vector2(k, k * s) * 0.9, BLUE, t, true)
			1:
				c.draw_arc(mid, k * 1.05, 0.0, TAU, 28, RED, t, true)
			2:
				c.draw_rect(Rect2(mid - Vector2.ONE * k * 0.9, Vector2.ONE * k * 1.8), ROSE, false, t, true)
			3:
				var tri := PackedVector2Array()
				for i in 4:
					tri.append(mid + Vector2(0, k * 0.16) + Vector2.from_angle(-PI * 0.5 + i * TAU / 3.0) * k * 1.2)
				c.draw_polyline(tri, AQUA, t, true)
		return h
	var tint: Color = [AQUA, RED, BLUE, UIStyle.GOLD][n] if kind == "xbox" else UIStyle.BONE
	c.draw_circle(mid, r - 3.0, tint, true, -1.0, true)
	c.draw_arc(mid, r - 6.0, PI * 1.1, PI * 1.6, 10, Color(1, 1, 1, 0.45), 2.0, true)
	_text(c, Settings.PAD_NAMES[kind][n], at, h * 1.0, h, UIStyle.INK)
	return h

## The D-pad. Left and right light up together: it's used for "change this".
static func _cross(c: CanvasItem, n: int, at: Vector2, h: float) -> float:
	var mid := at + Vector2.ONE * h * 0.5
	var t := h * 0.36
	for q in [[0.0, UIStyle.INK], [3.0, FACE]]:
		c.draw_rect(Rect2(mid - Vector2(h * 0.5 - q[0], t * 0.5 - q[0] + 1.0), Vector2(h - q[0] * 2.0, t - q[0] * 2.0 + 2.0)), q[1])
		c.draw_rect(Rect2(mid - Vector2(t * 0.5 - q[0] + 1.0, h * 0.5 - q[0]), Vector2(t - q[0] * 2.0 + 2.0, h - q[0] * 2.0)), q[1])
	var side := n in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
	for s: float in [-1.0, 1.0]:
		var d := Vector2(s, 0) if side else Vector2(0, s)
		var tip := mid + d * h * 0.40
		c.draw_colored_polygon(PackedVector2Array([tip, tip - d * h * 0.17 + d.orthogonal() * h * 0.12, tip - d * h * 0.17 - d.orthogonal() * h * 0.12]), UIStyle.GOLD)
	return h

static func _stick(c: CanvasItem, text: String, at: Vector2, h: float, ink: Color) -> float:
	var mid := at + Vector2.ONE * h * 0.5
	c.draw_circle(mid, h * 0.5, UIStyle.INK, true, -1.0, true)
	c.draw_circle(mid, h * 0.5 - 3.0, FACE, true, -1.0, true)
	c.draw_arc(mid, h * 0.36, 0.0, TAU, 26, Color(UIStyle.BONE, 0.5), 2.0, true)
	var f: Font = load(UIStyle.SERIF)
	var size := int(h * (0.42 if text.length() < 2 else 0.36))
	c.draw_string(f, Vector2(at.x, mid.y - f.get_height(size) * 0.5 + f.get_ascent(size)), text, HORIZONTAL_ALIGNMENT_CENTER, h, size, ink)
	return h

static func _mouse(c: CanvasItem, n: int, at: Vector2, h: float, ink: Color) -> float:
	var w := h * 0.8
	var body := Rect2(at + Vector2(w * 0.06, 0), Vector2(w * 0.88, h))
	c.draw_colored_polygon(_round(body, w * 0.40), UIStyle.INK)
	c.draw_colored_polygon(_round(body.grow(-3.0), w * 0.36), Color("d9c39a"))
	var mid := body.get_center().x
	var line := at.y + h * 0.46
	# The button you press is lit.
	if n <= 2:
		var side := -1.0 if n == 1 else 1.0
		var p := PackedVector2Array([Vector2(mid, line), Vector2(mid, at.y + 4)])
		for i in 6:
			p.append(Vector2(mid + side * (w * 0.41 - w * 0.33), at.y + 3.5 + w * 0.33) + Vector2(side * sin(i / 5.0 * PI * 0.5), -cos(i / 5.0 * PI * 0.5)) * w * 0.33)
		p.append(Vector2(mid + side * w * 0.41, line))
		c.draw_colored_polygon(p, Color("c8362f"))
	c.draw_line(Vector2(at.x + 4 + w * 0.06, line), Vector2(at.x + w * 0.94 - 4, line), UIStyle.INK, 2.5, true)
	c.draw_line(Vector2(mid, at.y + 3), Vector2(mid, line), UIStyle.INK, 2.5, true)
	c.draw_line(Vector2(mid, at.y + h * 0.16), Vector2(mid, at.y + h * 0.32), Color("c8362f") if n == 3 else UIStyle.INK, h * 0.13, true)
	return w
