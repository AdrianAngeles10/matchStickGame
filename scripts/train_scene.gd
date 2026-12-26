class_name TrainScene
extends Node3D
## How level 3 opens: he drops off a bridge onto the last car, nearly comes off
## the back of it, hauls himself up and draws the needle. Also the stop at the end.

## Top of the roofs, and the rail across the back of the last car.
const ROOF := 13.0
const RAIL := Vector3(0, 13.45, 9.4)

const POSES := {
	"stand": {"Torso": Vector3(-0.12, 0.2, 0.03), "Head": Vector3(-0.35, -0.15, 0), "ArmL": Vector3(-0.3, 0, -0.35), "ForeL": Vector3(0.5, 0, 0), "ArmR": Vector3(-0.2, 0, 0.35), "ForeR": Vector3(0.6, 0, 0),
		"LegL": Vector3(0.25, 0, -0.16), "ShinL": Vector3(-0.3, 0, 0), "LegR": Vector3(-0.15, 0, 0.16), "ShinR": Vector3(-0.2, 0, 0), "drop": 0.04},
	"coil": {"Torso": Vector3(-1.05, 0.1, 0), "Head": Vector3(0.55, -0.1, 0), "ArmL": Vector3(-1.1, 0, -0.5), "ForeL": Vector3(0.4, 0, 0), "ArmR": Vector3(-1.1, 0, 0.5), "ForeR": Vector3(0.4, 0, 0),
		"LegL": Vector3(1.55, 0, -0.18), "ShinL": Vector3(-2.1, 0, 0), "LegR": Vector3(1.25, 0, 0.18), "ShinR": Vector3(-2.0, 0, 0), "drop": 0.42},
	"leap": {"Torso": Vector3(-0.25, 0.1, 0), "Head": Vector3(0.1, 0, 0), "ArmL": Vector3(0.6, 0, -2.0), "ForeL": Vector3(0.3, 0, 0), "ArmR": Vector3(-0.3, 0, 1.9), "ForeR": Vector3(0.3, 0, 0),
		"LegL": Vector3(1.25, 0, -0.2), "ShinL": Vector3(-1.5, 0, 0), "LegR": Vector3(-0.35, 0, 0.2), "ShinR": Vector3(-0.9, 0, 0), "drop": 0.0},
	"slide": {"Torso": Vector3(-1.20, 0.1, 0), "Head": Vector3(0.95, 0, 0), "ArmL": Vector3(1.55, 0, -0.5), "ForeL": Vector3(0.2, 0, 0), "ArmR": Vector3(1.45, 0, 0.5), "ForeR": Vector3(0.2, 0, 0),
		"LegL": Vector3(0.9, 0, -0.45), "ShinL": Vector3(-1.5, 0, 0), "LegR": Vector3(-0.6, 0, 0.35), "ShinR": Vector3(-0.4, 0, 0), "drop": 0.45},
	"hang": {"Torso": Vector3(0.16, 0, 0), "Head": Vector3(1.28, 0, 0), "ArmL": Vector3(2.95, 0, -0.10), "ForeL": Vector3(0.10, 0, 0), "ArmR": Vector3(2.95, 0, 0.10), "ForeR": Vector3(0.10, 0, 0),
		"LegL": Vector3(-0.10, 0, -0.12), "ShinL": Vector3(-0.25, 0, 0), "LegR": Vector3(0.05, 0, 0.12), "ShinR": Vector3(-0.35, 0, 0), "drop": 0.0},
	"kneel": {"Torso": Vector3(-0.85, 0, 0), "Head": Vector3(0.65, 0, 0), "ArmL": Vector3(1.2, 0, -0.3), "ForeL": Vector3(0.2, 0, 0), "ArmR": Vector3(0.7, 0, 0.3), "ForeR": Vector3(0.5, 0, 0),
		"LegL": Vector3(1.5, 0, -0.15), "ShinL": Vector3(-1.6, 0, 0), "LegR": Vector3(0.1, 0, 0.15), "ShinR": Vector3(-1.9, 0, 0), "drop": 0.42},
	"teeter": {"Torso": Vector3(-0.15, 0.1, 0.25), "Head": Vector3(0.1, 0, 0.2), "ArmL": Vector3(0.4, 0, -1.9), "ForeL": Vector3(0.2, 0, 0), "ArmR": Vector3(-0.4, 0, 1.2), "ForeR": Vector3(0.2, 0, 0),
		"LegL": Vector3(0.6, 0, -0.15), "ShinL": Vector3(-0.8, 0, 0), "LegR": Vector3(0.1, 0, 0.3), "ShinR": Vector3(-0.5, 0, 0), "drop": 0.12},
	"reach": {"Torso": Vector3(-0.05, 0.7, 0), "Head": Vector3(0.05, -0.6, 0), "ArmL": Vector3(0.5, 0, -0.9), "ForeL": Vector3(0.6, 0, 0), "ArmR": Vector3(2.75, 0, 0.35), "ForeR": Vector3(1.7, 0, 0),
		"LegL": Vector3(0.45, 0, -0.2), "ShinL": Vector3(-0.6, 0, 0), "LegR": Vector3(-0.1, 0, 0.2), "ShinR": Vector3(-0.4, 0, 0), "drop": 0.08},
	"drawn": {"Torso": Vector3(-0.25, -0.55, 0), "Head": Vector3(0.18, 0.5, 0), "ArmL": Vector3(-0.4, 0, -1.1), "ForeL": Vector3(0.5, 0, 0), "ArmR": Vector3(0.9, 0, 1.25), "ForeR": Vector3(0.05, 0, 0),
		"LegL": Vector3(0.8, 0, -0.22), "ShinL": Vector3(-0.9, 0, 0), "LegR": Vector3(-0.35, 0, 0.25), "ShinR": Vector3(-0.4, 0, 0), "drop": 0.14},
}

