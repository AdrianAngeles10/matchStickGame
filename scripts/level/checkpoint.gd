class_name Checkpoint
extends Area3D
## Walk past it and you come back here after falling in deep water.

@export var size := Vector3(8, 6, 3)
## Which way you face when you come back.
@export var face := Vector3.FORWARD

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position.y = size.y * 0.5
	add_child(cs)
	body_entered.connect(func(b: Node3D) -> void:
		if b is Player:
			get_tree().call_group("level", "reach", self))
