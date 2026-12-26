class_name Foreman
extends EnemyBase
## The boss of the Match Works: a slug of lava with a furnace door for a mouth.
## It ate the last foreman and kept his hat. Everything it does is a pose
## (POSES) blended over time, plus a wave that runs through it as it crawls.

signal beaten

enum Mode { SHOW, FIGHT, DEAD }

const SIZE := 1.2
## What it's made of, for bumping into: circles down its back, as [along, half as
## wide, how tall] in model space.
const BULK := [[-3.9, 2.9, 4.7], [-2.2, 3.9, 5.6], [0.2, 4.7, 7.8], [2.2, 4.4, 7.6], [4.0, 3.0, 5.2], [5.7, 1.5, 4.0]]
## Middle of the mouth, before it bends (model space).
const MOUTH := Vector3(0, 2.1, -4.3)
## How long each move takes.
const LENGTH := {
	"crawl": 999.0, "still": 999.0, "bite": 1.45, "slam": 2.0, "spit": 2.1, "breath": 3.0, "inhale": 3.3,
	"charge": 2.7, "tail": 1.35, "erupt": 2.9, "roar": 1.9, "daze": 3.8, "die": 3.2,
}
## The pipes on its shell, and where the lava breaks out once that is gone.
const CHIMNEYS := [Vector3(-1.2, 7.65, 0.8), Vector3(0.95, 7.6, 2.1), Vector3(-0.5, 6.9, 3.5)]
const HUMP := [Vector3(-1.0, 4.3, 1.0), Vector3(1.1, 4.3, 1.8), Vector3(0, 4.0, 2.6)]
## yaw, pitch, tail, open 0..1, droop, aim, puff, heat
const REST := {"yaw": 0.0, "pitch": 0.0, "tail": 0.0, "open": 0.0, "droop": 0.0, "aim": 0.0, "puff": 0.0, "heat": 0.0}

## Damage it takes before it goes limp.
@export var poise := 80
## Middle of its floor, and how far it goes from there.
var arena := Vector3.ZERO
var room := Vector2(22.0, 15.0)
var mode := Mode.SHOW
var raging := false
## Cutscenes set parts of the pose with this, by the names in REST.
var show := {}

var move := "still"
var t := 0.0
var _rate := 1.0
var _plan: Array[String] = []
var _last := ""
var _wait := 1.4
var _poise_left := 0
var _pose := REST.duplicate()
var _crawl := 0.0
var _stride := 0.0
var _speed := 0.0
var _way := Vector3.FORWARD
var _hurt_done := false
var _flinch := 0.0
var _flash := 0.0
var _shock := -1.0
var _shock_at := Vector3.ZERO
var _shock_hit := false
var _dropped := 0.0
var _gulp := -1.0
var _smoke: Array[CPUParticles3D] = []
var _fires: Array[CPUParticles3D] = []
var _draft: CPUParticles3D
var _glow: OmniLight3D
var _rumble: AudioStreamPlayer3D
var _breath_dir := 1.0

@onready var model: Node3D = $Visual/Model
@onready var _top: MeshInstance3D = model.find_child("Top", true, false)
@onready var _low: MeshInstance3D = model.find_child("Low", true, false)
@onready var _shell: MeshInstance3D = model.find_child("Shell", true, false)
@onready var _eyes: MeshInstance3D = model.find_child("Stalks", true, false)

func _ready() -> void:
	super()
	collision_mask = 0
	add_to_group("heavy")
	look = ToonLook.new($Visual, 100.0, preload("res://models/textures/slag_eye.png"))
	look.set_param("long_body", true)
	model.scale = Vector3.ONE * SIZE
	_poise_left = poise
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		# The shader bends it, so tell the engine how far it can reach.
		mi.custom_aabb = AABB(Vector3(-10, -2, -10), Vector3(20, 18, 22))
	_glow = OmniLight3D.new()
	_glow.light_color = FX.EMBER
	_glow.omni_range = 13.0
	_glow.light_energy = 2.0
	visual.add_child(_glow)
	for i in 3:
		var s := FX.sprite_particles(FX.Shape.PUFF, FX.SMOKE.lightened(0.08), 12, 0.42, 1.8)
		s.direction = Vector3.UP
		s.spread = 10.0
		s.gravity = Vector3(0, 1.4, 0)
		s.initial_velocity_min = 1.6
		s.initial_velocity_max = 3.0
		visual.add_child(s)
		_smoke.append(s)
	# Breath: gold in the middle, red outside.
	for q: Array in [[FX.RED, 54, 0.95, 19.0], [FX.EMBER, 60, 0.75, 15.0], [FX.GOLD, 40, 0.5, 9.0]]:
		var f := FX.sprite_particles(FX.Shape.FLAME, q[0], q[1], q[2], 0.62, 1.3)
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		f.emission_box_extents = Vector3(1.9, 0.7, 0.3)
		f.direction = Vector3.FORWARD
		f.spread = q[3]
		f.gravity = Vector3(0, 3.0, 0)
		f.initial_velocity_min = 17.0
		f.initial_velocity_max = 25.0
		f.emitting = false
		visual.add_child(f)
		_fires.append(f)
	# Air rushing into the mouth.
	_draft = FX.sprite_particles(FX.Shape.PUFF, FX.BONE, 46, 0.16, 0.55)
	_draft.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_draft.emission_box_extents = Vector3(5.0, 2.2, 1.5)
	_draft.direction = Vector3.BACK
	_draft.spread = 4.0
	_draft.gravity = Vector3.ZERO
	_draft.initial_velocity_min = 18.0
	_draft.initial_velocity_max = 26.0
	_draft.emitting = false
	visual.add_child(_draft)
	_rumble = Sfx.make_loop_3d("lava_loop", self, -4.0)
	_rumble.play()

