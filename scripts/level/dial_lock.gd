class_name DialLock
extends PuzzleSwitch
## Turns on once every dial shows the right number.

@export var dials: Array[NodePath] = []
@export var code := "425"

func _ready() -> void:
	for d in dials:
		(get_node(d) as Dial).turned.connect(_check)

func _check() -> void:
	for i in dials.size():
		if (get_node(dials[i]) as Dial).value != int(code[i]):
			return
	for d in dials:
		(get_node(d) as Dial).locked = true
	set_active(true)
	Sfx.play("shink", 0.0, 0.8)
	get_tree().call_group("hud", "toast", "Click", 1.4)
