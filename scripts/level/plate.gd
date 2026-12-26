@tool
class_name Plate
extends PuzzleSwitch
## Pressure plate. With `heavy` on, only a waterlogged Sponge can press it.

@export var size := 4.0
@export var heavy := true
@export var latch := true

var _top: MeshInstance3D
var _area: Area3D
var _told := 0.0

func _ready() -> void:
	_top = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(size, 0.24, size)
	_top.mesh = b
	_top.material_override = Block.material(Color("a84e6c") if heavy else Color("f5932a"))
	_top.position.y = 0.10
	add_child(_top)
	if heavy:
		_top.mesh = null
		var m := (load("res://models/house/button_plate.glb") as PackedScene).instantiate() as Node3D
		m.scale = Vector3(size / 5.0, 1.0, size / 5.0)
		_top.add_child(m)
	if Engine.is_editor_hint():
		return
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 6 | 1
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(size, 1.0, size)
	cs.shape = s
	cs.position.y = 0.5
	_area.add_child(cs)
	add_child(_area)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if latch and active:
		return
	_told -= delta
	var pressed := false
	var light := false
	for b in _area.get_overlapping_bodies():
		if b is Player:
			light = true
			pressed = pressed or not heavy
		elif b.is_in_group("weight"):
			pressed = true
		elif b is EnemyBase and not b.dead:
			pressed = pressed or not heavy or b.is_in_group("heavy")
	_top.position.y = lerpf(_top.position.y, -0.08 if pressed else (0.05 if light else 0.10), 10.0 * delta)
	if light and not pressed and _told <= 0.0:
		_told = 5.0
		get_tree().call_group("hud", "toast", "You're too light")
	if pressed and not active:
		Sfx.play_at("slam", global_position, -4.0, 1.4)
		FX.dust(global_position, 10, 6.0)
	set_active(pressed)
