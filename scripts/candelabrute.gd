extends EnemyBase
## The Wax Drip, evolved. Walks you down and swings the spiked club its left
## hand has hardened into. The swing goes all the way round the front of it:
## jump it, or roll in close behind the club.

@export var damage := 2
@export var move_speed := 3.4
@export var sight := 20.0
## It starts a swing when you are this close.
@export var swing_from := 4.2

## Seconds into the swing, or -1.
var swing := -1.0
var _cooldown := 1.0
var _hit := false
var _drip := 0.0
var _soft := SquishBody.new()
var _glow: OmniLight3D
var _sweep: Node3D
## Damage it has put up with since it last got to swing.
var _fed_up := 0

const WIND := 0.78
const DONE := 1.95
## [time, pose, where the club is]. It moves in straight lines between these.
const KEYS := [
	[0.0, "", Vector3(-1.24, 0.5, -0.8)], [0.45, "Back", Vector3(-1.78, 1.78, 1.12)], [WIND, "Back", Vector3(-1.78, 1.78, 1.12)],
	[0.87, "Side", Vector3(-2.42, 1.0, -0.66)], [0.96, "Front", Vector3(-0.25, 0.92, -2.06)], [1.06, "Across", Vector3(1.08, 0.98, -1.56)],
	[1.38, "Across", Vector3(1.08, 0.98, -1.56)], [DONE, "", Vector3(-1.24, 0.5, -0.8)],
]

@onready var body: MeshInstance3D = $Visual/Model.find_child("Body")
@onready var model: Node3D = $Visual/Model

func _make_look() -> ToonLook:
	return ToonLook.evolved($Visual, model_height)

func _ready() -> void:
	super()
	# Already on fire where it counts, so the rest of it doesn't burn for long.
	burn_duration_scale = 0.5
	_glow = OmniLight3D.new()
	_glow.light_color = FX.EMBER
	_glow.light_energy = 1.6
	_glow.omni_range = 8.0
	_glow.position = Vector3(0, 3.4, 0)
	visual.add_child(_glow)
	_sweep = Node3D.new()
	_sweep.position.y = 0.9
	visual.add_child(_sweep)

func take_hit(amount: int, knock: Vector3, launch: float, set_fire: bool) -> void:
	launch = _brace(amount, launch)
	# You can't just keep poking it: after a while it swings right through you.
	_fed_up += amount
	if _fed_up >= 9 and swing < 0.0 and launch < 8.0 and is_on_floor() and not dead:
		_start_swing()
		swing = 0.36
	# Too heavy to be knocked out of a swing by anything but a real launch.
	if swing > 0.35 and swing < 1.3 and launch < 8.0 and not dead:
		look.flash()
		Sfx.play_at("wax_squish", global_position, 2.0, 0.7)
		FX.burst(aim_point(), FX.BONE, 7, 6.0, 0.15, FX.Shape.DROP, -18.0)
		if set_fire:
			ignite(3.0)
		_damage(amount)
		return
	super(amount, knock * 0.6, launch * 0.9, set_fire)

func _on_hit() -> void:
	Sfx.play_at("wax_squish", global_position, 2.0, 0.75)
	FX.burst(global_position + Vector3.UP * 1.4, FX.BONE, 9, 7.0, 0.17, FX.Shape.DROP, -18.0)
	_stop_swing()

func _on_respawned() -> void:
	_stop_swing()
	_cooldown = 1.0

func _explode(mid: Vector3, _hot: bool) -> void:
	_stop_swing()
	Deaths.candelabrute(self, mid)

func death_color() -> Color:
	return FX.EMBER

func aim_point() -> Vector3:
	return global_position + Vector3.UP * 1.3

func _stop_swing() -> void:
	swing = -1.0
	_cooldown = maxf(_cooldown, 0.7)
	_pose()

func _behave(delta: float) -> void:
	_cooldown -= delta
	_drip -= delta
	if _drip <= 0.0:
		_drip = randf_range(0.3, 0.7)
		FX.burst(visual.to_global(Vector3([-1.24, 1.24].pick_random(), 2.6, 0)), FX.BONE, 1, 1.0, 0.09, FX.Shape.DROP, -14.0)
	_glow.light_energy = 1.5 + sin(_clock * 17.0) * 0.12 + (1.4 if swing >= 0.0 and swing < 1.1 else 0.0)
	angry = swing >= 0.0
	_pose()
	fall(delta)
	var p := player()
	if stun > 0.0 or p == null or not is_on_floor():
		return
	if swing >= 0.0:
		_swing(p, delta)
		return
	velocity.x = 0.0
	velocity.z = 0.0
	if not aware():
		return
	var to := p.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	face(p.global_position, delta)
	if flat.length() < swing_from and absf(to.y) < 2.4 and _cooldown <= 0.0 and not p.dead:
		_start_swing()
	elif flat.length() < sight and flat.length() > 2.2:
		# Shuffles in heaves instead of gliding.
		var heave := 0.55 + 0.45 * maxf(0.0, sin(_clock * 6.0)) * 1.6
		velocity.x = flat.normalized().x * move_speed * heave
		velocity.z = flat.normalized().z * move_speed * heave

