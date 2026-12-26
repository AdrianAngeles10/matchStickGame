class_name ConductorModel
extends Node3D

## A hoof (or a hand) came down.
signal stepped(which: String)
## The Conductor's body: puts his skin on, holds his poses and changes him.
## A pose is a Dictionary of joint -> rotation. Joints left out go to STAND.
## "hips" moves the pelvis, "footr"/"footl" move a hoof from where it stands, and
## "handr_at"/"handl_at" pin a hand to a spot (model space): the arm bends to reach it.

const SKIN := preload("res://shaders/conductor.gdshader")
const LINE := preload("res://shaders/conductor_outline.gdshader")
const FACE := preload("res://models/textures/deer_face.png")
const FACE_AFTER := preload("res://models/textures/deer_face_wild.png")
const TALL := 13.0

const COAT := ["Coat", "SkirtR", "SkirtL", "SkirtB", "SleeveR", "SleeveR2", "SleeveL", "Hat", "Punch", "BladeA", "BladeB"]
const AFTER := ["Rags", "Ridge", "RidgeR", "Tail"]
const JOINTS := {
	"body": "Body", "neck": "Neck", "head": "Head", "jaw": "Jaw", "earr": "EarR", "earl": "EarL", "tail": "Tail",
	"armr": "ArmR", "forer": "ForeR", "handr": "HandR", "arml": "ArmL", "forel": "ForeL", "handl": "HandL", "claws": "ClawsL",
	"punch": "Punch", "hat": "Hat",
}

const STAND := {
	"hips": Vector3(0, -0.35, 0), "hips_turn": Vector3.ZERO, "body": Vector3(-0.22, 0, 0), "neck": Vector3(-0.38, 0, 0), "head": Vector3(0.22, 0, 0.05), "jaw": Vector3.ZERO,
	"earr": Vector3(0, 0.1, -0.22), "earl": Vector3(0, -0.1, 0.22), "tail": Vector3.ZERO,
	"armr": Vector3(0.10, 0, 0.06), "forer": Vector3(0.22, 0, 0), "handr": Vector3(-0.62, 0.10, 0.0),
	"arml": Vector3(0.16, 0, -0.10), "forel": Vector3(0.40, 0, 0.05), "handl": Vector3(-0.10, 0.45, 0), "claws": Vector3(-0.16, 0, 0), "punch": Vector3.ZERO, "hat": Vector3.ZERO,
	"footr": Vector3(0.18, 0, -0.35), "footl": Vector3(-0.18, 0, 0.35), "heelr": Vector3.ZERO, "heell": Vector3.ZERO, "jaws": Vector3.ZERO,
}
## On all fours: chest low, back up, both hands on the floor.
const BEAST := {
	"hips": Vector3(0, -0.75, 1.6), "body": Vector3(-1.22, 0, 0), "neck": Vector3(0.50, 0, 0), "head": Vector3(0.62, 0, 0), "jaw": Vector3(-0.42, 0, 0),
	"earr": Vector3(0, -0.45, 0.10), "earl": Vector3(0, 0.45, -0.10), "tail": Vector3(1.4, 0, 0),
	"footr": Vector3(0.45, 0, 2.1), "footl": Vector3(-0.45, 0, 1.1), "heelr": Vector3(0.15, 0, 0), "heell": Vector3(0.15, 0, 0),
	"handr_at": Vector3(1.75, 1.42, -3.0), "handl_at": Vector3(-1.75, 0.62, -2.3), "handr": Vector3(0.0, 1.25, 0), "handl": Vector3(1.20, 0.15, 0), "claws": Vector3(0.34, 0, 0),
}

var model: Node3D
## Meters per second he's walking forward, and how fast he's turning. Moves his legs.
var pace := 0.0
var turning := 0.0
var on_fours := false
var galloping := false
## Half the length of a step when he walks in a scene: long, slow, with all of his
## weight in it. 0 is the quick walk he fights with.
var strut := 0.0
## Rocks him when he's hit, 0 to 1.
var flinch := 0.0
var pose := {}
## How far the jaws of the ticket punch are open, in radians.
var jaws := 0.0
## 0 normal, 1 blink, 2 hurt, 3 attack
var face := 0
var changed := false
var skins: Array[ShaderMaterial] = []

