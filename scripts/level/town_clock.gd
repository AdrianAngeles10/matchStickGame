@tool
class_name TownClock
extends PuzzleSwitch
## A clock face with hands. Each of its switches moves it on by so many minutes
## whenever it flips. Turns on when it shows the right time. Without switches it
## just hangs there (a clue). It looks toward +Z.

## Minutes past twelve, 0 to 719.
@export var minutes := 0
@export var goal := 220
@export var radius := 3.0
@export var switches: Array[NodePath] = []
@export var steps: PackedInt32Array = [45, 20]

var _hour: Node3D
var _minute: Node3D
var _rim: ShaderMaterial

func _ready() -> void:
	var turn := Basis(Vector3.RIGHT, PI * 0.5)
	_rim = CityKit.paint(Color("bd7446"), 0.3)
	CityKit.disc(self, radius * 1.1, 0.3, Vector3(0, 0, -0.1), _rim).basis = turn
	CityKit.disc(self, radius, 0.3, Vector3.ZERO, CityKit.paint(CityKit.BONE, 0.45)).basis = turn
	var ink := CityKit.paint(CityKit.INK, 0.0)
	for i in 12:
		var a := i * TAU / 12.0
		var long := 0.26 if i % 3 == 0 else 0.14
		var m := CityKit.box(self, Vector3(radius * 0.06, radius * long, 0.1), Vector3(sin(a), cos(a), 0) * radius * (0.92 - long * 0.5) + Vector3(0, 0, 0.17), ink)
		m.rotation.z = -a
	_hour = Node3D.new()
	_minute = Node3D.new()
	add_child(_hour)
	add_child(_minute)
	CityKit.box(_hour, Vector3(radius * 0.12, radius * 0.56, 0.12), Vector3(0, radius * 0.24, 0.24), ink)
	CityKit.box(_minute, Vector3(radius * 0.07, radius * 0.86, 0.12), Vector3(0, radius * 0.38, 0.34), CityKit.paint(CityKit.RED, 0.3))
	_turn(0.0)
	if Engine.is_editor_hint():
		return
	for i in switches.size():
		(get_node(switches[i]) as PuzzleSwitch).changed.connect(func(_on: bool) -> void: _move(steps[i]))

func _turn(seconds: float) -> void:
	var h := -minutes / 720.0 * TAU
	var m := -minutes / 60.0 * TAU
	if seconds <= 0.0:
		_hour.rotation.z = h
		_minute.rotation.z = m
		return
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_hour, "rotation:z", h, seconds)
	tw.tween_property(_minute, "rotation:z", m, seconds)

func _move(by: int) -> void:
	if active:
		return
	minutes += by
	_turn(0.5)
	# Keeps counting up so the hands never spin backwards.
	Sfx.play("flick", 2.0, 0.7)
	if minutes % 720 == goal:
		await get_tree().create_timer(0.6, false).timeout
		if minutes % 720 != goal:
			return
		set_active(true)
		CityKit.repaint(_rim, CityKit.HOT, 0.9)
		for i in 3:
			Sfx.play("bell", 2.0, 0.75, 0.0)
			await get_tree().create_timer(0.35, false).timeout
