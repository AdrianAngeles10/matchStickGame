class_name MenuList
extends Control
## A column of things to pick or change: buttons, sliders, choices, switches and
## key bindings. It draws itself. Whoever owns it passes on the arrows and the
## accept button; the mouse it handles itself.

signal chosen(id: String)
signal moved(id: String)
## The mouse was used here.
signal touched


## Each row: {id, text, kind, note, options}.
## kind: "button", "slider", "choice", "switch", "bind", "reset".
var rows: Array[Dictionary] = []: set = _set_rows
var at := 0
## 0 is the key, 1 is the controller, for "bind" rows.
var column := 0
var row_height := 52.0
var font_size := 34
## Off: still there, but nothing is picked out.
var active := true: set = _set_active
## Where sliders and choices start, from the left.
var split := 0.52
## Only these rows are drawn, for a list longer than its place.
var from := 0
var to := 999

var _drag := -1
var _frame := 0
var _clock := 0.0
var _slide := 0.0

func _set_rows(v: Array[Dictionary]) -> void:
	rows = v
	at = clampi(at, 0, maxi(rows.size() - 1, 0))
	_slide = at
	queue_redraw()

func _set_active(v: bool) -> void:
	active = v
	queue_redraw()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	if Settings.it:
		Settings.it.changed.connect(func(_w: String) -> void: queue_redraw())
		Settings.it.buttons_changed.connect(queue_redraw)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	delta /= maxf(Engine.time_scale, 0.01)
	_clock += delta
	var goal := float(at)
	if absf(_slide - goal) > 0.01:
		_slide = lerpf(_slide, goal, 1.0 - exp(-26.0 * delta))
		queue_redraw()
	elif _clock > 0.2:
		_clock = 0.0
		_frame = (_frame + 1) % 3
		queue_redraw()

func row() -> Dictionary:
	return rows[at] if at < rows.size() else {}

func select(i: int, quiet := false) -> void:
	i = wrapi(i, 0, rows.size())
	if i == at:
		return
	at = i
	if not quiet:
		Sfx.play("page", -12.0, 1.35)
	moved.emit(rows[at].id)
	queue_redraw()

## An arrow. Up and down pick a row, left and right change what's on it.
func nudge(way: Vector2i) -> void:
	if way.y != 0:
		select(at + way.y)
	elif way.x != 0:
		_change(way.x)

func _change(by: int) -> void:
	var r := row()
	match r.get("kind", ""):
		"slider":
			var step: int = r.get("step", 5)
			_put(r, clampi(snappedi(Settings.value(r.id), step) + by * step, r.get("low", 0), r.get("high", 100)))
		"choice":
			var n: int = r.options.size()
			var v := Settings.value(r.id)
			# "Custom" is only ever a result, never a pick.
			var top: int = n - (2 if r.get("custom", false) else 1)
			_put(r, clampi(mini(v, top) + (by if v <= top else 0), 0, top))
		"switch":
			_put(r, 1 - Settings.value(r.id))
		"bind":
			var c := clampi(column + by, 0, 1)
			if c != column:
				column = c
				Sfx.play("page", -14.0, 1.5)
				queue_redraw()

func _put(r: Dictionary, v: int) -> void:
	if v == Settings.value(r.id):
		return
	Settings.put(r.id, v)
	match r.id:
		"effects", "master":
			Sfx.play("needle_hit", 0.0, 1.0, 0.0)
		"rumble":
			# Paused, so it has to be asked for directly.
			Input.start_joy_vibration(Settings.it.pad_id, 0.5 * v / 100.0, 0.9 * v / 100.0, 0.22)
			Sfx.play("page", -16.0, 1.7)
		_:
			Sfx.play("page", -14.0, 1.7)
	queue_redraw()

func accept() -> void:
	var r := row()
	match r.get("kind", "button"):
		"button", "reset":
			Sfx.play("ignite", -6.0, 1.3)
			chosen.emit(r.id)
		"bind":
			if not (column == 1 and r.id in Settings.STICK_ACTIONS):
				Sfx.play("ignite", -8.0, 1.5)
				chosen.emit(r.id)
		"switch":
			_change(1)
		"choice":
			var n: int = r.options.size() - (1 if r.get("custom", false) else 0)
			_put(r, (Settings.value(r.id) + 1) % n)

