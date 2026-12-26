class_name ForemanScene
extends RefCounted
## How the Foreman gets into the fight: the last lamp is lit, the floor shakes,
## the back wall cracks and blows, the Matchstick flips clear of it, and he comes
## straight through the hole and eats the flame.

const FLOOR_Y := 40.0
const MIDDLE := Vector3(0, FLOOR_Y, -838)

static func _spawn(l: Level) -> Foreman:
	var b := l.boss_scene.instantiate() as Foreman
	l.add_child(b)
	b.arena = MIDDLE
	b.beaten.connect(l._boss_beaten)
	b.beaten.connect(func() -> void: _open(l))
	l.boss = b
	return b

## Shuts the way out for the fight.
static func _shut(l: Level) -> void:
	if l.has_node("BossGate"):
		return
	var g := Block.new()
	g.name = "BossGate"
	g.size = Vector3(10, 7, 0.8)
	g.color = Color("a03038")
	g.slippery = true
	l.add_child(g)
	g.global_position = Vector3(0, FLOOR_Y + 3.5, -812.6)
	Block.dress(g, preload("res://models/works/shutter.glb"), Vector3(0, -3.5, 0), 0.0, Vector3(1.25, 1, 1))

static func _open(l: Level) -> void:
	if l.has_node("BossGate"):
		l.get_node("BossGate").queue_free()

## After dying: straight back into the fight.
static func again(l: Level) -> void:
	l.get_node("HUD").hide_boss()
	l.boss.queue_free()
	l.get_tree().call_group("slag", "queue_free")
	var b := _spawn(l)
	b.global_position = MIDDLE + Vector3(0, 0, -11)
	b.visual.rotation.y = PI
	l.player.revive(MIDDLE + Vector3(0, 0.05, 13))
	l.player.facing = Vector3.FORWARD
	l.player.camera_rig.yaw = 0.0
	l.player.camera_rig.snap()
	l.get_node("HUD").show_boss(b, l.boss_name)
	await l._pause(0.9)
	b.fight()
	l.player._lock_onto(b)

