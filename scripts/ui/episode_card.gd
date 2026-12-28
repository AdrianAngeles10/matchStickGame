class_name EpisodeCard
extends CanvasLayer
## The title between two episodes of the city. Two torn sheets close over the
## picture, the place behind them changes its look, and Old Wick reads the title.
## Any button gets rid of it.

const INK := Color("140d22")
const BONE := Color("f7e3b4")
const NAMES := ["One", "Two", "Three", "Four", "Five", "Six"]

signal gone

var number := 1
var title := ""
var line := ""
var paper := Color("221a48")
var trim := Color("7a2a5a")
var change := Callable()

var _t := 0.0
var _changed := false
## When it starts to leave. It stays longer if nobody presses anything.
var _until := 4.4
var _root: Control
var _back: Control
var _host: Portrait
var _font: Font
var _tears: Array[PackedFloat32Array] = []
var _letters := -1

## `swap` runs while nobody can see anything.
static func play(on: Node, n: int, words: String, more: String, colors: Array, swap: Callable) -> EpisodeCard:
	var c := EpisodeCard.new()
	c.number = n
	c.title = words
	c.line = more
	c.paper = colors[0]
	c.trim = colors[1]
	c.change = swap
	on.get_tree().paused = true
	on.add_child(c)
	return c

func _ready() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = load(CityKit.FONT)
	for i in 6:
		var r := PackedFloat32Array()
		for k in 25:
			r.append(randf_range(-1.0, 1.0))
		_tears.append(r)
	_back = Control.new()
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.draw.connect(_draw_sheets)
	add_child(_back)
	_host = Portrait.new()
	_host.setup("wick", true)
	_host.visible = false
	add_child(_host)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.draw.connect(_draw_words)
	add_child(_root)
	Sfx.play("page", 4.0, 0.8)

func _exit_tree() -> void:
	# Whatever happens to it, the game goes on.
	if get_tree():
		get_tree().paused = false

func _input(event: InputEvent) -> void:
	var press := event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	if press and event.is_pressed() and not event.is_echo():
		if _t > 0.7:
			_until = minf(_until, _t)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	_t += minf(delta, 0.05)
	if _t > 0.36 and not _changed:
		_changed = true
		Sfx.play("door_bang", -8.0, 1.5)
		if change.is_valid():
			change.call()
	if _t > 0.42 and _letters < 0:
		_letters = 0
		_host.visible = true
		_host.talking = true
	if _letters >= 0:
		var n := int((_t - 1.15) * 34.0)
		if n > _letters and _letters < line.length():
			_letters = clampi(n, 0, line.length())
			if _letters % 3 == 0:
				Sfx.play("drip", -12.0, randf_range(0.6, 0.8))
		_host.talking = _letters < line.length() and _t > 1.1
	if _t > _until + 0.34:
		get_tree().paused = false
		gone.emit()
		queue_free()
		return
	if _t > _until + 0.10:
		get_tree().paused = false
	var s := _back.size
	var band := _band(s)
	var big := s.y * 0.46
	var slide := 1.0 - _ease((_t - 0.45) / 0.35) + _ease((_t - _until) / 0.3)
	_host.size = Vector2(big, big)
	_host.position = Vector2(s.x * 0.045 - slide * big * 1.4, band.y + band.x * 0.5 - big * 0.98 + (band.y - band.x) * 0.0)
	_host.position.y = band.y - big * 1.0
	_back.queue_redraw()
	_root.queue_redraw()

static func _ease(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 3.0)

## Top and bottom of the band the title stands on.
func _band(s: Vector2) -> Vector2:
	var mid := s.y * 0.52
	var h := s.y * 0.165
	return Vector2(mid - h, mid + h)

func _sheet(x0: float, x1: float, y0: float, y1: float, c: Color, top: int, low: int, rough: float) -> void:
	var pts := PackedVector2Array()
	for i in 25:
		pts.append(Vector2(lerpf(x0, x1, i / 24.0), y0 + _tears[top][i] * rough))
	for i in 25:
		pts.append(Vector2(lerpf(x1, x0, i / 24.0), y1 + _tears[low][24 - i] * rough))
	_back.draw_colored_polygon(pts, c)

func _draw_sheets() -> void:
	var s := _back.size
	var mid := s.y * 0.52
	var rough := s.y * 0.008
	var shut := _ease(_t / 0.34)
	var wide := _ease((_t - 0.40) / 0.34)
	var away := _ease((_t - _until) / 0.30)
	if _t < 0.40:
		# The top half comes from the left, the bottom half from the right.
		var x := lerpf(-s.x * 1.1, 0.0, shut)
		_sheet(x - 40, x + s.x + 40, -60, mid + s.y * 0.03, trim, 0, 1, rough)
		_sheet(x - 40, x + s.x + 40, -60, mid + s.y * 0.015, INK, 0, 1, rough)
		_sheet(-x - 40, -x + s.x + 40, mid - s.y * 0.01, s.y + 60, paper, 2, 3, rough)
		_sheet(-x - 40, -x + s.x + 40, mid + s.y * 0.012, s.y + 60, INK, 2, 3, rough)
		return
	_back.draw_rect(Rect2(Vector2.ZERO, s), Color(INK, 0.42 * (1.0 - away) + 0.58 * (1.0 - wide)))
	var bar := lerpf(s.y * 0.53, s.y * 0.085, wide) * (1.0 - away)
	if bar > 1.0:
		_sheet(-40, s.x + 40, -60, bar, INK, 0, 1, rough)
		_sheet(-40, s.x + 40, s.y - bar, s.y + 60, INK, 2, 3, rough)
	var b := _band(s)
	var x := away * s.x * 1.15
	_sheet(x - 40, x + s.x + 40, b.x, b.y, INK, 1, 2, rough)
	_sheet(x - 40, x + s.x + 40, b.x + s.y * 0.014, b.y - s.y * 0.014, trim, 3, 4, rough * 0.8)
	_sheet(x - 40, x + s.x + 40, b.x + s.y * 0.026, b.y - s.y * 0.026, paper, 4, 5, rough * 0.8)

func _draw_words() -> void:
	if _t < 0.5:
		return
	var s := _root.size
	var b := _band(s)
	var x := s.x * 0.35 + _ease((_t - _until) / 0.30) * s.x * 1.15
	var small := int(s.y * 0.046)
	var big := int(s.y * 0.150)
	var off := s.y * 0.005
	var at := Vector2(x, b.x + s.y * 0.082)
	if _t > 0.62:
		_word(at, "Episode %s" % NAMES[clampi(number - 1, 0, 5)], small, Color("e8b06c"), off)
	# The title jumps in, letter by letter.
	var fit := minf(1.0, s.x * 0.60 / _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x)
	big = int(big * fit)
	var pen := Vector2(x, b.x + s.y * 0.215)
	for i in title.length():
		var k := (_t - 0.72 - i * 0.028) / 0.22
		var w := _font.get_string_size(title[i], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
		if k > 0.0:
			var hop := (1.0 - _ease(k)) * s.y * 0.09 - sin(clampf(k, 0.0, 1.0) * PI) * s.y * 0.018
			_word(pen + Vector2(0, hop), title[i], big, BONE, off * 1.6)
		pen.x += w
	if _letters > 0:
		_word(Vector2(x, b.x + s.y * 0.278), line.left(_letters), int(small * 0.86), Color("dd8a78"), off * 0.8)

func _word(at: Vector2, t: String, px: int, c: Color, off: float) -> void:
	_root.draw_string(_font, at + Vector2(off, off), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, INK)
	_root.draw_string(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
