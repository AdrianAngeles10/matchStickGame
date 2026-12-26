@tool
class_name BoostStrip
extends Area3D
## Glowing strip that shoots you forward while you surf over it.

@export var size := Vector2(3.4, 5.0)
@export var power := 11.0

var _wait := 0.0

func _ready() -> void:
	Block.fit(self, preload("res://models/works/boost.glb"), Vector3(size.x / 3.4, 1, size.y / 5.0))
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(size.x, 1.6, size.y)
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
	for b in get_overlapping_bodies():
		if b is Player and b.surfing:
			_wait = 0.6
			b.surf_burst(power)
