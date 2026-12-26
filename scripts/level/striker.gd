@tool
class_name Striker
extends Area3D
## Matchbox striking strip. Dash or sprint across it to raise your flame.

@export var size := Vector2(4, 4)
## Biggest flame it can give: 1 = Flame, 2 = Blaze.
@export_range(1, 2) var gives := 1

var _wait := 0.0

func _ready() -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(size.x, 0.10, size.y)
	mi.mesh = b
	mi.material_override = load("res://models/house/materials/%s.tres" % ("striker" if gives == 1 else "strikerblaze"))
	# Cardboard edge.
	var rim := MeshInstance3D.new()
	var r := BoxMesh.new()
	r.size = Vector3(size.x + 0.5, 0.06, size.y + 0.5)
	rim.mesh = r
	rim.material_override = load("res://models/house/materials/cream.tres")
	rim.position.y = 0.03
	add_child(rim)
	mi.position.y = 0.04
	add_child(mi)
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(size.x, 1.2, size.y)
	cs.shape = s
	cs.position.y = 0.6
	add_child(cs)
	collision_layer = 0
	collision_mask = 2

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	for body in get_overlapping_bodies():
		var p := body as Player
		if p == null or p.flame >= gives:
			continue
		if p.is_dashing() or Vector2(p.velocity.x, p.velocity.z).length() > 10.0:
			_wait = 0.12
			FX.sparks(p.global_position, -p.velocity.normalized() + Vector3.UP * 0.6, FX.GOLD, 20, 14.0, 35.0)
			p.set_flame(p.flame + 1)
