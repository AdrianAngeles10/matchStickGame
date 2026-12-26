extends Node3D
## The scene between two levels: him and Stub on an old matchbox in the dark.
## What they say, and when the camera moves, is in dialogue/smoke_break.txt.

@export_file("*.txt") var dialogue := "res://dialogue/smoke_break.txt"
@export_file("*.tscn") var next_scene := "res://scenes/level_02.tscn"

const SEAT := 0.55
## Camera shots: [from, looking at, field of view].
const SHOTS := {
	"wide": [Vector3(0.25, 1.20, -5.0), Vector3(-0.02, 1.0, 0), 36.0],
	"him": [Vector3(1.25, 1.55, -2.15), Vector3(0.36, 1.50, -0.1), 40.0],
	"stub": [Vector3(0.12, 1.50, -2.25), Vector3(-0.44, 1.44, -0.1), 38.0],
	"both": [Vector3(0.95, 1.62, -3.0), Vector3(-0.08, 1.32, 0), 40.0],
}
## Where the hand with the cigarette goes (from his hips), and which way it points.
const HAND := {
	"rest": [Vector3(0.30, 0.42, -0.36), Vector3(0.15, 0.75, -0.6)],
	"mouth": [Vector3(0.10, 0.88, -0.40), Vector3(0.10, -0.12, -1.0)],
	"flame": [Vector3(0.24, 1.22, -0.20), Vector3(-0.75, 0.62, 0.10)],
	"away": [Vector3(0.36, 0.62, -0.46), Vector3(0.3, 0.55, -0.8)],
	"cock": [Vector3(0.34, 0.80, -0.12), Vector3(0.2, 0.9, 0.2)],
	"flick": [Vector3(0.30, 0.74, -0.56), Vector3(0.1, 0.2, -1.0)],
}

var _place: Node3D
var _him: Node3D
var _stub: Node3D
var _him_look: ToonLook
var _stub_look: ToonLook
var _cig: Node3D
var _tip: Node3D
var _coal: ShaderMaterial
var _light: OmniLight3D
var _own_light: OmniLight3D
var _wisp: CPUParticles3D
var _cam: Camera3D
var _time := 0.0
## 0: cigarette barely glowing, 1: a full drag.
var _glow := 0.0
var _glow_goal := 0.0
var _light_left := 1.0
var _hand := Vector3(0.30, 0.42, -0.36)
var _hand_dir := Vector3(0.15, 0.75, -0.6)
var _hand_goal := "rest"
var _hand_rate := 5.0
var _head := Vector3.ZERO
var _head_goal := Vector3.ZERO
var _lean := 0.0
var _lean_goal := 0.0
var _shot := "wide"
var _from := Vector3.ZERO
var _at := Vector3.ZERO
var _free_cam := false
var _in_hand := true
var _busy := false
var _drip := 2.0
var _hum: AudioStreamPlayer

func _ready() -> void:
	# Dialogue pauses the game; this scene keeps going.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	RenderingServer.global_shader_parameter_set("house_light", 0.0)
	RenderingServer.global_shader_parameter_set("house_dark", 1.28)
	_build_place()
	_him = _sit(Vector3(0.42, 0, 0), 0.16, false)
	_stub = _sit(Vector3(-0.50, 0, 0.02), -0.30, true)
	_build_cigarette()
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.make_current()
	_cut("wide")
	_from += Vector3(0, 0, -0.6)
	_hum = Sfx.make_loop("wind_loop", self, -30.0)
	_hum.pitch_scale = 0.5
	_hum.play()
	Dialogue.cue.connect(_on_cue)
	SkipHold.on_scene(self, _skip).on = true
	TestTools.on_next(self, _skip)
	_play()

signal framed

## Held the button: off to the next place.
func _skip() -> void:
	Dialogue.cue.disconnect(_on_cue)
	Dialogue.stop()
	Game.arriving = true
	Game.go(next_scene, Color("f5932a"), 0.32)

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("house_dark", 0.85)

# --- Setting the stage -------------------------------------------------------

func _build_place() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("07040d")
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.glow_enabled = true
	e.glow_intensity = 0.3
	we.environment = e
	add_child(we)
	_place = Node3D.new()
	add_child(_place)
	for q in [["floorboards", Vector3(0, 0, 0), Vector3.ZERO], ["brick", Vector3(0, 5, 2.3), Vector3(-PI * 0.5, 0, 0)]]:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(16, 10)
		mi.mesh = pm
		mi.material_override = load("res://models/house/materials/%s.tres" % q[0])
		mi.position = q[1]
		mi.rotation = q[2]
		_place.add_child(mi)
	for q in [["matchbox", Vector3(-0.22, 0, 0.16), 0.0, 0.16], ["books_low", Vector3(2.6, 0, 1.2), 0.5, 0.42], ["bottle", Vector3(-2.3, 0, 1.0), 0.2, 0.32], ["spool_red", Vector3(-1.9, 0, 0.2), 0.7, 0.13]]:
		var m := (load("res://models/house/%s.glb" % q[0]) as PackedScene).instantiate() as Node3D
		m.position = q[1]
		m.rotation.y = q[2]
		m.scale = Vector3.ONE * q[3]
		_place.add_child(m)

