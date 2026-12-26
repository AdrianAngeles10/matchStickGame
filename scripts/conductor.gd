class_name Conductor
extends EnemyBase
## The boss of the night train: a giant deer who punches tickets, and you haven't
## got one. Two forms. In the first he stands up and minds his manners. At half
## health his coat burns off and he comes at you on all fours.
##
## Poses and lengths: scripts/conductor_moves.gd. His body: scripts/conductor_model.gd.
## How he comes in, changes and starts over: scripts/conductor_scene.gd.

## Out of health. The scene (scripts/conductor_scene.gd) does the rest.
signal beaten
## Half his health is gone. The scene takes over and calls fight() again.
signal burning_up

enum Mode { SHOW, FIGHT, DEAD }

## What he's made of, for bumping into: circles, as [along, half as wide, how tall].
const BULK_UP := [[0.0, 1.9, 9.0]]
const BULK_DOWN := [[-3.2, 1.5, 6.0], [-1.6, 1.9, 5.6], [0.4, 1.8, 5.2], [2.2, 1.5, 4.6]]
## Moves he picks from in each form.
const FIRST := ["slam", "swipe", "snap", "tickets", "stomp", "whistle"]
const SECOND := ["charge", "pounce", "antlers", "embers", "breath", "pound", "kick"]

## Damage it takes before he goes down on one knee.
@export var poise := 85
## Middle of his wagon, and how far he goes from there.
var arena := Vector3.ZERO
var room := Vector2(9.4, 25.5)
var mode := Mode.SHOW
var burning := false
## A cutscene's pose, used while he's in SHOW.
var show := {}
var show_speed := 9.0
## In a scene, after he's burned: up on two legs, not on all fours.
var show_stand := false
## Meters per second he walks at in a cutscene.
var show_pace := 0.0
## Set by a scene that wants to do something of its own when a hoof lands.
var on_step := Callable()

var move := "still"
var t := 0.0
var _rate := 1.0
var _plan: Array[String] = []
var _last: Array[String] = []
var _wait := 1.2
var _poise_left := 0
var _speed := 0.0
var _way := Vector3.FORWARD
var _hurt_done := false
var _flash_left := 0.0
var _dropped := 0.0
var _runs := 0
## Close moves in a row, and whether this one starts with a step back.
var _close := 0
var _backs_off := false
var _long := 0.0
var _leap_from := Vector3.ZERO
var _leap_to := Vector3.ZERO
var _side := 1.0
var _edge: Node3D
var _fires: Array[CPUParticles3D] = []
var _low_edge: Node3D

@onready var model: ConductorModel = $Visual/Model

func _ready() -> void:
	super()
	collision_mask = 0
	add_to_group("heavy")
	_poise_left = poise
	model.stepped.connect(_footfall)
	_edge = Node3D.new()
	_edge.position = Vector3(0, 1.5, -0.6)
	visual.add_child(_edge)
	_low_edge = Node3D.new()
	_low_edge.position = Vector3(0, 1.9, -1.6)
	visual.add_child(_low_edge)
	for q: Array in [[FX.RED, 54, 0.85, 17.0], [FX.EMBER, 60, 0.65, 13.0], [FX.GOLD, 40, 0.45, 8.0]]:
		var f := FX.sprite_particles(FX.Shape.FLAME, q[0], q[1], q[2], 0.60, 1.3)
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		f.emission_box_extents = Vector3(0.7, 0.4, 0.3)
		f.direction = Vector3.FORWARD
		f.spread = q[3]
		f.gravity = Vector3(0, 3.0, 0)
		f.initial_velocity_min = 18.0
		f.initial_velocity_max = 26.0
		f.emitting = false
		visual.add_child(f)
		_fires.append(f)

## His skin isn't the usual one, so the usual look gets something else to hold.
func _make_look() -> ToonLook:
	var nobody := Node3D.new()
	add_child(nobody)
	return ToonLook.new(nobody, 10.0)

# --- Where things are --------------------------------------------------------

## A spot given in his own space: -Z is ahead of him.
func spot(v: Vector3) -> Vector3:
	return visual.to_global(v)

func forward() -> Vector3:
	return -visual.global_basis.z

## Between the jaws of the ticket punch.
func jaws() -> Vector3:
	return model.joint("Punch").to_global(Vector3(0, 0, -2.0))

func claws() -> Vector3:
	return model.joint("ClawsL").to_global(Vector3(0, -0.9, 0))

func mouth() -> Vector3:
	return model.joint("Head").to_global(Vector3(0, -0.45, -2.1))