## Don't fill the whole screen when it is on top of the camera.
func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and mode == Mode.FIGHT:
		var at := spot_near(cam.global_position)
		var d := cam.global_position - at
		model.visible = Vector2(d.x, d.z).length() > 2.0 or d.y > 5.4

# --- Where things are --------------------------------------------------------

## The same bend as in toon.gdshaderinc, for things that ride along with it.
func bent(v: Vector3) -> Vector3:
	var k := clampf((0.9 - v.z) / 3.2, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	var pivot := Vector3(0, 0.5, 0.9)
	v = pivot + Basis(Vector3.UP, _pose.yaw * k) * (Basis(Vector3.RIGHT, _pose.pitch * k) * (v - pivot))
	var r := clampf((v.z - 0.6) / 4.6, 0.0, 1.0)
	r = r * r * (3.0 - 2.0 * r)
	pivot = Vector3(0, 0, 0.6)
	return pivot + Basis(Vector3.UP, _pose.tail * r) * (v - pivot)

func point(v: Vector3) -> Vector3:
	return model.to_global(bent(v))

func mouth() -> Vector3:
	return point(MOUTH)

## Which way the mouth points.
func mouth_way() -> Vector3:
	return (point(MOUTH + Vector3(0, 0, -1)) - mouth()).normalized()

func forward() -> Vector3:
	return -visual.global_basis.z

## Closest point along its back, so you can hit any part of it.
func spot_near(from: Vector3) -> Vector3:
	var a := global_position + forward() * 3.0 * SIZE
	var b := global_position - forward() * 3.4 * SIZE
	var at := Geometry3D.get_closest_point_to_segment(from, a, b)
	return Vector3(at.x, global_position.y, at.z)

func aim_point() -> Vector3:
	return point(Vector3(0, 2.4, -2.6))

func is_airborne() -> bool:
	return false

func is_heavy() -> bool:
	return true

func is_solid() -> bool:
	return true

# --- Getting hurt ------------------------------------------------------------

func fight() -> void:
	mode = Mode.FIGHT
	_wait = 1.0
	play("crawl")

func take_hit(damage: int, _knock: Vector3, _launch: float, set_fire: bool) -> void:
	if mode != Mode.FIGHT:
		return
	if move == "daze" or (move == "inhale" and _pose.open > 0.6):
		# The door is open: that hurts.
		damage += 1
	look.flash(0.5)
	_flinch = minf(_flinch + 0.5, 1.0)
	var p := player()
	var at := spot_near(p.global_position).move_toward(p.global_position, 1.6) + Vector3.UP * randf_range(0.6, 1.6)
	FX.burst(at, FX.EMBER if set_fire else FX.GOLD, 4 + damage * 2, 7.0, 0.15, FX.Shape.DROP, -20.0)
	if randf() < 0.3:
		_chip(at)
	Sfx.play_at("clang", at, -13.0, randf_range(1.2, 1.6))
	_wear(damage)

func juggle(damage: int, push: Vector3, _lift: float, set_fire: bool) -> void:
	take_hit(damage, push, 0.0, set_fire)

## Fire does nothing to it.
func ignite(_seconds: float) -> void:
	pass

## One of its own lumps coming back.
func sting(damage: int) -> void:
	if mode != Mode.FIGHT:
		return
	look.flash(0.6)
	_flinch = 1.0
	Sfx.play_at("slag_roar", global_position, -6.0, 1.5)
	for i in 3:
		_chip(aim_point())
	_wear(damage + 2)

func _wear(damage: int) -> void:
	_poise_left -= damage
	_damage(damage)
	if dead or mode != Mode.FIGHT:
		return
	if not raging and hp <= max_hp / 2:
		raging = true
		_poise_left = poise
		_plan = ["erupt"]
		play("roar")
		_drop_health()
	elif _poise_left <= 0 and move not in ["daze", "roar"]:
		_go_limp()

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
	return FX.EMBER

func _go_limp() -> void:
	_poise_left = poise
	player().heal(1)
	play("daze")
	Sfx.play_at("fizzle", global_position, 4.0, 0.6)
	Sfx.play_at("slam", global_position, 0.0, 0.7)
	FX.shake(0.4)
	for i in 5:
		_chip(aim_point())

## Something he swallowed comes back up: enough to start the second half fresh.
func _drop_health() -> void:
	var p := player()
	var way := p.global_position - global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.5 else Vector3.BACK
	var to := p.global_position + way.rotated(Vector3.UP, 0.9) * 7.5 - arena
	to = Vector3(clampf(to.x, -room.x, room.x), 0.0, clampf(to.z, -room.y, room.y))
	HealthDrop.throw(get_parent(), mouth(), arena + to)
	Sfx.play("wax_burst", 3.0, 1.3)
	get_tree().call_group("hud", "toast", "He coughed something up. Grab it!", 3.0)

## Half his health gone: the silver shell bursts and the raw lava is out.
func _lose_shell() -> void:
	if not _shell.visible:
		return
	_shell.visible = false
	var mid := point(Vector3(0, 5.0, 1.6))
	Sfx.play("grate_clang", 6.0, 0.55)
	Sfx.play("wax_burst", 4.0, 0.6)
	FX.shake(1.0)
	FX.star(mid, 6.0, FX.WHITE, FX.GOLD, 0.3)
	FX.ring(mid, 9.0, FX.WHITE, FX.EMBER, 0.5, true)
	FX.burst(mid, FX.EMBER, 40, 15.0, 0.4, FX.Shape.FLAME, 3.0)
	for i in 20:
		var a := i / 20.0 * TAU
		var g := Deaths._gib(mid + Vector3(cos(a), randf_range(-0.5, 0.8), sin(a)) * 1.6, _plate(randf_range(0.7, 1.7)),
			Vector3(cos(a) * randf_range(6, 14), randf_range(9, 18), sin(a) * randf_range(6, 14)))
		g.bounces = 2
		g.life = 4.5
		g.touched = func(at: Vector3, _n: Vector3, _last: bool) -> void:
			Sfx.play_at("clang", at, -8.0, randf_range(0.6, 1.0))
			FX.sparks(at, Vector3.UP, FX.GOLD, 5, 9.0, 60.0)

func _plate(size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(size, 0.14, size * randf_range(0.5, 0.8))
	mi.mesh = b
	mi.material_override = Deaths._solid([Color("b9cbd4"), Color("7584a8"), Color("f6f7ea")].pick_random())
	return mi

## A bit of crust knocked loose.
func _chip(at: Vector3) -> void:
	var g := Deaths._gib(at, Deaths._chunk(randf_range(0.16, 0.38)), Vector3(randf_range(-5, 5), randf_range(5, 10), randf_range(-5, 5)))
	(g.get_child(0) as MeshInstance3D).material_override = Deaths._solid([Color("2f1d3f"), Color("36122f"), Color("20142f")].pick_random())
	g.bounces = 1

func _fall() -> void:
	mode = Mode.DEAD
	play("die")
	Sfx.play("slag_roar", 4.0, 0.75)
	FX.shake(0.7)
	FX.star(aim_point(), 4.0, FX.WHITE, FX.GOLD, 0.3)
	get_tree().call_group("slag", "queue_free")
	FX.slowmo(0.3, 0.7, 0.05)

func _burst() -> void:
	dead = true
	var mid := point(Vector3(0, 1.8, 0))
	Sfx.play("wax_burst", 5.0, 0.55)
	Sfx.play("slam", 4.0, 0.6)
	Sfx.play("whoosh_blaze", 4.0, 0.5)
	FX.shake(1.0)
	FX.star(mid, 7.0, FX.WHITE, FX.GOLD, 0.35)
	FX.ring(global_position + Vector3.UP * 0.1, 13.0, FX.GOLD, FX.RED, 0.7)
	FX.ring(mid, 8.0, FX.WHITE, FX.EMBER, 0.5, true)
	Deaths._crown(global_position, 4.5, 6.0, 13.0, 0.6, 0.8, FX.EMBER, FX.RED, FX.GOLD)
	for c: Array in [[FX.GOLD, 30, 15.0, 0.4], [FX.EMBER, 40, 13.0, 0.5], [FX.RED, 24, 10.0, 0.45], [FX.SMOKE, 26, 6.0, 0.8]]:
		FX.burst(mid, c[0], c[1], c[2], c[3], FX.Shape.FLAME if c[0] != FX.SMOKE else FX.Shape.PUFF, -4.0)
	for i in 26:
		var along := randf_range(-4.0, 3.6)
		var g := Deaths._gib(point(Vector3(randf_range(-1.2, 1.2), randf_range(0.8, 3.0), along)), Deaths._chunk(randf_range(0.4, 1.0)),
			Vector3(randf_range(-12, 12), randf_range(8, 19), randf_range(-12, 12)))
		(g.get_child(0) as MeshInstance3D).material_override = Deaths._solid([Color("2f1d3f"), Color("36122f"), Color("7d1a3c"), Color("20142f")].pick_random())
		g.bounces = 2
		g.life = 5.0
		g.touched = func(at: Vector3, n: Vector3, last: bool) -> void:
			if last:
				Deaths._splat(at, 1.1, 3.0, FX.EMBER, FX.RED, FX.GOLD, n)
			Sfx.play_at("clang", at, -12.0, randf_range(0.5, 0.8))
	# The hat is all that's left. It rolls to a stop and stays there.
	var hat := (load("res://models/foreman_hat.glb") as PackedScene).instantiate() as Node3D
	ToonLook.new(hat, 100.0)
	hat.scale = Vector3.ONE * SIZE
	var holder := Gib.new()
	holder.add_child(hat)
	FX.add_child(holder)
	holder.global_position = point(Vector3(0, 4.3, -2.7))
	holder.velocity = Vector3(randf_range(-2, 2), 15.0, 3.0)
	holder.spin = Vector3(7, 5, 0)
	holder.bounces = 2
	holder.life = 9.0
	var parent := get_parent()
	holder.touched = func(at: Vector3, _n: Vector3, last: bool) -> void:
		Sfx.play_at("clang", at, 0.0, 1.5)
		if last:
			var rest := (load("res://models/foreman_hat.glb") as PackedScene).instantiate() as Node3D
			parent.add_child(rest)
			ToonLook.new(rest, 100.0)
			rest.scale = Vector3.ONE * SIZE
			rest.global_position = at
			rest.rotation = Vector3(0.12, 0.7, 0.1)
	_rumble.stop()
	visible = false
	$Shape.set_deferred("disabled", true)
	beaten.emit()

# --- Thinking ----------------------------------------------------------------

func play(clip: String) -> void:
	move = clip
	t = 0.0
	_hurt_done = false
	_rate = 1.2 if raging and clip not in ["crawl", "daze", "die", "roar", "still"] else 1.0
	if clip != "breath":
		for f in _fires:
			f.emitting = false
	_draft.emitting = false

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
	if ahead < -0.25 and d < 10.0:
		bag = ["tail", "tail", "slam"]
	elif d < 11.0:
		bag = ["bite", "bite", "slam", "slam", "breath", "spit", "charge", "tail" if ahead < 0.3 else "bite"]
	elif d < 18.0:
		bag = ["spit", "breath", "charge", "inhale", "slam"]
	else:
		bag = ["charge", "charge", "spit", "spit", "inhale"]
	if raging:
		bag.append_array(["erupt", "charge"])
	bag = bag.filter(func(m: String) -> bool: return m != _last) as Array[String]
	_start(bag.pick_random() if not bag.is_empty() else "spit")

func _start(m: String) -> void:
	_last = m
	_breath_dir = 1.0 if randf() < 0.5 else -1.0
	if m == "slam" and raging:
		_plan = ["bite"]
	elif m == "charge" and raging and randf() < 0.6:
		_plan = ["charge"]
	Sfx.play_at("tell", global_position, 3.0, 0.5)
	play(m)

func _done() -> void:
	var was := move
	if was == "daze" and not raging:
		_plan = ["slam"]
	play("crawl")
	_wait = randf_range(0.35, 0.9) if raging else randf_range(0.9, 1.7)
	if was in ["roar", "daze"] or not _plan.is_empty():
		_wait = 0.3

# --- Moving ------------------------------------------------------------------

func _behave(delta: float) -> void:
	_flinch = move_toward(_flinch, 0.0, 4.0 * delta)
	_update_shock(delta)
	if mode == Mode.SHOW:
		t += delta
		return
	velocity = Vector3.ZERO
	var before := t
	if mode == Mode.DEAD:
		t += delta
		if fmod(t, 0.22) < delta:
			FX.burst(point(Vector3(randf_range(-1.5, 1.5), 2.2, randf_range(-3, 3))), FX.GOLD, 10, 9.0, 0.3, FX.Shape.FLAME, 2.0)
			Sfx.play_at("wax_squish", global_position, 2.0, 0.5 + t * 0.15)
			FX.shake(0.15 + t * 0.1)
			_chip(aim_point())
		if t > 2.7 and not dead:
			_burst()
		return
	var p := player()
	if p == null:
		return
	if p.dead and move == "crawl":
		_plan.clear()
		_wait = 1.0
	t += delta * _rate
	var to := _to_player()
	var fwd := forward()
	var goal := 0.0
	angry = move not in ["crawl", "daze", "still"]
	match move:
		"crawl":
			_turn(to, 1.5 if raging else 1.05, delta)
			# Keeps you at biting distance; backs off a little when you hug it.
			goal = clampf((to.length() - 6.5) * 1.2, -1.5, 7.5 if raging else 5.2)
			if fwd.dot(to.normalized()) < 0.2:
				goal = 1.5
			_wait -= delta
			if _wait <= 0.0:
				_choose()
		"bite":
			if t < 0.55:
				_turn(to, 2.6, delta)
			elif t < 0.80:
				goal = 24.0
			if _passed(before, 0.72):
				Sfx.play_at("grate_clang", mouth(), 4.0)
				FX.sparks(mouth(), mouth_way(), FX.GOLD, 18, 15.0, 60.0)
				FX.shake(0.4)
			if t > 0.58 and t < 0.82:
				_strike(p, mouth(), 4.0)
		"slam":
			if t < 0.75:
				_turn(to, 2.0, delta)
				goal = 7.0 if to.length() > 7.0 else 0.0
			if _passed(before, 0.94):
				var at := global_position + fwd * 5.4
				_ground_pound(at)
			if t > 0.86 and t < 1.02:
				_strike(p, global_position + fwd * 4.0, 4.8, 2)
		"spit":
			_turn(to, 1.6, delta)
			var shots: Array = [0.62, 0.88, 1.14, 1.32, 1.5] if raging else [0.65, 0.95, 1.25]
			for s: float in shots:
				if _passed(before, s):
					_gulp = 0.0
					Sfx.play_at("wax_burst", mouth(), 1.0, 0.7)
					FX.burst(mouth(), FX.EMBER, 12, 7.0, 0.24, FX.Shape.FLAME, 2.0)
					SlagBlob.throw(self, mouth() + mouth_way() * 0.8, p.global_position + Vector3(p.velocity.x, 0, p.velocity.z).limit_length(12.0) * 0.6)
		"breath":
			if t < 0.8:
				_turn(to, 1.8, delta)
				if _passed(before, 0.1):
					Sfx.play_at("smoke_drag", global_position, 8.0, 0.6)
			if _passed(before, 0.82):
				Sfx.play_at("flame_breath", global_position, 6.0)
			var on := t > 0.82 and t < 2.4
			for f in _fires:
				f.emitting = on
			if on:
				_breathe(p)
		"inhale":
			_turn(to, 1.1, delta)
			if _passed(before, 0.35):
				Sfx.play_at("gust", global_position, 6.0, 0.7)
			var pulling := t > 0.5 and t < 2.5 and not _hurt_done
			_draft.emitting = pulling
			if pulling:
				_suck(p, delta)
			if _passed(before, 2.55):
				Sfx.play_at("grate_clang", mouth(), 2.0)
				FX.shake(0.25)
		"charge":
			if t < 0.85:
				_turn(to, 2.4, delta)
				_way = fwd
				if fmod(t, 0.12) < delta:
					FX.sparks(point(Vector3(randf_range(-3.6, 3.6), 0.2, 1.0)), Vector3.UP - fwd, FX.GOLD, 5, 10.0)
			elif t < 2.05:
				if _passed(before, 0.85):
					Sfx.play_at("whoosh_blaze", global_position, 5.0, 0.55)
					Sfx.play_at("slag_roar", global_position, -2.0, 1.25)
				goal = 27.0 if raging else 23.0
				_strike(p, global_position + fwd * 2.6, 4.6, 2)
				_dropped += _speed * delta
				if _dropped > 2.2:
					_dropped = 0.0
					SlagPuddle.spill(get_parent(), global_position - fwd * 4.0 + fwd.cross(Vector3.UP) * randf_range(-2.4, 2.4), 1.6, 3.2)
				FX.shake(0.08)
				if _at_wall(fwd):
					t = 2.05
					FX.shake(0.8)
					Sfx.play_at("slam", mouth(), 4.0, 0.7)
					Sfx.play_at("grate_clang", mouth(), 2.0, 0.8)
					FX.dust(global_position + fwd * 5.0, 22, 10.0)
					FX.ring(global_position + fwd * 5.0 + Vector3.UP * 0.2, 5.0, FX.GOLD, FX.RED, 0.4)
					_speed = 0.0
					# Ran into the wall: that costs it.
					_poise_left -= 12
					if _poise_left <= 0:
						_go_limp()
						return
		"tail":
			if t < 0.3:
				_turn(-to, 0.6, delta)
			if _passed(before, 0.42):
				Sfx.play_at("whoosh_blaze", global_position, 5.0, 0.7)
			if t > 0.42 and t < 0.72:
				var tip := point(Vector3(0, 0.6, 5.2))
				_strike(p, tip, 2.4)
				_strike(p, point(Vector3(0, 0.6, 3.2)), 2.2)
				FX.sparks(tip, Vector3.UP, FX.GOLD, 4, 12.0, 60.0)
		"erupt":
			if t < 0.9 and fmod(t, 0.1) < delta:
				FX.shake(0.12)
				FX.burst(point(HUMP[0]), FX.EMBER, 3, 5.0, 0.25, FX.Shape.FLAME, 5.0)
			for i in (10 if raging else 7):
				if _passed(before, 1.0 + i * 0.11):
					var from := point((CHIMNEYS if _shell.visible else HUMP)[i % 3])
					var target := p.global_position + Vector3(p.velocity.x, 0, p.velocity.z) * 0.7
					if i % 3 != 0:
						target += Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))
					Sfx.play_at("wax_burst", from, 0.0, randf_range(0.7, 0.9))
					FX.burst(from, FX.GOLD, 7, 8.0, 0.25, FX.Shape.FLAME, 4.0)
					SlagBlob.throw(self, from, target, 1.35)
		"roar":
			_turn(to, 1.0, delta)
			if _passed(before, 0.45):
				Sfx.play("slag_roar", 3.0)
				FX.shake(0.6)
				_lose_shell()
			if t > 0.45 and t < 1.5 and fmod(t, 0.17) < delta:
				if fmod(t, 0.51) < delta:
					FX.ring(mouth(), 12.0, FX.GOLD, FX.RED, 0.5, true)
				_push(p, 5.0)
	_speed = move_toward(_speed, goal, (90.0 if move in ["bite", "charge"] else 16.0) * delta)
	if move in ["slam", "daze", "breath", "roar", "erupt", "tail", "spit", "inhale"] and goal == 0.0:
		_speed = move_toward(_speed, 0.0, 40.0 * delta)
	velocity = fwd * _speed
	if move != "crawl" and move != "still" and t >= LENGTH[move]:
		_done()

