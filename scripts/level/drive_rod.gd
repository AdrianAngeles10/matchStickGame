@tool
class_name DriveRod
extends AnimatableBody3D
## One of the engine's driving rods: goes round and round, always level.

@export var size := Vector3(4, 1, 9)
@export var color := Color("8a4a3c")
@export var radius := 3.4
@export var seconds := 3.6
@export_range(0.0, 1.0) var phase := 0.0

var _clock := 0.0
var _home: Vector3

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	Block.build(self, size, color)
	Block.dress(self, preload("res://models/train/drive_rod.glb"), Vector3.ZERO, 0.0, size / Vector3(5.5, 1, 8.5))
	_home = position
	_clock = phase * seconds

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock += delta
	var a := _clock / seconds * TAU
	position = _home + basis * Vector3(0, sin(a), cos(a)) * radius
