class_name FeatherDart
extends Node3D
## A thrown feather. Dodge it, or slash it to send it back.

const MODEL := preload("res://models/feather.glb")

var velocity := Vector3.ZERO
var boss: Snuffer
var body_radius := 0.6
var _life := 3.0
var _age := 0.0
var _stuck := false
var _returned := false

static func throw(owner_boss: Snuffer, from: Vector3, dir: Vector3, speed: float) -> FeatherDart:
	var d := FeatherDart.new()
	d.boss = owner_boss
	d.velocity = dir.normalized() * speed
	owner_boss.get_parent().add_child(d)
	d.global_position = from
	d._aim()
	return d

func _ready() -> void:
	add_to_group("hittable")
	var m := MODEL.instantiate() as Node3D
	m.scale = Vector3.ONE * 1.25
	add_child(m)
	ToonLook.new(m, 100.0)

func _aim() -> void:
	if velocity.length() > 0.1:
		look_at(global_position + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.95 else Vector3.RIGHT)

func hit_center() -> Vector3:
	return global_position

func wants_hit() -> bool:
	return not _stuck and not _returned

func on_player_hit(_p: Player) -> void:
	if _returned or not is_instance_valid(boss):
		return
	_returned = true
	_stuck = false
	_life = 2.0
	remove_from_group("hittable")
	velocity = (boss.aim_point() - global_position).normalized() * 46.0
	Sfx.play("clang", -9.0, 1.7)
	FX.ring(global_position, 1.3, FX.WHITE, FX.GOLD, 0.2, true)
	FX.hitstop(0.05)

func _physics_process(delta: float) -> void:
	_life -= delta
	_age += delta
	if _life <= 0.0:
		queue_free()
		return
	if _life < 0.2:
		scale = Vector3.ONE * maxf(_life / 0.2, 0.01)
	if _stuck:
		return
	if _returned:
		if not is_instance_valid(boss) or boss.dead:
			queue_free()
			return
		velocity = (boss.aim_point() - global_position).normalized() * 46.0
		if global_position.distance_to(boss.aim_point()) < 1.6:
			FX.impact(global_position, velocity.normalized(), true, false)
			boss.sting(4)
			queue_free()
			return
	else:
		var p := boss.player() if is_instance_valid(boss) else null
		if p:
			var chest := p.global_position + Vector3.UP * 0.9
			# Bends toward you a little at first, then flies straight.
			if _age < 0.45:
				var want := (chest - global_position).normalized() * velocity.length()
				velocity = velocity.lerp(want, minf(1.0, 3.0 * delta)).normalized() * velocity.length()
			if global_position.distance_to(chest) < 0.85 and p.take_hit(global_position - velocity * 0.05):
				queue_free()
				return
			if global_position.distance_to(chest) < 2.2:
				p.near_miss()
		var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(global_position, global_position + velocity * delta * 1.5, 1))
		if hit:
			_stuck = true
			_life = 1.4
			remove_from_group("hittable")
			global_position = hit.position - velocity.normalized() * 0.5
			Sfx.play_at("pierce", global_position, -8.0, 1.5)
			FX.dust(hit.position, 3, 2.0)
			return
	global_position += velocity * delta
	_aim()
	rotate_object_local(Vector3.FORWARD, _age * 14.0)
