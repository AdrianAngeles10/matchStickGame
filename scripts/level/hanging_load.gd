@tool
class_name HangingLoad
extends PuzzleSwitch
## Something heavy on a rope. Hook the ring in its rope, pull, and it comes down and stays:
## a step, a bridge, a weight on a plate. The node is where the load hangs.

@export var size := Vector3(5, 2, 5)
@export var color := Color("7a4a3a")
## How far it falls.
@export var drop := 8.0
## How long the rope above it is.
@export var rope := 6.0
## The hook goes back and forth along this.
@export var sway := Vector3.ZERO
@export var sway_seconds := 4.0
## Has to land here (within `near` meters), or it breaks and a new one is hung up.
@export var must_hit: NodePath
@export var near := 2.4
## Something that hangs on it and comes down with it (a powder keg).
@export var carries: NodePath
@export var words := ""
## Off: the rope is a chain. It only swings what it carries back and forth.
@export var cut := true

var falling := false
var landed := false
var _body: AnimatableBody3D
var _rope: MeshInstance3D
var _speed := 0.0
var _y := 0.0
var _clock := 0.0
var _off := Vector3.ZERO
var _broken := 0.0

func _ready() -> void:
	_body = AnimatableBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	_body.sync_to_physics = false
	add_child(_body)
	Block.build(_body, size, color)
	if words != "":
		for s: float in [1.0, -1.0]:
			var l := CityKit.text(_body, words, 120, Vector3(0, 0, s * (size.z * 0.5 + 0.03)))
			l.rotation.y = 0.0 if s > 0.0 else PI
			l.double_sided = false
	_rope = CityKit.disc(self, 0.13, rope, Vector3(0, size.y * 0.5 + rope * 0.5, 0), CityKit.paint(Color("e8b06c"), 0.5))
	if cut:
		CityKit.hoop(_rope, 0.75, Vector3(0, -(rope * 0.5 - minf(1.9, rope * 0.5)), 0), CityKit.paint(CityKit.RED, 0.6))
	if not Engine.is_editor_hint():
		add_to_group("hookable")

func hook_point() -> Vector3:
	# The end by the load, so nobody has to look straight up.
	return _rope.global_position + Vector3.DOWN * (rope * 0.5 - minf(1.9, rope * 0.5))

func hook_size() -> float:
	return 1.0

func wants_hook() -> bool:
	return cut and not falling and not landed and _broken <= 0.0

func on_yank(_p: Player, _way: Vector3) -> void:
	if not wants_hook():
		return
	falling = true
	_speed = 0.0
	_rope.visible = false
	FX.burst(hook_point(), Color("e8b06c"), 9, 6.0, 0.16, FX.Shape.PUFF, 9.0)
	Sfx.play_at("shink", hook_point(), 2.0, 0.6)
	Sfx.play_at("rope_creak", global_position, 2.0, 1.5)
	Sfx.play("whoosh", -2.0, 0.6)

func _place() -> void:
	_body.position = _off + Vector3.DOWN * _y
	if carries:
		var c := get_node_or_null(carries) as Node3D
		if c:
			c.global_position = _body.global_position + Vector3.DOWN * (size.y * 0.5 + 2.1)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or landed:
		return
	if _broken > 0.0:
		_broken -= delta
		if _broken <= 0.0:
			_y = 0.0
			_body.visible = true
			_rope.visible = true
			_solid(true)
			_place()
		return
	if not falling:
		if sway != Vector3.ZERO:
			_clock += delta
			_off = sway * sin(_clock / sway_seconds * TAU)
			_rope.position = _off + Vector3.UP * (size.y + rope) * 0.5
			_place()
		return
	_speed += 60.0 * delta
	_y = minf(_y + _speed * delta, drop)
	_place()
	# Whoever stands under it is knocked aside.
	var p := CityKit.hero(self)
	if p:
		var l := _body.to_local(p.global_position)
		if absf(l.x) < size.x * 0.5 + 0.3 and absf(l.z) < size.z * 0.5 + 0.3 and l.y < 0.0 and l.y > -size.y * 0.5 - 2.0:
			p.take_hit(_body.global_position, 1)
			p.global_position += Vector3(signf(l.x + 0.01) * (size.x * 0.5 + 0.8 - absf(l.x)), 0, 0) * global_basis.inverse()
	if _y >= drop:
		_land()

func _solid(on: bool) -> void:
	(_body.get_node("_Shape") as CollisionShape3D).set_deferred("disabled", not on)

func _land() -> void:
	falling = false
	var foot := _body.global_position + Vector3.DOWN * size.y * 0.5
	FX.dust(foot, 18, 8.0)
	FX.shake(0.5)
	Sfx.play_at("slam", foot, 4.0, 0.8)
	if must_hit:
		var goal := (get_node(must_hit) as Node3D).global_position
		if Vector2(goal.x - foot.x, goal.z - foot.z).length() > near:
			_broken = 1.6
			_body.visible = false
			_solid(false)
			FX.burst(foot + Vector3.UP, color.lightened(0.2), 20, 8.0, 0.4, FX.Shape.PUFF, -10.0)
			CityKit.toast(self, "Missed. They're hanging up another one", 2.0)
			return
	landed = true
	set_active(true)
