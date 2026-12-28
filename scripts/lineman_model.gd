class_name LinemanModel
extends Node3D

## A foot, or in his second form the tip of a leg, came down. `at` is where.
signal stepped(at: Vector3)
## A drop from his eye hit the floor.
signal wept(at: Vector3)

## The Lineman's body. None of his pieces touch: every one hangs loose on its own
## spring, and wires (landlines.gd) are strung between them.
## A pose is a Dictionary of joint -> rotation, like the Conductor's. Joints left out go
## back to SAD, or to WILD once he has changed. "hips" moves all of him, "handr_at" and
## "handl_at" pull a hand to a spot, "sling" (x, 0 to 1) makes the lantern fly out in line
## with his arm, "leg0_at" to "leg3_at" a spider leg, and "lamp0_at" to
## "lamp3_at" bend a post so its lamp hangs over a spot (all in model space).

const SKIN := preload("res://shaders/lineman.gdshader")
const LINE := preload("res://shaders/conductor_outline.gdshader")
const LAMP := preload("res://shaders/lineman_lamp.gdshader")
const HALO := preload("res://shaders/lineman_halo.gdshader")
const TALL := 19.0

const JOINTS := {
	"bar": "Bar", "head": "Head", "hat": "Hat", "armr": "ArmR", "forer": "ForeR", "claw0": "Claw0", "claw1": "Claw1", "claw2": "Claw2",
	"arml": "ArmL", "forel": "ForeL", "ribs": "", "browr": "BrowR", "browl": "BrowL",
}

const SAD := {
	"hips": Vector3.ZERO, "body": Vector3(-0.05, 0, 0), "bar": Vector3(-0.10, 0, 0.03), "head": Vector3(-0.16, 0, 0.09), "hat": Vector3(-0.05, 0, 0.04),
	"armr": Vector3(0.03, 0, -0.02), "forer": Vector3(0.05, 0, 0.0), "claw0": Vector3.ZERO, "claw1": Vector3.ZERO, "claw2": Vector3.ZERO,
	"arml": Vector3(0.03, 0, 0.02), "forel": Vector3(0.05, 0, 0.0), "ribs": Vector3.ZERO, "sling": Vector3.ZERO, "browr": Vector3(0, 0, -0.46), "browl": Vector3(0, 0, 0.40),
}
## Up on the four posts, arms spread, head pushed forward.
const WILD := {
	"hips": Vector3(0, 2.35, 0), "body": Vector3(-0.10, 0, 0), "bar": Vector3(-0.10, 0, 0), "head": Vector3(0.02, 0, 0), "hat": Vector3(0.04, 0, 0.05),
	"armr": Vector3(0.30, 0.20, 0.35), "forer": Vector3(0.85, 0.0, 0.75), "claw0": Vector3(0.2, 0, 0.45), "claw1": Vector3(0.55, 0, 0), "claw2": Vector3(0.0, 0, -0.45),
	"arml": Vector3(0.15, 0.0, -0.20), "forel": Vector3(0.10, 0.0, -2.05), "ribs": Vector3(0, 0, 0.10), "sling": Vector3.ZERO, "browr": Vector3(0, 0, 0.42), "browl": Vector3(0, 0, -0.42),
}

## The four posts on his back. root: where they leave him, a and b: which way their two
## halves point, x is outwards. foot: where that leg stands in his second form.
const POSTS := [
	{"root": Vector3(1.45, 7.6, 0.75), "a": Vector3(0.09, 1, 0.03), "b": Vector3(0.21, 1, -0.02), "foot": Vector3(4.3, 0, -4.2), "one": 3.4, "two": 4.4},
	{"root": Vector3(-1.45, 7.6, 0.75), "a": Vector3(-0.12, 1, 0.05), "b": Vector3(-0.17, 1, -0.04), "foot": Vector3(-4.3, 0, -4.2), "one": 3.4, "two": 5.5},
	{"root": Vector3(2.5, 6.6, 1.15), "a": Vector3(0.80, 0.72, 0.18), "b": Vector3(0.70, 0.78, 0.10), "foot": Vector3(6.2, 0, 3.6), "one": 2.9, "two": 3.0},
	{"root": Vector3(-2.5, 6.4, 1.15), "a": Vector3(-0.84, 0.60, 0.18), "b": Vector3(-0.78, 0.62, 0.10), "foot": Vector3(-6.2, 0, 3.6), "one": 2.9, "two": 3.0},
]
const LEG := 11.0
## Which pieces hang loose, how stiff their spring is and how far they may drift.
const LOOSE := {
	"RibR": [60.0, 0.55], "RibL": [54.0, 0.55], "InR": [48.0, 0.5], "InL": [52.0, 0.5], "Spine": [70.0, 0.4], "Phone": [22.0, 0.8], "Bar": [90.0, 0.4], "Head": [70.0, 0.35],
	"Hat": [80.0, 0.30], "ArmR": [80.0, 0.35], "ArmL": [80.0, 0.35], "ForeR": [90.0, 0.3], "ForeL": [90.0, 0.3], "Goose0": [120.0, 0.3], "Goose1": [120.0, 0.3], "Goose2": [120.0, 0.3], "Goose3": [120.0, 0.3],
}
## Things that always hang straight down, and how quickly they swing.
const HANGING := {"Lantern": 9.0, "HatCord": 26.0, "Tear": 34.0}
const DEAD := ["BeadInLa", "BeadForeLb", "BeadG3", "BeadForeRa"]

