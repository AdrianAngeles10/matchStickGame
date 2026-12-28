@tool
class_name NeonLetter
extends Node3D
## One letter of a NeonSign. A loose one hangs crooked, flickers and has a red ring
## on it: one good tug and it comes off.

signal flipped

const DARK := Color("33284f")

var on := true
var locked := false
var loose := false
var _label: Label3D
var _glow: OmniLight3D
var _ring: Node3D
var _solid: PhysicsBody3D
var _color := Color("ff6a4a")
var _tall := 5.0
var _buzz := 0.0
var _clock := randf() * 9.0
## Way down. Zero: hanging where it belongs.
var _fall := Vector3.ZERO
var _spin := 0.0
var _floor := 0.0
var _falling := false

func setup(letter: String, tall: float, color: Color, burning: bool, can_come_off := false) -> void:
	_tall = tall
	_color = color
	on = burning
	loose = can_come_off
	_label = CityKit.text(self, letter, 256, Vector3.ZERO, color, tall / 200.0)
	_label.outline_size = 40
	_label.double_sided = true
	_glow = OmniLight3D.new()
	_glow.light_color = color
	_glow.omni_range = tall * 2.2
	_glow.position = Vector3(0, 0, 1.6)
	add_child(_glow)
	if loose:
		# Below it on a wire, so you can still read the letter.
		var red := CityKit.paint(CityKit.RED, 0.85)
		_ring = CityKit.hoop(self, _tall * 0.17, Vector3(0, -_tall * 0.74, 0.7), red, 0.17)
		CityKit.rod(_ring, 0.05, Vector3(0, _tall * 0.17, 0), Vector3(0, _tall * 0.44, -0.2), CityKit.paint(CityKit.INK, 0.0))

func _ready() -> void:
	_show()
	if Engine.is_editor_hint():
		return
	_solid = CityKit.solid(self, Vector3(_tall * 0.7, _tall * 0.8, 0.5))
	add_to_group("hookable")

func hook_point() -> Vector3:
	return _ring.global_position if loose else global_position

func hook_size() -> float:
	return _tall * 0.36 if not loose else _tall * 0.3

func wants_hook() -> bool:
	return not locked

func on_yank(_p: Player, _way: Vector3) -> void:
	if locked:
		return
	on = not on
	_buzz = 0.5 if on else 0.0
	Sfx.play_at("shink", global_position, 2.0, 1.4 if on else 0.7)
	FX.sparks(global_position, global_basis.z, FX.GOLD, 26 if loose else 16, 12.0, 80.0)
	if loose:
		_come_off()
	_show()
	flipped.emit()

func _come_off() -> void:
	locked = true
	_falling = true
	_ring.visible = false
	_solid.queue_free()
	_fall = global_basis.z * 5.0 + Vector3.UP * 5.0
	_spin = 2.4
	Sfx.play_at("clang", global_position, 3.0, 0.6)
	FX.shake(0.25)
	var ray := PhysicsRayQueryParameters3D.create(global_position + global_basis.z * 3.0, global_position + global_basis.z * 3.0 + Vector3.DOWN * 40.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	_floor = (hit.position.y if not hit.is_empty() else global_position.y - 30.0) + 0.25

func _show() -> void:
	if _label == null:
		return
	_label.modulate = _color if on else DARK
	_glow.light_energy = 1.6 if on else 0.0

func _process(delta: float) -> void:
	if _falling:
		_drop(delta)
		return
	if loose and on:
		# A bad wire. It rocks on its last screw.
		_clock += delta
		rotation.z = -0.16 + sin(_clock * 2.2) * 0.05
		var dim := sin(_clock * 23.0) * sin(_clock * 7.3) > 0.55
		_glow.light_energy = 0.4 if dim else 1.6
		_label.modulate = _color.darkened(0.45) if dim else _color
		return
	if _buzz <= 0.0:
		return
	_buzz -= delta
	_glow.light_energy = 1.6 if _buzz <= 0.0 or fmod(_buzz * 14.0, 1.0) < 0.5 else 0.2

func _drop(delta: float) -> void:
	_fall.y -= 42.0 * delta
	global_position += _fall * delta
	rotation.x = maxf(rotation.x - _spin * delta, -PI * 0.5)
	if global_position.y > _floor or _fall.y > 0.0:
		return
	global_position.y = _floor
	FX.dust(global_position, 10, 6.0)
	Sfx.play_at("clang", global_position, 2.0, 0.5)
	if _fall.y > -9.0:
		_falling = false
		rotation.x = -PI * 0.5
		return
	_fall = Vector3(_fall.x * 0.4, -_fall.y * 0.24, _fall.z * 0.4)
	_spin = 6.0
