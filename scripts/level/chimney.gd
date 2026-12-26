@tool
class_name Chimney
extends Node3D
## One pot of a ChimneyNet. Hit its handle and the lid flips. The node stands on
## the roof.

signal flipped(c: Chimney)

@export var open := true
@export var size := Vector3(5, 4, 5)
@export var color := Color("7a3b45")

var body_radius := 0.7
var vent: Vent
var _lid: MeshInstance3D
var _knob: ShaderMaterial
var _wait := 0.0

func _ready() -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	add_child(b)
	Block.build(b, size, color, false, Vector3(0, size.y * 0.5, 0))
	_lid = CityKit.box(self, Vector3(size.x * 0.9, 0.3, size.z * 0.9), Vector3(0, size.y + 0.2, 0), CityKit.paint(Color("50588f"), 0.15))
	_knob = CityKit.paint(CityKit.RED, 0.5)
	CityKit.box(self, Vector3(0.3, 1.0, 0.8), Vector3(0, 1.4, size.z * 0.5 + 0.3), CityKit.paint(Color("50588f"), 0.15))
	CityKit.disc(self, 0.5, 0.35, Vector3(0, 1.4, size.z * 0.5 + 0.8), _knob).basis = Basis(Vector3.RIGHT, PI * 0.5)
	_show()
	if not Engine.is_editor_hint():
		add_to_group("hittable")

func _show() -> void:
	_lid.visible = not open
	CityKit.repaint(_knob, CityKit.HOT if open else CityKit.DULL, 0.7 if open else 0.2)

func hit_center() -> Vector3:
	return to_global(Vector3(0, 1.2, size.z * 0.5 + 0.8))

func wants_hit() -> bool:
	return true

func on_player_hit(_p: Player) -> void:
	if _wait > 0.0:
		return
	_wait = 0.4
	flipped.emit(self)

func flip() -> void:
	open = not open
	_show()
	Sfx.play_at("grate_clang", global_position, -2.0, 1.1 if open else 0.8)
	FX.dust(global_position + Vector3.UP * size.y, 6, 4.0)

func _physics_process(delta: float) -> void:
	_wait -= delta
