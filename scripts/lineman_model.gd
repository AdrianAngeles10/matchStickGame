class_name LinemanModel
extends Node3D

## A foot, or in his second form the tip of a leg, came down. `at` is where.
signal stepped(at: Vector3)
## A gold drop from his eye hit the floor.
signal wept(at: Vector3)

## The Lineman's body: long street-lamp posts that bend, and a porcelain mask that broke
## once and was mended with gold.
## Every post is a curve (Post). Its ends go where the pose says, its middle hangs on
## springs and comes after, so nothing on him ever moves stiffly.
## A pose is a Dictionary, joint -> Vector3, everything it leaves out goes back to SAD (or
## to WILD once he has changed):
##  hips      moves all of him           lean, chest, head   turn him, radians
##  handr, handl  where his hands are    clawr, clawl   (curl, spread, turn) of the fingers
##  sling     x 0 to 1: the lantern flies out in line with his arm, y 0 to 1: it is held straight down
##  ribs      x: how far his cage opens
##  leg0_at to leg3_at    puts down one of the four long legs (second form)
##  lamp0_at to lamp3_at  holds one of his four lamps over a spot (sad)
## All spots are in his own space, he looks along -z, his claws are on +x.

const SKINS := [preload("res://shaders/lineman.gdshader"), preload("res://shaders/lineman_post.gdshader")]
const INKS := [preload("res://shaders/lineman_ink.gdshader"), preload("res://shaders/lineman_ink_post.gdshader")]
const LAMP := preload("res://shaders/lineman_lamp.gdshader")
const HALO := preload("res://shaders/lineman_halo.gdshader")

const SAD := {
	"hips": Vector3.ZERO, "lean": Vector3(-0.04, 0, 0.02), "chest": Vector3(-0.10, 0, 0.05), "head": Vector3(-0.06, 0.10, 0.13),
	"handr": Vector3(4.25, 2.75, -0.9), "handl": Vector3(-4.45, 4.75, -0.7), "clawr": Vector3(0.28, 0.5, 0), "clawl": Vector3(1.0, 0.2, 0),
	"sling": Vector3.ZERO, "ribs": Vector3.ZERO,
}
const WILD := {
	"hips": Vector3(0, 0.75, 0.3), "lean": Vector3(-0.30, 0, 0), "chest": Vector3(-0.16, 0, 0), "head": Vector3(0.16, 0, -0.06),
	"handr": Vector3(8.4, 9.4, -2.6), "handl": Vector3(-8.8, 10.4, -1.6), "clawr": Vector3(0.75, 1.1, 0), "clawl": Vector3(1.0, 0.2, 0),
	"sling": Vector3.ZERO, "ribs": Vector3(0.16, 0, 0),
}
const PINS := ["leg0_at", "leg1_at", "leg2_at", "leg3_at", "lamp0_at", "lamp1_at", "lamp2_at", "lamp3_at"]

## The four long posts on his back. Sad, they hang down round him like a willow. Angry,
## he stands on them. root is on his chest, tip and up shape the willow, foot is where he
## puts it as a leg.
const BACK := [
	{"root": Vector3(0.40, 0.10, 0.45), "tip": Vector3(6.3, 3.1, 1.5), "up": Vector3(2.9, 3.3, 1.5), "foot": Vector3(5.6, 0, -4.4)},
	{"root": Vector3(-0.40, 0.10, 0.45), "tip": Vector3(-6.6, 3.6, 1.7), "up": Vector3(-3.0, 3.0, 1.5), "foot": Vector3(-5.6, 0, -4.4)},
	{"root": Vector3(0.34, -0.9, 0.70), "tip": Vector3(3.7, 2.2, 4.8), "up": Vector3(2.0, 3.4, 2.8), "foot": Vector3(6.6, 0, 4.0)},
	{"root": Vector3(-0.34, -0.9, 0.70), "tip": Vector3(-3.9, 2.0, 4.6), "up": Vector3(-2.0, 3.5, 2.8), "foot": Vector3(-6.6, 0, 4.0)},
]
const HIPS := Vector3(0, 4.35, 0.25)
const TALL := 14.0
## How long a spike is, the last bit of a long leg.
const SPIKE := 1.7

## Follows a value like a weight on a spring: starts soft, swings a bit past, settles.
class Spring:
	var x: Vector3
	var v := Vector3.ZERO
	func _init(at := Vector3.ZERO) -> void:
		x = at
	func to(goal: Vector3, freq: float, damp: float, delta: float) -> Vector3:
		var w := TAU * freq
		var n := ceili(delta * 120.0)
		var h := delta / maxf(n, 1)
		for i in n:
			v += ((goal - x) * w * w - v * 2.0 * damp * w) * h
			x += v * h
		return x

## One bendy post.
class Post:
	var mi: MeshInstance3D
	var p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var one := Spring.new()
	var two := Spring.new()
	var fresh := true
	var freq := 2.6
	var damp := 0.42
	func at(t: float) -> Vector3:
		return p[0].bezier_interpolate(p[1], p[2], p[3], t)
	func way(t: float) -> Vector3:
		return p[0].bezier_derivative(p[1], p[2], p[3], t).normalized()

var model: Node3D
var lines: Landlines
var pose := {}
## 0: sad. 1: up on four legs. Set it with change().
var wild := 0.0
## How far each long post has come down to be a leg, 0 to 1.
var down: Array[float] = [0.0, 0.0, 0.0, 0.0]
## 1: the phone rings.
var ringing := 0.0
## Where he looks, in his own space. Vector3.INF: nowhere, at the floor.
var look := Vector3.INF
## 0 to 1: how much light he has left in him.
var charge := 1.0
## Current runs through him.
var twitch := 0.0
var flinch := 0.0
## 1: his eyes are out.
var shut := 0.0
var skins: Array[ShaderMaterial] = []
## name -> {"node", "base", "alive", "seed", "halo"}. Set "alive" to 0 to break one.
var lamps := {}

var _parts := {}
var _posts := {}
var _springs := {}
var _pins := {}
var _marks := {}
var _glass: ShaderMaterial
var _shine: ShaderMaterial
var _t := 0.0
var _blink := 3.0
var _tear := 0.0
var _feet := {}
var _was := Vector3.INF
var _speed := Vector3.ZERO
var _set_down := [false, false, false, false]
var _hang := {}
var _lights: Array[OmniLight3D] = []
var _drop: MeshInstance3D
var _drop_v := 0.0
var _cord: Landlines.Wire
var _wires := {}
var _hook := 0.0
var _pace := 8.0

