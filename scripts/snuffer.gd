class_name Snuffer
extends EnemyBase
## The boss of the Unlit House: a huge bird with a wing made of scissors that
## puts out every flame it finds. Its poses live in snuffer_poses.gd.

signal beaten

enum Mode { SHOW, FIGHT, DEAD }

const SIZE := 1.25
const WALL := 27.0      ## it stays this close to the middle of the hall
const PILLAR := 5.6     ## and this far from the Great Candle
const PILLAR_TOP := 22.0

## Damage it takes before it falls over.
@export var poise := 40
## Middle of its arena. The floor is at this height too.
var arena := Vector3.ZERO
var mode := Mode.SHOW
var raging := false

var move := "fly"
var t := 0.0
var _rate := 1.0
var _plan: Array[String] = []
var _wait := 1.2
var _poise_left := 0
var _flap := 0.0
var _pose := {}
var _blend := 14.0
var _fired := 0
var _hurt_done := false
var _aim_dir := Vector3.FORWARD
var _aim_at := Vector3.ZERO
var _roll := 0.0
var _bank := 0.0
var _spin := 0.0
## Cutscenes lean and roll it with these.
var show_roll := 0.0
var show_spin := 0.0
var _flinch := 0.0
var _orbit := 0.0
var _orbit_way := 1.0
var _swoops := 0
var _last := ""
var _shock := -1.0
var _shock_at := Vector3.ZERO
var _shock_hit := false
var _speed_now := 0.0
var _spark := 0.0
var _tip: Node3D
var _tip_l: Node3D
var _trail: RibbonTrail
var _trail_l: RibbonTrail
var _wind: CPUParticles3D

@onready var model: Node3D = $Visual/Model
@onready var _joint := {
	"body": _part("Body"), "head": _part("Head"), "jaw": _part("Jaw"), "tail": _part("Tail"),
	"wr": _part("WingR"), "wr2": _part("WingR2"), "wl": _part("WingL"), "wl2": _part("WingL2"),
	"ll": _part("LegL"), "lr": _part("LegR"), "sl": _part("ShinL"), "sr": _part("ShinR"),
}

func _part(n: String) -> Node3D:
	return model.find_child(n, true, false) as Node3D

func _ready() -> void:
	super()
	collision_mask = 0
	look = ToonLook.new($Visual, 100.0, preload("res://models/textures/bird_face.png"))
	model.scale = Vector3.ONE * SIZE
	_poise_left = poise
	_pose = SnufferPoses.sample("fly", 0.0, 0.0)
	_tip = Node3D.new()
	_tip.position = Vector3(2.2, 0, 0.5)
	_joint.wr2.add_child(_tip)
	_tip_l = Node3D.new()
	_tip_l.position = Vector3(-2.2, 0, 0.5)
	_joint.wl2.add_child(_tip_l)
	_trail = RibbonTrail.attach(self, _tip, 1.0, 0.24, FX.WHITE, FX.DUSK, FX.NIGHT)
	_trail_l = RibbonTrail.attach(self, _tip_l, 0.6, 0.2, FX.DUSK, FX.SMOKE, FX.NIGHT)
	_wind = FX.sprite_particles(FX.Shape.PUFF, FX.DUSK, 46, 0.3, 0.7)
	_wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wind.emission_box_extents = Vector3(3.5, 1.8, 0.5)
	_wind.direction = Vector3.FORWARD
	_wind.spread = 9.0
	_wind.gravity = Vector3.ZERO
	_wind.initial_velocity_min = 20.0
	_wind.initial_velocity_max = 34.0
	_wind.position = Vector3(0, 2.0, -2.0)
	_wind.emitting = false
	visual.add_child(_wind)

## Don't fill the whole screen when it flies past the camera.
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and mode != Mode.SHOW:
		model.visible = cam.global_position.distance_to(aim_point()) > 3.4

# --- What the rest of the game asks ------------------------------------------

func aim_point() -> Vector3:
	return _joint.body.global_position + Vector3.UP * 0.9

## Too big to juggle.
func is_airborne() -> bool:
	return false

func is_heavy() -> bool:
	return true

func fight() -> void:
	mode = Mode.FIGHT
	_wait = 0.9
	_play("fly")

