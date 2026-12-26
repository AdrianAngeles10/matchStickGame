class_name Sweeper
extends Node3D
## Something beside the track that whips past at full speed: a low signal to
## duck under, or a pole arm to jump over. Hits you if you're in its way.

@export var box := Vector3(17, 0.7, 0.8)
## On: ducking gets you under it.
@export var duck := false
@export var damage := 3

var _done := false
var _far := 0.0
var _ding := 0.0

func _ready() -> void:
	var paint := func(c: Color, glow: float) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/flat_toon.gdshader")
		m.set_shader_parameter("color", c)
		m.set_shader_parameter("glow", glow)
		return m
	# Striped, so you can see it coming.
	var n := maxi(3, roundi(box.x / 1.7))
	for i in n:
		_bar(Vector3(box.x / n, box.y, box.z), Vector3((i + 0.5) / n * box.x - box.x * 0.5, 0, 0), paint.call(Color("ffc64a") if i % 2 else Color("a03038"), 0.6))
	for s: float in ([-1.0, 1.0] if duck else [-1.0]):
		Block.fit(self, preload("res://models/train/signal_post.glb"), Vector3.ONE, Vector3(s * (box.x * 0.5 + 0.4), 0, 0))
	var l := OmniLight3D.new()
	l.light_color = Color("ff4a3a")
	l.light_energy = 6.0
	l.omni_range = 16.0
	l.position = Vector3(0, 1.2, 0)
	add_child(l)
	Sfx.play("signal_bell", -2.0)

func _bar(s: Vector3, at: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.position = at
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _physics_process(delta: float) -> void:
	var train := TrainRide.find(self)
	var step := (train.speed if train else 46.0) * delta
	var p := get_tree().get_first_node_in_group("player") as Player
	var before := global_position.z
	global_position.z += step
	_far += step
	if p == null or _far > 230.0:
		queue_free()
		return
	var pz := p.global_position.z
	if _done or before > pz + 0.4 or global_position.z < pz - 0.4:
		return
	_done = true
	Sfx.play("whoosh", 2.0, 0.7)
	var off := p.global_position - global_position
	var tall := 1.05 if p.walk and p.balance.low > 0.45 else 1.9
	if absf(off.x) > box.x * 0.5 + 0.3 or off.y > box.y * 0.5 or off.y + tall < -box.y * 0.5:
		return
	if p.walk:
		if not p.held:
			p.balance.knock_down(p, 1.0 if randf() < 0.5 else -1.0)
			p.take_hit(p.global_position + Vector3.FORWARD, damage, false)
	elif p.take_hit(p.global_position + Vector3.FORWARD * 2.0, damage, false):
		p.velocity = Vector3(0, 6, 15)
	Sfx.play("clang", 0.0, 0.8)
