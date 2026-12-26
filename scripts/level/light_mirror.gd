@tool
class_name LightMirror
extends Node3D
## A mirror on a swivel for a LightBeam. Hook the ring on top and pull: it turns an
## eighth of a turn. The node is the middle of the glass.

## Eighths of a turn it starts with. 0 looks toward +Z, 1 toward the corner
## between +Z and +X, and so on.
@export var start := 0
## Bolted down.
@export var fixed := false
@export var size := 3.4
@export var color := Color("6fb0b8")

var eighth := 0
var _plate: Node3D
var _ring: Node3D

func _ready() -> void:
	eighth = start
	_plate = Node3D.new()
	add_child(_plate)
	CityKit.box(_plate, Vector3(size, size, 0.35), Vector3.ZERO, CityKit.paint(color, 0.3))
	CityKit.box(_plate, Vector3(size * 0.8, size * 0.8, 0.1), Vector3(0, 0, 0.2), CityKit.paint(CityKit.BONE, 0.5))
	CityKit.box(_plate, Vector3(size * 0.8, size * 0.8, 0.1), Vector3(0, 0, -0.2), CityKit.paint(CityKit.BONE, 0.5))
	CityKit.box(self, Vector3(0.4, 0.6, 0.4), Vector3(0, -size * 0.5 - 0.1, 0), CityKit.paint(CityKit.INK, 0.0))
	_plate.rotation.y = eighth * PI * 0.25
	if fixed:
		for x: float in [-1.0, 1.0]:
			CityKit.box(_plate, Vector3(0.4, 0.4, 0.6), Vector3(x * size * 0.42, size * 0.42, 0), CityKit.paint(CityKit.INK, 0.0))
	else:
		_ring = CityKit.hoop(self, 0.55, Vector3(0, size * 0.5 + 0.65, 0), CityKit.paint(CityKit.RED, 0.6), 0.15)
	if Engine.is_editor_hint():
		return
	CityKit.solid(_plate, Vector3(size, size, 0.35), Vector3.ZERO, 1, true)
	if not fixed:
		add_to_group("hookable")

func hook_point() -> Vector3:
	return _ring.global_position

func hook_size() -> float:
	return 0.9

func wants_hook() -> bool:
	return true

func on_yank(_p: Player, _way: Vector3) -> void:
	eighth = (eighth + 1) % 8
	_plate.create_tween().tween_property(_plate, "rotation:y", _plate.rotation.y + PI * 0.25, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play_at("grate_clang", global_position, -4.0, 1.5)

## Where light coming in along `way` goes on to, all straightened out to the nearest
## eighth. Zero: only the edge is toward it.
func bounce(way: Vector3) -> Vector3:
	var in_ := straight(way)
	var turn := eighth * PI * 0.25
	var n := straight(global_basis * Vector3(sin(turn), 0, cos(turn)))
	if in_.dot(n) > 0.0:
		n = -n
	if absf(in_.dot(n)) < 0.1:
		return Vector3.ZERO
	return straight(in_ - n * in_.dot(n) * 2.0)

static func straight(v: Vector3) -> Vector3:
	var a := roundf(atan2(v.x, v.z) / (PI * 0.25)) * PI * 0.25
	return Vector3(sin(a), 0, cos(a))
