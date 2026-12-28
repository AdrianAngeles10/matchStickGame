class_name Player
extends CharacterBody3D
## The Matchstick. All tuning numbers are exported: select the Player node and
## edit them in the Inspector, even while the game is running (Remote tree).

## He took a hit, or got some back.
signal health_changed(now: int, change: int)
signal died
signal flame_changed(size: int)
## `chain` is the inputs so far ("LLR"), `move` the attack they produced.
signal combo_changed(chain: String, move: String, finisher: bool)
## He got out of the way of something.
signal dodged

enum Flame { EMBER, FLAME, BLAZE }

@export_group("Run")
@export var run_speed := 11.0
## Keep running and he shifts up to this speed.
@export var sprint_speed := 14.5
## Seconds of running before the sprint kicks in.
@export var sprint_after := 0.7
@export var ground_accel := 90.0
@export var ground_friction := 70.0
## How fast extra speed (from dashes / surfing) bleeds off on the ground.
@export var overspeed_friction := 14.0
@export var max_speed := 45.0
@export_group("Air")
@export var air_accel := 75.0
@export var air_turn := 7.5
## Pull while rising and while falling. It blends from one to the other over the top.
@export var gravity_up := 39.0
@export var gravity_down := 50.0
## Fastest you can fall. Keeps long drops controllable.
@export var max_fall_speed := 32.0
@export var jump_speed := 18.0
@export var double_jump_speed := 16.5
## Little burst of run speed when you take off while moving.
@export var jump_forward_boost := 2.0
## Weightless moment at the top while you hold jump: gravity multiplier at the
## very top, and the up/down speed where it starts to fade in.
@export var apex_gravity := 0.5
@export var apex_speed := 5.5
@export var coyote_time := 0.1
@export var jump_buffer := 0.12
@export_group("Dash")
@export var dash_speed := 28.0
@export var dash_time := 0.16
@export var dash_cooldown := 0.35
## An attack that lands within this many seconds of a dash goes right past him.
@export var dodge_time := 0.24
## How slow the world gets when that happens, and for how many (real) seconds.
@export var dodge_slow := 0.22
@export var dodge_seconds := 0.50
@export_group("Wall")
@export var wall_slide_speed := 4.0
## Seconds after leaving a wall when a jump still kicks off it.
@export var wall_grace := 0.24
## How close to a wall counts as touching it, if you're steering at it.
@export var wall_reach := 0.7
@export var wall_jump_out := 13.0
@export var wall_jump_up := 16.0
@export_group("Surf")
## Ride speed with no input, and while holding forward.
@export var surf_cruise := 23.0
@export var surf_fast := 30.0
@export var surf_accel := 24.0
## How hard A and D push you up and down the ramp.
@export var surf_carve := 46.0
## How hard the ramp pulls you back down.
@export var surf_gravity := 30.0
@export_group("Flame")
@export var hits_to_grow := 3
@export var invulnerable_time := 1.0
@export var max_health := 8
@export_group("Heavy attacks")
## Right clicks in a row he has in him before he needs a breather. The ones that
## finish a combo (L L R, L R) don't count.
@export var breath_max := 5
## Seconds without a heavy attack before he starts getting them back, and how
## many a second after that.
@export var breath_wait := 0.9
@export var breath_back := 1.6
## How long he stands there panting when he's got none left.
@export var tired_time := 1.7
@export_group("Ground fire")
## Seconds a patch burns.
@export var fire_time := 1.1
## Patches never land closer together than this.
@export var fire_spacing := 2.0
## Most patches burning at once. The oldest goes out to make room.
@export var fire_limit := 5

# Attack table. t = duration, hit = [start, end] of the damaging window.
# Slams have no fixed length: they last until you reach the ground.
const ATTACKS := {
	"jab":      {"t": 0.18, "hit": [0.04, 0.09], "range": 2.3, "arc": 70.0,  "dmg": 1, "knock": 3.0,  "launch": 0.0,  "lunge": 7.0},
	"slash":    {"t": 0.24, "hit": [0.06, 0.12], "range": 2.9, "arc": 180.0, "dmg": 1, "knock": 5.0,  "launch": 0.0,  "lunge": 6.0},
	"lunge":    {"t": 0.34, "hit": [0.04, 0.22], "range": 2.5, "arc": 80.0,  "dmg": 2, "knock": 11.0, "launch": 0.0,  "lunge": 24.0},
	"launcher": {"t": 0.30, "hit": [0.05, 0.14], "range": 2.9, "arc": 160.0, "dmg": 1, "knock": 1.0,  "launch": 16.0, "lunge": 4.0},
	"pierce":   {"t": 0.30, "hit": [0.02, 0.24], "range": 1.7, "arc": 360.0, "dmg": 2, "knock": 2.0,  "launch": 3.0,  "lunge": 0.0, "rush": 36.0},
	"backstitch":{"t": 0.28, "hit": [0.02, 0.22], "range": 1.8, "arc": 360.0, "dmg": 2, "knock": 2.0, "launch": 3.0,  "lunge": 0.0, "rush": 40.0},
	"whirl":    {"t": 0.46, "hit": [0.06, 0.34], "range": 3.3, "arc": 360.0, "dmg": 3, "knock": 13.0, "launch": 7.0,  "lunge": 0.0},
	"down_strike":{"t": 1.2, "hit": [0.26, 1.2], "range": 1.7, "arc": 360.0, "dmg": 1, "knock": 0.0,  "launch": -20.0, "lunge": 6.0,
		"slam": 3.4, "slam_dmg": 3, "rise": 13.0, "windup": 0.26, "fall": 32.0},
	"air_slash":{"t": 0.22, "hit": [0.05, 0.11], "range": 2.9, "arc": 180.0, "dmg": 1, "knock": 1.0,  "launch": 5.0,  "lunge": 5.0, "lift": 2.0},
	"uppercut": {"t": 0.34, "hit": [0.06, 0.14], "range": 2.9, "arc": 150.0, "dmg": 2, "knock": 1.0,  "launch": 16.0, "lunge": 4.0, "lift": 13.0},
	# These need a launched enemy. "multi" hits again every so many seconds.
	"flurry":   {"t": 0.40, "hit": [0.03, 0.36], "range": 2.9, "arc": 120.0, "dmg": 1, "knock": 0.0, "launch": 3.0, "lunge": 0.0, "lift": 1.2, "multi": 0.07},
	"bobbin":   {"t": 0.44, "hit": [0.04, 0.38], "range": 3.4, "arc": 360.0, "dmg": 1, "knock": 0.0, "launch": 5.0, "lunge": 0.0, "lift": 3.5, "multi": 0.12},
	"thread":   {"t": 0.32, "hit": [0.01, 0.26], "range": 2.0, "arc": 360.0, "dmg": 2, "knock": 0.0, "launch": 5.0, "lunge": 0.0, "lift": 4.0, "rush": 40.0},
	"loop":     {"t": 0.30, "hit": [0.01, 0.24], "range": 2.0, "arc": 360.0, "dmg": 2, "knock": 0.0, "launch": 5.0, "lunge": 0.0, "lift": 4.0, "rush": 44.0},
	"plunge":   {"t": 2.5, "hit": [0.08, 2.5], "range": 1.7, "arc": 360.0, "dmg": 1, "knock": 0.0,  "launch": -24.0, "lunge": 0.0,
		"slam": 3.0, "slam_dmg": 2, "rise": 3.0, "windup": 0.08, "fall": 36.0},
	"meteor":   {"t": 2.5, "hit": [0.20, 2.5], "range": 2.4, "arc": 360.0, "dmg": 2, "knock": 0.0,  "launch": -34.0, "lunge": 0.0,
		"slam": 5.0, "slam_dmg": 4, "rise": 6.0, "windup": 0.20, "fall": 44.0},
}

# The combo tree. L = attack (left click), R = heavy (right click).
# Add a line here, plus a row above, to invent a new combo.
const GROUND_COMBOS := {
	"L": "jab", "LL": "slash", "LLL": "lunge", "LLR": "down_strike", "LR": "launcher",
	"R": "pierce", "RR": "backstitch", "RRL": "whirl",
}
const AIR_COMBOS := {
	"L": "air_slash", "LL": "uppercut", "LLR": "meteor", "R": "plunge",
	# Only on a launched enemy:
	"LLL": "flurry", "LLLL": "bobbin", "LLLR": "meteor", "LLLLR": "meteor",
	"LR": "thread", "LRR": "loop", "LRL": "bobbin", "LRLR": "meteor", "LRRL": "flurry", "LRRR": "meteor", "LRRLR": "meteor",
}
const NEEDS_LAUNCHED := ["flurry", "bobbin", "thread", "loop"]

var flame: int = Flame.FLAME
var charge := 0
var health := 8
var dead := false
var facing := Vector3.FORWARD
var invuln := 0.0
var surfing := false
## Time left in a skid (turning hard while running fast).
var skid := 0.0

