class_name EnemyBase
extends CharacterBody3D
## Shared health, knockback, burning and respawn logic.

@export var max_hp := 8
@export var body_radius := 0.6
## Seconds until it comes back after dying. 0 = only with the R key.
@export var respawn_time := 6.0
@export var gravity := 30.0
## Air hits it can take before it gets too heavy to keep up.
@export var juggle_limit := 26
## Longest it lasts after losing its last health in the air.
@export var burst_delay := 0.3
@export var model_height := 1.6
## Damage it takes, standing, before a launcher gets it off the ground. Until
## then it only rocks. 0: goes straight up.
@export var footing := 0
## How long it hangs in the air after each hit up there. 1 is normal.
@export var float_time := 1.0

var hp := 0
var dead := false
var burn_left := 0.0
var stun := 0.0
var home := Transform3D.IDENTITY
var burn_duration_scale := 1.0

var _burn_tick := 0.0
var _flames: CPUParticles3D
var _crackle: AudioStreamPlayer3D
var _respawn_left := 0.0
var _clock := 0.0
var _seen_left := 0.0
var _look_wait := randf() * 0.15

var look: ToonLook
## Set by enemies while they wind up or strike, to show the angry drawing.
var angry := false
## Seconds the HUD keeps showing this enemy's health bar.
var bar_time := 0.0
## Air hits taken since it last touched the ground.
var juggles := 0
## Out of health in mid-air: bursts a moment later, so the move that killed it
## gets to finish. More hits don't delay it.
var doomed := false
var _air_hang := 0.0
var _launched := false
var _ground_time := 0.0
var _doom_left := 0.0
var _footing_left := 0
var _steady := 0.0

@onready var visual: Node3D = $Visual

func _ready() -> void:
	add_to_group("enemy")
	collision_mask |= 8
	home = global_transform
	hp = max_hp
	_footing_left = footing
	look = _make_look()
	_flames = FX.fire(20, 0.30, 0.5, 5.0, body_radius * 0.8)
	_flames.position.y = 0.7
	_flames.emitting = false
	add_child(_flames)
	_crackle = Sfx.make_loop_3d("burn_loop", self)

## Enemies with their own drawings swap this out.
func _make_look() -> ToonLook:
	return ToonLook.new($Visual, model_height)

func player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

## Knows where he is: has seen him in the last few seconds. Walls block it.
func aware() -> bool:
	return _seen_left > 0.0

func _look_out(delta: float) -> void:
	_seen_left -= delta
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 0.15
	var p := player()
	if p and sees(p):
		_seen_left = 3.0

func sees(p: Player) -> bool:
	if p.global_position.distance_squared_to(global_position) > 4000.0:
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * minf(model_height, 1.2), p.global_position + Vector3.UP * 1.2, 1, [get_rid(), p.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func is_burning() -> bool:
	return burn_left > 0.0

func ignite(seconds: float) -> void:
	if dead:
		return
	if burn_left <= 0.0:
		_crackle.play()
		_flames.emitting = true
		FX.burst(global_position + Vector3.UP * 0.7, FX.EMBER, 10, 5.0, 0.3, FX.Shape.FLAME, 5.0)
		_burn_tick = 0.7
		_on_ignited()
	burn_left = maxf(burn_left, seconds * burn_duration_scale)

## In the air and fair game for air combos.
func is_airborne() -> bool:
	return not dead and not is_on_floor()

## Too worn out to be kept up any longer.
func is_heavy() -> bool:
	return juggles >= juggle_limit

## Solid all the way through: you can't pierce to the other side of it.
func is_solid() -> bool:
	return false

## The heavy ones have to be worn down before they go up. Gives the launch that's
## left of this hit.
func _brace(damage: int, launch: float) -> float:
	if footing <= 0 or dead or not is_on_floor():
		return launch
	_steady = 5.0
	_footing_left -= damage
	if launch <= 8.0 or _footing_left <= 0:
		return launch
	# Heels dug in.
	Sfx.play_at("clang", global_position, -7.0, 0.6)
	FX.dust(global_position, 7, 5.0)
	FX.ring(global_position + Vector3.UP * 0.1, body_radius * 2.4, FX.BONE, FX.SMOKE, 0.25)
	return 2.5

## Something of its just went past him.
func swung(p: Player, reach: float) -> void:
	var to := p.global_position - global_position
	if Vector2(to.x, to.z).length() < reach + 3.6 and absf(to.y) < 3.5:
		p.near_miss()

## A hit from an air combo: holds it up instead of knocking it away.
func juggle(damage: int, push: Vector3, lift: float, set_fire: bool) -> void:
	if dead:
		return
	if set_fire:
		ignite(3.0)
	juggles += 1
	_ground_time = 0.0
	# The last third of the limit it gets heavier and heavier.
	var tired := clampf((float(juggles) / juggle_limit - 0.66) / 0.34, 0.0, 1.0)
	# Less lift the higher it already is, so fights stay near the arena.
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3, global_position + Vector3.DOWN * 12.0, 1, [get_rid()])
	var ground := get_world_3d().direct_space_state.intersect_ray(q)
	var height: float = global_position.y - ground.position.y if ground else 12.0
	lift *= clampf(1.0 - (height - 3.5) / 3.0, 0.0, 1.0)
	velocity = push + Vector3.UP * lerpf(lift, minf(velocity.y, -7.0), tired)
	_air_hang = lerpf(0.8, 0.0, tired) * float_time
	stun = _air_hang + 0.3
	look.flash()
	_on_hit()
	_squash()
	_damage(damage)