var level: Level
var train: TrainRide
var _him: Node3D
var _look: ToonLook
var _joint := {}
var _angle := {}
var _drop := 0.0
var _pose := "stand"
var _rate := 9.0
var _face := 0
var _hair: Node3D
var _hair_out := 0.35
var _hair_goal := 0.35
var _bridge: Node3D
var _left_behind := false
var _time := 0.0
var _hanging := false
var _grip := 1.0         ## 0: right hand has slipped off
var _pitch := 0.0
var _flap := 1.0
var _light: OmniLight3D

static func play(l: Level) -> void:
	var s := TrainScene.new()
	s.name = "Opening"
	s.level = l
	s.train = TrainRide.find(l)
	l.add_child(s)
	await s._run()
	s.queue_free()

func _build() -> void:
	_him = (load("res://models/matchstick.glb") as PackedScene).instantiate() as Node3D
	add_child(_him)
	_look = ToonLook.new(_him, 2.0)
	for j in MatchstickModel.JOINTS:
		_joint[j] = _him.find_child(j)
		_angle[j] = POSES.stand[j]
	(_him.find_child("Needle") as Node3D).visible = false
	(_him.find_child("Flame") as Node3D).visible = false
	# His flame, long as hair.
	_hair = Node3D.new()
	add_child(_hair)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 9:
		var tall := rng.randf_range(1.5, 2.7)
		var c := CylinderMesh.new()
		c.top_radius = 0.012
		c.bottom_radius = rng.randf_range(0.055, 0.115)
		c.height = tall
		c.radial_segments = 7
		c.rings = 18
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/flame_hair.gdshader")
		m.set_shader_parameter("tall", tall)
		m.set_shader_parameter("phase", rng.randf() * TAU)
		m.set_shader_parameter("whip", rng.randf_range(0.20, 0.40))
		m.set_shader_parameter("fade", rng.randf_range(-0.12, 0.10))
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 3.0
		var a := i / 9.0 * TAU
		mi.position = Vector3(cos(a) * 0.10, tall * 0.5 - 0.10, sin(a) * 0.09)
		mi.rotation = Vector3(sin(a) * 0.14, 0, -cos(a) * 0.14)
		_hair.add_child(mi)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffb060")
	_light.light_energy = 2.4
	_light.omni_range = 7.0
	add_child(_light)
	# A signal bridge. It belongs to the ground, so it rushes by.
	_bridge = Node3D.new()
	add_child(_bridge)
	Block.fit(_bridge, preload("res://models/train/signal_bridge.glb"))
	for x: float in [-5.0, 5.0]:
		var red := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.34
		s.height = 0.68
		red.mesh = s
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("ff5a3a") * 1.6
		red.material_override = m
		red.position = Vector3(x, 22.1, 1.32)
		_bridge.add_child(red)

