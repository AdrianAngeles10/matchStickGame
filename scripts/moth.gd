extends EnemyBase
## Drawn to fire. Ember: ignores you. Flame: hovers and sometimes dives.
## Blaze: goes frantic and calls a swarm.

@export var swarm_size := 4
## True for the temporary extras spawned at Blaze.
@export var is_minion := false
## How far from home it will chase you. 0: anywhere.
@export var leash := 0.0
## Seconds between dives.
@export var dive_wait := Vector2(3.0, 4.5)

var _dive := 0.0
var _windup := 0.0
var _next_dive := 2.5
var _dive_vel := Vector3.ZERO
var _phase := randf() * TAU
var _flutter: AudioStreamPlayer3D
var _minions: Array = []
var _bit := false
var _powder := 0.0

@onready var wing_l: Node3D = $Visual/Model.find_child("WingL")
@onready var wing_r: Node3D = $Visual/Model.find_child("WingR")

func _ready() -> void:
	super()
	_flutter = Sfx.make_loop_3d("moth_flutter", self, -4.0)
	_flutter.play(randf() * 0.5)

func _set_sounds(on: bool) -> void:
	_flutter.playing = on

func _on_hit() -> void:
	Sfx.play_at("moth_flutter", global_position, 4.0, 1.8)
	FX.burst(global_position, FX.DUSK, 12, 4.0, 0.16, FX.Shape.PUFF, -2.0)
	_dive = 0.0
	_windup = 0.0

func die() -> void:
	super()
	if is_minion:
		queue_free()

func _explode(mid: Vector3, hot: bool) -> void:
	Deaths.moth(self, mid - Vector3.UP * 0.5, hot, is_minion)

func death_color() -> Color:
	return FX.DUSK

func clear_swarm() -> void:
	for m in _minions:
		if is_instance_valid(m):
			m.queue_free()
	_minions.clear()

func _call_swarm() -> void:
	var scene: PackedScene = load("res://scenes/moth.tscn")
	for i in swarm_size:
		var m = scene.instantiate()
		m.is_minion = true
		m.max_hp = 1
		m.respawn_time = 0.0
		m.scale = Vector3.ONE * 0.6
		m.position = global_position + Vector3(randf_range(-6, 6), randf_range(1, 4), randf_range(-6, 6))
		get_tree().current_scene.add_child(m)
		_minions.append(m)

func _behave(delta: float) -> void:
	var p := player()
	var t := _clock * 2.0 + _phase
	var diving := _dive > 0.0
	# Folded back in a dive, big slow-readable beats otherwise.
	var beat := -0.9 if diving else sin(_clock * 30.0) * 0.85 - 0.1
	wing_l.rotation.z = beat
	wing_r.rotation.z = -beat
	$Visual/Model.rotation.x = lerpf($Visual/Model.rotation.x, -0.5 if diving else 0.45, 10.0 * delta)
	angry = _windup > 0.0 or diving
	_powder -= delta
	if _powder <= 0.0:
		_powder = 0.05 if diving else 0.4
		FX.burst(global_position, FX.ROSE if diving else FX.DUSK, 1, 0.8, 0.13, FX.Shape.PUFF, -1.5)
	if p == null:
		return
	var chest := p.global_position + Vector3.UP
	var too_far := leash > 0.0 and home.origin.distance_to(chest) > leash
	var frenzy := p.flame == Player.Flame.BLAZE and (aware() or is_minion) and not too_far
	_flutter.pitch_scale = 1.35 if frenzy else 1.0
	if not is_minion:
		if frenzy and _minions.is_empty():
			_call_swarm()
		elif not frenzy and not _minions.is_empty():
			clear_swarm()
	if stun > 0.0:
		velocity = velocity.move_toward(Vector3.ZERO, 22.0 * delta)
		return

	var goal := home.origin + Vector3(cos(t * 0.6) * 2.5, sin(t * 1.7) * 0.5, sin(t * 0.6) * 2.5)
	var speed := 3.0
	var interested := (aware() or is_minion) and p.flame != Player.Flame.EMBER \
		and global_position.distance_to(chest) < (60.0 if frenzy else 16.0) and not too_far
	if interested:
		var orbit := 2.6 if frenzy else 4.5
		goal = chest + Vector3(cos(t) * orbit, 0.8 + sin(t * 2.3) * 0.6, sin(t) * orbit)
		speed = 13.0 if frenzy else 5.0
		face(chest, delta)
		_next_dive -= delta
		if _next_dive <= 0.0 and global_position.distance_to(chest) < 9.0:
			_next_dive = randf_range(0.8, 1.8) if frenzy else randf_range(dive_wait.x, dive_wait.y)
			_windup = 0.35
			Sfx.play_at("tell", global_position, -4.0, 1.5)
	else:
		_windup = 0.0
		_dive = 0.0
		face(goal, delta)

	if _windup > 0.0:
		_windup -= delta
		velocity = velocity.move_toward(Vector3.ZERO, 60.0 * delta)
		if _windup <= 0.0:
			_dive = 0.45
			_bit = false
			var fast := 18.0 if frenzy else 13.0
			var at := chest + p.get_platform_velocity() * (global_position.distance_to(chest) / fast)
			_dive_vel = (at - global_position).normalized() * fast
	elif _dive > 0.0:
		_dive -= delta
		velocity = _dive_vel
		if not _bit and global_position.distance_to(chest) < 1.0:
			_bit = true
			p.take_hit(global_position)
		elif not _bit and global_position.distance_to(chest) < 2.4:
			p.near_miss()
	else:
		var want := (goal - global_position).limit_length(1.0) * speed
		velocity = velocity.move_toward(want, (40.0 if frenzy else 18.0) * delta)
