@tool
class_name CrackedWall
extends StaticBody3D
## A weak spot in a wall. Light leaks through the cracks; a few hits bring it
## down. The node stands on the floor, the wall is `size` around it.

@export var size := Vector3(5, 6, 1)
@export var color := Color("3d3a66")
@export var hits := 2
## Too thick for the needle. Only a powder keg brings it down.
@export var tough := false
## Shown instead of bricks. Made for a wall of 5 x 6 x 0.9.
@export var skin: PackedScene

var body_radius := 0.8
var _glow: ShaderMaterial

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	Block.build(self, size, color, false, Vector3(0, size.y * 0.5, 0))
	Block.dress(self, skin if skin else preload("res://models/works/cracked.glb"), Vector3.ZERO, 0.0, size / Vector3(5, 6, 0.9))
	_glow = ShaderMaterial.new()
	_glow.shader = preload("res://shaders/flat_toon.gdshader")
	_glow.set_shader_parameter("color", Color("f5932a"))
	_glow.set_shader_parameter("glow", 0.8)
	# One jagged crack with two branches, on both faces.
	var bends := [Vector2(-0.10, 0.06), Vector2(0.06, 0.26), Vector2(-0.09, 0.44), Vector2(0.09, 0.63), Vector2(-0.02, 0.84)]
	for i in bends.size() - 1:
		_crack(bends[i], bends[i + 1], 0.15)
	_crack(bends[1], Vector2(0.30, 0.38), 0.10)
	_crack(bends[2], Vector2(-0.32, 0.58), 0.10)
	_crack(bends[3], Vector2(0.33, 0.78), 0.08)
	if not Engine.is_editor_hint():
		add_to_group("hittable")

func _crack(a: Vector2, b: Vector2, wide: float) -> void:
	var p := Vector3(a.x * size.x, a.y * size.y, 0)
	var q := Vector3(b.x * size.x, b.y * size.y, 0)
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(wide, p.distance_to(q) + wide * 0.6, size.z + 0.16)
	mi.mesh = m
	mi.material_override = _glow
	mi.position = (p + q) * 0.5
	mi.rotation.z = atan2(p.x - q.x, q.y - p.y)
	add_child(mi)

func hit_center_for(from: Vector3) -> Vector3:
	var half := size * 0.5
	return to_global(to_local(from).clamp(Vector3(-half.x, 0, -half.z), Vector3(half.x, size.y, half.z)))

func hit_center() -> Vector3:
	return global_position + Vector3.UP

func wants_hit() -> bool:
	return hits > 0 and not tough

## A powder keg went off next to it.
func blow_up() -> void:
	if hits > 0:
		hits = 0
		_fall()

func on_player_hit(p: Player) -> void:
	if hits <= 0:
		return
	if tough:
		Sfx.play_at("clang", global_position, -4.0, 0.7)
		get_tree().call_group("hud", "toast", "Too thick. This needs something bigger", 2.0)
		return
	hits -= 1
	Sfx.play_at("slam", global_position, -2.0, 1.5)
	FX.dust(hit_center_for(p.global_position + Vector3.UP), 8, 4.0)
	FX.shake(0.25)
	if hits <= 0:
		_fall()

func _fall() -> void:
	remove_from_group("hittable")
	($_Shape as CollisionShape3D).set_deferred("disabled", true)
	Sfx.play_at("slam", global_position, 3.0, 0.8)
	FX.shake(0.5)
	for i in 7:
		FX.burst(to_global(Vector3(randf_range(-0.45, 0.45) * size.x, randf_range(0.1, 0.95) * size.y, 0)), color.lightened(0.15), 6, 6.0, 0.4, FX.Shape.PUFF, -12.0)
	for c in get_children():
		if c is MeshInstance3D or c.name == "_Model":
			c.visible = false
