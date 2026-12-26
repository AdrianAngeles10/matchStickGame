extends Node
## Juice: hit-stop, camera shake and every cel-drawn effect. All colors come
## from the shared palette so effects always match the characters.

signal shake_requested(amount: float)

const GOLD := Color("ffd766")
const EMBER := Color("f5932a")
const RED := Color("c8362f")
const WINE := Color("7d1a3c")
const BONE := Color("f7e3b4")
const WHITE := Color("f6f7ea")
const DUSK := Color("7f93bd")
const NIGHT := Color("2b2a55")
const SMOKE := Color("553656")
const ROSE := Color("dd8a78")

const SPRITE := preload("res://shaders/sprite.gdshader")
const SLASH := preload("res://shaders/slash.gdshader")
const RING := preload("res://shaders/ring.gdshader")
const GHOST := preload("res://shaders/ghost.gdshader")

enum Shape { PUFF, FLAME, DROP, BUBBLE, TWINKLE }

var _stopping := false
## How fast the world runs. Below 1 for a moment after a dodge.
var slow := 1.0
var _slow_left := 0.0
var _slow_back := 0.3

## Everything in slow motion for `seconds` real seconds, then back over `back`.
func slowmo(to: float, seconds: float, back := 0.3) -> void:
	slow = to
	_slow_left = seconds
	_slow_back = back
	if not _stopping:
		Engine.time_scale = slow

func end_slowmo() -> void:
	slow = 1.0
	_slow_left = 0.0

func _process(delta: float) -> void:
	if slow >= 1.0:
		return
	var real := delta / maxf(Engine.time_scale, 0.01)
	_slow_left -= real
	if _slow_left <= 0.0:
		slow = move_toward(slow, 1.0, real / _slow_back)
	if not _stopping:
		Engine.time_scale = slow

func shake(amount: float) -> void:
	shake_requested.emit(amount)

## Freezes the game for a few frames so hits feel heavy.
func hitstop(seconds: float) -> void:
	if _stopping:
		return
	_stopping = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = slow
	_stopping = false

# --- Particles ---------------------------------------------------------------

func sprite_particles(shape: Shape, color: Color, amount: int, size: float, life: float, glow := 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size * 2.0
	var m := ShaderMaterial.new()
	m.shader = SPRITE
	m.set_shader_parameter("shape", shape)
	m.set_shader_parameter("glow", glow)
	q.material = m
	p.mesh = q
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.color = color.srgb_to_linear()
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.2
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

## Continuous fire: gold at the root, ember, then wine-red wisps.
func fire(amount: int, size: float, life: float, rise: float, radius: float) -> CPUParticles3D:
	var p := sprite_particles(Shape.FLAME, Color.WHITE, amount, size, life, 1.25)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0, rise, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.2
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.8])
	g.colors = PackedColorArray([GOLD.srgb_to_linear(), EMBER.srgb_to_linear(), RED.srgb_to_linear()])
	p.color_ramp = g
	var c := Curve.new()
	c.add_point(Vector2(0, 0.7))
	c.add_point(Vector2(0.25, 1.0))
	c.add_point(Vector2(1, 0.25))
	p.scale_amount_curve = c
	return p

func _one_shot(p: CPUParticles3D, pos: Vector3) -> void:
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(p.lifetime * 2.0 + 0.2).timeout.connect(p.queue_free)

## Blobs flying outward (wax, dust, water).
func burst(pos: Vector3, color: Color, count := 14, speed := 8.0, size := 0.12, shape := Shape.PUFF, fall := -14.0) -> void:
	var p := sprite_particles(shape, color, count, size, 0.5 if shape == Shape.PUFF else 0.6)
	p.direction = Vector3.UP
	p.spread = 85.0 if shape == Shape.DROP else 180.0
	p.gravity = Vector3(0, fall, 0)
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	_one_shot(p, pos)

