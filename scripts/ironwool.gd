extends EnemyBase
## The Sponge, evolved: the toughest of the three. Stomps after you and brings
## both fists down. Every so often it throws its arms out and spins across the
## room like a top. Jump over the fists. When it stops it's dizzy, and that's
## when it really hurts.

@export var damage := 2
@export var sight := 22.0
@export var walk_speed := 3.0
@export var smash_from := 3.6
@export var smash_radius := 3.3
@export_group("Spin")
## Seconds between spins, picked at random between these.
@export var spin_wait := Vector2(6.0, 10.0)
@export var spin_seconds := 2.6
@export var spin_speed := 11.5
@export var spin_reach := 3.0
@export var dizzy_seconds := 1.8

enum Mode { WALK, SMASH, WINDUP, SPIN, DIZZY }

var mode := Mode.WALK
var _t := 0.0
var _cooldown := 1.0
var _next_spin := randf_range(3.0, 5.0)
var _turn := 0.0
var _fed_up := 0
var _turn_speed := 0.0
var _out := 0.0
var _up := 0.0
var _down := 0.0
var _whoosh := 0.0
var _step := 0.0
var _soft := SquishBody.new()

@onready var body: MeshInstance3D = $Visual/Model.find_child("Body")
@onready var model: Node3D = $Visual/Model

func _make_look() -> ToonLook:
	return ToonLook.evolved($Visual, model_height)

func _ready() -> void:
	super()
	add_to_group("heavy")
	burn_duration_scale = 0.4

func _go(m: Mode) -> void:
	mode = m
	_t = 0.0

func take_hit(amount: int, knock: Vector3, launch: float, set_fire: bool) -> void:
	if dead:
		return
	launch = _brace(amount, launch)
	if mode == Mode.SPIN:
		# Bounces off the steel.
		Sfx.play_at("clang", global_position, -2.0, 1.2)
		FX.sparks(aim_point(), knock.normalized() + Vector3.UP * 0.4, FX.GOLD, 10, 13.0, 60.0)
		look.flash(0.6)
		_damage(maxi(1, amount / 2))
		return
	# Poked too often, it stops caring and swings back.
	_fed_up += amount
	if _fed_up >= 11 and mode == Mode.WALK and launch < 8.0 and is_on_floor():
		_fed_up = 0
		stun = 0.0
		_go(Mode.WINDUP if _next_spin < 3.0 else Mode.SMASH)
		if mode == Mode.WINDUP:
			_next_spin = randf_range(spin_wait.x, spin_wait.y)
		Sfx.play_at("tell", global_position, 2.0, 0.45)
	if mode in [Mode.SMASH, Mode.WINDUP] and launch < 8.0:
		look.flash()
		_wet(knock)
		if set_fire:
			ignite(3.0)
		_damage(amount)
		return
	super(amount, knock * (0.7 if mode == Mode.DIZZY else 0.35), launch * (0.9 if mode == Mode.DIZZY else 0.75), set_fire)

func _wet(push: Vector3) -> void:
	Sfx.play_at("sponge_squelch", global_position, 0.0, 0.8)
	var dir := Vector3(push.x, 0, push.z).normalized() if push.length() > 0.1 else Vector3.FORWARD
	var local := model.global_basis.orthonormalized().inverse()
	_soft.poke(local * (-dir * 0.9) + Vector3.UP * 1.1, local * dir * 0.6)
	FX.splash(global_position + dir * 0.9 + Vector3.UP * 1.1, 9, 7.0)

func _on_hit() -> void:
	_wet(velocity)
	if mode != Mode.DIZZY:
		_go(Mode.WALK)

func _squash() -> void:
	pass

func _on_ignited() -> void:
	Sfx.play_at("fizzle", global_position, -4.0, 0.7)
	FX.burst(global_position + Vector3.UP * 1.6, FX.WHITE, 12, 3.0, 0.4, FX.Shape.PUFF, 5.0)

func _on_respawned() -> void:
	_soft.reset()
	_go(Mode.WALK)
	_turn = 0.0
	_turn_speed = 0.0
	_next_spin = randf_range(3.0, 5.0)

