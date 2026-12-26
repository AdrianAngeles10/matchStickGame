class_name Deaths
extends RefCounted
## How each enemy goes out. Wax splashes, moths turn to powder, sponges pop.

const SPLASH := preload("res://shaders/splash.gdshader")
const SPLAT := preload("res://shaders/splat.gdshader")
const FLAT := preload("res://shaders/flat_toon.gdshader")
const OUTLINE := preload("res://shaders/toon_outline.gdshader")
const FOAM := Color("b9cbd4")

# --- The three deaths --------------------------------------------------------

## Bursts into a crown of molten wax. The globs splat wherever they land.
static func wax(e: EnemyBase, mid: Vector3, hot: bool) -> void:
	var body := FX.EMBER if hot else FX.BONE
	var dark := FX.RED if hot else FX.ROSE
	var shine := FX.GOLD if hot else FX.WHITE
	Sfx.play_at("wax_burst", mid, 5.0, 0.95)
	FX.shake(0.28)
	FX.star(mid, 1.7, shine, body, 0.16)
	var floor_at := _floor(mid)
	if floor_at != Vector3.INF and mid.y - floor_at.y < 1.6:
		_crown(floor_at, 1.9, 2.5, 9.0, 0.55, 0.62, body, dark, shine)
		_splat(floor_at, 2.1, 5.0, body, dark, shine)
		if hot:
			FX.scorch(floor_at, 1.9, 3.0)
	else:
		# In the air it splashes both ways.
		_crown(mid, 1.3, 1.9, 7.0, 0.8, 0.5, body, dark, shine)
		_crown(mid, 1.3, 1.7, 8.0, 0.8, 0.5, body, dark, shine, true)
	for i in 9:
		var a := i / 9.0 * TAU + randf_range(-0.3, 0.3)
		var size := randf_range(0.10, 0.23)
		var g := _gib(mid, _blob(size, body), Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 7.5) + Vector3.UP * randf_range(4.0, 10.5))
		g.touched = func(at: Vector3, n: Vector3, _last: bool) -> void:
			_splat(at, size * 4.2, randf_range(2.5, 4.0), body, dark, shine, n)
			FX.burst(at + n * 0.1, body, 3, 2.5, 0.07, FX.Shape.DROP, -14.0)
	FX.burst(mid, body, 14, 9.0, 0.13, FX.Shape.DROP, -22.0)
	if hot:
		FX.burst(mid, FX.EMBER, 16, 7.0, 0.34, FX.Shape.FLAME, 7.0)
		_light(mid, FX.EMBER, 5.0)
	else:
		# The last breath of its wick.
		_smoke(mid + Vector3.UP * 0.9, FX.SMOKE, 5, 0.2)

## No bang: a slow cloud of glittering powder while the wings drift down.
## On fire, the powder goes up like flour dust.
static func moth(e: EnemyBase, mid: Vector3, hot: bool, small: bool) -> void:
	var k := 0.55 if small else 1.0
	Sfx.play_at("moth_poof", mid, -6.0 if small else 3.0, 1.35 if small else 1.0)
	for i in 2:
		var cloud := FX.sprite_particles(FX.Shape.PUFF, [FX.DUSK, FX.ROSE][i], ceili([16, 9][i] * k), [0.62, 0.4][i] * k, [1.0, 1.35][i])
		cloud.spread = 180.0
		cloud.gravity = Vector3(0, -0.9, 0)
		cloud.damping_min = 8.0
		cloud.damping_max = 11.0
		cloud.initial_velocity_min = 3.0 * k
		cloud.initial_velocity_max = 8.5 * k
		FX._one_shot(cloud, mid)
	var glint := FX.sprite_particles(FX.Shape.TWINKLE, FX.GOLD, ceili(44 * k), 0.30, 2.0, 1.4)
	glint.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	glint.emission_sphere_radius = 0.5 * k
	glint.spread = 180.0
	glint.lifetime_randomness = 0.4
	glint.gravity = Vector3(0, -1.3, 0)
	glint.damping_min = 3.0
	glint.damping_max = 5.0
	glint.initial_velocity_min = 2.0 * k
	glint.initial_velocity_max = 9.0 * k
	FX._one_shot(glint, mid)
	if hot:
		FX.shake(0.3 * k)
		FX.star(mid, 2.6 * k, FX.WHITE, FX.EMBER, 0.2)
		FX.ring(mid, 3.4 * k, FX.GOLD, FX.RED, 0.4, true)
		FX.burst(mid, FX.EMBER, ceili(30 * k), 10.0 * k, 0.46 * k, FX.Shape.FLAME, 5.0)
		FX.burst(mid, FX.GOLD, ceili(12 * k), 5.0 * k, 0.34 * k, FX.Shape.FLAME, 7.0)
		if not small:
			_light(mid, FX.GOLD, 6.0)
	if small:
		return
	for side in ["WingL", "WingR"]:
		var wing := e.find_child(side, true, false) as Node3D
		if wing:
			_drop_wing(wing, -1.0 if side == "WingL" else 1.0, hot)

