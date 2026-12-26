extends EnemyBase
## Slow melee blob. Burning makes it melt and slow down.
## From further away it rips a lump out of its own head and throws it. The hole
## stays until the wax has grown back, and it can't throw again before that.

@export var move_speed := 2.6
@export var sight := 16.0
## Keeps to its post: turns after you and throws, but doesn't walk.
@export var stays := false
@export_group("Throwing")
@export var throws := true
## It throws between these distances.
@export var throw_from := 4.5
@export var throw_to := 17.0
## And no further above or below it than this.
@export var throw_high := 9.0
@export var regrow_seconds := 3.2

var melt := 0.0
var _windup := 0.0
var _cooldown := 0.0
var _drip := 0.0
var _soft := SquishBody.new()
## Seconds into a throw, or -1.
var _throw := -1.0
var _bite := 0.0
var _next_throw := randf_range(0.8, 2.6)
var _lump: Node3D
## Shared, so a crowd doesn't throw all at once.
static var _last_throw := -10.0

const RIP := 0.38
const LET_GO := 0.98
const DONE := 1.45
## Where the throwing hand is in each pose.
const HANDS := {"Grab": Vector3(0.34, 1.58, -0.46), "Raise": Vector3(0.60, 2.28, 0.10), "Throw": Vector3(0.40, 0.92, -1.42)}

@onready var body: MeshInstance3D = $Visual/Model.find_child("Body")

func _on_hit() -> void:
	Sfx.play_at("wax_squish", global_position, 2.0)
	FX.burst(global_position + Vector3.UP * 0.9, FX.BONE, 7, 6.0, 0.15, FX.Shape.DROP, -18.0)
	_windup = 0.0
	_drop_lump()

func _on_ignited() -> void:
	Sfx.play_at("wax_squish", global_position, 0.0, 0.7)

func _on_respawned() -> void:
	melt = 0.0
	_windup = 0.0
	_drop_lump()
	_bite = 0.0
	_next_throw = randf_range(0.8, 2.6)

func _explode(mid: Vector3, hot: bool) -> void:
	_drop_lump()
	Deaths.wax(self, mid, hot)

func death_color() -> Color:
	return FX.BONE

func _behave(delta: float) -> void:
	melt = move_toward(melt, 1.0 if is_burning() else 0.0, delta * (0.8 if is_burning() else 0.2))
	body.set_blend_shape_value(0, melt)
	if _throw < 0.0:
		_bite = move_toward(_bite, 0.0, delta / regrow_seconds)
	_next_throw -= delta
	_pose()
	angry = _windup > 0.0 or _cooldown > 1.1 or _throw >= 0.0
	if is_burning():
		_drip -= delta
		if _drip <= 0.0:
			_drip = 0.45
			FX.burst(global_position + Vector3.UP * 0.5, FX.BONE, 5, 3.0, 0.13, FX.Shape.DROP, -14.0)
			Sfx.play_at("wax_squish", global_position, -12.0, 1.4)

	_cooldown = maxf(_cooldown - delta, 0.0)
	fall(delta)
	var p := player()
	if stun > 0.0 or p == null or not is_on_floor():
		_drop_lump()
		return
	if not aware() and _windup <= 0.0 and _throw < 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var to := p.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var speed := move_speed * (1.0 - melt * 0.7)
	if _throw >= 0.0:
		_do_throw(p, delta)
	elif _windup > 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		_windup -= delta
		# Rear back so the swing can be read and dodged.
		_soft._lean_v += Vector3(0, 0, 34.0) * delta
		_soft._squash_v += 14.0 * delta
		if _windup <= 0.0:
			_cooldown = 1.4
			Sfx.play_at("wax_squish", global_position, 0.0, 1.2)
			_soft._lean_v = Vector3(0, 0, -15.0)
			_soft.push_flat(6.0)
			FX.burst(global_position + flat.normalized() + Vector3.UP * 0.5, FX.BONE, 12, 7.0, 0.17, FX.Shape.DROP, -18.0)
			FX.ring(global_position + flat.normalized(), 1.9, FX.BONE, FX.ROSE, 0.3)
			if flat.length() < 2.3 and absf(to.y) < 1.8 and sees(p):
				p.take_hit(global_position)
			else:
				swung(p, 2.3)
	elif flat.length() < 1.8 and absf(to.y) < 1.5 and _cooldown <= 0.0:
		_windup = 0.55
		Sfx.play_at("tell", global_position, 0.0, 0.6)
	elif _wants_throw(p, flat.length(), to.y):
		_throw = 0.0
		_last_throw = _now()
		Sfx.play_at("tell", global_position, -2.0, 0.75)
	elif flat.length() < sight and flat.length() > 1.4:
		face(p.global_position, delta)
		if stays or _ledge(flat.normalized()):
			speed = 0.0
		velocity.x = flat.normalized().x * speed
		velocity.z = flat.normalized().z * speed
	else:
		velocity.x = 0.0
		velocity.z = 0.0

