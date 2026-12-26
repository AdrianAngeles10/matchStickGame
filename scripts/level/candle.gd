@tool
class_name Candle
extends PuzzleSwitch
## Hit it with a burning needle to light it. Ember is too weak.

@export var height := 1.6
@export var radius := 0.35
@export var wax := Color("f3d9ae")
## Seconds until it goes out by itself. 0 = burns forever.
@export var burn_time := 0.0
## Flame size you need: 1 = Flame, 2 = Blaze.
@export_range(0, 2) var needs_flame := 1
@export var starts_lit := false
## It refuses to light until all of these are on, and says why.
@export var locked_until: Array[NodePath] = []
@export var locked_words := "Not yet"
## Something is keeping it from burning (the boss).
var sealed := false
## If set, this candle can't be hit: it copies these switches instead.
@export var inputs: Array[NodePath] = []

const MODEL := preload("res://models/house/candle.glb")

## The CandlePuzzle this belongs to, if any.
var puzzle: CandlePuzzle
var body_radius := 0.4
var _left := 0.0
var _held := false
var _fire: CPUParticles3D
var _light: OmniLight3D
var _stick: Node3D

func _ready() -> void:
	body_radius = radius + 0.1
	_stick = Node3D.new()
	add_child(_stick)
	# The model is 1 wide and 4 tall.
	var model := MODEL.instantiate() as Node3D
	model.scale = Vector3(radius, height / 4.0, radius)
	model.rotation.y = position.x * 1.7 + position.z
	_stick.add_child(model)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i).resource_path.contains("/wax"):
				var m := mi.mesh.surface_get_material(i).duplicate() as ShaderMaterial
				m.set_shader_parameter("base_a", wax)
				m.set_shader_parameter("light_a", wax.lerp(Color("fff3d2"), 0.55))
				m.set_shader_parameter("shadow_a", wax * Color(0.76, 0.62, 0.84))
				mi.set_surface_override_material(i, m)
	if Engine.is_editor_hint():
		return
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	cs.position.y = height * 0.5
	solid.add_child(cs)
	add_child(solid)
	_fire = FX.fire(8 if radius < 0.6 else 26, radius * 0.85, 0.5, 3.5, radius * 0.25)
	_fire.position.y = height + radius * 1.0
	_fire.emitting = false
	add_child(_fire)
	_light = OmniLight3D.new()
	_light.light_color = Color("f5932a")
	_light.omni_range = 7.0 + radius * 7.0
	_light.light_energy = 0.0
	_light.position.y = height + radius * 2.0
	add_child(_light)
	if inputs.is_empty():
		add_to_group("hittable")
	else:
		PuzzleSwitch.listen(self, inputs, false, func(on: bool) -> void: light() if on else put_out(false))
	if starts_lit:
		light.call_deferred(true)

func hit_center() -> Vector3:
	return global_position + Vector3.UP * minf(height * 0.6, 1.6)

## Should attacks aim at it?
func wants_hit() -> bool:
	if puzzle and puzzle.rule == CandlePuzzle.Rule.TOGGLE:
		return not puzzle.active
	return not active or burn_time > 0.0 and not _held

func is_locked() -> bool:
	if sealed:
		return true
	for path in locked_until:
		var s := get_node_or_null(path) as PuzzleSwitch
		if s and not s.active:
			return true
	return false

func on_player_hit(p: Player) -> void:
	_wobble()
	if is_locked():
		Sfx.play_at("fizzle", global_position, -4.0, 1.3)
		get_tree().call_group("hud", "toast", locked_words, 2.5)
		return
	if p.flame < needs_flame:
		Sfx.play_at("fizzle", global_position, -4.0, 1.3)
		FX.burst(global_position + Vector3.UP * (height + 0.3), FX.SMOKE, 6, 2.0, 0.2, FX.Shape.PUFF, 3.0)
		get_tree().call_group("hud", "toast", "Needs Blaze" if needs_flame == 2 else "Ember is too weak")
		return
	if puzzle:
		puzzle.candle_hit(self)
	else:
		light()

func on_fire() -> void:
	if needs_flame < 2 and puzzle == null and not is_locked():
		light()

func light(quiet := false) -> void:
	_left = burn_time
	if active:
		return
	_fire.emitting = true
	create_tween().tween_property(_light, "light_energy", 2.2 if radius < 0.6 else 5.0, 0.2)
	if not quiet:
		Sfx.play_at("ignite", global_position, 0.0, 1.15 if radius < 0.6 else 0.8)
		FX.burst(global_position + Vector3.UP * (height + 0.3), FX.EMBER, 9, 4.0, 0.2, FX.Shape.FLAME, 5.0)
	set_active(true)

func put_out(with_smoke := true) -> void:
	if not active:
		return
	_fire.emitting = false
	create_tween().tween_property(_light, "light_energy", 0.0, 0.25)
	if with_smoke:
		Sfx.play_at("fizzle", global_position, -6.0)
		FX.burst(global_position + Vector3.UP * (height + 0.3), FX.SMOKE, 7, 2.0, 0.22, FX.Shape.PUFF, 3.0)
	set_active(false)

## Stop burning down (its puzzle is solved).
func hold() -> void:
	_held = true

func _wobble() -> void:
	_stick.rotation = Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12))
	_stick.create_tween().tween_property(_stick, "rotation", Vector3.ZERO, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if active and burn_time > 0.0 and not _held:
		_left -= delta
		# Flickers when it's about to go.
		if _left < 2.5:
			_light.light_energy = 2.2 if fmod(_left, 0.4) > 0.2 else 0.5
		if _left <= 0.0:
			put_out()