var model: Node3D
var lines: Landlines
var pose := {}
## 0: sad. 1: up on four legs. Set it with change().
var wild := 0.0
## How far each post has come down to be a leg, 0 to 1.
var down: Array[float] = [0.0, 0.0, 0.0, 0.0]
## 1: the phone rings.
var ringing := 0.0
## Where he looks, in model space. Vector3.INF: nowhere, at the floor.
var look := Vector3.INF
## 0 to 1: how much light he has left in him.
var charge := 1.0
var flinch := 0.0
## Rocks and jerks him, like current runs through him.
var twitch := 0.0
## His eyes: 0 open as he feels, 1 shut.
var shut := 0.0
var off_hook := true
var skins: Array[ShaderMaterial] = []
var lamps := {}

var _n := {}
var _rest := {}
var _spring := {}
var _swing := {}
var _glass: ShaderMaterial
var _shine: ShaderMaterial
var _t := 0.0
var _blink := 3.0
var _tear := 0.0
var _feet := {}
var _tips := []
var _wire := {}
var _phone_at := Vector3.ZERO
var _phone_v := Vector3.ZERO
var _was := Vector3.INF
var _speed := Vector3.ZERO
var _lights: Array[OmniLight3D] = []
var _fake_drop: MeshInstance3D
var _drop_v := 0.0

func _ready() -> void:
	model = (load("res://models/lineman.glb") as PackedScene).instantiate()
	add_child(model)
	for n: Node3D in model.find_children("*", "Node3D", true, false):
		_n[str(n.name)] = n
		_rest[str(n.name)] = n.position
	for extra: String in ["Bird", "Shoes", "Handset"]:
		_n[extra].reparent(self)
	_dress()
	_n["MouthMad"].visible = false
	pose = SAD.duplicate()
	_plant()
	_pose_all(0.016)
	_string()
	_phone_at = to_global(Vector3(-2.35, 0.36, -2.3))

func joint(n: String) -> Node3D:
	return _n[n]

func _dress() -> void:
	var palettes := [load("res://models/textures/palette_lineman.png"), load("res://models/textures/palette_lineman_wild.png")]
	var skin := ShaderMaterial.new()
	skin.shader = SKIN
	skin.set_shader_parameter("palette", palettes[0])
	skin.set_shader_parameter("palette_after", palettes[1])
	skin.set_shader_parameter("tall", TALL)
	var ink := ShaderMaterial.new()
	ink.shader = LINE
	ink.set_shader_parameter("width", 0.045)
	skin.next_pass = ink
	_glass = ShaderMaterial.new()
	_glass.shader = LAMP
	_glass.next_pass = ink
	skins.assign([skin, ink])
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false) + find_children("*", "MeshInstance3D", false, false):
		for i in mi.mesh.get_surface_count():
			var kind := mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			mi.set_surface_override_material(i, skin if kind == "Post" else _glass)
			if kind == "Glow":
				var size := maxf(mi.mesh.get_aabb().size.x, mi.mesh.get_aabb().size.y)
				lamps[str(mi.name)] = {"node": mi, "base": 0.0 if str(mi.name) in DEAD else 1.0, "lit": 1.0, "seed": randf() * 40.0, "halo": _halo(mi, size)}
			elif kind == "Tear" or kind == "Zap":
				mi.set_instance_shader_parameter("wild", 1.0)
	for i: Array in [["Glass", 15.0, 3.2], ["EyeR", 11.0, 1.6], ["BeadG0", 14.0, 2.4]]:
		var l := OmniLight3D.new()
		l.light_color = Color("ffb45e")
		l.omni_range = i[1]
		l.light_energy = i[2]
		l.set_meta("power", i[2])
		(_n[i[0]] as Node3D).add_child(l)
		l.position = Vector3(0, 0, -1.4)
		_lights.append(l)

func _halo(on: Node3D, size: float) -> MeshInstance3D:
	var h := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	h.mesh = quad
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.extra_cull_margin = 6.0
	if _shine == null:
		_shine = ShaderMaterial.new()
		_shine.shader = HALO
	h.material_override = _shine
	on.add_child(h)
	h.scale = Vector3.ONE * (size * 1.15 + 0.55)
	h.set_instance_shader_parameter("seed", randf() * 20.0)
	return h

# ---------------------------------------------------------------- the wires

func _tie(a: String, b: String, slack: float, color: Color, thick := 0.05, key := "", turns := 0.0) -> void:
	var w := lines.hang(_n[a], _n[b], slack, color, thick, turns, turns < 0.5)
	if key != "":
		_wire[key] = w

