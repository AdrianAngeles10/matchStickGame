class_name CameraRig
extends Node3D
## Third-person camera: looks ahead, leans, punches in on hits, and drops
## into its own low chase view while you surf.

## Closer than this and it starts looking for a better place.
const ROOMY := 3.6
@export var mouse_sensitivity := 0.0026
@export var stick_sensitivity := 3.2
@export var distance := 7.5
@export var base_fov := 75.0
@export var max_fov := 108.0
@export_group("Movement")
## Turns all the extra motion below up or down. 0 is a perfectly steady camera.
@export_range(0.0, 1.5) var motion := 1.0
## How far the view slides toward where you're going, in meters.
@export var look_ahead := 2.0
## Tilt when you strafe and turn, in degrees.
@export var lean := 2.5
## Strength of the zoom punch on hits and dashes.
@export var punch_power := 1.0
@export_group("Surf view")
@export var surf_distance := 5.4
## Widest view while surfing, in degrees.
@export var surf_fov := 96.0
## How far the camera rolls with the ramp, in degrees.
@export var surf_roll := 20.0
## How quickly it swings in behind you. Moving the mouse pauses it.
@export var surf_follow := 3.2

## The focus keeps a bigger distance from walls than the camera does. If they
## were equal it could start out touching a ceiling and slip through it.
const FOCUS_RADIUS := 0.36
const RADIUS := 0.24

var yaw := 0.0
var pitch := -0.28
## 0 = normal view, 1 = surf view.
var surf_view := 0.0
## True when the camera is squeezed right up against the player.
var too_close := false
## How far it has swung up to look down over him, with a wall at its back.
var _over := 0.0
## 0 behind him, 1 over his right shoulder.
var _shoulder := 0.0
var _swing := 0.0
var _line := 0.0

## The train rocking under him, in radians.
var rock := 0.0
var _shake := 0.0
var _mouse_speed := 0.0026
var _stick_speed := 3.2
var _wider := 0.0
var _flip := Vector2.ONE
var _time := 0.0
var _mouse_wait := 0.0
var _fov := 75.0
var _punch := 0.0
var _punch_v := 0.0
var _push := Vector3.ZERO
var _push_v := Vector3.ZERO
var _dip := 0.0
var _dip_v := 0.0
var _lead := Vector3.ZERO
var _roll := 0.0
var _tip := 0.0
var _length := 7.5
var _noise := FastNoiseLite.new()
var _ball := SphereShape3D.new()
## 0..1, how much the lock-on is steering the view.
var _lock_view := 0.0
var _flick := 0.0
var _flick_wait := 0.0
var _filming := false
var _film_from := Vector3.ZERO
var _film_at := Vector3.ZERO
var _film_now := Vector3.ZERO
var _film_fov := 60.0
var _film_ease := 3.0

@onready var arm: Node3D = $Arm
@onready var camera: Camera3D = $Arm/Camera
@onready var player: Player = get_parent()
@onready var _motion_was := motion

func _ready() -> void:
	top_level = true
	_length = distance
	_fov = base_fov
	_noise.frequency = 1.0
	global_position = player.global_position + Vector3.UP * 1.6
	FX.shake_requested.connect(_on_shake)
	_read_settings("")
	if Settings.it:
		Settings.it.changed.connect(_read_settings)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## What the player picked in the settings. The numbers at the top are what 50
## (or 100, or 75 degrees) stands for.
func _read_settings(what: String) -> void:
	_mouse_speed = mouse_sensitivity * pow(2.0, (Settings.value("mouse") - 50) / 25.0)
	_stick_speed = stick_sensitivity * pow(2.0, (Settings.value("stick") - 50) / 40.0)
	motion = _motion_was * Settings.part("motion")
	_flip = Vector2(-1.0 if Settings.value("flip_x") else 1.0, -1.0 if Settings.value("flip_y") else 1.0)
	_wider = Settings.value("fov") - 75.0
	if what in ["", "fov"] and not _filming:
		# The game is stopped while you change it, so show it now.
		_fov = base_fov + _wider
		camera.fov = _fov

