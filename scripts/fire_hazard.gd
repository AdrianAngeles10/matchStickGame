class_name FireHazard
extends Node3D
## A patch (ground trail) or column of fire that ignites enemies inside it.

const COLUMN := preload("res://shaders/fire_column.gdshader")

var radius := 0.8
var height := 1.0
var lifetime := 2.5

var _age := 0.0
var _tick := 0.0
var _parts: CPUParticles3D
var _mats: Array[ShaderMaterial] = []
var _light: OmniLight3D

static func spawn(tree: SceneTree, pos: Vector3, r: float, h: float, life: float) -> void:
	var f := FireHazard.new()
	f.radius = r
	f.height = h
	f.lifetime = life
	tree.current_scene.add_child(f)
	f.global_position = pos

func is_patch() -> bool:
	return height <= 2.0

func is_burning() -> bool:
	return _age < lifetime

func burn_out() -> void:
	_age = maxf(_age, lifetime)

func _ready() -> void:
	add_to_group("fire")
	var column := height > 2.0
	_parts = FX.fire(34 if column else 7, 0.55 if column else 0.27, 0.6 if column else 0.45, 12.0 if column else 2.5, radius * 0.7)
	add_child(_parts)
	_parts.position.y = 0.45 if column else 0.32
	_parts.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_parts.emission_box_extents = Vector3(radius * 0.6, 0.08, radius * 0.6)
	_start.call_deferred(column)

func _start(column: bool) -> void:
	FX.scorch(global_position, radius * (2.1 if column else 0.9), lifetime + 0.6)
	if not column:
		return
	FX.ring(global_position, radius * 3.6, FX.GOLD, FX.RED, 0.4)
	FX.sparks(global_position + Vector3.UP, Vector3.UP, FX.GOLD, 26, 26.0, 22.0)
	# Two shells turning against each other.
	for i in 2:
		var cyl := CylinderMesh.new()
		cyl.top_radius = radius * (0.35 if i else 0.62)
		cyl.bottom_radius = radius * (0.55 if i else 0.85)
		cyl.height = height
		cyl.radial_segments = 18
		cyl.rings = 14
		cyl.cap_top = false
		cyl.cap_bottom = false
		var m := ShaderMaterial.new()
		m.shader = COLUMN
		m.set_shader_parameter("twist", -1.0 if i else 1.0)
		m.set_shader_parameter("cut", 0.26 if i else 0.46)
		_mats.append(m)
		var mi := MeshInstance3D.new()
		mi.mesh = cyl
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = height * 0.5
		add_child(mi)
	_light = OmniLight3D.new()
	_light.light_color = FX.EMBER
	_light.light_energy = 4.0
	_light.omni_range = 10.0
	_light.position.y = 2.0
	add_child(_light)

func _physics_process(delta: float) -> void:
	_age += delta
	_tick -= delta
	for m in _mats:
		m.set_shader_parameter("progress", clampf(_age / lifetime, 0.0, 1.0))
	if _light:
		_light.light_energy = 4.0 * clampf(1.0 - _age / lifetime, 0.0, 1.0) * randf_range(0.8, 1.1)
	if _tick <= 0.0 and _age < lifetime:
		_tick = 0.15
		for e in get_tree().get_nodes_in_group("enemy"):
			var d: Vector3 = e.global_position - global_position
			if not e.dead and Vector2(d.x, d.z).length() < radius + e.body_radius \
					and d.y > -1.2 and d.y < height + 0.5 and _open_to(e):
				e.ignite(3.0)
		for o in get_tree().get_nodes_in_group("hittable"):
			if o.has_method("on_fire"):
				var d: Vector3 = o.hit_center() - global_position
				if Vector2(d.x, d.z).length() < radius + o.body_radius and d.y > -1.0 and d.y < height + 0.8:
					o.on_fire()
	if _age >= lifetime:
		_parts.emitting = false
	if _age >= lifetime + 0.7:
		queue_free()

## No wall between the fire and an enemy.
func _open_to(e: EnemyBase) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.6, e.aim_point(), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()
