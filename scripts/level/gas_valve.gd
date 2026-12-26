@tool
class_name GasValve
extends PuzzleSwitch
## A valve you turn with E. Colored like the rings on the pipes it works.

@export var color := Color("e2574c")
@export var starts_on := false
var _wheel: Node3D
var _wait := 0.0

func _ready() -> void:
	active = starts_on
	CityKit.box(self, Vector3(0.6, 1.4, 0.6), Vector3(0, 0.7, 0), CityKit.paint(Color("50588f"), 0.15))
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, 1.75, 0.2)
	add_child(_wheel)
	var m := CityKit.paint(color, 0.6)
	for i in 8:
		var a := i * TAU / 8.0
		var b := (i + 1) * TAU / 8.0
		CityKit.rod(_wheel, 0.11, Vector3(sin(a), cos(a), 0) * 0.75, Vector3(sin(b), cos(b), 0) * 0.75, m)
	CityKit.box(_wheel, Vector3(0.16, 1.4, 0.16), Vector3.ZERO, m)
	_wheel.rotation.z = PI * 0.5 if active else 0.0
	if Engine.is_editor_hint():
		return
	CityKit.solid(self, Vector3(0.7, 1.6, 0.7), Vector3(0, 0.8, 0))
	add_to_group("usable")

func use_spot(_p: Player) -> Vector3:
	return global_position + Vector3.UP * 1.3

func use_word() -> String:
	return "Turn"

func use(_p: Player) -> void:
	if _wait > 0.0:
		return
	_wait = 0.3
	set_active(not active)
	_wheel.create_tween().tween_property(_wheel, "rotation:z", PI * 0.5 if active else 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play_at("clang", global_position, -6.0, 1.4)
	Sfx.play_at("fizzle", global_position, -10.0, 0.6)

func _physics_process(delta: float) -> void:
	_wait -= delta
