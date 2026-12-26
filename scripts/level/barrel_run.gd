class_name BarrelRun
extends Node3D
## Loose barrels rolling down the car toward you. The train rocks from side to
## side, and they roll to whichever side is lower. Slash one and it bursts.
## The node sits on the floor where they come out; they roll toward +Z.

@export var length := 56.0
## How far from the middle they end up, on either side.
@export var lane := 4.6
@export var rock_seconds := 3.4
@export var every := 0.75
@export var speed := 17.0

var side := 1.0
var _rock := 0.0
var _next := 0.4
var _in := false

func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	var l := to_local(p.global_position)
	var now := absf(l.x) < 9.5 and l.z > -3.0 and l.z < length + 4.0 and l.y > -2.0 and l.y < 12.0 and not p.dead
	var train := TrainRide.find(self)
	if now != _in:
		_in = now
		_rock = 0.0
		if train:
			train.bank(side if now else 0.0)
	if not now:
		return
	_rock += delta
	if _rock >= rock_seconds:
		_rock = 0.0
		side = -side
		Sfx.play("skid", -8.0, 0.5)
		if train:
			train.bank(side)
	_next -= delta
	if _next <= 0.0:
		_next = every
		var b := Barrel.new()
		b.run = self
		add_child(b)
		b.position = Vector3(side * lane + randf_range(-0.6, 0.6), 1.15, 0)