func antler_tips() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for n: String in ["FireR0", "FireR1", "FireR2", "FireR3", "FireL0", "FireL1", "FireL2", "FireL3"]:
		out.append(model.joint(n).global_position)
	return out

func spot_near(from: Vector3) -> Vector3:
	if not burning:
		return global_position
	var at := Geometry3D.get_closest_point_to_segment(from, spot(Vector3(0, 0, -2.6)), spot(Vector3(0, 0, 1.9)))
	return Vector3(at.x, global_position.y, at.z)

func aim_point() -> Vector3:
	return spot(Vector3(0, 3.6, -1.6)) if burning else spot(Vector3(0, 4.1, -0.4))

func look_point() -> Vector3:
	return spot(Vector3(0, 2.2, -1.0)) if burning else spot(Vector3(0, 2.3, -0.4))

func is_airborne() -> bool:
	return false

func is_heavy() -> bool:
	return true

func is_solid() -> bool:
	return true

# --- Getting hurt ------------------------------------------------------------

func fight() -> void:
	mode = Mode.FIGHT
	_wait = 0.9
	play("walk")

## Straight into the second form, standing there ready.
func burn_now() -> void:
	burning = true
	model.set_line(ConductorModel.TALL + 1.0)
	model.set_fire(1.0)
	model.on_fours = true
	model.face = 3

func take_hit(damage: int, _knock: Vector3, _launch: float, set_fire: bool) -> void:
	if mode != Mode.FIGHT:
		return
	if helpless():
		# Nothing in the way of it now.
		damage += 1
	_flash_left = 0.055
	model.flinch = minf(model.flinch + 0.45, 1.0)
	var p := player()
	var at := spot_near(p.global_position).move_toward(p.global_position, 1.5) + Vector3.UP * randf_range(0.7, 1.8)
	FX.burst(at, FX.EMBER if burning or set_fire else FX.BONE, 4 + damage * 2, 7.0, 0.15, FX.Shape.DROP if burning else FX.Shape.PUFF, -16.0)
	if randf() < 0.25:
		_scrap(at)
	Sfx.play_at("needle_hit", at, -6.0, randf_range(0.7, 0.85))
	_wear(damage)

## On one knee, or with his antlers stuck in a wall.
func helpless() -> bool:
	return move == "daze" or (move == "charge" and t > 2.25)

func juggle(damage: int, push: Vector3, _lift: float, set_fire: bool) -> void:
	take_hit(damage, push, 0.0, set_fire)

## He's flammable, but he likes it.
func ignite(_seconds: float) -> void:
	pass

## Something he threw, coming back.
func sting(damage: int) -> void:
	if mode != Mode.FIGHT:
		return
	_flash_left = 0.12
	model.flinch = 1.0
	Sfx.play_at("slag_roar", global_position, -8.0, 1.7)
	for i in 3:
		_scrap(aim_point())
	_wear(damage + 2)

func _wear(damage: int) -> void:
	_poise_left -= damage
	_damage(damage)
	if dead or mode != Mode.FIGHT:
		return
	if not burning and hp <= max_hp / 2:
		hp = max_hp / 2
		mode = Mode.SHOW
		burning_up.emit()
	elif _poise_left <= 0 and move not in ["daze", "roar", "pounce"]:
		_kneel()

func _damage(amount: int) -> void:
	if mode == Mode.DEAD:
		return
	hp = maxi(hp - amount, 0)
	bar_time = 0.0      # he has a bar of his own
	if hp <= 0:
		_fall()

func _squash() -> void:
	pass

func death_color() -> Color:
	return FX.EMBER

func _kneel() -> void:
	_poise_left = poise
	player().heal(1)
	_plan.clear()
	play("daze")
	Sfx.play_at("slag_roar", global_position, -2.0, 1.3)
	Sfx.play_at("slam", global_position, 0.0, 0.8)
	FX.shake(0.4)
	FX.dust(global_position, 12, 7.0)

