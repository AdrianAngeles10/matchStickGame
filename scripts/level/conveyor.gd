@tool
class_name Conveyor
extends StaticBody3D
## Belt that carries whoever stands on it along its -Z direction.
## Jumping off keeps the belt's speed. Negative speed runs it backwards.

@export var size := Vector3(6, 1, 20): set = _set_size
@export var speed := 9.0: set = _set_speed
@export var color := Color("3a2f52")
## When these are on, the belt runs the other way.
@export var reversed_by: Array[NodePath] = []

var _now := 0.0
var _material: ShaderMaterial

func _set_size(v: Vector3) -> void:
	size = v
	if is_node_ready(): _build()
func _set_speed(v: float) -> void:
	speed = v
	if is_node_ready(): _build()

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_build()
	if not Engine.is_editor_hint() and not reversed_by.is_empty():
		PuzzleSwitch.listen(self, reversed_by, false, func(on: bool) -> void:
			_run(-speed if on else speed)
			if on: Sfx.play_at("slam", global_position, -6.0, 0.7))

func _build() -> void:
	var mi := Block.build(self, size, color)
	_material = ShaderMaterial.new()
	_material.shader = preload("res://scripts/level/belt.gdshader")
	_material.set_shader_parameter("base_color", color)
	mi.material_override = _material
	_run(speed)

func _run(v: float) -> void:
	_now = v
	_material.set_shader_parameter("speed", v)
	constant_linear_velocity = global_basis.orthonormalized() * Vector3(0, 0, -v) if is_inside_tree() else Vector3.ZERO
