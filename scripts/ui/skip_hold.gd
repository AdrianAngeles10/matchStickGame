class_name SkipHold
extends CanvasLayer
## Bottom right during a cutscene: hold the button until the ring is full and the
## scene is over. Shows itself at the start, then again whenever you press
## something.

signal skipped

## Seconds you have to hold it.
const HOLD := 0.75

## True while there is something to skip.
var on := false:
	set(v):
		on = v
		_held = 0.0
		_armed = false
		_seen = 3.2 if v else 0.0

var _held := 0.0
var _seen := 0.0
var _alpha := 0.0
## Holding it from before the scene started doesn't count.
var _armed := false
var _ink: Control

static func on_scene(parent: Node, when: Callable) -> SkipHold:
	var s := SkipHold.new()
	s.name = "SkipHold"
	parent.add_child(s)
	s.skipped.connect(when)
	return s

func _ready() -> void:
	# Over the dialogue, which stops the game while it's up.
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ink = Control.new()
	_ink.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink.draw.connect(_draw_it)
	add_child(_ink)

func _input(event: InputEvent) -> void:
	if on and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed():
		_seen = maxf(_seen, 2.0)

func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.01)
	var stopped := get_tree().paused and not Dialogue.active
	var down := Input.is_action_pressed("interact")
	if not down:
		_armed = true
	if on and not stopped:
		_held = _held + delta if down and _armed else maxf(_held - delta * 3.0, 0.0)
		if down:
			_seen = maxf(_seen, 0.6)
		if _held >= HOLD:
			on = false
			skipped.emit()
	_seen -= delta
	_alpha = move_toward(_alpha, 1.0 if _seen > 0.0 and not stopped else 0.0, delta * 5.0)
	_ink.visible = _alpha > 0.01
	if _ink.visible:
		_ink.modulate.a = _alpha
		_ink.queue_redraw()

func _draw_it() -> void:
	var f: Font = load(UIStyle.BRUSH)
	var e := Settings.event_of("interact", Settings.it != null and Settings.it.gamepad)
	var h := 40.0
	var w := KeyCap.width(e, h)
	var mid := Vector2(-74.0, -72.0)
	# A ring round the button that burns shut, like a fuse.
	var r := maxf(w, h) * 0.5 + 13.0
	_ink.draw_arc(mid, r, 0.0, TAU, 40, Color(UIStyle.INK, 0.8), 12.0, true)
	_ink.draw_arc(mid, r, 0.0, TAU, 40, Color("4b3a72"), 5.0, true)
	KeyCap.paint(_ink, e, mid - Vector2(w, h) * 0.5, h)
	var k := clampf(_held / HOLD, 0.0, 1.0)
	if k > 0.0:
		var end := -PI * 0.5 + TAU * k
		_ink.draw_arc(mid, r, -PI * 0.5, end, 40, Color("f5932a"), 5.0, true)
		_ink.draw_circle(mid + Vector2.from_angle(end) * r, 6.5, UIStyle.INK)
		_ink.draw_circle(mid + Vector2.from_angle(end) * r, 4.0, UIStyle.GOLD)
	var words := "Hold to skip"
	var size := 34
	var long := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := mid + Vector2(-r - 18.0 - long, 11.0)
	_ink.draw_string_outline(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, UIStyle.INK)
	_ink.draw_string(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, UIStyle.BONE)
