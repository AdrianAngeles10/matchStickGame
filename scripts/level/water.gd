@tool
class_name Water
extends Area3D
## Puts your flame out. Deep water also sends you back to the last checkpoint.
## The node sits at the surface.

@export var size := Vector3(10, 1, 10)
@export var deep := false

func _ready() -> void:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(size.x, size.z)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	mi.material_override = m
	add_child(mi)
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position.y = -size.y * 0.5 + (-0.25 if deep else 0.4)
	add_child(cs)
	collision_layer = 0
	collision_mask = 6
	if not Engine.is_editor_hint():
		body_entered.connect(_on_enter)

func _on_enter(b: Node3D) -> void:
	FX.splash(Vector3(b.global_position.x, global_position.y + 0.1, b.global_position.z), 20, 8.0)
	Sfx.play_at("sponge_squelch", b.global_position, 2.0, 0.7)
	if b is Player:
		b.douse()
		if deep:
			get_tree().call_group("level", "respawn")
	elif b is EnemyBase and deep:
		b.die()

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or deep:
		return
	for b in get_overlapping_bodies():
		if b is Player and b.flame > 0:
			b.douse()