## A scrap of coat, or of something hotter.
func _scrap(at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(randf_range(0.2, 0.5), 0.05, randf_range(0.2, 0.4))
	mi.mesh = b
	mi.material_override = Deaths._solid([Color("a3243a"), Color("e8552e"), Color("4d1238")].pick_random() if burning else [Color("474a86"), Color("2b2a55"), Color("bd7446")].pick_random())
	var g := Deaths._gib(at, mi, Vector3(randf_range(-5, 5), randf_range(5, 10), randf_range(-5, 5)))
	g.bounces = 1

func _fall() -> void:
	mode = Mode.DEAD
	for f in _fires:
		f.emitting = false
	model.galloping = false
	model.face = 2
	Sfx.play("slag_roar", 4.0, 0.9)
	FX.shake(0.7)
	FX.star(aim_point(), 4.0, FX.WHITE, FX.GOLD, 0.3)
	get_tree().call_group("boss_mess", "queue_free")
	get_tree().call_group("slag", "queue_free")
	beaten.emit()

## Turns all of him around a point inside him: for being thrown about.
func tumble(turn: Basis, around := Vector3(0, 4.0, 0)) -> void:
	model.transform = Transform3D(turn, around - turn * around)

## He's gone. Nothing of him is in the way any more.
func leave() -> void:
	dead = true
	visible = false
	$Shape.set_deferred("disabled", true)

## The one glove, as something of its own. He goes on without it.
func slip_glove() -> Node3D:
	var src := model.joint("HandR") as MeshInstance3D
	var glove := MeshInstance3D.new()
	glove.mesh = src.mesh
	for i in src.mesh.get_surface_count():
		var m := src.get_surface_override_material(i).duplicate() as ShaderMaterial
		m.next_pass = m.next_pass.duplicate()
		m.set_shader_parameter("floor_y", -100.0)
		(m.next_pass as ShaderMaterial).set_shader_parameter("burn_line", -200.0)
		m.set_shader_parameter("burn_line", -200.0)
		glove.set_surface_override_material(i, m)
	get_parent().add_child(glove)
	glove.global_transform = src.global_transform
	src.visible = false
	return glove

# --- Thinking ----------------------------------------------------------------

func play(clip: String) -> void:
	move = clip
	t = 0.0
	_hurt_done = false
	_rate = 1.0
	if clip != "breath":
		for f in _fires:
			f.emitting = false
	if clip != "charge":
		model.galloping = false
	model.face = 2 if clip == "daze" else (3 if burning or clip not in ["walk", "still"] else 0)

func _to_player() -> Vector3:
	var to := player().global_position - global_position
	return Vector3(to.x, 0, to.z)

func _choose() -> void:
	if not _plan.is_empty():
		_start(_plan.pop_front())
		return
	var to := _to_player()
	var d := to.length()
	var ahead := forward().dot(to.normalized())
	var bag: Array[String] = []
	if not burning:
		if d < 4.2:
			bag = ["stomp", "stomp", "swipe", "slam"]
		elif d < 8.5:
			bag = ["slam", "slam", "swipe", "swipe", "snap", "snap", "tickets"]
		elif d < 14.0:
			bag = ["snap", "tickets", "tickets", "whistle", "slam"]
		else:
			bag = ["tickets", "tickets", "whistle", "snap"]
	elif ahead < -0.3 and d < 8.0:
		bag = ["kick", "kick", "pounce"]
	elif d < 7.5:
		bag = ["antlers", "antlers", "pound", "breath", "pounce", "embers"]
	elif d < 14.0:
		bag = ["breath", "embers", "charge", "pounce", "pounce", "antlers"]
	else:
		bag = ["charge", "charge", "pounce", "embers"]
	# Been in his face for a while: he steps back and tries something else.
	if _close >= 2 and burning:
		bag = ["charge", "embers", "breath", "pounce"]
	elif _close >= 2:
		bag = ["snap", "tickets", "whistle"]
	var fresh := bag.filter(func(m: String) -> bool: return m not in _last)
	_start((fresh if not fresh.is_empty() else bag).pick_random())

func _start(m: String) -> void:
	_last.append(m)
	if _last.size() > 2:
		_last.pop_front()
	_side = 1.0 if randf() < 0.5 else -1.0
	if m == "charge" and _runs == 0:
		_runs = 2
	# Sometimes one thing leads straight to another.
	if m == "slam" and randf() < 0.4:
		_plan = ["swipe"]
	elif m == "pounce" and randf() < 0.45:
		_plan = ["antlers"]
	_close = _close + 1 if m in ["stomp", "swipe", "slam", "antlers", "pound", "kick"] else 0
	_backs_off = _close == 0 and m != "pounce" and _to_player().length() < 7.0
	Sfx.play_at("tell", global_position, 3.0, 0.6)
	play(m)
	if m == "pounce":
		_leap_from = global_position

func _done() -> void:
	var was := move
	play("walk")
	_wait = randf_range(0.45, 0.95) if burning else randf_range(0.8, 1.45)
	if was == "daze":
		_wait = 0.35
		_plan = ["antlers" if burning else "stomp"]
	elif not _plan.is_empty():
		_wait = 0.15

# --- Moving ------------------------------------------------------------------

func _behave(delta: float) -> void:
	model.flinch = move_toward(model.flinch, 0.0, 4.0 * delta)
	_flash_left -= delta
	model.flash(clampf(_flash_left * 9.0, 0.0, 0.6))
	model.on_fours = burning and not show_stand
	if mode != Mode.FIGHT:
		velocity = Vector3.ZERO
		_speed = 0.0
		t += delta
		model.go(show, delta, show_speed, _base())
		return
	velocity = Vector3.ZERO
	var before := t
	var p := player()
	if p == null:
		return
	if p.dead and move == "walk":
		_plan.clear()
		_wait = 1.0
	t += delta * _rate
	if move == "charge" and before >= 0.92 and before < 2.10:
		# Once he's going, only a wall stops him.
		t = minf(t, 2.05)
	var to := _to_player()
	var fwd := forward()
	var goal := 0.0
	var quick := 40.0
	match move:
		"walk":
			_turn(to, 2.6 if burning else 1.9, delta)
			goal = _stroll(to, fwd)
			quick = 14.0
			_wait -= delta
			if _wait <= 0.0:
				_choose()
		"slam":
			if t < 0.62:
				_turn(to, 2.6, delta)
				goal = 5.0 if to.length() > 7.0 else (-3.0 if to.length() < 4.0 else 0.0)
			if _passed(before, 0.68):
				Sfx.play_at("whoosh", global_position, 5.0, 0.55)
			if _passed(before, 0.82):
				var at := spot(Vector3(0.5, 0.0, -5.7))
				Sfx.play("slam", 4.0, 0.7)
				Sfx.play_at("clang", at, 0.0, 0.5)
				FX.slam(at, 4.0, false)
				FX.shake(0.7)
				ShockWave.send(get_parent(), at, 11.5, 21.0)
			if t > 0.78 and t < 0.96:
				_strike(p, spot(Vector3(0.5, 0, -5.4)), 2.7, 2, 3.0)
		"swipe":
			if t < 0.46:
				_turn(to, 3.0, delta)
				goal = 7.0 if to.length() > 5.5 else 0.0
			elif t > 0.70 and t < 1.02:
				_turn(to, 2.6, delta)
				goal = 5.0 if to.length() > 5.0 else 0.0
			for q: Array in [[0.52, false], [1.06, true]]:
				if _passed(before, q[0]):
					_hurt_done = false
					FX.slash_arc(_edge, 6.6, 165.0, 1, 0.10 if q[1] else -0.10, not q[1], 0.42)
					Sfx.play_at("whoosh", global_position, 4.0, 0.8)
				if t > q[0] and t < q[0] + 0.16:
					_sweep(p, 6.6, 82.0, 1, 2.8)
		"snap":
			if t < 0.56:
				_turn(to, 3.0, delta)
				if _passed(before, 0.12):
					Sfx.play_at("gun_cock", global_position, 6.0, 0.6)
			elif t < 1.44:
				_turn(to, 1.6, delta)
			for i in 3:
				var at: float = 0.60 + i * 0.42
				if t > at and t < at + 0.14 and to.length() > 3.4:
					goal = 19.0
					quick = 260.0
				if _passed(before, at):
					_hurt_done = false
				if _passed(before, at + 0.10):
					Sfx.play_at("grate_clang", jaws(), 3.0, 1.25 + i * 0.1)
					FX.star(spot(Vector3(0.2, 2.0, -7.0)), 1.6, FX.WHITE, FX.GOLD, 0.14)
					FX.sparks(spot(Vector3(0.2, 2.0, -7.0)), fwd, FX.GOLD, 12, 12.0, 60.0)
					FX.shake(0.25)
				if t > at + 0.06 and t < at + 0.18:
					_strike(p, spot(Vector3(0.25, 0, -6.4)), 1.9, 1, 3.2)
					_strike(p, spot(Vector3(0.25, 0, -4.6)), 1.5, 1, 3.2)
		"tickets":
			if t < 1.1:
				_turn(to, 2.6, delta)
			for q: Array in [[0.64, 5, 0.0], [1.14, 4, 0.0]]:
				if _passed(before, q[0]):
					Sfx.play_at("page", global_position, 8.0, 1.0)
					Sfx.play_at("whoosh", global_position, 0.0, 1.4)
					var from := spot(Vector3(0, 2.0, -3.4))
					var way := (p.global_position + Vector3.UP * 0.9 - from).normalized()
					for i: int in q[1]:
						TicketCard.throw(self, from, way.rotated(Vector3.UP, deg_to_rad((i - (q[1] - 1) * 0.5) * 15.0)), 19.0)
		"stomp":
			if t < 0.40:
				_turn(to, 1.6, delta)
			if _passed(before, 0.58):
				var at := spot(Vector3(0.6, 0, -1.4))
				Sfx.play("slam", 3.0, 0.9)
				FX.slam(at, 3.2, false)
				FX.shake(0.5)
				ShockWave.send(get_parent(), at, 7.0, 18.0)
			if t > 0.55 and t < 0.70:
				_strike(p, spot(Vector3(0.4, 0, -1.2)), 3.0, 1, 2.2)
		"whistle":
			_turn(to, 1.4, delta)
			if _passed(before, 0.60):
				Sfx.play("train_whistle", 2.0, 1.5)
				FX.ring(mouth(), 5.0, FX.WHITE, FX.DUSK, 0.5, true)
				FX.shake(0.3)
			for i in 9:
				if _passed(before, 0.95 + i * 0.13):
					var ahead := p.global_position + Vector3(p.velocity.x, 0, p.velocity.z).limit_length(12.0) * 0.75
					if i % 3 != 0:
						ahead += Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))
					ahead = arena + Vector3(clampf(ahead.x - arena.x, -13.0, 13.0), 0, clampf(ahead.z - arena.z, -29.0, 29.0))
					CoalDrop.fall(get_parent(), ahead, 1.05)
		"charge":
			if t < 0.90:
				_turn(to, 3.4, delta)
				_way = fwd
				if _passed(before, 0.08):
					Sfx.play("train_whistle", 0.0, 0.8)
				if fmod(t, 0.15) < delta:
					FX.sparks(spot(Vector3(randf_range(-1.6, 1.6), 0.1, -2.6)), -fwd + Vector3.UP * 0.5, FX.GOLD, 6, 10.0)
					FX.dust(spot(Vector3(randf_range(-1.4, 1.4), 0.1, 2.0)), 2, 5.0)
			elif t < 2.20:
				if _passed(before, 0.92):
					Sfx.play_at("whoosh_blaze", global_position, 6.0, 0.55)
					Sfx.play_at("slag_roar", global_position, 0.0, 1.3)
				model.galloping = true
				goal = 31.0
				quick = 110.0
				_strike(p, spot(Vector3(0, 0, -3.6)), 2.7, 2, 4.5)
				_strike(p, spot(Vector3(0, 0, -0.5)), 2.3, 2, 4.5)
				_dropped += _speed * delta
				if _dropped > 4.5:
					_dropped = 0.0
					SlagPuddle.spill(get_parent(), global_position - fwd * 2.5, 1.1, 1.2)
				FX.shake(0.07)
				if _at_wall(fwd):
					t = 2.20
					_speed = 0.0
					_crash(fwd)
			else:
				model.galloping = false
		"pounce":
			if t < 0.50:
				_turn(to, 4.0, delta)
			if _passed(before, 0.50):
				var lead := Vector3(p.velocity.x, 0, p.velocity.z).limit_length(10.0) * 0.35
				_leap_from = global_position
				_leap_to = _inside(p.global_position + lead - fwd * 1.4)
				FloorMark.put(get_parent(), Vector3(_leap_to.x, arena.y, _leap_to.z) + fwd * 2.0, 3.9, 0.74)
				Sfx.play_at("whoosh_blaze", global_position, 5.0, 0.8)
				FX.dust(global_position, 16, 9.0)
			if t > 0.50 and t < 1.24:
				var k := clampf((t - 0.50) / 0.74, 0.0, 1.0)
				global_position = _leap_from.lerp(_leap_to, k) + Vector3.UP * sin(k * PI) * 7.5
			if _passed(before, 1.24):
				global_position = _leap_to
				var at := spot(Vector3(0, 0, -2.4))
				Sfx.play("slam", 5.0, 0.6)
				FX.slam(at, 4.6, true)
				FX.shake(0.8)
				Deaths._crown(at, 2.4, 2.4, 11.0, 0.7, 0.5, FX.EMBER, FX.RED, FX.GOLD)
				ShockWave.send(get_parent(), at, 10.0, 21.0, 1, true)
			if t > 1.20 and t < 1.36:
				_strike(p, spot(Vector3(0, 0, -2.0)), 3.9, 2, 3.0)
		"antlers":
			if t < 0.50:
				_turn(to, 3.4, delta)
				goal = 9.0 if to.length() > 6.5 else 0.0
			elif t > 0.76 and t < 1.04:
				_turn(to, 2.6, delta)
				goal = 7.0 if to.length() > 6.0 else 0.0
			for q: Array in [[0.58, false], [1.10, true]]:
				if _passed(before, q[0]):
					_hurt_done = false
					FX.slash_arc(_low_edge, 6.6, 190.0, 2, 0.05, not q[1], 0.5)
					Sfx.play_at("whoosh_blaze", global_position, 5.0, 1.0)
				if t > q[0] and t < q[0] + 0.18:
					_sweep(p, 7.6, 98.0, 1, 3.0)
					for tip in antler_tips():
						if randf() < 0.3:
							FX.burst(tip, FX.EMBER, 2, 3.0, 0.3, FX.Shape.FLAME, 2.0)
		"embers":
			_turn(to, 1.6, delta)
			if _passed(before, 0.60):
				Sfx.play_at("slag_roar", global_position, 1.0, 1.2)
			for i in 9:
				if _passed(before, 0.72 + i * 0.115):
					var from: Vector3 = antler_tips()[(i * 3) % 8]
					var target := p.global_position + Vector3(p.velocity.x, 0, p.velocity.z).limit_length(12.0) * 0.8
					if i % 3 != 0:
						target += Vector3(randf_range(-6.5, 6.5), 0, randf_range(-6.5, 6.5))
					Sfx.play_at("whoosh_blaze", from, -4.0, 1.5)
					FX.burst(from, FX.GOLD, 6, 6.0, 0.25, FX.Shape.FLAME, 3.0)
					AntlerFire.throw(self, from, target)
		"breath":
			if t < 0.8:
				_turn(to, 2.6, delta)
				if _passed(before, 0.08):
					Sfx.play_at("smoke_drag", global_position, 8.0, 0.7)
			if _passed(before, 0.88):
				Sfx.play_at("flame_breath", global_position, 6.0)
			var on := t > 0.88 and t < 2.40
			for f in _fires:
				f.emitting = on
			if on:
				_breathe(p)
		"pound":
			if t < 0.55:
				_turn(to, 2.4, delta)
			for q: Array in [[0.74, 1.7, 11.0], [1.28, -1.7, 11.0], [1.98, 0.0, 13.0]]:
				if _passed(before, q[0]):
					var at := spot(Vector3(q[1], 0, -4.6))
					Sfx.play("slam", 4.0, 0.75 if q[1] != 0.0 else 0.6)
					FX.slam(at, 3.4 if q[1] != 0.0 else 5.0, true)
					FX.shake(0.5 if q[1] != 0.0 else 0.8)
					ShockWave.send(get_parent(), at, q[2], 20.0, 1, true)
					_hurt_done = false
				if t > q[0] - 0.03 and t < q[0] + 0.10:
					_strike(p, spot(Vector3(q[1], 0, -4.4)), 2.3 if q[1] != 0.0 else 3.4, 1, 2.6)
		"kick":
			if _passed(before, 0.42):
				Sfx.play_at("whoosh_blaze", global_position, 5.0, 1.2)
				FX.ring(spot(Vector3(0, 2.0, 5.0)), 3.4, FX.WHITE, FX.EMBER, 0.3, true)
				FX.dust(spot(Vector3(0, 0.1, 3.4)), 10, 8.0)
			if t > 0.42 and t < 0.62 and not _hurt_done:
				_strike(p, spot(Vector3(0, 0, 4.2)), 2.9, 1, 3.8)
				if _hurt_done:
					p.velocity = -fwd * 24.0 + Vector3.UP * 11.0
		"roar":
			_turn(to, 1.0, delta)
	if _backs_off and t < 0.40:
		goal = -15.0
		quick = 120.0
	_speed = move_toward(_speed, goal, quick * delta)
	velocity = fwd * _speed
	model.go(ConductorMoves.at(move, t)[0] if move != "walk" else _idle(), delta, ConductorMoves.at(move, t)[1] if move != "walk" else 7.0, _base())
	_shape_head(delta, to)
	if move not in ["walk", "still"] and t >= ConductorMoves.LENGTH[move]:
		if move == "charge":
			_runs -= 1
			if _runs > 0 and to.length() > 5.0:
				play("charge")
				t = 0.25
				return
			_runs = 0
		_done()