func _explode(mid: Vector3, hot: bool) -> void:
	Deaths.ironwool(self, mid, hot)

func death_color() -> Color:
	return FX.ROSE

func aim_point() -> Vector3:
	return global_position + Vector3.UP * 1.2

func _behave(delta: float) -> void:
	_t += delta
	_cooldown -= delta
	_next_spin -= delta
	angry = mode in [Mode.SMASH, Mode.WINDUP, Mode.SPIN]
	fall(delta)
	var p := player()
	var out := 0.0
	var up := 0.0
	var down := 0.0
	if p != null and (stun <= 0.0 or mode == Mode.DIZZY) and is_on_floor():
		var to := p.global_position - global_position
		var flat := Vector3(to.x, 0, to.z)
		match mode:
			Mode.WALK:
				_walk(p, flat, to.y, delta)
			Mode.SMASH:
				velocity.x = 0.0
				velocity.z = 0.0
				if _t < 0.62:
					up = 1.0
					if _t < 0.5:
						face(p.global_position, delta)
				else:
					down = 1.0 if _t < 1.15 else 0.0
					if _t - delta < 0.70 and _t >= 0.70:
						_smash(p, flat)
				if _t > 1.5:
					_go(Mode.WALK)
					_cooldown = randf_range(0.7, 1.4)
			Mode.WINDUP:
				velocity.x = 0.0
				velocity.z = 0.0
				out = 1.0
				# Winds itself up the wrong way first.
				_turn_speed = move_toward(_turn_speed, -3.2, 9.0 * delta)
				_soft._squash_v -= 24.0 * delta
				if _t > 0.85:
					_go(Mode.SPIN)
					velocity = flat.normalized() * 4.0
					_soft._squash_v = 6.0
					Sfx.play_at("whoosh_blaze", global_position, 5.0, 0.5)
			Mode.SPIN:
				out = 1.0
				_spin(p, flat, to.y, delta)
			Mode.DIZZY:
				velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
				_soft._lean_v += Vector3(cos(_t * 7.0), 0, sin(_t * 7.0)) * 16.0 * delta
				if _t > dizzy_seconds:
					_go(Mode.WALK)
					_cooldown = 0.5
	_out = move_toward(_out, out, delta * 5.0)
	_up = move_toward(_up, up, delta * (14.0 if down > 0.0 else 4.5))
	_down = move_toward(_down, down, delta * (16.0 if down > 0.0 else 3.0))
	body.set("blend_shapes/Out", smoothstep(0.0, 1.0, _out))
	body.set("blend_shapes/Up", smoothstep(0.0, 1.0, _up))
	body.set("blend_shapes/Down", _down)
	if mode not in [Mode.WINDUP, Mode.SPIN]:
		_turn_speed = move_toward(_turn_speed, 0.0, 26.0 * delta)
		if absf(_turn_speed) < 0.1:
			_turn = lerp_angle(_turn, 0.0, 1.0 - exp(-8.0 * delta))
	_turn = wrapf(_turn + _turn_speed * delta, -PI, PI)
	model.rotation.y = _turn

