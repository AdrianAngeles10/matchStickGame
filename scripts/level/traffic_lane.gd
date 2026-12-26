@tool
class_name TrafficLane
extends Node3D
## Cars (or a tram with a door in the middle) going by in one line, over and over.
## They drive along +X. Turns red when its switch is on: everything brakes and
## stays where it is. Getting hit hurts, standing on the roof doesn't.

## From -half to +half meters. Beyond that they're inside a tunnel.
@export var half := 34.0
@export var speed := 15.0
@export var cars := 3
@export var size := Vector3(6, 2.8, 3)
## Leaves a doorway this wide in the middle of each one. 0: no doorway.
@export var doorway := 0.0
@export var colors: PackedColorArray = [Color("a03038"), Color("474a86"), Color("7a4a3a")]
@export var red: Array[NodePath] = []
@export_range(0.0, 1.0) var phase := 0.0

var stopped := false
var now := 0.0
var _clock := 0.0
var _list: Array[AnimatableBody3D] = []
var _hit_wait := 0.0

func _ready() -> void:
	for i in cars:
		var b := AnimatableBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		b.sync_to_physics = false
		b.add_to_group("no_climb")
		add_child(b)
		var c := colors[i % colors.size()]
		if doorway <= 0.0:
			_part(b, size, Vector3(0, size.y * 0.5 + 0.2, 0), c)
			CityKit.box(b, Vector3(size.x * 0.5, size.y * 0.3, size.z + 0.06), Vector3(-size.x * 0.05, size.y * 0.78, 0), CityKit.paint(CityKit.HOT, 0.5))
		else:
			var w := (size.x - doorway) * 0.5
			for s: float in [-1.0, 1.0]:
				_part(b, Vector3(w, size.y, size.z), Vector3(s * (doorway + w) * 0.5, size.y * 0.5 + 0.2, 0), c)
				CityKit.box(b, Vector3(w * 0.7, size.y * 0.25, size.z + 0.06), Vector3(s * (doorway + w) * 0.5, size.y * 0.66, 0), CityKit.paint(CityKit.HOT, 0.5))
			_part(b, Vector3(doorway, size.y * 0.2, size.z), Vector3(0, size.y * 0.9 + 0.2, 0), c)
			CityKit.box(b, Vector3(doorway, 0.08, size.z), Vector3(0, 0.04, 0), Block.material(c.darkened(0.2)))
		_list.append(b)
	_clock = phase * half * 2.0
	now = speed
	_place()
	if not Engine.is_editor_hint() and not red.is_empty():
		PuzzleSwitch.listen(self, red, true, func(on: bool) -> void: stopped = on)

func _part(b: Node3D, s: Vector3, at: Vector3, c: Color) -> void:
	var mi := CityKit.box(b, s, at, Block.material(c))
	mi.name = "Body"
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = s
	cs.shape = box
	cs.position = at
	b.add_child(cs)

func _place() -> void:
	for i in _list.size():
		var x := fposmod(_clock + i * half * 2.0 / cars, half * 2.0) - half
		var was := _list[i].position.x
		_list[i].position = Vector3(x, 0, 0)
		if absf(x - was) > half:
			_list[i].reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	now = move_toward(now, 0.0 if stopped else speed, delta * (speed / 0.35 if stopped else speed / 0.9))
	_clock += now * delta
	_place()
	_hit_wait -= delta
	if now < 4.0 or _hit_wait > 0.0:
		return
	var p := CityKit.hero(self)
	if p == null or p.dead or p.held:
		return
	for b in _list:
		var l := b.to_local(p.global_position)
		if l.y > size.y * 0.8 or l.y < -0.6 or absf(l.z) > size.z * 0.5 + 0.35:
			continue
		# In front of the bumper; in a tram's doorway, the edge that catches up with him.
		var caught := l.x > 0.0 and l.x < size.x * 0.5 + 1.0 if doorway <= 0.0 else absf(l.z) < size.z * 0.5 and l.x < -doorway * 0.5 + 0.7 and l.x > -doorway
		if caught:
			_hit_wait = 1.0
			if p.take_hit(b.global_position, 2, false):
				p.velocity = (global_basis.x * 14.0 + global_basis.z * (6.0 if l.z > 0.0 else -6.0)) + Vector3.UP * 9.0
				Sfx.play("grate_clang", 2.0, 0.8)
