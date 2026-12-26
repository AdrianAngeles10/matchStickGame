@tool
class_name Valve
extends PuzzleSwitch
## Hit the wheel to turn it on, hit it again to turn it off.

## Seconds until it turns itself back off. 0 = stays.
@export var seconds := 0.0
## Other valves on the same pipe. They always agree with this one.
@export var linked: Array[NodePath] = []

var body_radius := 0.8
var _wheel: Node3D
var _paint: ShaderMaterial
var _left := 0.0
var _tick := 0.0
var _wait := 0.0

func _ready() -> void:
	Block.fit(self, preload("res://models/works/valve_post.glb"))
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://shaders/flat_toon.gdshader")
	_wheel = Node3D.new()
	_wheel.position.y = 1.6
	_wheel.rotation.x = 0.5
	add_child(_wheel)
	# One plain color, so you can tell from afar whether it's on.
	for mi in Block.fit(_wheel, preload("res://models/works/valve_wheel.glb"), Vector3.ONE * 1.12).find_children("*", "MeshInstance3D", true, false) + [_wheel.get_child(0)]:
		if mi is MeshInstance3D:
			mi.material_override = _paint
	_show()
	if Engine.is_editor_hint():
		return
	add_to_group("hittable")
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	var cs := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.45
	s.height = 1.7
	cs.shape = s
	cs.position.y = 0.85
	solid.add_child(cs)
	solid.add_to_group("no_climb")
	add_child(solid)

func _show() -> void:
	_paint.set_shader_parameter("color", Color("f5932a") if active else Color("a03038"))
	_paint.set_shader_parameter("glow", 0.6 if active else 0.1)

func hit_center() -> Vector3:
	return global_position + Vector3.UP * 1.2

func wants_hit() -> bool:
	return true

func on_player_hit(_p: Player) -> void:
	# Fast combos hit many times: count them as one.
	if _wait > 0.0:
		return
	_wait = 0.35
	# A timed one starts over instead of shutting off.
	turn(true if seconds > 0.0 else not active)
	for path in linked:
		var v := get_node_or_null(path) as Valve
		if v:
			v.turn(active)

func turn(on: bool) -> void:
	if on and seconds > 0.0:
		_left = seconds
	_wheel.create_tween().tween_property(_wheel, "rotation:y", _wheel.rotation.y + (PI if on else -PI), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play_at("clang", global_position, -8.0, 1.5)
	set_active(on)
	_show()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_wait -= delta
	if not active or seconds <= 0.0:
		return
	_left -= delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5 if _left > 3.0 else 0.2
		_wheel.rotation.y -= 0.25
		# Not positional: you hear the clock however far you've run.
		Sfx.play("flick", -7.0, 1.6 if _left > 3.0 else 2.1)
	if _left <= 0.0:
		turn(false)
		for path in linked:
			var v := get_node_or_null(path) as Valve
			if v:
				v.turn(false)