func _string() -> void:
	lines = Landlines.new()
	add_child(lines)
	lines.floor_y = global_position.y
	var red := Color("c8362f")
	var orange := Color("f0703c")
	var blue := Color("474a86")
	# What holds him together.
	for s: String in ["R", "L"]:
		_tie("An_Rib%sa" % s, "An_Bar%s" % s, 0.10, red)
		_tie("An_Rib%sb" % s, "An_Bow%s" % s, 0.10, red)
		_tie("An_In%sa" % s, "An_Bar%sm" % s, 0.10, red)
		_tie("An_In%sb" % s, "An_Bow%sm" % s, 0.10, blue)
		_tie("An_Bar%s" % s, "An_Arm%s" % s, 0.35, red)
		_tie("An_Bar%sm" % s, "An_Arm%s" % s, 0.30, blue)
		_tie("An_Head%s" % s, "An_Bar%sm" % s, 0.25, red, 0.045)
	_tie("BeadRibR", "BeadInR", 0.30, red)
	_tie("BeadInLa", "BeadRibL", 0.35, orange)
	_tie("BeadInLb", "BeadForeLb", 0.10, blue)
	_tie("BeadRibR", "BeadForeRb", 0.25, blue, 0.05, "shoes")
	_tie("An_Bar" + "R", "An_WriR", 0.10, red)
	_tie("An_BarL", "An_ForeL", 0.16, orange)
	_tie("An_Spa", "An_BarB", 0.1, blue)
	_tie("An_Spb", "An_BowB", 0.1, blue)
	_tie("An_BarB", "An_Phone", 0.02, red)
	_tie("An_Cord", "An_Hand", 0.9, red, 0.036, "cord", 22.0)
	# What holds him up: his own lamps have him on strings.
	_tie("An_B0", "An_B1", 0.10, red, 0.05, "bird")
	_tie("An_H0", "An_HatT", 0.06, blue, 0.05, "string0")
	_tie("An_H1", "An_HatT", 0.10, red, 0.05, "string1")
	_tie("An_G0", "An_ArmR", 0.03, red, 0.05, "string2")
	_tie("An_G1", "An_ArmL", 0.03, red, 0.05, "string3")
	_tie("An_G2", "An_WriR", 0.10, blue, 0.05, "string4")
	_tie("An_G3", "An_WriL", 0.12, orange, 0.05, "string5")
	_wire["cord"].fixed = true
	lines.weave()

# ---------------------------------------------------------------- changing

## 0 to 1: the current climbs him, the posts come down, the hat flips up. The order of
## it is his own; the scene only runs this from 0 to 1.
func change(k: float) -> void:
	wild = k
	for m in skins:
		m.set_shader_parameter("burn_line", -2.0 if k <= 0.0 else lerpf(-0.5, TALL + 3.0, smoothstep(0.05, 0.75, k)))
	for i in 4:
		var start: float = [0.10, 0.22, 0.34, 0.46][i]
		var was := down[i]
		down[i] = clampf((k - start) / 0.34, 0.0, 1.0)
		if was < 1.0 and down[i] >= 1.0:
			stepped.emit(_tip(i))
	var up := smoothstep(0.55, 0.85, k)
	var hat: MeshInstance3D = _n["Hat"]
	hat.set_blend_shape_value(0, up + sin(up * PI * 3.0) * 0.12 * (1.0 - up))
	_n["MouthMad"].visible = k > 0.62
	_n["MouthSad"].visible = k <= 0.62
	_n["Tear"].visible = k < 0.30
	if k > 0.12 and not _wire["string0"].gone and _wire["string0"].b != null:
		for i in 6:
			lines.snap(_wire["string%d" % i], true, Vector3(randf_range(-5, 5), 9, randf_range(-5, 5)))
	if k <= 0.0 and _wire["string0"].b == null:
		for i in 6:
			var w: Landlines.Wire = _wire["string%d" % i]
			w.b = _n[["An_HatT", "An_HatT", "An_ArmR", "An_ArmL", "An_WriR", "An_WriL"][i]]
			w.fixed = false
	lines.set_live(smoothstep(0.1, 0.5, k))
	for i: String in lamps:
		var on: float = 1.0 if k > 0.5 else 0.0
		(lamps[i]["node"] as MeshInstance3D).set_instance_shader_parameter("wild", on)
		(lamps[i]["halo"] as MeshInstance3D).set_instance_shader_parameter("wild", on)
	for l in _lights:
		l.light_color = Color("ffb45e").lerp(Color("8ff0d0"), smoothstep(0.4, 0.6, k))

func flash(k: float) -> void:
	skins[0].set_shader_parameter("flash", k)
	_glass.set_shader_parameter("flash", k)

## 1: only his lamps show.
func set_dark(k: float) -> void:
	skins[0].set_shader_parameter("dark", k)

## `to` over how he stands, blended by `speed`.
func go(to: Dictionary, delta: float, speed := 8.0) -> void:
	var k := 1.0 - exp(-speed * delta)
	var w := smoothstep(0.35, 0.9, wild)
	for j: String in SAD:
		var want: Vector3 = to.get(j, (SAD[j] as Vector3).lerp(WILD[j], w))
		pose[j] = (pose.get(j, SAD[j]) as Vector3).lerp(want, k)
	for j: String in ["handr_at", "handl_at", "leg0_at", "leg1_at", "leg2_at", "leg3_at", "lamp0_at", "lamp1_at", "lamp2_at", "lamp3_at"]:
		var pinned: Variant = to.get(j)
		pose[j + "_on"] = move_toward(pose.get(j + "_on", 0.0), 1.0 if pinned != null else 0.0, delta * speed * 0.5)
		if pinned != null:
			pose[j] = (pose.get(j, pinned) as Vector3).lerp(pinned, k) if pose[j + "_on"] > 0.05 else pinned

func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_t += delta
	if _was == Vector3.INF:
		_was = global_position
	_speed = _speed.lerp((global_position - _was) / delta, 1.0 - exp(-10.0 * delta))
	_was = global_position
	lines.floor_y = global_position.y
	lines.shaking = maxf(twitch * 0.8, ringing * 0.12 * wild)
	for m in skins:
		m.set_shader_parameter("floor_y", global_position.y)
	_pose_all(delta)
	_ride()