func _base() -> Dictionary:
	return ConductorModel.BEAST if burning and not show_stand else ConductorModel.STAND

## Walks up to where he can reach you, and backs off if you hug him.
func _stroll(to: Vector3, fwd: Vector3) -> float:
	if fwd.dot(to.normalized()) < 0.3:
		return 1.0
	return clampf((to.length() - (6.2 if burning else 6.0)) * 1.3, -2.5, 8.5 if burning else 5.0)

## Standing around: breathes, and flexes his claws. Now and then the punch snaps.
func _idle() -> Dictionary:
	var b := sin(_clock * 2.1)
	if burning:
		return {"body": ConductorModel.BEAST.body + Vector3(b * 0.03, 0, 0), "jaw": Vector3(-0.22 + b * 0.06, 0, 0)}
	return {"body": ConductorModel.STAND.body + Vector3(b * 0.025, 0, sin(_clock * 0.9) * 0.02), "claws": Vector3(-0.16 - maxf(sin(_clock * 3.0), 0.0) * 0.3, 0, 0),
		"jaws": Vector3(0.55 if fmod(_clock, 1.7) > 1.45 else 0.0, 0, 0)}

## Keeps his eyes on you, and swings his head for the moves that need it.
func _shape_head(_delta: float, to: Vector3) -> void:
	var look_at_you := clampf(wrapf(atan2(-to.x, -to.z) - visual.rotation.y, -PI, PI), -0.7, 0.7)
	match move:
		"walk", "whistle", "roar":
			model.pose.neck.y = lerpf(model.pose.neck.y, look_at_you * 0.6, 0.12)
			model.pose.head.y = lerpf(model.pose.head.y, look_at_you * 0.4, 0.12)
		"breath":
			if t > 0.4:
				var sweep := (smoothstep(0.85, 2.40, t) * 2.0 - 1.0) * _side
				model.pose.neck.y = lerpf(model.pose.neck.y, sweep * 0.62, 0.25)
				model.pose.head.y = lerpf(model.pose.head.y, sweep * 0.45, 0.25)
		"embers":
			if t > 0.65 and t < 1.75:
				model.pose.head.y = sin(t * 24.0) * 0.5
				model.pose.head.z = cos(t * 24.0) * 0.25
		"daze":
			model.pose.head.z = 0.25 + sin(t * 3.0) * 0.10
		"charge":
			if t > 2.25 and t < 2.9:
				model.pose.head.z = 0.3 + sin(t * 16.0) * 0.08