var _n := {}
var _rest := {}
var _faces: ShaderMaterial
var _lava: ShaderMaterial
var _flame: ShaderMaterial
var _fires: Array[Node3D] = []
var _blink := 2.0
var _line := -2.0
var _sway := {}
var _was := Vector3.ZERO
var _t := 0.0
var _cycle := 0.0
var _stepping := 0.0
var _strut := 0.0
var _steps := {}
var _fire := 0.0
var _glow: OmniLight3D

func _ready() -> void:
	model = (load("res://models/conductor.glb") as PackedScene).instantiate()
	add_child(model)
	for n: Node3D in model.find_children("*", "Node3D", true, false):
		_n[str(n.name)] = n
		_rest[str(n.name)] = n.position
	_dress()
	for i: String in _n:
		if i.begins_with("Fire"):
			_fires.append(_n[i])
			_n[i].visible = false
	for i: String in ["Cracks", "Throat"]:
		_n[i].visible = false
	_glow = OmniLight3D.new()
	_glow.light_color = Color("ff8a3a")
	_glow.omni_range = 18.0
	_glow.light_energy = 0.0
	_glow.position = Vector3(0, 3.0, -1.5)
	_n["Head"].add_child(_glow)
	pose = STAND.duplicate()
	_apply(pose)

## Where he is in his walk: a hoof lands every half turn.
func stride() -> float:
	return _cycle

func joint(n: String) -> Node3D:
	return _n[n]