func take_hit(damage: int, knock: Vector3, _launch: float, set_fire: bool) -> void:
	if mode != Mode.FIGHT:
		return
	if set_fire:
		ignite(2.0)
	look.flash(0.55)
	stun = 0.12
	if move == "daze":
		damage += 1
	elif move in ["fly", "stand", "sharpen", "hop"]:
		_flinch = 1.0
	if move == "fly":
		velocity += Vector3(knock.x, 0, knock.z) * 0.25
	_shed(1 + damage)
	Sfx.play_at("squawk", global_position, -10.0, randf_range(0.8, 1.2))
	_wear(damage)

func juggle(damage: int, push: Vector3, _lift: float, set_fire: bool) -> void:
	take_hit(damage, push, 0.0, set_fire)

## Its own feather coming back.
func sting(damage: int) -> void:
	if mode != Mode.FIGHT:
		return
	look.flash(0.55)
	_flinch = 1.4
	stun = 0.3
	_shed(5)
	Sfx.play_at("squawk", global_position, 0.0)
	_wear(damage + 2)

func _wear(damage: int) -> void:
	_poise_left -= damage
	_damage(damage)
	if dead or mode != Mode.FIGHT:
		return
	if not raging and hp <= max_hp / 2:
		raging = true
		_poise_left = poise
		_plan = ["spin"]
		_play("scream")
		_wind.emitting = false
	elif _poise_left <= 0 and move not in ["daze", "scream"]:
		_knock_down()

func _damage(amount: int) -> void:
	if mode == Mode.DEAD:
		return
	hp = maxi(hp - amount, 0)
	bar_time = 0.0      # it has a bar of its own
	if hp <= 0:
		_fall()

func _squash() -> void:
	pass

func death_color() -> Color:
	return FX.DUSK

func _knock_down() -> void:
	_poise_left = poise
	_wind.emitting = false
	player().heal(1)
	_play("daze")
	Sfx.play_at("screech", global_position, -4.0, 1.35)
	Sfx.play_at("slam", global_position, 0.0, 0.8)
	FX.shake(0.4)
	_shed(12)

func _shed(count: int) -> void:
	FX.burst(aim_point(), FX.DUSK, count, 6.0, 0.2, FX.Shape.PUFF, -4.0)
	if randf() < 0.35 + count * 0.05:
		_loose_feather(aim_point())

