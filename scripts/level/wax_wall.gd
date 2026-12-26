@tool
class_name WaxWall
extends StaticBody3D
## Solid wax. Only a Blaze attack melts it.

@export var size := Vector3(8, 6, 1.5)

var body_radius := 1.0
var melted := false

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	Block.build(self, size, Color("e0b582"), false, Vector3(0, size.y * 0.5, 0))
	Block.dress(self, preload("res://models/house/wax_wall.glb"), Vector3.ZERO, 0.0, size / Vector3(8, 6, 1.4))
	add_to_group("hittable")

## The closest point of the slab, so you can hit it anywhere.
func hit_center_for(from: Vector3) -> Vector3:
	var l := to_local(from)
	return to_global(l.clamp(Vector3(-size.x * 0.5, 0, -size.z * 0.5), Vector3(size.x * 0.5, size.y, size.z * 0.5)))

func hit_center() -> Vector3:
	return global_position + Vector3.UP

func wants_hit() -> bool:
	return not melted

func on_player_hit(p: Player) -> void:
	Sfx.play_at("wax_squish", global_position + Vector3.UP * 2.0, 3.0)
	if p.flame < 2:
		get_tree().call_group("hud", "toast", "Needs Blaze")
		return
	on_blaze()

func on_blaze() -> void:
	if melted:
		return
	melted = true
	Sfx.play_at("fizzle", global_position, 2.0, 0.6)
	for i in 8:
		FX.burst(to_global(Vector3(randf_range(-0.5, 0.5) * size.x, randf_range(0.2, 1.0) * size.y, 0)), FX.BONE, 5, 4.0, 0.3, FX.Shape.DROP, -14.0)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.08, 0.03, 1.8), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: ($_Shape as CollisionShape3D).disabled = true)