func _start_swing() -> void:
	swing = 0.0
	_hit = false
	_fed_up = 0
	stun = 0.0
	Sfx.play_at("tell", global_position, 2.0, 0.42)
	Sfx.play_at("ignite", global_position, -8.0, 0.7)

func _swing(p: Player, delta: float) -> void:
	var before := swing
	swing += delta
	velocity.x = move_toward(velocity.x, 0.0, 60.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 60.0 * delta)
	if swing < WIND - 0.12:
		face(p.global_position, delta)
		_soft._lean_v += Vector3(0, 0, 11.0) * delta
	if before < WIND and swing >= WIND:
		# Throws its whole weight after it.
		var way := -visual.global_basis.z
		velocity.x = way.x * 10.0
		velocity.z = way.z * 10.0
		_soft._lean_v = Vector3(3.0, 0, -9.0)
		Sfx.play_at("whoosh_blaze", global_position, 5.0, 0.6)
		FX.slash_arc(_sweep, 3.3, 210.0, 2, 0.0, false, 0.7)
	if swing > WIND and swing < 1.12:
		var at := club()
		FX.burst(at, [FX.EMBER, FX.BONE].pick_random(), 2, 4.0, 0.2, FX.Shape.FLAME, -6.0)
		if not _hit and not p.dead and _reaches(p.global_position + Vector3.UP * 0.8, at) and sees(p) and p.take_hit(global_position, damage):
			_hit = true
			FX.impact(p.global_position + Vector3.UP, (p.global_position - global_position).normalized(), true, false)
			Sfx.play_at("slam", global_position, 0.0, 1.1)
		elif not _hit:
			swung(p, 3.0)
	if before < 1.06 and swing >= 1.06:
		# The club comes down on the boards.
		var at := club()
		FX.dust(Vector3(at.x, global_position.y, at.z), 8, 5.0)
		FX.shake(0.22)
		Sfx.play_at("slam", at, -5.0, 0.8)
	if swing >= DONE:
		swing = -1.0
		_cooldown = randf_range(0.9, 1.6)

## Anywhere along the arm counts, not just the ball on the end.
func _reaches(chest: Vector3, at: Vector3) -> bool:
	var from := global_position + Vector3.UP * 1.2
	var near := Geometry3D.get_closest_point_to_segment(chest, from, at)
	return near.distance_to(chest) < (1.35 if near.distance_to(at) < 0.8 else 0.95)

## Where the spiked ball is right now.
func club() -> Vector3:
	var k := _between()
	return model.to_global((KEYS[k.x][2] as Vector3).lerp(KEYS[int(k.x) + 1][2], k.y))

func _between() -> Dictionary:
	var t := maxf(swing, 0.0)
	for i in KEYS.size() - 1:
		if t <= KEYS[i + 1][0]:
			var f: float = inverse_lerp(KEYS[i][0], KEYS[i + 1][0], t)
			return {"x": i, "y": smoothstep(0.0, 1.0, f) if i in [0, 6] else f}
	return {"x": KEYS.size() - 2, "y": 1.0}

func _pose() -> void:
	var w := {"Back": 0.0, "Side": 0.0, "Front": 0.0, "Across": 0.0}
	var turn := 0.0
	if swing >= 0.0:
		var k := _between()
		for q: Array in [[KEYS[k.x][1], 1.0 - k.y], [KEYS[int(k.x) + 1][1], k.y]]:
			if q[0] != "":
				w[q[0]] += q[1]
		turn = w.Back * 0.55 - w.Front * 0.25 - w.Across * 0.6
	for n: String in w:
		body.set("blend_shapes/" + n, w[n])
	model.rotation.y = turn

func _after_move(_before: Vector3, delta: float) -> void:
	_soft.damping = 9.0
	_soft.step(velocity, visual.global_basis.orthonormalized().inverse(), delta)
	_soft.apply(look)
	look.flame.set_shader_parameter("wind", visual.global_basis.orthonormalized().inverse() * -velocity * 0.03)
