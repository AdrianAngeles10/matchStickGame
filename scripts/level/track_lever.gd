@tool
class_name TrackLever
extends PuzzleSwitch
## A big lever. Pull it (interact button) and it flips. On a train, `leans` makes the whole thing
## lean over: off is left, on is right, and everything loose slides with it.

## Other levers that always agree with this one.
@export var linked: Array[NodePath] = []
@export var leans := false
## Can only be pulled once.
@export var once := false
@export var starts_on := false
## Said when you pull it.
@export var words := ""
## Won't budge until these are on, and what's said the moment they are.
@export var after: Array[NodePath] = []
@export var after_words := ""

var _stuck := false

var _arm: Node3D
var _knob: ShaderMaterial
var _wait := 0.0

func _ready() -> void:
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	solid.add_to_group("no_climb")
	add_child(solid)
	Block.build(solid, Vector3(1.8, 0.7, 1.0), Color("50588f"), false, Vector3(0, 0.35, 0))
	Block.dress(solid, preload("res://models/train/lever_base.glb"))
	_arm = Node3D.new()
	_arm.position.y = 0.6
	add_child(_arm)
	Block.fit(_arm, preload("res://models/train/lever_arm.glb"))
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.36
	s.height = 0.72
	s.radial_segments = 10
	s.rings = 6
	ball.mesh = s
	ball.position.y = 2.1
	_knob = ShaderMaterial.new()
	_knob.shader = preload("res://shaders/flat_toon.gdshader")
	ball.material_override = _knob
	_arm.add_child(ball)
	active = starts_on
	_show(0.0)
	if not Engine.is_editor_hint():
		add_to_group("usable")
		if not after.is_empty():
			_stuck = true
			_show(0.0)
			PuzzleSwitch.listen(self, after, false, func(on: bool) -> void:
				if on and _stuck:
					_stuck = false
					_show()
					FX.ring(global_position + Vector3.UP * 2.0, 3.0, FX.GOLD, FX.EMBER, 0.5, true)
					Sfx.play_at("shink", global_position, 2.0, 1.1)
					if after_words != "":
						# After whatever the fight itself has to say.
						get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
							get_tree().call_group("hud", "toast", after_words, 4.0)))

func _show(seconds := 0.3) -> void:
	_knob.set_shader_parameter("color", Color("4b3a72") if _stuck else (Color("ffc64a") if active else Color("a03038")))
	_knob.set_shader_parameter("glow", 0.6 if active else 0.25)
	var to := -0.65 if active else 0.65
	if seconds <= 0.0:
		_arm.rotation.z = to
	else:
		_arm.create_tween().tween_property(_arm, "rotation:z", to, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func use_spot(_p: Player) -> Vector3:
	return Vector3.INF if _stuck or (once and active) else global_position + Vector3.UP * 1.2

func use_word() -> String:
	return "Pull"

func use(_p: Player) -> void:
	if _stuck or _wait > 0.0 or (once and active):
		return
	_flip(not active)
	for path in linked:
		var l := get_node_or_null(path) as TrackLever
		if l:
			l._flip(active)
	Sfx.play_at("grate_clang", global_position, -3.0, 1.3)
	if words != "":
		get_tree().call_group("hud", "toast", words, 3.0)
	if leans:
		Sfx.play("skid", 0.0, 0.6)
		var train := TrainRide.find(self)
		if train:
			train.bank(1.0 if active else -1.0)

func _flip(on: bool) -> void:
	_wait = 0.8
	set_active(on)
	_show()

func _physics_process(delta: float) -> void:
	_wait -= delta