## Swells up, strains, then bursts: a wall of water, chunks and soap bubbles.
static func sponge(e: EnemyBase, mid: Vector3, hot: bool) -> void:
	var full := _copy(e.get_node("Visual/Model"))
	Sfx.play_at("sponge_squelch", mid, 0.0, 1.7)
	var size := full.scale
	var at := full.position
	var tw := full.create_tween()
	tw.tween_method(func(t: float) -> void:
		full.scale = size * Vector3(1.0 + 0.62 * t, 1.0 + 0.48 * t, 1.0 + 0.62 * t)
		full.position = at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.05 * t, 0.0, 1.0, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		full.queue_free()
		_pop(mid, hot))

static func _pop(mid: Vector3, hot: bool) -> void:
	Sfx.play_at("sponge_pop", mid, 6.0)
	FX.shake(0.5)
	FX.star(mid, 2.5, FX.WHITE, FOAM, 0.13)
	FX.ring(mid, 3.0, FX.WHITE, FX.DUSK, 0.3, true)
	var floor_at := _floor(mid)
	var blue := Color("6f8fcb")
	if floor_at != Vector3.INF and mid.y - floor_at.y < 1.8:
		_crown(floor_at, 1.5, 3.6, 13.0, 0.25, 0.55, blue, FX.DUSK.darkened(0.35), FX.WHITE)
		_crown(floor_at, 3.4, 1.1, 21.0, 0.3, 0.6, FX.DUSK, blue.darkened(0.3), FX.WHITE)
		_splat(floor_at, 3.0, 4.0, blue, FX.DUSK.darkened(0.35), FX.WHITE)
		FX.ring(floor_at, 4.4, FX.WHITE, FX.DUSK, 0.5)
	else:
		_crown(mid, 1.8, 2.2, 13.0, 0.5, 0.5, blue, FX.DUSK.darkened(0.35), FX.WHITE)
		_crown(mid, 1.8, 2.6, 11.0, 0.5, 0.5, blue, FX.DUSK.darkened(0.35), FX.WHITE, true)
	FX.splash(mid, 34, 13.0)
	for i in 7:
		var a := i / 7.0 * TAU + randf_range(-0.4, 0.4)
		var g := _gib(mid, _chunk(randf_range(0.24, 0.42)), Vector3(cos(a), 0, sin(a)) * randf_range(3.5, 8.0) + Vector3.UP * randf_range(5.0, 11.0))
		g.bounces = 2
		g.life = randf_range(1.6, 2.4)
		g.touched = func(p: Vector3, n: Vector3, _last: bool) -> void:
			_splat(p, 0.6, 1.8, blue, FX.DUSK.darkened(0.35), FX.WHITE, n)
			FX.burst(p + n * 0.1, FX.DUSK, 4, 3.0, 0.07, FX.Shape.DROP, -16.0)
	if hot:
		# Boils over instead of foaming.
		_smoke(mid, FX.WHITE, 22, 0.62)
	else:
		for c: Array in [[FX.WHITE, 9, 0.17], [FX.ROSE, 5, 0.24], [FOAM, 6, 0.12]]:
			var b := FX.sprite_particles(FX.Shape.BUBBLE, c[0], c[1], c[2], 2.2)
			b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			b.emission_sphere_radius = 0.7
			b.spread = 120.0
			b.gravity = Vector3(0, 0.9, 0)
			b.damping_min = 3.0
			b.damping_max = 5.0
			b.lifetime_randomness = 0.5
			b.initial_velocity_min = 2.0
			b.initial_velocity_max = 5.5
			FX._one_shot(b, mid)

