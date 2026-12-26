@tool
class_name ZipLine
extends Node3D
## A washing line to slide down. E grabs the hook at this end, Space lets go early.
## The node is where he stands to grab it.

## The far end, seen from here: where his feet end up.
@export var to := Vector3(0, -10, -40)
@export var speed := 21.0
@export var hook := 3.2
@export var words := "Grab"

var _k := -1.0
var _p: Player
var _far := 1.0
var _handle: Node3D
var _pace := 0.0

func _ready() -> void:
	var line := CityKit.paint(Color("e8b06c"), 0.4)
	var a := Vector3(0, hook, 0)
	var b := to + Vector3(0, hook, 0)
	var mid := (a + b) * 0.5 + Vector3.DOWN * 0.6
	CityKit.rod(self, 0.07, a, mid, line)
	CityKit.rod(self, 0.07, mid, b, line)
	var post := CityKit.paint(Color("50588f"), 0.12)
	CityKit.disc(self, 0.18, hook + 0.6, a - Vector3(0, (hook - 0.6) * 0.5, 0) + Vector3(1.1, 0, 0), post)
	CityKit.box(self, Vector3(1.4, 0.2, 0.2), Vector3(0.5, hook + 0.2, 0), post)
	_handle = Node3D.new()
	add_child(_handle)
	_handle.position = a
	CityKit.box(_handle, Vector3(0.9, 0.14, 0.14), Vector3(0, -0.7, 0), CityKit.paint(CityKit.HOT, 0.6))
	CityKit.box(_handle, Vector3(0.12, 0.7, 0.12), Vector3(0, -0.35, 0), CityKit.paint(CityKit.HOT, 0.6))
	_far = to.length()
	if not Engine.is_editor_hint():
		add_to_group("usable")

func use_spot(_who: Player) -> Vector3:
	return global_position + Vector3.UP if _k < 0.0 else Vector3.INF

func use_word() -> String:
	return words

func use(p: Player) -> void:
	_p = p
	_k = 0.0
	_pace = 4.0
	p.held = true
	p.velocity = Vector3.ZERO
	Sfx.play("shink", 0.0, 1.2)
	Sfx.play("skid", -4.0, 1.7)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _k < 0.0:
		return
	if not is_instance_valid(_p) or _p.dead:
		_k = -1.0
		return
	_pace = move_toward(_pace, speed, 26.0 * delta)
	_k = minf(_k + _pace * delta / _far, 1.0)
	var way := global_basis * to
	var at := global_position + way * _k + Vector3.DOWN * sin(_k * PI) * 0.6
	_p.global_position = at
	_p.velocity = Vector3.ZERO
	_p.facing = Vector3(way.x, 0, way.z).normalized()
	_p.visual.rotation.y = atan2(-_p.facing.x, -_p.facing.z)
	_handle.global_position = at + Vector3.UP * hook
	if fmod(_k * _far, 1.2) < _pace * delta:
		FX.sparks(_handle.global_position, -way.normalized(), FX.GOLD, 3, 6.0, 40.0)
	if _k >= 1.0 or (_k > 0.08 and Input.is_action_just_pressed("jump")):
		var early := _k < 1.0
		_p.held = false
		_p.velocity = way.normalized() * _pace * 0.7 + Vector3.UP * (13.0 if early else 5.0)
		_p.velocity.y = 13.0 if early else 5.0
		_p._air_jump = true
		_p._air_dash = true
		_k = -1.0
		_handle.create_tween().tween_property(_handle, "position", Vector3(0, hook, 0), 1.2)
