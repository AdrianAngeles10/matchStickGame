@tool
class_name GoldMatch
extends Area3D
## The thing to find in secret rooms. One more health for the rest of the level.

## Stays hidden until these are on (a cleared room, say).
@export var inputs: Array[NodePath] = []

var _stick: Node3D
var _light: OmniLight3D
var _aura: MatchAura
var _sparks: CPUParticles3D
var _time := 0.0
var _here := true

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_stick = Node3D.new()
	_stick.position.y = 1.5
	add_child(_stick)
	var gold := ShaderMaterial.new()
	gold.shader = preload("res://shaders/flat_toon.gdshader")
	gold.set_shader_parameter("color", Color("ffc64a"))
	gold.set_shader_parameter("glow", 0.55)
	var body := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.2, 1.7, 0.2)
	body.mesh = b
	body.material_override = gold
	_stick.add_child(body)
	var head := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.27
	s.height = 0.68
	s.radial_segments = 8
	s.rings = 5
	head.mesh = s
	head.position.y = 0.95
	head.material_override = Block.material(Color("c8362f"))
	_stick.add_child(head)
	_stick.rotation.z = 0.35
	_light = OmniLight3D.new()
	_light.light_color = Color("ffc64a")
	_light.light_energy = 2.2
	_light.omni_range = 9.0
	_light.position.y = 2.0
	add_child(_light)
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.7
	cs.shape = shape
	cs.position.y = 1.4
	add_child(cs)
	if Engine.is_editor_hint():
		return
	# Fire all around it and a few sparks going up.
	_aura = MatchAura.put(self, Vector3(0, 1.62, 0), Vector2(0.34, 0.95), Vector2(3.4, 5.0), 0.5)
	_sparks = FX.sprite_particles(FX.Shape.TWINKLE, FX.GOLD, 9, 0.10, 1.3)
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 0.7
	_sparks.direction = Vector3.UP
	_sparks.spread = 12.0
	_sparks.gravity = Vector3.ZERO
	_sparks.initial_velocity_min = 1.2
	_sparks.initial_velocity_max = 2.6
	_sparks.position.y = 1.2
	add_child(_sparks)
	_sparks.emitting = true
	add_to_group("gold_match")
	if not inputs.is_empty():
		_show(false)
		PuzzleSwitch.listen(self, inputs, false, func(on: bool) -> void:
			if on and not _here:
				_show(true)
				FX.ring(global_position + Vector3.UP, 3.0, FX.GOLD, FX.EMBER, 0.4, true)
				Sfx.play_at("ignite", global_position, 0.0, 1.5))

func _show(on: bool) -> void:
	_here = on
	_stick.visible = on
	_light.visible = on
	_aura.visible = on
	_sparks.emitting = on

func _physics_process(delta: float) -> void:
	_time += delta
	_stick.rotation.y = _time * 1.8
	_stick.position.y = 1.5 + sin(_time * 2.4) * 0.16
	if Engine.is_editor_hint() or not _here:
		return
	for b in get_overlapping_bodies():
		if b is Player and not b.dead:
			_here = false
			FX.star(global_position + Vector3.UP * 1.6, 2.6, FX.WHITE, FX.GOLD, 0.25)
			FX.ring(global_position + Vector3.UP, 4.0, FX.GOLD, FX.EMBER, 0.5, true)
			FX.sparks(global_position + Vector3.UP, Vector3.UP, FX.GOLD, 26, 12.0, 80.0)
			Sfx.play("ignite", 2.0, 1.7)
			Sfx.play("shink", -6.0, 1.5)
			get_tree().call_group("level", "found_match")
			queue_free()
			return
