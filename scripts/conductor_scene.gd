class_name ConductorScene
extends RefCounted
## Everything around the fight with the Conductor: he asks for a ticket, he loses
## his temper at half health, and what happens if you lose.

const NAME := "The Conductor"

## Bare hand held out, palm up.
const ASK := {"hips": Vector3(0, -2.0, 0.2), "body": Vector3(-1.10, 0.10, 0), "neck": Vector3(0.36, 0, 0), "head": Vector3(0.42, 0, 0.14), "handl_at": Vector3(-1.5, 1.2, -4.6), "handl": Vector3(-1.45, 0.25, PI), "claws": Vector3(-0.15, 0, 0),
	"armr": Vector3(-0.35, 0, 0.35), "footr": Vector3(0.2, 0, 0.7), "footl": Vector3(-0.2, 0, -0.9)}

static func _room(l: Level) -> BossFight:
	return l.get_node("Tender/Fight") as BossFight

static func _spawn(l: Level) -> Conductor:
	var b := (load("res://scenes/conductor.tscn") as PackedScene).instantiate() as Conductor
	l.add_child(b)
	b.arena = _room(l).global_position
	b.beaten.connect(func() -> void: _won(l))
	b.burning_up.connect(func() -> void: _burn(l, b))
	l.boss = b
	return b

static func _face(b: Conductor, at: Vector3) -> void:
	var to := at - b.global_position
	b.visual.rotation.y = atan2(-to.x, -to.z)

static func _put(p: Player, at: Vector3, look: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.facing = Vector3(look.x - at.x, 0, look.z - at.z).normalized()
	p.visual.rotation.y = atan2(-p.facing.x, -p.facing.z)
	p.reset_physics_interpolation()

## His words hang next to his face, big and slow.
static func _speak(b: Conductor, words: String, seconds := 1.6, off := Vector3(3.4, 0.6, 0), big := 1.0) -> void:
	var l := Label3D.new()
	l.text = words
	l.font = load(UIStyle.BRUSH)
	l.font_size = 96
	l.outline_size = 30
	l.pixel_size = 0.0105 * big
	l.modulate = UIStyle.GOLD
	l.outline_modulate = UIStyle.INK
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 5
	l.outline_render_priority = 4
	b.get_parent().add_child(l)
	l.global_position = b.model.joint("Head").global_position + off
	l.scale = Vector3.ONE * 0.4
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(seconds)
	tw.tween_property(l, "modulate:a", 0.0, 0.2)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.2)
	tw.tween_callback(l.queue_free)
	for i in mini(words.length() / 3, 6):
		Sfx.play("talk", 3.0, 0.42 + (i % 3) * 0.03)

## One of the three knocks before he shows himself: each one nearer than the last.
static func _stomp(l: Level, door: HeavyDoor, i: int) -> void:
	var sill := door.global_position
	Sfx.play("deer_stomp%d" % (i + 1), [-7.0, -3.0, 4.0][i], 1.0, 0.0)
	FX.shake([0.26, 0.46, 0.80][i])
	door.rattle([0.32, 0.62, 1.0][i])
	# Soot comes off the frame, and more every time.
	for q in [2, 5, 9][i]:
		FX.burst(sill + Vector3(randf_range(-6.0, 6.0), 11.0, 1.0), FX.SMOKE.lightened(0.12), 3, 1.6, 0.20 + 0.05 * i, FX.Shape.PUFF, -13.0)
	if i > 0:
		for q in 3 * i:
			FX.dust(sill + Vector3(randf_range(-5.0, 5.0), 0.1, 1.0), 3, 4.0)
	if i == 2:
		FX.sparks(sill + Vector3(0, 5.5, 0.6), Vector3.BACK, FX.GOLD, 14, 9.0, 80.0)
	# The lamps on this side give a little each time.
	for n: String in ["Lamp38", "Lamp39"]:
		var lamp := l.get_node_or_null("Tender/" + n) as OmniLight3D
		if lamp:
			var full: float = lamp.get_meta("full", lamp.light_energy)
			lamp.set_meta("full", full)
			var tw := lamp.create_tween()
			tw.tween_property(lamp, "light_energy", full * [0.5, 0.25, 0.05][i], 0.05)
			tw.tween_interval(0.05 + 0.08 * i)
			tw.tween_property(lamp, "light_energy", full * [0.75, 0.55, 0.38][i], 0.25)

static func _hush(l: Level, k: float) -> void:
	var train := TrainRide.find(l)
	if train:
		train.hush = k

static func _lamps_up(l: Level, seconds: float) -> void:
	for n: String in ["Lamp38", "Lamp39"]:
		var lamp := l.get_node_or_null("Tender/" + n) as OmniLight3D
		if lamp and lamp.has_meta("full"):
			lamp.create_tween().tween_property(lamp, "light_energy", lamp.get_meta("full"), seconds)

## A hoof lands in a scene. He weighs what the engine weighs.
static func _hoof(b: Conductor, at: Vector3, loud: float) -> void:
	Sfx.play_at("deer_hoof", at, loud, 0.94)
	FX.shake(0.34)
	FX.dust(at, 7, 5.0)
	FX.ring(at + Vector3.UP * 0.05, 1.7, FX.SMOKE.lightened(0.2), FX.SMOKE, 0.35)

## How far the door has been dragged after `t` seconds: a try, a pull, and the rest.
static func _dragged(t: float) -> float:
	return 0.17 * smoothstep(0.0, 1.05, t) + 0.35 * smoothstep(1.30, 3.35, t) + 0.48 * smoothstep(3.45, 6.20, t)

