class_name Gib
extends Node3D
## A loose piece flying off something. Bounces a few times, then calls `landed`
## with the spot it came to rest and disappears. Never blocks anything.

var velocity := Vector3.ZERO
var spin := Vector3.ZERO
var weight := 26.0
var bounces := 0
var bounce_power := 0.5
var life := 3.0
## Called on every touch of a surface: (position, normal, last one?)
var touched := Callable()

func _physics_process(delta: float) -> void:
	life -= delta
	if life < 0.25:
		scale = Vector3.ONE * maxf(life / 0.25, 0.01)
	if life <= 0.0:
		queue_free()
		return
	velocity.y -= weight * delta
	var step := velocity * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(global_position, global_position + step + step.normalized() * 0.08, 1))
	if hit.is_empty():
		global_position += step
		rotate_object_local(Vector3.RIGHT, spin.x * delta)
		rotate_object_local(Vector3.UP, spin.y * delta)
		return
	var last := bounces <= 0
	if touched.is_valid():
		touched.call(hit.position, hit.normal, last)
	if last:
		queue_free()
		return
	bounces -= 1
	global_position = hit.position + hit.normal * 0.1
	velocity = velocity.bounce(hit.normal) * bounce_power
	spin *= 0.6
	scale = Vector3(1.25, 0.7, 1.25)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.16)