func _after_move(_before: Vector3, delta: float) -> void:
	if mode == Mode.FIGHT and not (move == "pounce" and t > 0.5 and t < 1.24):
		global_position = _inside(global_position)
	# Down on all fours he's longer than he is wide, so he keeps off the ends of
	# the wagon. Unless he's about to run into one.
	_long = move_toward(_long, 2.4 if burning and move != "charge" else 0.0, 3.0 * delta)
	model.pace = _speed if mode == Mode.FIGHT else show_pace
	if mode == Mode.FIGHT and move not in ["walk", "charge", "snap", "swipe", "antlers", "slam"] and not (_backs_off and t < 0.55):
		model.pace = 0.0
	model.turning = 0.0
	if move == "walk" and mode == Mode.FIGHT:
		var to := _to_player()
		model.turning = clampf(absf(wrapf(atan2(-to.x, -to.z) - visual.rotation.y, -PI, PI)) * 3.0 - 0.3, 0.0, 1.0)
	var p := player()
	if p and not p.held and mode == Mode.FIGHT and visible:
		_shove(p)
	if delta > 0.0 and burning and mode == Mode.FIGHT and randf() < delta * 5.0:
		FX.burst(antler_tips().pick_random(), FX.EMBER, 1, 1.5, 0.16, FX.Shape.FLAME, 2.5)