# --- Mouse -------------------------------------------------------------------

func _slot() -> Rect2:
	return Rect2(size.x * split, 0, size.x * (1.0 - split) - 26.0, row_height)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _drag >= 0:
			_pull(event.position.x)
		elif event.relative.length() > 0.0:
			var i := int(event.position.y / row_height)
			if i >= 0 and i < rows.size():
				touched.emit()
				select(i)
				if rows[i].get("kind", "") == "bind" and event.position.x > size.x * split:
					column = 1 if event.position.x > size.x * (split + (1.0 - split) * 0.5) else 0
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			_drag = -1
			return
		accept_event()
		touched.emit()
		var i := int(event.position.y / row_height)
		if i < 0 or i >= rows.size():
			return
		select(i)
		var r := rows[i]
		var slot := _slot()
		match r.get("kind", ""):
			"slider":
				if event.position.x > slot.position.x - 24.0:
					_drag = i
					_pull(event.position.x)
			"choice":
				if event.position.x > slot.position.x:
					_change(-1 if event.position.x < slot.get_center().x else 1)
			_:
				accept()

func _pull(x: float) -> void:
	var r := rows[_drag]
	var line := _line(r)
	var k := clampf((x - line.x) / (line.y - line.x), 0.0, 1.0)
	_put(r, snappedi(roundi(lerpf(r.get("low", 0), r.get("high", 100), k)), r.get("step", 5)))

## Left and right end of a slider's line.
func _line(_r: Dictionary) -> Vector2:
	var s := _slot()
	return Vector2(s.position.x + 6.0, s.end.x - 92.0)

# --- Drawing -----------------------------------------------------------------