func _after_move(_before: Vector3, delta: float) -> void:
	if mode != Mode.SHOW:
		var at := global_position - arena
		at.x = clampf(at.x, -room.x, room.x)
		at.z = clampf(at.z, -room.y, room.y)
		at.y = 0.0
		global_position = arena + at
	_animate(delta)
	var p := player()
	if p and not p.held:
		_shove(p)

func _passed(before: float, moment: float) -> bool:
	return before < moment and t >= moment

## Slugs turn slowly: the head goes first, the body follows.
func _turn(to: Vector3, rate: float, delta: float) -> void:
	if to.length() < 0.5:
		return
	var want := atan2(-to.x, -to.z)
	visual.rotation.y = rotate_toward(visual.rotation.y, want, rate * delta)

## How far it still has to turn, for the head to look there already.
func _look_yaw() -> float:
	var to := _to_player()
	return clampf(wrapf(atan2(-to.x, -to.z) - visual.rotation.y, -PI, PI), -0.75, 0.75)

func _at_wall(way: Vector3) -> bool:
	var at := global_position - arena
	return (absf(at.x) >= room.x - 0.1 and signf(at.x) == signf(way.x) and absf(way.x) > 0.35) \
		or (absf(at.z) >= room.y - 0.1 and signf(at.z) == signf(way.z) and absf(way.z) > 0.35)