func _inside(at: Vector3) -> Vector3:
	var o := at - arena
	return arena + Vector3(clampf(o.x, -room.x, room.x), 0.0, clampf(o.z, -room.y + _long, room.y - _long))

func _passed(before: float, moment: float) -> bool:
	return before < moment and t >= moment

func _turn(to: Vector3, rate: float, delta: float) -> void:
	if to.length() < 0.5:
		return
	visual.rotation.y = rotate_toward(visual.rotation.y, atan2(-to.x, -to.z), rate * delta)

func _at_wall(way: Vector3) -> bool:
	var at := global_position - arena
	return (absf(at.x) >= room.x - 0.1 and signf(at.x) == signf(way.x) and absf(way.x) > 0.35) \
		or (absf(at.z) >= room.y - _long - 0.1 and signf(at.z) == signf(way.z) and absf(way.z) > 0.35)

func _footfall(which: String) -> void:
	if mode == Mode.DEAD or not visible:
		return
	var at := spot(Vector3(0.7 if which.contains("r") and not which.contains("l") else -0.7, 0.05, -2.8 if which.begins_with("hand") else 0.4))
	if on_step.is_valid():
		on_step.call(spot(Vector3(0.9 if which == "footr" else -0.9, 0.05, 0.15 - model.strut)))
		return
	Sfx.play_at("deer_hoof", at, -7.0 if not burning else -11.0, 1.15)
	FX.dust(at, 3, 3.5)
	FX.shake(0.10)