func _sit(at: Vector3, turn: float, burnt: bool) -> Node3D:
	var m := (load("res://models/matchstick.glb") as PackedScene).instantiate() as Node3D
	add_child(m)
	m.position = at + Vector3(0, SEAT - 0.47, -0.10)
	m.rotation.y = turn
	var look := ToonLook.new(m, 2.0)
	look.set_param("gloom", 0.94 if burnt else 0.72)
	(m.find_child("Needle") as Node3D).visible = false
	var flame := m.find_child("Flame") as Node3D
	if burnt:
		_stub_look = look
		flame.visible = false
		look.set_param("palette", preload("res://models/textures/palette_burnt.png"))
	else:
		_him_look = look
		flame.scale = Vector3.ONE * 0.5
		look.flame.set_shader_parameter("heat", 0.0)
	var pose := {
		"LegL": Vector3(1.50, 0.0, -0.10), "ShinL": Vector3(-1.45, 0, 0), "LegR": Vector3(1.42, 0.0, 0.12), "ShinR": Vector3(-1.62, 0, 0),
	}
	if burnt:
		# Hunched, hands hanging between his knees.
		pose.merge({"Torso": Vector3(-0.38, 0, 0), "Head": Vector3(0.10, 0, 0.10), "ArmL": Vector3(0.95, 0, -0.05), "ForeL": Vector3(0.45, 0, 0.35), "ArmR": Vector3(0.95, 0, 0.05), "ForeR": Vector3(0.45, 0, -0.35), "LegR": Vector3(1.35, 0, 0.28), "LegL": Vector3(1.35, 0, -0.28)}, true)
	else:
		pose.merge({"ArmL": Vector3(0.62, 0, -0.42), "ForeL": Vector3(0.35, 0, 0.45)}, true)
	for j in pose:
		(m.find_child(j) as Node3D).rotation = pose[j]
	return m