## Three knocks. Then the door is dragged open, slowly, and he's behind it: hooves
## first, up the coat, all the way to the antlers, as he creeps out under the beam.
static func _arrive(l: Level, sill: Vector3, stand: Vector3, near: Vector3) -> Conductor:
	var p := l.player
	var cam := p.camera_rig
	var door := l.get_node("Tender/Door") as HeavyDoor
	_hush(l, 1.0)
	cam.film(sill + Vector3(-1.6, 2.5, 21.0), sill + Vector3(0.0, 5.0, 0), 54.0)
	cam.film(sill + Vector3(-0.9, 2.0, 14.0), sill + Vector3(0.0, 4.9, 0), 54.0, 0.32)
	await l._pause(1.0)
	for i in 3:
		_stomp(l, door, i)
		await l._pause([1.20, 1.15, 1.10][i])
	Sfx.play("deer_snort", -4.0, 0.85, 0.0)
	FX.burst(sill + Vector3(0, 0.4, 0.7), FX.SMOKE.lightened(0.25), 8, 4.0, 0.5, FX.Shape.PUFF, 1.0)
	await l._pause(1.0)

	var b := _spawn(l)
	b.show = {}
	b.show_speed = 6.0
	b.global_position = sill + Vector3(0, 0, -5.2)
	_face(b, stand)
	b.reset_physics_interpolation()
	b.model.set_dark(0.80)
	b.model.strut = 1.05
	b.on_step = func(at: Vector3) -> void: _hoof(b, at, 3.0)
	# The firebox is open back there. It's all the light he gets.
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff8a3a")
	glow.light_energy = 3.6
	glow.omni_range = 15.0
	l.add_child(glow)
	glow.global_position = sill + Vector3(0, 5.5, -8.4)
	Sfx.play("door_grind", -6.0, 1.0, 0.0)
	FX.shake(0.4)

	const FEET := 2.3     # that long on his hooves
	const TOP := 6.7      # then up him, slowly, to the antlers
	const OUT := 9.8      # and all the way back
	var wide := stand + Vector3(-2.5, 1.1, 5.4)
	var t := 0.0
	while t < OUT:
		var d := l.get_physics_process_delta_time()
		var was := door.open
		t += d
		door.slide(_dragged(t), 1.0)
		if door.open > was and t < 6.2:
			FX.shake(d * 1.1)
			if fmod(t, 0.11) < d:
				var s := 1.0 if randf() < 0.5 else -1.0
				FX.sparks(door.edge(s, 0.05), Vector3(-s, 0.5, 0.4), FX.GOLD, 4, 7.0, 40.0)
			if fmod(t, 0.24) < d and (t < 0.8 or t > 2.4):
				FX.burst(sill + Vector3(randf_range(-1.0, 1.0) * (0.6 + 5.0 * door.open), randf_range(0.1, 1.2), -1.2), FX.SMOKE.lightened(0.16), 3, 2.6, 0.55, FX.Shape.PUFF, 1.6)
		# Creeping: he puts his weight on a hoof, waits, and brings the next one up.
		var go := smoothstep(0.9, 1.3, t) * (0.80 + 0.75 * smoothstep(6.2, 7.6, t) + 0.9 * smoothstep(8.4, 9.8, t))
		b.show_pace = go * (0.72 + 0.56 * absf(sin(b.model.stride())))
		b.model.strut = lerpf(1.05, 1.5, smoothstep(7.6, 9.4, t))
		b.global_position.z += b.show_pace * d
		var out := b.global_position.z - sill.z
		# Under the beam, antlers first. Then he straightens up, and up.
		var low := smoothstep(-5.4, -3.6, out) * (1.0 - smoothstep(-0.2, 2.2, out))
		var pose := {"hips": Vector3(0, -0.35 - 1.05 * low, 0.1 * low), "body": Vector3(-0.22 - 0.42 * low, 0.10 * low, 0), "neck": Vector3(-0.38 + 0.10 * low, 0, 0), "head": Vector3(0.22 + 0.22 * low, 0, 0.05 + 0.30 * smoothstep(5.4, 6.3, t) * (1.0 - smoothstep(7.6, 8.6, t))),
			"claws": Vector3(-0.16, 0, 0)}
		# One hand on the door: this is who's opening it.
		if t > 2.2 and out < -0.4:
			pose["handl_at"] = b.visual.to_local(door.edge(1.0, 5.3)) + Vector3(0.10, 0, -0.35)
			pose["handl"] = Vector3(1.75, 0.55, 0)
			pose["claws"] = Vector3(0.55, 0, 0)
		b.show = pose
		b.model.set_dark(lerpf(0.80, 0.0, smoothstep(1.0, 8.6, t)))
		glow.light_energy = 3.6 - 3.6 * smoothstep(7.2, OUT, t)
		var up := smoothstep(FEET, TOP - 0.3, t)
		var head := b.model.joint("Head").global_position
		var eye := sill + Vector3(-0.9 + 0.1 * up, 0.5 + 5.2 * up, 2.7 + 5.6 * up)
		var look := Vector3(sill.x, sill.y + lerpf(0.85, head.y - sill.y + 2.0, up), lerpf(sill.z - 3.0, head.z, up))
		var back := smoothstep(TOP, OUT, t)
		eye = eye.lerp(wide, back)
		look = look.lerp(b.global_position + Vector3(0.3, 4.4, 0), back)
		cam.film(eye, look, lerpf(lerpf(46.0, 50.0, up), 56.0, back), 0.0 if t <= d * 1.5 else 12.0)
		await l.tick()
	glow.queue_free()
	_lamps_up(l, 2.5)
	var clear := [false]
	_speak(b, "Tickets...", 1.5, Vector3(0, 6.0, 0), 2.6)
	Sfx.play("signal_bell", -2.0, 0.6)
	await _stride(l, b, near + Vector3(0, 0, -5.2), 2.9, func(k: float) -> void:
		if not clear[0] and b.global_position.z - sill.z > 4.0:
			# All of him is in. So is everybody else.
			clear[0] = true
			door.slam_shut(l, 0.5)
			_hush(l, 0.0)
		cam.film(wide + Vector3(0.25 * k, 0, -0.5 * k), b.global_position + Vector3(0.3, 4.4, 0), 56.0, 5.0))
	# The last steps, from the floor.
	var beside := near + Vector3(6.6, 0.6, 2.4)
	cam.film(beside, b.global_position + Vector3(0, 2.6, 0.4), 60.0)
	await _stride(l, b, near, 2.9, func(k: float) -> void:
		cam.film(beside + Vector3(0, 0, 0.5 * k), b.global_position + Vector3(0, 2.6 + 0.9 * k, 0.4), 60.0, 6.0))
	b.on_step = Callable()
	return b

## He walks to `to`, one hoof after the other. `each` gets the seconds gone.
static func _stride(l: Level, b: Conductor, to: Vector3, speed: float, each: Callable) -> void:
	var clock := 0.0
	b.show = {}
	b.model.strut = 1.5
	while b.global_position.distance_to(to) > 0.05:
		var d := l.get_physics_process_delta_time()
		clock += d
		var left := b.global_position.distance_to(to)
		# He leans on every step, so he's never quite the same speed.
		b.show_pace = speed * (0.80 + 0.36 * absf(sin(b.model.stride()))) * clampf(left * 1.6 + 0.35, 0.0, 1.0)
		b.global_position = b.global_position.move_toward(to, b.show_pace * d)
		each.call(clock)
		await l.tick()
	b.show_pace = 0.0