## Soft dust kicked along the ground.
func dust(pos: Vector3, count := 8, speed := 4.0) -> void:
	var p := sprite_particles(Shape.PUFF, SMOKE, count, 0.24, 0.45)
	p.direction = Vector3.UP
	p.spread = 90.0
	p.flatness = 0.75
	p.gravity = Vector3(0, 1.5, 0)
	p.damping_min = speed
	p.damping_max = speed * 1.5
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	_one_shot(p, pos)

## Needle-thin streaks thrown along `dir`.
func sparks(pos: Vector3, dir: Vector3, color: Color, count := 12, speed := 16.0, spread := 38.0) -> void:
	var p := CPUParticles3D.new()
	var s := SphereMesh.new()
	s.radius = 0.028
	s.height = 0.62
	s.radial_segments = 4
	s.rings = 1
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color * 1.5
	s.material = m
	p.mesh = s
	p.amount = count
	p.lifetime = 0.26
	p.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	p.direction = dir if dir.length() > 0.01 else Vector3.UP
	p.spread = spread
	p.gravity = Vector3(0, -12, 0)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.scale_amount_min = 0.5
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_one_shot(p, pos)

# --- Drawn shapes ------------------------------------------------------------

func _shape(kind: int, pos: Vector3, size: float, life: float, c1: Color, c2: Color, face_camera: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size * 2.0
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = RING
	m.set_shader_parameter("shape", kind)
	m.set_shader_parameter("seed", randf() * 20.0)
	m.set_shader_parameter("billboard", face_camera)
	m.set_shader_parameter("color", c1)
	m.set_shader_parameter("color2", c2)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos
	if not face_camera:
		mi.rotation = Vector3(-PI * 0.5, randf() * TAU, 0)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, life)
	tw.tween_callback(mi.queue_free)
	return mi

## Shockwave lying on the ground (or facing the camera).
func ring(pos: Vector3, size: float, c1 := GOLD, c2 := EMBER, life := 0.35, face_camera := false) -> void:
	_shape(0, pos + (Vector3.ZERO if face_camera else Vector3.UP * 0.12), size, life, c1, c2, face_camera)

## Jagged starburst where the needle lands.
func star(pos: Vector3, size: float, c1 := WHITE, c2 := GOLD, life := 0.16) -> void:
	_shape(1, pos, size, life, c1, c2, true)

## Charred mark with glowing edges.
func scorch(pos: Vector3, size: float, life := 4.0) -> void:
	_shape(2, pos + Vector3.UP * randf_range(0.11, 0.13), size, life, NIGHT, EMBER, false)

## Everything a landed needle hit needs.
func impact(pos: Vector3, dir: Vector3, heavy: bool, blaze: bool) -> void:
	star(pos, 1.35 if heavy else 1.0, WHITE, EMBER if blaze else GOLD, 0.2 if heavy else 0.14)
	sparks(pos, dir + Vector3.UP * 0.35, GOLD if blaze else WHITE, 18 if heavy else 9, 22.0 if heavy else 15.0)
	if heavy:
		ring(pos, 2.4, WHITE, EMBER if blaze else DUSK, 0.28, true)
	if blaze:
		burst(pos, EMBER, 7, 7.0, 0.24, Shape.FLAME, 5.0)

## Needle driven into the floor: cracks, shockwaves, dust.
func slam(pos: Vector3, radius: float, big: bool) -> void:
	_shape(1, pos + Vector3.UP * 0.11, radius * 1.25, 0.9, NIGHT.darkened(0.6), WINE, false)
	ring(pos, radius * 1.25, WHITE, GOLD, 0.32)
	ring(pos, radius * 0.8, GOLD, RED, 0.45)
	star(pos + Vector3.UP * 0.3, 1.7 if big else 1.0, WHITE, EMBER, 0.14)
	sparks(pos + Vector3.UP * 0.2, Vector3.UP, GOLD, 30 if big else 16, 22.0 if big else 15.0, 70.0)
	dust(pos, 18 if big else 11, 9.0 if big else 6.5)
	if big:
		ring(pos + Vector3.UP, radius, WHITE, RED, 0.3, true)

## Water knocked out of the sponge.
func splash(pos: Vector3, amount := 14, speed := 7.0) -> void:
	burst(pos, DUSK, amount, speed, 0.11, Shape.DROP, -20.0)
	burst(pos, WHITE, ceili(amount * 0.4), speed * 0.7, 0.07, Shape.DROP, -20.0)

