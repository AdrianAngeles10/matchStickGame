@tool
class_name PowderKeg
extends StaticBody3D
## Hook it and pull its ring. Blows down walls marked "tough", sets off the kegs next to it, and
## throws whoever is too close.

@export var radius := 6.0
@export var damage := 9
## Seconds until there's a new one. 0: there isn't.
@export var back_after := 0.0

const SIZE := Vector3(1.7, 2.1, 1.7)

var gone := false
var _look: Node3D
var _left := 0.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("no_climb")
	_look = Node3D.new()
	add_child(_look)
	CityKit.disc(_look, SIZE.x * 0.5, SIZE.y, Vector3(0, SIZE.y * 0.5, 0), CityKit.paint(Color("a03038"), 0.3))
	for y: float in [0.35, 1.05, 1.75]:
		CityKit.disc(_look, SIZE.x * 0.53, 0.16, Vector3(0, y, 0), CityKit.paint(CityKit.INK, 0.0))
	CityKit.disc(_look, 0.5, 0.1, Vector3(0, SIZE.y + 0.04, 0), CityKit.paint(CityKit.HOT, 0.8))
	CityKit.hoop(_look, 0.5, Vector3(0, SIZE.y + 0.5, 0), CityKit.paint(CityKit.HOT, 0.6), 0.14)
	var cs := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = SIZE.x * 0.5
	s.height = SIZE.y
	cs.shape = s
	cs.position.y = SIZE.y * 0.5
	cs.name = "Shape"
	add_child(cs)
	if not Engine.is_editor_hint():
		add_to_group("hookable")
		add_to_group("keg")

func hook_point() -> Vector3:
	return global_position + global_basis.y * 1.3

func hook_size() -> float:
	return 1.2

func wants_hook() -> bool:
	return not gone

func on_yank(_p: Player, _way: Vector3) -> void:
	blow()

func on_fire() -> void:
	blow()

func blow() -> void:
	if gone:
		return
	gone = true
	_left = back_after
	_look.visible = false
	(get_node("Shape") as CollisionShape3D).set_deferred("disabled", true)
	var at := global_position + Vector3.UP
	Sfx.play("wall_boom", 1.0, 1.25, 0.0)
	Sfx.play_at("slam", at, 4.0, 0.9)
	FX.shake(0.7)
	FX.slam(global_position, radius * 0.7, true)
	FX.ring(at, radius * 1.4, FX.GOLD, FX.RED, 0.35, true)
	for i in 5:
		FX.burst(at + Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-1, 1)), [FX.GOLD, FX.EMBER, FX.RED].pick_random(), 9, 10.0, 0.5, FX.Shape.FLAME, 4.0)
	FX.burst(at, FX.SMOKE, 22, 8.0, 0.7, FX.Shape.PUFF, 3.0)
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		var to := e.global_position - global_position
		if not e.dead and to.length() < radius + e.body_radius:
			to.y = 0.0
			e.take_hit(damage, to.normalized() * 15.0, 13.0, true)
	for w: Node3D in get_tree().get_nodes_in_group("hittable"):
		if w is CrackedWall and (w as CrackedWall).hit_center_for(at).distance_to(at) < radius:
			(w as CrackedWall).blow_up()
	var p := CityKit.hero(self)
	if p and p.global_position.distance_to(global_position) < radius * 0.7:
		p.take_hit(global_position, 2)
	# The next ones go off a moment later, one after the other.
	for k: PowderKeg in get_tree().get_nodes_in_group("keg"):
		if k != self and not k.gone and k.global_position.distance_to(global_position) < radius:
			get_tree().create_timer(0.16, false).timeout.connect(k.blow)

func _physics_process(delta: float) -> void:
	if not gone or _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		gone = false
		_look.visible = true
		(get_node("Shape") as CollisionShape3D).set_deferred("disabled", false)
		FX.dust(global_position, 8, 4.0)