func _walk(p: Player, flat: Vector3, up: float, delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if not aware() or p.dead or flat.length() > sight:
		return
	face(p.global_position, delta)
	if _next_spin <= 0.0 and flat.length() < 15.0 and absf(up) < 2.5:
		_next_spin = randf_range(spin_wait.x, spin_wait.y)
		_go(Mode.WINDUP)
		Sfx.play_at("tell", global_position, 3.0, 0.4)
		Sfx.play_at("shink", global_position, 0.0, 0.7)
		return
	if flat.length() < smash_from and absf(up) < 2.4 and _cooldown <= 0.0:
		_go(Mode.SMASH)
		Sfx.play_at("tell", global_position, 0.0, 0.5)
		return
	if flat.length() > 2.6:
		# Stomp, stomp: moves on each step and stops in between.
		var before := _step
		_step += delta * 2.1
		var push := maxf(0.0, sin(_step * PI)) * 1.5
		velocity.x = flat.normalized().x * walk_speed * push
		velocity.z = flat.normalized().z * walk_speed * push
		if floorf(before) != floorf(_step):
			_soft.push_flat(3.5)
			Sfx.play_at("sponge_squelch", global_position, -5.0, 0.7)
			Sfx.play_at("slam", global_position, -16.0, 1.3)
			FX.dust(global_position, 4, 3.0)
		_soft._lean_v.x += cos(_step * PI) * 9.0 * delta

func _smash(p: Player, flat: Vector3) -> void:
	var at := global_position - visual.global_basis.z * 1.4
	_soft.push_flat(9.0)
	Sfx.play_at("slam", at, 5.0, 0.8)
	Sfx.play_at("clang", at, -4.0, 0.7)
	FX.shake(0.45)
	FX.ring(at + Vector3.UP * 0.1, smash_radius, FX.WHITE, FX.DUSK, 0.35)
	FX.dust(at, 12, 7.0)
	FX.splash(at + Vector3.UP * 0.3, 16, 8.0)
	# A jump gets you over it.
	if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < smash_radius \
			and absf(p.global_position.y - global_position.y) < 0.9 and flat.length() < 5.0 and sees(p):
		p.take_hit(global_position, damage)
	else:
		swung(p, smash_radius)

func _spin(p: Player, flat: Vector3, up: float, delta: float) -> void:
	var left := spin_seconds - _t
	_turn_speed = move_toward(_turn_speed, 21.0 if left > 0.35 else 9.0, 70.0 * delta)
	# Chases, but it's a heavy thing to steer.
	var want := flat.normalized() * spin_speed if left > 0.35 and not p.dead else Vector3.ZERO
	# (30 of this only pays for the floor friction in fall().)
	velocity.x = move_toward(velocity.x, want.x, 54.0 * delta)
	velocity.z = move_toward(velocity.z, want.z, 54.0 * delta)
	_whoosh -= delta
	if _whoosh <= 0.0:
		_whoosh = 0.24
		Sfx.play_at("whoosh", global_position, 3.0, 0.6)
		FX.ring(global_position + Vector3.UP * 1.1, spin_reach, FX.WHITE, FX.DUSK, 0.22)
		FX.dust(global_position, 5, 6.0)
	if fmod(_t, 0.05) < delta:
		var fist := model.to_global(Vector3([-2.55, 2.55].pick_random(), 1.18, -0.15))
		FX.burst(fist, [FX.DUSK, FX.WHITE].pick_random(), 2, 5.0, 0.12, FX.Shape.DROP, -10.0)
	if flat.length() < spin_reach + 0.25 and up > -2.2 and up < 1.35 and sees(p) and p.take_hit(global_position, damage):
		Sfx.play_at("clang", global_position, 2.0, 0.8)
		FX.sparks(p.global_position + Vector3.UP, flat.normalized(), FX.GOLD, 14, 15.0, 60.0)
	elif flat.length() < spin_reach + 1.2 and sees(p):
		p.near_miss()
	if left <= 0.0:
		_go(Mode.DIZZY)
		Sfx.play_at("sponge_squelch", global_position, 3.0, 0.6)
		FX.star(global_position + Vector3.UP * 2.7, 1.2, FX.WHITE, FX.GOLD, 0.3)

func _after_move(before: Vector3, delta: float) -> void:
	if mode == Mode.SPIN:
		# Ricochets off walls instead of grinding along them.
		for i in get_slide_collision_count():
			var n := get_slide_collision(i).get_normal()
			var flat := Vector3(before.x, 0, before.z)
			if absf(n.y) < 0.4 and -flat.dot(n) > 3.0:
				velocity = flat.bounce(n) * 0.85
				var at := get_slide_collision(i).get_position() + Vector3.UP
				Sfx.play_at("clang", at, 2.0, 0.7)
				FX.sparks(at, n, FX.GOLD, 16, 15.0, 70.0)
				FX.shake(0.25)
				break
	_soft.stiffness = 130.0
	_soft.damping = 6.5
	_soft.step(velocity, model.global_basis.orthonormalized().inverse(), delta)
	_soft.apply(look)
	if mode == Mode.DIZZY and stun <= 0.0:
		stun = 0.05     # shows the dazed face, and lets big hits throw it