# --- Hurting -----------------------------------------------------------------

func _strike(p: Player, at: Vector3, reach: float, damage := 1) -> void:
	if _hurt_done:
		return
	var to := p.global_position + Vector3.UP * 0.8 - at
	if Vector2(to.x, to.z).length() > reach or p.global_position.y > global_position.y + 3.4:
		_missed(p, at, reach)
		return
	if p.take_hit(spot_near(p.global_position), damage):
		_hurt_done = true

## The bite, the slam, the tail: did he just get out from under it?
func _missed(p: Player, at: Vector3, reach: float) -> void:
	if not _hurt_done and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < reach + 4.0:
		p.near_miss()

## You can't get inside it, not even with a dash or a pierce, and you slide off if
## you land on its back.
func _shove(p: Player) -> void:
	for i in 2:
		var most := 0.0
		var out := Vector3.ZERO
		for c: Array in BULK:
			var mid := point(Vector3(0, 0, c[0]))
			var tall: float = c[2] * SIZE
			var up := p.global_position.y - global_position.y
			if up > tall or up < -2.0:
				continue
			# Straight sides halfway up, then rounded off.
			var over := clampf(up / tall * 2.0 - 1.0, 0.0, 1.0)
			var wide: float = c[1] * SIZE * sqrt(1.0 - over * over) + 0.38
			var to := p.global_position - mid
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
		# His back's to a wall: then the big one has to stop.
		var short := most - (p.global_position - was).dot(out)
		if short > 0.25:
			global_position -= out * short
			_speed = minf(_speed, 0.0)

