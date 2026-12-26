class_name Transformation
extends Node3D
## One monster turning into its bigger self: a rush of energy, close-ups of the
## parts as they change, a spin round the whole thing, and a flash back out.
##     await Transformation.play(parent, "moth")
## The models in models/evolve/ are the evolved monsters with shape keys that
## fold each part (Old0, Old1...) away; tools bake them from the normal models.
## The real small one is shown until the first part grows, under solid light. Sound is one 6-second track, sfx/evolve_cue.wav.

const LENGTH := 6.0
const FAR := Vector3(0, 400, 0)     ## well above the level, so nothing's in shot

## grow: [region, when]. shots: [when, from, to, look from, look to, lens from, lens to]
## spin: [when, far from, far to, height from, height to, lens]. last: the lunge.
const KINDS := {
	"moth": {
		"up": 1.7, "small": 1.0,
		"void": ["1a0b2e", "4a1548", "b8452f", "ffc25a"], "hot": "fff0b8", "mid": "f59a2e",
		"grow": [[2, 1.05], [0, 1.75], [3, 2.75], [1, 3.75]],
		"shots": [
			[0.0, Vector3(0.75, 2.05, 2.3), Vector3(0.2, 2.0, 1.55), Vector3(0, 1.95, 0.4), Vector3(0, 2.05, 0.4), 38.0, 34.0],
			[1.4, Vector3(1.9, 0.9, -2.3), Vector3(1.2, 0.6, -3.2), Vector3(0, 1.5, -0.7), Vector3(0, 1.35, -1.3), 44.0, 52.0],
			[2.4, Vector3(-0.6, 3.6, -2.6), Vector3(-0.2, 4.6, -3.4), Vector3(0, 1.9, 0.0), Vector3(0, 1.8, 0.1), 50.0, 62.0],
		],
		"spin": [3.4, 5.3, 4.2, 2.4, 1.6, 50.0],
		"last": [Vector3(0.3, 1.2, 4.4), Vector3(0.0, 1.5, 2.2), Vector3(0, 2.0, 0), 58.0],
	},
	"sponge": {
		"up": 0.0, "small": 1.25,
		"void": ["0d1030", "23285e", "4f6fae", "d7f0f2"], "hot": "f2fbf4", "mid": "7fb4dc",
		"grow": [[0, 1.0], [1, 1.75], [2, 2.70], [3, 3.75]],
		"shots": [
			[0.0, Vector3(0.7, 0.75, 2.5), Vector3(0.15, 0.85, 1.9), Vector3(0, 0.75, 0), Vector3(0, 0.95, 0), 40.0, 48.0],
			[1.4, Vector3(-3.6, 1.0, 2.5), Vector3(-3.0, 0.55, 3.2), Vector3(-1.1, 1.0, 0.3), Vector3(-1.4, 0.75, 0.5), 44.0, 50.0],
			[2.4, Vector3(3.4, 2.0, 2.2), Vector3(2.9, 0.4, 3.0), Vector3(1.1, 1.0, 0.3), Vector3(1.4, 0.8, 0.5), 44.0, 50.0],
		],
		"spin": [3.4, 6.2, 5.0, 2.6, 1.2, 48.0],
		"last": [Vector3(0.4, 0.8, 4.8), Vector3(0.0, 0.7, 2.7), Vector3(0, 1.2, 0), 58.0],
	},
	"wax_drip": {
		"up": 0.0, "small": 1.6,
		"void": ["210a26", "6b1c3c", "d8653a", "ffe2a0"], "hot": "fff3c4", "mid": "ff8a35",
		"grow": [[0, 1.0], [1, 1.75], [2, 2.70], [3, 3.70]],
		"shots": [
			[0.0, Vector3(0.7, 1.2, 2.5), Vector3(0.3, 1.5, 2.3), Vector3(0, 1.2, 0.2), Vector3(0, 1.75, 0.2), 40.0, 52.0],
			[1.4, Vector3(3.5, 1.6, 2.4), Vector3(2.9, 0.5, 3.1), Vector3(1.0, 1.1, 0.3), Vector3(1.2, 0.8, 0.6), 44.0, 50.0],
			[2.4, Vector3(-3.3, 1.9, 2.0), Vector3(-2.6, 1.0, 2.9), Vector3(-0.9, 1.2, 0.3), Vector3(-1.1, 0.95, 0.7), 44.0, 48.0],
		],
		"spin": [3.4, 6.0, 5.0, 3.4, 1.6, 50.0],
		"last": [Vector3(0.5, 1.3, 5.6), Vector3(0.0, 1.5, 3.0), Vector3(0, 2.3, 0), 58.0],
	},
}