var attack := ""
var attack_t := 0.0
var chain := ""
var _chain_in_air := false
var _combo_window := 0.0
var _queued := ""
var _hang := 0.0
var _pierce_from := Vector3.ZERO
var _pierce_dist := 8.0
var _rush_dir := Vector3.FORWARD
var _lock: EnemyBase = null
var _multi := 0.0
var _air_rest := 0.0
## Counts down after every air-combo hit. Above 0 means you're juggling.
var juggling := 0.0
## Hits landed without a break.
var hits := 0
## The enemy the camera and attacks are locked onto, if any.
var locked_on: EnemyBase = null
## True during cutscenes: no input.
var held := false
## Set while he has to keep his balance (on top of the train).
var walk: RoofWalk = null
var balance := Balance.new()
## The grappling gun (scripts/grapple.gd). His once gun.have is on.
var gun: Grapple
## The zip line he's hanging on, if any.
var line: ZipLine = null
## Heavy attacks left in him. Refills by itself.
var breath := 5.0
## Counts down while he's bent over, out of breath.
var tired := 0.0
## 1 when he tries a heavy attack he hasn't got the breath for. For the HUD.
var no_breath := 0.0
var _heavy_ago := 9.0
## Since the last hit he took.
var _hurt_ago := 9.0
var _since_dash := 9.0
var _dodge_rest := 0.0
## After a dodge nothing else gets him for a moment.
var _safe := 0.0
var _hits_left := 0.0
var _already_hit: Array = []
var _trail_tick := 0.0
var _air_combo_used := false

var _coyote := 0.0
var _buffer := 0.0
var _air_jump := true
var _air_dash := true
var _dash_left := 0.0
var _dash_cd := 0.0
var _dash_dir := Vector3.FORWARD
var _wall_time := 0.0
var _wall_normal := Vector3.ZERO
var _wall_lock := 0.0
## The wall he last kicked off. Only a wall facing it can be next, so one wall
## (or a corner) can't be climbed forever.
var _last_kick := Vector3.ZERO
## One extra kick off the same wall or a corner, a bit weaker.
var _spare_kick := true
## Hot air gives the double jump back once per trip off the ground.
var _lift_fresh := true
var _surf_time := 0.0
var _surf_normal := Vector3.UP
var _surf_pipe: SurfPipe = null
var _surf_ahead := Vector3.FORWARD
## Counts down after leaving a ramp: you keep your speed and line in the air.
var _surf_air := 0.0
## Smoothed "up" of the ramp under him. Straight up when he isn't surfing.
var surf_up := Vector3.UP
var _wake: RibbonTrail
var _braked := true
var _hard_stop := false
var _run_time := 0.0
var _kick_wait := 0.0
var _top_speed := 11.0
var _mired := 0.0
var _was_on_floor := true
var _fall_speed := 0.0
var _land_grace := 0.0

@onready var visual: MatchstickModel = $Visual
@onready var head: Node3D = visual.head_node()
@onready var head_light: OmniLight3D = $HeadLight
@onready var camera_rig: CameraRig = $CameraRig
var _fire: CPUParticles3D
var _wind: AudioStreamPlayer
var _trail: RibbonTrail
var _foot_dust := 0.0

func _ready() -> void:
	health = max_health
	add_to_group("player")
	collision_mask |= 8  # invisible walls on top of level blocks
	_fire = FX.fire(20, 0.17, 0.45, 5.0, 0.12)
	_fire.position.y = 0.55
	head.add_child(_fire)
	_trail = RibbonTrail.attach(self, visual.flame_node(), 0.42, 0.34, FX.GOLD, FX.EMBER, FX.RED)
	_wake = RibbonTrail.attach(self, visual, 0.3, 0.5, FX.GOLD, FX.EMBER, FX.WINE)
	visual.stepped.connect(_on_step)
	gun = Grapple.new()
	add_child(gun)
	gun.setup(self)
	gun.have = Game.has("grapple")
	visual.gun = gun
	_wind = Sfx.make_loop("wind_loop", self, -60.0)
	_wind.play()
	set_flame(flame, false)

# --- Flame meter -------------------------------------------------------------

func set_flame(size: int, with_sound := true) -> void:
	size = clampi(size, Flame.EMBER, Flame.BLAZE)
	var old := flame
	flame = size
	charge = 0
	visual.set_heat(flame)
	head_light.light_energy = [0.25, 1.1, 2.6][flame]
	head_light.omni_range = [3.0, 7.0, 12.0][flame]
	_fire.amount = [3, 12, 30][flame]
	if with_sound and flame != old:
		if flame > old:
			Sfx.play("ignite", 0.0, 1.0 if flame == Flame.FLAME else 0.85)
			FX.ignite(head.global_position + Vector3.UP * 0.4, global_position, flame == Flame.BLAZE)
			visual.look.flash(0.8)
			visual.kick_stretch(3.5)
			FX.shake(0.35 if flame == Flame.BLAZE else 0.2)
		else:
			Sfx.play("fizzle")
			FX.burst(head.global_position + Vector3.UP * 0.4, FX.SMOKE, 16, 3.5, 0.34, FX.Shape.PUFF, 4.0)
			FX.burst(head.global_position + Vector3.UP * 0.4, FX.DUSK, 6, 2.5, 0.2, FX.Shape.PUFF, 5.0)
	flame_changed.emit(flame)

func gain_charge() -> void:
	if flame == Flame.BLAZE:
		return
	charge += 1
	if charge >= hits_to_grow:
		set_flame(flame + 1)
	else:
		flame_changed.emit(flame)

## Returns true if the hit landed (i.e. we were not invulnerable). `dodgeable` is
## off for things in the level: a dash doesn't get you through a press.
func take_hit(from: Vector3, damage := 1, dodgeable := true) -> bool:
	if dead or held or TestTools.safe():
		return false
	if dodgeable and invuln <= 0.0 and (_since_dash < dodge_time or _safe > 0.0):
		dodge()
		return false
	# You are untouchable while piercing straight through something.
	if invuln > 0.0 or attack in ["pierce", "backstitch", "thread", "loop"]:
		return false
	invuln = invulnerable_time
	gun.let_go(false)
	var away := global_position - from
	away.y = 0.0
	away = away.normalized()
	velocity = away * 12.0 + Vector3.UP * 7.0
	if is_on_floor() and get_platform_velocity().length() > 0.4 and _hurt_ago > 3.0:
		# Standing on something that moves: the first hit staggers him towards the
		# edge, a second one soon after sends him flying.
		velocity = away * 6.0 + Vector3.UP * 5.0 + get_platform_velocity()
	_hurt_ago = 0.0
	tired = 0.0
	FX.end_slowmo()
	camera_rig.punch(5.0)
	camera_rig.shove(away, 7.0)
	_dash_left = 0.0
	attack = ""
	chain = ""
	_wall_lock = 0.2
	if flame == Flame.EMBER:
		Sfx.play("fizzle", -3.0, 1.3)
	set_flame(flame - 1)
	visual.hurt()
	visual.kick_stretch(-5.0)
	FX.star(global_position + Vector3.UP, 1.7, FX.WHITE, FX.RED, 0.2)
	FX.shake(0.5)
	FX.hitstop(0.08)
	health = maxi(health - damage, 0)
	health_changed.emit(health, -damage)
	if health <= 0:
		_die()
	return true

## Something went for him and he wasn't there any more: the world slows down.
func dodge() -> void:
	_safe = maxf(_safe, 0.35)
	if _dodge_rest > 0.0:
		return
	_dodge_rest = 0.9
	FX.slowmo(dodge_slow, dodge_seconds)
	Sfx.play("dodge", 2.0, 1.0, 0.0)
	Settings.rumble(0.5, 0.2, 0.15)
	FX.ring(global_position + Vector3.UP * 0.9, 3.2, FX.WHITE, FX.DUSK, 0.30, true)
	FX.star(global_position + Vector3.UP * 1.1, 1.3, FX.WHITE, FX.GOLD, 0.12)
	camera_rig.kick(7.0)
	for i in 3:
		FX.ghost($Visual/Model)
	dodged.emit()

## An attack just hit thin air close to him. Only counts if he dashed clear of it,
## or jumped over it.
func near_miss(jumped := false) -> void:
	if not dead and not held and invuln <= 0.0 and (jumped or _since_dash < 0.38):
		dodge()

func heal(amount: int) -> void:
	if dead or health >= max_health:
		return
	var before := health
	health = mini(health + amount, max_health)
	health_changed.emit(health, health - before)

## Burnt right down. He crumples where he lands and the screen asks what next.
func _die() -> void:
	if line:
		line.lose()
	dead = true
	held = true
	locked_on = null
	invuln = 0.0
	set_flame(Flame.EMBER, false)
	visual.put_out()
	head_light.light_energy = 0.0
	_fire.emitting = false
	visual.play("die")
	Sfx.play("fizzle", 5.0, 0.6)
	Sfx.play("slam", 0.0, 0.7)
	FX.burst(head.global_position + Vector3.UP * 0.3, FX.SMOKE.lightened(0.15), 22, 3.2, 0.36, FX.Shape.PUFF, 4.0)
	FX.end_slowmo()
	Engine.time_scale = 0.35
	await get_tree().create_timer(0.55, false, false, true).timeout
	Engine.time_scale = 1.0
	# Let him hit the floor before the screen comes up.
	await get_tree().create_timer(1.25, false).timeout
	if dead:
		died.emit()

## Back on his feet with a fresh stick.
func revive(pos: Vector3) -> void:
	dead = false
	held = false
	health = max_health
	health_changed.emit(health, 0)
	velocity = Vector3.ZERO
	_fire.emitting = true
	reset_to(pos)
	set_flame(Flame.FLAME, false)
	invuln = 1.5