static func enter(l: Level) -> void:
	l._busy = true
	var lamp := l.get_node(l.goal) as Candle
	var top := lamp.global_position + Vector3.UP * (lamp.height + 0.4)
	var p := l.player
	var cam := p.camera_rig
	var hud := l.get_node("HUD")
	var env: Environment = l.get_node("Environment").environment
	lamp.sealed = true
	lamp.locked_words = "He'd only eat it again"
	p.held = true
	p.locked_on = null
	p.velocity = Vector3.ZERO
	hud.cutscene(true)
	_shut(l)
	(l.get_node("Finale/HintGoal") as Label3D).visible = false

	# It works, for a moment.
	var tw := l.create_tween()
	tw.tween_method(l._set_light, l._light, 0.6, 0.5)
	cam.film(top + Vector3(-7, 0.6, 9), top + Vector3(0, -0.8, 0), 52.0)
	FX.ring(top, 5.0, FX.GOLD, FX.RED, 0.6, true)
	await l._pause(1.1)

	# The whole floor starts to shake. He turns to the wall and so does the camera,
	# and from here to the bang the camera doesn't move an inch.
	l._fade_song(-50.0, 0.8)
	Sfx.play("floor_quake", 5.0, 1.0, 0.0)
	Sfx.play("slam", 1.0, 0.7)
	var side := 1.0 if p.global_position.x > 0.0 else -1.0
	# He runs down off the step to see what that was.
	var spot := Vector3(side * 10.4, FLOOR_Y + 0.02, -858.2)
	var run_from := spot + (p.global_position - spot).limit_length(9.5)
	run_from.y = _floor(run_from)
	var run := maxf(run_from.distance_to(spot) / 12.0, 0.1)
	p.global_position = run_from
	p.reset_physics_interpolation()
	cam.film(Vector3(side * 13.2, FLOOR_Y + 1.3, -850.8), Vector3(side * 0.9, FLOOR_Y + 6.0, -874), 48.0)
	FX.shake(0.5)
	var crack := _cracks(l)
	var stage := 0
	var clock := 0.0
	while clock < 3.0:
		var d := l.get_physics_process_delta_time()
		clock += d
		FX.shake(0.03 + clock * 0.02)
		var going := clock < run
		p.global_position = run_from.lerp(spot, minf(clock / run, 1.0))
		p.global_position.y = _floor(p.global_position)
		p.velocity = (spot - run_from).normalized() * 12.0 if going else Vector3.ZERO
		p.facing = (spot - run_from).slide(Vector3.UP).normalized() if going and run > 0.12 else Vector3.FORWARD
		if fmod(clock, 0.13) < d:
			# Grit falls out of the ceiling, dust jumps off the floor.
			var at := Vector3(randf_range(-16, 16), 0, randf_range(-868, -852))
			FX.dust(at + Vector3.UP * FLOOR_Y, 3, 2.5 + clock)
			FX.burst(at + Vector3.UP * randf_range(56, 62), FX.SMOKE, 3, 2.0, 0.18, FX.Shape.PUFF, -26.0)
			var g := Deaths._gib(at + Vector3.UP * 66, Deaths._chunk(randf_range(0.15, 0.5)), Vector3(0, -4, 0))
			(g.get_child(0) as MeshInstance3D).material_override = Deaths._solid(Color("7a3b45"))
			g.bounces = 1
		# Three hits on the wall from the other side. Each one opens it more, and
		# knocks him lower on his knees.
		if stage < 3 and clock > [0.9, 1.6, 2.2][stage]:
			for m: MeshInstance3D in crack[stage]:
				m.visible = true
			stage += 1
			Sfx.play("slam", 1.0 + stage * 2.0, 0.6 - stage * 0.03)
			Sfx.play("grate_clang", -8.0 + stage * 2.0, 0.6)
			FX.shake(0.42 + stage * 0.08)
			p.visual.land(1.0)
			p.visual.kick_stretch(-2.0 - stage)
			for k in 6:
				FX.dust(Vector3(randf_range(-9, 9), randf_range(42, 53), -873), 4, 5.0)
			FX.sparks(Vector3(randf_range(-4, 4), 47, -873), Vector3.BACK, FX.GOLD, 14, 16.0, 60.0)
		await l.tick()

	# The wall goes. He goes the other way, right past the camera.
	_bust(l, crack)
	l._set_dark(l.BOSS_DARK)
	await _leap(l, side)

	# Down on three points, everything that was a wall raining down behind him.
	await _land(l, Vector3(-2.5, FLOOR_Y + 0.02, -841))

	# What did that? Two eyes in the smoke.
	var b := _spawn(l)
	b.visual.rotation.y = PI
	b.global_position = Vector3(0, FLOOR_Y, -889)
	b.play("still")
	b.show = {"open": 0.0, "heat": 0.5, "aim": 1.0, "pitch": -0.05}
	cam.film(Vector3(-4.6, 40.8, -872.6), Vector3(-0.3, 43.9, -885), 58.0)
	cam.film(Vector3(-3.8, 40.8, -873.6), Vector3(-0.3, 43.9, -885), 54.0, 1.0)
	for i in 7:
		FX.burst(Vector3(-6.0 + i * 2.0, randf_range(40.5, 42.5), -879.0), FX.SMOKE.lightened(0.05), 4, 3.0, 1.2, FX.Shape.PUFF, 1.5)
	Sfx.play("smoke_exhale", 2.0, 0.5)
	await l._pause(0.45)
	b.show = {"open": 1.0, "heat": 1.5, "aim": 1.0, "pitch": 0.10}
	Sfx.play("grate_clang", 1.0, 0.7)
	await l._pause(0.35)

	# Boom. Through it at full speed, then he skids up to the lamp.
	Sfx.play("slag_roar", 5.0, 0.9)
	cam.film(Vector3(-11.0, 41.6, -857.0), Vector3(-0.5, 44.8, -873), 74.0)
	var slow := 0.0
	var through := false
	var z := -889.0
	while z < -870.55:
		var d := l.get_physics_process_delta_time()
		slow += d
		if through:
			Engine.time_scale = move_toward(Engine.time_scale, 1.0, d * 5.0)
		var pace := minf(38.0, 1.0 + (-870.5 - z) * 5.5)
		z = minf(z + pace * d, -870.5)
		if z > -870.6:
			z = -870.5
		if z > -882.5 and not through:
			# His nose is where the wall used to be.
			through = true
			Engine.time_scale = 0.3
			_boom()
		b.global_position = Vector3(0, _height(Vector3(0, 0, z)), z)
		b._speed = pace
		_miss(cam, d)
		if fmod(slow, 0.05) < d:
			FX.dust(Vector3(randf_range(-5, 5), FLOOR_Y + 0.2, z + 5.0), 5, 9.0)
			FX.sparks(Vector3([-4.6, 4.6].pick_random(), FLOOR_Y + 0.2, z + 3.0), Vector3(0, 0.7, 1), FX.GOLD, 8, 15.0, 40.0)
			FX.shake(0.18)
		await l.tick()
	Engine.time_scale = 1.0
	b._speed = 0.0
	b.show = {"open": 0.0, "heat": 0.5, "pitch": -0.10}
	Sfx.play("grate_clang", 3.0, 0.8)
	FX.shake(0.5)
	clock = 0.0
	while clock < 0.7:
		var d := l.get_physics_process_delta_time()
		clock += d
		_miss(cam, d)
		await l.tick()

	# Face to face with the lamp.
	cam.film(top + Vector3(-8.5, 1.6, 4.5), top + Vector3(0.6, -0.4, -3.0), 54.0, 3.2)
	b.show = {"aim": 1.0, "open": 0.0, "heat": 0.2}
	await l._pause(0.7)
	b.show = {"aim": 1.0, "open": 0.12, "pitch": 0.08}
	Sfx.play("smoke_exhale", -2.0, 0.6)
	await l._pause(0.5)

	# Deep breath. The flame goes with it.
	b.show = {"aim": 1.0, "open": 1.0, "heat": 0.7, "puff": 0.25, "pitch": 0.12}
	Sfx.play("grate_clang", -4.0, 0.7)
	await l._pause(0.4)
	Sfx.play("gust", 6.0, 0.8)
	clock = 0.0
	var out := false
	while clock < 1.35:
		var d := l.get_physics_process_delta_time()
		clock += d
		b.show.puff = 0.25 + clock * 0.55
		FX.shake(0.05)
		if fmod(clock, 0.035) < d:
			_ember(l, top + Vector3(randf_range(-0.4, 0.4), randf_range(-0.2, 0.9), randf_range(-0.4, 0.4)), b)
		if clock > 0.85 and not out:
			out = true
			lamp.put_out()
			Sfx.play("fizzle", 3.0, 0.7)
			tw = l.create_tween().set_parallel()
			tw.tween_method(l._set_light, l._light, 0.0, 0.25)
			tw.tween_property(l.get_node("Sun"), "light_energy", 0.35, 0.3)
			tw.tween_property(env, "ambient_light_energy", env.ambient_light_energy * 0.8, 0.3)
		await l.tick()
	b.show = {"aim": 0.6, "open": 0.0, "heat": 0.9, "puff": 0.7}
	Sfx.play("grate_clang", 5.0)
	FX.shake(0.5)
	FX.sparks(b.mouth(), b.mouth_way(), FX.GOLD, 26, 15.0, 70.0)
	await l._pause(0.45)
	# Down it goes.
	b.show = {"open": 0.0, "heat": 0.6, "puff": 0.0, "pitch": 0.2}
	Sfx.play("wax_squish", 4.0, 0.45)
	await l._pause(0.6)

	# Then he notices who lit it.
	cam.film(Vector3(-3.4, 41.0, -837.5), Vector3(3.5, 44.0, -858), 62.0, 3.0)
	b.show = {"heat": 0.4}
	await _crawl(l, b, [Vector3(0, 0, -870.5), Vector3(7.8, 0, -867), Vector3(10.6, 0, -859), Vector3(5.0, 0, -848.5)], 13.0, Vector3(p.global_position.x, 0, p.global_position.z))
	b.play("roar")
	b.show = {"pitch": -0.12, "open": 0.0, "heat": 0.8}
	await l._pause(0.35)
	b.show = {"pitch": 0.20, "open": 1.0, "heat": 1.0, "puff": 0.2}
	cam.film(Vector3(-4.2, 42.3, -832.0), b.global_position + Vector3(-1.0, 3.6, 1.5), 60.0, 5.0)
	Sfx.play("slag_roar", 6.0, 0.9)
	FX.shake(0.9)
	hud.boss_title(l.boss_name, l.boss_words)
	for i in 8:
		if i % 3 == 0:
			FX.ring(b.mouth(), 13.0, FX.GOLD, FX.RED, 0.6, true)
		b.show.yaw = [0.10, -0.12][i % 2]
		FX.shake(0.5)
		for s in 2:
			FX.burst(b.mouth(), FX.EMBER, 7, 12.0, 0.28, FX.Shape.FLAME, 3.0)
		await l._pause(0.2)
	b.show = {"pitch": 0.0, "open": 0.1}
	await l._pause(0.45)
	hud.end_title()
	await l._pause(0.25)

	b.play("crawl")
	b.show = {}
	cam.stop_film(0.0)
	hud.cutscene(false)
	hud.show_boss(b, l.boss_name)
	hud.toast("Slash his lava lumps back at him", 3.4)
	p.held = false
	p.set_flame(maxi(p.flame, 1), false)
	l._busy = false
	if l._song:
		# Straight in where the beat starts.
		l._song.play(l.music.loop_offset if "loop_offset" in l.music else 0.0)
	l._fade_song(l.music_volume + 3.0, 0.3)
	b.fight()
	p._lock_onto(b)

