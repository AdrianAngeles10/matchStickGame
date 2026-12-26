class_name EnemyRest
extends Node3D
## Once these switches are on, the listed enemies stop coming back.

@export var inputs: Array[NodePath] = []
@export var enemies: Array[NodePath] = []

func _ready() -> void:
	PuzzleSwitch.listen(self, inputs, false, func(on: bool) -> void:
		if not on:
			return
		for p in enemies:
			var e := get_node(p) as EnemyBase
			e.respawn_time = 0.0
			e._respawn_left = 0.0)
