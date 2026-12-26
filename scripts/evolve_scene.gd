class_name EvolveScene
extends Node3D
## After the Foreman: the three common monsters find what's left of him, talk it
## over, and take it. Moth eats the fire, Sponge wears the shell, Wax Drip gets
## the iron. What they say is in dialogue/evolve.txt and dialogue/evolve_end.txt.

const FLOOR_Y := 40.0
const HEAP := Vector3(0, FLOOR_Y, -842)
## Camera shots: [from, looking at, field of view], measured from the heap.
const SHOTS := {
	"wide": [Vector3(0.6, 2.5, 10.2), Vector3(0, 1.35, 0), 46.0],
	"moth": [Vector3(-1.3, 2.3, 3.5), Vector3(-0.15, 2.4, 0.2), 44.0],
	"drip": [Vector3(-1.5, 1.45, 4.0), Vector3(-2.85, 1.0, 0.7), 42.0],
	"sponge": [Vector3(1.6, 1.15, 4.0), Vector3(2.85, 0.66, 0.8), 40.0],
	"shell": [Vector3(-4.2, 2.3, 4.6), Vector3(0.3, 0.75, 0), 42.0],
	"grow_moth": [Vector3(-2.0, 2.2, 7.4), Vector3(0, 3.3, 0), 48.0],
	"grow_sponge": [Vector3(1.0, 1.5, 7.6), Vector3(3.2, 1.25, 0.8), 48.0],
	"grow_drip": [Vector3(-0.6, 1.7, 8.0), Vector3(-3.2, 1.7, 0.7), 50.0],
	"ironwool": [Vector3(1.0, 1.1, 5.6), Vector3(3.2, 1.35, 0.8), 46.0],
	"lantern": [Vector3(-1.4, 2.4, 5.4), Vector3(0, 3.25, 0), 46.0],
	"brute": [Vector3(-1.4, 1.2, 5.6), Vector3(-3.2, 2.15, 0.7), 44.0],
	"trio": [Vector3(0.0, 0.9, 10.6), Vector3(0, 2.0, 0), 50.0],
}

## One of the three: a game model that acts instead of fighting.
class Actor:
	var node: Node3D
	var model: Node3D
	var look: ToonLook
	var soft := SquishBody.new()
	var kind := ""
	var evolved := false
	var face := 0
	var talking := false
	var angle := 0.0        ## where it's facing
	var shake := 0.0        ## trembling before it changes
	var hop := 0.0
	var fold := 0.0         ## wings: 1 wrapped shut
	var club := -1.0        ## seconds into a swing of the club
	var clock := randf() * 10.0

var level: Level
var _cam: Camera3D
var _from := Vector3.ZERO
var _at := Vector3.ZERO
var _fov := 50.0
var _to_from := Vector3.ZERO
var _to_at := Vector3.ZERO
var _to_fov := 50.0
var _ease := 0.0
var _drift := 0.0
var _jolt := 0.0
var _time := 0.0
var _moth: Actor
var _drip: Actor
var _sponge: Actor
var _heap: Node3D
var _shell: Node3D
var _embers: CPUParticles3D
var _heap_light: OmniLight3D
var _fire := 1.0

signal framed
signal over

## Runs the whole thing and comes back when the screen is dark again.
static func play(l: Level) -> void:
	var s := EvolveScene.new()
	s.name = "Evolve"
	s.level = l
	await Game.fade(true, 0.8)
	l.add_child(s)
	l.on_skip = s._cut_short
	s._start()
	await s.over
	l.on_skip = Callable()
	await Game.fade(true, 0.9 if not s._skipped else 0.05)
	Dialogue.stop()
	if Dialogue.cue.is_connected(s._on_cue):
		Dialogue.cue.disconnect(s._on_cue)
	s._put_back()
	s.queue_free()
	l.scene_changed(false)
	await l.get_tree().process_frame
	Game.fade(false, 0.5)

var _was := {}
var _skipped := false

func _start() -> void:
	await _run()
	if not _skipped:
		over.emit()

func _cut_short() -> void:
	_skipped = true
	over.emit()

func _ready() -> void:
	# Dialogue stops the game, but these three keep breathing while they talk.
	# The pause menu does stop them: see _stopped() and _tween().
	process_mode = Node.PROCESS_MODE_ALWAYS

func _tween(n: Node) -> Tween:
	return n.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)

