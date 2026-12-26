@tool
class_name ShotTarget
extends PuzzleSwitch
## A bullseye for the pistol. Too far away for the needle. The node is the middle
## of the disc, which looks toward +Z.

@export var radius := 1.1
## Seconds until it swings back. 0: stays hit.
@export var seconds := 0.0
## Every hit flips it: on, off, on.
@export var toggles := false
## Slides there and back.
@export var travel := Vector3.ZERO
@export var travel_seconds := 3.0
## Won't take a hit until these are on.
@export var after: Array[NodePath] = []
@export var color := Color("c8362f")
## Said when you hit it.
@export var words := ""

## Whoever is running a game with it (a gallery, a tune) hears about every hit.
signal struck(t: ShotTarget)

var asleep := false
## Set by a gallery: out of sight, can't be hit.
var down := false: set = _set_down
var _disc: Node3D
var _solid: PhysicsBody3D
var _ring: ShaderMaterial
var _dot: ShaderMaterial
var _left := 0.0
var _clock := 0.0
var _home := Vector3.ZERO
var _tick := 0.0

func _ready() -> void:
	_disc = Node3D.new()
	add_child(_disc)
	var turn := Basis(Vector3.RIGHT, PI * 0.5)
	_ring = CityKit.paint(color, 0.35)
	_dot = CityKit.paint(CityKit.HOT, 0.8)
	for q: Array in [[1.12, 0.16, CityKit.paint(CityKit.INK, 0.0), -0.02], [1.0, 0.18, _ring, 0.0], [0.68, 0.22, CityKit.paint(CityKit.BONE, 0.35), 0.0], [0.34, 0.27, _dot, 0.0]]:
		var d := CityKit.disc(_disc, radius * float(q[0]), q[1], Vector3(0, 0, q[3]), q[2])
		d.basis = turn
	if Engine.is_editor_hint():
		return
	_home = position
	_solid = CityKit.solid(_disc, Vector3(radius * 1.8, radius * 1.8, 0.4), Vector3.ZERO, 1, travel != Vector3.ZERO)
	add_to_group("shootable")
	if not after.is_empty():
		asleep = true
		_show()
		PuzzleSwitch.listen(self, after, false, func(on: bool) -> void:
			asleep = not on
			_show())
	_show()

func _set_down(v: bool) -> void:
	down = v
	if _solid:
		(_solid.get_child(0) as CollisionShape3D).set_deferred("disabled", v)

func shot_center() -> Vector3:
	return global_position

func shot_radius() -> float:
	return radius

func wants_shot() -> bool:
	return not down and not asleep and (toggles or seconds > 0.0 or not active)

func on_shot(_p: Player, _way: Vector3) -> void:
	if down or asleep:
		Sfx.play_at("clang", global_position, -4.0, 1.4)
		return
	Sfx.play("bell", -1.0, 1.5)
	FX.star(global_position, radius * 1.6, FX.WHITE, FX.GOLD, 0.18)
	FX.ring(global_position, radius * 2.4, FX.GOLD, FX.EMBER, 0.3, true)
	_disc.rotation.y = 0.0
	_disc.create_tween().tween_property(_disc, "rotation:y", TAU, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if words != "":
		CityKit.toast(self, words)
	struck.emit(self)
	_left = seconds
	set_active(not active if toggles else true)
	_show()

func _show() -> void:
	if _ring == null:
		return
	CityKit.repaint(_ring, CityKit.HOT if active else (CityKit.DULL if asleep else color), 0.8 if active else 0.35)
	CityKit.repaint(_dot, color if active else (CityKit.DULL if asleep else CityKit.HOT), 0.8)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if travel != Vector3.ZERO:
		_clock += delta
		position = _home + travel * (0.5 - 0.5 * cos(_clock / travel_seconds * PI))
	if active and seconds > 0.0:
		_left -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.5 if _left > 2.0 else 0.2
			Sfx.play("flick", -7.0, 1.6 if _left > 2.0 else 2.1)
		if _left <= 0.0:
			set_active(false)
			_show()
