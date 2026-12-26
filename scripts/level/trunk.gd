@tool
class_name Trunk
extends AnimatableBody3D
## Heavy luggage that slides across the car when the train leans. Waits rather
## than flatten you, but monsters in the way are out of luck.

@export var size := Vector3(8.4, 8.8, 4)
@export var color := Color("7a4a3a")
## Where it goes when its inputs are on.
@export var slide := Vector3(9.5, 0, 0)
@export var seconds := 0.9
@export var inputs: Array[NodePath] = []
## Rams him if he's in the way. Off for the puzzle, where it waits for him.
@export var hurts := false
@export var damage := 3
## Hung on a pulley: goes the other way.
@export var contrary := false

const STACK := preload("res://models/train/trunk_a.glb")
const HUNG := preload("res://models/train/trunk_b.glb")

var _home: Vector3
var _k := 0.0
var _goal := 0.0
var _speed := 0.0
var _hit: Array = []

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("no_climb")
	Block.build(self, size, color, false, Vector3(0, size.y * 0.5, 0))
	# Dark straps, or gold ones for the kind that hangs on a pulley.
	Block.dress(self, HUNG if contrary else STACK, Vector3.ZERO, 0.0, size / Vector3(8.4, 8.8, 4))
	if Engine.is_editor_hint():
		return
	_home = position
	if contrary:
		_goal = 1.0
		_k = 1.0
		position = _home + slide
	PuzzleSwitch.listen(self, inputs, false, func(on: bool) -> void:
		var g := 1.0 if on != contrary else 0.0
		if g != _goal:
			_goal = g
			_speed = 0.0
			_hit.clear())

func _in_way(at: Vector3, room: float) -> bool:
	var l := to_local(at)
	var way := signf((_goal - _k) * slide.x)
	return absf(l.z) < size.z * 0.5 + 0.35 and l.y > -1.0 and l.y < size.y \
		and l.x * way > size.x * 0.5 - 0.6 and l.x * way < size.x * 0.5 + room

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or is_equal_approx(_k, _goal):
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and _in_way(p.global_position, 1.6):
		if hurts and _speed > 0.25 and not p.dead and _in_way(p.global_position, 0.9):
			var way := Vector3(signf(slide.x * (_goal - _k)), 0, 0)
			if p.take_hit(p.global_position - way, damage, false):
				p.velocity = way * 13.0 + Vector3.UP * 8.0
				Sfx.play_at("slam", global_position, 0.0, 0.9)
				FX.dust(p.global_position, 8, 6.0)
		if not hurts or _in_way(p.global_position, 0.7):
			_speed = 0.0
			return
	_speed = minf(_speed + delta * 2.6, 1.0)
	_k = move_toward(_k, _goal, delta / seconds * _speed)
	position = _home + slide * _k
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if not e.dead and not e in _hit and _in_way(e.global_position, 0.8):
			_hit.append(e)
			e.take_hit(6, Vector3(signf(slide.x * (_goal - _k)) * 14.0, 0, 0), 5.0, false)
	if is_equal_approx(_k, _goal):
		Sfx.play_at("slam", global_position, 0.0, 0.7)
		FX.dust(global_position, 10, 5.0)
		FX.shake(0.2)