static func enter(l: Level, room: BossFight) -> void:
	l._busy = true
	var p := l.player
	var cam := p.camera_rig
	var hud := l.get_node("HUD")
	# They meet at the front of the wagon, a few steps from his door.
	var mid := room.global_position + Vector3(0, 0, -20.0)
	p.held = true
	p.locked_on = null
	p.velocity = Vector3.ZERO
	hud.cutscene(true)
	l._fade_song(-50.0, 0.7)
	var sill := (l.get_node("Tender/Door") as Node3D).global_position
	var stand := mid + Vector3(0.0, 0.02, 14.0)
	_put(p, stand, sill)
	p.visual.stop_act()
	var near := mid + Vector3(0.0, 0, 4.4)
	var b := await _arrive(l, sill, stand, near)

	# He folds himself down until they're eye to eye, and holds out his hand.
	b.model.strut = 0.0
	b.show = ASK
	b.show_speed = 5.0
	cam.film(mid + Vector3(9.6, 1.9, 13.6), mid + Vector3(0.0, 3.4, 9.6), 50.0)
	Sfx.play("smoke_exhale", 0.0, 0.7)
	await l._pause(0.8)
	Sfx.play("signal_bell", 0.0, 0.8)
	_speak(b, "Ticket, please.", 1.5, Vector3(0, 3.2, 4.0), 1.0)
	await l._pause(1.7)
	# He hasn't got one.
	cam.film(stand + Vector3(-1.7, 1.5, -3.0), stand + Vector3(0.15, 1.35, 0), 46.0)
	p.visual.play("use")
	p._say("Uh...", 0.9)
	await l._pause(1.4)
	p.visual.stop_act()
	p._say("Do I look like I've got pockets?", 0.8, Vector3(0.0, 0.0, 0))
	await l._pause(1.6)

	# The smile stays where it is. The rest of him doesn't.
	var talk: Dictionary = ASK.duplicate()
	talk["head"] = Vector3(0.42, 0, 0.42)
	b.show = talk
	b.show_speed = 7.0
	b.model.face = 1
	cam.film(stand + Vector3(-1.5, 1.5, 1.4), b.model.joint("Head").global_position + Vector3(0.2, 0.7, 0), 54.0)
	await l._pause(0.45)
	b.model.face = 0
	await l._pause(0.5)
	b.model.face = 3
	_speak(b, "Then get off my train.", 1.1, Vector3(0.2, 2.9, 0.6), 0.85)
	await l._pause(1.5)
	b.show = ConductorMoves.PARTS.SNAP_IN
	b.show_speed = 16.0
	cam.film(stand + Vector3(-1.3, 0.9, 0.6), b.global_position + Vector3(-0.3, 4.4, 0), 60.0)
	await l._pause(0.3)
	for i in 2:
		b.model.jaws = -0.62
		Sfx.play("grate_clang", 2.0, 1.3)
		FX.sparks(b.jaws(), Vector3.UP, FX.GOLD, 8, 9.0, 70.0)
		await l._pause(0.13)
		b.model.jaws = 0.0
		await l._pause(0.15)
	b.model.jaws = 0.0

	# Up goes the punch, and his name.
	_put(p, stand + Vector3(0, 0, 1.5), mid)
	b.show = ConductorMoves.CLIPS.slam[0][2]
	b.show_speed = 11.0
	cam.film(stand + Vector3(-3.2, 0.7, 5.6), b.global_position + Vector3(0, 5.6, 0), 66.0)
	Sfx.play("whoosh", 3.0, 0.5)
	await l._pause(0.55)
	b.show = ConductorMoves.CLIPS.slam[1][2]
	b.show_speed = 30.0
	await l._pause(0.13)
	var hit := b.spot(Vector3(0.5, 0, -5.6))
	Sfx.play("slam", 6.0, 0.6)
	Sfx.play("wall_boom", 2.0, 1.1, 0.0)
	Sfx.play("train_whistle", 0.0, 0.7, 0.0)
	FX.slam(hit, 5.0, false)
	FX.ring(hit + Vector3.UP * 0.1, 12.0, FX.BONE, FX.SMOKE, 0.7)
	FX.dust(hit, 24, 11.0)
	FX.shake(1.0)
	# He's out from under it before it lands.
	p.velocity = Vector3.ZERO
	p.visual.flip(0.55, -1.0)
	hud.boss_title(NAME, "Nobody rides for free")
	var from := p.global_position
	var to := mid + Vector3(0, 0.02, 19.5)
	var k := 0.0
	while k < 1.0:
		k = minf(k + l.get_physics_process_delta_time() / 0.55, 1.0)
		p.global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 2.6
		await l.tick()
	_put(p, to, mid)
	Sfx.play("land", 1.0, 0.9)
	FX.dust(to, 6, 4.0)
	await l._pause(1.25)
	hud.end_title()
	b.show = {}
	b.show_speed = 6.0
	await l._pause(0.45)
	b.model.set_dark(0.0)
	cam.stop_film(0.0)
	hud.cutscene(false)
	hud.show_boss(b, NAME)
	p.held = false
	l._busy = false
	if l._song:
		l._song.play()
	l._fade_song(l.music_volume + 2.0, 0.3)
	b.fight()
	p._lock_onto(b)

