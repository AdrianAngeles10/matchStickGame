@tool
class_name BossFight
extends PuzzleSwitch
## The Conductor's wagon. Walk in and the way out shuts behind you. Turns on once
## he's beaten.

## The room. It starts once you're this far inside.
@export var size := Vector3(28, 16, 60)
## Doorways to close, from this node: the middle of the floor of each one.
@export var gates: PackedVector3Array = []
@export var gate_sizes: PackedVector3Array = []

var running := false
var _shutters: Array[AnimatableBody3D] = []
var _shut := 0.0

func _ready() -> void:
	for i in gates.size():
		var b := AnimatableBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		b.add_to_group("no_climb")
		add_child(b)
		Block.build(b, gate_sizes[i], Color("a03038"), false, Vector3(0, gate_sizes[i].y * 0.5, 0))
		Block.dress(b, preload("res://models/works/shutter.glb"), Vector3.ZERO, 0.0, Vector3(gate_sizes[i].x / 8.0, gate_sizes[i].y / 7.0, 1))
		_shutters.append(b)
	_place(0.0)

func _place(k: float) -> void:
	_shut = k
	for i in _shutters.size():
		_shutters[i].position = gates[i] + Vector3.DOWN * (gate_sizes[i].y + 0.1) * (1.0 - k)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var goal := 1.0 if running and not active else 0.0
	if _shut != goal:
		_place(move_toward(_shut, goal, delta / 0.25))
	if running or active:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.dead or p.held:
		return
	var at := to_local(p.global_position)
	if absf(at.x) < size.x * 0.5 and absf(at.z) < size.z * 0.5 and at.y > -1.0 and at.y < 3.5 and p.is_on_floor():
		running = true
		Sfx.play("slam", 0.0, 0.8)
		FX.shake(0.4)
		ConductorScene.enter(get_tree().get_first_node_in_group("level") as Level, self)

func won() -> void:
	set_active(true)
