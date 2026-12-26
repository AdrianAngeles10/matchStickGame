@tool
class_name SawBlade
extends Area3D
## Spinning blade that slides back and forth. Touching it hurts.
## The node is the middle of its track, on the floor.

@export var radius := 2.2
## How far it travels from one end to the other. Zero: stays put.
@export var travel := Vector3(12, 0, 0)
@export var seconds := 1.6
@export_range(0.0, 1.0) var phase := 0.0
@export var damage := 3

var _clock := 0.0
var _disc: Node3D
var _home: Vector3
var _spark := 0.0

func _ready() -> void:
	_disc = Node3D.new()
	add_child(_disc)
	var side := travel.normalized() if travel.length() > 0.1 else Vector3.RIGHT
	# The blade stands along its track.
	_disc.rotation.y = atan2(side.x, side.z)
	var hub := Node3D.new()
	hub.name = "Spin"
	_disc.add_child(hub)
	Block.fit(hub, preload("res://models/works/saw.glb"), Vector3(1.6, radius, radius))
	# The slot it runs in.
	if travel.length() > 0.1:
		var slot := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.5, 0.06, travel.length() + radius)
		slot.mesh = sb
		slot.material_override = Block.material(Color("140d22"))
		slot.rotation.y = _disc.rotation.y
		slot.top_level = not Engine.is_editor_hint()
		add_child(slot)
		if slot.top_level:
			slot.global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y + _disc.rotation.y), global_position + Vector3.UP * 0.02)
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(0.7, radius * 1.7, radius * 1.7)
	cs.shape = s
	cs.rotation.y = _disc.rotation.y
	cs.position.y = 0.5
	add_child(cs)
	_disc.position.y = 0.3
	collision_layer = 0
	collision_mask = 2
	_home = position
	_clock = phase * seconds * 2.0

func _physics_process(delta: float) -> void:
	(_disc.get_child(0) as Node3D).rotation.x -= delta * 16.0
	if Engine.is_editor_hint():
		return
	_clock += delta
	var k := -cos(_clock / seconds * PI) * 0.5
	position = _home + basis * travel * k
	_spark -= delta
	if _spark <= 0.0:
		_spark = 0.12
		var p := get_tree().get_first_node_in_group("player") as Player
		if p and p.global_position.distance_to(global_position) < 40.0:
			FX.sparks(global_position + Vector3.UP * 0.1, Vector3.UP + travel.normalized() * signf(sin(_clock / seconds * PI)) * -1.2, FX.GOLD, 4, 11.0, 24.0)
	for b in get_overlapping_bodies():
		if b is Player and b.take_hit(global_position, damage, false):
			Sfx.play_at("clang", global_position, -4.0, 1.5)
