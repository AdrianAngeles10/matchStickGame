@tool
class_name Mover
extends AnimatableBody3D
## A block that moves when its inputs are on: doors, bridges, lifts.

@export var size := Vector3(6, 6, 1): set = _set_size
@export var color := Color("7a3b45"): set = _set_color
## Where the block sits relative to the point it turns around.
@export var block_offset := Vector3.ZERO: set = _set_offset
## Model shown instead of the plain box, made for a box of `skin_size`.
@export var skin: PackedScene
@export var skin_size := Vector3(6, 6, 0.8)
## On if the model stands on its origin (doors), off if it is centered on it.
@export var skin_stands := false
## On: too slick to wall jump off.
@export var slippery := false
@export_group("When on")
@export var move := Vector3(0, 6, 0)
@export var turn_degrees := Vector3.ZERO
@export var seconds := 1.0
## Goes back and forth for as long as it's on (platforms).
@export var back_and_forth := false
## Seconds it waits at each end before moving again.
@export var rest := 0.0
## 0..1, so several platforms don't move in step.
@export var phase := 0.0
@export_group("Inputs")
## Switches that control it. Empty means always on.
@export var inputs: Array[NodePath] = []
@export var any_input := false
## Once on, stays on.
@export var latch := true

var on := false
var _k := 0.0
var _clock := 0.0
var _start: Transform3D

func _set_size(v: Vector3) -> void:
	size = v
	if is_node_ready(): Block.build(self, size, color, false, block_offset)
func _set_color(v: Color) -> void:
	color = v
	if is_node_ready(): Block.build(self, size, color, false, block_offset)
func _set_offset(v: Vector3) -> void:
	block_offset = v
	if is_node_ready(): Block.build(self, size, color, false, block_offset)

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	Block.build(self, size, color, false, block_offset)
	if slippery:
		add_to_group("no_climb")
	if skin:
		# A doorway along z gets the same door, turned sideways.
		var side := size.z > size.x + 0.1 and skin_size.x > skin_size.z + 0.1
		var fit := Vector3(size.z if side else size.x, size.y, size.x if side else size.z) / skin_size
		var foot := block_offset + (Vector3.DOWN * size.y * 0.5 if skin_stands else Vector3.ZERO)
		Block.dress(self, skin, foot, PI * 0.5 if side else 0.0, fit)
	if Engine.is_editor_hint():
		return
	_start = transform
	_clock = phase * seconds * 2.0
	if inputs.is_empty():
		on = true
		_k = 0.0 if back_and_forth else 1.0
	else:
		PuzzleSwitch.listen(self, inputs, any_input, _set_on)

func _set_on(v: bool) -> void:
	if v == on or (latch and on):
		return
	on = v
	if not back_and_forth:
		Sfx.play_at("slam", global_position, -6.0, 0.6)
		FX.shake(0.25)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if back_and_forth:
		if not on:
			return
		# A lift coming down waits for whoever is under it.
		if move.y != 0.0 and _going_down() and _someone_under():
			return
		_clock += delta
		_k = 0.5 - 0.5 * cos(_swing() * PI)
	else:
		var goal := 1.0 if on else 0.0
		if is_equal_approx(_k, goal):
			return
		_k = move_toward(_k, goal, delta / maxf(seconds, 0.01))
	var e := _k if back_and_forth else smoothstep(0.0, 1.0, _k)
	var turn := Basis.from_euler(turn_degrees * e * PI / 180.0)
	transform = Transform3D(_start.basis * turn, _start.origin + move * e)

## 0..1 on the way out, 1..2 on the way back.
func _swing() -> float:
	var t := fmod(_clock, 2.0 * (seconds + rest))
	if t < seconds + rest:
		return clampf((t - rest) / seconds, 0.0, 1.0)
	return 1.0 + clampf((t - seconds - 2.0 * rest) / seconds, 0.0, 1.0)

func _going_down() -> bool:
	return sin(_swing() * PI) * signf(move.y) < 0.0

func _someone_under() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return false
	var l := to_local(p.global_position) - block_offset
	return absf(l.x) < size.x * 0.5 + 0.4 and absf(l.z) < size.z * 0.5 + 0.4 and l.y < -size.y * 0.5 and l.y > -size.y * 0.5 - 2.6