func _talk(path: String) -> void:
	Dialogue.start(path, true)
	await Dialogue.finished

## Night again, and nobody else on the floor.
func _set_stage() -> void:
	var env: Environment = level.get_node("Environment").environment
	var sun := level.get_node("Sun") as DirectionalLight3D
	var lamp := level.get_node(level.goal) as Node3D
	_was = {"light": level._light, "sun": sun.light_energy, "ambient": env.ambient_light_energy, "fog": env.fog_light_color}
	level._set_light(0.0)
	level._set_dark(1.45)
	sun.light_energy = 0.12
	env.ambient_light_energy = _was.ambient * 0.25
	env.fog_light_color = Color("17132e")
	lamp.visible = false
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		e.visible = false
		e.set_physics_process(false)
	level.player.held = true
	level.player.visible = false
	level.player.global_position = HEAP + Vector3(0, 0.1, 24)
	level.player.velocity = Vector3.ZERO
	level.get_node("HUD").cutscene(true)
	for c in FX.get_children():
		if c is Gib:
			c.queue_free()
	level._fade_song(-34.0, 0.8)

func _put_back() -> void:
	var env: Environment = level.get_node("Environment").environment
	level._set_light(_was.light)
	level._set_dark(Level.DARK)
	(level.get_node("Sun") as DirectionalLight3D).light_energy = _was.sun
	env.ambient_light_energy = _was.ambient
	env.fog_light_color = _was.fog
	(level.get_node(level.goal) as Node3D).visible = true
	level.player.visible = true
	level.player.camera_rig.camera.make_current()
	level._fade_song(level.music_volume, 1.0)

func _build() -> void:
	global_position = HEAP
	_cam = Camera3D.new()
	_cam.far = 300.0
	add_child(_cam)
	_cam.make_current()

	# What's left of him: the silver shell, his hat, and a fire going out.
	_heap = Node3D.new()
	add_child(_heap)
	var big := (load("res://models/foreman.glb") as PackedScene).instantiate() as Node3D
	var shell := big.find_child("Shell", true, false) as MeshInstance3D
	shell.get_parent().remove_child(shell)
	big.free()
	_shell = Node3D.new()
	_heap.add_child(_shell)
	_shell.add_child(shell)
	ToonLook.new(_shell, 100.0)
	var box := shell.get_aabb()
	shell.position = -(box.position + box.size * Vector3(0.5, 0.0, 0.5))
	var small := 2.5 / maxf(box.size.x, box.size.z)
	_shell.scale = Vector3.ONE * small
	_shell.position = Vector3(0.2, 0.05, -0.7)
	_shell.rotation = Vector3(-0.16, 0.6, 0.20)
	var hat := (load("res://models/foreman_hat.glb") as PackedScene).instantiate() as Node3D
	ToonLook.new(hat, 100.0)
	_heap.add_child(hat)
	hat.scale = Vector3.ONE * 0.62
	hat.position = Vector3(1.55, 0.05, 1.0)
	hat.rotation = Vector3(0.25, 0.7, -0.35)
	for i in 14:
		var a := i / 14.0 * TAU
		var c := Deaths._chunk(randf_range(0.22, 0.5))
		c.material_override = Deaths._solid([Color("2f1d3f"), Color("36122f"), Color("7d1a3c"), Color("20142f")].pick_random())
		_heap.add_child(c)
		c.position = Vector3(cos(a) * randf_range(1.2, 2.3), 0.12, sin(a) * randf_range(0.8, 1.7))
		c.rotation = Vector3(randf(), randf() * 6.0, randf())
	_embers = FX.fire(26, 0.34, 0.8, 1.6, 0.55)
	_embers.position = Vector3(-0.35, 0.35, 0.9)
	_heap.add_child(_embers)
	_heap_light = _lamp(Vector3(-0.3, 1.5, 1.8), FX.EMBER, 2.7, 11.0)
	# Something pale coming down from the high windows, so they have an edge.
	_lamp(Vector3(-5.5, 7.5, -5.5), Color("7f93d8"), 2.2, 15.0)
	_lamp(Vector3(6.5, 6.5, -4.0), Color("7f93d8"), 1.8, 15.0)

	_drip = _actor("wax_drip", Vector3(-8.6, 0, -0.6), -PI * 0.5)
	_sponge = _actor("sponge", Vector3(9.4, 0, 0.4), PI * 0.5)
	_moth = _actor("moth", Vector3(-4.0, 9.0, -3.0), PI)
	_moth.node.visible = false

