@tool
class_name MothCurtain
extends StaticBody3D
## A wall of sleeping moths. They only part for Ember; any more light and
## they crowd the way.

@export var size := Vector3(8, 6, 1)

var open := false
var _moths: CPUParticles3D
var _veil: MeshInstance3D
var _mat: StandardMaterial3D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_veil = Block.build(self, size, Color("474a86"), false, Vector3(0, size.y * 0.5, 0))
	if Engine.is_editor_hint():
		return
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.17, 0.165, 0.33, 0.8)
	_veil.material_override = _mat
	_moths = FX.sprite_particles(FX.Shape.PUFF, FX.DUSK, 130, 0.42, 1.1)
	_moths.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_moths.emission_box_extents = Vector3(size.x * 0.5, size.y * 0.5, size.z * 0.5)
	_moths.position.y = size.y * 0.5
	_moths.gravity = Vector3.ZERO
	_moths.spread = 180.0
	_moths.initial_velocity_max = 1.6
	add_child(_moths)
	var s := Sfx.make_loop_3d("moth_flutter", self, -2.0)
	s.play()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var let_by := p.flame == 0
	if let_by != open:
		# Never close on top of the player.
		var l := to_local(p.global_position)
		if let_by or absf(l.z) > size.z * 0.5 + 0.8 or absf(l.x) > size.x * 0.5 + 0.8:
			open = let_by
			($_Shape as CollisionShape3D).set_deferred("disabled", open)
			_moths.emitting = not open
	_mat.albedo_color.a = move_toward(_mat.albedo_color.a, 0.08 if open else 0.8, 2.0 * delta)