## Nothing to stand on up ahead, and not just a step down either.
func _ledge(way: Vector3) -> bool:
	var at := global_position + way * (body_radius + 0.5) + Vector3.UP * 0.5
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 3.2, 1)).is_empty()

func _after_move(_before: Vector3, delta: float) -> void:
	_soft.damping = 9.0
	_soft.step(velocity, visual.global_basis.orthonormalized().inverse(), delta)
	_soft.apply(look)

# --- Throwing a piece of itself ----------------------------------------------

func _now() -> float:
	return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)

func _wants_throw(p: Player, far: float, up: float) -> bool:
	return throws and _next_throw <= 0.0 and _bite <= 0.0 and far > throw_from and far < throw_to \
		and absf(up) < throw_high and _now() - _last_throw > 0.7 and not p.dead and sees(p)

func _do_throw(p: Player, delta: float) -> void:
	var before := _throw
	_throw += delta
	velocity.x = 0.0
	velocity.z = 0.0
	if _throw < LET_GO:
		face(p.global_position, delta)
	if before < RIP and _throw >= RIP:
		# Off it comes.
		_bite = 1.0
		_lump = Deaths._blob(0.30, FX.EMBER if is_burning() else FX.BONE)
		get_parent().add_child(_lump)
		_place_lump()
		_lump.scale = Vector3.ONE * 0.3
		_lump.create_tween().tween_property(_lump, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_soft.poke(Vector3(0.24, 1.4, -0.4), Vector3(-0.3, -0.5, 0.2))
		Sfx.play_at("wax_burst", global_position, -7.0, 1.5)
		FX.burst(_lump.global_position, FX.BONE, 9, 5.0, 0.12, FX.Shape.DROP, -18.0)
	elif _throw > RIP and before < LET_GO - 0.2:
		# Leans back into it.
		_soft._lean_v += Vector3(0, 0, 9.0) * delta
	if before < LET_GO and _throw >= LET_GO:
		_soft._lean_v = Vector3(0, 0, -13.0)
		Sfx.play_at("whoosh", global_position, 0.0, 0.7)
		var from := _lump.global_position
		_lump.queue_free()
		_lump = null
		WaxBlob.throw(self, from, p, is_burning())
	if _throw >= DONE:
		_throw = -1.0
		_next_throw = randf_range(1.2, 3.4)
	elif _lump:
		_place_lump()

## Hit in the middle of it: the lump just falls down.
func _drop_lump() -> void:
	if _throw < 0.0:
		return
	_throw = -1.0
	_next_throw = randf_range(1.2, 2.4)
	if _lump:
		FX.burst(_lump.global_position, FX.BONE, 10, 4.0, 0.14, FX.Shape.DROP, -18.0)
		_lump.queue_free()
		_lump = null

func _weights() -> Dictionary:
	if _throw < 0.0:
		return {"Grab": 0.0, "Raise": 0.0, "Throw": 0.0}
	var grab := smoothstep(0.0, 0.22, _throw)
	var raise := smoothstep(RIP, RIP + 0.24, _throw)
	var fling := smoothstep(LET_GO - 0.07, LET_GO + 0.05, _throw)
	var back := 1.0 - smoothstep(LET_GO + 0.18, DONE, _throw)
	return {"Grab": grab * (1.0 - raise) * back, "Raise": raise * (1.0 - fling) * back, "Throw": fling * back}

func _pose() -> void:
	var w := _weights()
	for n: String in w:
		body.set("blend_shapes/" + n, w[n])
	# Pops back out at the end instead of slowly filling up.
	body.set("blend_shapes/Bite", minf(1.0, _bite * 2.5))

func _place_lump() -> void:
	var w := _weights()
	var at := Vector3.ZERO
	var sum := 0.001
	for n: String in w:
		at += HANDS[n] * w[n]
		sum += w[n]
	_lump.global_position = visual.to_global(at / sum)
	_lump.rotation = Vector3(_throw * 2.0, _throw * 3.0, 0)

func _exit_tree() -> void:
	if is_instance_valid(_lump):
		_lump.queue_free()