func _build_cigarette() -> void:
	_cig = Node3D.new()
	add_child(_cig)
	var part := func(from: float, to: float, r: float, m: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = to - from
		c.radial_segments = 24
		mi.mesh = c
		mi.material_override = m
		mi.rotation.x = -PI * 0.5
		mi.position.z = -(from + to) * 0.5
		_cig.add_child(mi)
		return mi
	var paint := func(c: Color, glow: float) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/flat_toon.gdshader")
		m.set_shader_parameter("color", c)
		m.set_shader_parameter("glow", glow)
		return m
	part.call(-0.06, 0.02, 0.024, paint.call(Color("8a5a3c"), 0.0))
	part.call(0.02, 0.20, 0.022, paint.call(Color("b9b2b8"), 0.0))
	_coal = paint.call(Color("f5932a"), 1.0)
	part.call(0.20, 0.235, 0.024, _coal)
	_tip = Node3D.new()
	_tip.position.z = -0.24
	_cig.add_child(_tip)
	_light = OmniLight3D.new()
	_light.light_color = Color("ff9a4a")
	_light.omni_range = 5.0
	_light.position = Vector3(0, 0.02, -0.10)
	_tip.add_child(_light)
	_wisp = _smoke(12, 0.035, 2.6, 0.22, 0.42)
	_tip.add_child(_wisp)
	# What's left of his own flame.
	_own_light = OmniLight3D.new()
	_own_light.light_color = Color("ff7a3a")
	_own_light.omni_range = 2.6
	_own_light.position = Vector3(0, 1.95, -0.25)
	_him.add_child(_own_light)

func _smoke(amount: int, size: float, life: float, slow: float, fast: float) -> CPUParticles3D:
	var p := FX.sprite_particles(FX.Shape.PUFF, Color("6d5f7c"), amount, size, life, 0.8)
	p.direction = Vector3.UP
	p.spread = 9.0
	p.gravity = Vector3(0.05, 0.10, 0)
	p.initial_velocity_min = slow
	p.initial_velocity_max = fast
	var c := Curve.new()
	c.max_value = 3.0
	c.add_point(Vector2(0, 0.5))
	c.add_point(Vector2(0.6, 1.8))
	c.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = c
	return p

# --- The scene ---------------------------------------------------------------

func _wait(t: float) -> void:
	while t > 0.0:
		await framed
		t -= get_process_delta_time()

func _play() -> void:
	# Black. Only a drip. Then he leans the cigarette into his own flame.
	_light.visible = false
	_wisp.emitting = false
	await _wait(1.1)
	_hand_rate = 4.0
	_hand_goal = "flame"
	_head_goal = Vector3(-0.12, -0.25, -0.10)
	await _wait(1.0)
	Sfx.play("ignite", -6.0, 1.35)
	_light.visible = true
	_wisp.emitting = true
	_glow = 1.6
	_glow_goal = 0.25
	await _wait(0.5)
	await _drag()
	await _exhale()
	Dialogue.start(dialogue, true)
	await Dialogue.finished
	await _leave()

func _on_cue(what: String) -> void:
	match what:
		"drag": _drag()
		"exhale": _exhale()
		"lookup": _head_goal = Vector3(0.22, 0.15, 0)
		_: _cut(what)

func _cut(shot: String) -> void:
	_shot = shot
	_from = SHOTS[shot][0]
	_at = SHOTS[shot][1]
	_cam.fov = SHOTS[shot][2]

## Pulls on it: the coal flares and lights both their faces.
func _drag() -> void:
	_busy = true
	_hand_rate = 5.5
	_hand_goal = "mouth"
	_head_goal = Vector3(-0.10, 0.0, 0.05)
	await _wait(0.42)
	Sfx.play("smoke_drag", -4.0)
	_glow_goal = 1.25
	_lean_goal = 0.06
	await _wait(1.0)
	_glow_goal = 0.25
	_hand_goal = "away"
	_busy = false

func _exhale() -> void:
	_head_goal = Vector3(0.26, 0.62, 0)
	_lean_goal = 0.0
	Sfx.play("smoke_exhale", -5.0)
	var p := _smoke(20, 0.055, 2.2, 1.5, 2.3)
	p.one_shot = true
	p.explosiveness = 0.45
	p.spread = 13.0
	p.damping_min = 0.8
	p.damping_max = 1.2
	add_child(p)
	var head := _him.find_child("Head") as Node3D
	p.global_position = head.to_global(Vector3(0.05, 0.05, -0.27))
	p.direction = _him.global_basis * Vector3(1.3, 0.22, -0.55).normalized()
	p.emitting = true
	get_tree().create_timer(5.0, true).timeout.connect(p.queue_free)
	await _wait(0.9)
	if not _busy:
		_hand_goal = "rest"
		_head_goal = Vector3(-0.05, -0.12, 0)

## Last drag, then he flicks it away and we go with it.
func _leave() -> void:
	_cut("both")
	await _wait(0.25)
	await _drag()
	_hand_rate = 9.0
	_hand_goal = "cock"
	await _wait(0.35)
	_hand_rate = 34.0
	_hand_goal = "flick"
	await _wait(0.07)
	_in_hand = false
	_free_cam = true
	Sfx.play("flick", 0.0)
	_wisp.emitting = false
	_own_light.visible = false
	var from := _cig.global_position
	var trail := FX.sprite_particles(FX.Shape.TWINKLE, FX.EMBER, 26, 0.03, 0.5, 1.3)
	trail.gravity = Vector3(0, 0.6, 0)
	trail.initial_velocity_max = 0.5
	trail.spread = 180.0
	_tip.add_child(trail)
	# It spins off past the camera and drops into the black.
	var t := 0.0
	var start_cam := _cam.global_position
	while t < 2.5:
		var d := get_process_delta_time()
		t += d
		var fall := maxf(t - 0.35, 0.0)
		_cig.global_position = from + Vector3(-0.35 * t, 1.5 * t - 1.7 * t * t - 3.4 * fall * fall, -2.6 * minf(t, 0.8) - 0.3 * t)
		_cig.rotation += Vector3(13.0, 4.0, 0) * d
		_glow_goal = 0.7
		var k := smoothstep(0.1, 0.75, t)
		var chase := _cig.global_position + Vector3(0.25, 0.55, -1.15).lerp(Vector3(0.0, 0.75, -0.10), smoothstep(0.8, 1.7, t))
		_cam.global_position = start_cam.lerp(chase, k)
		var up := Vector3.UP if t < 0.9 else Vector3.UP.lerp(Vector3.BACK, smoothstep(0.9, 1.6, t)).normalized()
		_cam.look_at(_cig.global_position, up)
		_cam.fov = lerpf(40.0, 7.0, pow(smoothstep(1.3, 2.7, t), 1.6))
		# The room is gone before it can fall through the floor.
		_light_left = 1.0 - smoothstep(0.35, 0.72, t)
		_place.visible = t < 0.80
		_him.visible = t < 0.75
		_stub.visible = t < 0.75
		await framed
	# Closer, closer... and it isn't a cigarette any more.
	Game.arriving = true
	Sfx.play("whoosh_blaze", 2.0, 0.6)
	Sfx.play("ignite", 0.0, 0.7)
	_glow_goal = 3.0
	Game.go(next_scene, Color("f5932a"), 0.32)

# --- Every frame -------------------------------------------------------------

func _process(delta: float) -> void:
	framed.emit()
	_time += delta
	_glow = lerpf(_glow, _glow_goal, 1.0 - exp(-(5.0 if _glow_goal > _glow else 2.6) * delta))
	var flicker := 1.0 + 0.10 * sin(_time * 11.0) + 0.07 * sin(_time * 27.0 + 1.0)
	_light.light_energy = (0.35 + _glow * 3.0) * flicker * _light_left
	_light.omni_range = 2.0 + _glow * 1.7
	_own_light.light_energy = 1.3 * flicker
	_coal.set_shader_parameter("color", Color("c8362f").lerp(Color("ffd766"), clampf(_glow, 0.0, 1.0)))

	# Faces: whoever talks uses the line's expression.
	var line := Dialogue.speaker()
	var talking: String = line.get("who", "")
	_him_look.update(line.get("face", 0) if talking == "matchstick" else (1 if _glow_goal > 1.0 and not _free_cam else 0), delta)
	_stub_look.update(line.get("face", 0) if talking == "stub" else 0, delta)

	# Breathing, and small nods while speaking.
	var nod := absf(sin(_time * 7.0)) * 0.05
	_head = _head.lerp(_head_goal, 1.0 - exp(-4.0 * delta))
	_lean = lerpf(_lean, _lean_goal, 1.0 - exp(-4.0 * delta))
	(_him.find_child("Torso") as Node3D).rotation = Vector3(-0.14 + _lean + sin(_time * 1.6) * 0.015, 0, 0)
	(_him.find_child("Head") as Node3D).rotation = _head + Vector3(nod if talking == "matchstick" and Dialogue._typing() else 0.0, 0, 0)
	(_stub.find_child("Torso") as Node3D).rotation = Vector3(-0.38 + sin(_time * 1.3 + 1.0) * 0.015, 0, 0)
	(_stub.find_child("Head") as Node3D).rotation = Vector3(0.10 + (nod if talking == "stub" and Dialogue._typing() else 0.0), -0.30 if talking == "stub" else -0.12, 0.10)

	var goal: Array = HAND[_hand_goal]
	var k := 1.0 - exp(-_hand_rate * delta)
	_hand = _hand.lerp(goal[0], k)
	_hand_dir = _hand_dir.lerp(goal[1], k)
	_reach(_hand)
	if _in_hand:
		var fore := _him.find_child("ForeR") as Node3D
		_cig.global_position = fore.to_global(Vector3(0, -0.38, -0.02))
		var d := (_him.global_basis * _hand_dir).normalized()
		_cig.look_at(_cig.global_position + d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)

	if not _free_cam:
		# Never quite still: a slow push and a hint of hand-held drift.
		var goal_from: Vector3 = SHOTS[_shot][0]
		_from = _from.lerp(goal_from + (SHOTS[_shot][1] - goal_from) * 0.10, 1.0 - exp(-0.22 * delta))
		_cam.global_position = _from + Vector3(sin(_time * 0.5), sin(_time * 0.7 + 1.0), 0) * 0.012
		_cam.look_at(_at)
	_drip -= delta
	if _drip <= 0.0 and not _free_cam:
		_drip = randf_range(2.6, 5.5)
		Sfx.play("drip", -20.0, randf_range(0.8, 1.1))

## Bends his right arm so the hand ends up at a point (measured from his hips).
func _reach(to: Vector3) -> void:
	const UPPER := 0.27
	const LOWER := 0.39
	var torso := _him.find_child("Torso") as Node3D
	var arm := _him.find_child("ArmR") as Node3D
	var fore := _him.find_child("ForeR") as Node3D
	var target := torso.transform.affine_inverse() * (to + Vector3(0, 0.50, 0))
	var d := target - arm.position
	var far := clampf(d.length(), 0.15, UPPER + LOWER - 0.01)
	d = d.normalized()
	# Elbow drops down and out.
	var bend := acos(clampf((UPPER * UPPER + far * far - LOWER * LOWER) / (2.0 * UPPER * far), -1.0, 1.0))
	var axis := d.cross(Vector3(0.55, -1.0, 0.25)).normalized()
	var upper := d.rotated(axis, bend)
	var elbow := arm.position + upper * UPPER
	var lower := (arm.position + d * far - elbow).normalized()
	arm.basis = _limb(upper, axis)
	fore.basis = arm.basis.inverse() * _limb(lower, axis)

## A joint whose limb (its -Y) points along `dir`.
func _limb(dir: Vector3, hinge: Vector3) -> Basis:
	var y := -dir
	var x := (hinge - y * hinge.dot(y)).normalized()
	return Basis(x, y, x.cross(y))
