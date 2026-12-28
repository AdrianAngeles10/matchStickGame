@tool
class_name NeonSign
extends PuzzleSwitch
## Big neon letters on a roof. Turns on when only the right ones are left burning.
## Normally you can pull each of them out and back in. With `loose` set, only those
## can be pulled, and they come off for good: there's no way to get it wrong.

@export var word := "HOTEL"
## 1: burning, 0: dark, letter by letter.
@export var want := "11100"
@export var start := "11111"
## 1: this one can be pulled off, 0: bolted on. Empty: they all just go on and off.
@export var loose := ""
## A pipe that gets hot when it's done, from here to there: it shows where to go.
@export var pipe_from := Vector3.ZERO
@export var pipe_to := Vector3.ZERO
## A note that isn't needed any more once it's done.
@export var note: NodePath
@export var tall := 5.0
@export var gap := 6.0
@export var color := Color("ff6a4a")

var _letters: Array[NeonLetter] = []

func _ready() -> void:
	for i in word.length():
		var l := NeonLetter.new()
		l.name = "Letter%d" % i
		var off := loose.length() == word.length() and loose[i] == "1"
		l.setup(word[i], tall, color, start[i] == "1", off)
		l.locked = loose != "" and not off
		l.position = Vector3((i - (word.length() - 1) * 0.5) * gap, 0, 0)
		l.flipped.connect(_check)
		add_child(l)
		_letters.append(l)

func reads() -> String:
	var s := ""
	for l in _letters:
		s += "1" if l.on else "0"
	return s

func _check() -> void:
	if active or reads() != want:
		return
	for l in _letters:
		l.locked = true
	set_active(true)
	Sfx.play("ignite", 3.0, 0.9)
	Sfx.play("gust", 2.0, 0.7)
	CityKit.toast(self, "HOT! The steam is on", 2.4)
	var n := get_node_or_null(note) as Node3D
	if n:
		n.hide()
	if pipe_from != pipe_to:
		_heat()

func _heat() -> void:
	var glow := CityKit.paint(CityKit.HOT, 0.85)
	var hot := CityKit.box(self, Vector3.ONE, pipe_from, glow)
	hot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var way := pipe_to - pipe_from
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		hot.position = pipe_from + way * k * 0.5
		hot.scale = Vector3(maxf(absf(way.x) * k, 0.1), 1.06, 1.06), 0.0, 1.0, 1.1)
	tw.tween_callback(func() -> void:
		FX.sparks(to_global(pipe_to), Vector3.UP, FX.GOLD, 30, 14.0, 60.0)
		FX.shake(0.2))