## Water: straight down to Ember.
func douse() -> void:
	if flame > Flame.EMBER:
		set_flame(Flame.EMBER)

func reset_to(pos: Vector3) -> void:
	if line:
		line.lose()
		held = false
	gun.reset()
	visual.stop_act()
	locked_on = null
	global_position = pos
	velocity = Vector3.ZERO
	breath = breath_max
	tired = 0.0
	_since_dash = 9.0
	balance.reset()
	collision_mask = 1 | 8
	attack = ""
	chain = ""
	skid = 0.0
	_run_time = 0.0
	_dash_left = 0.0
	_surf_time = 0.0
	_surf_air = 0.0
	surfing = false
	surf_up = Vector3.UP
	reset_physics_interpolation()
	camera_rig.snap()

# --- Input -------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if held or dead:
		return
	if event.is_action_pressed("interact") and not Dialogue.active and balance.down <= 0.0:
		var o := Usable.nearest(self)
		if o and NPC.nearest_talker(self) == null:
			get_viewport().set_input_as_handled()
			_use(o)
			return
	if not gun.have:
		return
	if event.is_action_pressed("swap_weapon"):
		gun.swap()
	elif gun.out and event is InputEventKey and event.is_action_pressed("respawn_enemies"):
		# With a gun in his hand R means "reload" to most people, and must not
		# mean "back to the last checkpoint".
		get_viewport().set_input_as_handled()

## Puts his hand to a lever, a dial, a bell.
func _use(o: Node3D) -> void:
	var to: Vector3 = o.use_spot(self) - global_position
	to.y = 0.0
	if to.length() > 0.3:
		facing = to.normalized()
	if attack == "":
		visual.play("use")
	tired = 0.0
	o.use(self)

## Movement input turned into a world direction relative to the camera.
func wish_dir() -> Vector3:
	if tired > 0.0:
		return Vector3.ZERO
	var i := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if held:
		return Vector3.ZERO
	var d := Basis(Vector3.UP, camera_rig.yaw) * Vector3(i.x, 0, i.y)
	return d.limit_length(1.0)

func enemy_near(meters: float) -> bool:
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if not e.dead and e.global_position.distance_squared_to(global_position) < meters * meters:
			return true
	return false

# --- Lock-on -----------------------------------------------------------------

const LOCK_RANGE := 32.0

func toggle_lock() -> void:
	if locked_on:
		locked_on = null
		Sfx.play("lock_on", -8.0, 0.7)
	else:
		_lock_onto(_pick_lock(0))

## Jump to the next enemy on the left (-1) or right (1) of the current one.
func switch_lock(side: int) -> void:
	var next := _pick_lock(side)
	if next:
		_lock_onto(next)

func _lock_onto(e: EnemyBase) -> void:
	locked_on = e
	if e:
		Sfx.play("lock_on", -4.0)

func can_lock(e: EnemyBase, reach := LOCK_RANGE) -> bool:
	if not is_instance_valid(e) or e.dead or not e.visible:
		return false
	return e.global_position.distance_to(global_position) < reach

