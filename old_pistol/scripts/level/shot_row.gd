class_name ShotRow
extends PuzzleSwitch
## Bullseyes that belong together. Turns on when all of them have been hit, or,
## with `order`, when they've been hit one after the other the way they stand in
## the list.

@export var targets: Array[NodePath] = []
@export var order := false
## Each one rings its note when it's hit (0 to 5, see bell.gd).
@export var notes: PackedInt32Array = []
@export var wrong_words := "Not in that order"
@export var done_words := ""

var _list: Array[ShotTarget] = []
var _at := 0

func _ready() -> void:
	for p in targets:
		var t := get_node(p) as ShotTarget
		_list.append(t)
		t.struck.connect(_on_struck)
		t.changed.connect(func(_on: bool) -> void: _check.call_deferred())

func _on_struck(t: ShotTarget) -> void:
	var i := _list.find(t)
	if i < notes.size():
		Sfx.play("bell", 3.0, Bell.NOTES[notes[i]], 0.0)
	if not order or active:
		return
	if i == _at:
		_at += 1
		return
	_at = 0
	Sfx.play("clang", -3.0, 0.6)
	CityKit.toast(self, wrong_words)
	_clear.call_deferred()

func _clear() -> void:
	await get_tree().create_timer(0.35, false).timeout
	for t in _list:
		t.set_active(false)
		t._show()

func _check() -> void:
	if active or not _list.all(func(t: ShotTarget) -> bool: return t.active):
		return
	for t in _list:
		t.seconds = 0.0
	set_active(true)
	Sfx.play("ignite", 2.0, 1.4)
	if done_words != "":
		CityKit.toast(self, done_words)
