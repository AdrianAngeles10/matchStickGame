class_name WaxBlob
extends Node3D
## A lump of wax in the air. Dodge it, or slash it and it goes back to whoever
## threw it. Where it lands it leaves a sticky puddle for a moment.

const PULL := 24.0
const PUDDLE := 1.7
const PUDDLE_SECONDS := 2.6

var velocity := Vector3.ZERO
var thrower: EnemyBase
var hot := false
var body_radius := 0.8
var _life := 5.0
var _back := false
var _puddle := false
var _drip := 0.0
var _mesh: Node3D

static func throw(from_drip: EnemyBase, from: Vector3, p: Player, burning: bool) -> void:
	var b := WaxBlob.new()
	b.thrower = from_drip
	b.hot = burning
	from_drip.get_parent().add_child(b)
	b.global_position = from
	# Aims a little ahead of you, so running straight on isn't always enough.
	var chest := p.global_position + Vector3.UP * 0.8
	var time := clampf(from.distance_to(chest) / 15.0, 0.5, 1.05)
	chest += Vector3(p.velocity.x, 0, p.velocity.z).limit_length(12.0) * time * 0.75
	# Riding on something: wherever that is taking you.
	chest += p.get_platform_velocity() * time
	b.velocity = (chest - from) / time + Vector3.UP * PULL * 0.5 * time

func _color() -> Color:
	return FX.EMBER if hot else FX.BONE

func _ready() -> void:
	add_to_group("hittable")
	_mesh = Deaths._blob(0.30, _color())
	add_child(_mesh)

func hit_center() -> Vector3:
	return global_position

func wants_hit() -> bool:
	return not _back and not _puddle

func on_player_hit(_p: Player) -> void:
	if not wants_hit():
		return
	remove_from_group("hittable")
	if not is_instance_valid(thrower) or thrower.dead:
		_splash(global_position, Vector3.UP, false)
		return
	_back = true
	_life = 2.0
	Sfx.play_at("wax_squish", global_position, 2.0, 1.5)
	Sfx.play("clang", -14.0, 1.4)
	FX.ring(global_position, 1.4, FX.WHITE, FX.GOLD, 0.2, true)
	FX.hitstop(0.05)

func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if _puddle:
		if p and p.is_on_floor() and _life > 0.4:
			var d := p.global_position - global_position
			if absf(d.y) < 0.7 and Vector2(d.x, d.z).length() < PUDDLE:
				p.mire()
		return
	if _back:
		if not is_instance_valid(thrower) or thrower.dead:
			_splash(global_position, Vector3.UP, false)
			return
		var to := thrower.aim_point() - global_position
		velocity = to.normalized() * 34.0
		if to.length() < 1.0:
			thrower.take_hit(4, velocity.normalized() * 9.0 + Vector3.UP, 7.0, hot)
			FX.impact(global_position, velocity.normalized(), true, false)
			_splash(global_position, Vector3.UP, false)
			return
	else:
		velocity.y -= PULL * delta
		if p and not p.dead and global_position.distance_to(p.global_position + Vector3.UP * 0.8) < 0.95:
			# Rolling or dashing through it is fine: it just flies on.
			if p.take_hit(global_position - velocity.normalized()):
				_splash(global_position, Vector3.UP, false)
				return
		elif p and not p.dead and global_position.distance_to(p.global_position + Vector3.UP * 0.8) < 2.1:
			p.near_miss()
	_drip -= delta
	if _drip <= 0.0:
		_drip = 0.07
		FX.burst(global_position, _color(), 1, 1.0, 0.09, FX.Shape.DROP, -12.0)
	var step := velocity * delta
	if not _back:
		var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(global_position, global_position + step + step.normalized() * 0.2, 1))
		if hit:
			_splash(hit.position, hit.normal, hit.normal.y > 0.7)
			return
	global_position += step
	_mesh.rotate_x(9.0 * delta)
	_mesh.rotate_y(6.0 * delta)
	var wob := sin(_life * 30.0) * 0.14
	_mesh.scale = Vector3(1.0 + wob, 1.0 - wob, 1.0 + wob)

func _splash(at: Vector3, normal: Vector3, leave_puddle: bool) -> void:
	remove_from_group("hittable")
	_mesh.visible = false
	Sfx.play_at("wax_squish", at, 2.0, 0.85)
	FX.burst(at + normal * 0.2, _color(), 12, 6.0, 0.15, FX.Shape.DROP, -18.0)
	var dark := FX.RED if hot else FX.ROSE
	var shine := FX.GOLD if hot else FX.WHITE
	if not leave_puddle:
		if absf(normal.y) < 0.7:
			Deaths._splat(at, 1.0, 2.0, _color(), dark, shine, normal)
		queue_free()
		return
	Deaths._splat(at, PUDDLE * 1.15, PUDDLE_SECONDS, _color(), dark, shine, normal)
	global_position = at
	_puddle = true
	_life = PUDDLE_SECONDS
