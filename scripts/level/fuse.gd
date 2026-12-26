@tool
class_name Fuse
extends PuzzleSwitch
## A long fuse. Light its near end and a spark runs along `points` to the
## other one, then it turns on. Running water on the way puts it out.

## Path, relative to this node. The first point is where you light it.
@export var points: PackedVector3Array = [Vector3.ZERO, Vector3(0, 0, -20)]
@export var speed := 12.0

var body_radius := 0.7
var burning := false
var _gone := 0.0
var _total := 0.0
var _curve := Curve3D.new()
var _spark: Node3D
var _cords: Array[MeshInstance3D] = []
var _raw: ShaderMaterial
var _burnt: ShaderMaterial
var _tick := 0.0
var _falls: Array = []

func _ready() -> void:
	_raw = _paint(Color("e8b06c"), 0.0)
	_burnt = _paint(Color("35234d"), 0.0)
	var at := 0.0
	for p in points:
		_curve.add_point(p)
	_total = _curve.get_baked_length()
	# Short cords, so the burnt part can follow the spark.
	while at < _total - 0.05:
		var a := _curve.sample_baked(at)
		var b := _curve.sample_baked(minf(at + 1.0, _total))
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.2, 0.2, a.distance_to(b) + 0.08)
		mi.mesh = box
		mi.material_override = _raw
		mi.position = (a + b) * 0.5
		add_child(mi)
		var d := (b - a).normalized()
		if d.length() > 0.5:
			mi.basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)
		_cords.append(mi)
		at += 1.0
	# A fat red end that says "light me".
	var knob := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.42
	s.height = 0.8
	s.radial_segments = 10
	s.rings = 6
	knob.mesh = s
	knob.material_override = _paint(Color("c8362f"), 0.3)
	knob.position = points[0]
	add_child(knob)
	if Engine.is_editor_hint():
		return
	add_to_group("hittable")
	_spark = Node3D.new()
	_spark.add_child(FX.fire(18, 0.26, 0.35, 3.0, 0.1))
	var l := OmniLight3D.new()
	l.light_color = FX.GOLD
	l.light_energy = 3.0
	l.omni_range = 9.0
	_spark.add_child(l)
	_spark.visible = false
	add_child(_spark)
	(func() -> void: _falls = get_tree().get_nodes_in_group("waterfall")).call_deferred()

func _paint(c: Color, glow: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flat_toon.gdshader")
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("glow", glow)
	return m

func hit_center() -> Vector3:
	return to_global(points[0])

func wants_hit() -> bool:
	return not burning and not active

func on_player_hit(p: Player) -> void:
	if not wants_hit():
		return
	if p.flame == 0:
		get_tree().call_group("hud", "toast", "Ember is too weak")
		return
	on_fire()

func on_fire() -> void:
	if not wants_hit():
		return
	burning = true
	_gone = 0.0
	_spark.visible = true
	Sfx.play_at("ignite", hit_center(), 2.0)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not burning:
		return
	_gone += speed * delta
	_spark.position = _curve.sample_baked(minf(_gone, _total))
	for i in _cords.size():
		if i < _gone and _cords[i].material_override == _raw:
			_cords[i].material_override = _burnt
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.09
		FX.sparks(_spark.global_position, Vector3.UP, FX.GOLD, 5, 9.0, 70.0)
		Sfx.play_at("needle_hit", _spark.global_position, -20.0, 2.4)
	for w in _falls:
		if w.running:
			var l: Vector3 = w.to_local(_spark.global_position)
			if absf(l.x) < w.size.x * 0.5 + 0.2 and absf(l.z) < w.size.z * 0.5 and l.y < w.size.y:
				_put_out()
				return
	if _gone >= _total:
		burning = false
		_spark.visible = false
		FX.ring(to_global(points[-1]), 3.0, FX.GOLD, FX.RED, 0.4, true)
		FX.star(to_global(points[-1]), 2.0, FX.WHITE, FX.EMBER, 0.2)
		Sfx.play_at("ignite", to_global(points[-1]), 3.0, 0.8)
		set_active(true)

func _put_out() -> void:
	burning = false
	_spark.visible = false
	FX.splash(_spark.global_position, 16, 6.0)
	Sfx.play_at("fizzle", _spark.global_position, 2.0)
	get_tree().call_group("hud", "toast", "The water got it")
	await get_tree().create_timer(0.6).timeout
	for c in _cords:
		c.material_override = _raw
