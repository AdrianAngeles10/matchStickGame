class_name PoleRun
extends Node3D
## Sends pole arms past while you're inside, to jump over.

@export var size := Vector3(6, 10, 80)
@export var every := 3.4
@export var arm := Vector3(5.5, 0.8, 0.8)
## Where the arm passes, from this node.
@export var at := Vector3(0, 0.75, 0)

var _left := 1.2

func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.held or p.dead:
		return
	var l := to_local(p.global_position)
	if absf(l.x) > size.x * 0.5 or absf(l.z) > size.z * 0.5 or l.y < -2.0 or l.y > size.y:
		_left = maxf(_left, 1.0)
		return
	_left -= delta
	if _left <= 0.0:
		_left = every
		var s := Sweeper.new()
		s.box = arm
		get_parent().add_child(s)
		s.global_position = Vector3(global_position.x + at.x, global_position.y + at.y, p.global_position.z - 105.0)
