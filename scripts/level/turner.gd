@tool
class_name Turner
extends AnimatableBody3D
## Something that turns a quarter every time one of its switches flips: a room
## with two doorways, a bridge, a sign. Whoever stands on it turns along.

## Boxes it's made of: middle and size, one of each per box, and how far each one
## is turned (degrees).
@export var middles: PackedVector3Array = []
@export var sizes: PackedVector3Array = []
@export var yaws: PackedFloat32Array = []
@export var color := Color("6a3260")
## Quarter turns it starts with.
@export var start := 0
@export var seconds := 0.7
@export var inputs: Array[NodePath] = []
## This high above the boxes nobody gets over them either. 0: he can.
@export var blocked_above := 0.0

var quarter := 0
var _from := 0.0
var _to := 0.0
var _k := 1.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	add_to_group("no_climb")
	var top: AnimatableBody3D = null
	if blocked_above > 0.0 and not Engine.is_editor_hint():
		top = AnimatableBody3D.new()
		top.collision_layer = 8
		top.collision_mask = 0
		top.sync_to_physics = false
		add_child(top)
	for i in middles.size():
		var turn := Basis(Vector3.UP, deg_to_rad(yaws[i] if i < yaws.size() else 0.0))
		var mi := CityKit.box(self, sizes[i], middles[i], Block.material(color if sizes[i].y > 1.5 else color.lightened(0.12)))
		mi.basis = turn
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = sizes[i]
		cs.shape = b
		cs.transform = Transform3D(turn, middles[i])
		add_child(cs)
		if top and sizes[i].y > 1.5:
			var c2 := CollisionShape3D.new()
			var b2 := BoxShape3D.new()
			b2.size = Vector3(sizes[i].x, blocked_above, sizes[i].z)
			c2.shape = b2
			c2.transform = Transform3D(turn, middles[i] + Vector3.UP * (sizes[i].y + blocked_above) * 0.5)
			top.add_child(c2)
	quarter = start
	_to = -start * PI * 0.5
	_from = _to
	rotation.y = _to
	if Engine.is_editor_hint():
		return
	for p in inputs:
		(get_node(p) as PuzzleSwitch).changed.connect(func(_on: bool) -> void: turn_once())

## Clockwise, seen from above.
func turn_once() -> void:
	quarter = posmod(quarter + 1, 4)
	_from = rotation.y
	_to -= PI * 0.5
	_k = 0.0
	Sfx.play_at("grate_clang", global_position, -2.0, 0.7)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _k >= 1.0:
		return
	_k = minf(_k + delta / seconds, 1.0)
	rotation.y = lerpf(_from, _to, smoothstep(0.0, 1.0, _k))
