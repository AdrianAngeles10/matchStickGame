class_name TrainRide
extends Node3D
## Makes a level feel like a moving train. The cars stand still; the night goes
## past them. Everything beside the track, the rocking and the noise is here.

## Meters per second the world goes by.
@export var speed := 46.0
@export var ground := -7.0
## How much the view rocks, in degrees.
@export var rocking := 0.5
@export var second_track := 21.0

## Which trees are in the deck, by their place on the sheet (0 is top left, 3 top
## right, 15 bottom right).
const TREE_DECK: Array[int] = [0, 0, 0, 0, 0, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 7,
	8, 8, 9, 9, 10, 10, 11, 12, 13, 14, 15, 15, 15, 15]

var scroll := 0.0
## -1 leaning left, 1 leaning right. The track levers set it.
var lean := 0.0
var _lean_goal := 0.0
var _time := 0.0
var _full := 46.0
var _stuff: Array[ShaderMaterial] = []
var _follow: Array[Node3D] = []
var _plane_mat: ShaderMaterial
var _clack: AudioStreamPlayer
var _air: AudioStreamPlayer
## 1: the noise of the train drops away, for a scene that needs the quiet.
var hush := 0.0
var _inside := 0.0
var _look := 0.0
var _streaks: CPUParticles3D

static func find(n: Node) -> TrainRide:
	return n.get_tree().get_first_node_in_group("train") as TrainRide

func _ready() -> void:
	add_to_group("train")
	_full = speed
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	plane.mesh = pm
	_plane_mat = ShaderMaterial.new()
	_plane_mat.shader = load("res://shaders/passing_ground.gdshader")
	_plane_mat.set_shader_parameter("track_b", second_track)
	plane.material_override = _plane_mat
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)
	plane.position.y = ground
	_follow.append(plane)
	for x: float in [-3.2, 3.2, second_track - 3.2, second_track + 3.2]:
		var rail := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.35, 0.5, 900)
		rail.mesh = b
		rail.material_override = load("res://models/house/materials/steel.tres")
		add_child(rail)
		rail.position = Vector3(x, ground + 0.45, 0)
		_follow.append(rail)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	# Sleepers under both tracks.
	var list := []
	for i in 200:
		for x: float in [0.0, second_track]:
			list.append([Vector3(x, 0.0, i * 3.0), Vector3.ONE, 0.0])
	_row("sleeper", list, 600.0)
	# Telegraph poles, close enough to whip past the windows. They carry the
	# wires to the next one.
	list = []
	for i in 12:
		list.append([Vector3(-23.0, 0.0, i * 50.0), Vector3.ONE, 0.0])
	_row("pole", list, 600.0)
	# Painted trees, thick near the line and thinning out.
	list = []
	for i in 420:
		var side := -1.0 if i % 2 == 0 else 1.0
		var away := (26.0 if side < 0 else 62.0) + pow(rng.randf(), 1.7) * 150.0
		list.append([Vector3(away * side, 0.0, rng.randf() * 700.0), rng.randf_range(12.0, 25.0), rng.randf_range(0.90, 1.12)])
	_trees(list, 700.0, rng)
	# Undergrowth, rocks, bits of fence and hay by the line.
	var small := {"bush": [], "rock": [], "fence": [], "stack": [], "signal": []}
	for i in 150:
		var side := -1.0 if i % 2 == 0 else 1.0
		var near := (15.0 if side < 0 else 33.0) + pow(rng.randf(), 1.4) * 42.0
		var s := rng.randf_range(1.2, 3.4)
		small["rock" if i % 4 == 1 else "bush"].append([Vector3(near * side, 0.0, rng.randf() * 520.0), Vector3(s, s * rng.randf_range(0.7, 1.1), s), rng.randf() * TAU])
	for i in 26:
		small.fence.append([Vector3(-15.0, 0.0, 40.0 + i * 15.0), Vector3.ONE, 0.0])
	for i in 9:
		small.stack.append([Vector3((48.0 + rng.randf() * 40.0) * (-1.0 if i % 2 else 1.0), 0.0, i * 58.0), Vector3.ONE * rng.randf_range(0.9, 1.5), rng.randf() * TAU])
	for i in 2:
		small.signal.append([Vector3(29.5, 0.0, 120.0 + i * 260.0), Vector3.ONE, 0.0])
	for kind in small:
		_row(kind, small[kind], 520.0)
	# Hills on the horizon.
	var hills := {"hill_a": [], "hill_b": []}
	for i in 34:
		var side := -1.0 if i % 2 == 0 else 1.0
		var w := rng.randf_range(150.0, 280.0)
		hills["hill_a" if i % 3 else "hill_b"].append([Vector3((235.0 + rng.randf() * 160.0) * side, -3.0, rng.randf() * 1100.0), Vector3(w, rng.randf_range(34.0, 78.0), w * 1.3), 0.0])
	for kind in hills:
		_row(kind, hills[kind], 1100.0)
	# Farmhouses with a light on.
	var farms := {"farm_a": [], "farm_b": []}
	for i in 7:
		farms["farm_a" if i % 2 else "farm_b"].append([Vector3((58.0 + rng.randf() * 60.0) * (-1.0 if i % 2 == 0 else 1.0), 0.0, i * 100.0 + rng.randf() * 60.0), Vector3.ONE, rng.randf_range(-0.6, 0.6)])
	for kind in farms:
		_row(kind, farms[kind], 700.0)
	# The moon.
	var moon := MeshInstance3D.new()
	var disc := QuadMesh.new()
	disc.size = Vector2(190, 190)
	moon.mesh = disc
	var mm := ShaderMaterial.new()
	mm.shader = load("res://shaders/moon.gdshader")
	moon.material_override = mm
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.extra_cull_margin = 200.0
	add_child(moon)
	moon.position = Vector3(-330, 160, -430)
	_follow.append(moon)
	# Rooms you can't see into don't need drawing.
	for n in get_tree().get_nodes_in_group("inside"):
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.visibility_range_end = mi.get_aabb().size.length() * 0.5 + 100.0
	_clack = Sfx.make_loop("train_loop", self, -14.0)
	_air = Sfx.make_loop("wind_loop", self, -40.0)
	_clack.play()
	_air.play()
	_streaks = _make_streaks()

