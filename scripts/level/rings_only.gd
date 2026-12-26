@tool
class_name RingsOnly
extends Node3D
## In here the hook only holds in rings and handles, not in just any wall. For
## rooms with a puzzle you'd otherwise swing right over. The node is the middle
## of the floor.

@export var size := Vector3(30, 14, 30)

func _ready() -> void:
	add_to_group("rings_only")

func holds(at: Vector3) -> bool:
	var l := to_local(at)
	return absf(l.x) < size.x * 0.5 and absf(l.z) < size.z * 0.5 and l.y > -1.5 and l.y < size.y
