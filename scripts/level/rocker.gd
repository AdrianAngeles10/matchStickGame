class_name Rocker
extends PuzzleSwitch
## Flips itself on and off while you're near, and the train leans with it.

@export var size := Vector3(20, 14, 70)
@export var every := 2.4

var _left := 0.0
var _in := false

func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var l := to_local(p.global_position)
	var now := absf(l.x) < size.x * 0.5 and absf(l.z) < size.z * 0.5 and l.y > -3.0 and l.y < size.y
	var train := TrainRide.find(self)
	if now != _in:
		_in = now
		_left = every
		if not now and train:
			train.bank(0.0)
	if not now:
		return
	_left -= delta
	if _left <= 0.0:
		_left = every
		set_active(not active)
		Sfx.play("skid", -9.0, 0.5)
		if train:
			train.bank(1.0 if active else -1.0)

## Seconds until it flips. For the playtest bot.
func time_left() -> float:
	return _left