## A real feather that rocks its way down to the floor.
static func loose_feather(parent: Node, at: Vector3, wide := 1.5) -> void:
	var f := FeatherDart.MODEL.instantiate() as Node3D
	parent.add_child(f)
	ToonLook.new(f, 100.0)
	f.scale = Vector3.ONE * randf_range(0.5, 1.0)
	var from := at + Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1)) * wide
	f.global_position = from
	var phase := randf() * TAU
	var speed := randf_range(1.5, 2.3)
	var tw := f.create_tween()
	tw.tween_method(func(s: float) -> void:
		f.global_position = from + Vector3(sin(s * 2.4 + phase) * 1.1, -s * speed, cos(s * 1.7 + phase) * 0.8)
		f.rotation = Vector3(0.3, s + phase, sin(s * 2.4 + phase + 1.2) * 0.9), 0.0, 3.4, 3.4)
	tw.tween_property(f, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(f.queue_free)

func _loose_feather(at: Vector3) -> void:
	loose_feather(get_parent(), at)

# --- Dying -------------------------------------------------------------------

func _fall() -> void:
	mode = Mode.DEAD
	_extinguish()
	_wind.emitting = false
	_play("die")
	Sfx.play("screech", 2.0, 0.8)
	FX.shake(0.7)
	FX.star(aim_point(), 4.0, FX.WHITE, FX.GOLD, 0.3)
	FX.slowmo(0.3, 0.7, 0.05)

func _burst() -> void:
	dead = true
	var mid := aim_point()
	Sfx.play("moth_poof", 4.0, 0.6)
	Sfx.play("slam", 2.0, 0.7)
	FX.shake(0.8)
	FX.star(mid, 5.0, FX.WHITE, FX.GOLD, 0.3)
	FX.ring(global_position, 9.0, FX.WHITE, FX.DUSK, 0.6)
	FX.ring(mid, 6.0, FX.GOLD, FX.RED, 0.5, true)
	for c: Array in [[FX.DUSK, 40, 13.0, 0.5], [FX.ROSE, 18, 10.0, 0.4], [FX.BONE, 14, 8.0, 0.35]]:
		FX.burst(mid, c[0], c[1], c[2], c[3], FX.Shape.PUFF, -2.0)
	for i in 16:
		loose_feather(get_parent(), mid + Vector3.UP * randf_range(0, 3.5), 3.2)
	# The scissor wing is all that's left of it.
	var wing := Deaths._copy(_joint.wr)
	var holder := Gib.new()
	FX.add_child(holder)
	holder.global_position = wing.global_position
	wing.reparent(holder)
	holder.velocity = Vector3(randf_range(-3, 3), 13.0, randf_range(-3, 3))
	holder.spin = Vector3(5, 4, 0)
	holder.bounces = 3
	holder.life = 6.0
	holder.touched = func(at: Vector3, _n: Vector3, _last: bool) -> void:
		Sfx.play_at("clang", at, 2.0, randf_range(0.8, 1.1))
		FX.sparks(at, Vector3.UP, FX.GOLD, 16, 16.0, 60.0)
		FX.shake(0.25)
	visible = false
	$Shape.set_deferred("disabled", true)
	beaten.emit()

# --- Thinking ----------------------------------------------------------------

func _play(clip: String, blend := 14.0) -> void:
	move = clip
	t = 0.0
	_fired = 0
	_hurt_done = false
	_blend = blend
	_rate = (1.22 if raging else 1.0) if clip not in ["fly", "daze", "die", "scream"] else 1.0

func _to_player() -> Vector3:
	var to := player().global_position - global_position
	return Vector3(to.x, 0, to.z)

func _choose() -> void:
	if not _plan.is_empty():
		_start(_plan.pop_front())
		return
	var p := player()
	var d := _to_player().length()
	var grounded := p.global_position.y < arena.y + 4.0
	var bag: Array[String] = []
	if not grounded:
		bag = ["rise", "feathers", "rise"]
	elif d < 7.0:
		bag = ["slash", "slash", "peck", "slam", "gust", "stomp"]
	elif d < 15.0:
		bag = ["slash", "slam", "stomp", "feathers", "rise", "gust"]
	else:
		bag = ["rise", "rise", "feathers", "stomp", "sharpen"]
	if raging and grounded and d < 16.0:
		bag.append_array(["spin", "slash"])
	bag = bag.filter(func(m: String) -> bool: return m != _last) as Array[String]
	_start(bag.pick_random())

func _start(m: String) -> void:
	_last = m
	match m:
		"slash":
			# Swings in twos and threes.
			_plan.assign(["backhand"])
			if raging or randf() < 0.5:
				_plan.append("slam")
		"rise":
			_swoops = 2 if raging else 1
			Sfx.play_at("screech", global_position, -7.0, 1.25)
		"stomp":
			_aim_at = player().global_position
		"scream":
			pass
	if m in ["slash", "peck", "slam", "spin", "gust"]:
		Sfx.play_at("shink" if m != "gust" else "wing_flap", global_position, 2.0)
	_play(m)

func _done() -> void:
	var was := move
	if not _plan.is_empty() and was in ["slash", "backhand"]:
		# Keep swinging without a break.
		var next: String = _plan.pop_front()
		_last = next
		_play(next)
		return
	_play("fly", 9.0)
	_orbit_way = 1.0 if randf() < 0.5 else -1.0
	_wait = randf_range(0.5, 1.0) if raging else randf_range(0.9, 1.7)
	if was == "scream":
		_wait = 0.4
	elif was == "daze":
		_play("hop")
		_push_back(16.0)
	elif _to_player().length() < 4.0 and randf() < 0.45:
		_play("hop")
		_push_back(15.0)

func _push_back(power: float) -> void:
	velocity = -_to_player().normalized() * power + Vector3.UP * 5.0
	Sfx.play_at("wing_flap", global_position, 2.0, 1.2)
	FX.dust(global_position, 12, 8.0)

# --- Moving ------------------------------------------------------------------

func _behave(delta: float) -> void:
	_flinch = move_toward(_flinch, 0.0, 4.5 * delta)
	_update_shock(delta)
	if mode == Mode.SHOW:
		t += delta
		return
	if mode == Mode.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		_sink(delta, 26.0)
		t += delta
		if t > 2.5 and not dead:
			_burst()
		return
	var p := player()
	if p == null:
		return
	if p.dead and move == "fly":
		# Gloats over him.
		_plan.clear()
		_wait = 1.0
	var before := t
	t += delta * _rate
	var to := _to_player()
	var fwd := -visual.global_basis.z
	angry = move not in ["fly", "daze", "hop", "stand"]
	_wind.emitting = false
	match move:
		"fly":
			_circle(p, delta)
			_wait -= delta
			if _wait <= 0.0:
				_choose()
		"hop":
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			_sink(delta, 14.0)
			face(p.global_position, delta * 1.5)
		"scream":
			_brake(delta)
			_sink(delta, 20.0)
			face(p.global_position, delta)
			if _passed(before, 0.46):
				Sfx.play("screech", 1.0)
				FX.shake(0.5)
			if t > 0.46 and t < 1.4 and fmod(t, 0.16) < delta:
				FX.ring(_joint.head.global_position, 7.0, FX.WHITE, FX.RED, 0.4, true)
				_push_player(p, 5.0)
		"slash", "backhand":
			var hit := 0.52 if move == "slash" else 0.31
			_sink(delta, 24.0)
			if t < hit - 0.08:
				face(p.global_position, delta * 1.6)
				_drive(to, 4.4, 17.0, delta)
			else:
				_brake(delta, 45.0)
			if _passed(before, hit - 0.06):
				_swipe(move == "backhand")
				velocity += fwd * 8.0
			if t > hit - 0.05 and t < hit + 0.12:
				_strike(p, 5.6, 210.0, 2.6)
				_scrape()
		"slam":
			_sink(delta, 30.0)
			if t < 0.62:
				face(p.global_position, delta * 1.8)
				_drive(to, 4.0, 15.0, delta)
			else:
				_brake(delta, 60.0)
			if _passed(before, 0.56):
				FX.star(_tip.global_position, 1.8, FX.WHITE, FX.GOLD, 0.2)
			if _passed(before, 0.77):
				_ground_pound(global_position + fwd * 4.0, 11.0)
			if t > 0.7 and t < 0.84:
				_strike(p, 6.2, 70.0, 6.0, false, 2)
			if _passed(before, 1.4) or _passed(before, 1.85):
				# Tugging at the stuck blades.
				FX.sparks(_tip.global_position, Vector3.UP, FX.GOLD, 10, 12.0, 50.0)
				Sfx.play_at("shink", global_position, -2.0, 0.8)
		"spin":
			_sink(delta, 24.0)
			if t < 0.6:
				face(p.global_position, delta)
				_brake(delta)
			elif t < 2.8:
				_spin += delta * 17.0
				var want := to.normalized() * (12.5 if t > 0.8 else 0.0)
				velocity.x = move_toward(velocity.x, want.x, 26.0 * delta)
				velocity.z = move_toward(velocity.z, want.z, 26.0 * delta)
				_strike(p, 5.0, 360.0, 2.8, true)
				_scrape()
				if fmod(_spin, PI) < delta * 17.0:
					Sfx.play_at("whoosh_blaze", global_position, 2.0, 0.75)
					FX.dust(global_position, 6, 8.0)
				if _keep_in():
					t = 2.8
			if t >= 2.8:
				_spin = 0.0
				_poise_left = poise
				_play("daze")
				return
		"peck":
			_sink(delta, 24.0)
			if t < 0.3 or (t > 0.4 and t < 0.55) or (t > 0.64 and t < 0.8):
				face(p.global_position, delta * 2.0)
			_drive(to, 3.2, 9.0, delta)
			for s in [0.35, 0.59, 0.83]:
				if _passed(before, s):
					_hurt_done = false
					Sfx.play_at("pierce", global_position, 0.0, 0.8)
					FX.dust(global_position + fwd * 3.0, 6, 5.0)
					FX.sparks(global_position + fwd * 3.2 + Vector3.UP * 0.2, Vector3.UP, FX.BONE, 6, 9.0)
				if t > s and t < s + 0.08:
					_strike(p, 4.6, 60.0, 3.0)
		"stomp":
			if t < 1.0:
				if t < 0.9:
					_aim_at = p.global_position
				var above := _aim_at + Vector3.UP * 9.0
				velocity = (above - global_position) * (5.0 if t > 0.18 else 0.0)
				velocity = velocity.limit_length(34.0)
				face(p.global_position, delta)
				if _passed(before, 0.2):
					Sfx.play_at("wing_flap", global_position, 5.0, 0.8)
					FX.dust(global_position, 14, 9.0)
				if _passed(before, 0.86):
					Sfx.play_at("tell", global_position, 2.0, 0.8)
					FX.ring(_ground(_aim_at), 3.6, FX.RED, FX.WINE, 0.35)
			elif t < 1.24:
				var floor_y := _ground(_aim_at).y
				velocity = Vector3((_aim_at.x - global_position.x) * 8.0, -52.0, (_aim_at.z - global_position.z) * 8.0)
				_strike(p, 2.4, 360.0, 4.0, false, 2)
				if global_position.y + velocity.y * delta <= floor_y:
					global_position.y = floor_y
					velocity = Vector3.ZERO
					t = 1.24
					_ground_pound(global_position, 9.0)
				else:
					t = minf(t, 1.2)
			else:
				_brake(delta, 80.0)
		"sharpen":
			_brake(delta)
			_sink(delta, 18.0)
			face(p.global_position, delta)
			if _passed(before, 0.35) or _passed(before, 0.7):
				Sfx.play_at("shink", global_position, 1.0, randf_range(0.8, 1.0))
				FX.sparks(_joint.head.global_position - _joint.head.global_basis.z * 1.2, Vector3.UP, FX.GOLD, 10, 10.0, 60.0)
		"feathers":
			_hold_height(p, 2.2, delta)
			_drive(-to if to.length() < 9.0 else to, 11.0, 6.0, delta)
			face(p.global_position, delta * 1.5)
			if _passed(before, 0.40):
				_volley(p, 5, 0.42)
			if _passed(before, 0.92):
				_volley(p, 7 if raging else 4, 0.6)
		"gust":
			_brake(delta)
			_sink(delta, 18.0)
			face(p.global_position, delta * 0.7)
			if _passed(before, 0.45):
				Sfx.play("gust", 2.0)
			if t > 0.45 and t < 1.95:
				_wind.emitting = true
				_flap += delta * 16.0
				if to.length() < 24.0 and fwd.dot(to.normalized()) > 0.5:
					_push_player(p, 11.0 * (1.0 if p.is_on_floor() else 1.35))
				if fmod(t, 0.36) < delta * _rate:
					Sfx.play_at("wing_flap", global_position, 0.0, 1.1)
		"rise":
			var back := -to.normalized() * 6.0
			var top := p.global_position.y + 6.5
			velocity = velocity.lerp(Vector3(back.x, (top - global_position.y) * 4.0, back.z), 1.0 - exp(-7.0 * delta))
			face(p.global_position, delta * 1.6)
			if _passed(before, 0.6):
				Sfx.play_at("tell", global_position, 2.0, 0.9)
				FX.star(_joint.head.global_position, 1.6, FX.WHITE, FX.RED, 0.2)
			if t >= SnufferPoses.CLIPS.rise.t:
				_begin_swoop(p)
				return
		"swoop":
			_swoop(p, delta)
			return
		"daze":
			_brake(delta, 40.0)
			_sink(delta, 40.0)
			if fmod(t, 0.4) < delta and t < 2.3:
				FX.star(_joint.head.global_position + Vector3(cos(t * 6.0), 1.3, sin(t * 6.0)) * 1.0, 0.4, FX.GOLD, FX.EMBER, 0.35)
	if move != "fly" and t >= SnufferPoses.CLIPS[move].t:
		_done()

func _after_move(_before: Vector3, delta: float) -> void:
	if mode != Mode.SHOW:
		_keep_in()
	_speed_now = Vector2(velocity.x, velocity.z).length()
	_animate(delta)

## Did the clip just reach this moment?
func _passed(before: float, moment: float) -> bool:
	return before < moment and t >= moment

func _brake(delta: float, power := 30.0) -> void:
	velocity.x = move_toward(velocity.x, 0.0, power * delta)
	velocity.z = move_toward(velocity.z, 0.0, power * delta)

## Go down to the floor.
func _sink(delta: float, speed: float) -> void:
	var y := _ground(global_position).y
	if global_position.y > y + 0.02:
		velocity.y = move_toward(velocity.y, -speed, speed * 6.0 * delta)
		if global_position.y + velocity.y * delta <= y:
			if velocity.y < -8.0:
				FX.dust(Vector3(global_position.x, y, global_position.z), 12, 7.0)
				Sfx.play_at("land", global_position, 2.0, 0.6)
			velocity.y = 0.0
			global_position.y = y
	else:
		velocity.y = 0.0
		global_position.y = y

## Move until it is `gap` meters away.
func _drive(to: Vector3, gap: float, speed: float, delta: float) -> void:
	var want := to.normalized() * clampf((to.length() - gap) * 5.0, -3.0, speed)
	velocity.x = move_toward(velocity.x, want.x, 70.0 * delta)
	velocity.z = move_toward(velocity.z, want.z, 70.0 * delta)

func _hold_height(p: Player, above: float, delta: float) -> void:
	var y := maxf(p.global_position.y, arena.y) + above
	velocity.y = lerpf(velocity.y, clampf((y - global_position.y) * 3.0, -12.0, 12.0), 1.0 - exp(-6.0 * delta))

## Between attacks: flies rings around you, leaning into the turns.
func _circle(p: Player, delta: float) -> void:
	_orbit += delta * _orbit_way * (1.25 if raging else 0.95)
	var ring := 8.5 + sin(_clock * 0.9) * 2.0
	var goal := p.global_position + Vector3(cos(_orbit), 0, sin(_orbit)) * ring
	var to := goal - global_position
	to.y = 0.0
	var want := to.limit_length(1.0) * (13.0 if raging else 10.5)
	velocity.x = move_toward(velocity.x, want.x, 26.0 * delta)
	velocity.z = move_toward(velocity.z, want.z, 26.0 * delta)
	_hold_height(p, 0.9 + sin(_clock * 1.7) * 0.5, delta)
	face(p.global_position, delta)

func _begin_swoop(p: Player) -> void:
	_swoops -= 1
	_play("swoop", 20.0)
	var chest := p.global_position + Vector3.UP * 0.4
	_aim_at = chest
	_aim_dir = (chest - global_position).normalized()
	_roll = TAU if randf() < 0.6 or raging else 0.0
	Sfx.play_at("wing_flap", global_position, 5.0, 0.7)
	Sfx.play_at("whoosh_blaze", global_position, 3.0, 0.7)

## Dives at where you were, levels out over the floor and pulls up.
func _swoop(p: Player, delta: float) -> void:
	var speed := 34.0 if raging else 29.0
	var flat := Vector3(_aim_dir.x, 0, _aim_dir.z).normalized()
	if flat.length() < 0.1:
		flat = -visual.global_basis.z
	var low := _ground(global_position).y + 0.1
	var level := maxf(low, _aim_at.y - 1.2)
	var dive := _aim_dir
	if t > 0.95:
		dive = (flat + Vector3.UP * 0.9).normalized()
	elif global_position.y <= level + 0.3:
		dive = flat
	velocity = velocity.lerp(dive * speed, 1.0 - exp(-9.0 * delta))
	if global_position.y + velocity.y * delta < level:
		velocity.y = maxf(0.0, (level - global_position.y) * 8.0)
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-flat.x, -flat.z), 1.0 - exp(-14.0 * delta))
	_strike(p, 3.4, 360.0, 3.2, false, 2)
	if global_position.y < low + 1.4:
		_scrape()
		if fmod(t, 0.06) < delta:
			FX.dust(Vector3(global_position.x, low, global_position.z), 4, 7.0)
	if t < 1.0 and _keep_in():
		# Straight into the wax, or the wall.
		FX.star(aim_point(), 3.5, FX.WHITE, FX.GOLD, 0.25)
		FX.ring(aim_point(), 4.0, FX.WHITE, FX.DUSK, 0.35, true)
		Sfx.play_at("clang", global_position, 3.0, 0.8)
		velocity = -flat * 7.0
		_knock_down()
		return
	if t > 1.35:
		if _swoops > 0:
			_play("rise")
			t = 0.25
		else:
			_done()