## Half his health is gone, and so is his patience. The coat burns off him from the
## hooves up, the antlers catch, and he comes down on all fours.
static func _burn(l: Level, b: Conductor) -> void:
	l._busy = true
	l.set_meta("conductor_burning", true)
	var p := l.player
	var cam := p.camera_rig
	var hud := l.get_node("HUD")
	l.get_tree().call_group("boss_mess", "queue_free")
	p.held = true
	p.locked_on = null
	p.velocity = Vector3.ZERO
	p.attack = ""
	hud.cutscene(true)
	hud.hide_boss()
	FX.slowmo(0.25, 0.5, 0.2)
	Sfx.play("slag_roar", 2.0, 1.4)
	FX.shake(0.7)
	# Both of them clear of the sides, face to face.
	b.global_position = b.arena + Vector3(clampf(b.global_position.x - b.arena.x, -4.0, 4.0), 0, clampf(b.global_position.z - b.arena.z, -17.0, 17.0))
	var way := p.global_position - b.global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.5 else Vector3.BACK
	# Far enough back, on whichever side there's room.
	var stand := b.global_position + way * 12.0
	if absf(stand.x - b.arena.x) > 12.0 or absf(stand.z - b.arena.z) > 28.0:
		way = Vector3(0, 0, -signf(b.global_position.z - b.arena.z + 0.01))
		stand = b.global_position + way * 12.0
	_put(p, Vector3(stand.x, b.arena.y + 0.02, stand.z), b.global_position)
	p.visual.stop_act()
	_face(b, stand)
	b.model.reset_physics_interpolation()
	var side := way.cross(Vector3.UP)
	var at := b.global_position

	b.show = ConductorMoves.CLIPS.daze[0][2]
	b.show_speed = 14.0
	b.model.face = 2
	cam.film(at + way * 11.0 + side * 5.4 + Vector3(0, 1.5, 0), at + way * 1.0 + Vector3(0, 3.7, 0), 52.0)
	l._fade_song(-50.0, 0.6)
	await l._pause(0.95)
	_speak(b, "You're wrinkling... my coat.", 1.1, Vector3(0, 3.1, 0) + way * 1.0, 1.0)
	await l._pause(1.35)

	# Smoke at his hooves. Then the rest.
	Sfx.play("floor_quake", 4.0, 1.0, 0.0)
	Sfx.play("flame_breath", 2.0, 0.7)
	var rage := {"body": Vector3(-0.42, 0, 0), "neck": Vector3(-0.35, 0, 0), "head": Vector3(0.45, 0, 0), "arml": Vector3(0.5, 0, -0.9), "forel": Vector3(1.1, 0, 0.2), "claws": Vector3(0.7, 0, 0), "armr": Vector3(0.4, 0, 0.8), "forer": Vector3(0.9, 0, 0),
		"footr": Vector3(0.35, 0, 0.2), "footl": Vector3(-0.35, 0, -0.3)}
	b.show_speed = 9.0
	var t := 0.0
	var lit := false
	while t < 3.0:
		var d := l.get_physics_process_delta_time()
		t += d
		var y := lerpf(-0.6, ConductorModel.TALL + 0.6, pow(clampf(t / 2.45, 0.0, 1.0), 1.25))
		b.model.set_line(y)
		if y > 6.4:
			b.model.face = 3
		rage["body"] = Vector3(-0.42 + sin(t * 31.0) * 0.03, sin(t * 27.0) * 0.03, 0)
		rage["head"] = Vector3(0.05 + 0.45 * (1.0 - smoothstep(1.2, 2.0, t)), 0, sin(t * 37.0) * 0.06)
		rage["jaw"] = Vector3(-0.38 * smoothstep(1.0, 1.6, t), 0, 0)
		b.show = rage
		FX.shake(d * (0.9 + t))
		cam.film(at + way * (13.0 + t * 0.8) + side * (6.0 - t * 0.9) + Vector3(0, 1.4 + minf(y, 9.0) * 0.34, 0), at + Vector3(0, 2.2 + minf(y, 9.0) * 0.60, 0), 48.0)
		if fmod(t, 0.05) < d:
			var spot := at + Vector3(randf_range(-1.6, 1.6), clampf(y, 0.2, 11.0), randf_range(-1.0, 1.0)) + way * 0.6
			FX.burst(spot, [FX.GOLD, FX.EMBER, FX.RED].pick_random(), 5, 3.5, 0.34, FX.Shape.FLAME, 3.0)
			FX.burst(spot + Vector3.UP * 0.5, FX.SMOKE, 2, 2.0, 0.5, FX.Shape.PUFF, 2.0)
		if t > 2.3:
			if not lit:
				lit = true
				Sfx.play("ignite", 5.0, 0.7)
				Sfx.play("whoosh_blaze", 3.0, 0.8)
				FX.ring(at + Vector3.UP * 10.5, 7.0, FX.GOLD, FX.RED, 0.45, true)
			b.model.set_fire(minf(1.0, (t - 2.3) / 0.22) * (1.0 + 0.35 * exp(-pow(t - 2.45, 2.0) * 60.0)))
		await l.tick()
	b.burn_now()

	# Up, and down on all fours. And then everybody on the train hears it.
	b.show = {"hips": Vector3(0, 0.5, 0.2), "body": Vector3(-0.2, 0, 0), "handr_at": Vector3(2.6, 7.4, -1.8), "handr": Vector3(-1.4, 1.2, 0), "handl_at": Vector3(-2.6, 7.2, -1.8), "handl": Vector3(2.2, 0, 0), "head": Vector3(0.5, 0, 0), "neck": Vector3(0.2, 0, 0), "footr": Vector3(0.4, 0, 1.0), "footl": Vector3(-0.4, 0, 0.6)}
	b.show_speed = 15.0
	cam.film(at + way * 12.0 + side * 2.6 + Vector3(0, 1.5, 0), at + way * 2.0 + Vector3(0, 4.4, 0), 62.0)
	await l._pause(0.26)
	b.show = {}
	b.show_speed = 26.0
	await l._pause(0.16)
	Sfx.play("slam", 6.0, 0.6)
	FX.shake(1.0)
	FX.dust(at + way * 3.0, 24, 10.0)
	FX.ring(at + way * 2.8 + Vector3.UP * 0.1, 10.0, FX.EMBER, FX.WINE, 0.6)
	await l._pause(0.45)
	Sfx.play("slag_roar", 6.0, 1.1)
	Sfx.play("train_whistle", 0.0, 0.7, 0.0)
	b.show = ConductorMoves.CLIPS.roar[1][2]
	b.show_speed = 18.0
	hud.boss_title(NAME, "End of the line")
	cam.film(at + way * 10.4 + side * 1.6 + Vector3(0, 1.8, 0), at + way * 2.0 + Vector3(0, 4.5, 0), 66.0, 6.0)
	for i in 8:
		FX.shake(0.7)
		if i % 3 == 0:
			# Behind his head, so it doesn't hide the face he's making.
			FX.ring(b.mouth() - way * 3.0, 11.0, FX.GOLD, FX.RED, 0.5, true)
		await l._pause(0.17)
	b.show = {}
	b.show_speed = 7.0
	hud.end_title()
	await l._pause(0.4)
	cam.stop_film(atan2(way.x, way.z))
	hud.cutscene(false)
	hud.show_boss(b, NAME)
	hud._boss_shown = 0.5
	hud._boss_ghost = 0.5
	p.held = false
	l._busy = false
	if l._song:
		l._song.play()
	l._fade_song(l.music_volume + 3.0, 0.3)
	b.fight()
	b._wait = 1.4
	p._lock_onto(b)
	# Something was in that hat.
	var spot := p.global_position + way.rotated(Vector3.UP, 1.15) * 7.0 - b.arena
	spot = Vector3(clampf(spot.x, -11.0, 11.0), 0.0, clampf(spot.z, -27.0, 27.0))
	HealthDrop.throw(l, b.model.joint("Head").global_position + Vector3.UP * 2.0, b.arena + spot)
	hud.toast("Something fell out of his hat. Grab it!", 3.0)

## After dying: straight back into it. If he was already burning, he still is.
static func again(l: Level) -> void:
	l.get_node("HUD").hide_boss()
	l.boss.queue_free()
	for g: String in ["slag", "boss_mess"]:
		l.get_tree().call_group(g, "queue_free")
	var b := _spawn(l)
	var mid := b.arena
	b.global_position = mid + Vector3(0, 0, -11.0)
	b.visual.rotation.y = PI
	if l.get_meta("conductor_burning", false):
		b.burn_now()
		b.hp = b.max_hp / 2
	l.player.revive(mid + Vector3(0, 0.05, 13.0))
	l.player.facing = Vector3.FORWARD
	l.player.camera_rig.yaw = 0.0
	l.player.camera_rig.snap()
	l.get_node("HUD").show_boss(b, NAME)
	await l._pause(0.9)
	b.fight()
	l.player._lock_onto(b)

# --- The end of him ------------------------------------------------------------

## Out of breath, head down, one hand on the floor.
const SLUMP := {"hips": Vector3(0, -1.9, 1.5), "body": Vector3(-1.02, 0.12, 0.08), "neck": Vector3(0.05, 0, 0), "head": Vector3(0.20, 0.10, 0.16), "jaw": Vector3(-0.42, 0, 0), "earr": Vector3(0, 0.1, -0.6), "earl": Vector3(0, -0.1, 0.6), "handr_at": Vector3(2.1, 1.42, -3.0), "handl_at": Vector3(-1.9, 0.62, -2.6),
	"footr": Vector3(0.6, 0, 2.2), "footl": Vector3(-0.6, 0, 1.0)}
## Hit from every side at once.
const JERK := {"hips": Vector3(0, -0.7, 0.9), "body": Vector3(-0.55, 0, 0), "neck": Vector3(0.15, 0, 0), "head": Vector3(0.65, 0, 0), "jaw": Vector3(-0.70, 0, 0), "handr_at": Vector3(3.0, 5.2, -1.8), "handr": Vector3(-0.6, 1.2, 0), "handl_at": Vector3(-3.0, 5.4, -1.6), "handl": Vector3(1.6, 0.3, 0), "claws": Vector3(0.6, 0, 0),
	"footr": Vector3(0.5, 0, 1.4), "footl": Vector3(-0.5, 0, 0.6)}
