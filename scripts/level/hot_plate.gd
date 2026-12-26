@tool
class_name HotPlate
extends Area3D
## A stove top. Glows, then flares. Don't be on it.

@export var size := Vector3(5.4, 0.2, 4.2)
@export var seconds_on := 0.8
@export var seconds_off := 2.0
@export var offset := 0.0
@export var damage := 3

const WARN := 0.7

var _clock := 0.0
var _mat: ShaderMaterial
var _fire: CPUParticles3D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 6
	var mi := MeshInstance3D.new()
	mi.mesh = TrainRide.mesh_in("hot_plate")
	mi.scale = Vector3(size.x / 3.8, 1, size.z / 4.2)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/flat_toon.gdshader")
	_mat.set_shader_parameter("color", Color("35234d"))
	mi.material_override = _mat
	add_child(mi)
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(size.x - 0.5, 1.6, size.z - 0.5)
	cs.shape = s
	cs.position.y = 0.8
	add_child(cs)
	_clock = offset
	if Engine.is_editor_hint():
		return
	_fire = FX.fire(16, 0.42, 0.35, 6.0, 0.4)
	_fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fire.emission_box_extents = Vector3(size.x * 0.42, 0.05, size.z * 0.42)
	_fire.emitting = false
	add_child(_fire)

## Safe for this many more seconds (0 while it burns).
func safe_for() -> float:
	return maxf(seconds_off - _clock, 0.0)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock = fposmod(_clock + delta, seconds_off + seconds_on)
	var on := _clock >= seconds_off
	var warm := clampf((_clock - (seconds_off - WARN)) / WARN, 0.0, 1.0) if not on else 1.0
	_mat.set_shader_parameter("color", Color("35234d").lerp(Color("ff6a2a"), warm))
	_mat.set_shader_parameter("glow", warm * (1.0 if on else 0.5))
	if on != _fire.emitting:
		_fire.emitting = on
		if on:
			Sfx.play_at("ignite", global_position, -9.0, 0.7)
	if not on:
		return
	for body in get_overlapping_bodies():
		if body is Player:
			body.take_hit(global_position, damage, false)
		elif body is EnemyBase and not body.dead:
			body.ignite(2.0)