func _push(p: Player, speed: float) -> void:
	p.move_and_collide(_to_player().normalized() * speed * get_physics_process_delta_time())

func _breathe(p: Player) -> void:
	var from := mouth()
	var way := mouth_way()
	for i in _fires.size():
		_fires[i].global_position = from + way * 0.6
		_fires[i].global_basis = Basis.looking_at(way, Vector3.UP)
	var to := p.global_position + Vector3.UP * 0.8 - from
	var flat := Vector3(to.x, 0, to.z)
	if flat.length() < 13.0 and to.y < 1.6 and rad_to_deg(Vector3(way.x, 0, way.z).angle_to(flat)) < 21.0:
		p.take_hit(from)
	if randf() < 0.05:
		SlagPuddle.spill(get_parent(), Vector3(from.x, global_position.y, from.z) + Vector3(way.x, 0, way.z) * randf_range(4, 11), 1.0, 1.6)

## Draws you in. Run or dash away from it; get too close and you're chewed.
func _suck(p: Player, delta: float) -> void:
	var from := mouth()
	_draft.global_position = from + Vector3(forward().x, 0, forward().z) * 9.0
	var to := from - p.global_position
	to.y = 0.0
	var d := to.length()
	if forward().dot(-to.normalized()) > 0.35 and d < 22.0:
		var pull := lerpf(10.0, 6.0, d / 22.0) * (1.15 if raging else 1.0)
		if not p.is_dashing():
			p.move_and_collide(to.normalized() * pull * delta)
	if d < 3.2 and p.global_position.y < global_position.y + 3.0:
		t = 2.5
		if p.take_hit(global_position, 2):
			_hurt_done = true
			p.velocity = forward() * 26.0 + Vector3.UP * 13.0
			Sfx.play_at("grate_clang", from, 5.0, 0.9)
			FX.star(from, 3.0, FX.WHITE, FX.EMBER, 0.2)
			FX.burst(from, FX.EMBER, 24, 12.0, 0.35, FX.Shape.FLAME, 3.0)
			FX.shake(0.6)