# ---------------------------------------------------------------- the body

func _pose_all(delta: float) -> void:
	var w := smoothstep(0.35, 0.9, wild)
	var sad := 1.0 - w
	var p := pose
	# He breathes slowly, with a sigh in it: up a little, then down for longer.
	var b := fmod(_t / 4.6, 1.0)
	var breath := (smoothstep(0.0, 0.32, b) - smoothstep(0.38, 0.95, b)) * sad + (sin(_t * 5.2) * 0.5 + 0.5) * w * 0.6
	var jerk := Vector3(sin(_t * 83.0), sin(_t * 71.0 + 2.0), sin(_t * 97.0 + 1.0)) * (twitch * 0.10 + ringing * 0.012 * w)
	var body: Node3D = _n["Body"]
	body.position = _rest["Body"] + p["hips"] + Vector3(0, breath * 0.05 + sin(_t * 1.7) * 0.10 * w, 0) + jerk
	body.rotation = p["body"] + Vector3(-0.08 * flinch, 0.05 * flinch, sin(_t * 0.6) * 0.012 * sad) + jerk * 0.4
	for j: String in JOINTS:
		if JOINTS[j] != "":
			(_n[JOINTS[j]] as Node3D).rotation = p[j]
	var bar: Node3D = _n["Bar"]
	bar.position = _rest["Bar"] + Vector3(0, breath * 0.22 - 0.06 * sad, 0)
	bar.rotation += Vector3(breath * 0.05, sin(_t * 0.5) * 0.03, sin(_t * 0.42) * 0.02)
	for i: String in ["Head", "Hat", "ArmR", "ArmL", "ForeR", "ForeL"]:
		_n[i].position = _rest[i]
	var head: Node3D = _n["Head"]
	head.rotation += Vector3(-0.05 + breath * 0.07 + 0.03 * sin(_t * 0.7), 0.06 * sin(_t * 0.37), 0.03 * sin(_t * 0.53)) * sad + jerk * 0.8
	if look != Vector3.INF:
		var d := look - Vector3(0, head.global_position.y - global_position.y, 0)
		head.rotation.y += clampf(atan2(-d.x, -d.z), -0.6, 0.6) * (0.35 + 0.35 * w)
		head.rotation.x += clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.55, 0.4) * 0.35
	# The ribs open with his breath, and wide once he is angry.
	var open: float = (p["ribs"] as Vector3).z + breath * 0.02
	for s: String in ["R", "L"]:
		var k := 1.0 if s == "R" else -1.0
		_n["Rib" + s].rotation = Vector3(0, 0, open * k)
		_n["Rib" + s].position = _rest["Rib" + s] + Vector3(open * 2.2 * k, breath * 0.10, 0)
		_n["In" + s].rotation = Vector3(0, open * -1.2 * k, open * 0.8 * k)
		_n["In" + s].position = _rest["In" + s] + Vector3(open * 3.4 * k, breath * 0.08, 0)
	_n["Spine"].position = _rest["Spine"] + Vector3(0, breath * 0.08, 0)
	_n["Spine"].rotation = Vector3.ZERO
	_n["Phone"].position = _rest["Phone"] + Vector3(0, sin(_t * 0.9) * 0.05, 0)
	_n["Phone"].rotation = Vector3(0.05 * sin(_t * 0.8), 0.10 * sin(_t * 0.47), 0.05 * sin(_t * 0.61)) * sad + Vector3(0, 0, sin(_t * 62.0) * 0.10) * ringing
	_n["Wheel"].rotation = Vector3.ZERO
	_loosen("Spine", delta)
	for i: String in ["RibR", "RibL", "InR", "InL", "Phone", "Bar"]:
		_loosen(i, delta)
	for i: String in ["Head", "Hat", "ArmR", "ArmL"]:
		_loosen(i, delta)
	for s: String in ["r", "l"]:
		var on: float = p.get("hand%s_at_on" % s, 0.0)
		if on > 0.0:
			_arm(s.to_upper(), p["hand%s_at" % s], smoothstep(0.0, 1.0, on))
	_loosen("ForeR", delta)
	_loosen("ForeL", delta)
	_hang_all(delta)
	_posts(delta, w)
	_legs(delta, w)
	_face(delta, w)
	_glow(delta, w)
	_handset(delta, w)

## A piece on a spring: it comes after him, and keeps going when he stops.
func _loosen(n: String, delta: float) -> void:
	var node: Node3D = _n[n]
	var want := node.global_position
	if not is_inside_tree():
		return
	var s: Array = _spring.get(n, [want, Vector3.ZERO])
	if (s[0] as Vector3).distance_squared_to(want) > 25.0:
		s[0] = want
	var how: Array = LOOSE[n]
	var left := delta
	while left > 0.0:
		var h := minf(left, 1.0 / 90.0)
		left -= h
		s[1] += ((want - s[0]) * how[0] - s[1] * (3.2 + how[0] * 0.05)) * h
		s[0] += s[1] * h
	var off := ((s[0] as Vector3) - want).limit_length(how[1])
	s[0] = want + off
	_spring[n] = s
	node.global_position = want + off
	var o := global_basis.orthonormalized().inverse() * off
	node.rotation += Vector3(-o.z, 0, o.x) * 0.32

