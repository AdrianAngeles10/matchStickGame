@tool
class_name LightBlock
extends StaticBody3D
## Only solid while its candles are lit. Otherwise just a faint outline.

@export var size := Vector3(3, 0.6, 3)
@export var inputs: Array[NodePath] = []
@export var any_input := true

var on := false
var _mesh: MeshInstance3D
var _solid: ShaderMaterial
var _ghost: StandardMaterial3D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_mesh = Block.build(self, size, Color("f5932a"))
	if Engine.is_editor_hint():
		return
	_solid = preload("res://models/house/materials/lightstep.tres")
	_ghost = StandardMaterial3D.new()
	_ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost.albedo_color = Color(0.5, 0.58, 0.74, 0.13)
	_apply(false)
	PuzzleSwitch.listen(self, inputs, any_input, _apply)

func _apply(v: bool) -> void:
	if v and not on:
		_mesh.scale = Vector3.ONE * 0.6
		create_tween().tween_property(_mesh, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	on = v
	_mesh.material_override = _solid if v else _ghost
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if v else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	($_Shape as CollisionShape3D).set_deferred("disabled", not v)
