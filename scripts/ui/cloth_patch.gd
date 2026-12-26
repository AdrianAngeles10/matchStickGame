@tool
class_name ClothPatch
extends Control
## A plain torn shape for words to sit on, drawn in code so it stays sharp at any
## size. Every seed gives a different one. It shifts hue toward the bottom, and
## the edge re-draws itself a few times a second, like hand-drawn animation.

const INK := Color("140d22")
const PLUM := Color("35234d")
## What the bottom edge drifts toward, and the lit top edge.
const COLD := Color("1c1f45")
const WARM := Color("6d1a3a")
const LIGHT := Color("9a7cc0")

@export var shape_seed := 1: set = _set_seed
@export var fill := PLUM
@export var roughness := 5.0
## Drifts to a warm red at the bottom instead of blue.
@export var hot := false
## 0 = perfectly still.
@export var boil := 0.9

var _frame := 0
var _clock := 0.0

func _set_seed(v: int) -> void:
	shape_seed = v
	queue_redraw()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_clock = randf() * 0.25
	resized.connect(queue_redraw)

func _process(delta: float) -> void:
	if boil <= 0.0 or not is_visible_in_tree() or Engine.is_editor_hint():
		return
	_clock += delta
	if _clock > 0.24:
		_clock = 0.0
		_frame = (_frame + 1) % 3
		queue_redraw()

func _edge(rough: float) -> PackedVector2Array:
	var r := RandomNumberGenerator.new()
	r.seed = shape_seed * 7919
	var wiggle := RandomNumberGenerator.new()
	wiggle.seed = _frame + 1
	var c := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	var pts := PackedVector2Array()
	for s in 4:
		var a: Vector2 = c[s]
		var b: Vector2 = c[(s + 1) % 4]
		var n := maxi(2, int(a.distance_to(b) / 17.0))
		var out := (b - a).normalized().orthogonal()
		for i in n:
			var t := (i + (r.randf_range(-0.25, 0.25) if i > 0 else 0.0)) / n
			var tear := r.randf_range(-1.0, 1.0) * rough * (1.0 if r.randf() < 0.8 else 1.7)
			pts.append(a.lerp(b, t) + out * tear + Vector2(wiggle.randf_range(-boil, boil), wiggle.randf_range(-boil, boil)))
	return pts

func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var pts := _edge(roughness)
	# A very rough small scrap can fold over itself; calm it down if so.
	if Geometry2D.triangulate_polygon(pts).is_empty():
		pts = _edge(roughness * 0.3)
	draw_colored_polygon(pts, INK)
	var inner := PackedVector2Array()
	var tints := PackedColorArray()
	var mid := size * 0.5
	var low := fill.lerp(WARM if hot else COLD, 0.55 if hot else 0.42)
	for p in pts:
		var q := mid + (p - mid) * Vector2(1.0 - 12.0 / size.x, 1.0 - 12.0 / size.y)
		inner.append(q)
		tints.append(fill.lerp(low, clampf(q.y / size.y, 0.0, 1.0)))
	draw_polygon(inner, tints)
	# Light catching the top edge.
	var rim := PackedVector2Array()
	for p in inner:
		if p.y > 6.0 + roughness * 2.0 or (not rim.is_empty() and p.x < rim[-1].x):
			break
		rim.append(p + Vector2(0, 1.5))
	if rim.size() > 2:
		draw_polyline(rim, fill.lerp(LIGHT, 0.4), 2.5, true)