func _hang_all(delta: float) -> void:
	for n: String in HANGING:
		var node: Node3D = _n[n]
		var s: Array = _swing.get(n, [Vector2.ZERO, Vector2.ZERO, node.global_position, Vector3.ZERO])
		var v: Vector3 = (node.global_position - s[2]) / maxf(delta, 0.001)
		if v.length() > 60.0:
			v = s[3]
		var acc := global_basis.orthonormalized().inverse() * (v - (s[3] as Vector3))
		s[3] = v
		s[2] = node.global_position
		var k: float = HANGING[n]
		# The knot moves one way, what hangs on it stays behind.
		s[1] += Vector2(acc.z, -acc.x).limit_length(3.0) * 0.20
		s[1] += (-(s[0] as Vector2) * k - (s[1] as Vector2) * 1.9) * delta
		s[0] = ((s[0] as Vector2) + (s[1] as Vector2) * delta).limit_length(1.5)
		_swing[n] = s
		var up := (node.get_parent() as Node3D).global_basis.orthonormalized().inverse()
		var hangs := Basis.from_euler(Vector3(s[0].x, 0.12 * sin(_t * 0.7) if n == "Lantern" else 0.0, s[0].y))
		var sling: float = (pose["sling"] as Vector3).x if n == "Lantern" else 0.0
		if sling > 0.01:
			# He swings it: it flies out in line with his arm.
			var mine := global_basis.orthonormalized().inverse()
			var out := (mine * (node.global_position - (node.get_parent() as Node3D).global_position)).normalized()
			var far := (Vector3.DOWN.slerp(out, sling) if absf(out.y) < 0.98 else (Vector3.DOWN * (1.0 - sling) + out * sling + Vector3(-0.35, 0, 0.1) * sling)).normalized()
			hangs = Basis(hangs.get_rotation_quaternion().slerp(Quaternion(Vector3.DOWN, far), minf(sling * 3.0, 1.0)))
		node.basis = up * global_basis.orthonormalized() * hangs

## Two bones: the upper one from where it is tied, the lower one to `at`.
func _arm(s: String, at: Vector3, on: float) -> void:
	var arm: Node3D = _n["Arm" + s]
	var fore: Node3D = _n["Fore" + s]
	var mine := global_transform.orthonormalized()
	var up := mine.affine_inverse() * (arm.get_parent() as Node3D).global_transform.orthonormalized()
	var from := mine.affine_inverse() * arm.global_position
	var one: Vector3 = _rest["Fore" + s]
	var two: Vector3 = _n["An_Wri" + s].position
	var q := _bend(from, at, one, two, Vector3(1.0 if s == "R" else -1.0, 0.5, 0.6))
	var a := up.basis.inverse() * q[0]
	var f := q[0].inverse() * q[1]
	arm.basis = Basis(arm.quaternion.slerp(a.get_rotation_quaternion(), on))
	fore.basis = Basis(fore.quaternion.slerp(f.get_rotation_quaternion(), on))

# ---------------------------------------------------------------- the posts on his back

func _tip(i: int) -> Vector3:
	return to_global(_tips[i]) if _tips.size() > i else global_position

func _posts(delta: float, w: float) -> void:
	var body: Node3D = _n["Body"]
	var inv := body.transform.affine_inverse()
	if _tips.is_empty():
		_tips.resize(4)
	for i in 4:
		var c: Dictionary = POSTS[i]
		var s := 1.0 if i % 2 == 0 else -1.0
		var root: Vector3 = body.transform * ((c["root"] as Vector3) - (_rest["Body"] as Vector3))
		# Sad: they arch over him and nod in the wind.
		var nod := Vector3(sin(_t * 0.62 + i * 1.7) * 0.035, 0, sin(_t * 0.47 + i * 2.3) * 0.03) + Vector3(-_speed.x, 0, -_speed.z).limit_length(6.0) * 0.012
		var a := ((c["a"] as Vector3) + nod * 0.5).normalized()
		var b := ((c["b"] as Vector3) + nod * 1.4).normalized()
		var k: float = down[i]
		var out := Vector3(s, 0, 0)
		var bow: float = smoothstep(0.0, 1.0, pose.get("lamp%d_at_on" % i, 0.0)) * (1.0 - k)
		if bow > 0.0:
			# The whole post bends over and holds its lamp above a spot.
			var over: Vector3 = (pose["lamp%d_at" % i] as Vector3) - root
			var way := Vector3(over.x, 0, over.z).normalized()
			var far := clampf(Vector2(over.x, over.z).length() - 2.4, 0.0, 6.5)
			a = a.lerp((way * far * 0.30 + Vector3.UP * 3.0).normalized(), bow).normalized()
			b = b.lerp((way * far * 0.70 + Vector3.UP * maxf(4.4 - far * 0.25, 1.0)).normalized(), bow).normalized()
			out = out.lerp(way, bow).normalized()
		if k > 0.0:
			var one: float = c["one"]
			var foot := to_local(_foot_at("leg%d" % i))
			var on: float = pose.get("leg%d_at_on" % i, 0.0)
			if on > 0.0:
				foot = foot.lerp(pose["leg%d_at" % i], smoothstep(0.0, 1.0, on))
			var far := foot - root
			var q := _bend(root, foot, Vector3(0, one, 0), Vector3(0, LEG, 0), Vector3(far.x * 0.55, 6.0, far.z * 0.55))
			# First they swing out and over, then the shaft shoots out of them into the floor.
			var e := smoothstep(0.0, 1.0, k)
			a = a.slerp(q[0].y, smoothstep(0.0, 0.7, k)).normalized()
			b = _over(b, q[1].y, Vector3(far.x, 0, far.z).normalized(), e)
			out = Vector3(far.x, 0, far.z).normalized().lerp(out, 0.3)
		var elbow := root + a * float(c["one"])
		var post_a: Node3D = _n["PostA%d" % i]
		var post_b: Node3D = _n["PostB%d" % i]
		post_a.transform = inv * Transform3D(_stand(a, out, s), root)
		post_b.transform = inv * Transform3D(_stand(b, out, s), elbow)
		var spike: Node3D = _n["Spike%d" % i]
		spike.visible = k > 0.45
		var long := lerpf(float(c["two"]) / LEG, 1.0, smoothstep(0.45, 0.95, k))
		spike.transform = inv * Transform3D(_stand(b, out, s).scaled_local(Vector3(1, long, 1)), elbow)
		var snap: Node3D = _n["Snap%d" % i]
		snap.visible = k > 0.02
		snap.transform = inv * Transform3D(_stand(a, out, s), elbow + a * 0.04)
		var goose: Node3D = _n["Goose%d" % i]
		var small := smoothstep(0.35, 0.8, k)
		# As a leg the lamp is only a twig on its side.
		var g := _stand(b, out, s)
		if small > 0.0:
			var level := _stand(Vector3.UP.lerp(out, 0.35).normalized(), out, s)
			g = Basis(g.get_rotation_quaternion().slerp(level.get_rotation_quaternion(), small))
		_n["HatPost"].position = (_rest["HatPost"] as Vector3) - Vector3(0, 0.62 * smoothstep(0.55, 0.85, wild), 0)
		goose.transform = inv * Transform3D(g.scaled_local(Vector3.ONE * lerpf(1.0, 0.42, small)), elbow + b * (float(c["two"]) - 0.05))
		_tips[i] = elbow + b * LEG * long
		_loosen("Goose%d" % i, delta)