## A row of painted things (models/train/land_*.glb): [where, how big, turned].
func _row(kind: String, list: Array, span: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/passing.gdshader")
	m.set_shader_parameter("span", span)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh_in("land_" + kind)
	many.instance_count = list.size()
	for i in list.size():
		var at: Vector3 = list[i][0]
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, list[i][2]) * Basis.from_scale(list[i][1]), Vector3(at.x, at.y + ground, 0)))
		many.set_instance_custom_data(i, Color(at.z, fposmod(i * 0.618, 1.0), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = many
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-700, -80, -9000), Vector3(1400, 400, 18000))
	add_child(mi)
	_stuff.append(m)

## The painted trees (models/train/trees.png, 16 of them): [where, how tall, how
## wide for its height]. Flat, and always facing you.
func _trees(list: Array, span: float, rng: RandomNumberGenerator) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/passing_card.gdshader")
	m.set_shader_parameter("trees", load("res://models/train/trees.png"))
	m.set_shader_parameter("span", span)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = QuadMesh.new()
	many.instance_count = list.size()
	# Dealt like cards, so you see all of them before one comes round again.
	# The ones you'd remember (the treehouse, the swing) turn up less.
	var deck: Array[int] = []
	for i in list.size():
		if deck.is_empty():
			for n in TREE_DECK.size():
				deck.insert(rng.randi() % (deck.size() + 1), TREE_DECK[n])
		var kind: int = deck.pop_back()
		var at: Vector3 = list[i][0]
		var tall: float = list[i][1]
		var wide: float = tall * list[i][2] * 512.0 / 768.0
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(wide, tall, 1.0)), Vector3(at.x, at.y + ground - tall * 0.02, 0)))
		many.set_instance_custom_data(i, Color(at.z, fposmod(i * 0.618, 1.0), (kind + 0.5) / 16.0, rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = many
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-700, -80, -9000), Vector3(1400, 400, 18000))
	add_child(mi)
	_stuff.append(m)

static func mesh_in(file: String) -> Mesh:
	var n: Node = (load("res://models/train/%s.glb" % file) as PackedScene).instantiate()
	var mi: MeshInstance3D = n if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh := mi.mesh
	n.free()
	return mesh

## Lines of wind around the camera when you're out in it.
func _make_streaks() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.025, 0.025, 2.6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.80, 0.88, 1.0, 0.30)
	b.material = m
	p.mesh = b
	p.amount = 46
	p.lifetime = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11, 6, 4)
	p.direction = Vector3.BACK
	p.spread = 1.5
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 42.0
	p.initial_velocity_max = 64.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p

## Throws the train to one side: -1 left, 1 right.
func bank(side: float) -> void:
	_lean_goal = side
	FX.shake(0.55)

## Brings it to a stop.
func brake(seconds: float) -> void:
	create_tween().tween_property(self, "speed", 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_streaks.emitting = false

## Somebody opened her up.
func surge(to: float, seconds: float) -> void:
	create_tween().tween_property(self, "speed", to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

func whistle(volume := 0.0) -> void:
	Sfx.play("train_whistle", volume, 1.0, 0.0)

func _process(delta: float) -> void:
	_time += delta
	scroll = fposmod(scroll + speed * delta, 23100.0)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var z := cam.global_position.z
	for i in _follow.size():
		var n := _follow[i]
		n.position.z = z - (430.0 if i == _follow.size() - 1 else 0.0)
	_plane_mat.set_shader_parameter("scroll", scroll)
	for m in _stuff:
		m.set_shader_parameter("scroll", scroll)
		m.set_shader_parameter("center", z)
	# Rocking. Drops out as the train slows down.
	lean = lerpf(lean, _lean_goal, 1.0 - exp(-3.2 * delta))
	var go := speed / _full
	var p := get_tree().get_first_node_in_group("player") as Player
	if p:
		p.camera_rig.rock = deg_to_rad(rocking) * go * (sin(_time * 2.1) * 0.7 + sin(_time * 3.7) * 0.4) + deg_to_rad(4.0) * lean
	# Under a roof everything is muffled.
	_look -= delta
	if _look <= 0.0:
		_look = 0.2
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + Vector3.UP * 26.0, 1)
		var covered := not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		_inside = 1.0 if covered else 0.0
		_streaks.emitting = not covered and go > 0.5
	_streaks.global_position = cam.global_position + Vector3(0, 0, -20.0)
	var rate := 1.0 - exp(-4.0 * delta)
	_clack.volume_db = lerpf(_clack.volume_db, (-19.0 if _inside > 0.5 else -11.0) - (1.0 - go) * 40.0 - hush * 13.0, rate)
	_clack.pitch_scale = clampf(go, 0.3, 1.5)
	_air.volume_db = lerpf(_air.volume_db, (-44.0 if _inside > 0.5 else -13.0) - (1.0 - go) * 40.0 - hush * 13.0, rate)
