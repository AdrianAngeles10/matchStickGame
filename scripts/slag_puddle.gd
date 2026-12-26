class_name SlagPuddle
extends Node3D
## Burning floor. Hurts while you stand in it; jump over it.

var radius := 1.6
var _life := 3.0
var _age := 0.0

static func spill(parent: Node, at: Vector3, r: float, seconds: float) -> void:
	var s := SlagPuddle.new()
	s.radius = r
	s._life = seconds
	parent.add_child(s)
	s.global_position = at

func _ready() -> void:
	add_to_group("slag")
	(func() -> void: Deaths._splat(global_position, radius * 1.25, _life, FX.EMBER, FX.RED, FX.GOLD)).call_deferred()
	var f := FX.fire(6, 0.24, 0.5, 2.5, radius * 0.6)
	f.position.y = 0.25
	add_child(f)

func _physics_process(delta: float) -> void:
	_age += delta
	if _age > _life:
		queue_free()
		return
	# Gives you a moment to see it.
	if _age < 0.18 or _age > _life - 0.35:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and p.is_on_floor():
		var d := p.global_position - global_position
		if absf(d.y) < 0.7 and Vector2(d.x, d.z).length() < radius * 0.85:
			p.take_hit(global_position)
