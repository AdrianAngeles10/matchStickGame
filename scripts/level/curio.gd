class_name Curio
extends NPC
## Something you can look at. He says what he thinks of it (a dialogue file).

func _ready() -> void:
	add_to_group("npc")
	prompt = "Look"

func _physics_process(_delta: float) -> void:
	pass
