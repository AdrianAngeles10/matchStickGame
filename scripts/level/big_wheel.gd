@tool
class_name BigWheel
extends Node3D
## Turning wheel with platforms that always stay level. The node is the hub,
## the wheel faces along Z.

@export var radius := 9.0
@export var platforms := 5
@export var platform_size := Vector3(4.5, 0.6, 5)
## Seconds for one full turn. Negative turns the other way.
@export var seconds := 14.0
@export var color := Color("bd7446")

var _angle := 0.0
var _seats: Array[AnimatableBody3D] = []
var _spokes: Node3D

func _ready() -> void:
	_spokes = Node3D.new()
	add_child(_spokes)
	for i in platforms:
		var b := AnimatableBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		b.add_to_group("no_climb")
		Block.build(b, platform_size, color)
		add_child(b)
		_seats.append(b)
		Block.dress(b, preload("res://models/works/wheel_seat.glb"), Vector3.ZERO, 0.0, platform_size / Vector3(4.5, 0.6, 5))
	Block.fit(_spokes, preload("res://models/works/wheel_frame.glb"), Vector3(radius / 10.0, radius / 10.0, 1))
	_place()

func seat(i: int) -> AnimatableBody3D:
	return _seats[i]

func _place() -> void:
	_spokes.rotation.z = _angle
	for i in platforms:
		var a := _angle + TAU * i / platforms
		_seats[i].position = Vector3(-sin(a), cos(a), 0) * radius

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_angle += TAU / seconds * delta
	_place()
