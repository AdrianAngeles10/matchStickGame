class_name TicketCard
extends Node3D
## A ticket the Conductor deals you. Dodge it, or slash it and it goes back to him.

const RETURN := 42.0

static var _paper: ShaderMaterial
static var _red: ShaderMaterial

var velocity := Vector3.ZERO
var boss: Conductor
var body_radius := 0.8
var _life := 2.6
var _back := false
var _card: Node3D

static func throw(from_boss: Conductor, from: Vector3, way: Vector3, speed: float) -> TicketCard:
	var c := TicketCard.new()
	c.boss = from_boss
	from_boss.get_parent().add_child(c)
	c.global_position = from
	c.velocity = way.normalized() * speed
	return c

func _ready() -> void:
	add_to_group("hittable")
	add_to_group("boss_mess")
	if _paper == null:
		_paper = Deaths._solid(FX.BONE)
		_red = Deaths._solid(FX.RED)
	_card = Node3D.new()
	add_child(_card)
	for q: Array in [[Vector3(0.62, 0.05, 1.25), Vector3.ZERO, _paper], [Vector3(0.42, 0.09, 0.10), Vector3(0, 0, 0.10), _red], [Vector3(0.34, 0.09, 0.09), Vector3(0, 0, 0.34), _red]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = q[0]
		mi.mesh = b
		mi.position = q[1]
		mi.material_override = q[2]
		_card.add_child(mi)
	_card.rotation = Vector3(0.25, randf() * TAU, 0.15)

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
	Sfx.play("clang", -10.0, 1.8)
	Sfx.play_at("page", global_position, 4.0, 1.5)
	FX.ring(global_position, 1.4, FX.WHITE, FX.GOLD, 0.2, true)
	FX.hitstop(0.05)

func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0 or not is_instance_valid(boss):
		queue_free()
		return
	_card.rotate_y(24.0 * delta)
	if _back:
		var to := boss.aim_point() - global_position
		velocity = to.normalized() * RETURN
		if to.length() < 1.8 or boss.mode != Conductor.Mode.FIGHT:
			FX.impact(global_position, velocity.normalized(), true, false)
			boss.sting(2)
			queue_free()
			return
	else:
		var p := boss.player()
		if p and not p.dead:
			var off := global_position.distance_to(p.global_position + Vector3.UP * 0.9)
			if off < 0.95 and p.take_hit(global_position - velocity.normalized()):
				_tear()
				return
			if off < 2.2:
				p.near_miss()
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + velocity * delta * 1.5, 1))
		if hit:
			_tear()
			return
	global_position += velocity * delta

func _tear() -> void:
	Sfx.play_at("page", global_position, 0.0, 1.3)
	FX.burst(global_position, FX.BONE, 8, 5.0, 0.16, FX.Shape.PUFF, -9.0)
	queue_free()