## Turns from one way to another the long way round, over `side`.
func _over(from: Vector3, to: Vector3, side: Vector3, k: float) -> Vector3:
	var mid := (from + to * 0.3 + side * 1.6).normalized()
	return (from.slerp(mid, minf(k * 2.0, 1.0)) if k < 0.5 else mid.slerp(to, k * 2.0 - 1.0)).normalized()

func _stand(up: Vector3, side: Vector3, mirrored: float) -> Basis:
	var y := up.normalized()
	var x := (side - y * side.dot(y))
	if x.length_squared() < 0.0001:
		x = Vector3(1, 0, 0) - y * y.x
	x = x.normalized()
	# The outer posts are built mirrored, so x keeps its sign.
	x *= mirrored
	return Basis(x, y, x.cross(y))

# ---------------------------------------------------------------- feet

func _homes() -> Dictionary:
	var h := {"R": Vector3(1.45, 0, 0.0), "L": Vector3(-1.55, 0, 0.1)}
	for i in 4:
		h["leg%d" % i] = POSTS[i]["foot"]
	return h

func _plant() -> void:
	var h := _homes()
	for f: String in h:
		_feet[f] = {"at": to_global(h[f]), "from": to_global(h[f]), "to": to_global(h[f]), "k": 1.0}

func _foot_at(f: String) -> Vector3:
	return _feet[f]["now"] if _feet[f].has("now") else _feet[f]["at"]

## Feet stay where they are put. When he has moved too far off, one takes a step.
func _stride(names: Array, delta: float, reach: float, time: float, high: float, together: Array) -> void:
	var h := _homes()
	var lead := _speed * time * 0.9
	lead.y = 0.0
	for f: String in names:
		var foot: Dictionary = _feet[f]
		var home := to_global(h[f])
		if (foot["at"] as Vector3).distance_squared_to(home) > 400.0:
			foot["at"] = home
			foot["k"] = 1.0
		if foot["k"] < 1.0:
			foot["k"] = minf(foot["k"] + delta / time, 1.0)
			var k: float = foot["k"]
			var to: Vector3 = home + lead
			foot["to"] = (foot["to"] as Vector3).lerp(to, 0.25)
			var now: Vector3 = (foot["from"] as Vector3).lerp(foot["to"], smoothstep(0.0, 1.0, k))
			now.y = global_position.y + sin(pow(k, 0.8) * PI) * high
			foot["now"] = now
			if k >= 1.0:
				foot["at"] = foot["to"]
				foot["now"] = foot["to"]
				stepped.emit(foot["to"])
		else:
			foot["now"] = foot["at"]
			var gap := (foot["at"] as Vector3).distance_to(home + lead * 0.4)
			var free := true
			for other: String in names:
				if other != f and _feet[other]["k"] < (0.55 if not together.is_empty() else 1.0) and not (together.any(func(pair: Array) -> bool: return f in pair and other in pair)):
					free = false
			var worst := true
			for other: String in names:
				if other != f and _feet[other]["k"] >= 1.0 and (_feet[other]["at"] as Vector3).distance_to(to_global(h[other]) + lead * 0.4) > gap + 0.05:
					worst = together.any(func(pair: Array) -> bool: return f in pair and other in pair)
			if gap > reach and free and worst:
				foot["from"] = foot["at"]
				foot["to"] = home + lead
				foot["k"] = 0.0