## Pushes it back inside the arena. True if it ran into something.
func _keep_in() -> bool:
	var bumped := false
	var at := global_position - arena
	for i in [0, 2]:
		if absf(at[i]) > WALL:
			at[i] = clampf(at[i], -WALL, WALL)
			bumped = true
	var flat := Vector2(at.x, at.z)
	if at.y < PILLAR_TOP - 1.0 and flat.length() < PILLAR:
		flat = (flat if flat.length() > 0.1 else Vector2.RIGHT).normalized() * PILLAR
		at.x = flat.x
		at.z = flat.y
		bumped = true
	at.y = clampf(at.y, 0.0, 34.0)
	global_position = arena + at
	return bumped

func _ground(at: Vector3) -> Vector3:
	var flat := Vector2(at.x - arena.x, at.z - arena.z)
	return Vector3(at.x, arena.y + (PILLAR_TOP if flat.length() < 4.2 and at.y > arena.y + 20.0 else 0.0), at.z)

# --- Hurting -----------------------------------------------------------------

## One chance per swing to hit you, inside a slice in front of it.
func _strike(p: Player, reach: float, arc: float, tall: float, again := false, damage := 1) -> void:
	if _hurt_done and not again:
		return
	var to := p.global_position - global_position
	if to.y > tall or to.y < -2.5:
		return
	to.y = 0.0
	if to.length() > reach:
		if to.length() < reach + 4.0:
			p.near_miss()
		return
	if arc < 360.0 and to.length() > 1.5 and rad_to_deg((-visual.global_basis.z).angle_to(to.normalized())) > arc * 0.5:
		return
	if p.take_hit(global_position, damage):
		_hurt_done = true
		Sfx.play_at("needle_hit", p.global_position, 3.0, 0.6)