func _ground_pound(at: Vector3) -> void:
	Sfx.play("slam", 4.0, 0.65)
	Sfx.play_at("grate_clang", at, 0.0, 0.7)
	FX.slam(at, 5.2, true)
	FX.ring(at + Vector3.UP * 0.1, 13.0, FX.GOLD, FX.RED, 0.75)
	Deaths._crown(at, 2.6, 2.6, 11.0, 0.7, 0.5, FX.EMBER, FX.RED, FX.GOLD)
	FX.shake(0.85)
	_shock = 0.0
	_shock_at = at
	_shock_hit = false

func _update_shock(delta: float) -> void:
	if _shock < 0.0:
		return
	_shock += delta * 17.0
	if _shock > 12.5:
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

# --- Posing ------------------------------------------------------------------

## 0..1 over a stretch of the current move.
func _k(from: float, to: float) -> float:
	return smoothstep(from, to, t)

func _want() -> Dictionary:
	var w := REST.duplicate()
	var idle := sin(_clock * 1.3)
	w.tail = sin(_clock * 0.9) * 0.22
	w.pitch = idle * 0.03
	w.puff = 0.06 + sin(_clock * 2.0) * 0.06
	w.heat = 0.30 if raging else 0.0
	if mode == Mode.FIGHT and move in ["crawl", "spit", "roar"]:
		w.yaw = _look_yaw()
	match move:
		"crawl":
			w.open = 0.10 + 0.08 * idle
		"bite":
			w.pitch = 0.30 * _k(0.0, 0.4) - 0.42 * _k(0.5, 0.66) + 0.12 * _k(0.9, 1.4)
			w.open = _k(0.05, 0.45) * (1.0 - _k(0.68, 0.72))
			w.aim = 1.0 - _k(1.0, 1.4)
			w.puff = 0.35 * _k(0.0, 0.45) * (1.0 - _k(0.5, 0.65))
		"slam":
			w.pitch = 0.98 * _k(0.0, 0.62) * (1.0 - _k(0.80, 0.93)) - 0.16 * _k(0.86, 0.94) * (1.0 - _k(1.3, 1.9))
			w.open = 0.45 * _k(0.1, 0.5) * (1.0 - _k(0.9, 0.95))
			w.aim = _k(0.1, 0.5) * (1.0 - _k(1.4, 1.9))
			w.heat += 0.5 * _k(0.2, 0.7) * (1.0 - _k(1.0, 1.6))
		"spit":
			w.pitch = 0.42 * _k(0.0, 0.5) * (1.0 - _k(1.6, 2.0))
			w.open = 0.62 * _k(0.1, 0.5) * (1.0 - _k(1.55, 1.75))
			w.heat += 0.4
		"breath":
			var sweep := smoothstep(0.85, 2.35, t) * 2.0 - 1.0
			w.yaw = _breath_dir * (0.85 * (sweep if t > 0.85 else -_k(0.2, 0.75)))
			w.pitch = 0.22 * _k(0.0, 0.6) * (1.0 - _k(0.7, 0.85)) - 0.12 * _k(0.75, 0.9) * (1.0 - _k(2.4, 2.8))
			w.open = 0.25 * _k(0.0, 0.3) + 0.75 * _k(0.7, 0.85) - _k(2.4, 2.65)
			w.puff = 0.7 * _k(0.0, 0.7) * (1.0 - _k(0.8, 1.6))
			w.heat += 0.9 * _k(0.2, 0.8) * (1.0 - _k(2.3, 2.8))
		"inhale":
			w.open = _k(0.05, 0.5) * (1.0 - _k(2.48, 2.56))
			w.puff = 0.1 + 0.55 * _k(0.5, 2.5) * (1.0 - _k(2.7, 3.2))
			w.pitch = 0.06 - 0.1 * _k(0.4, 0.8) * (1.0 - _k(2.5, 2.9))
			w.aim = _k(0.1, 0.5) * (1.0 - _k(2.6, 3.0))
			w.heat += 0.5 * _k(0.4, 1.2) * (1.0 - _k(2.5, 3.0))
		"charge":
			var run := _k(0.85, 0.95) * (1.0 - _k(2.0, 2.2))
			w.pitch = -0.10 * _k(0.1, 0.6) * (1.0 - _k(2.0, 2.3)) + 0.22 * _k(2.05, 2.15) * (1.0 - _k(2.2, 2.6))
			w.aim = _k(0.1, 0.5) * (1.0 - _k(2.1, 2.5))
			w.tail = sin(t * 26.0) * 0.35 * _k(0.1, 0.3) * (1.0 - run) * (1.0 - _k(2.0, 2.1))
			w.open = 0.3 * run
			w.heat += 0.8 * _k(0.2, 0.8) * (1.0 - _k(2.1, 2.6))
		"tail":
			w.tail = _breath_dir * (-1.0 * _k(0.0, 0.32) + 2.3 * _k(0.42, 0.68) - 1.3 * _k(0.85, 1.3))
			w.yaw = -w.tail * 0.35
		"erupt":
			w.pitch = -0.12 * _k(0.0, 0.8) + 0.45 * _k(0.95, 1.05) * (1.0 - _k(2.2, 2.7))
			w.puff = 0.95 * _k(0.0, 0.9) * (1.0 - _k(1.0, 2.2)) + (sin(t * 55.0) * 0.08 if t > 0.4 and t < 1.0 else 0.0)
			w.heat += 1.0 * _k(0.1, 0.9) * (1.0 - _k(2.1, 2.7))
			w.open = 0.5 * _k(0.95, 1.05) * (1.0 - _k(2.2, 2.6))
		"roar":
			w.pitch = -0.15 * _k(0.0, 0.3) + 0.40 * _k(0.3, 0.5) * (1.0 - _k(1.5, 1.85))
			w.open = _k(0.35, 0.48) * (1.0 - _k(1.5, 1.7))
			w.yaw += sin(t * 38.0) * 0.06 * _k(0.4, 0.5) * (1.0 - _k(1.3, 1.5))
			w.heat += 0.9 * _k(0.3, 0.5)
		"daze":
			var down := _k(0.0, 0.25) * (1.0 - _k(3.3, 3.7))
			w.droop = down
			w.open = 0.95 * _k(0.1, 0.4) * (1.0 - _k(3.4, 3.7))
			w.pitch = -0.13 * down
			w.yaw = sin(t * 2.6) * 0.12 * down
			w.heat = -0.75 * down
			w.puff = -0.25 * down
		"die":
			w.droop = _k(0.0, 0.5) * (1.0 - _k(1.6, 2.4))
			w.open = 0.5 + 0.5 * sin(t * 13.0) * _k(0.3, 1.0)
			w.pitch = 0.5 * _k(1.4, 2.6)
			w.puff = 1.5 * pow(clampf(t / 2.7, 0.0, 1.0), 2.0) + sin(t * 40.0) * 0.12
			w.heat = 1.6 * _k(0.3, 2.6)
	w.pitch += 0.10 * _flinch
	if mode == Mode.SHOW:
		w.merge(show, true)
	return w

