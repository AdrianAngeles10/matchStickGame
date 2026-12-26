class_name ScaleSack
extends Node3D
## A sack over the MarketScales. The number on it is what it weighs.

signal dropped(s: ScaleSack)

var weight := 1
var down := false
var falling := false
## Where it lies in the pan.
var rest := Vector3.ZERO
var _home := Vector3.ZERO
var _speed := 0.0
var _rope: MeshInstance3D
var _ring_y := 1.5

func _ready() -> void:
	_home = position
	var big := 0.75 + weight * 0.07
	CityKit.disc(self, big, big * 1.7, Vector3.ZERO, CityKit.paint(Color("c08a55"), 0.25))
	_rope = CityKit.disc(self, 0.1, 5.0, Vector3(0, big + 2.4, 0), CityKit.paint(Color("e8b06c"), 0.5))
	var l := CityKit.text(self, str(weight), 270, Vector3(0, 0, big + 0.05))
	l.no_depth_test = false
	CityKit.hoop(_rope, 0.55, Vector3(0, -1.7, 0), CityKit.paint(CityKit.RED, 0.6), 0.15)
	_ring_y = big + 0.7
	add_to_group("hookable")

func hook_point() -> Vector3:
	return global_position + Vector3.UP * _ring_y

func hook_size() -> float:
	return 0.9

func wants_hook() -> bool:
	return not down

func on_yank(_p: Player, _way: Vector3) -> void:
	if down:
		return
	down = true
	falling = true
	_speed = 0.0
	_rope.visible = false
	Sfx.play_at("shink", global_position, 0.0, 0.7)
	FX.burst(hook_point(), Color("e8b06c"), 8, 5.0, 0.15, FX.Shape.PUFF, 9.0)

func land(pan: Node3D) -> void:
	falling = false
	rest = pan.to_local(global_position)
	rest.y = 0.9
	FX.dust(global_position, 8, 4.0)
	dropped.emit(self)

func hang() -> void:
	down = false
	falling = false
	_rope.visible = true
	position = _home

func _physics_process(delta: float) -> void:
	if falling:
		_speed += 50.0 * delta
		position.y -= _speed * delta