## The most it ever shakes while you're playing. Cutscenes may go to 0.8.
const SHAKE_MOST := 0.42

## Five enemies hit at once shake it hardly more than one does: the biggest knock
## counts, the rest only add a little.
func _on_shake(a: float) -> void:
	a *= Settings.part("shake")
	if _filming or a < 0.05:
		_shake = minf(_shake + a, 0.8 if _filming else maxf(_shake, SHAKE_MOST))
	else:
		# Something really big (a boss landing) is allowed past it, on its own.
		var most := maxf(SHAKE_MOST, minf(a, 0.6))
		_shake = maxf(_shake, minf(maxf(_shake, a) + minf(_shake, a) * 0.12, most))

## A small downward knock each time a foot lands.
func step(power: float) -> void:
	_dip_v -= 0.15 * power

## The view drops and bounces back after a fall.
func land(fall_speed: float) -> void:
	_dip_v -= clampf((fall_speed - 9.0) * 0.16, 0.0, 3.4)

## Zoom out and spring back: dashes and bursts of speed.
func kick(degrees: float) -> void:
	_punch_v += degrees * 24.0 * punch_power * motion

## Zoom in at once, then spring back: hits. Bigger number, harder punch.
func punch(degrees: float) -> void:
	_punch = maxf(_punch - degrees * punch_power * motion, -16.0)

## Knocks the camera a little way in a direction.
func shove(dir: Vector3, power: float) -> void:
	_push_v = (_push_v + dir * power * motion).limit_length(maxf(_push_v.length(), 9.0))

## Jump straight to the player, with no swoop. Used after respawning.
func snap() -> void:
	surf_view = 0.0
	_lead = Vector3.ZERO
	_roll = 0.0
	_tip = 0.0
	_length = distance
	global_position = _free(player.global_position + Vector3.UP * 1.1, player.global_position + Vector3.UP * 1.6)

## Cutscene shot: the camera goes to `from` and looks at `at`.
## ease 0 cuts there, bigger numbers move faster.
func film(from: Vector3, at: Vector3, fov := 60.0, ease_rate := 0.0) -> void:
	if ease_rate <= 0.0 or not _filming:
		_film_now = at
		if ease_rate <= 0.0:
			global_position = from
			camera.fov = fov
	_film_from = from
	_film_at = at
	_film_fov = fov
	_film_ease = ease_rate
	_filming = true

## Back to the player.
func stop_film(look_yaw: float) -> void:
	_filming = false
	yaw = look_yaw
	pitch = -0.2
	_fov = base_fov + _wider
	snap()

func _film(delta: float) -> void:
	if _film_ease > 0.0:
		var k := _ease(_film_ease, delta)
		global_position = global_position.lerp(_film_from, k)
		_film_now = _film_now.lerp(_film_at, k)
		camera.fov = lerpf(camera.fov, _film_fov, k)
	too_close = false
	_over = 0.0
	_shake = move_toward(_shake, 0.0, 1.6 * delta)
	var q := _shake * _shake
	camera.position = Vector3(_noise.get_noise_2d(_time * 26.0, 0.0), _noise.get_noise_2d(_time * 26.0, 40.0), 0.0) * q * 2.4
	look_at(_film_now)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if player.locked_on:
			# The lock does the looking. A flick sideways picks another enemy.
			_flick += event.relative.x
			if absf(_flick) > 170.0 and _flick_wait <= 0.0:
				player.switch_lock(int(signf(_flick)))
				_flick = 0.0
				_flick_wait = 0.35
			return
		yaw -= event.relative.x * _mouse_speed * _flip.x
		pitch = clampf(pitch - event.relative.y * _mouse_speed * _flip.y, -1.3, _top())
		if event.relative.length() > 1.5:
			_mouse_wait = 0.7
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## How far up he can look: further with the gun out.
func _top() -> float:
	return 1.2 if player.gun.out else 0.6