const LEAP := 0.95

## A backflip off the step as the wall comes at him, twice over and out past the
## camera. The camera keeps looking at the wall.
static func _leap(l: Level, side: float) -> void:
	var p := l.player
	var v := p.visual
	var from := p.global_position
	var to := from + Vector3(side * 0.2, 0, 12.0)
	Engine.time_scale = 0.32
	# A piece of it is meant for him. It lands where he was.
	var fly := 0.40
	var start := Vector3(side * 6.0, 46.5, -872.5)
	var big := _bricks(1, 2.8)
	var g := Deaths._gib(start, big, Vector3.ZERO)
	g.velocity = (from + Vector3(0, 0.6, -0.4) - start) / fly + Vector3.UP * g.weight * fly * 0.5
	g.bounces = 2
	g.life = 4.0
	Sfx.play("jump", 1.0, 0.95)
	Sfx.play("whoosh", 3.0, 0.8)
	FX.dust(from, 12, 7.0)
	FX.ring(from + Vector3.UP * 0.05, 2.4, FX.GOLD, FX.EMBER, 0.3)
	v.kick_stretch(3.0)
	v.flip(LEAP, -2.0)
	var t := 0.0
	var hit := false
	var lit := false
	while t < LEAP * 0.62:
		var d := l.get_physics_process_delta_time()
		t += d
		# Hangs in front of the blast, then snaps past.
		Engine.time_scale = lerpf(0.32, 1.0, smoothstep(0.18, 0.52, t))
		_fly(p, from, to, 2.2, t / LEAP, d, 1.25)
		_miss(p.camera_rig, d)
		if fmod(t, 0.07) < d:
			FX.burst(p.head.global_position, [FX.GOLD, FX.EMBER].pick_random(), 2, 1.5, 0.20, FX.Shape.FLAME, 2.0)
		if t > 0.10 and not lit:
			# Keeps the hole bright behind him while he turns.
			lit = true
			FX.star(Vector3(side * 2.5, 45.0, -872.5), 10.0, FX.WHITE, FX.GOLD, 0.34)
		if t > fly and not hit:
			hit = true
			Sfx.play("slam", 3.0, 0.8)
			FX.shake(0.5)
			FX.dust(from, 14, 8.0)
			FX.ring(from + Vector3.UP * 0.1, 4.0, FX.BONE, FX.SMOKE, 0.4)
		await l.tick()
	Engine.time_scale = 1.0
	# Out of the picture. The wall gets one more moment.
	v.visible = false
	t = 0.0
	while t < 0.30:
		var d := l.get_physics_process_delta_time()
		t += d
		_miss(p.camera_rig, d)
		await l.tick()
	v.visible = true