## Head first into the side of the wagon. He's stuck for a moment.
func _crash(fwd: Vector3) -> void:
	var at := spot(Vector3(0, 1.6, -4.2))
	FX.shake(0.8)
	Sfx.play_at("slam", at, 5.0, 0.7)
	Sfx.play_at("wall_boom", at, 0.0, 1.3)
	FX.dust(at, 22, 10.0)
	FX.ring(at, 5.0, FX.GOLD, FX.RED, 0.4, true)
	FX.star(at, 3.0, FX.WHITE, FX.GOLD, 0.2)
	FX.sparks(at, -fwd + Vector3.UP, FX.GOLD, 24, 16.0, 70.0)
	_runs = 1
	_poise_left -= 12

# --- Hurting -----------------------------------------------------------------

func _strike(p: Player, at: Vector3, reach: float, damage: int, tall: float) -> void:
	if _hurt_done:
		return
	var to := p.global_position - at
	if Vector2(to.x, to.z).length() > reach or p.global_position.y > global_position.y + tall:
		if Vector2(to.x, to.z).length() < reach + 3.6:
			p.near_miss()
		return
	if p.take_hit(spot_near(p.global_position), damage):
		_hurt_done = true

## Everything in front of him, up to `degrees` to either side.
func _sweep(p: Player, reach: float, degrees: float, damage: int, tall: float) -> void:
	if _hurt_done:
		return
	var to := _to_player()
	var close := to.length() < reach and rad_to_deg(forward().angle_to(to)) < degrees
	if not close or p.global_position.y > global_position.y + tall:
		if to.length() < reach + 3.0:
			p.near_miss()
		return
	if p.take_hit(spot_near(p.global_position), damage):
		_hurt_done = true

