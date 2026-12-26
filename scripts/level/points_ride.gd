@tool
class_name PointsRide
extends AnimatableBody3D
## A little cart that drives by itself along its tracks. At a fork the signal
## decides which way it goes, and the signals are bullseyes: shoot them from the
## cart. The wrong track ends at a buffer and he has to start over.

## Stops along the tracks, seen from where the cart starts.
@export var stops: PackedVector3Array = []
## What comes after each stop: "1", "2|5 s0" (2 while signal 0 is off, 5 while it's
## on), "end" (he's there) or "buffer" (wrong way, back to the start).
@export var next: PackedStringArray = []
@export var signals: Array[NodePath] = []
@export var speed := 10.0
@export var size := Vector3(5, 0.8, 5)
@export var color := Color("a03038")

var running := false
var there := false
var _at := 0
var _to := 0
var _home := Vector3.ZERO
var _on := 0.0
var _off := 0.0
var _now := 0.0
var _wait := 0.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	Block.build(self, size, color)
	for x: float in [-1.0, 1.0]:
		CityKit.box(self, Vector3(0.25, 0.9, size.z), Vector3(x * (size.x * 0.5 - 0.12), 0.8, 0), CityKit.paint(CityKit.HOT, 0.3))
	_home = position
	# The rails stay where they are, so they hang from whatever the cart is in.
	var rails := Node3D.new()
	rails.name = "Rails"
	get_parent().add_child.call_deferred(rails)
	var steel := CityKit.paint(Color("50588f"), 0.2)
	for i in next.size():
		for w in next[i].split(" ")[0].split("|"):
			if not w.is_valid_int():
				continue
			var a := stops[i]
			var b := stops[int(w)]
			var side := (b - a).normalized().cross(Vector3.UP) * 1.5
			for s: float in [-1.0, 1.0]:
				CityKit.rod(rails, 0.13, _home + a + side * s + Vector3.DOWN * 0.75, _home + b + side * s + Vector3.DOWN * 0.75, steel)
	if not Engine.is_editor_hint():
		add_to_group("steady")
		_place(0.0)

func _place(_k: float) -> void:
	position = _home + stops[_at]

func rides(p: Player) -> bool:
	var l := to_local(p.global_position)
	return absf(l.x) < size.x * 0.5 and absf(l.z) < size.z * 0.5 and l.y > 0.0 and l.y < 7.0

func _choose() -> void:
	var w := next[_at].split(" ")
	if w[0] == "end":
		running = false
		there = true
		_now = 0.0
		Sfx.play_at("clang", global_position, 0.0, 1.0)
		return
	if w[0] == "buffer":
		running = false
		_now = 0.0
		_wait = 1.2
		Sfx.play_at("slam", global_position, 2.0, 1.1)
		FX.shake(0.5)
		CityKit.toast(self, "Wrong track. Pull the signals to switch them", 2.6)
		return
	var ways := w[0].split("|")
	_to = int(ways[0])
	if ways.size() > 1 and (get_node(signals[int(w[1].trim_prefix("s"))]) as PuzzleSwitch).active:
		_to = int(ways[1])

func back_home() -> void:
	running = false
	there = false
	_at = 0
	_now = 0.0
	position = _home + stops[0]
	reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var p := CityKit.hero(self)
	var on := p != null and rides(p) and not p.dead
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			var had := on
			var off := p.global_position - global_position if had else Vector3.ZERO
			if had:
				await Game.fade(true, 0.15)
			back_home()
			if had:
				p.reset_to(global_position + off)
				Game.fade(false, 0.2)
		return
	_off = 0.0 if on else _off + delta
	if not running:
		_on = _on + delta if on and p.is_on_floor() else 0.0
		if not there and _at == 0 and _on > 0.7:
			running = true
			_choose()
			Sfx.play_at("signal_bell", global_position, 0.0, 1.2)
		elif _off > 3.0 and (there or _at != 0):
			back_home()
		return
	if _off > 4.0:
		back_home()
		return
	_now = move_toward(_now, speed, 9.0 * delta)
	var goal := _home + stops[_to]
	position = position.move_toward(goal, _now * delta)
	if position.is_equal_approx(goal):
		_at = _to
		_choose()
