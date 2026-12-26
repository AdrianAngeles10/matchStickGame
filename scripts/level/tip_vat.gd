@tool
class_name TipVat
extends Area3D
## A vat of the red stuff match heads are made of. Touch it while you're
## burning (you always are) and it goes off: up you go, at full Blaze.
## The node sits at the surface.

@export var size := Vector2(8, 8)
@export var power := 26.0
## Seconds you keep floating up before gravity gets its grip back.
@export var float_time := 0.8

var _wait := 0.0
var _top: MeshInstance3D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_top = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(size.x, 0.3, size.y)
	_top.mesh = b
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/level/tip_mix.gdshader")
	_top.material_override = m
	add_child(_top)
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(size.x, 1.2, size.y)
	cs.shape = s
	cs.position.y = -0.2
	add_child(cs)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_wait -= delta
	_top.position.y = lerpf(_top.position.y, 0.0, 1.0 - exp(-7.0 * delta))
	if _wait > 0.0:
		return
	for b in get_overlapping_bodies():
		if b is Player and not b.held and not b.dead:
			_wait = 0.35
			_top.position.y = -0.7
			b.launch(power, float_time)
			b.set_flame(Player.Flame.BLAZE, b.flame < Player.Flame.BLAZE)
			var at := Vector3(b.global_position.x, global_position.y + 0.2, b.global_position.z)
			FX.ring(at, 5.0, FX.GOLD, FX.RED, 0.45)
			FX.star(at + Vector3.UP * 0.6, 2.6, FX.WHITE, FX.EMBER, 0.2)
			FX.burst(at, FX.RED, 18, 12.0, 0.26)
			FX.burst(at, FX.EMBER, 20, 13.0, 0.36, FX.Shape.FLAME, 4.0)
			FX.shake(0.45)
			Sfx.play_at("wax_burst", at, 2.0, 0.8)
			Sfx.play_at("whoosh_blaze", at, 2.0, 0.8)