## Bits of wall go round the camera, not into it.
static func _miss(cam: Node3D, d: float) -> void:
	for c in FX.get_children():
		if not c is Gib:
			continue
		var g := c as Gib
		var off := g.global_position - cam.global_position
		if off.length() < 2.4:
			g.queue_free()
		elif off.length() < 8.0:
			g.velocity += off.slide(cam.global_basis.z).normalized() * 90.0 * d

static func _fly(p: Player, from: Vector3, to: Vector3, high: float, k: float, d: float, late := 1.0) -> void:
	var was := p.global_position
	k = minf(k, 1.0)
	# Leaves fast, hangs at the top, drops in hard.
	var h := high * (1.0 - pow(absf(2.0 * k - 1.0), 2.2))
	p.global_position = from.lerp(to, pow(k, late)) + Vector3.UP * h
	p.velocity = Vector3(0, clampf((p.global_position.y - was.y) / maxf(d, 0.001), -12.0, 12.0), 0)

## The end of the flip, seen from the floor: drops into the picture and sticks it.
static func _land(l: Level, to: Vector3) -> void:
	var p := l.player
	var cam := p.camera_rig
	var v := p.visual
	var from := Vector3(to.x, to.y, to.z - 13.0)
	var t := LEAP * 0.74
	_fly(p, from, to, 5.0, t / LEAP, 0.01)
	p.reset_physics_interpolation()
	v.flip(LEAP, -2.0)
	v._flip = 1.0 - t / LEAP
	cam.film(to + Vector3(1.5, 0.36, -3.3), to + Vector3(0.05, 0.86, 0.0), 50.0)
	# A clean picture: none of the big lumps in it.
	for c in FX.get_children():
		if c is Gib:
			c.queue_free()
	# What's left of the blast, warm on his face.
	var glow := OmniLight3D.new()
	glow.light_color = FX.EMBER
	glow.light_energy = 5.0
	glow.omni_range = 16.0
	l.add_child(glow)
	glow.global_position = to + Vector3(-3.0, 3.0, -6.0)
	var tw := glow.create_tween()
	tw.tween_property(glow, "light_energy", 0.0, 1.9)
	tw.tween_callback(glow.queue_free)
	# Bits of wall come bouncing past.
	for i in 14:
		var piece := _bricks(i, randf_range(0.25, 0.75))
		var at := to + Vector3([-1.0, 1.0][i % 2] * randf_range(2.0, 7.5), randf_range(2.0, 8.0), randf_range(1.0, 5.0))
		var g := Deaths._gib(at, piece, Vector3(randf_range(-2, 2), randf_range(-6, 1), randf_range(4, 11)))
		g.bounces = 3
		g.life = 3.0
	while t < LEAP:
		var d := l.get_physics_process_delta_time()
		t += d
		_fly(p, from, to, 5.0, t / LEAP, d)
		await l.tick()
	p.global_position = to
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	v._flip = 0.0
	v.play("hero_land")
	v.kick_stretch(-6.0)
	Sfx.play("slam", 3.0, 1.1)
	Sfx.play("land", 3.0, 0.8)
	Sfx.play("shink", -6.0, 1.3)
	FX.ring(to + Vector3.UP * 0.08, 4.2, FX.BONE, FX.SMOKE, 0.42)
	FX.dust(to + Vector3(0, 0, 0.8), 9, 7.0)
	FX.star(to + Vector3(0, 0.15, -0.6), 1.3, FX.WHITE, FX.GOLD, 0.14)
	FX.shake(0.45)
	cam.film(to + Vector3(1.15, 0.45, -2.75), to + Vector3(0.05, 0.88, 0.0), 46.0, 1.4)
	var clock := 0.0
	while clock < 1.25:
		var d := l.get_physics_process_delta_time()
		clock += d
		# The smoke catches up with him.
		if fmod(clock, 0.12) < d:
			FX.burst(to + Vector3(randf_range(-5, 5), 0.3, randf_range(2.0, 5.0)), FX.SMOKE.lightened(0.08), 3, 3.0, 0.5, FX.Shape.PUFF, 0.6)
			FX.burst(to + Vector3(randf_range(-4, 4), randf_range(2, 4), randf_range(0.5, 4)), FX.EMBER, 1, 1.5, 0.12, FX.Shape.FLAME, -1.5)
		await l.tick()