## In the air, and not by choice.
const FLUNG := {"hips": Vector3(0, 0, 0), "body": Vector3(0.35, 0, 0), "neck": Vector3(0.25, 0, 0), "head": Vector3(0.55, 0, 0), "jaw": Vector3(-0.74, 0, 0), "earr": Vector3(0, -0.6, 0.3), "earl": Vector3(0, 0.6, -0.3), "armr": Vector3(1.9, 0, 0.8), "forer": Vector3(0.5, 0, 0), "arml": Vector3(2.1, 0, -0.7), "forel": Vector3(0.4, 0, 0), "claws": Vector3(0.7, 0, 0),
	"footr": Vector3(0.4, 1.5, -2.2), "footl": Vector3(-0.4, 1.0, -1.6), "heelr": Vector3(-0.7, 0, 0), "heell": Vector3(-0.7, 0, 0)}
## Hanging off the side by one hand.
const HANG := {"hips": Vector3(-0.15, 0, 0.3), "body": Vector3(0.12, 0.10, 0.14), "neck": Vector3(0.30, -0.30, 0), "head": Vector3(0.52, -0.45, 0.12), "jaw": Vector3(-0.30, 0, 0), "earr": Vector3(0, 0.1, -0.5), "earl": Vector3(0, -0.1, 0.5), "handr": Vector3(1.50, 0, 0), "arml": Vector3(0.5, 0, -0.5), "forel": Vector3(0.9, 0, 0), "claws": Vector3(0.4, 0, 0),
	"footr": Vector3(0.1, 0.5, -0.4), "footl": Vector3(-0.1, 0.0, 0.5), "heelr": Vector3(0.5, 0, 0), "heell": Vector3(0.7, 0, 0)}

## He stays exactly there for `seconds`, whatever gravity thinks.
static func _keep(l: Level, at: Vector3, seconds: float, each := Callable()) -> void:
	var p := l.player
	var t := 0.0
	while t < seconds:
		var d := l.get_physics_process_delta_time()
		t += d
		p.global_position = at
		p.velocity = Vector3.ZERO
		if each.is_valid():
			each.call(t, d)
		await l.tick()

static func _look_along(p: Player, way: Vector3) -> void:
	if Vector2(way.x, way.z).length() > 0.01:
		p.facing = Vector3(way.x, 0, way.z).normalized()
		p.visual.rotation.y = atan2(-p.facing.x, -p.facing.z)

## A cut that hasn't noticed it's a cut yet: a thin bright line right through him.
static func _scar(l: Level, from: Vector3, to: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.045, 0.045, from.distance_to(to))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.5, 1.36, 1.0)
	box.material = m
	mi.mesh = box
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("boss_mess")
	l.add_child(mi)
	mi.look_at_from_position((from + to) * 0.5, to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT)
	return mi

