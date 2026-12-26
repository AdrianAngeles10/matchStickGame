@tool
class_name MarketScales
extends PuzzleSwitch
## A shop scale the size of a house. One pan holds an iron weight, sacks hang over
## the other. Pull the right sacks down until it balances. The lever on its post
## clears the pan again. The node stands on the floor under the beam.

@export var iron := 10
@export var sacks: PackedInt32Array = [1, 3, 4, 5, 8]
## How far each pan is from the middle, and how high they are when it balances.
@export var arm := 8.0
@export var tall := 4.8
@export var words := "Three sacks. Not one more"
## A lever that clears the pan.
@export var again: NodePath

const PAN := Vector3(9, 0.6, 9)

var weight := 0
var _pans: Array[AnimatableBody3D] = []
var _beam: Node3D
var _hung: Array[ScaleSack] = []
var _tilt := 0.0
var _still := 0.0

func _ready() -> void:
	var steel := CityKit.paint(Color("50588f"), 0.15)
	for x: float in [-1.0, 1.0]:
		var b := AnimatableBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		b.sync_to_physics = false
		add_child(b)
		Block.build(b, PAN, Color("bd7446"))
		_pans.append(b)
	var post := StaticBody3D.new()
	post.collision_layer = 1
	post.collision_mask = 0
	post.add_to_group("no_climb")
	post.position = Vector3(0, 8.5, 0)
	add_child(post)
	Block.build(post, Vector3(1.6, 17.0, 1.6), Color("50588f"))
	_beam = Node3D.new()
	_beam.position.y = 17.0
	add_child(_beam)
	CityKit.box(_beam, Vector3(arm * 2.0 + 1.0, 0.6, 0.8), Vector3.ZERO, steel)
	for i in 2:
		for x: float in [-3.6, 3.6]:
			CityKit.rod(_pans[i], 0.06, Vector3(x, 0.3, 0), Vector3(0, 12.2, 0), steel)
	CityKit.box(_pans[0], Vector3(3.4, 2.4, 3.4), Vector3(0, 1.5, -1.5), CityKit.paint(CityKit.INK.lightened(0.18), 0.1))
	CityKit.text(_pans[0], str(iron), 200, Vector3(0, 1.5, 0.25))
	CityKit.text(self, words, 90, Vector3(0, 10.4, 0.95), Color("f7e3b4"))
	for i in sacks.size():
		var s := ScaleSack.new()
		s.weight = sacks[i]
		var col := i - (sacks.size() - 1) * 0.5
		s.position = Vector3(arm + col * 1.9, 17.0 + (i % 2) * 2.6, 2.6)
		s.dropped.connect(_on_sack)
		add_child(s)
		_hung.append(s)
	_place()
	if again and not Engine.is_editor_hint():
		(get_node(again) as PuzzleSwitch).changed.connect(func(_on: bool) -> void: clear())

func _on_sack(s: ScaleSack) -> void:
	weight += s.weight
	Sfx.play_at("slam", s.global_position, 0.0, 1.2)
	_still = 0.0

## All the sacks back up.
func clear() -> void:
	if active:
		return
	weight = 0
	for s in _hung:
		s.hang()
	Sfx.play_at("grate_clang", global_position, 0.0, 0.9)

func pan_height(i: int) -> float:
	return tall + _tilt * (1.0 if i == 0 else -1.0)

func _place() -> void:
	for i in 2:
		_pans[i].position = Vector3(arm * (-1.0 if i == 0 else 1.0), pan_height(i), 0)
	_beam.rotation.z = -atan2(_tilt, arm)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	# Every pound of difference is half a meter.
	var goal := clampf((weight - iron) * 0.42, -4.2 if weight < iron else 0.0, 4.2)
	_tilt = lerpf(_tilt, goal, 1.0 - exp(-3.0 * delta))
	_place()
	for s in _hung:
		if s.down and not s.falling:
			s.global_position = _pans[1].to_global(s.rest)
		elif s.falling and s.global_position.y <= _pans[1].global_position.y + 0.9:
			s.land(_pans[1])
	if not active and weight == iron:
		_still += delta
		if _still > 1.1:
			set_active(true)
			Sfx.play("ignite", 2.0, 1.4)
			CityKit.toast(self, "Balanced", 1.6)
