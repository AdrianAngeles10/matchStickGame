class_name DarkZone
extends Node3D
## Lights out. Only lamps and your own flame are left while you're in here.

@export var size := Vector3(20, 14, 60)
@export var ambient := 0.06
## How dark the painted walls get (Level has the usual one).
@export var pitch := 1.12

var _in := false
var _normal := Vector2(-1, -1)
var _tween: Tween
var _dark := 0.85

func _physics_process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var l := to_local(p.global_position)
	var now := absf(l.x) < size.x * 0.5 and absf(l.z) < size.z * 0.5 and l.y > -3.0 and l.y < size.y
	if now == _in:
		return
	_in = now
	var level := get_tree().get_first_node_in_group("level") as Level
	var env: Environment = level.get_node("Environment").environment
	var sun := level.get_node("Sun") as DirectionalLight3D
	if _normal.x < 0.0:
		_dark = level.dark
		_normal = Vector2(env.ambient_light_energy, sun.light_energy)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(env, "ambient_light_energy", _normal.x * ambient if now else _normal.x, 0.7)
	# The painted walls keep their own time of day.
	_tween.tween_method(level._set_dark, _dark, pitch if now else level.dark, 0.7)
	_dark = pitch if now else level.dark
	_tween.tween_property(sun, "light_energy", 0.0 if now else _normal.y, 0.7)
