@tool
class_name SteelPlate
extends Node3D
## A thick steel plate on a swivel. Bullets bounce off it. Its knob (E) turns it
## an eighth of a turn. The node is the middle of the plate.

## Eighths of a turn it starts with. 0 looks toward +Z, 1 toward the corner
## between +Z and +X, and so on.
@export var start := 0
## Bolted down.
@export var fixed := false
## Where its knob is, seen from here.
@export var knob := Vector3(0, -1.2, 5)
@export var size := 3.4
@export var color := Color("6fb0b8")

var eighth := 0
var _plate: Node3D
var _knob: Node3D
var _wait := 0.0

func _ready() -> void:
	eighth = start
	_plate = Node3D.new()
	add_child(_plate)
	CityKit.box(_plate, Vector3(size, size, 0.35), Vector3.ZERO, CityKit.paint(color, 0.3))
	CityKit.box(_plate, Vector3(size * 0.8, size * 0.8, 0.1), Vector3(0, 0, 0.2), CityKit.paint(CityKit.BONE, 0.5))
	CityKit.box(self, Vector3(0.4, 2.4, 0.4), Vector3(0, -size * 0.5 - 1.0, 0), CityKit.paint(CityKit.INK, 0.0))
	_plate.rotation.y = eighth * PI * 0.25
	if not fixed:
		_knob = Node3D.new()
		_knob.position = knob
		add_child(_knob)
		CityKit.box(_knob, Vector3(0.6, 1.2, 0.6), Vector3(0, 0.6, 0), CityKit.paint(Color("50588f"), 0.15))
		CityKit.disc(_knob, 0.62, 0.3, Vector3(0, 1.35, 0), CityKit.paint(color, 0.6))
	if Engine.is_editor_hint():
		return
	CityKit.solid(_plate, Vector3(size, size, 0.35), Vector3.ZERO, 1, true)
	add_to_group("shootable")
	if not fixed:
		add_to_group("usable")

func shot_center() -> Vector3:
	return global_position

func shot_radius() -> float:
	return size * 0.42

func wants_shot() -> bool:
	return true

## Where a shot coming in along `way` goes on to. Both are straightened out to
## the nearest eighth, so a plate always passes it on to the middle of the next.
func bounce(way: Vector3) -> Vector3:
	var in_ := _snap(way)
	var n := _plate.global_basis.z
	n = _snap(n)
	if in_.dot(n) > 0.0:
		n = -n
	if absf(in_.dot(n)) < 0.1:
		return Vector3.ZERO
	return _snap(in_ - n * in_.dot(n) * 2.0)

static func _snap(v: Vector3) -> Vector3:
	var a := roundf(atan2(v.x, v.z) / (PI * 0.25)) * PI * 0.25
	return Vector3(sin(a), 0, cos(a))

func use_spot(_p: Player) -> Vector3:
	return _knob.global_position + Vector3.UP * 1.0

func use_word() -> String:
	return "Turn"

func use(_p: Player) -> void:
	if _wait > 0.0:
		return
	_wait = 0.2
	eighth = (eighth + 1) % 8
	_plate.create_tween().tween_property(_plate, "rotation:y", _plate.rotation.y + PI * 0.25, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play_at("grate_clang", global_position, -4.0, 1.5)

func _physics_process(delta: float) -> void:
	_wait -= delta