func _push_player(p: Player, speed: float) -> void:
	var away := _to_player().normalized()
	p.move_and_collide(away * speed * get_physics_process_delta_time())

func _swipe(back: bool) -> void:
	Sfx.play_at("whoosh_blaze", global_position, 5.0, 0.8 if back else 0.7)
	var pivot := Node3D.new()
	visual.add_child(pivot)
	pivot.position.y = 1.3
	FX.slash_arc(pivot, 5.4, 230.0, 0, 0.16 if back else -0.12, back, 0.7)
	FX.shake(0.2)
	get_tree().create_timer(0.6).timeout.connect(pivot.queue_free)

## v is (roll, back, up). Rolling only turns the feathers around the arm, so
## back and up always mean the same thing. `base` is the roll of the part it hangs on.
func _bend_wing(part: Node3D, v: Vector3, side: float, base: float) -> void:
	var b := Basis(Vector3.UP, -v.y * side) * Basis(Vector3.BACK, v.z * side)
	part.basis = Basis(Vector3.RIGHT, -base) * b * Basis(Vector3.RIGHT, base + v.x)

## Blade tips dragging along the floor.
func _scrape() -> void:
	_spark -= get_physics_process_delta_time()
	if _spark > 0.0:
		return
	_spark = 0.025
	var at := _tip.global_position
	at.y = _ground(global_position).y + 0.1
	FX.sparks(at, Vector3.UP - velocity.normalized() * 0.6, FX.GOLD, 5, 13.0, 40.0)

