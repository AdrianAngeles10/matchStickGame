@tool
class_name Waterfall
extends Area3D
## A sheet of water that switches on and off. Crossing it while it's running
## puts you out. A few drips warn you before it starts.

@export var size := Vector3(1, 9, 10)
@export var seconds_on := 1.5
@export var seconds_off := 1.7
@export var offset := 0.0

var running := false
var _clock := 0.0
var _mesh: MeshInstance3D
var _drip := 0.0

func _ready() -> void:
	add_to_group("waterfall")
	_mesh = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(size.x * 0.4, size.y, size.z)
	_mesh.mesh = b
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/water.gdshader")
	m.set_shader_parameter("sheet", true)
	_mesh.material_override = m
	_mesh.position.y = size.y * 0.5
	add_child(_mesh)
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	cs.position.y = size.y * 0.5
	add_child(cs)
	collision_layer = 0
	collision_mask = 2
	_clock = offset

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock = fmod(_clock + delta, seconds_on + seconds_off)
	var was := running
	running = _clock >= seconds_off
	_mesh.visible = running
	if running and not was:
		Sfx.play_at("fizzle", global_position + Vector3.UP, -8.0, 0.6)
	if not running and _clock > seconds_off - 0.6:
		_drip -= delta
		if _drip <= 0.0:
			_drip = 0.05
			var side := randf_range(-0.5, 0.5) * size.z
			FX.burst(to_global(Vector3(0, size.y * 0.8, side)), FX.DUSK, 1, 1.0, 0.16, FX.Shape.DROP, -30.0)
	if running:
		for b in get_overlapping_bodies():
			if b is Player and b.flame > 0:
				b.douse()
				FX.splash(b.global_position + Vector3.UP, 20, 7.0)

## Seconds until it next starts running. Used by the playtest bot.
func time_left_dry() -> float:
	return maxf(seconds_off - _clock, 0.0)
