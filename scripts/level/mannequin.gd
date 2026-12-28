@tool
class_name Mannequin
extends CharacterBody3D
## A shop dummy. Walks after him as long as nobody is looking at it, and stands
## stock still the moment he does. Heavy enough for a plate.

@export var speed := 6.5
@export var color := Color("d9b38a")
## Only moves while he's this close.
@export var reach := 32.0
## How close it gets.
@export var stop_at := 2.2
## Once all of these are on it stays where it is.
@export var done: Array[NodePath] = []

var _home: Transform3D
var _look: Node3D
var _step := 0.0
var _was := false
var _done := false

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | 8
	add_to_group("no_climb")
	add_to_group("weight")
	_look = Node3D.new()
	add_child(_look)
	var skin := CityKit.paint(color, 0.2)
	var coat := CityKit.paint(Color("6a3260"), 0.15)
	CityKit.disc(_look, 0.55, 0.2, Vector3(0, 0.1, 0), CityKit.paint(CityKit.INK, 0.0))
	CityKit.disc(_look, 0.09, 1.0, Vector3(0, 0.6, 0), CityKit.paint(CityKit.INK, 0.0))
	CityKit.disc(_look, 0.42, 1.26, Vector3(0, 1.58, 0), coat)
	CityKit.disc(_look, 0.55, 0.3, Vector3(0, 2.1, 0), coat)
	CityKit.box(_look, Vector3(1.5, 0.22, 0.22), Vector3(0, 2.05, 0), skin)
	CityKit.disc(_look, 0.34, 0.75, Vector3(0, 2.75, 0), skin)
	var cs := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.6
	s.height = 3.0
	cs.shape = s
	cs.position.y = 1.5
	add_child(cs)
	_home = transform
	if not Engine.is_editor_hint() and not done.is_empty():
		PuzzleSwitch.listen(self, done, false, func(on: bool) -> void: _done = on)

func go_home() -> void:
	transform = _home
	velocity = Vector3.ZERO
	FX.dust(global_position, 10, 5.0)

## On screen, with nothing in front of it.
func watched() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	for y: float in [0.4, 1.6, 2.8]:
		var at := global_position + Vector3.UP * y
		for x: float in [-0.7, 0.7]:
			var q := at + cam.global_basis.x * x
			if not cam.is_position_in_frustum(q):
				continue
			var ray := PhysicsRayQueryParameters3D.create(cam.global_position, q, 1, [get_rid()])
			if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				return true
	return false

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var p := CityKit.hero(self)
	velocity.y = velocity.y - 40.0 * delta if not is_on_floor() else -1.0
	velocity.x = 0.0
	velocity.z = 0.0
	if p and not p.held and not p.dead:
		var to := p.global_position - global_position
		to.y = 0.0
		var going := to.length() < reach and to.length() > stop_at and not _done and not watched()
		if going:
			velocity.x = to.normalized().x * speed
			velocity.z = to.normalized().z * speed
			_look.rotation.y = atan2(-to.x, -to.z)
			_step -= delta
			if _step <= 0.0:
				_step = 0.34
				Sfx.play_at("flick", global_position, 5.0, 0.55)
				_look.rotation.z = -0.12 if _look.rotation.z > 0.0 else 0.12
		elif _was:
			_look.rotation.z = 0.0
		_was = going
	move_and_slide()
