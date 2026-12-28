@tool
class_name CanalLock
extends Node3D
## A lock on the canal. Three switches: the gate he comes in by, the water, and
## the gate he goes out by. The water only moves with both gates shut, and a gate
## only opens when the water is level on both sides of it. The node is the middle
## of the chamber at the low water line; he comes from +Z.

@export var wide := 12.0
@export var long := 18.0
## How far the water goes up.
@export var rise := 6.0
@export var seconds := 3.0
@export var gate_tall := 13.0
## In, water, out. PullRings with `toggles` on.
@export var in_switch: NodePath
@export var water_switch: NodePath
@export var out_switch: NodePath
## Floats on it, and on the canal before and after.
@export var barge: NodePath

var height := 0.0
var _want := 0.0
var _gates: Array[AnimatableBody3D] = []
## 1 is shut.
var shut := [0.0, 1.0]
var _shut_want := [0.0, 1.0]
var _water: Water

func _ready() -> void:
	for i in 2:
		var g := AnimatableBody3D.new()
		g.collision_layer = 1
		g.collision_mask = 0
		g.sync_to_physics = false
		g.add_to_group("no_climb")
		add_child(g)
		Block.build(g, Vector3(wide - 0.03, gate_tall, 1.0), Color("7a4a3a"))
		_gates.append(g)
	_water = Water.new()
	_water.size = Vector3(wide, 3.0, long)
	_water.deep = true
	add_child(_water)
	_place()
	if Engine.is_editor_hint():
		return
	(get_node(in_switch) as PuzzleSwitch).changed.connect(func(_on: bool) -> void: _gate(0))
	(get_node(out_switch) as PuzzleSwitch).changed.connect(func(_on: bool) -> void: _gate(1))
	(get_node(water_switch) as PuzzleSwitch).changed.connect(func(_on: bool) -> void: _fill())

func _gate(i: int) -> void:
	if _shut_want[i] > 0.5 and absf(height - (0.0 if i == 0 else rise)) > 0.05:
		CityKit.toast(self, "The water isn't level", 1.6)
		Sfx.play("clang", -3.0, 0.6)
		return
	_shut_want[i] = 1.0 - _shut_want[i]
	Sfx.play_at("grate_clang", _gates[i].global_position, 3.0, 0.6)

func _fill() -> void:
	if shut[0] < 0.98 or shut[1] < 0.98:
		CityKit.toast(self, "Not with a gate open", 1.6)
		Sfx.play("clang", -3.0, 0.6)
		return
	_want = rise if _want < 0.5 else 0.0
	Sfx.play("gust", 2.0, 0.6)

func _place() -> void:
	for i in 2:
		var z := long * (0.5 if i == 0 else -0.5)
		# They sink into the bed to open.
		_gates[i].position = Vector3(0, gate_tall * 0.5 - 1.5 - (gate_tall + 1.0) * (1.0 - shut[i]), z)
	_water.position.y = height

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	for i in 2:
		shut[i] = move_toward(shut[i], _shut_want[i], delta / 0.9)
	height = move_toward(height, _want, rise / seconds * delta)
	_place()
	var b := get_node_or_null(barge) as TowCart
	if b == null:
		return
	var z := to_local(b.global_position).z
	b.lift = 0.0 if z > long * 0.5 else (rise if z < -long * 0.5 else height)
	if b._away > 4.0 and (b.at > 0.1 or height > 0.0 or _shut_want[0] > 0.5):
		# He fell in or walked off: everything back the way it was.
		b._away = 0.0
		b.at = 0.0
		b.speed = 0.0
		height = 0.0
		_want = 0.0
		_shut_want = [0.0, 1.0]
		shut = [0.0, 1.0]
