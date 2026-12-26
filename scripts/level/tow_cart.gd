@tool
class_name TowCart
extends AnimatableBody3D
## No engine, no brakes, and nobody to push. Stand on it, hook something up ahead
## and hold on: the winch hauls him in, cart and all. It runs along its own Z,
## from where it stands to `track` meters toward -Z. Gates in the way stop it.

@export var size := Vector3(5, 0.8, 5)
@export var color := Color("bd7446")
@export var track := 40.0
## How hard the winch pulls it, and how fast it loses speed again.
@export var pull := 16.0
@export var drag := 3.0
@export var fastest := 15.0
## Rolls back by itself when he's been off it this long. 0: stays.
@export var home_after := 5.0

var at := 0.0
var speed := 0.0
var _home := Vector3.ZERO
var _away := 0.0
## A lock on the canal lifts it.
var lift := 0.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	Block.build(self, size, color)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			CityKit.box(self, Vector3(0.3, 1.0, 0.3), Vector3(x * (size.x * 0.5 - 0.2), size.y * 0.5 + 0.4, z * (size.z * 0.5 - 0.2)), CityKit.paint(CityKit.HOT, 0.4))
	if Engine.is_editor_hint():
		return
	_home = position
	add_to_group("tow")

func carries(p: Player) -> bool:
	var l := to_local(p.global_position)
	return absf(l.x) < size.x * 0.5 + 0.3 and absf(l.z) < size.z * 0.5 + 0.3 and l.y > 0.0 and l.y < size.y * 0.5 + 0.8 and p.is_on_floor()

## Hauls it toward the hook. False once it's there.
func tow(hook: Vector3, delta: float) -> bool:
	var along := (hook - global_position).dot(-global_basis.z.normalized())
	if absf(along) < 1.5:
		return false
	speed = clampf(speed + signf(along) * (pull + drag) * delta, -fastest, fastest)
	return true

func _blocked(step: float) -> bool:
	# Feelers at the front corners, a bit above the deck.
	var ahead := -global_basis.z.normalized() * signf(step)
	for x: float in [-0.42, 0.0, 0.42]:
		var from := global_position + global_basis.x.normalized() * size.x * x + Vector3.UP * 1.2
		var q := PhysicsRayQueryParameters3D.create(from, from + ahead * (size.z * 0.5 + absf(step) + 0.1), 1, [get_rid()])
		q.hit_from_inside = false
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit and not hit.collider is Player:
			return true
	return false

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var p := CityKit.hero(self)
	var on := p != null and carries(p)
	_away = 0.0 if on or p == null or not p.is_on_floor() else _away + delta
	if home_after > 0.0 and _away > home_after and at > 0.05:
		speed = -7.0
	var step := speed * delta
	if absf(speed) > 0.01 and _blocked(step):
		if absf(speed) > 3.0:
			Sfx.play_at("clang", global_position, -2.0, 0.8)
			FX.shake(0.2)
		speed = -speed * 0.2 if absf(speed) > 3.0 else 0.0
		step = 0.0
	at += step
	if at < 0.0 or at > track:
		at = clampf(at, 0.0, track)
		if absf(speed) > 3.0:
			Sfx.play_at("clang", global_position, -2.0, 0.8)
		speed = 0.0
	speed = move_toward(speed, 0.0, drag * delta)
	position = _home - basis.z.normalized() * at + Vector3.UP * lift
