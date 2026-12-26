class_name EnemyGate
extends PuzzleSwitch
## Turns on when every enemy in the list has been beaten.

@export var enemies: Array[NodePath] = []

var _list: Array[EnemyBase] = []

func _ready() -> void:
	for p in enemies:
		var e := get_node(p) as EnemyBase
		e.respawn_time = 0.0
		_list.append(e)

func _physics_process(_delta: float) -> void:
	if active or _list.is_empty():
		return
	if _list.all(func(e: EnemyBase) -> bool: return e.dead):
		set_active(true)
		get_tree().call_group("hud", "toast", "Clear")
		Sfx.play("ignite", 2.0, 1.4)