## Three sets of glowing cracks on the wall, hidden until he hits it.
static func _cracks(l: Level) -> Array:
	var out := [[], [], []]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lava.gdshader")
	m.set_shader_parameter("heat", 1.4)
	for i in 11:
		var a := i / 11.0 * TAU + randf_range(-0.2, 0.2)
		var from := Vector2(cos(a), sin(a)) * randf_range(0.2, 0.9)
		for k in 3:
			a += [0.6, -0.75, 0.7][k] * (1.0 if i % 2 else -1.0)
			var to := from + Vector2(cos(a) * 1.35, sin(a)) * randf_range(1.6, 2.6)
			to = to.clamp(Vector2(-9.6, -6.6), Vector2(9.6, 7.0))
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.40 - k * 0.09, from.distance_to(to) + 0.15, 0.12)
			mi.mesh = b
			mi.material_override = m
			mi.visible = false
			l.add_child(mi)
			var mid := (from + to) * 0.5
			mi.global_position = Vector3(mid.x, 47.0 + mid.y, -873.3)
			mi.rotation.z = atan2(from.x - to.x, to.y - from.y)
			out[k].append(mi)
			from = to
	return out

## Boom.
static func _bust(l: Level, crack: Array) -> void:
	for set_ in crack:
		for m: Node in set_:
			m.queue_free()
	for n in ["Finale/BossWall", "Finale/OfficeDoor"]:
		var w := l.get_node(n) as Node3D
		w.visible = false
		(w.get_node("_Shape") as CollisionShape3D).set_deferred("disabled", true)
	Sfx.play("wall_boom", 6.0, 1.0, 0.0)
	FX.shake(1.0)
	var mid := Vector3(0, 46, -872)
	FX.star(mid, 11.0, FX.WHITE, FX.GOLD, 0.35)
	FX.ring(mid, 14.0, FX.GOLD, FX.RED, 0.6, true)
	FX.ring(Vector3(0, FLOOR_Y + 0.15, -871), 20.0, FX.BONE, FX.SMOKE, 0.9)
	for c: Array in [[FX.SMOKE.lightened(0.12), 60, 14.0, 1.1, FX.Shape.PUFF], [FX.EMBER, 50, 20.0, 0.45, FX.Shape.FLAME], [FX.GOLD, 30, 24.0, 0.35, FX.Shape.FLAME]]:
		FX.burst(mid, c[0], c[1], c[2], c[3], c[4], -3.0)
	# The wall itself, in lumps. Some come right at you.
	for i in 58:
		var at := Vector3(randf_range(-9, 9), randf_range(41, 54), -873)
		var size := randf_range(0.6, 2.6)
		var out := Vector3(at.x * 1.3 + randf_range(-4, 4), (at.y - 44.0) * 0.9 + randf_range(2, 11), randf_range(9, 34))
		var piece := _bricks(i, size)
		var g := Deaths._gib(at, piece, out)
		g.bounces = 2
		g.life = randf_range(3.0, 5.0)
		if size > 1.6:
			g.touched = func(hit: Vector3, _n: Vector3, _last: bool) -> void:
				Sfx.play_at("slam", hit, -8.0, randf_range(0.9, 1.3))
				FX.dust(hit, 5, 5.0)