func _process(delta: float) -> void:
	if _him == null:
		return
	_time += delta
	# The bridge stays where it is, and the train doesn't.
	if _left_behind and _bridge.visible:
		_bridge.position.z += train.speed * delta
		_bridge.visible = _bridge.position.z < 260.0
	var goal: Dictionary = POSES[_pose]
	var k := 1.0 - exp(-_rate * delta)
	for j in _joint:
		_angle[j] = (_angle[j] as Vector3).lerp(goal[j], k)
		(_joint[j] as Node3D).rotation = _angle[j]
	_drop = lerpf(_drop, goal.drop, k)
	if _hanging:
		_hang()
	_look.update(_face, delta)
	# The hair streams off the top of his head, wherever that points.
	_hair_out = lerpf(_hair_out, _hair_goal, 1.0 - exp(-5.0 * delta))
	var head := _joint.Head as Node3D
	var top := head.to_global(Vector3(0, 0.52, 0))
	var up := head.global_basis.y.normalized()
	var wind := (Vector3.BACK * _hair_out + up * (1.0 - _hair_out) + Vector3.UP * 0.12).normalized()
	var x := wind.cross(Vector3.UP).normalized()
	_hair.global_transform = Transform3D(Basis(x, wind, x.cross(wind)).scaled(Vector3.ONE * lerpf(0.45, 1.0, _hair_out)), top - wind * 0.12)
	_look.flame.set_shader_parameter("wind", (_joint.Head as Node3D).global_basis.inverse() * Vector3.BACK * _hair_out * 0.9)
	_light.global_position = top + Vector3(0, 0.3, 0.4)
	_light.light_energy = 2.4 * (1.0 + sin(_time * 23.0) * 0.12)

## Streaming out behind the rail, hands locked on it.
func _hang() -> void:
	var f := _flap
	(_joint.LegL as Node3D).rotation.x += sin(_time * 13.0) * 0.30 * f
	(_joint.LegR as Node3D).rotation.x += sin(_time * 13.0 + 2.2) * 0.30 * f
	(_joint.ShinL as Node3D).rotation.x += sin(_time * 13.0 - 1.0) * 0.35 * f - 0.1
	(_joint.ShinR as Node3D).rotation.x += sin(_time * 13.0 + 1.2) * 0.35 * f - 0.1
	(_joint.Torso as Node3D).rotation.x += sin(_time * 6.5) * 0.06 * f
	(_joint.Head as Node3D).rotation.z += sin(_time * 7.7) * 0.06 * f
	var loose := 1.0 - _grip
	(_joint.ArmR as Node3D).rotation += Vector3(-2.0 + sin(_time * 16.0) * 0.35, 0, 0.9) * loose
	_him.rotation = Vector3(_pitch + sin(_time * 5.1) * 0.07 * f, sin(_time * 2.7) * 0.10 * f - loose * 0.35, sin(_time * 3.3) * 0.12 * f + loose * 0.55)
	# Move him so that the hands meet the bar.
	var l := (_joint.ForeL as Node3D).to_global(Vector3(0, -0.40, 0))
	var r := (_joint.ForeR as Node3D).to_global(Vector3(0, -0.40, 0))
	var held := l.lerp(r, 0.5 * _grip)
	_him.global_position += RAIL + Vector3(lerpf(-0.17, 0.0, _grip), 0, 0) - held

func _film(from: Vector3, at: Vector3, lens := 60.0, rate := 0.0) -> void:
	level.player.camera_rig.film(from, at, lens, rate)