func _legs(delta: float, w: float) -> void:
	if w < 0.5:
		_stride(["R", "L"], delta, 0.45, 0.42, 0.42, [])
	if down[3] > 0.0:
		_stride(["leg0", "leg1", "leg2", "leg3"], delta, 1.1, 0.20, 1.5, [["leg0", "leg3"], ["leg1", "leg2"]])
	else:
		var h := _homes()
		for i in 4:
			_feet["leg%d" % i] = {"at": to_global(h["leg%d" % i]), "from": Vector3.ZERO, "to": Vector3.ZERO, "k": 1.0}
	var body: Node3D = _n["Body"]
	for s: String in ["R", "L"]:
		var k := 1.0 if s == "R" else -1.0
		var one: Vector3 = _rest["Shin" + s]
		var two: Vector3 = _rest["Foot" + s]
		var hip: Vector3 = body.transform * ((_rest["Leg" + s] as Vector3) - (_rest["Body"] as Vector3))
		var ankle := to_local(_foot_at(s)) + Vector3(0, 0.78, 0)
		# Up on the posts his own feet only dangle.
		var loose := hip + Vector3(0.55 * k, -1.62 + 0.06 * sin(_t * 3.0 + k), 0.25 + 0.14 * sin(_t * 2.3 + k * 1.4)) - Vector3(_speed.x, 0, _speed.z).limit_length(8.0) * 0.05
		var lifted := smoothstep(0.30, 0.8, wild)
		ankle = ankle.lerp(loose, lifted)
		var q := _bend(hip, ankle, one, two, Vector3(-k * 0.9, 0.1, -0.6))
		_n["Leg" + s].transform = Transform3D(q[0], hip)
		_n["Shin" + s].basis = q[0].inverse() * q[1]
		var tilt := Basis.from_euler(Vector3(0.35 * sin(clampf(float(_feet[s]["k"]), 0.0, 1.0) * PI) - 0.3 * lifted, 0, 0.28 * k * lifted))
		_n["Foot" + s].basis = q[1].inverse() * tilt

func _bend(a: Vector3, b: Vector3, one: Vector3, two: Vector3, pole: Vector3) -> Array[Basis]:
	var l1 := one.length()
	var l2 := two.length()
	var d := b - a
	var len := clampf(d.length(), absf(l1 - l2) + 0.05, l1 + l2 - 0.01)
	var dir := d.normalized()
	var side := (pole - dir * pole.dot(dir)).normalized()
	var c := clampf((l1 * l1 + len * len - l2 * l2) / (2.0 * l1 * len), -1.0, 1.0)
	var mid := a + dir * l1 * c + side * l1 * sqrt(1.0 - c * c)
	return [_aim(one, mid - a), _aim(two, a + dir * len - mid)]

func _aim(rest: Vector3, to: Vector3) -> Basis:
	return Basis(Quaternion(rest.normalized(), to.normalized()))

# ---------------------------------------------------------------- face, lamps, phone

func _face(delta: float, w: float) -> void:
	_blink -= delta
	if _blink < -0.22:
		_blink = randf_range(2.6, 6.0)
	var closed := maxf(shut, smoothstep(0.0, 0.08, -_blink) * (1.0 - smoothstep(0.14, 0.22, -_blink)) * (1.0 - w))
	var heavy := 0.05 * sin(_t * 0.5)
	_n["LidR"].rotation = Vector3(lerpf(0.30 + heavy, -1.15, closed) + w * 0.42, 0, lerpf(-0.30, 0.52, w))
	_n["LidL"].rotation = Vector3(0, 0, lerpf(0.16, -0.34, w))
	_n["LidL"].position = _rest["LidL"] + Vector3(0, lerpf(0.14 + heavy * 0.5, 0.0, closed) + 0.20 * w, 0)
	_n["LidL"].scale = Vector3(1, lerpf(1.0, 1.95, closed), 1)
	_n["BrowR"].position = _rest["BrowR"] + Vector3(0, -0.10 + 0.05 * sin(_t * 0.8) - 0.30 * w, -0.05)
	_n["BrowL"].position = _rest["BrowL"] + Vector3(0, 0.02 + 0.05 * sin(_t * 0.8 + 1.0) - 0.34 * w, -0.05)
	# The pupils: he looks at the floor, or at you.
	var gaze := Vector2(0.10 * sin(_t * 0.31) + 0.06 * sin(_t * 0.83), -0.16)
	if look != Vector3.INF:
		var d := (_n["Head"] as Node3D).global_basis.inverse() * (to_global(look) - (_n["Head"] as Node3D).global_position - Vector3.UP)
		gaze = Vector2(clampf(d.x / maxf(-d.z, 2.0), -0.9, 0.9) * 0.34, clampf(d.y / maxf(-d.z, 2.0), -0.9, 0.9) * 0.30)
	if w > 0.0:
		gaze += Vector2(sin(_t * 47.0), sin(_t * 53.0)) * 0.02 * w
	_n["PupR"].rotation = Vector3(gaze.y * 1.5, -gaze.x * 1.9, 0)
	_n["PupL"].position = Vector3(gaze.x * 0.75, gaze.y * 0.65, 0)
	_n["MouthMad"].scale = Vector3(1.0, 1.0 + 0.5 * sin(_t * 31.0) * w, 1.0)
	_n["MouthSad"].scale = Vector3(1.0, 1.0 + 0.10 * sin(_t * 1.3), 1.0)
	# The tear grows, falls, and the next one starts.
	_tear += delta
	var grown := clampf(_tear / 3.4, 0.0, 1.0)
	_n["Tear"].scale = Vector3.ONE * lerpf(0.25, 1.0, 1.0 - pow(1.0 - grown, 2.0))
	if _tear > 6.4 and wild <= 0.0:
		_tear = 0.0
		_drip()
	if _fake_drop and _fake_drop.visible:
		_drop_v += 20.0 * delta
		_fake_drop.global_position.y -= _drop_v * delta
		if _fake_drop.global_position.y < global_position.y + 0.1:
			_fake_drop.visible = false
			wept.emit(Vector3(_fake_drop.global_position.x, global_position.y, _fake_drop.global_position.z))

