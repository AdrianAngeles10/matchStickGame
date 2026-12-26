class_name QuietRoom
extends Node3D
## A room where the music sounds like it's coming through a wall. Going in for
## the first time also makes you whole again.

@export var size := Vector3(10, 6, 16)
@export var words := ""

var _in := false
var _been := false

func _physics_process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var l := to_local(p.global_position)
	var now := absf(l.x) < size.x * 0.5 and absf(l.z) < size.z * 0.5 and l.y > -0.5 and l.y < size.y
	if now == _in:
		return
	_in = now
	Sfx.muffle(now)
	if now and not _been:
		_been = true
		p.heal(p.max_health)
		if words != "":
			get_tree().call_group("hud", "toast", words, 3.0)

func _exit_tree() -> void:
	if _in:
		Sfx.muffle(false)
