class_name Sting
extends Node3D
## A burning needle from the Lantern Moth. Dodge it, or slash it straight back.

var velocity := Vector3.ZERO
var shooter: EnemyBase
var damage := 2
var body_radius := 0.7
var _life := 3.5
var _back := false
var _puff := 0.0

static func shoot(from_moth: EnemyBase, from: Vector3, speed: Vector3, hurt: int) -> Sting:
	var s := Sting.new()
	s.shooter = from_moth
	s.velocity = speed
	s.damage = hurt
	from_moth.get_parent().add_child(s)
	s.global_position = from
	s._aim()
	return s

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("stings")
	for q: Array in [[0.10, 1.25, Color("fff0c0"), 0.0], [0.20, 0.55, FX.EMBER, 0.42]]:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = q[0]
		c.height = q[1]
		c.radial_segments = 7
		c.rings = 1
		mi.mesh = c
		mi.material_override = Deaths._solid(q[2])
		mi.rotation.x = -PI * 0.5
		mi.position.z = q[3]
		add_child(mi)
	var glow := OmniLight3D.new()
	glow.light_color = FX.EMBER
	glow.light_energy = 1.6
	glow.omni_range = 5.0
	add_child(glow)

func _aim() -> void:
	look_at(global_position + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.95 else Vector3.RIGHT)

func hit_center() -> Vector3:
	return global_position

func wants_hit() -> bool:
	return not _back

func on_player_hit(_p: Player) -> void:
	if _back:
		return
	remove_from_group("hittable")
	Sfx.play("clang", -9.0, 1.7)
	FX.ring(global_position, 1.3, FX.WHITE, FX.GOLD, 0.2, true)
	FX.hitstop(0.05)
	if not is_instance_valid(shooter) or shooter.dead:
		_burst()
		return
	_back = true
	_life = 2.0

func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if _back:
		if not is_instance_valid(shooter) or shooter.dead:
			_burst()
			return
		var to := shooter.aim_point() - global_position
		velocity = to.normalized() * 42.0
		if to.length() < 1.3:
			shooter.take_hit(3, velocity.normalized() * 8.0, 0.0, false)
			FX.impact(global_position, velocity.normalized(), true, false)
			_burst()
			return
	else:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p and not p.dead and global_position.distance_to(p.global_position + Vector3.UP * 0.9) < 0.8 and p.take_hit(global_position - velocity * 0.05, damage):
			_burst()
			return
		if p and not p.dead and global_position.distance_to(p.global_position + Vector3.UP * 0.9) < 2.2:
			p.near_miss()
		var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(global_position, global_position + velocity * delta * 1.5, 1))
		if hit:
			global_position = hit.position
			_burst()
			return
	_puff -= delta
	if _puff <= 0.0:
		_puff = 0.03
		FX.burst(global_position, [FX.GOLD, FX.EMBER].pick_random(), 1, 0.6, 0.15, FX.Shape.FLAME, 1.0)
	global_position += velocity * delta
	_aim()

func _burst() -> void:
	Sfx.play_at("fizzle", global_position, -4.0, 1.5)
	FX.star(global_position, 0.9, FX.WHITE, FX.EMBER, 0.14)
	FX.burst(global_position, FX.EMBER, 8, 5.0, 0.2, FX.Shape.FLAME, 2.0)
	queue_free()