func _ready() -> void:
	model = Node3D.new()
	add_child(model)
	_build()
	pose = {}
	for j: String in SAD:
		pose[j] = SAD[j]
		_springs[j] = Spring.new(SAD[j])
	_plant()
	for i in 3:
		_pose_all(0.016)
	_string()

## A named piece: Shade, MaskR, MaskL, Jaw, Lantern, LanternGlass, Phone, Handset, FootR...
func joint(n: String) -> Node3D:
	return _parts[n]

## The curve of a post: ArmR, ArmL, Neck, Spine, LegR, LegL, Back0 to Back3...
func post(n: String) -> Post:
	return _posts[n]

# ---------------------------------------------------------------- putting him together

func _build() -> void:
	var file: Node3D = (load("res://models/lineman.glb") as PackedScene).instantiate()
	var shapes := {}
	for mi: MeshInstance3D in file.find_children("*", "MeshInstance3D", true, false):
		shapes[str(mi.name)] = mi.mesh
	file.free()
	for bent in 2:
		var skin := ShaderMaterial.new()
		skin.shader = SKINS[bent]
		skin.set_shader_parameter("palette", load("res://models/textures/palette_lineman.png"))
		skin.set_shader_parameter("palette_after", load("res://models/textures/palette_lineman_wild.png"))
		var ink := ShaderMaterial.new()
		ink.shader = INKS[bent]
		ink.set_shader_parameter("sink", 0.20 if bent else 0.42)
		skin.next_pass = ink
		skins.append(skin)
		skins.append(ink)
	var mask: ShaderMaterial = skins[0].duplicate()
	mask.shader = preload("res://shaders/lineman_mask.gdshader")
	mask.set_shader_parameter("gold", load("res://models/textures/lineman_mask.png"))
	var line: ShaderMaterial = skins[1].duplicate()
	line.set_shader_parameter("sink", 0.14)
	mask.next_pass = line
	skins.append(mask)
	skins.append(line)
	_glass = ShaderMaterial.new()
	_glass.shader = LAMP
	_shine = ShaderMaterial.new()
	_shine.shader = HALO
	# Posts.
	for q: Array in [["Spine", "T_spine", 2.0], ["Yoke", "T_yoke", 3.2], ["Neck", "T_neck", 2.4], ["LegR", "T_leg", 3.4], ["LegL", "T_leg", 3.4], ["ArmR", "T_arm", 1.9], ["ArmL", "T_arm", 1.9],
			["Rib0", "T_rib", 2.7], ["Rib1", "T_rib", 2.4], ["Rib2", "T_rib", 2.9], ["Rib3", "T_rib", 2.5], ["Rib4", "T_rib", 2.8], ["Rib5", "T_rib", 2.6],
			["Back0", "T_back", 1.5], ["Back1", "T_back", 1.35], ["Back2", "T_back", 1.6], ["Back3", "T_back", 1.45],
			["ClawR0", "T_finger", 3.4], ["ClawR1", "T_finger", 3.0], ["ClawR2", "T_finger", 3.6], ["ClawR3", "T_finger", 3.2], ["ClawL0", "T_finger", 4.0], ["ClawL1", "T_finger", 4.0], ["ClawL2", "T_finger", 4.0]]:
		var it := Post.new()
		it.mi = _piece(q[0], shapes[q[1]], model, true)
		it.freq = q[2]
		it.mi.set_instance_shader_parameter("long", {"T_spine": 4.8, "T_yoke": 6.4, "T_neck": 4.6, "T_leg": 3.6, "T_arm": 7.4, "T_rib": 5.2, "T_back": 12.0, "T_finger": 2.0}[q[1]])
		_posts[q[0]] = it
	# Turned pieces.
	for q: Array in [["Pelvis"], ["Collar"], ["PalmR", "Palm"], ["PalmL", "Palm"], ["Hoop"], ["FootR", "Foot"], ["FootL", "Foot"], ["Shade"], ["Mask", ""], ["Lantern"], ["Phone"], ["Handset"],
			["Under", "Under", "Shade"], ["Bulb", "Bulb", "Shade"], ["MaskR", "MaskR", "Mask"], ["MaskL", "MaskL", "Mask"], ["Jaw", "Jaw", "Mask"], ["Cup", "Cup", "Mask"], ["Core", "Bulb", "Mask"],
			["EyeR", "EyeR", "MaskR"], ["PupR", "PupR", "EyeR"], ["EyeL", "EyeL", "MaskL"], ["PupL", "PupL", "EyeL"], ["LanternGlass", "LanternGlass", "Lantern"], ["Dial", "Dial", "Phone"], ["Wheel", "Wheel", "Dial"],
			["GlobeR", "GlobeCap"], ["GlobeR_", "GlobeGlass", "GlobeR"], ["GlobeL", "GlobeCap"], ["GlobeL_", "GlobeGlass", "GlobeL"], ["GlobeRib", "GlobeCap"], ["GlobeRib_", "GlobeGlass", "GlobeRib"],
			["CubeR", "CubeCap"], ["CubeR_", "CubeGlass", "CubeR"], ["CubeL", "CubeCap"], ["CubeL_", "CubeGlass", "CubeL"], ["CubeRib", "CubeCap"], ["CubeRib_", "CubeGlass", "CubeRib"],
			["Bell0", "BellCap"], ["Bell1", "BellCap"], ["Bell2", "BellCap"], ["Bell3", "BellCap"], ["Bell0_", "BellGlass", "Bell0"], ["Bell1_", "BellGlass", "Bell1"], ["Bell2_", "BellGlass", "Bell2"], ["Bell3_", "BellGlass", "Bell3"],
			["Spike0", "Spike"], ["Spike1", "Spike"], ["Spike2", "Spike"], ["Spike3", "Spike"], ["Tear"]]:
		var mesh_name: String = q[1] if q.size() > 1 else q[0]
		var on: Node3D = _parts[q[2]] if q.size() > 2 else model
		if mesh_name == "":
			var hub := Node3D.new()
			on.add_child(hub)
			_parts[q[0]] = hub
		else:
			_piece(q[0], shapes[mesh_name], on, false)
	(_parts["Cup"] as Node3D).transform = Transform3D(Basis.from_scale(Vector3(0.96, 1.0, 1.0)), Vector3(0, -0.14, 0.02))
	(_parts["Core"] as Node3D).transform = Transform3D(Basis.from_scale(Vector3(1.38, 2.05, 0.30)), Vector3(0, -0.12, -0.06))
	(_parts["Bulb"] as Node3D).position = Vector3(0, 0.10, 0.15)
	(_parts["EyeR"] as Node3D).position = Vector3(0.47, 0.22, -0.40)
	(_parts["EyeL"] as Node3D).position = Vector3(-0.47, 0.25, -0.46)
	(_parts["Dial"] as Node3D).transform = Transform3D(Basis.from_euler(Vector3(-0.98, 0, 0)), Vector3(0, 0.62, -0.47))
	(_parts["Wheel"] as Node3D).position = Vector3(0, 0.02, 0)
	(_parts["Tear"] as Node3D).visible = false
	for q: Array in [["LanternGlass", 2.6, 1.0], ["GlobeR_", 1.9, 1.0], ["GlobeL_", 2.1, 0.0], ["GlobeRib_", 2.1, 1.0], ["CubeR_", 2.0, 0.0], ["CubeL_", 1.8, 1.0], ["CubeRib_", 2.0, 1.0],
			["Bell0_", 2.3, 1.0], ["Bell1_", 2.3, 1.0], ["Bell2_", 2.1, 1.0], ["Bell3_", 2.1, 0.0], ["Under", 0.0, 1.0], ["Bulb", 0.0, 1.0], ["Core", 0.0, 0.55], ["EyeR", 0.0, 1.0], ["EyeL", 0.0, 1.0]]:
		var halo: MeshInstance3D = null
		if q[1] > 0.0:
			halo = MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(2, 2)
			halo.mesh = quad
			halo.material_override = _shine
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			halo.extra_cull_margin = 6.0
			(_parts[q[0]] as Node3D).add_child(halo)
			halo.position.y = -1.2 if (q[0] as String).begins_with("L") else (-1.0 if (q[0] as String).begins_with("B") else 0.0)
			halo.scale = Vector3.ONE * float(q[1])
		lamps[q[0]] = {"node": _parts[q[0]], "base": q[2], "alive": 1.0, "seed": randf() * 40.0, "halo": halo}
	for q: Array in [["LanternGlass", 14.0, 2.6], ["Bell0_", 12.0, 1.8], ["Bell1_", 12.0, 1.8]]:
		var l := OmniLight3D.new()
		l.light_color = Color("ffb35a")
		l.omni_range = q[1]
		l.set_meta("power", q[2])
		(_parts[q[0]] as Node3D).add_child(l)
		l.position = Vector3(0, -1.6, 0)
		_lights.append(l)