## Three flames, one big splash. The iron collar is all that's left standing.
static func candelabrute(e: EnemyBase, mid: Vector3) -> void:
	wax(e, mid, true)
	FX.shake(0.4)
	var top := mid + Vector3.UP * 1.4
	FX.star(top, 3.4, FX.WHITE, FX.EMBER, 0.22)
	FX.ring(mid, 4.6, FX.GOLD, FX.RED, 0.45, true)
	var floor_at := _floor(mid)
	if floor_at != Vector3.INF:
		_crown(floor_at, 3.0, 3.4, 12.0, 0.5, 0.75, FX.BONE, FX.ROSE, FX.WHITE)
	for i in 8:
		var a := i / 8.0 * TAU
		var g := _gib(top, _blob(randf_range(0.18, 0.34), FX.BONE), Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 9.0) + Vector3.UP * randf_range(5.0, 12.0))
		g.touched = func(at: Vector3, n: Vector3, _last: bool) -> void:
			_splat(at, 1.1, 3.5, FX.BONE, FX.ROSE, FX.WHITE, n)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.72
	t.outer_radius = 0.94
	t.rings = 18
	t.ring_segments = 6
	ring.mesh = t
	ring.material_override = _solid(Color("50588f"))
	_steel(top, ring, Vector3(randf_range(-2, 2), 9.0, randf_range(-2, 2)))

## The lantern goes off, and the big wings drift down through the sparks.
static func lantern_moth(e: EnemyBase, mid: Vector3) -> void:
	moth(e, mid, true, false)
	FX.ring(mid, 5.0, FX.WHITE, FX.EMBER, 0.45, true)
	for i in 9:
		var a := i / 9.0 * TAU
		var glass := _chunk(randf_range(0.12, 0.26))
		glass.material_override = _solid([FX.GOLD, FX.EMBER, Color("553656")].pick_random())
		_steel(mid, glass, Vector3(cos(a), 0, sin(a)) * randf_range(4, 9) + Vector3.UP * randf_range(3, 8), 1.7)

## Pops twice as big, and the armour rains down after it.
static func ironwool(e: EnemyBase, mid: Vector3, hot: bool) -> void:
	sponge(e, mid + Vector3.UP * 0.4, hot)
	FX.shake(0.4)
	for i in 9:
		var a := i / 9.0 * TAU
		var plate := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(randf_range(0.5, 1.0), 0.12, randf_range(0.4, 0.7))
		plate.mesh = b
		plate.material_override = _solid([Color("b9cbd4"), Color("7584a8"), Color("f6f7ea")].pick_random())
		_steel(mid + Vector3.UP, plate, Vector3(cos(a), 0, sin(a)) * randf_range(4, 10) + Vector3.UP * randf_range(7, 14))

## A hard bit that clangs where it lands.
static func _steel(at: Vector3, look: Node3D, way: Vector3, life := 3.0) -> void:
	var g := _gib(at, look, way)
	g.bounces = 2
	g.life = life
	g.touched = func(hit: Vector3, _n: Vector3, _last: bool) -> void:
		Sfx.play_at("clang", hit, -10.0, randf_range(0.8, 1.3))

# --- Parts -------------------------------------------------------------------

static func _floor(from: Vector3) -> Vector3:
	var hit := FX.get_viewport().world_3d.direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.2, from + Vector3.DOWN * 5.0, 1))
	return hit.position if hit and hit.normal.y > 0.6 else Vector3.INF

static func _paint(shader: Shader, color: Color, dark: Color, hot: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("seed", randf() * 20.0)
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("dark", dark)
	m.set_shader_parameter("hot", hot)
	return m

static func _run(mi: MeshInstance3D, m: ShaderMaterial, life: float) -> void:
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	FX.add_child(mi)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, life)
	tw.tween_callback(mi.queue_free)

static var _tube: ArrayMesh

static func _crown(pos: Vector3, radius: float, height: float, tongues: float, flare: float, life: float,
		color: Color, dark: Color, hot: Color, upside_down := false) -> void:
	if _tube == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 7:
			for i in 73:
				st.set_uv(Vector2(i / 72.0, j / 6.0))
				st.add_vertex(Vector3(cos(i / 72.0 * TAU), j / 6.0, sin(i / 72.0 * TAU)))
		for j in 6:
			for i in 72:
				var a := j * 73 + i
				for v in [a, a + 1, a + 74, a, a + 74, a + 73]:
					st.add_index(v)
		_tube = st.commit()
	var m := _paint(SPLASH, color, dark, hot)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("tongues", tongues)
	m.set_shader_parameter("flare", flare)
	var mi := MeshInstance3D.new()
	mi.mesh = _tube
	# The shader moves the points, so tell the engine how big it can get.
	mi.custom_aabb = AABB(Vector3(-radius * 2.0, 0, -radius * 2.0), Vector3(radius * 4.0, height, radius * 4.0))
	_run(mi, m, life)
	mi.global_position = pos
	if upside_down:
		mi.rotation.x = PI

