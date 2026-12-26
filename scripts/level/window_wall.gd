@tool
class_name WindowWall
extends Node3D
## Windows on a house front, some with somebody still awake behind them. The node
## is the middle of the wall, which looks toward +Z.

@export var columns := 4
@export var floors := 3
## Which ones are lit, counted from the top left.
@export var lit: PackedInt32Array = []
@export var pitch := Vector2(3.2, 3.6)
@export var window := Vector2(1.7, 2.2)
## Once these are on, every window lights up.
@export var inputs: Array[NodePath] = []

var _lit: MultiMeshInstance3D
var _dark: MultiMeshInstance3D
var _order: PackedInt32Array = []

func _ready() -> void:
	_dark = _panes(CityKit.paint(Color("1c1a38"), 0.1))
	_lit = _panes(CityKit.paint(Color("ffc64a"), 0.95))
	for i in columns * floors:
		if not i in lit:
			_order.append(i)
	_show(0)
	if not Engine.is_editor_hint() and not inputs.is_empty():
		PuzzleSwitch.listen(self, inputs, false, _wake)

func _panes(paint: ShaderMaterial) -> MultiMeshInstance3D:
	var b := BoxMesh.new()
	b.size = Vector3(window.x, window.y, 0.16)
	b.material = paint
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b
	mm.instance_count = columns * floors
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

## The ones in `lit`, and the first `more` of the others.
func _show(more: int) -> void:
	var a := 0
	var b := 0
	for i in columns * floors:
		var at := Transform3D(Basis.IDENTITY, Vector3((i % columns - (columns - 1) * 0.5) * pitch.x, ((floors - 1) * 0.5 - floorf(float(i) / columns)) * pitch.y, 0.06))
		if i in lit or _order.find(i) in range(more):
			_lit.multimesh.set_instance_transform(a, at)
			a += 1
		else:
			_dark.multimesh.set_instance_transform(b, at)
			b += 1
	_lit.multimesh.visible_instance_count = a
	_dark.multimesh.visible_instance_count = b

func _wake(on: bool) -> void:
	if not on:
		return
	await get_tree().create_timer(randf_range(0.2, 2.2), false).timeout
	for i in _order.size():
		_show(i + 1)
		await get_tree().create_timer(randf_range(0.03, 0.2), false).timeout