## The second one: him, through what's left of it.
static func _boom() -> void:
	Sfx.play("wall_boom", 4.0, 1.15, 0.0)
	Sfx.play("slam", 5.0, 0.6)
	FX.shake(1.0)
	var mid := Vector3(0, 44.5, -873)
	FX.star(mid, 9.0, FX.WHITE, FX.GOLD, 0.25)
	FX.ring(mid, 13.0, FX.GOLD, FX.RED, 0.5, true)
	FX.ring(Vector3(0, FLOOR_Y + 0.15, -872), 17.0, FX.BONE, FX.SMOKE, 0.8)
	FX.burst(mid, FX.SMOKE.lightened(0.12), 34, 15.0, 1.0, FX.Shape.PUFF, -3.0)
	FX.burst(mid, FX.EMBER, 36, 20.0, 0.42, FX.Shape.FLAME, -3.0)
	for i in 24:
		var x: float = [-1.0, 1.0][i % 2] * randf_range(2.0, 8.0)
		var g := Deaths._gib(Vector3(x, randf_range(40.5, 49.0), -873), _bricks(i, randf_range(0.5, 1.9)), Vector3(x * 1.8, randf_range(4, 13), randf_range(10, 26)))
		g.bounces = 2
		g.life = randf_range(2.5, 4.0)