## The finishing move. He strikes himself on the floor of the wagon, goes through
## the Conductor from every side, and kicks what's left of him off the train.
static func _finish(l: Level) -> void:
	var b := l.boss as Conductor
	var p := l.player
	var cam := p.camera_rig
	var hud := l.get_node("HUD")
	var mid := b.arena
	l._busy = true
	p.held = true
	p.invuln = 0.0
	p.locked_on = null
	p.attack = ""
	p.velocity = Vector3.ZERO
	hud.hide_boss()
	hud.cutscene(true)
	l._fade_song(-50.0, 0.5)
	b.show = JERK
	b.show_speed = 16.0
	FX.slowmo(0.22, 0.6, 0.15)
	await l._pause(0.34)

	# Apart, face to face, across the wagon.
	var at := mid + Vector3(-4.6, 0, -4.0)
	var ready := mid + Vector3(6.6, 0.02, -4.0)
	b.global_position = at
	_face(b, ready)
	b.reset_physics_interpolation()
	b.show = SLUMP.duplicate()
	b.show_speed = 7.0
	_put(p, ready, at)
	p.visual.stop_act()
	p.set_flame(Player.Flame.EMBER, false)
	cam.film(ready + Vector3(3.6, 1.0, 1.9), at + Vector3(0.6, 3.0, 0), 50.0)
	cam.film(ready + Vector3(3.0, 0.9, 1.7), at + Vector3(0.6, 3.0, 0), 47.0, 0.9)
	Sfx.play("deer_bellow", -2.0, 0.92, 0.0)
	await _keep(l, ready, 1.45, func(t: float, d: float) -> void:
		b.model.set_fire(maxf(0.3, 1.0 + sin(t * 19.0) * 0.4))
		b.show["head"] = Vector3(0.20 + sin(t * 6.0) * 0.06, 0.10, 0.16 + sin(t * 4.0) * 0.08)
		if fmod(t, 0.22) < d:
			FX.burst(b.spot(Vector3(randf_range(-1.2, 1.2), randf_range(1.0, 4.0), randf_range(-3, 2))), FX.SMOKE, 3, 3.0, 0.45, FX.Shape.PUFF, 2.0))

	# Strike anywhere, it says on the box.
	p.visual.play("strike_ready")
	cam.film(ready + Vector3(-3.3, 0.62, 2.3), ready + Vector3(0.35, 0.95, 0), 42.0)
	cam.film(ready + Vector3(-2.7, 0.55, 2.0), ready + Vector3(0.35, 0.90, 0), 38.0, 1.6)
	Sfx.play("shink", -2.0, 0.8)
	await _keep(l, ready, 0.85)
	hud.boss_title("Strike anywhere", "")
	Sfx.play("scrape", 5.0, 1.0, 0.0)
	var goal := at + Vector3(5.4, 0.02, 0)
	var t := 0.0
	var lit := false
	const RUN := 0.62
	p.visual.stop_act()
	p.visual.dragging = true
	while t < RUN:
		var d := l.get_physics_process_delta_time()
		t += d
		var k := pow(minf(t / RUN, 1.0), 1.7)
		var was := p.global_position
		p.global_position = ready.lerp(goal, k)
		p.velocity = (p.global_position - was) / d
		_look_along(p, Vector3.LEFT)
		cam.film(p.global_position + Vector3(-1.9, 0.75, 4.4), p.global_position + Vector3(-0.7, 1.0, 0), 58.0, 14.0)
		var tip := p.global_position + Vector3(1.45, 0.06, 0)
		if fmod(t, 0.025) < d:
			FX.sparks(tip, Vector3(1.0, 0.55, 0), FX.GOLD, 5, 11.0, 26.0)
		if fmod(t, 0.05) < d:
			FX.burst(tip + Vector3(0.3, 0.15, 0), [FX.EMBER, FX.GOLD, FX.RED].pick_random(), 3, 2.4, 0.16 + 0.22 * k, FX.Shape.FLAME, 5.0)
		if k > 0.45 and not lit:
			lit = true
			p.set_flame(Player.Flame.BLAZE)
		await l.tick()

	p.visual.dragging = false

	# Through him, and through him, and through him.
	var heart := at + Vector3(0.6, 3.3, 0)
	var stops: Array[Vector3] = [Vector3(5.0, -3.2, 0), Vector3(-6.6, -2.2, 2.6), Vector3(5.4, 1.6, 2.2), Vector3(-5.2, 3.6, -3.4), Vector3(4.6, -2.4, 4.2), Vector3(-6.0, 0.8, 3.4), Vector3(1.4, 6.2, -2.0), Vector3(4.2, -3.28, 4.2)]
	var scars: Array[MeshInstance3D] = []
	cam.film(at + Vector3(8.6, 1.7, 9.4), heart + Vector3(0, -0.2, 0), 56.0)
	cam.film(at + Vector3(7.8, 1.6, 8.6), heart + Vector3(0, -0.2, 0), 52.0, 1.2)
	p.visual.play("strike_through")
	b.show = JERK.duplicate()
	b.show_speed = 26.0
	for i in stops.size() - 1:
		var from := heart + stops[i]
		var to := heart + stops[i + 1]
		var way := (to - from).normalized()
		_look_along(p, way)
		FX.ghost(p.visual, 0.30)
		t = 0.0
		while t < 0.060:
			t += l.get_physics_process_delta_time()
			p.global_position = from.lerp(to, minf(t / 0.060, 1.0))
			p.velocity = way * 40.0
			await l.tick()
		var line := Node3D.new()
		l.add_child(line)
		line.look_at_from_position(from, to, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT)
		FX.thrust(line, from.distance_to(to), 0.62, 2)
		line.create_tween().tween_callback(line.queue_free).set_delay(0.4)
		scars.append(_scar(l, from.lerp(to, 0.24), from.lerp(to, 0.80)))
		var hit := heart + Vector3(randf_range(-0.8, 0.8), randf_range(-0.8, 0.8), 1.0)
		FX.star(hit, 2.0 + 0.2 * i, FX.WHITE, FX.GOLD, 0.13)
		FX.sparks(hit, way, FX.GOLD, 12, 20.0, 50.0)
		FX.shake(0.30 + 0.05 * i)
		Sfx.play("whoosh_blaze", 0.0, 1.15 + 0.07 * i)
		Sfx.play("needle_hit", 1.0, 0.8 + 0.09 * i)
		b.model.flinch = 1.0
		b._flash_left = 0.05
		var twist := 0.45 * (1.0 if i % 2 == 0 else -1.0)
		b.show["body"] = Vector3(-0.55 + 0.2 * way.y, twist, twist * 0.3)
		b.show["head"] = Vector3(0.65, -twist * 0.8, twist * 0.6)
		b.tumble(Basis(Vector3.BACK, -twist * 0.10))
		await _keep(l, to, maxf(0.115 - i * 0.012, 0.05))
	var land := heart + stops[-1]
	hud.end_title()

	# Nothing. For a moment.
	_look_along(p, Vector3(1.0, 0, 0.75))
	p.visual.play("strike_done")
	Sfx.play("skid", 0.0, 1.1)
	FX.dust(land, 7, 5.0)
	b.show = JERK
	b.show_speed = 3.0
	cam.film(land + Vector3(3.1, 0.85, 2.0), land + Vector3(-0.5, 1.75, -0.4), 52.0)
	cam.film(land + Vector3(2.7, 0.80, 1.75), land + Vector3(-0.5, 1.70, -0.4), 50.0, 1.2)
	await _keep(l, land, 0.34)
	Sfx.play("shink", 3.0, 1.35, 0.0)
	FX.star(land + Vector3(0.2, 2.1, 0.3), 0.7, FX.WHITE, FX.GOLD, 0.14)
	await _keep(l, land, 0.42)

	# Then all of it at once. It takes him clean off the floor.
	for sc in scars:
		if is_instance_valid(sc):
			for q in 3:
				FX.burst(sc.to_global(Vector3(0, 0, randf_range(-3.0, 3.0))), [FX.GOLD, FX.EMBER, FX.RED][q], 8, 12.0, 0.42, FX.Shape.FLAME, 5.0)
			sc.queue_free()
	Sfx.play("ignite", 5.0, 0.7)
	Sfx.play("wall_boom", 3.0, 1.1, 0.0)
	Sfx.play("deer_bellow", -2.0, 1.25, 0.0)
	FX.star(heart, 8.0, FX.WHITE, FX.GOLD, 0.22)
	FX.ring(at + Vector3.UP * 0.1, 11.0, FX.GOLD, FX.RED, 0.6)
	Deaths._crown(at, 3.0, 8.0, 9.0, 0.5, 0.45, FX.EMBER, FX.RED, FX.GOLD)
	FX.shake(1.0)
	b.show = FLUNG
	b.show_speed = 16.0
	b.show_stand = true
	var eye := at + Vector3(7.6, 1.2, 9.6)
	cam.film(eye, heart + Vector3(0, 2.0, 0), 62.0)
	p.visual.stop_act()
	var top := at + Vector3(0, 6.6, 0)
	var from_ := land
	var meet := top + Vector3(6.4, 5.6, 0.4)
	const RISE := 0.62
	t = 0.0
	var gone := false
	while t < RISE:
		var d := l.get_physics_process_delta_time()
		t += d
		var k := 1.0 - pow(1.0 - minf(t / RISE, 1.0), 2.4)
		b.global_position = at.lerp(top, k)
		b.tumble(Basis(Vector3.RIGHT, 0.95 * k) * Basis(Vector3.BACK, 0.25 * k))
		var j := clampf((t - 0.10) / (RISE - 0.10), 0.0, 1.0)
		if j > 0.0 and not gone:
			gone = true
			p.visual.flip(RISE, -3.0)
			p.visual.kick_stretch(4.0)
			Sfx.play("double_jump", 3.0, 0.9)
			FX.ring(land, 3.0, FX.GOLD, FX.EMBER, 0.3)
		var was := p.global_position
		p.global_position = from_.lerp(meet, 1.0 - pow(1.0 - j, 1.7)) + Vector3.UP * sin(j * PI) * 1.4
		p.velocity = ((p.global_position - was) / d).limit_length(14.0)
		_look_along(p, Vector3.LEFT)
		if fmod(t, 0.03) < d and j > 0.0:
			FX.burst(p.global_position + Vector3.UP, [FX.GOLD, FX.EMBER, FX.RED].pick_random(), 3, 2.0, 0.30, FX.Shape.FLAME, 1.0)
		cam.film(eye + Vector3(0, 1.2 * k, 0), (b.global_position + Vector3.UP * 4.0).lerp(p.global_position, 0.45), 62.0, 10.0)
		await l.tick()

	# Hangs there. Both feet up.
	p.visual._flip = 0.0
	p.visual.play("dropkick")
	_look_along(p, Vector3.LEFT)
	cam.film(top + Vector3(7.9, 5.4, 5.2), top + Vector3(4.3, 6.7, 0), 58.0)
	cam.film(top + Vector3(5.8, 4.7, 5.9), top + Vector3(2.2, 5.9, 0), 58.0, 5.0)
	FX.slowmo(0.28, 0.42, 0.05)
	var chest := top + Vector3(2.0, 4.6, 0.1)
	t = 0.0
	while t < 0.21:
		t += l.get_physics_process_delta_time()
		var k := pow(minf(t / 0.21, 1.0), 2.2)
		p.global_position = meet.lerp(chest, k)
		p.velocity = Vector3(-8, 0, 0)
		b.tumble(Basis(Vector3.RIGHT, 0.95 + t * 0.6) * Basis(Vector3.BACK, 0.25))
		await l.tick()
	FX.end_slowmo()
	FX.hitstop(0.13)
	FX.star(chest + Vector3(-0.9, 0.6, 0.6), 7.0, FX.WHITE, FX.GOLD, 0.24)
	FX.ring(chest + Vector3(-0.6, 0.6, 0), 6.5, FX.WHITE, FX.EMBER, 0.24, true)
	FX.sparks(chest, Vector3.LEFT, FX.GOLD, 40, 34.0, 50.0)
	FX.burst(chest, FX.EMBER, 26, 16.0, 0.42, FX.Shape.FLAME, 0.0)
	FX.shake(1.0)
	Sfx.play("slam", 7.0, 0.55)
	Sfx.play("door_bang", 2.0, 1.2, 0.0)
	b.model.flinch = 1.0
	await _off(l, b, top, chest)