func _run() -> void:
	var p := level.player
	var hud := level.get_node("HUD")
	p.held = true
	p.visible = false
	p.set_flame(Player.Flame.EMBER, false)
	hud.cutscene(true)
	_build()
	var speed := train.speed

	# A bridge at night, the train going by underneath.
	var t := 0.0
	var z0 := -246.0
	var cut := ""
	_him.rotation.y = PI
	_hair_goal = 0.35
	train.whistle(-4.0)
	while true:
		var d := get_physics_process_delta_time()
		t += d
		var z := z0 + speed * t
		_bridge.global_position = Vector3(0, 0, z)
		_him.global_position = Vector3(0, 21.05 - _drop, z - 0.2)
		var at := Vector3(0, 0, z)
		if t < 2.3:
			# From down in the field, with the moon behind him.
			_film(at + Vector3(46.0, 4.0 + t * 0.4, 52.5), at + Vector3(0.5, 20.6, 0), 27.0 - t * 1.2)
		elif t < 4.35:
			if cut != "close":
				cut = "close"
				_pose = "coil"
				_rate = 5.0
				_face = 3
			var k := (t - 2.3) / 2.05
			_film(at + Vector3(1.9 - k * 0.3, 22.0, 3.6 - k * 0.7), at + Vector3(0, 22.0 - k * 0.25, 0), 44.0)
		else:
			break
		await level.tick()

	# He drops. Seen from the train, he comes in backward at full speed.
	Sfx.play("whoosh_blaze", 0.0, 1.0)
	Sfx.play("jump", 0.0, 0.8)
	_pose = "leap"
	_rate = 16.0
	_hair_goal = 0.75
	Engine.time_scale = 0.6
	var pos := _him.global_position
	var fall := 4.5
	var turn := PI
	while pos.y > ROOF + 0.05:
		var d := get_physics_process_delta_time()
		t += d
		fall -= 34.0 * d
		pos += Vector3(0, fall, speed * 0.62) * d
		pos.y = maxf(pos.y, ROOF)
		turn = lerpf(turn, 0.0, 1.0 - exp(-6.0 * d))
		_him.global_position = pos
		_him.rotation = Vector3(sin(t * 6.0) * 0.12, turn, 0)
		_bridge.global_position.z = z0 + speed * t
		_film(pos + Vector3(-7.5, 1.8, 1.0), pos + Vector3(0, 0.9, 0.6), 60.0)
		await level.tick()
	Engine.time_scale = 1.0
	_left_behind = true

	# Hits the roof and just keeps going.
	_pose = "slide"
	_rate = 24.0
	_face = 2
	_hair_goal = 0.9
	Sfx.play("slam", 4.0, 1.1)
	Sfx.play("skid", 2.0, 0.8)
	FX.shake(0.8)
	FX.dust(pos, 16, 8.0)
	FX.ring(pos, 3.5, FX.BONE, FX.SMOKE, 0.35)
	var v := 27.0
	var wait := 0.0
	_him.rotation = Vector3.ZERO
	while pos.z < RAIL.z + 0.2:
		var d := get_physics_process_delta_time()
		v = maxf(v - 8.0 * d, 13.0)
		pos.z += v * d
		_him.global_position = Vector3(sin(pos.z * 0.6) * 0.25, ROOF - _drop, pos.z)
		wait -= d
		if wait <= 0.0:
			wait = 0.035
			FX.sparks(_him.global_position + Vector3(0.2, 0.5, -0.8), Vector3.FORWARD + Vector3.UP * 0.8, FX.GOLD, 5, 12.0, 35.0)
			FX.dust(_him.global_position + Vector3(0, 0.45, 0.3), 1, 3.0)
		_film(pos + Vector3(3.2, 1.5, -5.6), pos + Vector3(0, 0.7, 0), 66.0)
		await level.tick()

	# Off the back. Two hands.
	_hanging = true
	_pose = "hang"
	_rate = 40.0
	_pitch = -1.05
	_hair_goal = 1.0
	Sfx.play("clang", 3.0, 0.7)
	Sfx.play("needle_hit", 0.0, 0.7)
	FX.shake(0.7)
	create_tween().tween_property(self, "_pitch", -1.36, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_film(RAIL + Vector3(5.6, 1.3, 1.6), RAIL + Vector3(0, 0.0, 1.0), 50.0)
	await level._pause(0.75)
	# Close.
	_rate = 14.0
	_film(RAIL + Vector3(0.95, 0.52, -0.62), RAIL + Vector3(-0.16, 0.24, 0.75), 54.0)
	_film(RAIL + Vector3(0.62, 0.44, -0.42), RAIL + Vector3(-0.14, 0.24, 0.75), 50.0, 0.5)
	Sfx.play("wind_gust", -2.0, 1.1)
	await level._pause(1.7)
	# One hand goes.
	_face = 2
	Sfx.play("skid", -4.0, 1.5)
	Sfx.play("whoosh", 0.0, 0.8)
	FX.shake(0.5)
	create_tween().tween_property(self, "_grip", 0.0, 0.12)
	await level._pause(0.85)
	_face = 3
	create_tween().tween_property(self, "_grip", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await level._pause(0.15)
	Sfx.play("clang", 0.0, 0.9)
	FX.shake(0.35)
	FX.sparks(RAIL + Vector3(0.17, 0, 0), Vector3.UP, FX.GOLD, 10, 7.0, 60.0)
	await level._pause(0.7)

	# Hauls himself over the rail.
	_film(RAIL + Vector3(-5.0, 1.3, -2.6), RAIL + Vector3(0, 0.45, -0.4), 52.0)
	create_tween().tween_property(self, "_pitch", -0.95, 0.35).set_trans(Tween.TRANS_SINE)
	_flap = 0.4
	await level._pause(0.38)
	_hanging = false
	_pose = "kneel"
	_rate = 13.0
	_hair_goal = 0.92
	Sfx.play("whoosh", -3.0, 1.0)
	var from := _him.global_position
	var tilt := _him.rotation
	var stand := Vector3(0, ROOF, 6.2)
	var k := 0.0
	while k < 1.0:
		k = minf(k + get_physics_process_delta_time() / 0.42, 1.0)
		var e := smoothstep(0.0, 1.0, k)
		_him.global_position = from.lerp(stand + Vector3.DOWN * _drop, e) + Vector3.UP * sin(e * PI) * 0.9
		_him.rotation = tilt.lerp(Vector3.ZERO, e)
		await level.tick()
	Sfx.play("land", -2.0, 1.0)
	FX.dust(stand, 6, 3.0)
	await _hold(stand, 0.45)
	# Up. Nearly over again.
	_pose = "teeter"
	_rate = 6.0
	_face = 2
	_film(RAIL + Vector3(-3.6, 1.6, -6.6), stand + Vector3(0, 1.1, 0), 50.0, 1.3)
	await _hold(stand, 1.05, 0.30)

	# And the needle comes out.
	_pose = "reach"
	_rate = 12.0
	_face = 0
	_film(stand + Vector3(1.5, 0.75, -2.7), stand + Vector3(0.1, 1.25, 0), 46.0)
	await _hold(stand, 0.42)
	(_him.find_child("Needle") as Node3D).visible = true
	_pose = "drawn"
	_rate = 22.0
	_face = 3
	Sfx.play("shink", 3.0, 1.0)
	Sfx.play("whoosh", 0.0, 1.2)
	await _hold(stand, 0.10)
	FX.star(stand + Vector3(-0.95, 2.1, -0.5), 0.38, FX.WHITE, FX.GOLD, 0.22)
	await _hold(stand, 0.85)

	# The whole train, all the way to the engine.
	train.whistle(-1.0)
	_film(stand + Vector3(0.5, 2.2, 4.5), stand + Vector3(0, 1.6, -8), 60.0)
	_film(stand + Vector3(3.5, 9.5, 13.0), stand + Vector3(-1.0, 1.0, -30), 68.0, 1.5)
	await _hold(stand, 2.0)
	p.global_position = stand + Vector3.UP * 0.05
	p.facing = Vector3.FORWARD
	p.visual.rotation.y = 0.0
	p.reset_physics_interpolation()
	p.visible = true
	_him.visible = false
	_hair.visible = false
	p.camera_rig.stop_film(0.0)
	hud.cutscene(false)
	p.held = false

## Stands there swaying in the wind.
func _hold(at: Vector3, seconds: float, sway := 0.08) -> void:
	var t := 0.0
	while t < seconds:
		t += get_physics_process_delta_time()
		_him.global_position = at + Vector3.DOWN * _drop
		_him.rotation = Vector3(0.05, 0, sin(_time * 6.0) * sway)
		await level.tick()

# --- The end -----------------------------------------------------------------

## He opens her up: an engine, one car, and the city coming over the hill.
static func drive(l: Level, ride: TrainRide) -> void:
	var p := l.player
	var cam := p.camera_rig
	var lever := l.get_node(l.goal) as Node3D
	var at := lever.global_position
	var stand := at + Vector3(1.25, 0.05, 1.0)
	p.held = true
	p.locked_on = null
	p.walk = null
	p.velocity = Vector3.ZERO
	l.get_node("HUD").cutscene(true)
	p.global_position = stand
	p.reset_physics_interpolation()
	p.facing = (at - stand).normalized()
	p.visual.rotation.y = atan2(-p.facing.x, -p.facing.z)
	p.set_flame(Player.Flame.BLAZE, false)

	# The lever goes all the way over.
	cam.film(at + Vector3(-3.3, 1.7, 1.9), at + Vector3(0.5, 1.15, 0.2), 54.0)
	cam.film(at + Vector3(-2.9, 1.5, 1.3), at + Vector3(0.5, 1.25, 0.2), 50.0, 1.2)
	p.visual.play("use")
	Sfx.play("grate_clang", 3.0, 0.7)
	Sfx.play("gun_ram", 0.0, 0.5)
	FX.sparks(at + Vector3.UP * 0.6, Vector3.UP + Vector3.BACK * 0.4, FX.GOLD, 26, 12.0, 50.0)
	FX.shake(0.5)
	await l._pause(0.55)
	ride.whistle(4.0)
	ride.surge(88.0, 3.4)
	Sfx.play("whoosh_blaze", 2.0, 0.5)
	await l._pause(0.75)

	# What's left of the train, all fire and wheels.
	var back := Vector3(15.0, 13.0, at.z + 262.0)
	cam.film(back, Vector3(-1.0, 5.0, at.z + 150.0), 60.0)
	cam.film(back + Vector3(6.0, 15.0, -26.0), Vector3(0.0, 6.0, at.z + 60.0), 56.0, 0.8)
	var t := 0.0
	while t < 1.7:
		var d := l.get_physics_process_delta_time()
		t += d
		FX.shake(d * 0.8)
		_wheel_fire(at, ride.ground, t, d)
		await l.tick()
	# Her face, coming straight at you, with him on top.
	var nose := Vector3(-19.0, -3.2, at.z - 58.0)
	cam.film(nose, Vector3(1.0, 8.0, at.z - 6.0), 50.0)
	cam.film(nose + Vector3(3.0, 1.4, 20.0), Vector3(0.5, 9.0, at.z - 4.0), 54.0, 0.9)
	p.global_position = at + Vector3(-2.6, 0.05, -0.9)
	p.facing = Vector3.FORWARD
	p.visual.rotation.y = 0.0
	p.reset_physics_interpolation()
	Sfx.play("train_whistle", -2.0, 0.8, 0.0)
	# (Her own lamp only glows. This is what it throws on the track and her face.)
	var beam := OmniLight3D.new()
	beam.light_color = Color("ffb060")
	beam.light_energy = 5.0
	beam.omni_range = 34.0
	l.add_child(beam)
	beam.global_position = Vector3(-7.0, 9.0, at.z - 27.0)
	t = 0.0
	while t < 2.0:
		var d := l.get_physics_process_delta_time()
		t += d
		FX.shake(d * 1.2)
		_wheel_fire(at, ride.ground, t, d)
		await l.tick()

	beam.queue_free()

	# Over the top of the hill, and there it is.
	var city := CityLine.new()
	city.name = "City"
	l.add_child(city)
	city.global_position = Vector3(26, ride.ground, at.z - 470.0)
	p.global_position = at + Vector3(3.2, 0.05, -1.4)
	p.reset_physics_interpolation()
	p.facing = Vector3.FORWARD
	p.visual.rotation.y = 0.0
	p.visual.stop_act()
	var eye := Vector3(8.0, at.y + 1.5, at.z + 6.0)
	cam.film(eye, Vector3(6.4, at.y + 2.2, at.z - 14.0), 60.0)
	cam.film(eye + Vector3(0.5, 0.7, 0.8), Vector3(7.4, at.y + 3.9, at.z - 14.0), 56.0, 0.45)
	var tw := l.create_tween()
	tw.tween_property(city, "near", 1.0, 5.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t = 0.0
	var said := false
	while t < 5.4:
		var d := l.get_physics_process_delta_time()
		t += d
		if t > 1.7 and not said:
			said = true
			p._say("There it is.", 1.8, Vector3(2.4, -0.6, 0))
			ride.whistle(1.0)
		await l.tick()

## Sparks where the wheels bite.
static func _wheel_fire(at: Vector3, ground: float, t: float, d: float) -> void:
	if fmod(t, 0.08) < d:
		for s: float in [-1.0, 1.0]:
			FX.sparks(Vector3(s * 5.0, ground + 1.0, at.z + randf_range(-4, 90)), Vector3(s * 0.4, 0.5, 1.0), FX.GOLD, 7, 17.0, 30.0)
