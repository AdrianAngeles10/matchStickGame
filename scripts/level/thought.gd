class_name Thought
extends Node3D
## Something he says to himself once a switch goes on (a cleared fight, say).

@export var inputs: Array[NodePath] = []
@export_file("*.txt") var dialogue := ""
## How long he takes to think of it.
@export var wait := 1.1

var _left := -1.0

func _ready() -> void:
	PuzzleSwitch.listen(self, inputs, false, func(on: bool) -> void:
		if on and _left < 0.0 and dialogue != "":
			_left = wait)

func _physics_process(delta: float) -> void:
	if _left < 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	if _left > 0.0 or p == null or p.dead or p.held or not p.is_on_floor() or Dialogue.active:
		return
	set_physics_process(false)
	p.velocity = Vector3.ZERO
	Dialogue.start(dialogue)
