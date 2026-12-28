class_name MatchAura
extends MeshInstance3D
## The fire that stands around a match, so you can always tell where it is. Flat
## colors, and always behind it: his own drawing stays clean.

var _look: ShaderMaterial
var _was := Vector3.INF
var _blow := Vector3.ZERO
## Leans the tips back when it moves this fast.
var drag := 0.045
## How much is left of it at full speed, so it doesn't swallow him.
var at_speed := 1.0
var _full := 1.0
var _now := 1.0

static func put(on: Node3D, at: Vector3, inside: Vector2, size: Vector2, behind := 0.5, strength := 1.0) -> MatchAura:
	var a := MatchAura.new()
	var q := QuadMesh.new()
	q.subdivide_depth = 6
	q.subdivide_width = 1
	a.mesh = q
	a._look = ShaderMaterial.new()
	a._look.shader = preload("res://shaders/match_aura.gdshader")
	a._look.set_shader_parameter("size", size)
	a._look.set_shader_parameter("inside", inside)
	a._look.set_shader_parameter("behind", behind)
	a._look.set_shader_parameter("strength", strength)
	a._full = strength
	a._look.set_shader_parameter("seed", randf() * 40.0)
	a.material_override = a._look
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	a.position = at
	on.add_child(a)
	return a

func colors(rim: Color, mid: Color, core: Color) -> void:
	_look.set_shader_parameter("rim", rim)
	_look.set_shader_parameter("mid", mid)
	_look.set_shader_parameter("core", core)

func _process(delta: float) -> void:
	var now := global_position
	if _was == Vector3.INF or now.distance_to(_was) > 6.0:
		_was = now
	var v := (now - _was) / maxf(delta, 0.001)
	_was = now
	_blow = _blow.lerp((-v * drag).limit_length(1.7 if at_speed >= 1.0 else 0.9), 1.0 - exp(-9.0 * delta))
	if at_speed < 1.0:
		_now = lerpf(_now, lerpf(1.0, at_speed, smoothstep(11.0, 24.0, v.length())), 1.0 - exp(-7.0 * delta))
		_look.set_shader_parameter("strength", _full * _now)
	_look.set_shader_parameter("trail", _blow)
