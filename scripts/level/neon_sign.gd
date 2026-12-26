@tool
class_name NeonSign
extends PuzzleSwitch
## Big neon letters on a roof. Pull one and it goes out, pull it again and it
## comes back. Turns on when only the right ones are left burning.

@export var word := "HOTEL"
## 1: burning, 0: dark, letter by letter.
@export var want := "11100"
@export var start := "11111"
@export var tall := 5.0
@export var gap := 6.0
@export var color := Color("ff6a4a")

var _letters: Array[NeonLetter] = []

func _ready() -> void:
	for i in word.length():
		var l := NeonLetter.new()
		l.name = "Letter%d" % i
		l.setup(word[i], tall, color, start[i] == "1")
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