var kind := ""
var _k: Dictionary
var _t := -1.0
var _cam: Camera3D
var _hold: Node3D
var _model: Node3D
var _look: ToonLook
var _small: Node3D
var _small_look: ToonLook
var _small_energy: ShaderMaterial
var _parts: Array[MeshInstance3D] = []
var _energy: ShaderMaterial
var _wing_energy: ShaderMaterial
var _void: ShaderMaterial
var _white: ColorRect
var _lines: ShaderMaterial
var _flow := 0.0
var _jolt := 0.0
var _flash := 1.0
var _fires := {}
var _shed: CPUParticles3D
var _sound: AudioStreamPlayer
var _done := {}

signal framed

static func play(parent: Node, who: String) -> void:
	var s := Transformation.new()
	s.kind = who
	s.process_mode = Node.PROCESS_MODE_PAUSABLE
	parent.add_child(s)
	var before := parent.get_viewport().get_camera_3d()
	s._build()
	while s._t < LENGTH:
		await s.framed
	if is_instance_valid(before):
		before.make_current()
	s.queue_free()

func _build() -> void:
	_k = KINDS[kind]
	global_position = FAR
	global_rotation = Vector3.ZERO

	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 40.0
	sphere.height = 80.0
	ball.mesh = sphere
	_void = ShaderMaterial.new()
	_void.shader = load("res://shaders/evolve_void.gdshader")
	for i in 4:
		_void.set_shader_parameter("c%d" % i, Color(_k["void"][i]))
	ball.material_override = _void
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)

	_hold = Node3D.new()
	add_child(_hold)
	_hold.position.y = _k.up
	_hold.rotation.y = PI
	_model = (load("res://models/evolve/%s.glb" % kind) as PackedScene).instantiate() as Node3D
	_hold.add_child(_model)
	_look = ToonLook.evolved(_model, 100.0)
	_energy = _make_energy()
	_wing_energy = _make_energy()
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if m.name.begins_with("Fire"):
			_fires[m] = m.scale
			m.visible = false
			continue
		_parts.append(m)
		_overlay(m, _wing_energy if m.name.begins_with("Wing") else _energy)
		for i in m.get_blend_shape_count():
			m.set_blend_shape_value(i, 1.0 if m.mesh.get_blend_shape_name(i).begins_with("Old") else 0.0)
	_model.visible = false
	_small = (load("res://models/%s.glb" % kind) as PackedScene).instantiate() as Node3D
	_hold.add_child(_small)
	_small_look = ToonLook.new(_small, _k.small)
	_small_energy = _make_energy()
	for m: MeshInstance3D in _small.find_children("*", "MeshInstance3D", true, false):
		_overlay(m, _small_energy)
	for l: ToonLook in [_look, _small_look]:
		l.set_param("gloom", 0.15)

	_lamp(Vector3(3.5, 4.5, 4.0), Color(_k.hot), 2.4)
	_lamp(Vector3(-4.5, 1.0, -3.0), Color(_k.mid), 3.0)
	_shed = FX.sprite_particles(FX.Shape.FLAME, Color(_k.mid), 40, 0.16, 0.7, 1.6)
	add_child(_shed)
	_shed.position = Vector3(0, -0.5, 0)
	_shed.direction = Vector3.UP
	_shed.spread = 12.0
	_shed.gravity = Vector3.ZERO
	_shed.initial_velocity_min = 7.0
	_shed.initial_velocity_max = 13.0
	_shed.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_shed.emission_sphere_radius = 2.4
	_shed.emitting = true

	_cam = Camera3D.new()
	_cam.far = 200.0
	_cam.near = 0.03
	add_child(_cam)

	var over := CanvasLayer.new()
	over.layer = 5
	add_child(over)
	var streaks := _full(over)
	_lines = ShaderMaterial.new()
	_lines.shader = load("res://scripts/speed_lines.gdshader")
	streaks.material = _lines
	_white = _full(over)
	_white.color = Color(_k.hot)

	_sound = AudioStreamPlayer.new()
	_sound.stream = load("res://sfx/evolve_cue.wav")
	_sound.volume_db = -2.0
	_sound.pitch_scale = {"moth": 1.0, "sponge": 1.0, "wax_drip": 1.0}[kind]
	add_child(_sound)
	_sound.play()
	_t = 0.0
	_process(0.0)
	_cam.make_current()