func _piece(n: String, shape: Mesh, on: Node3D, bent: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = shape
	on.add_child(mi)
	for i in shape.get_surface_count():
		var kind := shape.surface_get_material(i).resource_name.get_slice(".", 0)
		mi.set_surface_override_material(i, _glass if kind == "Lamp" else skins[4 if kind == "Mask" else (2 if bent else 0)])
		if kind == "Lamp":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if bent:
		mi.extra_cull_margin = 16.0
	_parts[n] = mi
	return mi

## An empty spot that wires can be tied to.
func _mark(n: String) -> Node3D:
	if not _marks.has(n):
		var m := Node3D.new()
		model.add_child(m)
		_marks[n] = m
	return _marks[n]

func _string() -> void:
	lines = Landlines.new()
	add_child(lines)
	lines.floor_y = global_position.y
	var red := Color("e5483f")
	for q: Array in [["YokeR", "ArmR", 0.25], ["YokeR2", "ArmR", 0.45], ["YokeL", "ArmL", 0.25], ["YokeL2", "ArmL", 0.45], ["CollarIn", "PhoneTop", 0.02], ["WristL", "LanternTop", 0.0],
			["HatR", "GlobeR", 0.30], ["HatL", "CubeL", 0.30], ["YokeR", "BackA", 0.35], ["YokeL", "BackB", 0.35], ["BackC", "BackD", 0.30], ["CubeRib", "GlobeRib", 0.55]]:
		_wires[q[0] + ">" + q[1]] = lines.hang(_mark(q[0]), _mark(q[1]), q[2], red, 0.042)
	_cord = lines.hang(_mark("PhoneSide"), _mark("HandTop"), 0.12, red, 0.034, 22.0, false)
	lines.weave()

# ---------------------------------------------------------------- changing

## 0 to 1: a hot line climbs him, the mask breaks along its gold, and the long posts on
## his back swing down and lift him up.
func change(k: float) -> void:
	wild = k
	for m in skins:
		m.set_shader_parameter("burn_line", -2.0 if k <= 0.0 else lerpf(-0.5, 19.0, smoothstep(0.05, 0.75, k)))
	for i in 4:
		down[i] = clampf((k - [0.12, 0.22, 0.32, 0.40][i]) / 0.38, 0.0, 1.0)
	for n: String in ["HatR>GlobeR", "HatL>CubeL", "YokeR>BackA", "YokeL>BackB", "BackC>BackD"]:
		(_wires[n] as Landlines.Wire).gone = k > 0.10
	lines.set_live(0.0)
	for n: String in lamps:
		var l: Dictionary = lamps[n]
		(l["node"] as MeshInstance3D).set_instance_shader_parameter("wild", 1.0 if k > 0.45 else 0.0)
		if l["halo"]:
			(l["halo"] as MeshInstance3D).set_instance_shader_parameter("wild", 1.0 if k > 0.45 else 0.0)
	for l in _lights:
		l.light_color = Color("ffb35a").lerp(Color("ff6a3a"), smoothstep(0.4, 0.6, k))

func flash(k: float) -> void:
	for m in skins:
		m.set_shader_parameter("flash", k)
	_glass.set_shader_parameter("flash", k)

## 1: only his lamps show.
func set_dark(k: float) -> void:
	skins[0].set_shader_parameter("dark", k)
	skins[2].set_shader_parameter("dark", k)
	skins[4].set_shader_parameter("dark", k)

## Forget where everything was: call it after putting him somewhere else.
func settle() -> void:
	_was = global_position
	_speed = Vector3.ZERO
	_plant()
	for it: Post in _posts.values():
		it.fresh = true
	_hang.clear()

## `to` over how he stands. `speed` is how fast he goes there: 4 lazy, 10 normal, 30 a hit.
func go(to: Dictionary, delta: float, speed := 8.0) -> void:
	var w := smoothstep(0.35, 0.9, wild)
	_pace = lerpf(_pace, speed, 1.0 - exp(-14.0 * delta))
	for j: String in SAD:
		var want: Vector3 = to.get(j, (SAD[j] as Vector3).lerp(WILD[j], w))
		pose[j] = (_springs[j] as Spring).to(want, speed / 6.5, 0.72, delta)
	for j: String in PINS:
		if to.has(j):
			if not _pins.has(j):
				_pins[j] = {"on": 0.0, "at": Spring.new(to[j])}
			(_pins[j]["at"] as Spring).to(to[j], speed / 6.5, 0.8, delta)
		if _pins.has(j):
			_pins[j]["on"] = move_toward(_pins[j]["on"], 1.0 if to.has(j) else 0.0, delta * speed * 0.45)
			if _pins[j]["on"] <= 0.0:
				_pins.erase(j)

func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	delta = minf(delta, 0.05)
	_t += delta
	if _was == Vector3.INF:
		_was = global_position
	if _was.distance_squared_to(global_position) > 9.0:
		settle()
	_speed = _speed.lerp((global_position - _was) / delta, 1.0 - exp(-9.0 * delta))
	_was = global_position
	lines.floor_y = global_position.y
	lines.shaking = twitch * 0.5
	for m in skins:
		m.set_shader_parameter("floor_y", global_position.y)
	_pose_all(delta)

# ---------------------------------------------------------------- the body

## Lays a post. The middle of it follows on springs in the world, so it drags behind.
func _lay(n: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, delta: float, thick := 1.0) -> Post:
	var it: Post = _posts[n]
	var g := global_transform
	var gb := g * b
	var gc := g * c
	if it.fresh or it.one.x.distance_squared_to(gb) > 64.0:
		it.fresh = false
		it.one.x = gb
		it.two.x = gc
		it.one.v = Vector3.ZERO
		it.two.v = Vector3.ZERO
	var inv := g.affine_inverse()
	it.p[0] = a
	it.p[1] = inv * it.one.to(gb, it.freq, it.damp, delta)
	it.p[2] = inv * it.two.to(gc, it.freq * 0.85, it.damp, delta)
	it.p[3] = d
	for i in 4:
		it.mi.set_instance_shader_parameter("p%d" % i, it.p[i])
	it.mi.set_instance_shader_parameter("thick", thick)
	var across := (d - a).cross(it.p[1] - a) + (d - a).cross(it.p[2] - a)
	it.mi.set_instance_shader_parameter("across", across.normalized() if across.length() > 0.05 else (d - a).cross(Vector3(0.31, 0.2, 0.93)).normalized())
	it.mi.custom_aabb = AABB(a, Vector3.ZERO).expand(it.p[1]).expand(it.p[2]).expand(d).grow(1.0)
	return it

## A limb of a set length from `a` to `d`. What it doesn't need for the way, it bends out
## towards `pole`.
func _limb(n: String, a: Vector3, d: Vector3, long: float, pole: Vector3, delta: float, belly := 0.5) -> Post:
	var way := d - a
	var far := way.length()
	var out := (pole - way * (pole.dot(way) / maxf(far * far, 0.01))).normalized()
	var spare := sqrt(maxf(long * long - far * far, 0.0)) * 0.62
	return _lay(n, a, a + way * lerpf(0.12, 0.40, belly) + out * spare, a + way * lerpf(0.60, 0.88, belly) + out * spare, d, delta)

## Turns y to point along `up`, with -z as close to `front` as it goes.
func _stand(up: Vector3, front := Vector3.FORWARD) -> Basis:
	var y := up.normalized()
	var z := -(front - y * front.dot(y))
	if z.length_squared() < 0.001:
		z = Vector3(1, 0, 0) - y * y.x
	z = z.normalized()
	return Basis(y.cross(z), y, z)

func _pin(n: String) -> float:
	return smoothstep(0.0, 1.0, _pins[n]["on"]) if _pins.has(n) else 0.0

func _pose_all(delta: float) -> void:
	var w := smoothstep(0.35, 0.9, wild)
	var sad := 1.0 - w
	var p := pose
	# He breathes slowly, with a sigh in it: up a little, then down for longer.
	var b := fmod(_t / 4.8, 1.0)
	var breath := (smoothstep(0.0, 0.34, b) - smoothstep(0.40, 0.98, b)) * sad + (sin(_t * 4.6) * 0.5 + 0.5) * w * 0.7
	var jerk := Vector3(sin(_t * 83.0), sin(_t * 71.0 + 2.0), sin(_t * 97.0 + 1.0)) * (twitch * 0.09 + ringing * 0.010 * w)
	var drift := Vector3(sin(_t * 0.55) * 0.16, 0, 0) * sad + Vector3(sin(_t * 1.3) * 0.12, sin(_t * 2.1) * 0.14, 0) * w
	# His weight goes over the foot that stands.
	var kr: float = sin(float(_feet["R"]["k"]) * PI)
	var kl: float = sin(float(_feet["L"]["k"]) * PI)
	drift += Vector3((kl - kr) * 0.34, -absf(kl - kr) * 0.10, 0) * sad
	var hips: Vector3 = HIPS + p["hips"] + drift + jerk + Vector3(0, breath * 0.06, 0)
	var lean := Basis.from_euler((p["lean"] as Vector3) + Vector3(-0.06 * flinch, 0, (kr - kl) * 0.05 * sad))
	var chest := hips + lean * Vector3(0, 4.35 + breath * 0.20, 0.15)
	var turn := lean * Basis.from_euler((p["chest"] as Vector3) + Vector3(breath * 0.05, sin(_t * 0.45) * 0.03, sin(_t * 0.38) * 0.025))
	_lay("Spine", hips + lean * Vector3(0, 0.1, 0.1), hips + lean * Vector3(0, 1.4, 1.15), chest + turn * Vector3(0, -1.5, 0.85), chest + turn * Vector3(0, 0.1, 0.05), delta)
	_put("Pelvis", hips, lean)
	_put("Collar", chest, turn)
	_cage(hips, lean, chest, turn, breath, delta)
	# The yoke his arms hang from.
	var y := chest + turn * Vector3(0, 0.62, 0.05)
	var sink := -0.42 * sad + 0.25 * w + breath * 0.12
	var yoke := _lay("Yoke", y + turn * Vector3(2.75, sink, -0.15), y + turn * Vector3(1.5, 0.55, 0.12), y + turn * Vector3(-1.5, 0.55, 0.12), y + turn * Vector3(-2.75, sink, -0.15), delta)
	_head(y, turn, breath, jerk, delta, w)
	_arms(yoke, turn, delta, w)
	_legs(hips, lean, delta, w)
	_backs(chest, turn, delta, w)
	_phone(hips, lean, chest, turn, delta, w)
	_face(delta, w)
	_glow(w)
	_tie_up()

func _put(n: String, at: Vector3, how: Basis, size := 1.0) -> void:
	(_parts[n] as Node3D).transform = Transform3D(how.scaled_local(Vector3.ONE * size) if size != 1.0 else how, at)

## Six curved posts from the collar down to the knob: a cage, heavy at the bottom.
func _cage(hips: Vector3, lean: Basis, chest: Vector3, turn: Basis, breath: float, delta: float) -> void:
	var open: float = 1.0 + (pose["ribs"] as Vector3).x + breath * 0.05
	for i in 6:
		var a: float = [0.0, PI, -PI / 3.0 - 0.10, -PI * 2.0 / 3.0 + 0.10, PI / 3.0, PI * 2.0 / 3.0][i]
		var dir := Vector3(cos(a), 0, sin(a))
		var wide := 1.22 * open
		_lay("Rib%d" % i, chest + turn * (dir * 0.50 + Vector3(0, -0.05, 0)), chest + turn * (dir * 2.0 * wide + Vector3(0, -0.45, 0)),
			hips + lean * (dir * 3.4 * wide + Vector3(0, 0.95, 0)), hips + lean * (dir * 0.52 + Vector3(0, -0.02, 0)), delta)
	# A gold hoop holds them together, right where he is widest.
	var mid := Vector3.ZERO
	for i in 6:
		mid += (_posts["Rib%d" % i] as Post).at(0.68) / 6.0
	var far := 0.0
	for i in 6:
		far += (_posts["Rib%d" % i] as Post).at(0.68).distance_to(mid) / 6.0
	var r0 := (_posts["Rib0"] as Post).at(0.68) - (_posts["Rib1"] as Post).at(0.68)
	var r1 := (_posts["Rib4"] as Post).at(0.68) + (_posts["Rib5"] as Post).at(0.68) - (_posts["Rib2"] as Post).at(0.68) - (_posts["Rib3"] as Post).at(0.68)
	var flat := _stand(r1.cross(r0), -r1)
	(_parts["Hoop"] as Node3D).transform = Transform3D(flat.scaled_local(Vector3(far + 0.10, 1.0, far + 0.10)), mid)
	_thread("CubeRib", _posts["Rib1"], 0.38, 0.40)
	_thread("GlobeRib", _posts["Rib0"], 0.36, 0.46)

## A lamp threaded on a post.
func _thread(n: String, on: Post, t: float, size: float) -> void:
	_put(n, on.at(t), _stand(-on.way(t)), size)

func _head(y: Vector3, turn: Basis, breath: float, jerk: Vector3, delta: float, w: float) -> void:
	var sad := 1.0 - w
	var tilt: Vector3 = pose["head"] + Vector3(breath * 0.06 + sin(_t * 0.7) * 0.03, sin(_t * 0.37) * 0.07, sin(_t * 0.53) * 0.035) * sad + jerk * 0.6
	var half := Basis(Quaternion.IDENTITY.slerp(turn.get_rotation_quaternion(), 0.45))
	var want := y + turn * Vector3(0.05, lerpf(1.55, 1.15, w) + breath * 0.18, lerpf(-2.15, -3.0, w)) + jerk
	var s: Spring = _springs.get_or_add("skull", Spring.new(global_transform * want))
	if s.x.distance_squared_to(global_transform * want) > 36.0:
		s.x = global_transform * want
		s.v = Vector3.ZERO
	var at := global_transform.affine_inverse() * s.to(global_transform * want, 1.9 + w * 1.2, 0.5, delta)
	# It hangs on his neck like a lamp on its post: pushed one way, it tips the other.
	var off := at - want
	if look != Vector3.INF:
		var d := half.inverse() * (look - at)
		tilt.y += clampf(atan2(-d.x, -d.z), -0.7, 0.7) * 0.55
		tilt.x += clampf(atan2(d.y + 3.0, Vector2(d.x, d.z).length()), -0.5, 0.5) * 0.30
	var turned: Vector3 = (_springs.get_or_add("nod", Spring.new(tilt)) as Spring).to(tilt, 2.2 + w * 1.5, 0.55, delta)
	var how := half * Basis.from_euler(turned + Vector3(-off.z, 0, off.x).limit_length(1.2) * 0.35)
	_put("Shade", at, how * Basis.from_euler(Vector3(0.05, 0, 0.06 * sad)))
	var knob := at + how * Vector3(-0.1 * sad, 1.45, 0)
	_lay("Neck", y + turn * Vector3(0, -0.15, 0.1), y + turn * Vector3(0, 2.7, 1.55), knob + how * Vector3(0, 1.75, 1.15), knob, delta)
	_put("Mask", at + how * Vector3(0, -1.50, -0.45), how * Basis.from_euler(Vector3(0.10, 0, 0)), 1.22)

func _arms(yoke: Post, turn: Basis, delta: float, w: float) -> void:
	for s: String in ["R", "L"]:
		var k := 1.0 if s == "R" else -1.0
		var end := yoke.at(0.0 if s == "R" else 1.0)
		var from := end + turn * Vector3(0.22 * k, -0.55, 0)
		var hand: Vector3 = pose["hand" + s.to_lower()] + Vector3(sin(_t * 0.6 + k) * 0.10, sin(_t * 0.8 + k * 2.0) * 0.06, sin(_t * 0.5) * 0.10)
		# The hand itself comes after too.
		var g := global_transform * hand
		var sp: Spring = _springs.get_or_add("wrist" + s, Spring.new(g))
		if sp.x.distance_squared_to(g) > 64.0:
			sp.x = g
		hand = global_transform.affine_inverse() * sp.to(g, clampf(_pace * 0.45, 4.0, 13.0), 0.66, delta)
		hand = from + (hand - from).limit_length(8.6)
		var arm := _limb("Arm" + s, from, hand, 7.5, Vector3(0.9 * k, 0.35 + 0.5 * w, 0.75), delta, 0.42)
		_thread("GlobeR" if s == "R" else "CubeL", arm, 0.17, 0.60 if s == "R" else 0.56)
		_thread("CubeR" if s == "R" else "GlobeL", arm, 0.60, 0.36 if s == "R" else 0.40)
		var way := arm.way(1.0)
		var palm := _stand(way, Vector3(-k, 0, -0.35)) * Basis(Vector3.UP, (pose["claw" + s.to_lower()] as Vector3).z)
		_put("Palm" + s, hand - way * 0.05, palm, 1.0 if s == "R" else 0.82)
		var c: Vector3 = pose["claw" + s.to_lower()]
		for i in (4 if s == "R" else 3):
			var thumb := i == 3
			var x := (i - 1) * 0.27
			var root := hand + palm * (Vector3(x, 0.66, 0) if not thumb else Vector3(0.30 * k, 0.40, -0.12))
			var out := palm * (Vector3((i - 1) * 0.62 * c.y, 1.0, 0.0) if not thumb else Vector3(1.0 * k, 0.55, -0.45)).normalized()
			var inward := palm * Vector3(0, 0, -1)
			var bend := c.x + 0.10 * sin(_t * 0.9 + i * 1.3) * (1.0 - w)
			var l: float = ([0.54, 0.62, 0.52, 0.40] if s == "R" else [0.42, 0.44, 0.42])[i]
			var limp := Vector3.DOWN * 0.10 * (1.0 - w)
			var d1 := (out * cos(bend * 0.4) + inward * sin(bend * 0.4)).normalized()
			var d2 := (out * cos(bend * 1.3) + inward * sin(bend * 1.3) + limp).normalized()
			var d3 := (out * cos(bend * 2.3) + inward * sin(bend * 2.3) + limp * 2.0).normalized()
			_lay("Claw%s%d" % [s, i], root, root + d1 * l, root + (d1 + d2) * l, root + (d1 + d2 + d3) * l, delta, 1.0 if not thumb else 0.9)
	_lantern(delta)

func _lantern(delta: float) -> void:
	var arm: Post = _posts["ArmL"]
	var palm: Transform3D = (_parts["PalmL"] as Node3D).transform
	var knot := palm * Vector3(0, 1.05, -0.12)
	var how := _swing("Lantern", global_transform * knot, 3.4, 0.10, delta)
	var sling: float = clampf((pose["sling"] as Vector3).x, 0.0, 1.0)
	if sling > 0.01:
		var out := (arm.way(1.0) + arm.way(0.9)).normalized()
		how = Basis(how.get_rotation_quaternion().slerp(Quaternion(Vector3.DOWN, out.slerp(Vector3.DOWN, 0.001).normalized()), sling))
		# So it falls from there once he lets it.
		var s: Array = _hang["Lantern"]
		var now := global_transform * (knot + how * Vector3(0, -3.4, 0))
		s[1] = now - (now - (s[0] as Vector3)).limit_length(0.05)
		s[0] = now
	var plumb: float = clampf((pose["sling"] as Vector3).y, 0.0, 1.0)
	if plumb > 0.01:
		how = Basis(how.get_rotation_quaternion().slerp(Quaternion.IDENTITY, plumb))
	# It stops on the floor.
	knot.y = maxf(knot.y, 0.08 - (how * Vector3(0, -4.1, 0)).y)
	_put("Lantern", knot + how * Vector3(0, -1.50, 0), how, 0.86)
	_mark("WristL").position = palm * Vector3(0, 0.8, 0)
	_mark("LanternTop").position = knot + how * Vector3(0, -0.2, 0)

## Something heavy on a string: `knot` moves (in the world), it swings under it.
func _swing(n: String, knot: Vector3, long: float, drag: float, delta: float) -> Basis:
	var s: Array = _hang.get_or_add(n, [knot + Vector3.DOWN * long, knot + Vector3.DOWN * long])
	var steps := ceili(delta * 120.0)
	var h := delta / maxf(steps, 1)
	for i in steps:
		var now: Vector3 = s[0]
		var v: Vector3 = (now - s[1]) * (1.0 - (0.6 + drag * 10.0) * h)
		s[1] = now
		now += v + Vector3.DOWN * 26.0 * h * h
		s[0] = knot + (now - knot).normalized() * long
	if (s[0] as Vector3).distance_to(knot) > long + 3.0:
		s[0] = knot + Vector3.DOWN * long
		s[1] = s[0]
	var dir := global_basis.orthonormalized().inverse() * ((s[0] as Vector3) - knot).normalized()
	return Basis(Quaternion(Vector3.DOWN, dir)) if dir.y < 0.98 else Basis.from_euler(Vector3(PI, 0, 0))

# ---------------------------------------------------------------- the long posts on his back

func _backs(chest: Vector3, turn: Basis, delta: float, w: float) -> void:
	for i in 4:
		var c: Dictionary = BACK[i]
		var s := 1.0 if i % 2 == 0 else -1.0
		var root: Vector3 = chest + turn * (c["root"] as Vector3)
		# Sad: they hang round him and sway.
		var sway := Vector3(sin(_t * 0.62 + i * 1.7) * 0.28, sin(_t * 0.5 + i) * 0.14, sin(_t * 0.47 + i * 2.3) * 0.24)
		var up: Vector3 = root + turn * (c["up"] as Vector3) + sway * 0.4
		var tip: Vector3 = (c["tip"] as Vector3) + Vector3(chest.x * 0.5, (chest.y - 8.7) * 0.5, chest.z * 0.4) + sway
		var over := tip + Vector3(s * 0.7, 4.9, -0.2)
		var held := _pin("lamp%d_at" % i)
		if held > 0.0:
			# He bends one over and holds its lamp above a spot.
			var spot: Vector3 = (_pins["lamp%d_at" % i]["at"] as Spring).x + Vector3(0, 5.2, 0)
			tip = tip.lerp(spot, held)
			up = up.lerp(root + Vector3(s * 6.8, 3.6, 0.4), held)
			over = over.lerp(spot + Vector3(s * 3.4, 4.6, 2.4), held)
		# Angry: over the top and down onto the floor.
		var k: float = down[i]
		if k > 0.0:
			var foot := to_local(_foot_at("leg%d" % i))
			var stab := _pin("leg%d_at" % i)
			if stab > 0.0:
				foot = foot.lerp((_pins["leg%d_at" % i]["at"] as Spring).x, stab)
			var e := smoothstep(0.0, 1.0, k)
			var lift := sin(e * PI) * 4.0
			var side := Vector3(foot.x - root.x, 0, foot.z - root.z)
			tip = tip.lerp(foot + Vector3(0, SPIKE, 0), e) + Vector3(s * 1.5, lift, -1.0) * sin(e * PI) * 0.6
			up = up.lerp(root + side * 0.62 + Vector3(0, maxf(3.0 - foot.y * 0.25, 1.0), 0), e)
			over = over.lerp(foot + side * 0.10 + Vector3(0, maxf(6.6 - foot.y * 0.75, 1.6), 0), e) + Vector3(0, lift * 0.7, 0)
			if k >= 1.0 and not _set_down[i]:
				stepped.emit(to_global(foot))
			_set_down[i] = k >= 1.0
		else:
			_set_down[i] = false
		var it := _lay("Back%d" % i, root, up, over, tip, delta, 1.0 + 0.12 * w)
		var way := it.way(1.0)
		var bell: Node3D = _parts["Bell%d" % i]
		var small := 1.0 - smoothstep(0.25, 0.55, k)
		bell.visible = small > 0.02
		if bell.visible:
			_put("Bell%d" % i, tip, _stand(-(way + Vector3.DOWN * 0.8).normalized()), 0.92 * small)
		var spike: Node3D = _parts["Spike%d" % i]
		var sharp := smoothstep(0.45, 0.75, k)
		spike.visible = sharp > 0.02
		if spike.visible:
			_put("Spike%d" % i, tip - way * 0.04, _stand((way + Vector3.DOWN * 0.6).normalized()), 1.0)
			spike.scale = Vector3(1.0, sharp, 1.0)

## Where the point of a long leg is, in the world.
func tip(i: int) -> Vector3:
	return to_global((_posts["Back%d" % i] as Post).p[3] - Vector3(0, SPIKE, 0))

# ---------------------------------------------------------------- feet

func _homes() -> Dictionary:
	var h := {"R": Vector3(1.35, 0, -0.1), "L": Vector3(-1.45, 0, 0.35)}
	for i in 4:
		h["leg%d" % i] = BACK[i]["foot"]
	return h

func _plant() -> void:
	var h := _homes()
	for f: String in h:
		var at := to_global(h[f])
		_feet[f] = {"at": at, "from": at, "to": at, "now": at, "k": 1.0}

func _foot_at(f: String) -> Vector3:
	return _feet[f]["now"]

## Feet stay where they are put. When he has moved too far off, one takes a step.
## `pairs`: which of them may step at the same time.
func _stride(names: Array, delta: float, reach: float, time: float, high: float, pairs: Array) -> void:
	var h := _homes()
	var lead := Vector3(_speed.x, 0, _speed.z) * time * 0.9
	for f: String in names:
		var foot: Dictionary = _feet[f]
		var home := to_global(h[f])
		if foot["k"] < 1.0:
			foot["k"] = minf(foot["k"] + delta / time, 1.0)
			var k: float = foot["k"]
			foot["to"] = (foot["to"] as Vector3).lerp(home + lead, 0.25)
			var now: Vector3 = (foot["from"] as Vector3).lerp(foot["to"], smoothstep(0.0, 1.0, k))
			now.y = lerpf((foot["from"] as Vector3).y, global_position.y, k) + sin(pow(k, 0.75) * PI) * high
			foot["now"] = now
			if k >= 1.0:
				foot["at"] = foot["to"]
				foot["now"] = foot["to"]
				stepped.emit(foot["to"])
			continue
		foot["now"] = foot["at"]
		var gap := (foot["at"] as Vector3).distance_to(home + lead * 0.4)
		var may := gap > reach
		for other: String in names:
			if other == f or not may:
				continue
			var mates: bool = pairs.any(func(pair: Array) -> bool: return f in pair and other in pair)
			if mates:
				continue
			if _feet[other]["k"] < (0.6 if not pairs.is_empty() else 1.0):
				may = false
			elif _feet[other]["k"] >= 1.0 and (_feet[other]["at"] as Vector3).distance_to(to_global(h[other]) + lead * 0.4) > gap + 0.05:
				may = false
		if may:
			foot["from"] = foot["at"]
			foot["to"] = home + lead
			foot["k"] = 0.0

func _legs(hips: Vector3, lean: Basis, delta: float, w: float) -> void:
	if w < 0.5:
		_stride(["R", "L"], delta, 0.42, 0.52, 0.55, [])
	if down[3] >= 1.0:
		_stride(["leg0", "leg1", "leg2", "leg3"], delta, 1.0, 0.24, 1.9, [["leg0", "leg3"], ["leg1", "leg2"]])
	else:
		var h := _homes()
		for i in 4:
			var at := to_global(h["leg%d" % i])
			_feet["leg%d" % i] = {"at": at, "from": at, "to": at, "now": at, "k": 1.0}
	for s: String in ["R", "L"]:
		var k := 1.0 if s == "R" else -1.0
		var hip := hips + lean * Vector3(0.44 * k, -0.42, 0)
		var sole := to_local(_foot_at(s))
		# Up on the long legs his own feet only dangle.
		var lifted := smoothstep(0.35, 0.8, wild)
		var limp: Spring = _springs.get_or_add("sole" + s, Spring.new(global_transform * sole))
		var dangle := hip + Vector3(0.55 * k, -3.05 + 0.10 * sin(_t * 2.0 + k), 0.75 + 0.18 * sin(_t * 1.6 + k * 1.4))
		dangle = to_local(limp.to(global_transform * dangle, 1.3, 0.28, delta))
		dangle.y = maxf(dangle.y, 0.12)
		sole = sole.lerp(dangle, lifted)
		var roll: float = sin(clampf(_feet[s]["k"], 0.0, 1.0) * PI) * (1.0 - lifted)
		var how := Basis.from_euler(Vector3(-0.40 * roll - 0.45 * lifted, -0.22 * k * (1.0 - lifted), 0.20 * k * lifted))
		var ankle := sole + how * Vector3(0, 1.20, 0)
		var leg := _limb("Leg" + s, hip, ankle, 3.7, Vector3(-0.30 * k, 0.0, -1.0), delta)
		leg.p[2] = leg.p[2].lerp(ankle + how * Vector3(0, 0.95, 0), 0.5)
		leg.mi.set_instance_shader_parameter("p2", leg.p[2])
		_put("Foot" + s, sole, how)

# ---------------------------------------------------------------- phone, face, lamps

func _phone(hips: Vector3, lean: Basis, chest: Vector3, turn: Basis, delta: float, w: float) -> void:
	var knot := chest + turn * Vector3(0, -0.10, 0)
	var hang := _swing("Phone", global_transform * knot, 2.2, 0.16, delta)
	# It can't swing out of his cage.
	var still := lean.get_rotation_quaternion()
	var gap := still.angle_to(hang.get_rotation_quaternion())
	if gap > 0.30:
		hang = Basis(still.slerp(hang.get_rotation_quaternion(), 0.30 / gap))
	var ring := sin(_t * 62.0) * 0.10 * ringing
	var how := hang * Basis.from_euler(Vector3(0, 0.12 * sin(_t * 0.47), ring))
	var at := knot + hang * Vector3(0, -2.55, 0)
	_put("Phone", at, how, 1.0)
	_mark("CollarIn").position = knot
	_mark("PhoneTop").position = at + how * Vector3(0, 1.05, 0.25)
	_mark("PhoneSide").position = at + how * Vector3(0.75, 0.10, -0.62)
	# Off the hook: it dangles in front of his knees. When it rings for real it is back on.
	_hook = move_toward(_hook, 1.0 if w > 0.4 else 0.0, delta * 3.0)
	# The cord comes out over the hoop, so it never swings into his legs.
	var hoop: Transform3D = (_parts["Hoop"] as Node3D).transform
	var side := to_global(hoop * Vector3(0.24, 0.0, -1.10))
	var drop := _swing("Handset", side, 2.1, 0.06, delta)
	var loose := Transform3D(drop * Basis.from_euler(Vector3(0, 0.5 * sin(_t * 0.6), PI * 0.5)), to_local(side) + drop * Vector3(0, -2.1, 0))
	var jump := absf(sin(_t * 26.0)) * 0.30 * ringing
	var on := Transform3D(how * Basis.from_euler(Vector3(0, 0, sin(_t * 41.0) * 0.16 * ringing)), at + how * Vector3(0, 1.42 + jump, 0.27))
	var k := smoothstep(0.0, 1.0, _hook)
	(_parts["Handset"] as Node3D).transform = loose.interpolate_with(on, k)
	_mark("HandTop").position = (_parts["Handset"] as Node3D).transform * Vector3(0.98, -0.05, 0)

func _face(delta: float, w: float) -> void:
	_blink -= delta
	if _blink < -0.18:
		_blink = randf_range(2.6, 6.0)
	# The mask: whole and sad, or broken along its gold with the light coming out.
	var broke := smoothstep(0.50, 0.70, wild)
	var chatter := sin(_t * 33.0) * 0.03 * w + twitch * 0.10 * sin(_t * 57.0)
	var r: MeshInstance3D = _parts["MaskR"]
	var l: MeshInstance3D = _parts["MaskL"]
	var jaw: Node3D = _parts["Jaw"]
	r.transform = Transform3D(Basis.from_euler(Vector3(0, -0.06, -0.11) * broke), Vector3(0.11, 0.07, 0.0) * broke)
	l.transform = Transform3D(Basis.from_euler(Vector3(0, 0.06, 0.09) * broke), Vector3(-0.12, 0.03, 0.03) * broke)
	jaw.transform = Transform3D(Basis.from_euler(Vector3(-0.20 - chatter * 2.0, 0, 0.05) * broke), Vector3(0.03, -0.42 - absf(chatter) * 2.0 - twitch * 0.12, 0.02) * broke)
	for m: MeshInstance3D in [r, l, jaw as MeshInstance3D]:
		m.set_blend_shape_value(0, broke)
	# The pupils: he looks at the floor, or at you.
	var gaze := Vector2(0.10 * sin(_t * 0.31) + 0.05 * sin(_t * 0.83), -0.13)
	if look != Vector3.INF:
		var d := (_parts["Mask"] as Node3D).transform.affine_inverse() * look
		gaze = Vector2(clampf(d.x / maxf(-d.z, 2.0), -0.8, 0.8) * 0.20, clampf(d.y / maxf(-d.z, 2.0), -0.8, 0.8) * 0.18 - 0.02)
	gaze += Vector2(sin(_t * 47.0), sin(_t * 53.0)) * 0.012 * w
	var g: Vector3 = (_springs.get_or_add("gaze", Spring.new()) as Spring).to(Vector3(gaze.x, gaze.y, 0), 3.2, 0.8, delta)
	(_parts["PupR"] as Node3D).position = Vector3(g.x, g.y - 0.02, -0.235)
	(_parts["PupL"] as Node3D).position = Vector3(g.x, g.y - 0.02, -0.17)
	# A gold drop runs down the mask and falls.
	_tear += delta
	var tear: Node3D = _parts["Tear"]
	if wild > 0.0:
		tear.visible = false
	elif _drop_v > 0.0:
		_drop_v += 20.0 * delta
		tear.global_position.y -= _drop_v * delta
		if tear.global_position.y < global_position.y + 0.2:
			wept.emit(Vector3(tear.global_position.x, global_position.y, tear.global_position.z))
			tear.visible = false
			_drop_v = 0.0
			_tear = 0.0
	elif _tear > 2.0:
		var k := clampf((_tear - 2.0) / 2.6, 0.0, 1.0)
		tear.visible = true
		var on: Transform3D = (_parts["Mask"] as Node3D).transform
		tear.transform = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.15, 0.62, k)), on * Vector3(0.535, lerpf(-0.40, -0.95, k * k), -0.98 + 0.08 * k))
		if k >= 1.0:
			_drop_v = 0.4

