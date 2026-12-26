@tool
class_name NeonLetter
extends Node3D
## One letter of a NeonSign.

signal flipped

var on := true
var locked := false
var _label: Label3D
var _glow: OmniLight3D
var _color := Color("ff6a4a")
var _tall := 5.0
var _buzz := 0.0

func setup(letter: String, tall: float, color: Color, burning: bool) -> void:
	_tall = tall
	_color = color
	on = burning
	_label = CityKit.text(self, letter, 256, Vector3.ZERO, color, tall / 200.0)
	_label.outline_size = 40
	_label.double_sided = true
	_glow = OmniLight3D.new()
	_glow.light_color = color
	_glow.omni_range = tall * 2.2
	_glow.position = Vector3(0, 0, 1.6)
	add_child(_glow)

func _ready() -> void:
	_show()
	if Engine.is_editor_hint():
		return
	CityKit.solid(self, Vector3(_tall * 0.7, _tall * 0.8, 0.5))
	add_to_group("hookable")

func hook_point() -> Vector3:
	return global_position

func hook_size() -> float:
	return _tall * 0.36

func wants_hook() -> bool:
	return not locked

func on_yank(_p: Player, _way: Vector3) -> void:
	if locked:
		return
	on = not on
	_buzz = 0.5 if on else 0.0
	Sfx.play_at("shink", global_position, 2.0, 1.4 if on else 0.7)
	FX.sparks(global_position, global_basis.z, FX.GOLD, 16, 12.0, 80.0)
	_show()
	flipped.emit()

func _show() -> void:
	if _label == null:
		return
	_label.modulate = _color if on else Color("33284f")
	_glow.light_energy = 1.6 if on else 0.0

func _process(delta: float) -> void:
	if _buzz <= 0.0:
		return
	_buzz -= delta
	_glow.light_energy = 1.6 if _buzz <= 0.0 or fmod(_buzz * 14.0, 1.0) < 0.5 else 0.2
