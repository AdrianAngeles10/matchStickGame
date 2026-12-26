@tool
class_name Bell
extends Node3D
## A service bell. The interact button rings its note. Belongs to a BellSong.

@export var note := 0
@export var color := Color("ffc64a")
@export var tall := 1.3

const NOTES := [1.0, 1.125, 1.25, 1.5, 1.6875, 2.0]

var song: BellSong
var _dome: MeshInstance3D
var _mat: ShaderMaterial
var _glow := 0.0
var _wait := 0.0

func _ready() -> void:
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	solid.add_to_group("no_climb")
	add_child(solid)
	Block.build(solid, Vector3(0.9, tall, 0.9), Color("35234d"), true, Vector3(0, tall * 0.5, 0))
	Block.dress(solid, preload("res://models/train/bell_post.glb"), Vector3.ZERO, 0.0, Vector3(1, tall / 1.3, 1))
	_dome = MeshInstance3D.new()
	_dome.mesh = TrainRide.mesh_in("bell_dome")
	_dome.position.y = tall
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/flat_toon.gdshader")
	_mat.set_shader_parameter("color", color.darkened(0.35))
	_dome.material_override = _mat
	add_child(_dome)
	if not Engine.is_editor_hint():
		add_to_group("usable")

func use_spot(_p: Player) -> Vector3:
	return global_position + Vector3.UP * tall if song != null and not song.active and not song.showing else Vector3.INF

func use_word() -> String:
	return "Ring"

func use(_p: Player) -> void:
	if _wait > 0.0:
		return
	_wait = 0.22
	if song == null or song.showing:
		return
	ring()
	song.rung(self)

func ring() -> void:
	Sfx.play("bell", 1.0, NOTES[note % NOTES.size()], 0.0)
	_glow = 1.0
	_dome.scale = Vector3(1.25, 0.8, 1.25)
	_dome.create_tween().tween_property(_dome, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	FX.ring(global_position + Vector3.UP * (tall + 0.4), 1.8, color, Color("f6f7ea"), 0.3, true)

func _process(delta: float) -> void:
	_wait -= delta
	if _glow > 0.0:
		_glow = maxf(_glow - delta * 2.4, 0.0)
		_mat.set_shader_parameter("color", color.darkened(0.35 * (1.0 - _glow)))
		_mat.set_shader_parameter("glow", _glow * 1.2)