func _glow(w: float) -> void:
	for n: String in lamps:
		var l: Dictionary = lamps[n]
		var x: float = l["seed"]
		var face := n in ["EyeR", "EyeL", "Core", "Under", "Bulb"]
		var k := 1.0
		# Now and then one buzzes and nearly goes out.
		var slow := sin(_t * 0.9 + x) * sin(_t * 0.37 + x * 2.0)
		if slow > 0.86 and not face and n != "LanternGlass":
			k = 1.0 if sin(_t * 31.0 + x) > -0.3 else 0.0
		k *= maxf(l["base"], w) * charge * float(l["alive"])
		if n.begins_with("Eye"):
			var closed := maxf(shut, smoothstep(0.0, 0.05, -_blink) * (1.0 - smoothstep(0.11, 0.18, -_blink)) * (1.0 - w))
			k *= 1.0 - closed
		(l["node"] as MeshInstance3D).set_instance_shader_parameter("lit", k + 0.4 * w * float(l["base"]))
		if l["halo"]:
			(l["halo"] as MeshInstance3D).visible = k > 0.05
			(l["halo"] as MeshInstance3D).set_instance_shader_parameter("power", k)
	for l in _lights:
		l.light_energy = float(l.get_meta("power")) * charge

## Puts the knots of the wires where the pieces are now.
func _tie_up() -> void:
	var yoke: Post = _posts["Yoke"]
	for s: String in ["R", "L"]:
		var e := 0.0 if s == "R" else 1.0
		_mark("Yoke" + s).position = yoke.at(absf(e - 0.02))
		_mark("Yoke" + s + "2").position = yoke.at(absf(e - 0.08))
		_mark("Arm" + s).position = (_posts["Arm" + s] as Post).at(0.03)
	for n: String in ["GlobeR", "CubeL"]:
		_mark(n).position = (_parts[n] as Node3D).transform * Vector3(0, 1.1, 0)
	_mark("CubeRib").position = (_parts["CubeRib"] as Node3D).transform * Vector3(0, -1.1, 0)
	_mark("GlobeRib").position = (_parts["GlobeRib"] as Node3D).transform * Vector3(0, -1.1, 0)
	var hat: Transform3D = (_parts["Shade"] as Node3D).transform
	_mark("HatR").position = hat * Vector3(2.75, -0.35, 0.3)
	_mark("HatL").position = hat * Vector3(-2.75, -0.35, 0.3)
	_mark("BackA").position = (_posts["Back0"] as Post).at(0.52)
	_mark("BackB").position = (_posts["Back1"] as Post).at(0.52)
	_mark("BackC").position = (_posts["Back2"] as Post).at(0.80)
	_mark("BackD").position = (_posts["Back3"] as Post).at(0.80)
