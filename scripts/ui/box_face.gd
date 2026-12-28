class_name BoxFace
extends Control
## The printed front of the matchbox, or a small card in the same print. Drawn in
## code, so it's sharp at any size. The edge moves a little, like everything he's
## drawn with.

@export var shape_seed := 1
@export var fill := Color("2b1a42")
@export var low := Color("1b1b40")
## Plain: only the card and one line. Otherwise two lines with notched corners.
@export var plain := false

var _frame := 0
var _clock := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta / maxf(Engine.time_scale, 0.01)
	if _clock > 0.24:
		_clock = 0.0
		_frame = (_frame + 1) % 3
		queue_redraw()

## A box with bitten-off corners.
static func notched(r: Rect2, bite: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in [[r.position, 0.0], [Vector2(r.end.x, r.position.y), PI * 0.5], [r.end, PI], [Vector2(r.position.x, r.end.y), PI * 1.5]]:
		for i in 7:
			var a: float = q[1] + PI * 0.5 - PI * 0.5 * i / 6.0
			p.append(q[0] + Vector2(cos(a), sin(a)) * bite)
	p.append(p[0])
	return p

func _line(p: PackedVector2Array, color: Color, wide: float, g: RandomNumberGenerator) -> void:
	var out := PackedVector2Array()
	for i in p.size() - 1:
		var steps := maxi(1, int(p[i].distance_to(p[i + 1]) / 60.0))
		for k in steps:
			out.append(p[i].lerp(p[i + 1], float(k) / steps) + Vector2(g.randf_range(-1.1, 1.1), g.randf_range(-1.1, 1.1)))
	out.append(out[0])
	draw_polyline(out, color, wide, true)

func _draw() -> void:
	var g := RandomNumberGenerator.new()
	g.seed = shape_seed * 31 + _frame
	var r := Rect2(Vector2.ZERO, size)
	if plain:
		draw_rect(r.grow(6.0), UIStyle.INK)
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y)]), PackedColorArray([fill, fill, low, low]))
	# The lit edge of the cardboard.
	draw_line(Vector2(0, 2), Vector2(size.x, 2), fill.lerp(Color("9a7cc0"), 0.45), 4.0)
	if plain:
		_line(notched(r.grow(-13.0), 15.0), Color("d18a34"), 3.5, g)
		return
	_line(notched(r.grow(-15.0), 30.0), Color("d18a34"), 6.0, g)
	_line(notched(r.grow(-26.0), 30.0), Color("7d1a3c"), 3.0, g)
