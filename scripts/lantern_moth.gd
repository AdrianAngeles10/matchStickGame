extends EnemyBase
## The Moth, evolved. It swallowed a fire of its own, so it doesn't care about
## yours any more. Climbs out of reach, curls its needle under and shoots three
## burning stings. Then it's out of breath and sinks down low: that's your turn.

@export var damage := 2
@export var sight := 26.0
@export var shots := 3
@export var shot_gap := 0.17
@export var shot_speed := 21.0

enum Mode { LOW, CLIMB, AIM, SHOOT }

const TAIL := Vector3(0, 0.30, 2.42)
const LOW_FOR := 2.1

var mode := Mode.LOW
var _t := 0.0
var _fired := 0
var _curl := 0.0
var _fed_up := 0
var _phase := randf() * TAU
var _side := 1.0
var _flutter: AudioStreamPlayer3D
var _glow: OmniLight3D

@onready var model: Node3D = $Visual/Model
@onready var wing_l: Node3D = $Visual/Model.find_child("WingL")
@onready var wing_r: Node3D = $Visual/Model.find_child("WingR")

func _make_look() -> ToonLook:
	return ToonLook.evolved($Visual, 100.0)

func _ready() -> void:
	super()
	burn_duration_scale = 0.5
	_t = randf_range(0.0, 1.0)
	_flutter = Sfx.make_loop_3d("moth_flutter", self, -1.0)
	_flutter.pitch_scale = 0.72
	_flutter.play(randf() * 0.5)
	_glow = OmniLight3D.new()
	_glow.light_color = FX.EMBER
	_glow.light_energy = 1.6
	_glow.omni_range = 7.0
	visual.add_child(_glow)

func _set_sounds(on: bool) -> void:
	_flutter.playing = on

## Can't be kept in a combo for long: a few hits and it tears itself loose.
func juggle(damage_: int, push: Vector3, lift: float, set_fire: bool) -> void:
	super(damage_, push, lift, set_fire)
	if juggles >= juggle_limit and not dead and not doomed:
		juggles = 0
		_air_hang = 0.0
		stun = 0.0
		velocity = Vector3(push.x, 0, push.z).normalized() * 6.0 + Vector3.UP * 13.0
		_go(Mode.CLIMB)
		Sfx.play_at("wing_flap", global_position, 3.0, 1.1)
		FX.ring(global_position, 2.6, FX.WHITE, FX.GOLD, 0.25, true)

func take_hit(amount: int, knock: Vector3, launch: float, set_fire: bool) -> void:
	super(amount, knock, launch, set_fire)
	# Enough of that: up and away, already taking aim.
	_fed_up += amount
	if _fed_up >= 6 and not dead and not doomed:
		_fed_up = 0
		stun = 0.0
		velocity = Vector3(knock.x, 0, knock.z).normalized() * 9.0 + Vector3.UP * 11.0
		_go(Mode.CLIMB)
		Sfx.play_at("wing_flap", global_position, 2.0, 1.2)

func _on_hit() -> void:
	Sfx.play_at("moth_flutter", global_position, 4.0, 1.4)
	FX.burst(global_position, FX.GOLD, 10, 5.0, 0.15, FX.Shape.TWINKLE, -2.0)
	FX.burst(global_position, FX.ROSE, 10, 4.0, 0.18, FX.Shape.PUFF, -2.0)
	# Knocked out of its aim.
	_go(Mode.LOW)

func _on_respawned() -> void:
	_go(Mode.LOW)

func _explode(mid: Vector3, _hot: bool) -> void:
	Deaths.lantern_moth(self, mid)

func death_color() -> Color:
	return FX.GOLD

func aim_point() -> Vector3:
	return global_position + Vector3.UP * 0.2

func _go(m: Mode) -> void:
	mode = m
	_t = 0.0
	_fired = 0
	_side = [-1.0, 1.0].pick_random() if m == Mode.LOW else _side