static func _splat(pos: Vector3, size: float, life: float, color: Color, dark: Color, hot: Color, normal := Vector3.UP) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size * 2.0
	mi.mesh = q
	_run(mi, _paint(SPLAT, color, dark, hot), life)
	mi.global_position = pos + normal * randf_range(0.115, 0.135)
	mi.look_at(mi.global_position - normal, Vector3.UP if absf(normal.y) < 0.9 else Vector3.FORWARD)

static func _solid(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FLAT
	m.set_shader_parameter("color", color)
	m.next_pass = ShaderMaterial.new()
	(m.next_pass as ShaderMaterial).shader = OUTLINE
	return m

static func _blob(size: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = size
	s.height = size * 2.5
	s.radial_segments = 8
	s.rings = 5
	mi.mesh = s
	mi.material_override = _solid(color)
	return mi

static func _chunk(size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(size, size * randf_range(0.6, 0.9), size * randf_range(0.7, 1.1))
	mi.mesh = b
	mi.material_override = _solid(FX.ROSE if randf() < 0.7 else Color("a84e6c"))
	return mi

static func _gib(pos: Vector3, look: Node3D, velocity: Vector3) -> Gib:
	var g := Gib.new()
	g.add_child(look)
	g.velocity = velocity
	g.spin = Vector3(randf_range(-12, 12), randf_range(-12, 12), 0)
	FX.add_child(g)
	g.global_position = pos + velocity.normalized() * 0.2
	return g

static func _smoke(pos: Vector3, color: Color, count: int, size: float) -> void:
	var p := FX.sprite_particles(FX.Shape.PUFF, color, count, size, 1.1)
	p.spread = 60.0
	p.direction = Vector3.UP
	p.gravity = Vector3(0, 3.0, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.0 + size * 5.0
	p.explosiveness = 0.7
	FX._one_shot(p, pos)

static func _light(pos: Vector3, color: Color, energy: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 11.0
	FX.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.4)
	tw.tween_callback(l.queue_free)

## A look-alike of a model that stays behind when the enemy is gone.
static func _copy(src: Node3D) -> Node3D:
	var root := Node3D.new()
	FX.add_child(root)
	root.global_transform = src.global_transform
	for from: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false) + ([src] if src is MeshInstance3D else []):
		var mi := MeshInstance3D.new()
		mi.mesh = from.mesh
		for i in from.mesh.get_surface_count():
			var m := from.get_surface_override_material(i)
			if m:
				m = m.duplicate()
				# The hit flash would stay on forever.
				(m as ShaderMaterial).set_shader_parameter("flash", 0.0)
			mi.set_surface_override_material(i, m)
		root.add_child(mi)
		mi.global_transform = from.global_transform
	return root

## Rocks from side to side on the way down, like a leaf.
static func _drop_wing(src: Node3D, side: float, hot: bool) -> void:
	var w := _copy(src)
	var from := w.position
	var out := src.global_basis.x.normalized() * side
	var under := _floor(from)
	var low := under.y + 0.16 if under != Vector3.INF else from.y - 5.0
	var turn := w.basis
	var size := randf_range(0.8, 1.2)
	if hot:
		var f := FX.fire(8, 0.2, 0.4, 4.0, 0.15)
		w.add_child(f)
	var tw := w.create_tween()
	tw.tween_method(func(t: float) -> void:
		var sway := sin(t * 5.2 + side)
		var y := from.y + 1.3 * t * exp(-t * 1.6) * 2.0 - 1.15 * t * t * size
		w.position = Vector3(from.x, maxf(y, low), from.z) + out * (1.9 * (1.0 - exp(-t * 2.6)) + sway * 0.4)
		w.basis = Basis(Vector3.UP, t * 1.3 * side) * Basis(Vector3.FORWARD, sway * 0.75 if y > low else 0.0) * turn, 0.0, 2.6, 2.6)
	tw.tween_property(w, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(w.queue_free)