## The flame jumping up a size.
func ignite(pos: Vector3, feet: Vector3, big: bool) -> void:
	ring(feet, 4.6 if big else 2.8, GOLD, RED, 0.45)
	star(pos, 1.6 if big else 1.2, WHITE, EMBER, 0.18)
	burst(pos, EMBER, 22 if big else 12, 8.0 if big else 5.0, 0.32 if big else 0.22, Shape.FLAME, 6.0)
	sparks(pos, Vector3.UP, GOLD, 22 if big else 12, 17.0, 80.0)
	var l := OmniLight3D.new()
	l.light_color = GOLD
	l.light_energy = 7.0 if big else 4.0
	l.omni_range = 14.0
	add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.35)
	tw.tween_callback(l.queue_free)

func _slash_material(level: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SLASH
	var sets := [[BONE, DUSK, SMOKE], [WHITE, GOLD, EMBER], [WHITE, GOLD, RED]]
	m.set_shader_parameter("c_hot", sets[level][0])
	m.set_shader_parameter("c_mid", sets[level][1])
	m.set_shader_parameter("c_edge", sets[level][2])
	m.set_shader_parameter("ragged", [0.5, 0.35, 0.6][level])
	m.set_shader_parameter("glow", [0.9, 1.15, 1.45][level])
	return m

func _play_slash(mi: MeshInstance3D, m: ShaderMaterial, life: float) -> void:
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, life)
	tw.tween_callback(mi.queue_free)

## A brush-stroke crescent sweeping right to left (or left to right if reversed).
func slash_arc(parent: Node3D, radius: float, degrees: float, level: int, tilt := 0.0, reversed := false, thickness := 0.62) -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var steps := 28
	var half := deg_to_rad(degrees) * 0.5
	for i in steps + 1:
		var k := float(i) / steps
		var a: float = lerp(half, -half, k) * (-1.0 if reversed else 1.0)
		var fat := pow(sin(clampf(k * 0.92 + 0.08, 0.0, 1.0) * PI), 0.6)
		var dir := Vector3(sin(a), 0, -cos(a))
		mesh.surface_set_uv(Vector2(k, 0))
		mesh.surface_add_vertex(dir * radius)
		mesh.surface_set_uv(Vector2(k, 1))
		mesh.surface_add_vertex(dir * radius * (1.0 - thickness * fat) + Vector3.UP * 0.12)
	mesh.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	parent.add_child(mi)
	mi.rotation.z = tilt
	mi.scale = Vector3.ONE * 0.92
	mi.create_tween().tween_property(mi, "scale", Vector3.ONE * 1.1, 0.24)
	_play_slash(mi, _slash_material(level), 0.27)

## A long spike for the jab and the lunge.
func thrust(parent: Node3D, reach: float, width: float, level: int) -> void:
	for turn in 2:
		var mesh := ImmediateMesh.new()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 15:
			var k := i / 14.0
			var w := width * pow(sin(pow(1.0 - k, 0.55) * PI * 0.97), 1.0) + 0.01
			for side in [-1.0, 1.0]:
				# UV.y is the distance from the middle, so the core stays hot.
				mesh.surface_set_uv(Vector2(k, 0.0 if side < 0 else 0.75))
				mesh.surface_add_vertex(Vector3(w * side, 0, -reach * k - 0.2))
		mesh.surface_end()
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		parent.add_child(mi)
		mi.rotation.z = turn * PI * 0.5
		_play_slash(mi, _slash_material(level), 0.2)

## Frozen inky copy of a model that dissolves. Used by the dash.
func ghost(model: Node3D, life := 0.28) -> void:
	var g := Node3D.new()
	add_child(g)
	var m := ShaderMaterial.new()
	m.shader = GHOST
	for src: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var mi := MeshInstance3D.new()
		mi.mesh = src.mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mi)
		mi.global_transform = src.global_transform
	var tw := g.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, life)
	tw.tween_callback(g.queue_free)