## Over the side with him. He gets one hand on the rim. It doesn't help.
static func _off(l: Level, b: Conductor, top: Vector3, chest: Vector3) -> void:
	var p := l.player
	var cam := p.camera_rig
	var mid := b.arena
	var rim := mid + Vector3(-14.6, 8.32, 0.8)
	var hang := mid + Vector3(-17.2, -0.10, -0.6)
	var t := 0.0
	const FLY := 0.62
	var side := top + Vector3(9.0, -1.0, 12.0)
	cam.film(side, top + Vector3(0, 4.5, 0), 60.0)
	while t < FLY:
		var d := l.get_physics_process_delta_time()
		t += d
		var k := minf(t / FLY, 1.0)
		b.global_position = top.lerp(hang + Vector3(-3.0, 1.0, 0), k) + Vector3.UP * sin(k * PI) * 2.6
		b.tumble(Basis(Vector3.RIGHT, 0.95 + k * 4.4) * Basis(Vector3.BACK, 0.25))
		p.global_position = chest + Vector3(0.8 * k, 0.6 * k - 2.2 * k * k, 0)
		p.velocity = Vector3.ZERO
		if fmod(t, 0.03) < d:
			FX.burst(b.global_position + Vector3.UP * 4.0, [FX.GOLD, FX.EMBER, FX.SMOKE].pick_random(), 4, 3.0, 0.5, FX.Shape.FLAME, 0.0)
		cam.film(side + Vector3(-3.0 * k, 0, 0), b.global_position + Vector3(0, 4.0, 0), 56.0, 9.0)
		await l.tick()
	b.visible = false

	# From here on he stands on things that aren't floors.
	var mask := p.collision_mask
	var layer := p.collision_layer
	p.collision_mask = 0
	p.collision_layer = 0
	var perch := rim + Vector3(-0.05, 0.03, 1.9)
	var drop := perch + Vector3(3.2, 7.0, 1.0)
	cam.film(rim + Vector3(4.4, 1.35, 4.6), rim + Vector3(0, 0.55, 0.4), 46.0)
	_put(p, drop, drop + Vector3(-1, 0, -1.0))
	await _keep(l, drop, 0.42)

	# CLANG.
	b.visible = true
	b.global_position = hang
	_face(b, hang + Vector3.RIGHT)
	b.tumble(Basis.IDENTITY)
	b.show_stand = true
	b.model.pose = ConductorModel.STAND.duplicate()
	var grip := func(low: float) -> void:
		b.global_position = hang + Vector3.DOWN * low
		var pose: Dictionary = b.show
		pose["handr_at"] = b.visual.to_local(rim + Vector3(-1.25, 0.62, 0))
		b.model.pose["handr_at"] = pose["handr_at"]
		b.model.pose["handr_at_on"] = 1.0
	b.show = HANG.duplicate()
	b.show_speed = 40.0
	# Not much fire left in him.
	b.model.set_fire(0.55)
	b.model.dim(0.9)
	b.reset_physics_interpolation()
	Sfx.play("grate_clang", 6.0, 0.6)
	Sfx.play("door_bang", -1.0, 1.4, 0.0)
	FX.shake(0.8)
	FX.sparks(rim + Vector3(0.4, 0.4, 0), Vector3(1, 0.6, 0), FX.GOLD, 26, 13.0, 60.0)
	FX.star(rim + Vector3(0.3, 0.6, 0.4), 1.8, FX.WHITE, FX.GOLD, 0.14)
	var swing := func(t_: float, _d: float) -> void:
		grip.call(0.55 * exp(-t_ * 5.0) * absf(sin(t_ * 11.0)))
		b.show["footr"] = Vector3(0.1, 0.5 + sin(t_ * 9.0) * 0.5, -0.4 + sin(t_ * 7.0) * 0.8)
		b.show["footl"] = Vector3(-0.1, 0.2 + sin(t_ * 9.0 + 2.0) * 0.5, 0.5 + sin(t_ * 7.0 + 2.5) * 0.8)
	await _keep(l, drop, 0.34, swing)
	b.show_speed = 14.0
	# And he comes down next to it.
	p.visual.flip(0.34, -1.0)
	t = 0.0
	while t < 0.34:
		var d := l.get_physics_process_delta_time()
		t += d
		swing.call(0.34 + t, d)
		var k := minf(t / 0.34, 1.0)
		p.global_position = drop.lerp(perch, k) + Vector3.UP * (1.0 - k * k) * 0.8 * k
		p.velocity = Vector3.DOWN * 6.0
		await l.tick()
	p.visual._flip = 0.0
	p.visual.play("perch")
	p.visual.kick_stretch(-4.0)
	p.set_flame(Player.Flame.FLAME, false)
	_look_along(p, Vector3(-1.0, 0, -0.9))
	Sfx.play("land", 2.0, 0.9)
	FX.dust(perch, 6, 4.0)
	await _keep(l, perch, 0.55, func(t_: float, d: float) -> void: swing.call(0.68 + t_, d))

	# Down there, a very long way up from the ground, a smile.
	b.model.face = 0
	cam.film(mid + Vector3(-20.3, 9.9, 8.2), mid + Vector3(-16.9, 6.9, 0.4), 58.0)
	cam.film(mid + Vector3(-20.0, 10.1, 7.2), mid + Vector3(-16.8, 7.1, 0.5), 55.0, 0.9)
	Sfx.play("signal_bell", -4.0, 0.7)
	_speak(b, "Ticket...?", 1.2, Vector3(-3.4, -1.5, 0.6), 0.85)
	await _keep(l, perch, 1.75, func(t_: float, d: float) -> void:
		swing.call(1.3 + t_, d)
		b.show["head"] = Vector3(0.52, -0.45, 0.12 + 0.24 * smoothstep(0.3, 0.6, t_)))

	# Up here, no ticket.
	_look_along(p, Vector3(-1.0, 0, -0.35))
	cam.film(perch + Vector3(-3.4, 0.05, 0.9), perch + Vector3(0, 1.22, 0.0), 53.0)
	cam.film(perch + Vector3(-3.0, 0.05, 0.8), perch + Vector3(0, 1.22, 0.0), 51.0, 0.8)
	await _keep(l, perch, 0.30, func(t_: float, d: float) -> void: swing.call(3.0 + t_, d))
	p._say("Get off my train.", 0.95, Vector3(0, -0.28, 0))
	await _keep(l, perch, 1.35, func(t_: float, d: float) -> void: swing.call(3.3 + t_, d))

	# One finger is enough.
	_look_along(p, Vector3(-0.25, 0, -1.0))
	p.visual.play("perch_flick")
	cam.film(rim + Vector3(3.7, 1.0, 1.3), rim + Vector3(-0.1, 0.80, 1.0), 48.0)
	await _keep(l, perch, 0.62, func(t_: float, d: float) -> void: swing.call(4.6 + t_, d))
	Sfx.play("flick", 6.0, 0.9)
	FX.star(rim + Vector3(0.35, 0.75, 0.95), 0.8, FX.WHITE, FX.GOLD, 0.13)
	b.model.face = 2
	var glove := b.slip_glove()
	await _gone(l, b, perch, hang)

	# Hops down, and that's that.
	var floor_ := mid + Vector3(-9.2, 0.02, 1.2)
	var flop := mid + Vector3(-10.6, 0.62, -1.0)
	b.leave()
	cam.film(floor_ + Vector3(4.6, 1.0, 2.6), floor_ + Vector3(-0.3, 1.5, -0.4), 50.0)
	_look_along(p, Vector3(1.0, 0, 0.5))
	p.visual.stop_act()
	p.visual.flip(0.5, -1.0)
	t = 0.0
	while t < 0.5:
		var d := l.get_physics_process_delta_time()
		t += d
		var k := minf(t / 0.5, 1.0)
		p.global_position = perch.lerp(floor_, k) + Vector3.UP * sin(k * PI) * 1.6
		p.velocity = Vector3.DOWN * 8.0 * k
		await l.tick()
	p.collision_mask = mask
	p.collision_layer = layer
	_put(p, floor_, floor_ + Vector3(1.0, 0, 0.5))
	p.set_flame(Player.Flame.FLAME, false)
	Sfx.play("land", 2.0, 0.9)
	FX.dust(floor_, 8, 5.0)
	p.visual.play("hero_land")
	_drop_glove(l, glove, flop)
	await l._pause(1.0)
	p.visual.play("twirl")
	cam.film(floor_ + Vector3(4.0, 0.9, 2.3), floor_ + Vector3(-0.3, 1.2, -0.4), 46.0, 1.4)
	await l._pause(1.7)
	p.visual.stop_act()
	p.facing = Vector3.BACK
	cam.stop_film(PI)
	p.held = false

	l.get_node("HUD").cutscene(false)