## side 0: whatever is closest to the middle of the view.
func _pick_lock(side: int, reach := LOCK_RANGE) -> EnemyBase:
	var cam := camera_rig.camera
	var view := cam.global_basis.inverse()
	var now := INF
	if side != 0 and locked_on:
		var c := view * (locked_on.aim_point() - cam.global_position)
		now = atan2(c.x, -c.z)
	var best: EnemyBase = null
	var best_score := INF
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if e == locked_on or e.doomed or not can_lock(e, reach):
			continue
		var at := view * (e.aim_point() - cam.global_position)
		var angle := atan2(at.x, -at.z)
		var score := absf(angle) * 14.0 + e.global_position.distance_to(global_position)
		if side != 0:
			if (angle - now) * side <= 0.0:
				continue
			score = absf(angle - now)
		elif absf(angle) > 1.3 and at.length() > 9.0:
			continue
		var wall := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, e.aim_point(), 1, [get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(wall):
			continue
		if e.body_radius > 1.2 and side == 0:
			score -= 8.0
		if score < best_score:
			best_score = score
			best = e
	return best

func _update_lock() -> void:
	if not held and Input.is_action_just_pressed("lock_on"):
		toggle_lock()
	if locked_on == null:
		return
	if not is_instance_valid(locked_on) or locked_on.dead or locked_on.doomed:
		# Beaten: move on to the next one close by.
		locked_on = null
		_lock_onto(_pick_lock(0, 16.0))
	elif not can_lock(locked_on, LOCK_RANGE * 1.5):
		locked_on = null

# --- Movement ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	invuln = maxf(invuln - delta, 0.0)
	_buffer = maxf(_buffer - delta, 0.0)
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_wall_time = maxf(_wall_time - delta, 0.0)
	_wall_lock = maxf(_wall_lock - delta, 0.0)
	_surf_time = maxf(_surf_time - delta, 0.0)
	_combo_window = maxf(_combo_window - delta, 0.0)
	_land_grace = maxf(_land_grace - delta, 0.0)
	_hang = maxf(_hang - delta, 0.0)
	_kick_wait = maxf(_kick_wait - delta, 0.0)
	_air_rest = maxf(_air_rest - delta, 0.0)
	juggling = maxf(juggling - delta, 0.0)
	_hits_left -= delta
	if _hits_left <= 0.0:
		hits = 0
	_since_dash += delta
	_safe = maxf(_safe - delta, 0.0)
	_dodge_rest -= delta / maxf(Engine.time_scale, 0.01)
	_catch_breath(delta)
	_surf_air = maxf(_surf_air - delta, 0.0)
	var was_surfing := surfing
	surfing = _surf_time > 0.0
	if surfing and _surf_pipe:
		# Smooth curve instead of the flat pieces. Past the edge: airborne.
		var n := _surf_pipe.surface_normal(global_position + Vector3.UP * 0.38)
		if n == Vector3.ZERO:
			surfing = false
			_surf_time = 0.0
		else:
			_surf_normal = n
	if surfing and not was_surfing:
		_start_surf()
	elif was_surfing and not surfing and _surf_air <= 0.0:
		_leave_surf()

	var on_floor := is_on_floor()
	if on_floor:
		_coyote = coyote_time
		_air_jump = true
		_air_dash = true
		_air_combo_used = false
		_last_kick = Vector3.ZERO
		_spare_kick = true
		_lift_fresh = true
	else:
		_coyote = maxf(_coyote - delta, 0.0)

	_update_lock()
	var shot := ""
	if held:
		_queued = ""
	else:
		if Input.is_action_just_pressed("jump") and walk == null:
			_buffer = jump_buffer
			tired = 0.0
		if Input.is_action_just_pressed("dash") and walk == null:
			tired = 0.0
			_try_dash()
		if Input.is_action_just_pressed("shoot") and gun.have:
			gun.draw_it(true)
			shot = "L"
		if Input.is_action_just_pressed("attack"):
			_queued = "L"
		if Input.is_action_just_pressed("heavy"):
			_queued = "R"
		if tired > 0.0 and not gun.out:
			_queued = ""
		if gun.out:
			if _queued != "":
				shot = _queued
			_queued = ""
	if walk:
		# Up here one careful jab at a time is all he manages.
		_buffer = 0.0
		_dash_left = 0.0
		chain = ""
		_combo_window = 0.0
		if _queued != "":
			_queued = "" if balance.down > 0.0 or balance.low > 0.5 or not is_on_floor() else "L"
	if _queued != "" and attack == "":
		_start_attack(_queued)

	var wish := wish_dir()

	if walk or balance.falling:
		if held:
			velocity = Vector3(0, velocity.y - 45.0 * delta, 0)
		else:
			balance.move(self, wish, delta)
	elif line:
		line.carry(self, delta)
	elif gun.moves_him():
		gun.move(wish, delta)
	elif _dash_left > 0.0:
		_dash_left -= delta
		var spd := Vector2(velocity.x, velocity.z).length()
		velocity = _dash_dir * spd
		if _dash_left <= 0.0:
			# Keep a chunk of the dash speed so it chains into jumps.
			var keep := maxf(run_speed * 1.5, spd * 0.65)
			velocity = _dash_dir * keep
	elif _attack_moves_player():
		pass
	elif surfing:
		_surf_move(wish, delta)
	else:
		if on_floor:
			_ground_move(wish, delta)
		else:
			_air_move(wish, delta)
		_apply_gravity(wish, delta)

	_try_jump()

	gun.update(shot, delta)
	_update_attack(delta)

	var h := Vector2(velocity.x, velocity.z).limit_length(max_speed)
	velocity.x = h.x
	velocity.z = h.y

	_fall_speed = -velocity.y
	# On a ramp there are no floors or walls, just the surface to glide along.
	motion_mode = MOTION_MODE_FLOATING if surfing else MOTION_MODE_GROUNDED
	move_and_slide()
	_read_surfaces()

	if is_on_floor() and not _was_on_floor:
		_land_grace = 0.1
		if _fall_speed > 9.0:
			Sfx.play("land", clampf(_fall_speed * 0.45 - 17.0, -13.0, 0.0))
			FX.dust(global_position, 5, 4.0)
			if _fall_speed > 22.0:
				FX.ring(global_position, 1.9, FX.BONE, FX.SMOKE, 0.3)
			visual.kick_stretch(-clampf(_fall_speed * 0.15, 1.5, 4.5))
			visual.land(clampf(_fall_speed / 26.0, 0.35, 1.0))
			FX.shake(clampf((_fall_speed - 20.0) / 40.0, 0.0, 0.3))
			camera_rig.land(_fall_speed)
	_was_on_floor = is_on_floor()

	_update_sprint(delta)
	_animate(delta)
	_update_wind(delta)

func _ground_move(wish: Vector3, delta: float) -> void:
	var h := Vector3(velocity.x, 0, velocity.z)
	var speed := h.length()
	# Reversing at speed: dig in, then launch the other way.
	if skid <= 0.0 and attack == "" and speed > 9.0 and wish.length() > 0.5 and wish.normalized().dot(h / speed) < -0.4:
		skid = 0.16
		Sfx.play("skid", -5.0)
		FX.dust(global_position + h.normalized() * 0.3, 10, 7.0)
	if skid > 0.0:
		skid -= delta
		h = h.move_toward(Vector3.ZERO, 85.0 * delta)
		if wish.length() < 0.3 or attack != "":
			skid = 0.0
		elif skid <= 0.0:
			h = wish.normalized() * run_speed
			facing = wish.normalized()
			_kick_off(wish.normalized())
		velocity.x = h.x
		velocity.z = h.z
		return
	if wish.length() > 0.1:
		_braked = false
		_hard_stop = false
	elif not _braked and speed > 7.0 and attack == "":
		_brake(speed)
	elif speed < 2.0:
		_braked = true
	# Setting off from a standstill.
	if speed < 1.0 and wish.length() > 0.5 and attack == "" and _kick_wait <= 0.0 and not is_on_wall():
		h = wish.normalized() * run_speed * 0.45
		_kick_off(wish.normalized())
	if attack != "":
		h = h.move_toward(Vector3.ZERO, (25.0 if speed > run_speed else 55.0) * delta)
	elif speed > _top_speed + 0.5:
		# Fast: steer without losing speed, bleed the extra slowly.
		if _land_grace <= 0.0 and _buffer <= 0.0:
			speed = move_toward(speed, _top_speed, overspeed_friction * delta)
		var dir := h.normalized()
		if wish.length() > 0.1:
			if wish.normalized().dot(dir) < -0.5:
				speed = move_toward(speed, 0.0, ground_friction * delta)
			else:
				dir = dir.slerp(wish.normalized(), minf(1.0, 7.0 * delta))
		else:
			speed = move_toward(speed, 0.0, ground_friction * 0.6 * delta)
		h = dir * speed
	else:
		var rate := ground_accel if wish.length() > 0.1 else (ground_friction * 0.7 if _hard_stop else ground_friction)
		h = h.move_toward(wish * _top_speed, rate * delta)
	velocity.x = h.x
	velocity.z = h.z

## Let go of the stick at speed: dig the heels in. Big version from a sprint.
func _brake(speed: float) -> void:
	_braked = true
	_hard_stop = speed > 12.5
	visual.play("sprint_stop" if _hard_stop else "run_stop")
	if _hard_stop:
		Sfx.play("skid", -9.0, 1.1)
		FX.dust(global_position + facing * 0.4, 9, 6.0)
		camera_rig.shove(facing, 3.0)
	else:
		Sfx.play("footstep1", -7.0, 0.85)
		FX.dust(global_position + facing * 0.3, 4, 3.5)

## Dust and a shove when he pushes off.
func _kick_off(dir: Vector3) -> void:
	_kick_wait = 0.35
	visual.play("run_start")
	FX.dust(global_position - dir * 0.3, 6, 5.0)
	visual.kick_stretch(2.5)

## Sprinting: hold a direction long enough and he changes gear.
func _update_sprint(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed > run_speed * 0.8 and attack == "":
		var before := _run_time
		# The clock only runs on the ground, but a jump doesn't reset it.
		if is_on_floor():
			_run_time += delta
		if before < sprint_after and _run_time >= sprint_after:
			Sfx.play("whoosh", -6.0, 0.8)
			camera_rig.kick(6.0)
			FX.ring(global_position, 1.9, FX.GOLD, FX.EMBER, 0.28)
			FX.dust(global_position, 7, 6.0)
			visual.kick_stretch(4.0)
	elif is_on_floor():
		_run_time = 0.0
	var goal := sprint_speed if _run_time >= sprint_after else run_speed
	_mired -= delta
	if _mired > 0.0 and is_on_floor():
		_run_time = 0.0
		goal = run_speed * 0.5
		_top_speed = minf(_top_speed, goal)
	_top_speed = move_toward(_top_speed, goal, 12.0 * delta)

## Standing in something sticky. Jumping gets you out of it.
func mire() -> void:
	_mired = 0.12

## Called by the animation the moment a foot lands, so sound, dust and
## camera all hit on the same frame.
func _on_step(left: bool, power: float) -> void:
	Sfx.play("footstep%d" % randi_range(1, 3), lerpf(-14.0, -4.0, power), 1.06 if left else 0.94, 0.03)
	if power > 0.6:
		var side := facing.cross(Vector3.UP) * (-0.14 if left else 0.14)
		FX.dust(global_position + side, 2 if power < 0.95 else 3, 2.0 + power * 2.0)
		camera_rig.step(power)

func _air_move(wish: Vector3, delta: float) -> void:
	if _wall_lock > 0.0 or wish.length() < 0.1:
		return
	var h := Vector3(velocity.x, 0, velocity.z)
	var speed := h.length()
	var n := wish.normalized()
	if _surf_air > 0.0:
		# Fresh off a ramp: drift sideways without losing the ride.
		var across := _surf_ahead.cross(Vector3.UP).normalized()
		var drift := h.dot(across)
		var push := wish.dot(across)
		if absf(push) > 0.1:
			h += across * (move_toward(drift, 12.0 * signf(push), 42.0 * absf(push) * delta) - drift)
		velocity.x = h.x
		velocity.z = h.z
		return
	var accel := air_accel
	var turn := air_turn
	if speed > run_speed * 0.8 and n.dot(h.normalized()) > -0.3:
		# Air strafing: turning keeps your speed, strafing across it adds a little.
		var turned := h.normalized().slerp(n, minf(1.0, turn * delta)) * speed
		var along := turned.dot(n)
		if along < run_speed:
			turned += n * minf(accel * 0.3 * delta, run_speed - along)
		h = turned
	else:
		h = h.move_toward(wish * run_speed, accel * delta)
	velocity.x = h.x
	velocity.z = h.z

func _apply_gravity(wish: Vector3, delta: float) -> void:
	# Between air-combo hits you hang next to the enemy. Jumping breaks out.
	if _air_rest > 0.0 and velocity.y <= 1.0 and not is_on_floor():
		velocity.y = move_toward(velocity.y, -0.4, 70.0 * delta)
		return
	var g := lerpf(gravity_up, gravity_down, smoothstep(4.0, -8.0, velocity.y))
	# Launching attacks float so you can follow the enemy up.
	if _hang > 0.0:
		g = 19.0 if velocity.y > 0.0 else 26.0
	# Out of a swing he sails.
	elif gun.floating > 0.0:
		g *= Grapple.FLOAT_PULL
	# Short hop when the button is released early.
	elif velocity.y > 0.0 and not Input.is_action_pressed("jump") and attack == "" and _surf_air <= 0.0:
		g *= 1.9
	elif Input.is_action_pressed("jump"):
		var near_top := 1.0 - clampf(absf(velocity.y) / apex_speed, 0.0, 1.0)
		g *= lerpf(1.0, apex_gravity, smoothstep(0.0, 1.0, near_top))
	velocity.y = maxf(velocity.y - g * delta, -max_fall_speed)
	if _wall_time > 0.0 and _surf_air <= 0.0 and velocity.y < -wall_slide_speed and wish.dot(-_wall_normal) > 0.2:
		velocity.y = -wall_slide_speed

func _try_jump() -> void:
	if _buffer <= 0.0:
		return
	if gun.swinging():
		_buffer = 0.0
		gun.jump_off()
		return
	if gun.zipping():
		return
	if not surfing and _coyote <= 0.0 and _wall_time <= 0.0:
		_feel_wall()
	if surfing:
		velocity += _surf_normal * 7.2
		velocity.y = maxf(velocity.y, 14.0)
		_surf_time = 0.0
		surfing = false
		_surf_air = 1.4
		visual.flip(0.5)
		camera_rig.kick(6.0)
		_air_jump = true
		_air_dash = true
		Sfx.play("wall_jump", -2.0, 1.1)
		FX.ring(global_position, 2.4, FX.GOLD, FX.RED, 0.35)
		visual.kick_stretch(5.0)
	elif _coyote > 0.0:
		velocity.y = jump_speed
		var run_dir := wish_dir()
		if run_dir.length() > 0.1:
			velocity += run_dir.normalized() * jump_forward_boost
		Sfx.play("jump", -4.0)
		FX.dust(global_position, 6, 3.5)
		visual.kick_stretch(4.5)
	elif _wall_time > 0.0 and can_kick(_wall_normal):
		var flat := Vector3(velocity.x, 0, velocity.z)
		var tangent := flat - _wall_normal * flat.dot(_wall_normal)
		velocity = tangent * 0.8 + _wall_normal * wall_jump_out + Vector3.UP * wall_jump_up * (1.0 if _faces_last(_wall_normal) else 0.88)
		facing = _wall_normal
		_wall_time = 0.0
		_wall_lock = 0.16
		if not _faces_last(_wall_normal):
			_spare_kick = false
		_last_kick = _wall_normal
		# The dash comes back, the double jump doesn't: one per trip off the ground.
		_air_dash = true
		Sfx.play("wall_jump", -2.0)
		visual.flip(0.40)
		var spot := global_position - _wall_normal * 0.35 + Vector3.UP * 0.6
		FX.star(spot, 1.1, FX.WHITE, FX.EMBER, 0.18)
		FX.sparks(spot, _wall_normal + Vector3.UP * 0.4, FX.GOLD, 12, 14.0, 50.0)
		visual.kick_stretch(5.0)
	elif _air_jump:
		_air_jump = false
		_surf_air = 0.0
		velocity.y = double_jump_speed
		var wish := wish_dir()
		if wish.length() > 0.1:
			# Double jump can redirect momentum.
			var spd := maxf(Vector2(velocity.x, velocity.z).length(), run_speed)
			velocity.x = wish.normalized().x * spd
			velocity.z = wish.normalized().z * spd
		Sfx.play("double_jump", -4.0)
		FX.ring(global_position, 1.8, FX.GOLD, FX.EMBER, 0.3)
		FX.burst(global_position, FX.EMBER, 9, 5.0, 0.22, FX.Shape.FLAME, -4.0)
		visual.flip()
		_flip_arc()
	else:
		return
	_buffer = 0.0
	_coyote = 0.0
	_dash_left = 0.0
	attack = ""

func can_kick(normal: Vector3) -> bool:
	return _faces_last(normal) or _spare_kick

func _faces_last(normal: Vector3) -> bool:
	return _last_kick == Vector3.ZERO or normal.dot(_last_kick) < -0.5

## Jumping at a wall he hasn't quite reached still counts.
func _feel_wall() -> void:
	var wish := wish_dir()
	if wish.length() < 0.2:
		return
	var from := global_position + Vector3.UP * 0.8
	for turn: float in [0.0, 0.6, -0.6]:
		var q := PhysicsRayQueryParameters3D.create(from, from + wish.normalized().rotated(Vector3.UP, turn) * (0.38 + wall_reach), 1, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit and absf(hit.normal.y) < 0.2 and hit.collider is StaticBody3D and not (hit.collider as Node).is_in_group("no_climb"):
			_wall_normal = Vector3(hit.normal.x, 0, hit.normal.z).normalized()
			_wall_time = 0.05
			return

## Thrown upward by something in the level. Floats for `seconds` on the way.
func launch(up: float, seconds: float) -> void:
	velocity.y = up
	_hang = seconds
	_coyote = 0.0
	_dash_left = 0.0
	_air_jump = true
	_air_dash = true
	_last_kick = Vector3.ZERO
	_spare_kick = true
	attack = ""
	visual.flip(0.5)
	visual.kick_stretch(6.0)
	camera_rig.kick(8.0)

## Riding hot air. `strength` fades to 0 at the top of the column.
func lift(power: float, strength: float, delta: float) -> void:
	if _lift_fresh:
		_lift_fresh = false
		_air_jump = true
		_air_dash = true
		_last_kick = Vector3.ZERO
		_spare_kick = true
	if is_dashing():
		return
	# Beats gravity, then settles at `power` (or hovers at the top).
	velocity.y = move_toward(velocity.y, lerpf(-2.0, power, strength), 150.0 * delta)

func _try_dash() -> void:
	if _dash_cd > 0.0 or (not is_on_floor() and not _air_dash and not surfing) or gun.zipping():
		return
	if gun.swinging():
		_dash_cd = dash_cooldown
		_air_dash = false
		gun.boost()
		Sfx.play("dash", -1.0)
		camera_rig.kick(8.0)
		_afterimages()
		return
	if surfing:
		_dash_cd = dash_cooldown * 2.0
		surf_burst(9.0)
		Sfx.play("dash", -1.0)
		_afterimages()
		return
	_surf_air = 0.0
	if not is_on_floor():
		_air_dash = false
	var wish := wish_dir()
	_dash_dir = wish.normalized() if wish.length() > 0.1 else facing
	facing = _dash_dir
	var spd := maxf(dash_speed, Vector2(velocity.x, velocity.z).length() + 4.0)
	velocity = _dash_dir * spd
	_dash_left = dash_time
	_since_dash = 0.0
	_dash_cd = dash_cooldown
	attack = ""
	Sfx.play("dash", -1.0)
	FX.shake(0.15)
	camera_rig.kick(9.0)
	FX.ring(global_position + Vector3.UP * 0.9, 1.5, FX.WHITE, FX.EMBER, 0.22, true)
	FX.sparks(global_position + Vector3.UP * 0.8, -_dash_dir, FX.GOLD, 14, 13.0, 30.0)
	if is_on_floor():
		FX.dust(global_position, 9, 6.0)
	_afterimages()

## Which way along the ramp, level with the ramp itself.
func _surf_axis() -> Vector3:
	if _surf_pipe:
		return _surf_pipe.global_basis.z.normalized()
	return _surf_normal.cross(Vector3.UP).normalized()

func _start_surf() -> void:
	_surf_air = 0.0
	surf_up = surf_up.lerp(_surf_normal, 0.5).normalized()
	var hard := -velocity.dot(_surf_normal)
	if hard > 8.0:
		Sfx.play("land", clampf(hard * 0.4 - 17.0, -13.0, -2.0))
		FX.sparks(global_position, _surf_normal, FX.GOLD, 14, 12.0, 60.0)
		visual.kick_stretch(-clampf(hard * 0.15, 1.5, 4.0))
		camera_rig.land(hard)

## Rolled off the edge or the end without jumping.
func _leave_surf() -> void:
	_surf_air = 1.4
	if velocity.y > 7.0:
		# Straight up, so you drop back in instead of over the side.
		var across := _surf_ahead.cross(Vector3.UP).normalized()
		velocity -= across * velocity.dot(across)
		visual.flip(0.6)
		Sfx.play("whoosh", -4.0, 0.9)
		camera_rig.kick(5.0)

## Always carries you along. Sideways input carves, momentum does the rest.
func _surf_move(wish: Vector3, delta: float) -> void:
	var axis := _surf_axis()
	var across := _surf_normal.cross(axis).normalized()
	var run := velocity.dot(axis)
	var slide := velocity.dot(across)

	var push := wish.dot(axis)
	var way := signf(run)
	if absf(run) < 3.0:
		# Barely moving: go wherever the camera looks.
		way = signf(axis.dot(Basis(Vector3.UP, camera_rig.yaw) * Vector3.FORWARD))
		way = 1.0 if way == 0.0 else way
	if absf(push) > 0.4:
		way = signf(push)
	# Carving hard makes you faster.
	var goal := (surf_fast if absf(push) > 0.4 else surf_cruise) + minf(absf(slide), 14.0) * 0.4
	if run * way > goal:
		run = move_toward(run, goal * way, 6.0 * delta)
	else:
		run = move_toward(run, goal * way, surf_accel * (2.0 if run * way < 0.0 else 1.0) * delta)

	var level := Vector3(across.x, 0, across.z)
	var steer := wish.dot(level) * surf_carve
	var pull := -across.y * surf_gravity
	if _surf_pipe == null and steer * pull < 0.0 and absf(wish.dot(level)) > 0.25:
		pull *= 0.4  # leaning into a straight ramp holds you up
	slide += (steer + pull) * delta
	slide *= exp(-0.9 * delta)
	slide = clampf(slide, -22.0, 22.0)
	if _surf_pipe == null and slide * across.y > 6.0:
		slide = 6.0 * signf(across.y)  # but doesn't throw you over the top

	_surf_ahead = Vector3(axis.x, 0, axis.z).normalized() * way
	# The last bit keeps him pressed onto the curve.
	velocity = axis * run + across * slide - _surf_normal * 2.0

## Shove forward along the ramp: dashes and boost strips.
func surf_burst(power: float) -> void:
	var ahead := _surf_axis()
	if ahead.dot(velocity) < 0.0:
		ahead = -ahead
	velocity += ahead * minf(power, maxf(max_speed - 2.0 - velocity.dot(ahead), 0.0))
	camera_rig.kick(11.0)
	FX.shake(0.15)
	Sfx.play("whoosh", -2.0, 1.1)
	FX.ring(global_position + surf_up * 0.9, 1.7, FX.WHITE, FX.EMBER, 0.25, true)
	FX.sparks(global_position + surf_up * 0.4, -ahead, FX.GOLD, 16, 15.0, 30.0)
	visual.kick_stretch(3.0)

## The direction the ride is going, for the camera.
func surf_heading() -> Vector3:
	return _surf_ahead

## The enemy he is stuck to in an air combo, if any.
func air_target() -> EnemyBase:
	return _lock if _lock and is_instance_valid(_lock) and not _lock.dead else null

func _read_surfaces() -> void:
	var wish := wish_dir()
	var best := INF
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var n := c.get_normal()
		var pipe := c.get_collider() as SurfPipe
		if pipe or (n.y > 0.3 and n.y < 0.68 and not is_on_floor()):
			# Wedged between two ramps: take the one you lean into.
			if wish.dot(n) < best:
				best = wish.dot(n)
				_surf_pipe = pipe
				_surf_normal = n
			_surf_time = 0.08
			_air_jump = true
			_air_dash = true
			_last_kick = Vector3.ZERO
			_spare_kick = true
		elif absf(n.y) < 0.2 and not is_on_floor() and c.get_collider() is StaticBody3D \
				and not (c.get_collider() as Node).is_in_group("no_climb"):
			_wall_normal = Vector3(n.x, 0, n.z).normalized()
			_wall_time = wall_grace

# --- Combat ------------------------------------------------------------------

## Attacks that control your movement themselves (rushes and slams).
func _attack_moves_player() -> bool:
	if attack == "":
		return false
	var data: Dictionary = ATTACKS[attack]
	if data.has("rush"):
		if global_position.distance_to(_pierce_from) > _pierce_dist:
			attack_t = maxf(attack_t, data.hit[1])
		var fast: bool = attack_t < data.hit[1]
		velocity = _rush_dir * (data.rush if fast else 4.0) + Vector3.DOWN * (1.0 if is_on_floor() else 0.0)
		return true
	# Air combos stick to their target, wherever it drifts.
	if _lock and is_instance_valid(_lock) and not _lock.dead:
		var to := _lock.spot_near(global_position) - global_position
		var side := Vector3(to.x, 0, to.z)
		if side.length() > 0.2:
			facing = side.normalized()
		velocity = ((_lock.global_position - facing * 1.5 - global_position) * 16.0).limit_length(36.0)
		return true
	if data.has("slam"):
		if attack_t < data.windup:
			velocity.y = lerpf(data.rise, 0.0, attack_t / data.windup)
		else:
			velocity = Vector3(velocity.x * 0.9, -data.fall, velocity.z * 0.9)
		return true
	return false

## Heavy attack after heavy attack takes it out of him: a few in a row and he has
## to stop. Light ones give a little back.
func _catch_breath(delta: float) -> void:
	_heavy_ago += delta
	_hurt_ago += delta
	no_breath = move_toward(no_breath, 0.0, 3.0 * delta)
	if _heavy_ago > breath_wait:
		breath = minf(breath + breath_back * delta, breath_max)
	if tired > 0.0:
		var before := tired
		tired = maxf(tired - delta, 0.0)
		if fmod(before, 0.42) < delta:
			Sfx.play("smoke_exhale", -9.0, 1.7)
			var mouth := head.global_position + facing * 0.45
			FX.burst(mouth, FX.BONE, 2, 1.3, 0.10, FX.Shape.PUFF, 1.0)
			FX.burst(head.global_position + Vector3.UP * 0.35, FX.DUSK, 2, 2.2, 0.09, FX.Shape.DROP, -9.0)
	elif breath < 1.0 and attack == "" and _heavy_ago < 0.6 and is_on_floor() and not held and not dead:
		_tire()

## Hands on his knees: that's all he's got.
func _tire() -> void:
	tired = tired_time
	chain = ""
	_queued = ""
	_combo_window = 0.0
	velocity.x *= 0.25
	velocity.z *= 0.25
	visual.play("tired")
	_say(["Phew...", "Can't... do... more...", "Need... a breather..."].pick_random())

## Tried anyway.
func _out_of_breath() -> void:
	no_breath = 1.0
	chain = ""
	_combo_window = 0.0
	Sfx.play("fizzle", -12.0, 1.7)
	FX.burst(head.global_position + Vector3.UP * 0.4, FX.SMOKE, 4, 2.0, 0.16, FX.Shape.PUFF, 4.0)
	if is_on_floor() and tired <= 0.0:
		_tire()

## A few words over his head that don't stop the game.
func _say(words: String, big := 1.0, off := Vector3.ZERO) -> void:
	var l := Label3D.new()
	l.text = words
	l.font = load(UIStyle.BRUSH)
	l.font_size = 72
	l.outline_size = 22
	l.pixel_size = 0.0052 * big
	l.modulate = UIStyle.BONE
	l.outline_modulate = UIStyle.INK
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 5
	l.outline_render_priority = 4
	add_child(l)
	l.position = off + Vector3(0, 2.35, 0)
	l.scale = Vector3.ONE * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "position:y", off.y + 2.65, 0.16)
	tw.tween_interval(1.1)
	tw.tween_property(l, "position:y", off.y + 3.0, 0.3)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)

func _start_attack(button: String) -> void:
	_queued = ""
	var in_air := not is_on_floor()
	var tree: Dictionary = AIR_COMBOS if in_air else GROUND_COMBOS
	if _combo_window > 0.0 and _chain_in_air == in_air and tree.has(chain + button):
		chain += button
	else:
		chain = button
	if button == "L":
		breath = minf(breath + 0.3, breath_max)
	elif chain.begins_with("R"):
		# Only heavies out of nowhere. As the end of a combo they're free.
		if breath < 1.0:
			_out_of_breath()
			return
		breath -= 1.0
		_heavy_ago = 0.0
	# One slash + uppercut per airtime, unless you're hitting something: every
	# hit on a launched enemy gives it back. Slams are always allowed.
	if in_air and button == "L" and _air_combo_used:
		chain = ""
		return
	var launched := _find_airborne(9.0) if in_air else null
	var move: String = tree[chain]
	if move in NEEDS_LAUNCHED and launched == null:
		if button == "L":
			chain = ""
			return
		move = "plunge"
	_chain_in_air = in_air
	_lock = null
	_multi = 0.0
	attack = move
	if attack == "uppercut":
		_air_combo_used = true
	var last := not (tree.has(chain + "L") or tree.has(chain + "R"))
	combo_changed.emit(chain, attack, last)
	attack_t = 0.0
	_already_hit.clear()
	_trail_tick = 0.0
	_dash_left = 0.0

	# Aim: stick direction, then nudge onto the nearest enemy in front.
	var wish := wish_dir()
	if wish.length() > 0.1:
		facing = wish.normalized()
	# The backstitch looks behind you first, to go back through what you just pierced.
	if attack == "backstitch":
		# (Unless it's too solid to have gone through at all.)
		var wall := _find_target(facing, 3.0 + 4.0)
		if wall == null or not wall.is_solid():
			facing = -facing
	var target := _find_target(facing, 9.0 if ATTACKS[attack].has("rush") else 6.0)
	if locked_on:
		# Locked on: go for that one, from further away too.
		var reach := locked_on.body_radius + (13.0 if ATTACKS[attack].has("rush") else 6.0)
		if attack != "backstitch" and Vector2(locked_on.global_position.x - global_position.x, locked_on.global_position.z - global_position.z).length() < reach:
			target = locked_on
	if launched:
		target = launched
		if ATTACKS[attack].has("lift") and not ATTACKS[attack].has("rush"):
			_lock = launched
	if target:
		var to := target.spot_near(global_position) - global_position
		to.y = 0.0
		if to.length() > 0.1:
			facing = to.normalized()
	# Nothing to fight? Then aim at a candle, rope or wax wall close by.
	if launched == null and (target == null or global_position.distance_to(target.global_position) > 3.4 + target.body_radius):
		var at := _find_object(facing)
		if at != Vector3.INF:
			var to := at - global_position
			to.y = 0.0
			if to.length() > 0.1:
				facing = to.normalized()
			target = null
	_rush_dir = facing

	var data: Dictionary = ATTACKS[attack]
	var lunge: float = data.lunge
	if target and global_position.distance_to(target.global_position) < 1.0 + target.body_radius:
		lunge = 0.0
	var flat := Vector3(velocity.x, 0, velocity.z)
	velocity.x = facing.x * maxf(lunge, flat.dot(facing))
	velocity.z = facing.z * maxf(lunge, flat.dot(facing))
	match attack:
		"air_slash":
			velocity.y = maxf(velocity.y, 5.0)
			_hang = 0.3
			if target:
				# Swoop to their height so the follow-up always reaches.
				var drop := target.global_position.y + 1.2 - global_position.y
				if drop < -0.4 and _lock == null:
					velocity.y = maxf(drop / 0.2, -16.0)
		"uppercut", "launcher":
			velocity.y = 12.0
			_hang = 0.6
		"thread", "loop":
			var gap := target.global_position + Vector3.UP * 0.1 - global_position
			_rush_dir = gap.normalized() if gap.length() > 0.2 else facing
			_pierce_from = global_position
			_pierce_dist = gap.length() + 2.2
			Sfx.play("pierce", -1.0, 1.25 if attack == "loop" else 1.12)
			FX.ring(global_position + Vector3.UP * 0.9, 1.2, FX.WHITE, FX.GOLD, 0.2, true)
			camera_rig.kick(6.0)
			_afterimages()
		"bobbin":
			visual.whirl(data.t)
		"pierce", "backstitch":
			_pierce_from = global_position
			# Come out just past the target, close enough to keep the combo going.
			_pierce_dist = 8.0
			if target:
				var to_it := target.spot_near(global_position) - global_position
				_pierce_dist = Vector2(to_it.x, to_it.z).length() + 1.7
			Sfx.play("pierce", -1.0, 1.12 if attack == "backstitch" else 1.0)
			FX.ring(global_position + Vector3.UP * 0.9, 1.3, FX.WHITE, FX.GOLD, 0.2, true)
			camera_rig.kick(8.0)
			_afterimages()
		"whirl":
			visual.whirl(data.t)
			# Spin into whoever is closest, on any side.
			var near := _find_target(facing, 6.5, true)
			if near:
				var gap := near.spot_near(global_position) - global_position
				gap.y = 0.0
				var drive := gap.normalized() * clampf(gap.length() * 5.0 - 6.0, 0.0, 22.0)
				velocity.x = drive.x
				velocity.z = drive.z
		"down_strike", "plunge", "meteor":
			# The somersault must finish before the drop. Plunge is too quick for one.
			if attack != "plunge":
				visual.flip(data.windup)
			if target:
				# Drift over the target so the slam lands on it.
				var gap := target.spot_near(global_position) - global_position
				gap.y = 0.0
				var push := gap.limit_length(5.0) * 3.0
				velocity.x = push.x
				velocity.z = push.z

	if flame == Flame.BLAZE:
		Sfx.play("whoosh_blaze", -1.0, 1.2 if attack == "jab" else 1.0)
		FX.shake(0.12)
	else:
		Sfx.play("whoosh", -3.0 if flame == Flame.FLAME else -8.0, 1.25 if attack == "jab" else 1.0)
	_swoosh(data)

func _swoosh(data: Dictionary) -> void:
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position.y = 0.95
	pivot.rotation.y = atan2(-facing.x, -facing.z)
	var reach: float = data.range * _reach_scale()
	match attack:
		"jab":
			FX.thrust(pivot, reach * 1.15, 0.26, flame)
		"lunge":
			FX.thrust(pivot, reach * 1.7, 0.55, flame)
		"pierce", "backstitch":
			FX.thrust(pivot, reach * 2.6, 0.7, flame)
		"flurry":
			pass
		"thread", "loop":
			pivot.rotation.x = asin(clampf(_rush_dir.y, -1.0, 1.0))
			FX.thrust(pivot, reach * 2.2, 0.55, flame)
		"whirl", "bobbin":
			FX.slash_arc(pivot, reach, 350.0, flame, 0.12)
			var second := pivot
			get_tree().create_timer(0.13).timeout.connect(func() -> void:
				if is_instance_valid(second):
					FX.slash_arc(second, reach * 1.12, 350.0, flame, -0.12))
		"down_strike", "plunge", "meteor":
			pass
		"uppercut", "launcher":
			pivot.rotation.z = PI * 0.5
			FX.slash_arc(pivot, reach * 1.1, 210.0, flame, 0.0, true)
		_:
			FX.slash_arc(pivot, reach * 1.05, 215.0, flame, 0.28 if attack == "slash" else -0.2)
	if flame == Flame.BLAZE and attack not in ["jab", "flurry"] and not data.has("slam"):
		FX.burst(pivot.global_position + facing * reach * 0.7, FX.EMBER, 10, 6.0, 0.3, FX.Shape.FLAME, 5.0)
	get_tree().create_timer(0.55).timeout.connect(pivot.queue_free)

## One thrust of the flurry, each from a slightly different angle.
func _stab(data: Dictionary) -> void:
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position = Vector3(randf_range(-0.2, 0.2), 0.95 + randf_range(-0.25, 0.3), 0)
	pivot.rotation = Vector3(randf_range(-0.28, 0.28), atan2(-facing.x, -facing.z) + randf_range(-0.3, 0.3), 0)
	FX.thrust(pivot, data.range * _reach_scale() * 1.15, 0.2, flame)
	Sfx.play("whoosh", -8.0, 1.3 + attack_t * 1.2)
	get_tree().create_timer(0.3).timeout.connect(pivot.queue_free)

func _reach_scale() -> float:
	return [0.9, 1.0, 1.2][flame]

## The nearest enemy that's off the ground, in any direction you're not
## facing away from.
func _find_airborne(max_dist: float) -> EnemyBase:
	var best: EnemyBase = null
	var best_score := INF
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if not e.is_airborne() or e.is_heavy() or e.doomed:
			continue
		var to := e.spot_near(global_position) - global_position
		var flat := Vector3(to.x, 0, to.z)
		if to.length() > max_dist or (flat.length() > 2.0 and flat.normalized().dot(facing) < -0.2 and juggling <= 0.0) or not can_reach(e):
			continue
		# Stay on whoever you're already juggling.
		var score := to.length() - (4.0 if e.juggles > 0 else 0.0)
		if score < best_score:
			best_score = score
			best = e
	return best

func _find_target(dir: Vector3, max_dist: float, any_side := false) -> EnemyBase:
	var best: EnemyBase = null
	var best_score := INF
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if e.dead or e.doomed:
			continue
		var to := e.spot_near(global_position) - global_position
		if absf(to.y) > 3.5:
			continue
		to.y = 0.0
		var d := to.length()
		if d > max_dist or (not any_side and d > 1.2 and to.normalized().dot(dir) < 0.5) or not can_reach(e):
			continue
		var score := d - to.normalized().dot(dir) * 2.0
		if score < best_score:
			best_score = score
			best = e
	return best

## False when a wall is between him and an enemy. Tried from the chest and from
## higher up, so a low crate or a step doesn't save anyone.
func can_reach(e: EnemyBase) -> bool:
	var space := get_world_3d().direct_space_state
	for from: float in [0.9, 1.7]:
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * from, e.aim_point() + Vector3.UP * (from - 0.9), 1, [get_rid(), e.get_rid()])
		if space.intersect_ray(q).is_empty():
			return true
	return false