func _full(over: CanvasLayer) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(r)
	return r

## Light goes over every surface except the drawn face, so the eyes stay on top.
func _overlay(m: MeshInstance3D, light: ShaderMaterial) -> void:
	for i in m.mesh.get_surface_count():
		var mat := m.get_surface_override_material(i) as ShaderMaterial
		if mat == null or int(mat.get_shader_parameter("mode") if mat.get_shader_parameter("mode") != null else 0) == 1:
			continue
		var copy := mat.duplicate() as ShaderMaterial
		var ink := (mat.next_pass.duplicate() if mat.next_pass else null) as ShaderMaterial
		if ink:
			ink.next_pass = light
			copy.next_pass = ink
		else:
			copy.next_pass = light
		m.set_surface_override_material(i, copy)

func _make_energy() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/energy.gdshader")
	m.set_shader_parameter("hot", Color(_k.hot))
	m.set_shader_parameter("mid", Color(_k.mid))
	return m

func _lamp(at: Vector3, color: Color, energy: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = 14.0
	add_child(l)
	l.position = at

## True the first time the clock passes `when`.
func _at(what: String, when: float) -> bool:
	if _t < when or _done.has(what):
		return false
	_done[what] = true
	return true

## 1 while it's still the old shape, 0 when grown. Dips below on the way: overshoot.
func _fold(since: float) -> float:
	if since <= 0.0:
		return 1.0
	var x := since / 0.16
	return exp(-x * 1.15) * cos(x * 1.5) if since < 1.4 else 0.0

func _light(since: float) -> float:
	if since < 0.0:
		return smoothstep(-0.55, -0.05, since) * 0.95
	return 1.0 - smoothstep(0.10, 0.62, since)

func _process(delta: float) -> void:
	framed.emit()
	if _t < 0.0:
		return
	_t += delta
	var spin: Array = _k.spin
	var heat := smoothstep(spin[0], LENGTH, _t)
	_flow += delta * (0.55 + heat * 1.0)
	_void.set_shader_parameter("flow", _flow)
	_void.set_shader_parameter("heat", heat)

	var charge := Vector4.ZERO
	var strain := 0.0
	for g: Array in _k.grow:
		var region: int = g[0]
		var since: float = _t - g[1]
		var fold := _fold(since)
		strain = maxf(strain, smoothstep(-0.5, 0.0, since) if since < 0.0 else 0.0)
		if kind == "moth" and region == 3:
			_wing_energy.set_shader_parameter("charge", Vector4(1, 1, 1, 1) * _light(since))
			for m in _parts:
				if m.name.begins_with("Wing"):
					m.set_blend_shape_value(0, fold)
		else:
			charge[region] = _light(since)
			var i := _parts[_body()].find_blend_shape_by_name("Old%d" % region)
			if i >= 0:
				_parts[_body()].set_blend_shape_value(i, fold)
		if _at("grow%d" % region, g[1]):
			_hit(0.55)
	_energy.set_shader_parameter("charge", charge)

	var first: float = _k.grow[0][1]
	_small_energy.set_shader_parameter("charge", Vector4.ONE * _light(minf(_t - first, -0.001)))
	if _at("swap", first):
		_small.visible = false
		_model.visible = true

	# Face: shuts its eyes, and what opens is something else.
	var face := 2
	if _t > 0.30 and _t < 0.66:
		face = 1
	elif _t >= 0.66:
		face = 0 if _t < spin[0] else 3
	if _at("eyes", 0.66):
		for m in _small_look._faces:
			m.set_shader_parameter("drawn", ToonLook.FACES_EVOLVED)
		_hit(0.25)
	for m in _look._faces + _small_look._faces:
		m.set_shader_parameter("expression", float(face))
	_look.lava.set_shader_parameter("heat", heat)

	# The candles on his arms catch one after the other.
	var n := 0
	for f: Node3D in _fires:
		var k := clampf((_t - 4.15 - n * 0.22) / 0.2, 0.0, 1.0)
		f.visible = k > 0.0
		f.scale = _fires[f] * maxf(k * (1.0 + 0.6 * sin(k * PI)), 0.01)
		if _at("fire%d" % n, 4.15 + n * 0.22):
			Sfx.play("ignite", -3.0, 1.0 + n * 0.15)
		n += 1

	_pose(strain, heat)
	_shoot(spin, delta)

	if _at("roar", LENGTH - 0.75):
		_hit(1.0)
		Sfx.play({"moth": "screech", "sponge": "slag_roar", "wax_drip": "slag_roar"}[kind], -3.0, {"moth": 1.1, "sponge": 1.5, "wax_drip": 1.15}[kind])
	_flash = move_toward(_flash, 0.0, delta * 3.2)
	var out := smoothstep(LENGTH - 0.22, LENGTH - 0.04, _t)
	_white.color.a = maxf(_flash, out)
	_lines.set_shader_parameter("strength", maxf(heat, _jolt))

func _body() -> int:
	for i in _parts.size():
		if _parts[i].name.begins_with("Body"):
			return i
	return 0

func _hit(amount: float) -> void:
	_jolt = maxf(_jolt, amount)
	_flash = maxf(_flash, amount * 0.35)

func _pose(strain: float, heat: float) -> void:
	var shiver := Vector3(sin(_t * 91.0), sin(_t * 77.0), 0) * (0.02 * strain + 0.03 * _jolt)
	_model.position = shiver
	_small.position = shiver
	# Crouches into each change and is thrown open by it.
	var squash := 1.0 - 0.07 * strain + 0.09 * _jolt
	_hold.scale = Vector3(2.0 - squash, squash, 2.0 - squash)
	_model.rotation.x = -0.10 * strain + 0.16 * _jolt
	if kind == "moth":
		var spread := _fold(_t - 2.75)
		var beat := lerpf(0.12 + sin(_t * 17.0) * 0.38 * heat, -1.15, clampf(spread, -0.4, 1.0))
		(_model.find_child("WingL") as Node3D).rotation.z = beat
		(_model.find_child("WingR") as Node3D).rotation.z = -beat
		_model.rotation.x += 0.2
		_small.rotation.x = 0.35
		(_small.find_child("WingL") as Node3D).rotation.z = 0.2 + sin(_t * 40.0) * 0.5
		(_small.find_child("WingR") as Node3D).rotation.z = -0.2 - sin(_t * 40.0) * 0.5
	var body := _parts[_body()]
	var roar := smoothstep(LENGTH - 0.85, LENGTH - 0.65, _t)
	if kind == "sponge":
		body.set("blend_shapes/Up", 0.0)
		_model.rotation.z = sin(_t * 30.0) * 0.03 * roar

func _shoot(spin: Array, delta: float) -> void:
	_jolt = move_toward(_jolt, 0.0, delta * 2.6)
	var from := Vector3.ZERO
	var at := Vector3.ZERO
	var lens := 50.0
	var last := LENGTH - 0.75
	if _t >= last:
		var l: Array = _k.last
		var k := 1.0 - pow(1.0 - (_t - last) / 0.75, 3.0)
		from = l[0].lerp(l[1], k)
		at = l[2]
		lens = lerpf(l[3], l[3] + 14.0, k)
	elif _t >= spin[0]:
		var k: float = (_t - spin[0]) / (last - spin[0])
		var turn := lerpf(-2.6, TAU, k * k * (3.0 - 2.0 * k)) 
		var far := lerpf(spin[1], spin[2], k)
		from = Vector3(sin(turn) * far, lerpf(spin[3], spin[4], k), cos(turn) * far)
		at = Vector3(0, _k.last[2].y * lerpf(0.75, 0.85, k), 0)
		lens = spin[5]
	else:
		var shots: Array = _k.shots
		for i in shots.size():
			var next: float = shots[i + 1][0] if i + 1 < shots.size() else spin[0]
			if _t >= shots[i][0] and _t < next:
				var s: Array = shots[i]
				var k: float = smoothstep(0.0, 1.0, (_t - s[0]) / (next - s[0]))
				from = s[1].lerp(s[2], k)
				at = s[3].lerp(s[4], k)
				lens = lerpf(s[5], s[6], k)
	_cam.position = from + Vector3(sin(_t * 71.0), cos(_t * 63.0), 0) * _jolt * _jolt * 0.10
	_cam.fov = lens + _jolt * 5.0
	_cam.look_at(global_position + at)
	# The sparks stay behind it, out of the lens.
	_shed.position = -Vector3(from.x, 0, from.z).normalized() * 3.0 + Vector3.UP * -0.5
	_cam.rotate_object_local(Vector3.BACK, sin(_t * 1.7) * 0.07)
