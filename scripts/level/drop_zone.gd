class_name DropZone
extends Node3D
## Somewhere you're not supposed to end up. Puts you back at the checkpoint.

@export var size := Vector3(10, 10, 10)
## Stops working for good once these are on.
@export var until: Array[NodePath] = []

## Only there once these are on.
@export var after: Array[NodePath] = []

var over := false
var _asleep := false

func _ready() -> void:
	if not after.is_empty():
		_asleep = true
		PuzzleSwitch.listen(self, after, false, func(on: bool) -> void: _asleep = not on)
	if not until.is_empty():
		PuzzleSwitch.listen(self, until, false, func(on: bool) -> void: over = over or on)

func _physics_process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if over or _asleep or p == null or p.held or p.dead or p.balance.falling:
		return
	var l := to_local(p.global_position)
	if absf(l.x) < size.x * 0.5 and absf(l.y) < size.y * 0.5 and absf(l.z) < size.z * 0.5:
		get_tree().call_group("level", "respawn")
