@tool
class_name Vent
extends Area3D
## Hot air that carries you up. Off and on by itself, or run by switches.
## Your double jump and dash come back once when you enter it.

@export var size := Vector3(5, 14, 5)
@export var power := 17.0
## Zero seconds off: always blowing.
@export var seconds_on := 2.0
@export var seconds_off := 0.0
@export var offset := 0.0
@export var inputs: Array[NodePath] = []
## On: blows while its inputs are off.
@export var inverted := false

var blowing := true
var _clock := 0.0
var _allowed := true
var _air: CPUParticles3D
var _column: MeshInstance3D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	Block.fit(self, preload("res://models/works/grate.glb"), Vector3(size.x / 6.0, 1, size.z / 6.0))
	_column = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(size.x * 0.86, size.y, size.z * 0.86)
	_column.mesh = b
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/level/vent.gdshader")
	m.set_shader_parameter("tall", size.y)
	_column.material_override = m
	_column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_column.position.y = size.y * 0.5
	add_child(_column)
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position.y = size.y * 0.5
	add_child(cs)
	if Engine.is_editor_hint():
		return
	_air = FX.sprite_particles(FX.Shape.PUFF, FX.ROSE, 14, 0.3, size.y / 13.0)
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(size.x * 0.4, 0.1, size.z * 0.4)
	_air.direction = Vector3.UP
	_air.spread = 3.0
	_air.gravity = Vector3.ZERO
	_air.initial_velocity_min = 11.0
	_air.initial_velocity_max = 15.0
	add_child(_air)
	_clock = offset
	if not inputs.is_empty():
		_allowed = false
		PuzzleSwitch.listen(self, inputs, false, func(state: bool) -> void:
			var on := state != inverted
			if on and not _allowed: Sfx.play_at("gust", global_position, 0.0)
			_allowed = on)

## Makes the column taller or shorter while the game runs.
func stretch(tall: float) -> void:
	size.y = tall
	(_column.mesh as BoxMesh).size.y = tall
	(_column.material_override as ShaderMaterial).set_shader_parameter("tall", tall)
	_column.position.y = tall * 0.5
	for c in get_children():
		if c is CollisionShape3D:
			((c as CollisionShape3D).shape as BoxShape3D).size.y = tall
			(c as CollisionShape3D).position.y = tall * 0.5
	if _air:
		_air.lifetime = maxf(tall / 13.0, 0.2)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var was := blowing
	if seconds_off > 0.0:
		_clock = fmod(_clock + delta, seconds_on + seconds_off)
		blowing = _allowed and _clock < seconds_on
	else:
		blowing = _allowed
	_column.visible = blowing
	_air.emitting = blowing
	if blowing and not was and seconds_off > 0.0:
		Sfx.play_at("fizzle", global_position, -8.0, 0.5)
	if not blowing:
		return
	for b in get_overlapping_bodies():
		if b is Player and not b.held:
			b.lift(power, clampf((global_position.y + size.y - b.global_position.y) / 3.0, 0.0, 1.0), delta)

func time_left_on() -> float:
	return seconds_on - _clock