## Hits the floor and sends out a ring you have to jump over.
func _ground_pound(at: Vector3, reach: float) -> void:
	Sfx.play("slam", 3.0, 0.75)
	Sfx.play_at("clang", at, 3.0)
	FX.slam(at, reach * 0.42, true)
	FX.ring(at, reach, FX.WHITE, FX.DUSK, 0.62)
	FX.shake(0.75)
	_shock = 0.0
	_shock_at = at
	_shock_hit = false

func _update_shock(delta: float) -> void:
	if _shock < 0.0:
		return
	_shock += delta * 17.0
	if _shock > 10.0:
		_shock = -1.0
		return
	var p := player()
	if p == null or _shock_hit:
		return
	var to := p.global_position - _shock_at
	if absf(to.y) < 0.7 and absf(Vector2(to.x, to.z).length() - _shock) < 0.7:
		_shock_hit = p.take_hit(_shock_at)
	elif to.y >= 0.7 and to.y < 5.0 and absf(Vector2(to.x, to.z).length() - _shock) < 0.7:
		p.near_miss(true)

func _volley(p: Player, count: int, spread: float) -> void:
	Sfx.play_at("whoosh", global_position, 5.0, 0.7)
	Sfx.play_at("shink", global_position, -4.0, 1.4)
	var from := _tip_l.global_position.lerp(aim_point(), 0.5)
	var dir := (p.global_position + Vector3.UP * 0.9 - from).normalized()
	for i in count:
		var side := lerpf(-spread, spread, i / maxf(count - 1, 1))
		FeatherDart.throw(self, from + Vector3(0, randf_range(-0.3, 0.3), 0), dir.rotated(Vector3.UP, side), 21.0 if raging else 17.0)