func _draw() -> void:
	var brush: Font = load(UIStyle.BRUSH)
	if active and rows.size() > 0:
		_swipe(Rect2(2, _slide * row_height + 3.0, size.x - 4, row_height - 6.0))
	for i in range(maxi(from, 0), mini(to + 1, rows.size())):
		var r := rows[i]
		var y := i * row_height
		var on := active and i == at
		var kind: String = r.get("kind", "button")
		var tint := UIStyle.GOLD if on else UIStyle.BONE
		if not active:
			tint = Color(UIStyle.BONE, 0.95 if i == at and r.get("kind", "button") == "button" else 0.6)
		var base := y + (row_height - brush.get_height(font_size)) * 0.5 + brush.get_ascent(font_size)
		var text_at := Vector2(26.0 + (10.0 if on else 0.0), base)
		if r.get("center", false):
			draw_string(brush, Vector2(0, base), r.text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, tint)
		else:
			draw_string(brush, text_at, r.text, HORIZONTAL_ALIGNMENT_LEFT, size.x * (split if kind != "button" else 1.0) - 30.0, font_size, tint)
		if kind in ["button", "reset"]:
			if not active and i == at:
				# Where you came from.
				draw_line(Vector2(26, base + 9), Vector2(26 + brush.get_string_size(r.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, base + 7), UIStyle.GOLD, 3.0, true)
			continue
		var slot := _slot()
		slot.position.y = y
		var mid := y + row_height * 0.5
		match kind:
			"slider":
				_draw_slider(r, mid, on, tint, brush, base)
			"choice", "switch":
				var v := Settings.value(r.id)
				var words: String = r.options[clampi(v, 0, r.options.size() - 1)] if kind == "choice" else ("On" if v else "Off")
				draw_string(brush, Vector2(slot.position.x, base), words, HORIZONTAL_ALIGNMENT_CENTER, slot.size.x, font_size, tint)
				if on:
					var top: int = r.options.size() - (2 if r.get("custom", false) else 1) if kind == "choice" else 1
					for s: float in [-1.0, 1.0]:
						var free := kind == "switch" or (v > 0 if s < 0.0 else v < top)
						var tip := Vector2(slot.get_center().x + s * (slot.size.x * 0.5 - 10.0), mid)
						var arrow := PackedVector2Array([tip, tip + Vector2(-s * 15.0, -11.0), tip + Vector2(-s * 15.0, 11.0)])
						draw_colored_polygon(arrow, Color(UIStyle.GOLD, 1.0 if free else 0.25))
			"bind":
				var half := (size.x * (1.0 - split)) * 0.5
				for c in 2:
					var pad := c == 1
					var e := Settings.event_of(r.id, pad)
					var h := row_height - 10.0
					var w := KeyCap.width(e, h)
					var x := size.x * split + half * (c + 0.5) - w * 0.5
					if on and column == c:
						draw_rect(Rect2(size.x * split + half * c + 6.0, y + 2.0, half - 12.0, row_height - 4.0), Color(UIStyle.INK, 0.5))
						draw_rect(Rect2(size.x * split + half * c + 6.0, y + 2.0, half - 12.0, row_height - 4.0), UIStyle.GOLD, false, 2.5, true)
					KeyCap.paint(self, e, Vector2(x, y + 5.0), h, on)

## A line with a flame on it: lit up to where it's set.
func _draw_slider(r: Dictionary, mid: float, on: bool, tint: Color, brush: Font, base: float) -> void:
	var line := _line(r)
	var low: int = r.get("low", 0)
	var high: int = r.get("high", 100)
	var v := Settings.value(r.id)
	var k := clampf(float(v - low) / (high - low), 0.0, 1.0)
	var x := lerpf(line.x, line.y, k)
	draw_line(Vector2(line.x - 4, mid), Vector2(line.y + 4, mid), UIStyle.INK, 14.0, true)
	draw_line(Vector2(line.x, mid), Vector2(line.y, mid), Color("4b3a72"), 7.0, true)
	if k > 0.0:
		draw_line(Vector2(line.x, mid), Vector2(x, mid), Color("c8362f") if on else Color("8a3346"), 7.0, true)
		draw_line(Vector2(line.x, mid - 1.5), Vector2(x, mid - 1.5), Color("f0703c") if on else Color("b0584a"), 2.5, true)
	# Where it was to begin with.
	if Settings.DEFAULTS.has(r.id):
		var d := lerpf(line.x, line.y, clampf(float(Settings.DEFAULTS[r.id] - low) / (high - low), 0.0, 1.0))
		draw_line(Vector2(d, mid - 11), Vector2(d, mid + 11), Color(UIStyle.BONE, 0.5), 2.5, true)
	_flame(Vector2(x, mid + 8.0), 1.0 if on else 0.8, on)
	var unit: String = r.get("unit", "")
	draw_string(brush, Vector2(line.y + 14.0, base), "%d%s" % [v, unit], HORIZONTAL_ALIGNMENT_RIGHT, 76.0, font_size - 4, tint)

func _flame(foot: Vector2, big: float, on: bool) -> void:
	var sway := [-1.5, 1.0, 0.0][_frame] as float if on else 0.0
	for q in [[1.32, UIStyle.INK, 3.0], [1.0, Color("f5932a") if on else Color("a86a4a"), 0.0], [0.55, UIStyle.GOLD if on else Color("d9c39a"), -1.0]]:
		var s: float = q[0] * big
		var p := PackedVector2Array()
		for i in 15:
			var a := i / 14.0
			var w := sin(a * PI) * (1.0 - a * 0.35) * 10.0
			p.append(foot + Vector2(w * s + sway * a, (-27.0 * a) * s + q[2]))
		for i in range(13, 0, -1):
			var a := i / 14.0
			var w := sin(a * PI) * (1.0 - a * 0.35) * 10.0
			p.append(foot + Vector2(-w * s + sway * a, (-27.0 * a) * s + q[2]))
		draw_colored_polygon(p, q[1])

## The picked row: one stroke of a wide brush, re-drawn a few times a second.
func _swipe(r: Rect2) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = 77 + _frame
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	var n := maxi(8, int(r.size.x / 46.0))
	for i in n + 1:
		var x := r.position.x + r.size.x * i / n
		top.append(Vector2(x, r.position.y + g.randf_range(-1.5, 2.5)))
		low.append(Vector2(x, r.end.y + g.randf_range(-2.5, 1.5)))
	top[0].x += 5.0
	low[n].x -= 7.0
	low.reverse()
	top.append(Vector2(r.end.x + 3.0, r.get_center().y + g.randf_range(-3, 3)))
	low.append(Vector2(r.position.x - 3.0, r.get_center().y + g.randf_range(-3, 3)))
	draw_colored_polygon(top + low, Color("7d1a3c"))
	draw_line(r.position + Vector2(14, 5), Vector2(r.end.x - 20, r.position.y + 5), Color("a8324a"), 2.0, true)