func _skin(pattern: String, burn: int, spots: bool, shifts: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SKIN
	m.set_shader_parameter("palette", preload("res://models/textures/palette.png"))
	m.set_shader_parameter("palette_after", preload("res://models/textures/palette_conductor.png") if shifts else preload("res://models/textures/palette.png"))
	if pattern == "":
		m.set_shader_parameter("ink", 0.0)
	else:
		m.set_shader_parameter("pattern", load("res://models/textures/deer_%s.png" % pattern))
	m.set_shader_parameter("spots", 1.0 if spots else 0.0)
	m.set_shader_parameter("tall", TALL)
	m.set_shader_parameter("burn", burn)
	var line := ShaderMaterial.new()
	line.shader = LINE
	line.set_shader_parameter("burn", burn)
	m.next_pass = line
	skins.append(m)
	skins.append(line)
	return m

func _dress() -> void:
	_faces = ShaderMaterial.new()
	_faces.shader = preload("res://shaders/toon.gdshader")
	_faces.set_shader_parameter("mode", 1)
	_faces.set_shader_parameter("drawn", FACE)
	_lava = ShaderMaterial.new()
	_lava.shader = preload("res://shaders/lava.gdshader")
	_lava.set_shader_parameter("heat", 0.8)
	_flame = ShaderMaterial.new()
	_flame.shader = preload("res://shaders/flame.gdshader")
	_flame.set_shader_parameter("heat", 0.7)
	var made := {}
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var burn := 1 if str(mi.name) in COAT else (2 if str(mi.name) in AFTER else 0)
		for i in mi.mesh.get_surface_count():
			var kind := mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			if kind == "Drawn":
				mi.set_surface_override_material(i, _faces)
			elif kind == "Lava":
				mi.set_surface_override_material(i, _lava)
			elif kind == "Flame":
				mi.set_surface_override_material(i, _flame)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				var key := "%s%d" % [kind, burn]
				if not made.has(key):
					made[key] = _skin({"Fur": "fur", "Cloth": "cloth", "Bone": "bone"}.get(kind, ""), burn, kind == "Fur", kind != "Glove" and kind != "Tooth")
					if kind in ["Glove", "Tooth"]:
						made[key].set_shader_parameter("hue_drift", 0.3)
				mi.set_surface_override_material(i, made[key])

## The burning line, in metres above his hooves. TALL is all of him.
func set_line(at: float) -> void:
	_line = at
	for m in skins:
		m.set_shader_parameter("burn_line", at)
	var now := at > 6.0
	if now != changed:
		changed = now
		_faces.set_shader_parameter("drawn", FACE_AFTER if now else FACE)
		for i: String in ["Cracks", "Throat"]:
			_n[i].visible = now
	for i in COAT:
		_n[i].visible = at < TALL

func set_fire(k: float) -> void:
	_fire = k
	_glow.light_energy = 5.0 * k
	for f in _fires:
		f.visible = k > 0.01
		f.scale = Vector3.ONE * maxf(k, 0.01)

## How brightly his fire lights up what's around him. 5 is normal.
func dim(k: float) -> void:
	_glow.light_energy = k

## 1: only his eyes and his lamp show. 0: normal.
func set_dark(k: float) -> void:
	for m in skins:
		m.set_shader_parameter("dark", k)

func flash(k: float) -> void:
	for m in skins:
		m.set_shader_parameter("flash", k)

## `to` over STAND (or over BEAST once he is down there), blended by `speed`.
func go(to: Dictionary, delta: float, speed := 10.0, base := STAND) -> void:
	var k := 1.0 - exp(-speed * delta)
	for j: String in STAND:
		var want: Vector3 = to.get(j, base.get(j, STAND[j]))
		pose[j] = (pose.get(j, STAND[j]) as Vector3).lerp(want, k)
	for j: String in ["handr_at", "handl_at"]:
		var pinned: Variant = to.get(j, base.get(j, null))
		pose[j + "_on"] = move_toward(pose.get(j + "_on", 0.0), 1.0 if pinned != null else 0.0, delta * speed * 0.4)
		if pinned != null:
			pose[j] = (pose.get(j, pinned) as Vector3).lerp(pinned, k)

func _process(delta: float) -> void:
	_t += delta
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(2.0, 5.0)
	_faces.set_shader_parameter("expression", float(1 if face == 0 and _blink < 0.0 and not changed else face))
	_walk(delta)
	_apply(pose)
	_dangle(delta)
	for m in skins:
		m.set_shader_parameter("floor_y", global_position.y)

## The rest of him walks too: the hips swing out over the hoof that's down and sink
## as the next one lands, the shoulders turn against them, the arms swing, and the
## neck gives at every step like a deer's.
func _swagger(p: Dictionary) -> Dictionary:
	if _strut < 0.01:
		return p
	var q := p.duplicate()
	var w := _strut * _stepping
	var s := sin(_cycle)
	var c := cos(_cycle)
	var up := pow(absf(sin(_cycle - 0.22)), 0.7)
	q["hips"] = (p["hips"] as Vector3) + Vector3(s * 0.30, (up - 0.80) * 0.36, c * c * 0.06) * w
	q["body"] = (p["body"] as Vector3) + Vector3((up - 0.6) * 0.07, c * 0.15, -s * 0.055) * w
	q["neck"] = (p["neck"] as Vector3) + Vector3((0.55 - up) * 0.16, -c * 0.07, s * 0.02) * w
	q["head"] = (p["head"] as Vector3) + Vector3((up - 0.55) * 0.13, -c * 0.07, s * 0.03) * w
	q["armr"] = (p["armr"] as Vector3) + Vector3(-c * 0.34, 0, 0.03) * w
	q["forer"] = (p["forer"] as Vector3) + Vector3(maxf(-c, 0.0) * 0.26, 0, 0) * w
	q["arml"] = (p["arml"] as Vector3) + Vector3(c * 0.34, 0, -0.03) * w
	q["forel"] = (p["forel"] as Vector3) + Vector3(maxf(c, 0.0) * 0.26, 0, 0) * w
	return q

func _apply(given: Dictionary) -> void:
	var p := _swagger(given)
	var hips: Vector3 = p["hips"]
	var turn := Basis.from_euler(p.get("hips_turn", Vector3.ZERO))
	var body: Node3D = _n["Body"]
	body.position = _rest["Body"] + hips
	for j: String in JOINTS:
		(_n[JOINTS[j]] as Node3D).rotation = p[j]
	var open: float = (p.get("jaws", Vector3.ZERO) as Vector3).x + jaws
	_n["BladeA"].rotation.y = -open
	_n["BladeB"].rotation.y = open
	body.basis = turn * Basis.from_euler(p["body"] + Vector3(-0.09 * flinch, 0.05 * flinch, 0))
	var bob := absf(sin(_cycle + 0.4)) * _stepping * (0.16 if not galloping else 0.45) * (1.0 - _strut)
	body.position.y -= bob * 0.8
	if galloping:
		body.rotation.x += sin(_cycle) * 0.12 * _stepping
	for s: String in ["R", "L"]:
		var low := s.to_lower()
		var foot: Vector3 = p["foot" + low]
		if _steps.has("foot" + low):
			# Walking, the feet take over from the pose.
			foot = foot.lerp(Vector3(foot.x, foot.y, 1.6 if on_fours else 0.0), _stepping) + (_steps["foot" + low] as Vector3)
		_leg(s, hips - Vector3(0, bob, 0), turn, foot, p["heel" + low])
		var on: float = p.get("hand%s_at_on" % low, 0.0)
		if on > 0.0:
			_arm(s, p["hand%s_at" % low] + (_steps.get("hand%s_at" % low, Vector3.ZERO) as Vector3), on)
	# The coat tails hang from the waist: they follow the knees and stay out of their way.
	var lean: float = (p["body"] as Vector3).x
	_n["SkirtR"].rotation = Vector3(-lean * 0.8 + 0.20 + maxf(-(p["footr"] as Vector3).z, 0.0) * 0.60, 0, 0.06)
	_n["SkirtL"].rotation = Vector3(-lean * 0.8 + 0.20 + maxf(-(p["footl"] as Vector3).z, 0.0) * 0.60, 0, -0.06)
	_n["SkirtB"].rotation = Vector3(-lean * 0.8 - 0.05, 0, 0)

## Hip, knee, hock and hoof: the lowest bone keeps its slant, the upper two bend to reach it.
func _leg(s: String, hips: Vector3, turn: Basis, move: Vector3, heel: Vector3) -> void:
	var hip: Vector3 = _rest["Leg" + s]
	var knee: Vector3 = _rest["Shin" + s]
	var hock: Vector3 = _rest["Foot" + s]
	var pelvis: Vector3 = _rest["Body"]
	var from := pelvis + hips + turn * (hip - pelvis)
	var sole := hip + knee + hock
	sole.y = 0.0
	sole += move
	var cannon := Basis.from_euler(heel)
	var ankle := sole + cannon * Vector3(0, (hip + knee + hock).y, 0)
	var q := _bend(from, ankle, knee, hock, Vector3(signf(hip.x) * 0.25, 0.1, -1))
	var leg: Node3D = _n["Leg" + s]
	leg.position = from
	leg.basis = q[0]
	_n["Shin" + s].basis = q[0].inverse() * q[1]
	_n["Foot" + s].basis = q[1].inverse() * cannon

func _arm(s: String, at: Vector3, on: float) -> void:
	var arm: Node3D = _n["Arm" + s]
	var fore: Node3D = _n["Fore" + s]
	var hand: Node3D = _n["Hand" + s]
	var body: Node3D = _n["Body"]
	var from := body.transform * arm.position
	var q := _bend(from, at, fore.position, hand.position, Vector3(signf(arm.position.x) * 0.9, 0.2, 0.9))
	var inv := body.basis.orthonormalized().inverse()
	var want := inv * q[0]
	var bent := q[0].inverse() * q[1]
	var palm := q[1].inverse() * Basis.from_euler(hand.rotation)
	arm.basis = Basis(arm.quaternion.slerp(want.get_rotation_quaternion(), on))
	fore.basis = Basis(fore.quaternion.slerp(bent.get_rotation_quaternion(), on))
	hand.basis = Basis(hand.quaternion.slerp(palm.get_rotation_quaternion(), on))

## Hooves (and hands, down on all fours) that walk: they stay put on the floor while
## he moves over them, then swing forward.
func _walk(delta: float) -> void:
	var want := clampf(absf(pace) / (1.6 if strut <= 0.0 else 0.4), 0.0, 1.0)
	_strut = lerpf(_strut, 1.0 if strut > 0.0 else 0.0, 1.0 - exp(-6.0 * delta))
	_stepping = lerpf(_stepping, maxf(want, clampf(absf(turning) * 0.8, 0.0, 0.7)), 1.0 - exp(-9.0 * delta))
	var reach := (1.9 if on_fours else 1.25) * (1.35 if galloping else 1.0)
	if strut > 0.0:
		reach = strut
	var rate := (maxf(absf(pace), 2.2 * _stepping) if strut <= 0.0 else absf(pace)) / (4.0 * reach) * TAU
	var was := _cycle
	_cycle += rate * delta * (1.0 if pace >= -0.1 else -1.0)
	var feet := {"footr": 0.0, "footl": PI}
	if on_fours:
		feet = {"footr": 0.0, "footl": 0.7, "handr_at": PI, "handl_at": PI + 0.7} if galloping else {"footr": 0.0, "footl": PI, "handr_at": PI + 0.35, "handl_at": 0.35}
	_steps.clear()
	for f: String in feet:
		var a := wrapf(_cycle + feet[f], 0.0, TAU)
		var z := 0.0
		var y := 0.0
		if a < PI:
			z = lerpf(-reach, reach, a / PI)
		else:
			var k := (a - PI) / PI
			z = lerpf(reach, -reach, smoothstep(0.0, 1.0, k))
			if strut > 0.0:
				# Up quick, hangs there, and comes down like it means it.
				z = lerpf(reach, -reach, smoothstep(0.0, 0.86, k))
				y = sin(pow(k, 0.85) * PI) * 1.15
			else:
				y = sin(k * PI) * (1.5 if galloping else (1.0 if not on_fours else 0.8))
		var travel := clampf(absf(pace) / (1.6 if strut <= 0.0 else 0.4), 0.0, 1.0)
		_steps[f] = Vector3(0, y * _stepping, z * travel * _stepping)
		var b := wrapf(was + feet[f], 0.0, TAU)
		if _stepping > 0.35 and b > PI and a < PI and b > a:
			stepped.emit(f)

## Two bones from `a` to `b` that fold towards `pole`. Returns both bases.
func _bend(a: Vector3, b: Vector3, one: Vector3, two: Vector3, pole: Vector3) -> Array[Basis]:
	var l1 := one.length()
	var l2 := two.length()
	var d := b - a
	var len := clampf(d.length(), absf(l1 - l2) + 0.05, l1 + l2 - 0.01)
	var dir := d.normalized()
	var side := (pole - dir * pole.dot(dir)).normalized()
	var c := clampf((l1 * l1 + len * len - l2 * l2) / (2.0 * l1 * len), -1.0, 1.0)
	var mid := a + dir * l1 * c + side * l1 * sqrt(1.0 - c * c)
	var end := a + dir * len
	return [_aim(one, mid - a), _aim(two, end - mid)]

func _aim(rest: Vector3, to: Vector3) -> Basis:
	return Basis(Quaternion(rest.normalized(), to.normalized()))

## Whatever hangs off his antlers keeps hanging down, and swings.
func _dangle(delta: float) -> void:
	for n: String in ["Lamp", "Ticket0", "Ticket1"]:
		var node: Node3D = _n[n]
		var s: Array = _sway.get(n, [Vector2.ZERO, Vector2.ZERO, node.global_position])
		var moved: Vector3 = (node.global_position - s[2]) / maxf(delta, 0.001)
		var pull := Vector2(moved.z, -moved.x).limit_length(14.0) * 0.05
		s[1] += ((pull - s[0]) * (26.0 if n == "Lamp" else 60.0) - s[1] * 2.6) * delta
		s[0] = (s[0] + s[1] * delta).limit_length(1.2)
		s[2] = node.global_position
		_sway[n] = s
		var up := (node.get_parent() as Node3D).global_basis.orthonormalized().inverse()
		node.basis = up * global_basis.orthonormalized() * Basis.from_euler(Vector3(s[0].x, 0, s[0].y))
	# Fire always burns upwards.
	for f in _fires:
		if f.visible:
			var up := (f.get_parent() as Node3D).global_basis.orthonormalized().inverse()
			f.basis = (up * global_basis.orthonormalized()).scaled_local(Vector3.ONE * maxf(_fire, 0.01))
