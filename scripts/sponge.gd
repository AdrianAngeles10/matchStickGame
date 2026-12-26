extends EnemyBase
## Waterlogged slab that hops at you. Touching it douses your flame one size.
## Its body is simulated with springs, and hard hits send it bouncing and
## tumbling off floors and walls, spraying water, until it settles upright.

@export var sight := 13.0
@export var hop_speed := 7.5
@export_group("Squishy physics")
## Speed kept after bouncing off a surface.
@export_range(0.0, 0.95) var bounciness := 0.62
@export var wobble_stiffness := 150.0
@export var wobble_damping := 6.0
## Hits harder than this knock it off its feet.
@export var tumble_threshold := 9.0

var _wait := 1.0
var _squat := 0.0
var _airborne := false
var _soft := SquishBody.new()
var _tumbling := false
var _tumble_time := 0.0
var _spin := Vector3.ZERO
var _roll := Basis.IDENTITY
var _drip := 0.0

@onready var model: Node3D = $Visual/Model

func _ready() -> void:
	super()
	add_to_group("heavy")
	# Soggy things don't burn for long.
	burn_duration_scale = 0.6

func _on_hit() -> void:
	Sfx.play_at("sponge_squelch", global_position, -2.0, 1.3)
	var to_local := visual.global_basis.orthonormalized().inverse()
	var push := Vector3(velocity.x, 0, velocity.z)
	var dir := push.normalized() if push.length() > 0.1 else Vector3.FORWARD
	# Dent the side that was struck; water squirts out of the far side.
	_soft.poke(to_local * (-dir * 0.55) + Vector3.UP * 0.7, to_local * dir * 0.75)
	FX.splash(global_position + dir * 0.6 + Vector3.UP * 0.7, 10, 7.0)
	if velocity.length() >= tumble_threshold:
		_tumbling = true
		_tumble_time = 0.0
		# Spiked down? Keep it, the bounce will be huge.
		if velocity.y > -5.0:
			velocity.y = maxf(velocity.y, 6.0)
		_spin = Vector3.UP.cross(dir) * minf(velocity.length() * 0.8, 12.0) + Vector3.UP * randf_range(-2.0, 2.0)

# The springs replace the simple scale pop other enemies use.
func _squash() -> void:
	pass

func _on_ignited() -> void:
	Sfx.play_at("fizzle", global_position, -4.0, 0.8)
	FX.burst(global_position + Vector3.UP, FX.WHITE, 10, 3.0, 0.35, FX.Shape.PUFF, 5.0)

func _on_respawned() -> void:
	_soft.reset()
	_tumbling = false
	_spin = Vector3.ZERO
	_roll = Basis.IDENTITY
	model.transform = Transform3D.IDENTITY

func _explode(mid: Vector3, hot: bool) -> void:
	Deaths.sponge(self, mid, hot)

func death_color() -> Color:
	return FX.ROSE

func _behave(delta: float) -> void:
	_drip -= delta
	if _drip <= 0.0:
		_drip = randf_range(0.25, 0.6)
		FX.burst(global_position + Vector3(randf_range(-0.5, 0.5), 0.5, randf_range(-0.4, 0.4)), FX.DUSK, 1, 1.0, 0.08, FX.Shape.DROP, -16.0)
	if _tumbling:
		_tumble_time += delta
		stun = maxf(stun, 0.1)
		velocity.y -= gravity * 0.8 * delta
		return
	fall(delta)
	var p := player()
	if p == null:
		return
	var to := p.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	if flat.length() < body_radius + 0.45 and to.y > -1.4 and to.y < 1.3:
		if p.take_hit(global_position):
			Sfx.play_at("sponge_squelch", global_position, 5.0, 0.8)
			Sfx.play("fizzle", 2.0, 0.8)
			FX.splash(p.global_position + Vector3.UP * 1.2, 26, 9.0)
			FX.burst(p.global_position + Vector3.UP * 1.6, FX.WHITE, 8, 3.0, 0.4, FX.Shape.PUFF, 5.0)
			_soft.push_flat(8.0)
	angry = _squat > 0.0 or _airborne
	if stun > 0.0:
		_squat = 0.0
		return
	if not is_on_floor():
		return
	if _airborne:
		_airborne = false
		Sfx.play_at("sponge_squelch", global_position, -4.0)
		FX.splash(global_position + Vector3.UP * 0.1, 12, 5.0)
		FX.ring(global_position, 1.6, FX.DUSK, FX.NIGHT, 0.3)
	velocity.x = 0.0
	velocity.z = 0.0
	if _squat > 0.0:
		_squat -= delta
		# Press down against the springs, then let go.
		_soft._squash_v -= 62.0 * delta
		if _squat <= 0.0:
			var jump := flat.limit_length(6.0) * 1.3
			velocity = Vector3(jump.x, hop_speed, jump.z)
			_soft._squash_v = 7.0
			_airborne = true
	else:
		_wait -= delta
		if flat.length() < sight and aware():
			face(p.global_position, delta)
			if _wait <= 0.0:
				_wait = 1.3
				_squat = 0.45
				Sfx.play_at("tell", global_position, -6.0, 0.45)

func _after_move(before: Vector3, delta: float) -> void:
	if _tumbling:
		_bounce(before)
		_turn(delta)
	else:
		# Spring back upright.
		_roll = _roll.slerp(Basis.IDENTITY, 1.0 - exp(-11.0 * delta)).orthonormalized()
	var pivot := Vector3.UP * 0.62
	model.transform = Transform3D(_roll, pivot - _roll * pivot)
	_soft.stiffness = wobble_stiffness
	_soft.damping = wobble_damping
	_soft.step(velocity, visual.global_basis.orthonormalized().inverse(), delta)
	_soft.apply(look)

func _bounce(before: Vector3) -> void:
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		var speed := -before.dot(n)
		if speed < 2.6:
			continue
		var out := before.bounce(n)
		# Lose energy into the surface, keep most of the slide.
		velocity = out - n * out.dot(n) * (1.0 - bounciness)
		velocity -= (velocity - n * velocity.dot(n)) * 0.18
		_soft.push_flat(clampf(speed * 0.55, 1.5, 9.0))
		_spin = _spin * 0.6 + n.cross(velocity) * 0.55
		var hit := get_slide_collision(i).get_position()
		FX.splash(hit + n * 0.15, clampi(int(speed * 1.4), 5, 22), clampf(speed * 0.6, 3.0, 9.0))
		if n.y > 0.7:
			FX.ring(hit, clampf(speed * 0.18, 1.0, 2.6), FX.DUSK, FX.NIGHT, 0.3)
		Sfx.play_at("sponge_squelch", global_position, clampf(speed - 14.0, -10.0, 3.0), 1.1)
		return
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 0.1)
		velocity.z = move_toward(velocity.z, 0.0, 0.1)
		if velocity.length() < 2.0 or _tumble_time > 3.0:
			_tumbling = false
			_soft.push_flat(-4.0)
			stun = 0.35

func _turn(delta: float) -> void:
	if _spin.length() > 0.05:
		var local := visual.global_basis.orthonormalized().inverse() * _spin
		_roll = (Basis(local.normalized(), local.length() * delta) * _roll).orthonormalized()
	_spin = _spin.lerp(Vector3.ZERO, 0.4 * delta)