static func _ease(rate: float, delta: float) -> float:
	return 1.0 - exp(-rate * delta)

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	if _filming:
		_film(delta)
		return
	_flick = lerpf(_flick, 0.0, _ease(5.0, delta))
	_flick_wait = maxf(_flick_wait - delta, 0.0)
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look.length() > 0.1:
		_mouse_wait = 0.7
	if player.locked_on:
		if absf(look.x) > 0.75 and _flick_wait <= 0.0:
			player.switch_lock(int(signf(look.x)))
			_flick_wait = 0.45
		look = Vector2.ZERO
	yaw -= look.x * _stick_speed * _flip.x * delta
	pitch = clampf(pitch - look.y * _stick_speed * 0.7 * _flip.y * delta, -1.3, _top())
	_mouse_wait = maxf(_mouse_wait - delta, 0.0)

	var vel := player.velocity
	var flat := Vector3(vel.x, 0, vel.z)
	var speed := vel.length()

	# Stay in the surf view through jumps, leave it quickly on solid ground.
	if player.surfing:
		surf_view = move_toward(surf_view, 1.0, 3.5 * delta)
	else:
		surf_view = move_toward(surf_view, 0.0, (3.0 if player.is_on_floor() else 0.7) * delta)
	var s := smoothstep(0.0, 1.0, surf_view)

	# Surfing: swing in behind the ride, unless the player is looking around
	# or riding back toward the camera.
	if s > 0.0 and _mouse_wait <= 0.0 and flat.length() > 6.0:
		var ahead := player.surf_heading()
		var forward := Vector3(-sin(yaw), 0, -cos(yaw))
		if ahead.dot(forward) > -0.2:
			yaw = lerp_angle(yaw, atan2(-ahead.x, -ahead.z), _ease(surf_follow * s, delta))
			pitch = lerpf(pitch, -0.24, _ease(surf_follow * 0.8 * s, delta))

	var foe := player.locked_on
	_lock_view = move_toward(_lock_view, 1.0 if foe else 0.0, 4.0 * delta)
	var foe_way := Vector3.ZERO
	if foe:
		foe_way = foe.look_point() - (player.global_position + Vector3.UP * 1.4)
		var far := Vector2(foe_way.x, foe_way.z).length()
		# Right on top of each other the direction jumps around, so go easy.
		var grip := clampf((far - 0.8) / 2.5, 0.0, 1.0)
		yaw = lerp_angle(yaw, atan2(-foe_way.x, -foe_way.z), _ease(8.0 * grip * _lock_view, delta))
		var up := atan2(foe_way.y, maxf(far, 3.0))
		pitch = lerpf(pitch, clampf(-0.17 + up * 0.55, -0.8, 0.5), _ease(5.0, delta))

	var view := Basis(Vector3.UP, yaw)
	var side := flat.dot(view.x)

	# Look ahead: mostly sideways, a little forward.
	var lead := view.x * side * 0.16 + -view.z * flat.dot(-view.z) * 0.05
	lead = lead.limit_length(look_ahead) * motion
	if player.juggling > 0.0 and player.air_target():
		# Air combos: aim between the two of them.
		lead = ((player.air_target().global_position - player.global_position) * 0.35).limit_length(2.0)
	if foe:
		# A step to the side, so he doesn't stand in front of what he's fighting.
		lead = (foe_way * 0.3).limit_length(2.6) + view.x * minf(0.5 + foe.body_radius * 0.5, 1.4)
	# Gun out: over his shoulder, so the middle of the view is clear to aim with.
	# In full flight right behind him, and further back.
	var flying := not player.is_on_floor() and (player.gun.hang > 0.0 or player.gun.floating > 0.0 or speed > 17.0)
	_shoulder = move_toward(_shoulder, 1.0 if player.gun.out and not player.held and s < 0.5 and not flying else 0.0, 4.0 * delta)
	_swing = move_toward(_swing, 1.0 if player.gun.out and flying else 0.0, (1.6 if flying else 1.2) * delta)
	if _swing > 0.0 and _mouse_wait <= 0.0 and foe == null and flat.length() > 9.0:
		# Turns along with him, unless he's looking around. Swinging back he keeps
		# looking ahead, and so does the camera.
		var along := player.gun.ahead if player.gun.swinging() else vel
		yaw = lerp_angle(yaw, atan2(-along.x, -along.z), _ease(1.5 * _swing, delta))
		pitch = lerpf(pitch, -0.10, _ease(0.7 * _swing, delta))
	# Down a zip line: close, and well off to one side, so you see him swing under it.
	_line = move_toward(_line, 1.0 if player.line else 0.0, 2.2 * delta)
	if player.line and _mouse_wait <= 0.0 and flat.length() > 4.0:
		yaw = lerp_angle(yaw, atan2(-vel.x, -vel.z) - 0.85, _ease(2.6, delta))
		pitch = lerpf(pitch, -0.10, _ease(2.0, delta))
	_lead = _lead.lerp(lead, _ease(3.5, delta))

	# Look down when falling fast, up a touch when launched.
	var tip := 0.0
	if not player.is_on_floor() and not player.surfing:
		tip = clampf((vel.y + 8.0) * 0.012, -0.24, 0.0) + clampf((vel.y - 10.0) * 0.008, 0.0, 0.06)
	_tip = lerpf(_tip, tip * motion, _ease(4.0, delta))

	# Lean into strafes; roll with the ramp.
	var roll := -clampf(side / 16.0, -1.0, 1.0) * deg_to_rad(lean)
	roll = lerpf(roll, -player.surf_up.dot(view.x) * deg_to_rad(surf_roll), s)
	if player.walk and not player.held:
		# Off balance: the whole view tips with him.
		roll = -player.balance.lean * 0.30
	_roll = lerpf(_roll, roll * motion, _ease(5.0, delta))

	# Follow. Height is looser than the rest so small hops don't jolt the view.
	var target := player.global_position + Vector3.UP * lerpf(1.6, 1.2, s) + player.surf_up * 0.7 * s
	target += (view.x * 0.95 + Vector3.UP * 0.30) * smoothstep(0.0, 1.0, _shoulder)
	# At ride speed the easing below would trail behind, so aim ahead by that much.
	target += vel / 28.0 * maxf(maxf(s, _swing * 0.85), smoothstep(0.0, 1.0, _line))
	_look_over(target, delta)
	var reach := _free(player.global_position + Vector3.UP * 1.1, target + _lead + _step_off(_over))
	var here := global_position
	var close := _ease(28.0, delta)
	here.x = lerpf(here.x, reach.x, close)
	here.z = lerpf(here.z, reach.z, close)
	# Loose in the air, so you see him leave the ground instead of the world
	# dropping away under him. Catches up on long falls and on landing.
	var gap := absf(reach.y - here.y)
	var hold := 14.0 if player.is_on_floor() else lerpf(5.0, 20.0, smoothstep(1.4, 3.6, gap))
	here.y = lerpf(here.y, reach.y, _ease(lerpf(hold, 24.0, s), delta))
	global_position = here

	_shake = move_toward(_shake, 0.0, 2.0 * delta)
	var q := _shake * _shake
	_push_v += (-300.0 * _push - 22.0 * _push_v) * delta
	_push = (_push + _push_v * delta).limit_length(0.8)
	rotation = Vector3(pitch + _tip - _over, yaw, _roll + rock * motion + _noise.get_noise_2d(_time * 22.0, 90.0) * q * 0.16)

	# Distance: back off in air combos and at speed. Quick in, slow out.
	var fast := clampf((speed - 12.0) / 24.0, 0.0, 1.0)
	var room := lerpf(distance + (2.0 if player.juggling > 0.0 else 0.0), surf_distance + fast * 0.6, s)
	room -= 1.5 * smoothstep(0.0, 1.0, _shoulder)
	# Closer on the rope than you'd think: he's the one to look at.
	room -= 1.3 * smoothstep(0.0, 1.0, _swing) + 1.5 * smoothstep(0.0, 1.0, _line)
	if foe and s < 0.5:
		room += clampf(foe.body_radius * 1.6, 0.6, 3.0) * _lock_view
	# Close in from above, so nothing he's standing against gets in between.
	room = lerpf(room, minf(room, 4.4), clampf(_over / 0.9, 0.0, 1.0))
	room = _back_off(room)
	_length = lerpf(_length, room, _ease(30.0 if room < _length else 5.0, delta))
	too_close = _length < (1.6 if player.gun.out else 1.1)

	_punch_v += (-520.0 * _punch - 24.0 * _punch_v) * delta
	_punch = clampf(_punch + _punch_v * delta, -16.0, 16.0)
	if player.attack != "" and not player.surfing:
		fast = 0.0  # keep the view tight in a fight, so the punches read
	_fov = lerpf(_fov, lerpf(base_fov, lerpf(lerpf(max_fov, surf_fov, s), base_fov + 7.0, maxf(_swing, _line)), fast) + _wider, _ease(6.0, delta))
	camera.fov = clampf(_fov + _punch, 40.0, 122.0)

	_dip_v += (-300.0 * _dip - 24.0 * _dip_v) * delta
	_dip = clampf(_dip + _dip_v * delta, -0.3, 0.2)
	var knock := basis.inverse() * _push
	var spot := Vector3(
		_noise.get_noise_2d(_time * 26.0, 0.0) * q * 1.6 + knock.x,
		_noise.get_noise_2d(_time * 26.0, 40.0) * q * 1.6 + knock.y + _dip * motion,
		_length)
	# Shakes and knocks must not push it through a wall either.
	camera.position = spot * _sweep(global_position, basis * spot, RADIUS)