func take_hit(damage: int, knock: Vector3, launch: float, set_fire: bool) -> void:
	if dead:
		return
	if set_fire:
		ignite(3.0)
	velocity = knock
	velocity.y = launch
	stun = 0.9 if launch > 8.0 else 0.35
	_air_hang = 0.0
	_ground_time = 0.0
	if launch > 8.0:
		_launched = true
	look.flash()
	_on_hit()
	_squash()
	_damage(damage)

func _damage(amount: int) -> void:
	hp -= amount
	bar_time = 4.0
	if hp > 0:
		return
	if doomed:
		return
	if max_hp > 1 and (_launched or juggles > 0):
		doomed = true
		_doom_left = burst_delay
	else:
		die()

func _squash() -> void:
	visual.scale = Vector3(1.35, 0.7, 1.35)
	create_tween().tween_property(visual, "scale", Vector3.ONE, 0.18)

func die() -> void:
	dead = true
	_reset_air()
	_respawn_left = respawn_time
	_explode(global_position + Vector3.UP * 0.7, is_burning())
	# Finishing something off gives a little health back.
	var p := player()
	if p and max_hp > 1 and p.global_position.distance_to(global_position) < 20.0:
		p.heal(1)
	_extinguish()
	visible = false
	$Shape.set_deferred("disabled", true)
	_set_sounds(false)

func respawn() -> void:
	dead = false
	_reset_air()
	visual.rotation.x = 0.0
	hp = max_hp
	bar_time = 0.0
	stun = 0.0
	velocity = Vector3.ZERO
	global_transform = home
	reset_physics_interpolation()
	_extinguish()
	visible = true
	visual.scale = Vector3.ONE
	$Shape.set_deferred("disabled", false)
	_set_sounds(true)
	_on_respawned()
	look.flash()
	FX.ring(global_position, 1.8, FX.WHITE, FX.DUSK, 0.35)
	FX.dust(global_position, 8, 4.0)

func _reset_air() -> void:
	doomed = false
	juggles = 0
	_air_hang = 0.0
	_launched = false

func _extinguish() -> void:
	burn_left = 0.0
	_crackle.stop()
	_flames.emitting = false

func _physics_process(delta: float) -> void:
	if dead:
		if _respawn_left > 0.0:
			_respawn_left -= delta
			if _respawn_left <= 0.0:
				respawn()
		return
	_clock += delta
	if burn_left > 0.0:
		burn_left -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.7
			_damage(1)
			if dead:
				return
		if burn_left <= 0.0:
			_extinguish()
	stun = maxf(stun - delta, 0.0)
	bar_time = maxf(bar_time - delta, 0.0)
	# Hanging in the air mid-combo: drift to a stop instead of falling.
	var hanging := _air_hang > 0.0 and not is_on_floor()
	var hold := velocity.move_toward(Vector3.ZERO, 26.0 * delta)
	_look_out(delta)
	_behave(delta)
	if hanging:
		_air_hang -= delta
		velocity = hold
	visual.rotation.x = lerpf(visual.rotation.x, 0.55 if hanging else 0.0, 1.0 - exp(-10.0 * delta))
	var before := velocity
	move_and_slide()
	_after_move(before, delta)
	_ground_time = _ground_time + delta if is_on_floor() else 0.0
	_doom_left -= delta
	if _ground_time > 0.1:
		juggles = 0
		if _launched:
			_footing_left = footing
		_launched = false
	_steady -= delta
	if _steady <= 0.0:
		_footing_left = footing
	if doomed and (_ground_time > 0.1 or _doom_left <= 0.0):
		die()
		return
	look.update(ToonLook.Face.HURT if stun > 0.0 else (ToonLook.Face.ATTACK if angry else ToonLook.Face.NORMAL), delta)
	if global_position.y < -12.0:
		die()

## The part of it closest to a point. Long enemies answer with more than their middle.
func spot_near(_from: Vector3) -> Vector3:
	return global_position

## Where the view looks while you're locked on to it. Lower than aim_point() on
## something really tall, or the view ends up on the floor looking up.
func look_point() -> Vector3:
	return aim_point()

## Where hits land and the lock-on marker sits.
func aim_point() -> Vector3:
	return global_position + Vector3.UP * minf(model_height * 0.5, 0.8)

## Turn to look at a point (yaw only).
func face(point: Vector3, delta: float) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.1:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-to.x, -to.z), minf(1.0, 8.0 * delta))

## Apply gravity and ground friction while knocked around.
func fall(delta: float) -> void:
	# Launched enemies hang a little so you can follow them up.
	var g := gravity * (0.55 if stun > 0.0 and velocity.y < 3.0 else 1.0)
	velocity.y -= g * delta
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)

# Overridden by each enemy.
func _behave(delta: float) -> void:
	fall(delta)
## Runs after collisions. `before` is the velocity going into them.
func _after_move(_before: Vector3, _delta: float) -> void:
	pass
func _on_hit() -> void:
	pass
func _on_ignited() -> void:
	pass
func _on_respawned() -> void:
	pass
func _set_sounds(_on: bool) -> void:
	pass
## How it goes out. `hot` is true if it was on fire. A plain puff unless an
## enemy has its own, see scripts/deaths.gd.
func _explode(mid: Vector3, _hot: bool) -> void:
	Sfx.play_at("enemy_die", mid, 2.0)
	FX.burst(mid, death_color(), 22, 9.0, 0.24)
	FX.burst(mid, FX.SMOKE, 9, 3.5, 0.45, FX.Shape.PUFF, 3.0)
	FX.star(mid, 2.4, FX.WHITE, death_color(), 0.24)
	FX.ring(mid, 2.6, FX.WHITE, death_color(), 0.35, true)
func death_color() -> Color:
	return Color.WHITE