## False when a wall or door is in the way.
func _can_touch(o: Node3D, at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.9, at, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit.collider == o or o.is_ancestor_of(hit.collider)

## Where the nearest unsolved puzzle object is, or INF if none is in reach.
func _find_object(dir: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_score := INF
	var from := global_position + Vector3.UP * 0.9
	for o in get_tree().get_nodes_in_group("hittable"):
		if o.has_method("wants_hit") and not o.wants_hit():
			continue
		var at: Vector3 = o.hit_center_for(from) if o.has_method("hit_center_for") else o.hit_center()
		var to := at - from
		if absf(to.y) > 2.2:
			continue
		to.y = 0.0
		var d := to.length()
		var ahead := to.normalized().dot(dir)
		if d > 4.0 or (d > 2.4 and ahead < 0.4):
			continue
		if d - ahead < best_score and _can_touch(o, at):
			best_score = d - ahead
			best = at
	return best

func _update_attack(delta: float) -> void:
	if attack == "":
		return
	var data: Dictionary = ATTACKS[attack]
	attack_t += delta
	if data.has("multi") and attack_t >= data.hit[0] and attack_t <= data.hit[1]:
		_multi -= delta
		if _multi <= 0.0:
			_multi = data.multi
			_already_hit.clear()
			if attack == "flurry":
				_stab(data)
	if attack_t >= data.hit[0] and attack_t <= data.hit[1]:
		_apply_hits(data)
	# Blaze: ground slashes leave fire behind, uppercut makes a column (on hit
	# at the enemy, otherwise just in front of you).
	if flame == Flame.BLAZE and attack in ["slash", "lunge", "pierce", "backstitch"]:
		_trail_tick -= delta
		if _trail_tick <= 0.0 and attack_t >= data.hit[0]:
			_trail_tick = 0.05
			if attack == "slash":
				_drop_fire(global_position + facing * 2.0)
				_trail_tick = 1.0
			else:
				_drop_fire(global_position + facing * 0.8)
	if attack == "uppercut" and flame == Flame.BLAZE and attack_t >= data.hit[0] and _trail_tick <= 0.0:
		_trail_tick = 10.0
		var t := _find_target(facing, data.range + 1.0)
		var at := t.global_position if t else global_position + facing * 1.8
		FireHazard.spawn(get_tree(), _floor_below(at), 1.3, 7.0, 2.0)
		Sfx.play("whoosh_blaze", 2.0, 0.7)
		FX.shake(0.4)
	if flame == Flame.BLAZE and attack == "whirl" and _trail_tick <= 0.0 and attack_t >= data.hit[0]:
		_trail_tick = 10.0
		_fire_ring(2.6, 4)
	if data.has("slam") and attack_t > data.windup:
		FX.burst(global_position + Vector3.UP * 1.2, FX.EMBER, 1, 1.5, 0.3, FX.Shape.FLAME, 6.0)
		if is_on_floor() or surfing:
			_slam(data)
			attack_t = data.t
	if attack_t >= data.t:
		var finished := attack
		attack = ""
		if data.has("rush"):
			velocity = _rush_dir * 4.0
		elif _lock:
			velocity *= 0.15
		_lock = null
		var tree: Dictionary = AIR_COMBOS if _chain_in_air else GROUND_COMBOS
		_combo_window = 0.6 if _chain_in_air else 0.38
		if not (tree.has(chain + "L") or tree.has(chain + "R")):
			chain = ""
			_queued = ""

## The end of a down strike, plunge or meteor.
func _slam(data: Dictionary) -> void:
	var meteor := attack == "meteor"
	var radius: float = data.slam * _reach_scale()
	var landed := false
	_already_hit.clear()
	_hit_objects(radius, 360.0)
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if e.dead:
			continue
		var to := e.spot_near(global_position) - global_position
		var height := absf(to.y)
		to.y = 0.0
		if to.length() > radius + e.body_radius or height > 2.0 or not can_reach(e):
			continue
		landed = true
		var dir := to.normalized() if to.length() > 0.1 else facing
		e.take_hit(data.slam_dmg, dir * (10.0 if meteor else 6.0), 11.0 if meteor else 7.0, flame == Flame.BLAZE)
		hits += 1
		_hits_left = 1.6
		gain_charge()
		Sfx.play_at("needle_hit", e.global_position, 4.0, 0.7)
		FX.impact(e.global_position + Vector3.UP * 0.6, Vector3.UP, true, flame == Flame.BLAZE)
	velocity = Vector3.ZERO
	Sfx.play("slam", 3.0 if meteor else 0.0, 0.8 if meteor else 1.0)
	FX.slam(global_position, radius, meteor)
	FX.shake(0.7 if meteor else 0.45)
	camera_rig.punch(13.0 if meteor else (9.0 if landed else 5.0))
	camera_rig.shove(Vector3.DOWN, 9.0 if meteor else 6.0)
	visual.plant()
	visual.kick_stretch(-4.0)
	if landed:
		FX.hitstop(0.13 if meteor else 0.09)
	if flame == Flame.BLAZE:
		_fire_ring(radius * 0.7, 5 if meteor else 4)
		if meteor:
			FireHazard.spawn(get_tree(), global_position, 0.9, 6.0, 0.9)

func _fire_ring(radius: float, count: int) -> void:
	for i in count:
		var a := TAU * i / count
		_drop_fire(global_position + Vector3(cos(a), 0, sin(a)) * radius)

## The same spot, or just short of the wall if there is one on the way.
func _before_wall(pos: Vector3) -> Vector3:
	var up := Vector3.UP * 0.9
	var q := PhysicsRayQueryParameters3D.create(global_position + up, pos + up, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position - up + hit.normal * 0.4 if hit else pos

func _floor_below(pos: Vector3) -> Vector3:
	pos = _before_wall(pos)
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.5, pos + Vector3.DOWN * 12.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if hit else pos

func _drop_fire(pos: Vector3) -> void:
	pos = _before_wall(pos)
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP, pos + Vector3.DOWN * 1.5, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit:
		return
	var burning: Array[FireHazard] = []
	for f: FireHazard in get_tree().get_nodes_in_group("fire"):
		if f.is_patch() and f.is_burning():
			if f.global_position.distance_to(hit.position) < fire_spacing:
				return
			burning.append(f)
	if burning.size() >= fire_limit:
		burning[0].burn_out()
	FireHazard.spawn(get_tree(), hit.position, 0.8, 1.0, fire_time)

## Candles, ropes, wax walls: anything in the "hittable" group.
func _hit_objects(reach: float, arc: float) -> void:
	var from := global_position + Vector3.UP * 0.9
	for o in get_tree().get_nodes_in_group("hittable"):
		if o in _already_hit:
			continue
		var at: Vector3 = o.hit_center_for(from) if o.has_method("hit_center_for") else o.hit_center()
		var to := at - from
		var height := absf(to.y)
		to.y = 0.0
		if to.length() > reach + o.body_radius or height > 1.9:
			continue
		if arc < 360.0 and to.length() > 0.9 and rad_to_deg(facing.angle_to(to.normalized())) > arc * 0.5:
			continue
		if not _can_touch(o, at):
			continue
		_already_hit.append(o)
		o.on_player_hit(self)
		FX.star(at, 0.7, FX.WHITE, FX.GOLD, 0.12)

func _apply_hits(data: Dictionary) -> void:
	var reach: float = data.range * _reach_scale()
	_hit_objects(reach, data.arc)
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if e.dead or e in _already_hit:
			continue
		var to := e.spot_near(global_position) - global_position
		var vertical := to.y
		to.y = 0.0
		var d := to.length()
		if d > reach + e.body_radius or vertical < -3.6 or vertical > 3.0:
			continue
		if data.arc < 360.0 and d > 1.2 and rad_to_deg(facing.angle_to(to.normalized())) > data.arc * 0.5:
			continue
		if not can_reach(e):
			continue
		_already_hit.append(e)
		var dir := to.normalized() if d > 0.1 else facing
		var in_combo: bool = data.has("lift") and e.is_airborne() and not is_on_floor()
		if in_combo:
			e.juggle(data.dmg, dir * data.knock, data.lift, flame == Flame.BLAZE)
		else:
			e.take_hit(data.dmg, dir * data.knock, data.launch, flame == Flame.BLAZE)
		# A beaten enemy gives nothing back, so it can't be used to stay up.
		if e.dead or e.doomed:
			pass
		elif (in_combo and not e.is_heavy()) or (not in_combo and data.launch > 8.0):
			# Keep the party going: air combo, double jump and dash all come back.
			_air_combo_used = false
			_air_jump = true
			_air_dash = true
			_air_rest = 0.55
			juggling = 1.0
		hits += 1
		_hits_left = 1.6
		gain_charge()
		Sfx.play_at("needle_hit", e.global_position, 4.0, 0.85 if data.dmg > 1 else 1.0)
		var from := global_position + Vector3.UP * 0.95
		var at := e.aim_point()
		if e.body_radius > 1.2:
			at = Vector3(at.x, clampf(from.y, at.y - 2.5, at.y + 1.5), at.z) - dir * e.body_radius * 0.6
		FX.impact(at.lerp(from, 0.3), dir + Vector3.UP * (1.6 if data.launch > 8.0 else 0.1), data.dmg > 1, flame == Flame.BLAZE)
		var light: bool = data.has("multi")
		FX.hitstop(0.09 if data.dmg > 1 else (0.022 if light else 0.045))
		FX.shake(0.3 if data.dmg > 1 else (0.1 if light else 0.15))
		camera_rig.punch(9.0 if data.dmg > 1 else (1.5 if light else 3.5))
		camera_rig.shove(dir, 6.0 if data.dmg > 1 else 2.0)

# --- Feel --------------------------------------------------------------------

## The needle draws a hoop around him as he somersaults.
func _flip_arc() -> void:
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position.y = 1.0
	pivot.rotation = Vector3(0, atan2(-facing.x, -facing.z), PI * 0.5)
	FX.slash_arc(pivot, 1.25, 300.0, mini(flame, 1), 0.0, false, 0.22)
	get_tree().create_timer(0.4).timeout.connect(pivot.queue_free)

func _update_wind(delta: float) -> void:
	var speed := velocity.length()
	var target := linear_to_db(clampf((speed - run_speed) / 25.0, 0.001, 1.0))
	if surfing:
		target = maxf(target, -8.0)
	_wind.volume_db = move_toward(_wind.volume_db, target, 120.0 * delta)
	_wind.pitch_scale = 0.8 + clampf(speed / max_speed, 0.0, 1.0)

func is_dashing() -> bool:
	return _dash_left > 0.0

func is_wall_sliding() -> bool:
	return _wall_time > 0.0 and velocity.y < 0.0 and not is_on_floor()

func _animate(delta: float) -> void:
	var flat := Vector3(velocity.x, 0, velocity.z)
	if gun.swinging():
		facing = gun.ahead
	elif attack == "" and walk == null and flat.length() > 1.0 and _wall_lock <= 0.0 and not gun.recoiling():
		facing = flat.normalized()
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-facing.x, -facing.z), minf(1.0, 18.0 * delta))
	# Stand square on the ramp while surfing, feet touching it.
	surf_up = surf_up.lerp(_surf_normal if surfing else Vector3.UP, 1.0 - exp((-14.0 if surfing else -6.0) * delta)).normalized()
	visual.rotation.z = -asin(clampf(surf_up.dot(Basis(Vector3.UP, visual.rotation.y).x), -1.0, 1.0))
	visual.position = (Vector3.UP - surf_up) * 0.38
	visual.visible = (invuln <= 0.0 or fmod(invuln, 0.14) > 0.05) and not camera_rig.too_close
	_wake.strength = move_toward(_wake.strength, 1.0 if surfing else 0.0, 6.0 * delta)
	visual.animate(self, delta)
	# On top of the train the sparks blow off behind him too.
	_fire.gravity = walk.global_basis.z * (24.0 + 14.0 * walk.gust) + Vector3.UP * 2.0 if walk and not held else Vector3(0, 5, 0)

	var speed := velocity.length()
	_trail.strength = clampf((speed - run_speed - 1.5) / 11.0, 0.0, 1.0) * [0.35, 0.8, 1.2][flame] * (0.5 if surfing else 1.0) * (0.14 if gun.hang > 0.0 or line else (0.3 if gun.floating > 0.0 else 1.0))
	_foot_dust -= delta
	if _foot_dust <= 0.0:
		if visual.act == "sprint_stop" and flat.length() > 3.0 and is_on_floor():
			# The needle scrapes a line of sparks behind him.
			_foot_dust = 0.03
			FX.sparks(global_position - facing * 1.0 + Vector3.UP * 0.08, facing + Vector3.UP * 0.7, FX.GOLD, 4, 8.0, 35.0)
		elif surfing and flat.length() > 6.0:
			_foot_dust = 0.05
			FX.sparks(global_position, -flat.normalized() + _surf_normal * 0.5, FX.GOLD if randf() < 0.6 else FX.EMBER, 4, 12.0, 25.0)
		elif is_wall_sliding():
			_foot_dust = 0.08
			FX.dust(global_position - _wall_normal * 0.3 + Vector3.UP * 0.4, 2, 1.5)
		elif is_on_floor() and flat.length() > sprint_speed + 2.0:
			_foot_dust = 0.05
			FX.dust(global_position, 2, 2.5)

func _afterimages() -> void:
	for i in 4:
		FX.ghost($Visual/Model)
		await get_tree().create_timer(0.04).timeout
		if not is_inside_tree():
			return
