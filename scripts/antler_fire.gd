class_name AntlerFire
extends Node3D
## A ball of fire off the Conductor's antlers. Leaves a burning spot. Slash it in the
## air and it goes straight back into his face.

const PULL := 26.0

var velocity := Vector3.ZERO
var boss: Conductor
var body_radius := 1.0
var _life := 6.0
var _back := false
var _drip := 0.0
var _mesh: MeshInstance3D

static func throw(from_boss: Conductor, from: Vector3, target: Vector3, slow := 1.0) -> void:
	var b := AntlerFire.new()
	b.boss = from_boss
	from_boss.get_parent().add_child(b)
	b.global_position = from
	target.y = from_boss.arena.y
	var time := clampf(from.distance_to(target) / 15.0, 0.75, 1.35) * slow
	b.velocity = (target - from) / time + Vector3.UP * PULL * 0.5 * time
	# Shows where it will come down.
	FX.ring(target + Vector3.UP * 0.12, 2.2, FX.RED, FX.WINE, time)

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("slag")
	_mesh = Deaths._blob(0.52, FX.EMBER)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lava.gdshader")
	m.set_shader_parameter("heat", 1.0)
	m.next_pass = _mesh.material_override.next_pass
	_mesh.material_override = m
	add_child(_mesh)
	var l := OmniLight3D.new()
	l.light_color = FX.EMBER
	l.light_energy = 1.6
	l.omni_range = 6.0
	add_child(l)

func hit_center() -> Vector3:
	return global_position

func wants_hit() -> bool:
	return not _back

func on_player_hit(_p: Player) -> void:
	if _back or not is_instance_valid(boss) or boss.mode != Conductor.Mode.FIGHT:
		return
	_back = true
	_life = 2.0
	remove_from_group("hittable")
	Sfx.play("clang", -9.0, 1.2)
	Sfx.play_at("whoosh_blaze", global_position, 0.0, 1.3)
	FX.ring(global_position, 2.0, FX.WHITE, FX.GOLD, 0.25, true)
	FX.hitstop(0.06)

func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0 or not is_instance_valid(boss):
		queue_free()
		return
	if _back:
		var to := boss.mouth() - global_position
		velocity = to.normalized() * 44.0
		if to.length() < 1.8:
			FX.impact(global_position, velocity.normalized(), true, true)
			FX.burst(global_position, FX.GOLD, 22, 11.0, 0.3, FX.Shape.FLAME, 3.0)
			boss.sting(4)
			queue_free()
			return
	else:
		velocity.y -= PULL * delta
		var p := boss.player()
		if p and not p.dead and global_position.distance_to(p.global_position + Vector3.UP * 0.8) < 1.15:
			if p.take_hit(global_position - velocity.normalized()):
				_land(global_position, false)
				return
		elif p and not p.dead and global_position.distance_to(p.global_position + Vector3.UP * 0.8) < 2.4:
			p.near_miss()
	_drip -= delta
	if _drip <= 0.0:
		_drip = 0.05
		FX.burst(global_position, FX.EMBER, 1, 1.0, 0.2, FX.Shape.FLAME, 2.0)
	var step := velocity * delta
	if not _back and velocity.y < 0.0:
		var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(global_position, global_position + step + step.normalized() * 0.3, 1))
		if hit:
			_land(hit.position, hit.normal.y > 0.7)
			return
	global_position += step
	var wob := sin(_life * 26.0) * 0.12
	_mesh.scale = Vector3(1.0 + wob, 1.0 - wob, 1.0 + wob)
	_mesh.rotate_x(7.0 * delta)

func _land(at: Vector3, on_floor: bool) -> void:
	Sfx.play_at("wax_burst", at, 0.0, 0.8)
	FX.burst(at + Vector3.UP * 0.2, FX.EMBER, 14, 8.0, 0.2, FX.Shape.DROP, -20.0)
	FX.shake(0.12)
	if on_floor:
		SlagPuddle.spill(get_parent(), at, 1.0, 1.2)
	queue_free()