func _animate(delta: float) -> void:
	var w := _want()
	var fast := 26.0 if move in ["bite", "slam", "tail", "erupt", "inhale"] else 11.0
	var k := 1.0 - exp(-fast * delta)
	for j: String in _pose:
		_pose[j] = lerpf(_pose[j], w[j], k)
	var pace := velocity.length() if mode != Mode.SHOW else _speed
	_crawl = lerpf(_crawl, clampf(pace / 5.0, 0.12, 1.25), 1.0 - exp(-6.0 * delta))
	_stride += delta * (2.0 + pace * 1.25)
	look.set_param("head_turn", Vector2(_pose.yaw, _pose.pitch))
	look.set_param("tail_turn", _pose.tail)
	look.set_param("crawl", _crawl)
	look.set_param("crawl_at", _stride)
	var puff: float = _pose.puff
	if _gulp >= 0.0:
		_gulp += delta
		puff += 0.35 * sin(clampf(_gulp / 0.3, 0.0, 1.0) * PI)
		if _gulp > 0.3:
			_gulp = -1.0
	look.set_param("puff", puff)
	look.set_param("heat", _pose.heat)
	# The two halves of the door swing on hinges: over a halfway shape, then open.
	var o := clampf(_pose.open, 0.0, 1.0)
	for m: MeshInstance3D in [_top, _low]:
		m.set("blend_shapes/Half", o * 2.0 if o < 0.5 else 2.0 - o * 2.0)
		m.set("blend_shapes/Open", 0.0 if o < 0.5 else o * 2.0 - 1.0)
	_eyes.set("blend_shapes/Droop", _pose.droop)
	_eyes.set("blend_shapes/Aim", _pose.aim * (1.0 - _pose.droop))
	_glow.global_position = mouth() + mouth_way() * 1.4
	_glow.light_energy = 1.4 + o * 3.4 + _pose.heat * 1.6 + sin(_clock * 23.0) * 0.25
	var spots: Array = CHIMNEYS if _shell.visible else HUMP
	for i in 3:
		_smoke[i].global_position = point(spots[i])
		_smoke[i].emitting = move != "die"

func _set_sounds(on: bool) -> void:
	if _rumble:
		_rumble.playing = on
