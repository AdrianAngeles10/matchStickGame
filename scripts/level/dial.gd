@tool
class_name Dial
extends Node3D
## A number wheel. The interact button turns it one further. Belongs to a DialLock.

@export var value := 1
@export var top := 6
@export var letter := "A"

signal turned

var locked := false
var _wheel: Node3D
var _label: Label3D
var _wait := 0.0

func _ready() -> void:
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	solid.add_to_group("no_climb")
	add_child(solid)
	Block.build(solid, Vector3(1.6, 1.0, 1.0), Color("50588f"), false, Vector3(0, 0.5, 0))
	Block.dress(solid, preload("res://models/train/dial_base.glb"))
	_wheel = Node3D.new()
	_wheel.position.y = 1.85
	add_child(_wheel)
	Block.fit(_wheel, preload("res://models/train/dial_wheel.glb"))
	_label = _text(str(value), 150, Vector3(0, 1.85, 0.3), Color("ffd766"))
	_text(letter, 90, Vector3(0, 0.5, 0.56), Color("f7e3b4"))
	if not Engine.is_editor_hint():
		add_to_group("usable")

func _text(t: String, big: int, at: Vector3, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://ui/fonts/caveat_brush.woff2")
	l.font_size = big
	l.outline_size = 20
	l.pixel_size = 0.0085
	l.modulate = c
	l.outline_modulate = Color("140d22")
	l.position = at
	add_child(l)
	return l

func use_spot(_p: Player) -> Vector3:
	return Vector3.INF if locked else global_position + Vector3.UP * 1.4

func use_word() -> String:
	return "Turn"

func use(_p: Player) -> void:
	if _wait > 0.0 or locked:
		return
	_wait = 0.12
	value = value % top + 1
	_label.text = str(value)
	_wheel.create_tween().tween_property(_wheel, "rotation:z", _wheel.rotation.z - TAU / 6.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play_at("flick", global_position, 2.0, 0.8 + value * 0.06)
	turned.emit()

func _physics_process(delta: float) -> void:
	_wait -= delta