## The hand slides out, and the train goes on without him. He hits the ground at
## the speed the train is going.
static func _gone(l: Level, b: Conductor, perch: Vector3, hang: Vector3) -> void:
	var p := l.player
	var cam := p.camera_rig
	const MIDDLE := Vector3(0, 4.0, 0)
	b.show = FLUNG
	b.show_speed = 9.0
	b.model.set_fire(1.0)
	b.model.dim(1.6)
	Sfx.play("deer_fall", 0.0, 1.0, 0.0)
	Sfx.play("train_whistle", -3.0, 0.85, 0.0)
	var at := hang + MIDDLE
	var floor_y := b.arena.y - 6.0 + 1.7
	var v := Vector3(-2.2, 1.5, 1.0)
	var spin := 0.0
	var turn := Basis.IDENTITY
	var hits := 0
	var t := 0.0
	var eye := perch + Vector3(-1.4, 3.3, -6.2)
	_look_along(p, Vector3(-0.7, 0, -0.7))
	cam.film(eye, at + Vector3(0.6, 1.0, 2.0), 62.0)
	while t < 3.1:
		var d := l.get_physics_process_delta_time()
		t += d
		p.global_position = perch
		p.velocity = Vector3.ZERO
		if t > 0.55:
			# Watches him go.
			_look_along(p, p.facing.slerp(Vector3(-0.45, 0, 1.0).normalized(), 1.0 - exp(-9.0 * d)))
		v.y -= 26.0 * d
		v.z = move_toward(v.z, 9.0 if hits == 0 else 34.0, (12.0 if hits == 0 else 60.0) * d)
		at += v * d
		if at.y < floor_y:
			at.y = floor_y
			if v.y < -2.0:
				hits += 1
				v.y = [0.0, 12.5, 8.5, 5.0, 3.0][mini(hits, 4)]
				v.z = maxf(v.z, 20.0)
				spin = 11.0 + 2.0 * hits
				FX.dust(at + Vector3.DOWN * 1.2, 16, 12.0)
				FX.burst(at, FX.EMBER, 16, 13.0, 0.5, FX.Shape.FLAME, -6.0)
				FX.burst(at, FX.SMOKE.lightened(0.1), 10, 8.0, 0.9, FX.Shape.PUFF, 1.0)
				Sfx.play("slam", 3.0 - hits * 4.0, 0.7 + 0.1 * hits)
				Sfx.play("deer_stomp2", -3.0 - hits * 4.0, 1.1, 0.0)
				if hits == 1:
					FX.shake(0.5)
			else:
				v.y = 0.0
		spin = maxf(spin, 1.6 * minf(t * 2.0, 1.0))
		turn = Basis(Vector3.RIGHT, spin * d) * turn
		b.global_position = at - MIDDLE
		# Turned in the world, not the way he's facing.
		var seen := b.visual.basis
		b.tumble(seen.inverse() * turn * seen)
		if fmod(t, 0.05) < d:
			FX.burst(at, [FX.EMBER, FX.GOLD, FX.RED].pick_random(), 3, 4.0, 0.5, FX.Shape.FLAME, 2.0)
		cam.film(eye + Vector3(0, 0.3 * t, -0.2 * t), at.lerp(perch + Vector3(-3.0, 0.0, 14.0), 0.30 * smoothstep(0.4, 1.4, t)), 62.0 - 12.0 * smoothstep(1.0, 2.6, t), 9.0)
		await l.tick()
	# A long way back, something lights up the trees.
	FX.star(at, 9.0, FX.WHITE, FX.GOLD, 0.35)
	FX.ring(at, 9.0, FX.GOLD, FX.RED, 0.5, true)
	Sfx.play("wax_burst", -7.0, 0.6)
	b.visible = false
	await _keep(l, perch, 0.75)

## His glove lets go of the rim a bit later than he did, and lands inside.
static func _drop_glove(l: Level, glove: Node3D, to: Vector3) -> void:
	var from := glove.global_position
	var was := glove.global_basis.get_rotation_quaternion()
	var rest := Basis.from_euler(Vector3(1.45, 0.6, 0.0)).get_rotation_quaternion()
	var big := glove.global_basis.get_scale()
	var t := 0.0
	while t < 0.75:
		t += l.get_physics_process_delta_time()
		var k := minf(t / 0.75, 1.0)
		if not is_instance_valid(glove):
			return
		glove.global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 1.2
		glove.global_basis = Basis(was.slerp(rest, smoothstep(0.0, 1.0, k))).scaled(big)
		await l.tick()
	Sfx.play_at("wax_squish", to, 0.0, 0.6)
	Sfx.play_at("land", to, 2.0, 0.7)
	FX.dust(to + Vector3.DOWN * 0.5, 7, 4.0)
static func _won(l: Level) -> void:
	await _finish(l)
	l.player.heal(l.player.max_health)
	l._busy = false
	l.boss = null
	l._fade_song(l.music_volume, 2.0)
	_room(l).won()