func _drip() -> void:
	if _fake_drop == null:
		_fake_drop = MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.22
		ball.height = 0.58
		ball.radial_segments = 10
		ball.rings = 6
		_fake_drop.mesh = ball
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("a9d6c8")
		m.next_pass = skins[1]
		_fake_drop.material_override = m
		_fake_drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fake_drop.top_level = true
		add_child(_fake_drop)
	_fake_drop.global_position = (_n["Tear"] as Node3D).global_position - Vector3.UP * 1.45
	_fake_drop.visible = true
	_drop_v = 0.0

## Every lamp has a life of its own: some buzz, some go out for a moment, a few are dead.
func _glow(_delta: float, w: float) -> void:
	for n: String in lamps:
		var l: Dictionary = lamps[n]
		var x: float = l["seed"]
		var eye := n.begins_with("Eye")
		var k := 1.0
		var slow := sin(_t * 0.9 + x) * sin(_t * 0.37 + x * 2.0)
		if slow > 0.80 and not eye and n != "Glass":
			k = _on(0.0, sin(_t * 41.0 + x * 7.0))
		if w > 0.4:
			k = 1.12 if sin(_t * 23.0 + x * 5.0) > -0.75 else 0.45
			if n == "Dial":
				k = 1.2
		if eye:
			k = 1.0 - 0.8 * _on(0.6, maxf(shut, 0.0))
		var base: float = maxf(l["base"], w)
		k *= base * charge * float(l.get("alive", 1.0))
		if n == "Dial" and w < 0.4:
			k *= 0.62 + 0.5 * ringing
		(l["node"] as MeshInstance3D).set_instance_shader_parameter("lit", k)
		var halo: MeshInstance3D = l["halo"]
		halo.visible = k > 0.25
		halo.set_instance_shader_parameter("power", k * (0.55 if n in ["Dial"] else 1.0) * (0.8 if eye else 1.0))
	for l in _lights:
		l.light_energy = float(l.get_meta("power")) * charge * (1.0 + 0.10 * sin(_t * 9.0))

func _handset(delta: float, w: float) -> void:
	var set_: Node3D = _n["Handset"]
	var cradle: Node3D = _n["An_Cradle"]
	if off_hook and w < 0.6:
		# Off the hook. It lies there, and gets dragged along by its cord.
		var tied: Vector3 = (_n["An_Cord"] as Node3D).global_position
		var flat := Vector3(_phone_at.x - tied.x, 0, _phone_at.z - tied.z)
		if flat.length() > 4.6:
			_phone_at -= flat.normalized() * (flat.length() - 4.6) * minf(delta * 9.0, 1.0)
		if flat.length() > 30.0:
			_phone_at = to_global(Vector3(-2.35, 0.36, -2.3))
		_phone_at.y = global_position.y + 0.36
		set_.global_position = _phone_at
		set_.global_rotation = Vector3(1.25, atan2(flat.x, flat.z) + 1.1, 0)
	else:
		var jump := absf(sin(_t * 26.0)) * 0.34 * ringing
		var at := cradle.global_position + (_n["Phone"] as Node3D).global_basis.y.normalized() * (0.14 + jump)
		_phone_v = _phone_v.lerp(Vector3.ZERO, 0.2)
		set_.global_position = set_.global_position.lerp(at, 1.0 - exp(-22.0 * delta)) if set_.global_position.distance_to(at) < 12.0 else at
		set_.global_basis = Basis((_n["Phone"] as Node3D).global_basis.get_rotation_quaternion() * Quaternion.from_euler(Vector3(0, 0, sin(_t * 41.0) * 0.20 * ringing)))
		_phone_at = set_.global_position

## A bird, and a pair of shoes somebody threw up there.
func _ride() -> void:
	var bird: Node3D = _n["Bird"]
	bird.visible = wild <= 0.0
	bird.global_position = lines.along(_wire["bird"], 0.36)
	bird.global_rotation = Vector3(0, global_rotation.y + 0.9 + 0.6 * roundf(sin(_t * 0.4)), 0)
	bird.position.y += 0.05 * maxf(sin(_t * 6.0) * _on(0.8, sin(_t * 0.7)), 0.0)
	var shoes: Node3D = _n["Shoes"]
	shoes.global_position = lines.along(_wire["shoes"], 0.5)
	shoes.global_rotation = Vector3(0.12 * sin(_t * 1.6), global_rotation.y + 0.4, 0.10 * sin(_t * 1.9))

func _on(edge: float, x: float) -> float:
	return 1.0 if x >= edge else 0.0
