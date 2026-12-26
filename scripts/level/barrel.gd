class_name Barrel
extends Node3D
## One of the barrels from a BarrelRun.

var run: BarrelRun
var damage := 3
var body_radius := 1.3
var _drum: Node3D
var _slide := 0.0
var _gone := false

func _ready() -> void:
	add_to_group("hittable")
	_drum = Node3D.new()
	add_child(_drum)
	Block.fit(_drum, preload("res://models/train/cask.glb"))

func hit_center() -> Vector3:
	return global_position

func wants_hit() -> bool:
	return not _gone

func on_player_hit(_p: Player) -> void:
	_burst()

func _burst() -> void:
	if _gone:
		return
	_gone = true
	Sfx.play_at("slam", global_position, -2.0, 1.6)
	FX.burst(global_position, Color("8a4a3c"), 16, 9.0, 0.4, FX.Shape.PUFF, -14.0)
	FX.dust(global_position, 8, 6.0)
	queue_free()

func _physics_process(delta: float) -> void:
	var goal := run.side * run.lane
	_slide = move_toward(_slide, clampf((goal - position.x) * 2.2, -8.0, 8.0), 22.0 * delta)
	position.x += _slide * delta
	position.z += run.speed * delta
	_drum.rotation.x += run.speed / 1.15 * delta
	if position.z > run.length:
		_burst()
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.dead:
		return
	var d := p.global_position + Vector3.UP * 0.6 - global_position
	if absf(d.x) < 2.0 and absf(d.z) < 1.35 and d.y < 1.5 and d.y > -1.6 and p.take_hit(global_position, damage, false):
		p.velocity = Vector3(0, 6, 14)
		_burst()
