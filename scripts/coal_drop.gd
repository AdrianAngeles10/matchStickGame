class_name CoalDrop
extends Node3D
## A lump of coal from way up. The ring on the floor shows where it lands.

const FROM := 26.0

var _wait := 1.0
var _full := 1.0
var _lump: MeshInstance3D

static func fall(parent: Node, at: Vector3, seconds: float) -> void:
	var c := CoalDrop.new()
	c._wait = seconds
	c._full = seconds
	parent.add_child(c)
	c.global_position = at
	FloorMark.put(parent, at, 1.7, seconds)

func _ready() -> void:
	add_to_group("boss_mess")
	_lump = Deaths._chunk(randf_range(1.0, 1.4))
	_lump.material_override = Deaths._solid(Color("35234d"))
	_lump.position.y = FROM
	add_child(_lump)

func _physics_process(delta: float) -> void:
	_wait -= delta
	var k := clampf(_wait / _full, 0.0, 1.0)
	_lump.position.y = FROM * (1.0 - pow(1.0 - k, 2.0)) + 0.4
	_lump.rotate_x(5.0 * delta)
	_lump.rotate_z(3.0 * delta)
	if _wait > 0.0:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and not p.dead:
		var to := p.global_position - global_position
		var off := Vector2(to.x, to.z).length()
		if off < 1.6 and to.y < 2.0 and to.y > -1.0:
			p.take_hit(global_position)
		elif off < 4.0 and absf(to.y) < 3.0:
			p.near_miss()
	Sfx.play_at("slam", global_position, -4.0, randf_range(1.1, 1.4))
	FX.dust(global_position, 7, 5.0)
	FX.burst(global_position + Vector3.UP * 0.4, Color("35234d"), 8, 7.0, 0.22, FX.Shape.PUFF, -16.0)
	FX.shake(0.16)
	for i in 3:
		var g := Deaths._gib(global_position + Vector3.UP * 0.5, Deaths._chunk(randf_range(0.16, 0.34)), Vector3(randf_range(-5, 5), randf_range(4, 8), randf_range(-5, 5)))
		(g.get_child(0) as MeshInstance3D).material_override = Deaths._solid(Color("35234d"))
		g.bounces = 1
	queue_free()
