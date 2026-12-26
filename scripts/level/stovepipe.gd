@tool
class_name Stovepipe
extends StaticBody3D
## A warm chimney poking out of the roof. Stand by it and your flame comes back.

@export var tall := 1.15

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("no_climb")
	Block.build(self, Vector3(1.3, tall, 1.3), Color("50588f"), true, Vector3(0, tall * 0.5, 0))
	Block.dress(self, preload("res://models/train/stovepipe.glb"), Vector3.ZERO, 0.0, Vector3(1, tall / 1.15, 1))
	if Engine.is_editor_hint():
		return
	var f := FX.fire(12, 0.2, 0.7, 3.2, 0.25)
	f.position.y = tall + 0.1
	add_child(f)
	var l := OmniLight3D.new()
	l.light_color = Color("ffb060")
	l.light_energy = 3.0
	l.omni_range = 9.0
	l.position.y = tall + 0.9
	add_child(l)

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and p.flame == 0 and not p.held and p.global_position.distance_to(global_position) < 2.3:
		p.set_flame(1)