func _lamp(at: Vector3, color: Color, energy: float, far: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = far
	add_child(l)
	l.position = at
	return l

func _actor(kind: String, at: Vector3, angle: float) -> Actor:
	var a := Actor.new()
	a.kind = kind
	a.node = Node3D.new()
	add_child(a.node)
	a.node.position = at
	a.angle = angle
	_dress(a, false)
	return a

const TALL := {"wax_drip": [1.6, 2.9], "moth": [1.0, 100.0], "sponge": [1.25, 2.4]}

func _dress(a: Actor, evolved: bool) -> void:
	if a.model:
		a.model.queue_free()
	a.evolved = evolved
	a.model = (load("res://models/%s%s.glb" % [a.kind, "_evolved" if evolved else ""]) as PackedScene).instantiate() as Node3D
	a.node.add_child(a.model)
	var tall: float = TALL[a.kind][1 if evolved else 0]
	a.look = ToonLook.evolved(a.model, tall) if evolved else ToonLook.new(a.model, tall)
	a.look.set_param("gloom", 0.55)
	a.soft.reset()

# --- Every frame -------------------------------------------------------------

func _stopped() -> bool:
	return get_tree().paused and not Dialogue.active

## Like Level._pause, but it only cares about the pause menu.
func _wait(seconds: float) -> void:
	while seconds > 0.0:
		await framed
		if not _stopped():
			seconds -= get_process_delta_time()

func _process(delta: float) -> void:
	framed.emit()
	if _cam == null or _stopped():
		return
	_time += delta
	var who: Dictionary = Dialogue.speaker()
	for a: Actor in [_moth, _drip, _sponge]:
		a.talking = false
		if not who.is_empty() and _name_of(a) == who.who:
			a.talking = Dialogue._typing()
			a.face = who.face
		elif Dialogue.active:
			a.face = 0
		_act(a, delta)
	var flick := 1.0 + sin(_time * 19.0) * 0.06 + sin(_time * 7.3) * 0.08
	_heap_light.light_energy = 2.7 * _fire * flick
	# The camera never quite holds still.
	_drift += delta
	if _ease > 0.0:
		var k := 1.0 - exp(-_ease * delta)
		_from = _from.lerp(_to_from, k)
		_at = _at.lerp(_to_at, k)
		_fov = lerpf(_fov, _to_fov, k)
	_jolt = move_toward(_jolt, 0.0, delta * 1.5)
	var j := _jolt * _jolt * 0.5
	var push := (_at - _from).normalized() * minf(_drift * 0.05, 0.6)
	_cam.position = _from + push + Vector3(sin(_time * 71.0), cos(_time * 63.0), 0) * j + Vector3(sin(_time * 0.6), cos(_time * 0.5), 0) * 0.03
	_cam.fov = _fov
	_cam.look_at(global_position + _at)

func _name_of(a: Actor) -> String:
	if a.evolved:
		return {"wax_drip": "candelabrute", "moth": "lantern_moth", "sponge": "ironwool"}[a.kind]
	return "drip" if a.kind == "wax_drip" else a.kind

func _act(a: Actor, delta: float) -> void:
	a.clock += delta
	a.node.rotation.y = lerp_angle(a.node.rotation.y, a.angle, 1.0 - exp(-7.0 * delta))
	var bob := absf(sin(a.clock * 12.0)) * 0.05 if a.talking else sin(a.clock * 2.1) * 0.012
	var tremble := Vector3(sin(a.clock * 83.0), 0, cos(a.clock * 71.0)) * a.shake * 0.07
	a.model.position = tremble + Vector3.UP * a.hop
	if a.kind == "moth":
		var l := a.model.find_child("WingL") as Node3D
		var r := a.model.find_child("WingR") as Node3D
		var speed := 20.0 if a.evolved else 30.0
		var wide := 0.60 if a.evolved else 0.8
		var beat := lerpf(sin(a.clock * speed) * wide - 0.1, -1.35 + sin(a.clock * 40.0) * 0.05 * a.shake, a.fold)
		l.rotation.z = beat
		r.rotation.z = -beat
		a.model.rotation.x = 0.45 + (sin(a.clock * 12.0) * 0.12 if a.talking else 0.0)
		a.model.position.y += sin(a.clock * 2.6) * 0.10 * (1.0 - a.fold)
		if a.evolved:
			a.look.lava.set_shader_parameter("heat", 0.4 + 0.3 * sin(a.clock * 3.0))
	else:
		a.soft.step(Vector3.ZERO, Basis.IDENTITY, delta)
		var keep := a.soft.squash
		a.soft.squash = keep + bob
		a.soft.apply(a.look)
		a.soft.squash = keep
	if a.club >= 0.0:
		_club(a, delta)
	a.look.update(a.face, delta)

## The Candelabrute tries out his new hand.
func _club(a: Actor, delta: float) -> void:
	a.club += delta
	var body := a.model.find_child("Body") as MeshInstance3D
	var w := {"Back": 0.0, "Side": 0.0, "Front": 0.0, "Across": 0.0}
	var keys := [[0.0, ""], [0.5, "Back"], [0.8, "Back"], [0.89, "Side"], [0.98, "Front"], [1.08, "Across"], [1.6, "Across"], [2.3, ""]]
	for i in keys.size() - 1:
		if a.club >= keys[i][0] and a.club < keys[i + 1][0]:
			var f: float = inverse_lerp(keys[i][0], keys[i + 1][0], a.club)
			if keys[i][1] != "":
				w[keys[i][1]] += 1.0 - f
			if keys[i + 1][1] != "":
				w[keys[i + 1][1]] += f
	for n: String in w:
		body.set("blend_shapes/" + n, w[n])
	a.model.rotation.y = w.Back * 0.5 - w.Front * 0.2 - w.Across * 0.5
	if a.club >= 2.3:
		a.club = -1.0

func _shot(name_of_shot: String, rate := 0.0) -> void:
	var s: Array = SHOTS[name_of_shot]
	_to_from = s[0]
	_to_at = s[1]
	_to_fov = s[2]
	_ease = rate
	if rate <= 0.0:
		_from = _to_from
		_at = _to_at
		_fov = _to_fov
		_drift = 0.0

func _spot(a: Actor, up := 0.0) -> Vector3:
	return a.node.global_position + Vector3.UP * up

func _rock(amount: float) -> void:
	_jolt = minf(_jolt + amount, 1.2)

# --- The scene ---------------------------------------------------------------

func _run() -> void:
	_set_stage()
	_build()
	_shot("shell")
	Dialogue.cue.connect(_on_cue)
	await _wait(0.4)
	Game.fade(false, 1.2)
	await _wait(1.6)
	await _gather()
	await _talk("res://dialogue/evolve.txt")
	await _wait(0.25)
	await _grow_moth()
	await _grow_sponge()
	await _grow_drip()
	_shot("trio")
	for a: Actor in [_moth, _drip, _sponge]:
		a.angle = PI
	await _wait(0.7)
	await _talk("res://dialogue/evolve_end.txt")
	Dialogue.cue.disconnect(_on_cue)
	# All three at once, straight at whoever is watching.
	_shot("trio")
	for a: Actor in [_moth, _drip, _sponge]:
		a.face = 3
	_drip.club = 0.0
	_tween(self).tween_property(self, "_fire", 0.25, 1.2)
	await _wait(0.8)
	Sfx.play("whoosh_blaze", 3.0, 0.6)
	await _wait(0.28)
	Sfx.play("slam", 4.0, 0.7)
	Sfx.play("slag_roar", -4.0, 1.4)
	_rock(0.9)
	await _wait(0.8)

func _on_cue(what: String) -> void:
	if SHOTS.has(what):
		_shot(what)
	# Whoever is on camera gets looked at.
	match what:
		"drip":
			_sponge.angle = _toward(_sponge, _drip)
		"sponge":
			_drip.angle = _toward(_drip, _sponge)
		"shell":
			_drip.angle = _look_to(_drip, Vector3(0, 0, 0.4))
			_sponge.angle = _look_to(_sponge, Vector3(0, 0, 0.4))

func _look_to(a: Actor, at: Vector3) -> float:
	var to := at - a.node.position
	return atan2(-to.x, -to.z)

func _toward(a: Actor, b: Actor) -> float:
	return _look_to(a, b.node.position + Vector3(0, 0, 3.0))

## They come out of the dark one after the other.
func _gather() -> void:
	_moth.node.visible = true
	_moth.face = 0
	Sfx.play("moth_flutter", 0.0, 1.0)
	var tw := _tween(self)
	var from := _moth.node.position
	tw.tween_method(func(k: float) -> void:
		_moth.node.position = from.lerp(Vector3(-0.2, 2.35, 0.2), k) + Vector3(sin(k * 9.0) * 1.3, 0, cos(k * 7.0) * 0.8) * (1.0 - k), 0.0, 1.0, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_shot("wide", 1.6)
	await _wait(1.0)
	Sfx.play("wax_squish", -2.0, 0.7)
	tw = _tween(self)
	tw.tween_property(_drip.node, "position", Vector3(-3.0, 0, 0.7), 1.9).set_trans(Tween.TRANS_SINE)
	_drip.angle = _look_to(_drip, Vector3(0, 0, 0.7))
	await _wait(0.5)
	# Hop. Hop. Hop.
	_sponge.angle = PI * 0.5
	for i in 3:
		var a := _sponge.node.position
		var b := Vector3([7.2, 5.0, 3.0][i], 0, [0.5, 0.7, 0.8][i])
		_sponge.soft.push_flat(5.0)
		await _wait(0.10)
		tw = _tween(self)
		tw.tween_method(func(k: float) -> void:
			_sponge.node.position = a.lerp(b, k)
			_sponge.hop = sin(k * PI) * 0.9, 0.0, 1.0, 0.34)
		await _wait(0.36)
		Sfx.play("sponge_squelch", -4.0, 1.0)
		_sponge.soft.push_flat(7.0)
		FX.dust(_spot(_sponge), 4, 3.0)
	await _wait(0.5)

## Off into the light, and back as something bigger. The sequence itself is in
## scripts/transformation.gd.
func _transform(a: Actor, middle: float, color: Color) -> void:
	await Transformation.play(self, a.kind)
	_dress(a, true)
	a.face = 3
	a.node.scale = Vector3.ONE
	var at := _spot(a, middle)
	Sfx.play("wall_boom", 0.0, 1.15)
	_rock(1.0)
	FX.ring(at, 7.5, FX.WHITE, color, 0.5, true)
	FX.ring(_spot(a, 0.1) if a.kind != "moth" else HEAP + Vector3.UP * 0.1, 7.0, FX.BONE, FX.SMOKE, 0.7)
	FX.burst(at, color, 26, 13.0, 0.26, FX.Shape.FLAME, 2.0)

## Something flies from the heap into one of them.
func _fetch(what: Node3D, from: Vector3, a: Actor, up: float, seconds: float, arc: float) -> void:
	add_child(what)
	what.position = from
	var tw := _tween(what)
	tw.tween_method(func(k: float) -> void:
		var to := a.node.position + Vector3.UP * up
		what.position = from.lerp(to, k * k) + Vector3.UP * sin(k * PI) * arc
		what.rotation += Vector3(0.11, 0.17, 0.05), 0.0, 1.0, seconds)
	tw.tween_callback(what.queue_free)

func _grow_moth() -> void:
	_shot("grow_moth")
	_moth.angle = PI - 0.25
	_moth.face = 0
	await _wait(0.45)
	# Drinks the last of the fire, spark by spark.
	Sfx.play("gust", -2.0, 1.4)
	_tween(self).tween_property(self, "_fire", 0.45, 1.1)
	_embers.scale_amount_max *= 0.55
	_embers.scale_amount_min *= 0.55
	for i in 16:
		_fetch(Deaths._blob(randf_range(0.07, 0.17), [FX.GOLD, FX.EMBER].pick_random()), Vector3(randf_range(-0.9, 0.3), 0.5, 0.9), _moth, 0.1, 0.42, 0.5)
		if i % 4 == 0:
			_moth.look.flash(0.7)
			Sfx.play("fizzle", -10.0, 1.4 + i * 0.03)
		await _wait(0.06)
	_glow_on(_moth, Vector3.ZERO)
	await _wait(0.1)
	await _transform(_moth, 0.6, FX.GOLD)
	_moth.fold = 0.7
	_moth.node.position = Vector3(0, 2.5, 0)
	_tween(self).tween_property(_moth, "fold", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween(self).tween_property(_moth.node, "position", Vector3(0, 3.25, 0), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("wing_flap", 4.0, 1.0)
	await _wait(1.25)

func _grow_sponge() -> void:
	_shot("grow_sponge")
	_sponge.angle = PI + 0.25
	_sponge.face = 2
	await _wait(0.45)
	# The shell comes apart and the pieces find him.
	Sfx.play("grate_clang", 2.0, 0.8)
	_shell.visible = false
	FX.sparks(HEAP + Vector3(0.2, 1.0, 0), Vector3.UP, FX.GOLD, 18, 13.0, 70.0)
	for i in 7:
		var p := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(randf_range(0.5, 0.9), 0.12, randf_range(0.4, 0.7))
		p.mesh = b
		p.material_override = Deaths._solid([Color("b9cbd4"), Color("7584a8"), Color("f6f7ea")][i % 3])
		_fetch(p, Vector3(randf_range(-0.6, 1.0), randf_range(0.4, 1.2), randf_range(-0.6, 0.4)), _sponge, randf_range(0.5, 1.2), 0.40, 1.6)
		await _wait(0.13)
		if i >= 3:
			Sfx.play("clang", -5.0, 0.8 + i * 0.07)
			_sponge.soft.push_flat(5.0)
			_sponge.look.flash(0.6)
			_rock(0.2)
	await _wait(0.35)
	await _transform(_sponge, 1.2, Color("6f8fcb"))
	# Both new fists, straight down.
	var body := _sponge.model.find_child("Body") as MeshInstance3D
	body.set("blend_shapes/Up", 1.0)
	await _wait(0.35)
	var tw := _tween(self).set_parallel()
	tw.tween_property(body, "blend_shapes/Up", 0.0, 0.10)
	tw.tween_property(body, "blend_shapes/Down", 1.0, 0.10)
	await _wait(0.11)
	Sfx.play("slam", 6.0, 0.7)
	Sfx.play("clang", 0.0, 0.6)
	_rock(1.0)
	_sponge.soft.push_flat(9.0)
	FX.ring(_spot(_sponge, 0.1), 6.0, FX.WHITE, FX.DUSK, 0.4)
	FX.dust(_spot(_sponge) + Vector3(0, 0, 1.4), 16, 8.0)
	await _wait(0.45)
	_tween(self).tween_property(body, "blend_shapes/Down", 0.0, 0.5)
	await _wait(0.75)

func _grow_drip() -> void:
	_shot("grow_drip")
	_drip.angle = PI - 0.25
	_drip.face = 0
	# His ring of furnace iron rolls out of the ashes, up, and over his head.
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.62
	t.outer_radius = 0.82
	t.rings = 20
	t.ring_segments = 6
	ring.mesh = t
	ring.material_override = Deaths._solid(Color("50588f"))
	add_child(ring)
	ring.position = Vector3(-0.4, 0.8, 1.2)
	ring.rotation = Vector3(0, 0, PI * 0.5)
	Sfx.play("shink", 0.0, 0.6)
	var tw := _tween(self)
	tw.tween_property(ring, "position", _drip.node.position + Vector3(0.05, 3.0, -0.2), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ring, "rotation", Vector3(0, TAU, 0), 0.75)
	tw.tween_interval(0.25)
	tw.tween_property(ring, "position:y", 0.95, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.95)
	_drip.face = 2
	await _wait(0.17)
	Sfx.play("grate_clang", 4.0, 0.9)
	_drip.soft.push_flat(9.0)
	_drip.look.flash()
	_rock(0.5)
	await _wait(0.45)
	# And after all these years, his wick catches.
	Sfx.play("ignite", 3.0, 0.9)
	var wick := FX.fire(12, 0.24, 0.4, 3.0, 0.07)
	_drip.node.add_child(wick)
	wick.position = Vector3(0.14, 1.78, -0.36)
	_glow_on(_drip, Vector3(0, 2.2, -0.3))
	await _wait(0.45)
	ring.queue_free()
	wick.queue_free()
	await _transform(_drip, 1.5, FX.EMBER)
	Deaths._crown(_spot(_drip), 3.0, 3.6, 12.0, 0.5, 0.75, FX.BONE, FX.ROSE, FX.WHITE)
	_drip.club = 0.0
	await _wait(0.82)
	Sfx.play("whoosh_blaze", 4.0, 0.6)
	await _wait(0.25)
	Sfx.play("slam", 2.0, 0.8)
	_rock(0.6)
	await _wait(0.9)

## Once they carry fire, they light the room themselves.
func _glow_on(a: Actor, at: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = FX.EMBER
	l.light_energy = 0.0
	l.omni_range = 9.0
	a.node.add_child(l)
	l.position = at
	_tween(l).tween_property(l, "light_energy", 2.8, 1.2)
