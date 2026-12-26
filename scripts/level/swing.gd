@tool
class_name Swing
extends AnimatableBody3D
## A crate hanging from a crane, swinging back and forth. Stays level. The node
## is where the crate hangs when it's still; the hook is `rope` above it.

@export var size := Vector3(5.5, 1.4, 5.5)
@export var color := Color("bd7446")
@export var rope := 13.0
@export var degrees := 30.0
@export var seconds := 3.2
@export_range(0.0, 1.0) var phase := 0.0
## Off: swings along the train. On: swings across it.
@export var across := false

var _clock := 0.0
var _home: Vector3
## How far above the crate the chains meet.
const SLING := 2.6

var _line: MeshInstance3D
var _sling: Node3D
var _hook: Node3D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	Block.build(self, size, color)
	Block.dress(self, preload("res://models/train/hook_crate.glb"), Vector3.ZERO, 0.0, size / Vector3(5.5, 1.4, 5.5))
	_line = MeshInstance3D.new()
	var b := CylinderMesh.new()
	b.top_radius = 0.07
	b.bottom_radius = 0.07
	b.height = rope - SLING
	b.radial_segments = 6
	_line.mesh = b
	_line.material_override = preload("res://models/works/materials/inkiron.tres")
	add_child(_line)
	_sling = Block.fit(self, preload("res://models/train/sling.glb"))
	_hook = Block.fit(self, preload("res://models/train/hook.glb"))
	_home = position
	_aim()
	_clock = phase * seconds

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock += delta
	var a := deg_to_rad(degrees) * sin(_clock / seconds * TAU)
	var off := Vector3(sin(a) * rope, (1.0 - cos(a)) * rope, 0) if across else Vector3(0, (1.0 - cos(a)) * rope, sin(a) * rope)
	position = _home + off
	_aim()

## The line keeps pointing at the trolley, and the chains lean with it.
func _aim() -> void:
	var up := (_home + Vector3.UP * rope - position).normalized() if not Engine.is_editor_hint() else Vector3.UP
	_line.position = up * (rope + SLING) * 0.5
	_line.basis = Basis(Quaternion(Vector3.UP, up))
	_sling.transform = Transform3D(Basis(Vector3.RIGHT * size.x / 5.5, up * (SLING - 0.6), Vector3.BACK * size.z / 5.5), Vector3.UP * 0.6)
	_hook.transform = Transform3D(_line.basis, up * SLING)
