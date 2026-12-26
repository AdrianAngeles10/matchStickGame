@tool
class_name HeavyDoor
extends Node3D
## The Conductor's door: two iron leaves on a rail, as tall as he is. They slide
## apart behind the wall. Scenes drag it open and slam it; its inputs open it for good.

## One leaf, as wide as half the doorway.
@export var leaf := Vector3(5.5, 10.8, 0.5)
## Seconds it takes to open by itself.
@export var seconds := 1.8
## Switches that open it.
@export var inputs: Array[NodePath] = []

## How far it's open, 0 to 1. The leaves sit still at both ends.
var open := 0.0
var _leaves: Array[AnimatableBody3D] = []
var _on := false
var _jolt := 0.0
var _clock := 0.0

func _ready() -> void:
	for s: float in [1.0, -1.0]:
		var b := AnimatableBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		b.sync_to_physics = false
		b.add_to_group("no_climb")
		add_child(b)
		Block.build(b, leaf, Color("5a2a48"), false, Vector3(s * leaf.x * 0.5, leaf.y * 0.5, 0))
		Block.dress(b, load("res://models/train/boss_door_%s.glb" % ("r" if s > 0.0 else "l")))
		_leaves.append(b)
	_place()
	if not Engine.is_editor_hint() and not inputs.is_empty():
		PuzzleSwitch.listen(self, inputs, false, _set_on)

func _set_on(on: bool) -> void:
	if not on or _on:
		return
	_on = true
	Sfx.play_at("door_grind", global_position + Vector3.UP * 3.0, -2.0, 1.5)
	FX.shake(0.25)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock += delta
	if _on and open < 1.0:
		open = move_toward(open, 1.0, delta / seconds)
		_place()
	elif _jolt > 0.0:
		_jolt = move_toward(_jolt, 0.0, 1.9 * delta)
		_place()

## Puts the leaves where `k` says, and `drag`s them a little on the way.
func slide(k: float, drag := 0.0) -> void:
	open = clampf(k, 0.0, 1.0)
	_place(drag)

func _place(drag := 0.0) -> void:
	for i in _leaves.size():
		var s := 1.0 if i == 0 else -1.0
		var rattle := _jolt * _jolt * sin(_clock * 71.0 + i * 1.9)
		_leaves[i].position = Vector3(s * (leaf.x * open + absf(rattle) * 0.10), sin(_clock * 57.0 + i) * 0.012 * drag, -rattle * 0.12)
		_leaves[i].rotation = Vector3(rattle * 0.012, 0, sin(_clock * 43.0 + i * 2.0) * 0.0012 * drag)

## Something hits it, or the floor under it. 1 is as hard as it gets.
func rattle(power: float) -> void:
	_jolt = maxf(_jolt, power)

## The inner edge of a leaf at some height: +1 is the one on +X.
func edge(side: float, high: float) -> Vector3:
	return to_global(Vector3(side * leaf.x * open, high, 0))

## Throws it shut in `time` seconds. Awaited by scenes.
func slam_shut(l: Level, time := 0.5) -> void:
	var from := open
	var t := 0.0
	while t < time and not _on:
		t += l.get_physics_process_delta_time()
		slide(from * (1.0 - pow(clampf(t / time, 0.0, 1.0), 2.6)))
		await l.tick()
	if _on:
		return
	slide(0.0)
	rattle(1.0)
	Sfx.play("door_bang", 0.0, 1.0, 0.0)
	FX.shake(0.7)
	for s: float in [-1.0, 1.0]:
		FX.dust(to_global(Vector3(s * 2.6, 0.2, 1.0)), 10, 7.0)
	FX.sparks(to_global(Vector3(0, 5.0, 0.6)), global_basis.z, FX.GOLD, 16, 12.0, 80.0)