## No room behind him: rather than squeezing in between him and the wall, it
## swings up and looks down at a spot a step in front of him. Only while he's on
## his feet, and not if you're looking up on purpose.
func _look_over(target: Vector3, delta: float) -> void:
	var from := pitch + _tip
	var up := 0.0
	# With the gun out the middle of the view is where he aims, so it stays put.
	if player.is_on_floor() and not player.surfing and from < 0.1 and not player.gun.out:
		var best := _room_at(target, from)
		for more: float in [0.35, 0.7, 1.05]:
			if best >= ROOMY:
				break
			var at := maxf(from - more, -1.40)
			var there := _room_at(_free(player.global_position + Vector3.UP * 1.1, target + _step_off(from - at)), at)
			if there > best + 0.25:
				best = there
				up = from - at
	var rate := 9.0 if up > _over else 4.0
	_over = lerpf(_over, up, _ease(rate if player.is_on_floor() else 1.5, delta))

## How far in front of him it looks once it has swung up.
func _step_off(tilt: float) -> Vector3:
	return -Basis(Vector3.UP, yaw).z * minf(tilt * 1.6, 1.5)

func _room_at(spot: Vector3, tilt: float) -> float:
	return distance * _sweep(spot, Basis.from_euler(Vector3(tilt, yaw, 0)).z * distance, RADIUS)

## Slides the focus toward `to`, stopping short of walls.
func _free(from: Vector3, to: Vector3) -> Vector3:
	var way := to - from
	return from + way * _sweep(from, way, FOCUS_RADIUS)

## How far back the camera can sit without going through anything.
func _back_off(room: float) -> float:
	return maxf(room * _sweep(global_position, basis.z * room, RADIUS), 0.05)

func _sweep(from: Vector3, way: Vector3, ball: float) -> float:
	_ball.radius = ball
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _ball
	query.transform.origin = from
	query.motion = way
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.cast_motion(query)[0]