## A lump of wall: some bricks that still hold together.
static func _bricks(i: int, size: float) -> MeshInstance3D:
	var all: Array[PackedScene] = [preload("res://models/works/rubble_a.glb"), preload("res://models/works/rubble_b.glb"), preload("res://models/works/rubble_c.glb")]
	var model := all[i % all.size()].instantiate()
	var from := (model if model is MeshInstance3D else model.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
	var m := MeshInstance3D.new()
	m.mesh = from.mesh
	m.scale = Vector3.ONE * size * 0.8
	model.free()
	return m

## Bits of flame, pulled off the lamp and into his mouth.
static func _ember(l: Level, from: Vector3, b: Foreman) -> void:
	var m := Deaths._blob(randf_range(0.10, 0.24), [FX.GOLD, FX.EMBER, FX.RED].pick_random())
	l.add_child(m)
	m.global_position = from
	var way := Vector3(randf_range(-1, 1), randf_range(-0.6, 1.0), randf_range(-1, 1)) * 0.9
	var tw := m.create_tween()
	tw.tween_method(func(k: float) -> void:
		m.global_position = from.lerp(b.mouth() - b.mouth_way() * 1.5, k * k) + way * sin(k * PI)
		m.scale = Vector3(1, 1.0 + k * 1.5, 1) * (1.0 - k * 0.6), 0.0, 1.0, 0.42)
	tw.tween_callback(m.queue_free)

## Where the Matchstick's feet go: up on the step or down beside it.
static func _floor(at: Vector3) -> float:
	return FLOOR_Y + (1.22 if absf(at.x) < 9.1 and at.z > -870.1 and at.z < -854.9 else 0.02)

static func _height(at: Vector3) -> float:
	# The step the lamp stands on, with soft edges.
	var x := smoothstep(9.6, 7.6, absf(at.x))
	var z := smoothstep(-870.5, -867.5, at.z) * smoothstep(-854.0, -857.0, at.z)
	return FLOOR_Y + 1.2 * x * z

## Crawls along the points and ends up facing `look`.
static func _crawl(l: Level, b: Foreman, points: Array, speed: float, look: Vector3) -> void:
	var path := Curve3D.new()
	for i in points.size():
		var way: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		path.add_point(points[i], -way, way)
	var total := path.get_baked_length()
	var gone := 0.0
	var beat := 0.0
	b.play("crawl")
	while gone < total - 0.02:
		var d := l.get_physics_process_delta_time()
		var now := minf(speed, 1.2 + (total - gone) * 2.4)
		gone = minf(gone + now * d, total)
		var at := path.sample_baked(gone, true)
		var ahead := path.sample_baked(minf(gone + 1.5, total), true) - at
		var face := ahead if total - gone > 2.5 else look - at
		b.global_position = Vector3(at.x, _height(at), at.z)
		b.visual.rotation.y = rotate_toward(b.visual.rotation.y, atan2(-face.x, -face.z), (2.0 if total - gone > 2.5 else 3.0) * d)
		b._speed = now
		beat += d
		if beat > 0.42:
			beat = 0.0
			Sfx.play_at("wax_squish", b.global_position, 3.0, 0.5)
			FX.shake(0.16)
		await l.tick()
	# Finish the turn on the spot.
	var left := 0.6
	while left > 0.0:
		var d := l.get_physics_process_delta_time()
		left -= d
		var face := look - b.global_position
		b.visual.rotation.y = rotate_toward(b.visual.rotation.y, atan2(-face.x, -face.z), 3.0 * d)
		b._speed = 2.0
		await l.tick()
	b._speed = 0.0