# --- Posing ------------------------------------------------------------------

func _animate(delta: float) -> void:
	var before := _flap
	var hard := clampf(velocity.y * 0.35, -1.5, 5.0) + _speed_now * 0.12
	_flap += delta * (7.6 + hard)
	var c: Dictionary = SnufferPoses.CLIPS[move]
	if c.has("fly") and floorf((before - 1.6) / TAU) != floorf((_flap - 1.6) / TAU) and mode == Mode.FIGHT:
		Sfx.play_at("wing_flap", global_position, -3.0, randf_range(0.9, 1.1))
	var want := SnufferPoses.sample(move, t, _flap)
	if move == "gust" and t > 0.5 and t < 1.95:
		# Both wings rowing forward together.
		var row := sin(_flap)
		want.wr = Vector3(0.9, -0.1 - row * 0.85, 0.25)
		want.wl = want.wr
		want.wr2 = Vector3(0, -sin(_flap - 0.8) * 0.6, 0.1)
		want.wl2 = want.wr2
	if move == "fly":
		# Lean into the direction of flight; keep looking at you.
		var local := visual.global_basis.inverse() * velocity
		_bank = lerpf(_bank, clampf(-local.x * 0.055, -0.6, 0.6), 1.0 - exp(-5.0 * delta))
		want.body += Vector3(clampf(local.z * 0.04, -0.4, 0.4), 0, _bank)
		want.head += Vector3(clampf(-local.z * 0.04, -0.4, 0.4), 0, -_bank * 0.8)
		want.tail += Vector3(0, _bank * 0.7, 0)
	else:
		_bank = lerpf(_bank, 0.0, 1.0 - exp(-8.0 * delta))
	if move == "swoop" and _roll > 0.0:
		_roll = maxf(_roll - delta * 13.0, 0.0)
		want.turn = Vector3(0, 0, _roll)
	if mode == Mode.SHOW:
		want.turn = Vector3(0, 0, show_roll + show_spin)
	if move not in ["daze", "die", "fly"]:
		want.tail += Vector3(sin(_clock * 3.0) * 0.06, sin(_clock * 2.1) * 0.1, 0)
	if move in ["stand", "sharpen"] or (mode == Mode.SHOW and move != "fly"):
		# Birds never move their heads smoothly.
		want.head += Vector3(0, [0.0, 0.35, -0.25, 0.1][int(_clock * 1.3) % 4], [0.0, 0.2, -0.15, 0.0][int(_clock * 1.3) % 4])
		want.body += Vector3(sin(_clock * 2.2) * 0.03, 0, 0)
	if _flinch > 0.0:
		want.body += Vector3(0.45, 0.25, 0.12) * _flinch
		want.head += Vector3(-0.4, -0.3, 0.3) * _flinch
		want.jaw += Vector3(-0.5, 0, 0) * _flinch
	var fast := 34.0 if move in ["slash", "backhand", "slam", "peck", "stomp", "feathers", "gust"] else _blend
	if c.has("fly") and move != "feathers":
		fast = 22.0
	var k := 1.0 - exp(-fast * delta)
	for j in _pose:
		if j == "turn":
			_pose[j] = want[j]
		else:
			_pose[j] = (_pose[j] as Vector3).lerp(want[j], k)
		if not _joint.has(j):
			continue
		var v: Vector3 = _pose[j]
		if j.begins_with("w"):
			_bend_wing(_joint[j], v, 1.0 if j[1] == "r" else -1.0, 0.0 if j.length() == 2 else (_pose[j.left(2)] as Vector3).x)
		else:
			(_joint[j] as Node3D).rotation = v
	# Roll around the middle of the body, not the feet.
	var turn: Vector3 = _pose.turn
	var b := Basis(Vector3.UP, _spin) * Basis(Vector3.BACK, turn.z)
	var mid := Vector3(0, 2.6 * SIZE, 0)
	model.transform = Transform3D(b.scaled(Vector3.ONE * SIZE), (_pose.at as Vector3) * SIZE + mid - b * mid)
	var cutting := move == "swoop" or (move == "slash" and t > 0.45 and t < 0.75) or (move == "backhand" and t > 0.24 and t < 0.5) \
		or (move == "slam" and t > 0.66 and t < 0.82) or (move == "spin" and t > 0.6)
	_trail.strength = move_toward(_trail.strength, 1.0 if cutting else 0.0, delta * 9.0)
	_trail_l.strength = move_toward(_trail_l.strength, 0.8 if move in ["swoop", "spin"] and cutting else 0.0, delta * 9.0)
