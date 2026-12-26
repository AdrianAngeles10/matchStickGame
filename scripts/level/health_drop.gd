class_name HealthDrop
extends Node3D
## A brand new match, knocked loose from something big. Grab it and he's as good
## as new. Hops to where it's thrown, waits there, and comes to you if you're near.
##     HealthDrop.throw(parent, from, to)

const PULL := 26.0

var _stick: Node3D
var _light: OmniLight3D
var _beam: MeshInstance3D
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := 0.0
var _air := 1.0
var _time := 0.0
var _here := false

static func throw(parent: Node, from: Vector3, to: Vector3) -> HealthDrop:
	var d := HealthDrop.new()
	parent.add_child(d)
	d._from = from
	d._to = to
	d.global_position = from
	return d

func _ready() -> void:
	# Cleared away with the boss's own mess when the fight starts over.
	add_to_group("slag")
	_stick = Node3D.new()
	add_child(_stick)
	var paint := func(c: Color, glow: float) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/flat_toon.gdshader")
		m.set_shader_parameter("color", c)
		m.set_shader_parameter("glow", glow)
		return m
	# Ink shell first, then the match itself, chunky enough to read from anywhere.
	for q in [[0.10, FX.WHITE, 0.0], [0.0, FX.WHITE, 1.0]]:
		var fat: float = q[0]
		var ink := fat > 0.0
		var body := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.34, 1.7, 0.34) + Vector3.ONE * fat * 2.0
		body.mesh = b
		body.material_override = _ink() if ink else paint.call(Color("f7e3b4"), 0.35)
		_stick.add_child(body)
		var head := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.46 + fat
		s.height = 1.10 + fat * 2.0
		s.radial_segments = 12
		s.rings = 8
		head.mesh = s
		head.position.y = 1.05
		head.material_override = _ink() if ink else paint.call(Color("e0483a"), 0.65)
		_stick.add_child(head)
	_stick.rotation.z = 0.30
	_light = OmniLight3D.new()
	_light.light_color = Color("ff7a5a")
	_light.light_energy = 3.0
	_light.omni_range = 11.0
	_light.position.y = 1.6
	add_child(_light)
	# A soft column of light, so you find it in the middle of a fight.
	_beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.75
	c.bottom_radius = 0.95
	c.height = 9.0
	c.cap_top = false
	c.cap_bottom = false
	_beam.mesh = c
	var bm := ShaderMaterial.new()
	bm.shader = preload("res://shaders/beam.gdshader")
	_beam.material_override = bm
	_beam.position.y = 4.5
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	add_child(_beam)

func _ink() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("140d22")
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	return m

func _physics_process(delta: float) -> void:
	_time += delta
	_stick.rotation.y = _time * (9.0 if not _here else 2.2)
	if not _here:
		_t += delta / _air
		var k := minf(_t, 1.0)
		global_position = _from.lerp(_to, k) + Vector3.UP * sin(k * PI) * 5.0
		if fmod(_time, 0.05) < delta:
			FX.burst(global_position, FX.GOLD, 2, 2.0, 0.2, FX.Shape.TWINKLE, -4.0)
		if k >= 1.0:
			_here = true
			_beam.visible = true
			Sfx.play_at("shink", global_position, 0.0, 1.5)
			FX.ring(global_position + Vector3.UP * 0.1, 3.0, FX.WHITE, FX.EMBER, 0.4)
			FX.dust(global_position, 8, 4.0)
		return
	_stick.position.y = 1.45 + sin(_time * 2.6) * 0.16
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.dead or p.held:
		return
	var to := p.global_position - global_position
	if to.length() < 3.2:
		global_position += to.normalized() * minf(PULL * delta * (1.0 - to.length() / 4.0), to.length())
	if Vector2(to.x, to.z).length() < 1.5 and absf(to.y) < 2.4:
		p.heal(p.max_health)
		FX.star(p.global_position + Vector3.UP * 1.3, 3.0, FX.WHITE, Color("ff7a5a"), 0.25)
		FX.ring(p.global_position + Vector3.UP * 0.2, 4.2, FX.WHITE, FX.EMBER, 0.5)
		FX.sparks(p.global_position + Vector3.UP, Vector3.UP, FX.GOLD, 26, 12.0, 80.0)
		p.visual.look.flash(0.9)
		p.visual.kick_stretch(4.0)
		Sfx.play("ignite", 3.0, 1.5)
		Sfx.play("shink", -5.0, 1.4)
		get_tree().call_group("hud", "toast", "Good as new", 2.0)
		queue_free()