func _behave(delta: float) -> void:
	_t += delta
	var p := player()
	var aiming := mode in [Mode.AIM, Mode.SHOOT]
	# Slow heavy beats, quick little ones while it holds still to shoot.
	var beat := sin(_clock * (34.0 if aiming else 21.0)) * (0.30 if aiming else 0.62) - 0.08
	wing_l.rotation.z = beat
	wing_r.rotation.z = -beat
	_curl = move_toward(_curl, 1.0 if aiming else 0.0, delta * (3.4 if aiming else 2.2))
	model.rotation.x = lerpf(0.35, 1.95, smoothstep(0.0, 1.0, _curl))
	model.position.y = 0.05 * sin(_clock * 21.0)
	angry = aiming
	look.lava.set_shader_parameter("heat", lerpf(0.1, 1.3, _curl))
	_glow.position = visual.to_local(model.to_global(TAIL * 0.4))
	_glow.light_energy = 1.4 + _curl * 2.6
	if stun > 0.0:
		velocity = velocity.move_toward(Vector3.ZERO, 22.0 * delta)
		return
	if p == null or p.dead or not aware() or global_position.distance_to(p.global_position) > sight:
		if mode != Mode.LOW:
			_go(Mode.LOW)
		var around := home.origin + Vector3(cos(_clock * 0.8 + _phase) * 2.5, sin(_clock * 1.7) * 0.4, sin(_clock * 0.8 + _phase) * 2.5)
		face(around, delta)
		_fly(around, 3.0, 14.0, delta)
		return
	var chest := p.global_position + Vector3.UP
	var away := Vector3(global_position.x - chest.x, 0, global_position.z - chest.z)
	away = away.normalized() if away.length() > 0.3 else Vector3.BACK
	var ring := away.rotated(Vector3.UP, 0.5 * _side)
	face(chest, delta)
	match mode:
		Mode.LOW:
			_fly(chest + ring * 4.6 + Vector3.UP * (0.5 + sin(_clock * 3.0) * 0.3), 6.5, 22.0, delta)
			if _t > LOW_FOR and sees(p):
				_go(Mode.CLIMB)
		Mode.CLIMB:
			_fly(chest + ring * 8.0 + Vector3.UP * 3.6, 11.0, 34.0, delta)
			if _t > 0.7 and sees(p):
				_go(Mode.AIM)
				Sfx.play_at("tell", global_position, 0.0, 1.2)
				Sfx.play_at("flame_breath", global_position, -12.0, 1.6)
			elif _t > 3.0:
				_go(Mode.LOW)
		Mode.AIM:
			velocity = velocity.move_toward(Vector3.ZERO, 40.0 * delta)
			if fmod(_t, 0.06) < delta:
				FX.burst(muzzle(), FX.GOLD, 1, 1.5, 0.14, FX.Shape.FLAME, 2.0)
			if _t > 0.62:
				_go(Mode.SHOOT)
		Mode.SHOOT:
			velocity = velocity.move_toward(Vector3.ZERO, 30.0 * delta)
			if _fired < shots and _t >= _fired * shot_gap:
				_shoot(p)
			if _t > shots * shot_gap + 0.35:
				_go(Mode.LOW)

func _fly(goal: Vector3, speed: float, pull: float, delta: float) -> void:
	velocity = velocity.move_toward((goal - global_position).limit_length(1.0) * speed, pull * delta)

func muzzle() -> Vector3:
	return model.to_global(TAIL)

func _shoot(p: Player) -> void:
	_fired += 1
	var from := muzzle()
	var chest := p.global_position + Vector3.UP * 0.9
	# The first goes at you, the other two at where you're going.
	var ahead: Vector3 = p.velocity * Vector3(1, 0, 1) * from.distance_to(chest) / shot_speed * float([0.0, 0.5, 0.9][mini(_fired - 1, 2)])
	Sting.shoot(self, from, (chest + ahead - from).normalized() * shot_speed, damage)
	velocity += (global_position - chest).normalized() * 4.0
	Sfx.play_at("flick", global_position, 4.0, 0.7)
	Sfx.play_at("whoosh_blaze", global_position, -2.0, 1.7)
	FX.star(from, 0.9, FX.WHITE, FX.GOLD, 0.12)
