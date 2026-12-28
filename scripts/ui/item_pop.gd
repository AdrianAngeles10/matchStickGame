class_name ItemPop
extends Control
## He's got something: its picture drops in at the top of the screen, sits there a
## moment and is gone. No name, no box.
##     get_tree().call_group("hud", "got", ItemPop.GOLD_MATCH, "3/15")

const GRAPPLE := "res://ui/item_grapple.png"
const GOLD_MATCH := "res://ui/match_gold.svg"
const FRESH_MATCH := "res://ui/match_fresh.svg"

## From the top edge to the middle of the picture, and how tall it is.
const DOWN := 118.0
const TALL := 156.0

var _picture: Texture2D
var _count := ""
var _stays := 1.7
var _t := 0.0
var _font: Font

static func show_on(parent: Node, picture: String, count := "", seconds := 1.7) -> ItemPop:
	var p := ItemPop.new()
	p._picture = load(picture)
	p._count = count
	p._stays = seconds
	p._font = load(UIStyle.BRUSH)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	return p

func _process(delta: float) -> void:
	_t += delta
	if _t > _stays + 0.3:
		queue_free()
	queue_redraw()

func _draw() -> void:
	# In: falls, squashes, settles. Out: up and away.
	var into := clampf(_t / 0.16, 0.0, 1.0)
	var out := clampf((_t - _stays) / 0.24, 0.0, 1.0)
	var y := lerpf(-90.0, DOWN, into * into) - 210.0 * out * out
	var hit := maxf(_t - 0.16, 0.0)
	var spring := exp(-hit * 9.0) * cos(hit * 30.0) * 0.26 * into
	var size := _picture.get_size()
	var tall := TALL if size.y > size.x else TALL * 1.28
	size *= tall / size.y
	var turn := sin(_t * 2.3) * 0.045 + exp(-hit * 6.0) * sin(hit * 24.0) * 0.12
	# A few short strokes jump out from behind it when it lands.
	var burst := clampf(hit / 0.30, 0.0, 1.0)
	if into >= 1.0 and burst < 1.0:
		var ease_out := 1.0 - pow(1.0 - burst, 3.0)
		for i in 9:
			var way := Vector2.from_angle(TAU * i / 9.0 + 0.35)
			var from := way * Vector2(1.0 + 0.35 * float(size.x > size.y), 1.0) * lerpf(tall * 0.38, tall * 0.64, ease_out)
			var to := from + way * lerpf(40.0, 4.0, burst)
			draw_line(Vector2(0, y) + from, Vector2(0, y) + to, UIStyle.INK, 13.0, true)
			draw_line(Vector2(0, y) + from, Vector2(0, y) + to, UIStyle.GOLD, 6.5, true)
	draw_set_transform(Vector2(0, y), turn, Vector2(1.0 + spring, 1.0 - spring))
	draw_texture_rect(_picture, Rect2(-size * 0.5, size), false)
	draw_set_transform(Vector2.ZERO)
	if _count != "":
		var a := clampf((_t - 0.25) / 0.15, 0.0, 1.0) * (1.0 - out)
		var wide := _font.get_string_size(_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		var at := Vector2(-wide * 0.5, y + tall * 0.5 + 34.0)
		draw_string_outline(_font, at, _count, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 9, Color(UIStyle.INK, a))
		draw_string(_font, at, _count, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(UIStyle.BONE, a))