func _breathe(p: Player) -> void:
	var from := mouth()
	var way := (model.joint("Head").to_global(Vector3(0, -1.55, -4.0)) - from).normalized()
	for f in _fires:
		f.global_position = from + way * 0.4
		f.global_basis = Basis.looking_at(way, Vector3.UP)
	var flat := Vector3(way.x, 0, way.z).normalized()
	var to := p.global_position - Vector3(from.x, p.global_position.y, from.z)
	if to.length() < 12.5 and p.global_position.y < global_position.y + 3.0 and rad_to_deg(flat.angle_to(to)) < 17.0:
		p.take_hit(from)
	elif to.length() < 12.5 and rad_to_deg(flat.angle_to(to)) < 34.0:
		p.near_miss()

## You can't get inside him, not even with a dash, and you slide off his back.
func _shove(p: Player) -> void:
	var up := p.global_position.y - global_position.y
	for i in 2:
		var most := 0.0
		var out := Vector3.ZERO
		for c: Array in (BULK_DOWN if burning else BULK_UP):
			var tall: float = c[2]
			if up > tall or up < -2.0:
				continue
			var over := clampf(up / tall * 2.0 - 1.0, 0.0, 1.0)
			var wide: float = c[1] * sqrt(1.0 - over * over) + 0.38
			var to := p.global_position - spot(Vector3(0, 0, c[0]))
			to.y = 0.0
			var gap := wide - to.length()
			if gap > most:
				most = gap
				out = to.normalized() if to.length() > 0.05 else visual.global_basis.x
		if most <= 0.0:
			return
		var was := p.global_position
		p.move_and_collide(out * most)
		var inward := p.velocity.dot(out)
		if inward < 0.0:
			p.velocity -= out * inward
		# His back's to a wall: then the big one has to give.
		var short := most - (p.global_position - was).dot(out)
		if short > 0.25:
			global_position -= out * short
			_speed = minf(_speed, 0.0)

func _set_sounds(_on: bool) -> void:
	pass
