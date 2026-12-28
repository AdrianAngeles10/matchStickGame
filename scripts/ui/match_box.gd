class_name MatchBox
extends Control
## The pause screen: a burning match swings across and the game goes dark behind
## it. A matchbox comes flying after it, stops, and its drawer keeps going.
## Every option is a match in the drawer (MatchList writes the words on them), the
## printed front of the box carries the pages. `inside` is where those go.
## All of it is springs and a little physics, so it never plays the same way twice.
## Without a screen (tests) there's no box, only `inside`.

signal gone

## Pixels in one unit of the 3D scene, right at the front of the box.
const U := 100.0
## The front of the box, in pixels from the middle of the screen.
const FACE := Rect2(-325, -400, 1080, 760)
const DEEP := 2.1
## How far the drawer comes out.
const OPEN := 4.2
## The camera: how far off, and where it looks from. Up and to the left, so you
## see the striking strip on top and the end of the drawer.
const FAR := 14.0
const EYE := Vector2(-11.5, 8.6)

## The swing: seconds, from what, how long a reach, how far to each side.
const SWING := 0.34
const PIVOT := Vector2(0.6, 8.8)
const RADIUS := 9.4
const WIDE := 1.18

## How the box hangs there: from a bit away and crooked, or close up and straight.
const AWAY := {"pos": Vector2(-2, 26), "roll": -0.034, "scale": 0.885}
const NEAR := {"pos": Vector2(0, 6), "roll": 0.0, "scale": 0.985}

class Stick:
	var node: Node3D
	var head: ShaderMaterial
	var y := 0.0
	var slide := 0.0
	var v_slide := 0.0
	var up := 0.0
	var v_up := 0.0
	var turn := 0.0
	var v_turn := 0.0
	var lift := 0.0
	var v_lift := 0.0
	var ember := 0.0

var inside: Control
## How many options there are. 0: the drawer stays shut (settings on the main menu).
var options := 0

var _dark: ShaderMaterial
var _light: ShaderMaterial
var _back: SubViewport
var _front: SubViewport
var _cams: Array[Camera3D] = []
var _box: Node3D
var _tray: Node3D
var _sticks: Array[Stick] = []
var _mats: Array[ShaderMaterial] = []
var _flame: Node3D
var _flame_mats: Array[ShaderMaterial] = []
var _swinger: Node3D
var _loose := LooseMatches.new()
var _loose_nodes: Array[Node3D] = []
var _fx: Control
var _crackle: AudioStreamPlayer
var _pitch := 0.9

var _open := false
var _leaving := false
var _t := 0.0
var _out := 0.0
var _picked := 0
var _near := false
var _spilled := false

var _pos := Vector2.ZERO
var _v := Vector2.ZERO
var _roll := 0.0
var _v_roll := 0.0
var _size := 1.0
var _v_size := 0.0
var _drawer := 0.0
var _v_drawer := 0.0
var _fire := Vector3.ZERO
var _v_fire := Vector3.ZERO
var _power := 0.0
var _burst := 0.0
var _eye := EYE
var _mouse := Vector2.ZERO
var _streak: Array[Vector2] = []
var _sparks: Array[Dictionary] = []
var _smoke: Array[Dictionary] = []

# --- Building ----------------------------------------------------------------

func _init() -> void:
	inside = Control.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() == "headless":
		add_child(inside)
		inside.set_anchors_and_offsets_preset(PRESET_CENTER)
		return
	var night := ColorRect.new()
	night.set_anchors_preset(PRESET_FULL_RECT)
	night.mouse_filter = MOUSE_FILTER_IGNORE
	_dark = ShaderMaterial.new()
	_dark.shader = load("res://shaders/pause_dark.gdshader")
	night.material = _dark
	add_child(night)
	var world := World3D.new()
	_back = _window(world, 1)
	add_child(inside)
	inside.set_anchors_and_offsets_preset(PRESET_CENTER)
	_fx = Control.new()
	_fx.set_anchors_preset(PRESET_FULL_RECT)
	_fx.mouse_filter = MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fire)
	add_child(_fx)
	_front = _window(world, 2)
	_build()
	resized.connect(_fit)
	get_window().size_changed.connect(_fit)
	_fit()
	_crackle = Sfx.make_loop("burn_loop", self, -26.0)
	# Drawn once now, so the first pause doesn't stutter.
	_place(0.0)
	for v in [_back, _front]:
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
	visible = false

## A see-through picture of the 3D scene. The box is behind the words, the loose
## matches and the flame in front of them.
func _window(world: World3D, layer: int) -> SubViewport:
	var v := SubViewport.new()
	v.transparent_bg = true
	v.world_3d = world
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	v.positional_shadow_atlas_size = 0
	add_child(v)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.near = 1.0
	cam.far = 60.0
	cam.cull_mask = layer
	v.add_child(cam)
	_cams.append(cam)
	var r := TextureRect.new()
	r.texture = v.get_texture()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_preset(PRESET_FULL_RECT)
	r.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(r)
	return v

func _fit() -> void:
	# As sharp as the window, up to a point.
	var px := Vector2(get_window().size)
	px *= minf(1.0, 1440.0 / maxf(px.y, 1.0))
	for v in [_back, _front]:
		v.size = Vector2i(maxi(int(px.x), 64), maxi(int(px.y), 64))
	_loose.ground = -size.y * 0.5 / U + 0.24
	_loose.left = -size.x * 0.5 / U

func _paint(colors: Array, pattern := 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/box_toon.gdshader")
	for i in 4:
		m.set_shader_parameter(["deep", "shade", "base", "bright"][i], Color(colors[i]))
	m.set_shader_parameter("pattern", pattern)
	_mats.append(m)
	return m

func _ink(wide: float, boxy: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/box_ink.gdshader")
	m.set_shader_parameter("width", wide)
	m.set_shader_parameter("boxy", boxy)
	return m

func _block(parent: Node, big: Vector3, at: Vector3, mat: Material, layer := 1) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = big
	return _mesh(parent, b, at, mat, layer)

func _mesh(parent: Node, mesh: Mesh, at: Vector3, mat: Material, layer: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.material_override = mat
	m.layers = layer
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

const WOOD := ["6b3d55", "b98464", "e6b472", "fbe2a6"]
const TIP := ["4a1236", "8f2140", "d13d33", "f6804a"]

func _build() -> void:
	_box = Node3D.new()
	_back.add_child(_box)
	var line := _ink(0.045, true)
	var card := _paint(["2a1838", "4d2238", "8c3040", "c8503c"])
	card.next_pass = line
	var middle := FACE.get_center() / U * Vector2(1, -1)
	_block(_box, Vector3(FACE.size.x / U, FACE.size.y / U, DEEP), Vector3(middle.x, middle.y, -DEEP * 0.5), card)
	# The strip you strike on.
	var strip := _paint(["2b1630", "43202f", "6b3334", "a5533c"], 1)
	strip.next_pass = _ink(0.03, true)
	_block(_box, Vector3(FACE.size.x / U - 0.7, 0.05, DEEP - 0.75), Vector3(middle.x, middle.y + FACE.size.y / U * 0.5 + 0.02, -DEEP * 0.5), strip)

	_tray = Node3D.new()
	_box.add_child(_tray)
	var pulp := _paint(["2e1b3e", "57344f", "a06a5e", "dca574"])
	pulp.next_pass = line
	var floor_ := _paint(["1d1130", "3a2244", "6e4250", "a8705c"])
	floor_.next_pass = line
	var long := 9.0
	var x0 := FACE.position.x / U
	var tall := FACE.size.y / U - 0.28
	_block(_tray, Vector3(long, tall, 0.1), Vector3(x0 + long * 0.5, middle.y, -1.92), floor_)
	for s: float in [-1.0, 1.0]:
		_block(_tray, Vector3(long, 0.13, 1.8), Vector3(x0 + long * 0.5, middle.y + s * (tall * 0.5 - 0.065), -1.03), pulp)
	_block(_tray, Vector3(0.15, tall, 1.8), Vector3(x0 + 0.075, middle.y, -1.03), pulp)

	# The big ones, with the options on them.
	_pitch = minf(0.94, (tall - 0.42) / maxf(options, 1.0))
	for i in options:
		var s := Stick.new()
		s.y = middle.y + ((options - 1) * 0.5 - i) * _pitch
		s.node = _match(_tray, 8.0, _pitch * 0.62, _pitch * 0.43, 1)
		s.head = (s.node.get_child(1) as MeshInstance3D).material_override
		_sticks.append(s)

	_flame = Node3D.new()
	_front.add_child(_flame)
	var drop := _drop()
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/box_flame.gdshader")
		m.set_shader_parameter("color", [Color("d0402c"), Color("f5932a"), Color("ffe27a")][i])
		m.set_shader_parameter("layer", i * 0.35)
		_flame_mats.append(m)
		# Flat, one just in front of the other.
		var one := _mesh(_flame, drop, Vector3(0.0, [0.0, 0.03, 0.05][i], 0.05 * i), m, 2)
		one.scale = Vector3(1.0, 1.0, 0.05) * [1.0, 0.72, 0.43][i]
	_swinger = _match(_front, 6.5, 0.5, 0.38, 2)
	for i in 8:
		_loose_nodes.append(_match(_front, LooseMatches.LONG, LooseMatches.THICK * 1.8, LooseMatches.HEAD, 2))

## Its head is at the middle, the wood goes off to the right.
func _match(parent: Node, long: float, thick: float, head: float, layer: int) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var big := thick > 0.3
	var wood := _paint(WOOD)
	wood.next_pass = _ink(0.04 if big else 0.028, true)
	_block(n, Vector3(long, thick, thick), Vector3(long * 0.5 + head * 0.55, 0, 0), wood, layer)
	var tip := _paint(TIP)
	tip.next_pass = _ink(0.045 if big else 0.032, false)
	var ball := SphereMesh.new()
	ball.radius = head
	ball.height = head * 2.0
	ball.radial_segments = 20
	ball.rings = 12
	var m := _mesh(n, ball, Vector3.ZERO, tip, layer)
	m.scale = Vector3(1.35, 1.0, 1.05)
	return n

## A flame, the way box_flame.gdshader wants one: 0 to 1.2 high.
func _drop() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 14
	var around := 16
	for r in rings + 1:
		var k := float(r) / rings
		var wide := 0.40 * pow(sin(PI * pow(k, 0.50)), 0.8) * (1.0 - 0.35 * k) if r > 0 and r < rings else 0.0
		for a in around:
			var w := TAU * a / around
			st.set_normal(Vector3(cos(w), 0.35, sin(w)).normalized())
			st.add_vertex(Vector3(cos(w) * wide, k * 1.2, sin(w) * wide))
	for r in rings:
		for a in around:
			var b := (a + 1) % around
			for i in [r * around + a, (r + 1) * around + a, r * around + b, r * around + b, (r + 1) * around + a, (r + 1) * around + b]:
				st.add_index(i)
	return st.commit()

# --- What the menu calls -----------------------------------------------------

func enter() -> void:
	visible = true
	_open = true
	_leaving = false
	if _box == null:
		return
	_t = 0.0
	_out = 0.0
	_spilled = false
	_near = false
	_picked = 0
	_pos = Vector2(1900, -60)
	_v = Vector2.ZERO
	_roll = 0.30
	_v_roll = 0.0
	_size = AWAY.scale
	_v_size = 0.0
	_drawer = 0.0
	_v_drawer = 0.0
	_power = 1.0
	_burst = 0.0
	_eye = EYE
	_mouse = get_local_mouse_position()
	_streak.clear()
	_sparks.clear()
	_smoke.clear()
	_loose.clear()
	for n in _loose_nodes:
		n.visible = false
	for s in _sticks:
		s.slide = 0.0
		s.v_slide = 0.0
		s.lift = 0.0
		s.v_lift = 0.0
		s.ember = 0.0
	_fire = _head_of_swing(0.0)
	_v_fire = Vector3.ZERO
	_swinger.visible = true
	_fit()
	for v in [_back, _front]:
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Sfx.play("match_strike", -3.0, 1.0, 0.04)
	_crackle.play()
	_place(0.0)

## Shuts the box and gets it off the screen. `gone` when that's done.
func leave() -> void:
	if _leaving:
		return
	_leaving = true
	if _box == null:
		_done.call_deferred()
		return
	_out = 0.0
	_loose.drop()
	Sfx.play("box_shut", -4.0, 1.0, 0.03)
	_puff(_on_screen(_fire), 5)

func _done() -> void:
	_open = false
	_leaving = false
	visible = false
	if _box:
		for v in [_back, _front]:
			v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_crackle.stop()
	gone.emit()

## The match he's on.
func pick(i: int) -> void:
	if i == _picked:
		return
	if _box and _picked < _sticks.size():
		_sticks[_picked].ember = 1.0
		_puff(_on_screen(_sticks[_picked].node.global_position), 2)
		for s in _sticks:
			s.v_turn += randf_range(-0.25, 0.25)
	_picked = i

## Close up for reading, or a step back.
func come_near(on: bool) -> void:
	if on != _near and _box and _open:
		_v_roll += 0.25 if on else -0.25
	_near = on

## Something was chosen.
func flare() -> void:
	_burst = 1.0
	if _box:
		_spark(_on_screen(_fire), 9, 420.0)
		bump(3.0)

## Knocks the box. Everything loose in it rattles.
func bump(power: float) -> void:
	_v += Vector2(randf_range(-0.4, 0.4), 1.0) * power * 34.0
	_v_roll += randf_range(-0.05, 0.05) * power
	for s in _sticks:
		s.v_up += randf_range(-0.4, 0.4) * power
		s.v_turn += randf_range(-0.12, 0.12) * power
	if _spilled:
		_loose.jolt(power)

## Where the words on match `i` start, how they lie and how big they are, for
## whoever draws inside `inside`.
func words_at(i: int) -> Transform2D:
	if _box == null or i >= _sticks.size():
		return Transform2D(0.0, Vector2(-620, 60 * i))
	var s := _sticks[i]
	var t := s.node.global_transform
	var z := _pitch * 0.31
	var x := _pitch * 0.62 + 0.10
	var back := Transform2D(_roll, Vector2(_size, _size), 0.0, _pos + _sway()).affine_inverse()
	var a := back * _on_screen(t * Vector3(x, 0, z))
	var along := back * _on_screen(t * Vector3(x + 1.0, 0, z))
	var down := back * _on_screen(t * Vector3(x, -1.0, z))
	return Transform2D((along - a) / U, (down - a) / U, a)

## How far apart the options are, and where the first one is, in pixels.
func rows_at() -> Rect2:
	var tall := FACE.size.y / U - 0.28
	var p := minf(0.94, (tall - 0.42) / maxf(options, 1.0)) * U
	return Rect2(FACE.position.x - OPEN * U + 12.0, FACE.get_center().y - p * options * 0.5, OPEN * U - 16.0, p)

# --- Moving ------------------------------------------------------------------

## A point in the 3D scene, in pixels from the middle of the screen.
func _on_screen(p: Vector3) -> Vector2:
	var k := FAR / (FAR - p.z)
	var q := _eye + (Vector2(p.x, p.y) - _eye) * k
	return Vector2(q.x, -q.y) * U

func _angle(t: float) -> float:
	# Slow at the ends like anything that swings, but the ends are off the screen.
	return WIDE * cos(PI * clampf((t + 0.06) / (SWING + 0.06), 0.0, 1.0))

func _head_of_swing(t: float) -> Vector3:
	var a := _angle(t)
	return Vector3(PIVOT.x + sin(a) * RADIUS, PIVOT.y - cos(a) * RADIUS, 0.6)

func _sway() -> Vector2:
	var k := 0.35 if _near else 1.0
	return Vector2(sin(_t * 0.83) * 3.0, sin(_t * 1.27) * 4.0) * k

static func _pull(x: float, v: float, goal: float, speed: float, damp: float, h: float) -> float:
	return v + ((goal - x) * speed * speed - 2.0 * damp * speed * v) * h

func _process(delta: float) -> void:
	if _box == null or not _open:
		return
	# A slow frame while it's being set up mustn't eat the start.
	delta = minf(delta / maxf(Engine.time_scale, 0.01), 0.034)
	_t += delta
	if _leaving:
		_out += delta
		if _out > 0.24:
			_done()
			return
	var steps := maxi(1, roundi(delta * 240.0))
	var h := delta / steps
	for i in steps:
		_move(h)
	if _spilled:
		_loose.update(delta)
		if _loose.knock > 2.5:
			Sfx.play("match_tick", clampf(-24.0 + _loose.knock * 0.9, -24.0, -7.0), randf_range(1.15, 1.5))
		_loose.knock = 0.0
	_hand(delta)
	_fire_goes(delta)
	_place(delta)

func _move(h: float) -> void:
	var goal: Dictionary = NEAR if _near else AWAY
	var home: Vector2 = goal.pos
	if options == 0:
		home.x -= 215.0
	var was := _v
	if _leaving:
		if _out > 0.05:
			_v.x += 95000.0 * h
		_v_roll += 9.0 * h
	elif _t > 0.10:
		# Comes in fast, stops hard.
		var w := 19.0 if _t < 0.9 else 13.0
		_v.x = _pull(_pos.x, _v.x, home.x, w, 0.66, h)
		_v.y = _pull(_pos.y, _v.y, home.y, w, 0.5, h)
		_v_roll = _pull(_roll, _v_roll, goal.roll, 15.0, 0.42, h)
		_v_size = _pull(_size, _v_size, goal.scale, 15.0, 0.72, h)
	_pos += _v * h
	_roll += _v_roll * h
	_size += _v_size * h
	var jerk := (_v - was) / U

	# The drawer. Until the box brakes it stays put, then it keeps going by itself.
	var old := _v_drawer
	if options > 0:
		if _leaving:
			_v_drawer = _pull(_drawer, _v_drawer, 0.0, 46.0, 0.9, h)
		elif _pos.x < home.x + 330.0 or _spilled:
			_v_drawer = _pull(_drawer, _v_drawer, OPEN, 21.0, 0.40 if not _spilled else 0.7, h)
		_drawer += _v_drawer * h
		if _drawer > OPEN + 0.10 and _v_drawer > 0.0:
			_drawer = OPEN + 0.10
			if not _spilled:
				_spill(_v_drawer)
			# It drags the whole box along with it.
			_v.x -= _v_drawer * 26.0
			_v_roll -= _v_drawer * 0.012
			_v_drawer *= -0.22
		elif _drawer < 0.0:
			_drawer = 0.0
			_v_drawer = maxf(_v_drawer, 0.0)
	var pushed := _v_drawer - old
	for i in _sticks.size():
		var s := _sticks[i]
		s.v_slide += pushed
		var on := i == _picked and _spilled and not _leaving
		s.v_slide = _pull(s.slide, s.v_slide, -0.10 if on else 0.0, 13.0, 0.32, h)
		s.slide += s.v_slide * h
		if s.slide < -0.24:
			s.slide = -0.24
			if s.v_slide < -3.0:
				s.v_turn += randf_range(-0.10, 0.10) * absf(s.v_slide) * 0.4
				s.v_up += randf_range(-0.05, 0.12) * absf(s.v_slide)
			s.v_slide *= -0.34
		elif s.slide > 0.9:
			s.slide = 0.9
			s.v_slide *= -0.3
		s.v_up += jerk.y * 0.25
		s.v_up = _pull(s.up, s.v_up, 0.0, 24.0, 0.3, h)
		s.up = clampf(s.up + s.v_up * h, -0.16, 0.16)
		s.v_turn = _pull(s.turn, s.v_turn, 0.012 if on else 0.0, 20.0, 0.26, h)
		s.turn = clampf(s.turn + s.v_turn * h, -0.05, 0.05)
		s.v_lift = _pull(s.lift, s.v_lift, 1.0 if on else 0.0, 25.0, 0.42, h)
		s.lift += s.v_lift * h
		s.ember = maxf(s.ember - h * 1.6, 0.0)
	_burst = maxf(_burst - h * 3.4, 0.0)

## The drawer hits its end: what lay loose on top flies out.
func _spill(speed: float) -> void:
	_spilled = true
	Sfx.play("box_open", -2.0, 1.0, 0.03)
	if Settings.it and Settings.it.gamepad:
		var k := Settings.part("rumble")
		Input.start_joy_vibration(Settings.it.pad_id, 0.25 * k, 0.55 * k, 0.09)
	for i in _loose_nodes.size():
		var from := _box.global_transform * Vector3(FACE.position.x / U - randf_range(1.2, 3.4), randf_range(-2.4, 3.2), 0.35)
		var k := clampf(speed / 40.0, 0.5, 1.3)
		_loose.add(from, Vector3(1, randf_range(-0.7, 0.7), randf_range(-0.25, 0.25)),
			Vector3(randf_range(-11.0, 7.0) * k, randf_range(5.0, 17.0) * k, randf_range(-1.0, 1.0)),
			Vector3(randf_range(-6, 6), randf_range(-9, 9), randf_range(-16, 16)))
		_loose_nodes[i].visible = true
	_spark(_on_screen(_box.global_transform * Vector3(FACE.position.x / U - OPEN, 0.2, 0.0)), 10, 520.0)

## The mouse: turns the box a little, and pushes the loose matches about.
func _hand(delta: float) -> void:
	var now := get_local_mouse_position()
	var pad := Settings.it != null and Settings.it.gamepad
	var look := Vector2(sin(_t * 0.6), cos(_t * 0.47)) * 0.25
	if not pad:
		look = ((now / size - Vector2(0.5, 0.5)) * 2.0).clamp(-Vector2.ONE, Vector2.ONE)
		if _spilled and delta > 0.0:
			var mid := (now - size * 0.5) / U
			var way := (now - _mouse) / U / delta
			_loose.poke(Vector2(mid.x, -mid.y), Vector2(way.x, -way.y))
	_mouse = now
	_eye = _eye.lerp(EYE + look * Vector2(2.2, -1.5), 1.0 - exp(-7.0 * delta))

func _fire_goes(delta: float) -> void:
	if _leaving:
		# Out where it is.
		_fire.y += delta * 2.0
		_streak.clear()
	elif _t < SWING:
		var next := _head_of_swing(_t)
		_v_fire = (next - _fire) / maxf(delta, 0.001)
		_fire = next
	else:
		var to := Vector3(-6.9, 1.7, 0.6)
		if options > 0:
			var s := _sticks[_picked]
			to = s.node.global_transform * Vector3(-0.02, 0.0, 0.0) + Vector3(0, _pitch * 0.12, 0.25)
		var way := to - _fire
		# Off the end of the swing it flies, from match to match it hops.
		_v_fire += (way * 620.0 - _v_fire * 36.0) * minf(delta, 0.02)
		_v_fire.y += absf(way.y) * 60.0 * delta
		_fire += _v_fire * delta
	_power = move_toward(_power, 0.0 if _leaving else 1.0, delta * (9.0 if _leaving else 5.0))
	_streak.push_front(_on_screen(_fire))
	if _streak.size() > 9:
		_streak.pop_back()

## Puts everything where it belongs.
func _place(_delta: float) -> void:
	var sway := _sway()
	var at := (_pos + sway) / U
	_box.transform = Transform3D(Basis(Vector3.BACK, -_roll).scaled(Vector3.ONE * _size), Vector3(at.x, -at.y, 0.0))
	inside.position = size * 0.5 + _pos + sway
	inside.rotation = _roll
	inside.scale = Vector2.ONE * _size
	# Never quite flush: two faces in one place flicker.
	_tray.position.x = -_drawer - 0.06
	_tray.visible = options > 0
	var x0 := FACE.position.x / U + 0.15 + _pitch * 0.54 + 0.24
	for i in _sticks.size():
		var s := _sticks[i]
		# Picked, it tips up out of the drawer, the other end stays in.
		s.node.position = Vector3(x0 + s.slide, s.y + s.up, -0.36 - _pitch * 0.3 + 0.62 * s.lift)
		s.node.rotation = Vector3(0, 0.155 * s.lift, s.turn)
		s.head.set_shader_parameter("ember", s.ember if i != _picked else 0.35)
	for i in _loose.heads.size():
		var a := _loose.heads[i]
		var along := (_loose.tails[i] - a).normalized()
		var up := Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT
		var side := along.cross(up).normalized()
		_loose_nodes[i].transform = Transform3D(Basis(along, side.cross(along), side), a)

	if _t < SWING + 0.12:
		var turn := _angle(_t)
		_swinger.transform = Transform3D(Basis(Vector3.BACK, turn + PI * 0.5), _head_of_swing(_t))
		if _t >= SWING:
			_swinger.visible = options == 0
	if options == 0 and _t >= SWING:
		# No drawer: it holds the light from the side.
		_swinger.transform = Transform3D(Basis(Vector3.BACK, -PI * 0.5 + 0.16 + sin(_t * 1.1) * 0.02), _fire + Vector3(0, -0.1, -0.2))
	var hot := 1.0 + _burst * 0.7
	_flame.position = _fire
	_flame.scale = Vector3(1.0, 1.05, 1.0) * _power * hot * (1.05 if options > 0 else 1.25) * (1.5 if _t < SWING else 1.0)
	_flame.visible = _power > 0.02
	for m in _flame_mats:
		m.set_shader_parameter("wind", (-_v_fire * 0.030).limit_length(1.5) + Vector3(sin(_t * 2.0) * 0.05, 0, 0))

	var tall := maxf(size.y, 1.0) / U / FAR
	for c in _cams:
		c.position = Vector3(_eye.x, _eye.y, FAR)
		c.set_frustum(tall, -_eye / FAR, 1.0, 60.0)
	var glow := _power * (1.0 + _burst * 0.3)
	for m in _mats:
		m.set_shader_parameter("flame_at", _fire + Vector3(0, 0.45, 0.35))
		m.set_shader_parameter("flame", glow)
		m.set_shader_parameter("reach", 5.6 + _burst * 2.0)
	var px := _on_screen(_fire + Vector3(0, 0.4, 0))
	_dark.set_shader_parameter("area", size)
	_dark.set_shader_parameter("pivot", Vector2(PIVOT.x, -PIVOT.y) * U)
	var wipe := _angle(_t) if _t < SWING else -PI
	if _leaving:
		wipe = lerpf(-1.25, 1.25, clampf((_out - 0.02) / 0.20, 0.0, 1.0))
	_dark.set_shader_parameter("angle", wipe)
	_dark.set_shader_parameter("flame_at", px)
	_dark.set_shader_parameter("flame", glow)
	if _light:
		var local := Transform2D(_roll, Vector2(_size, _size), 0.0, _pos + sway).affine_inverse() * px - FACE.position
		_light.set_shader_parameter("flame_at", local)
		_light.set_shader_parameter("flame", glow)
	_fly(_delta)
	_fx.queue_redraw()

## The light on the front of the box. Goes over the print, under the words.
func light_sheet() -> ColorRect:
	var c := ColorRect.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() != "headless":
		_light = ShaderMaterial.new()
		_light.shader = load("res://shaders/box_light.gdshader")
		_light.set_shader_parameter("area", FACE.size)
		c.material = _light
	else:
		c.color = Color.TRANSPARENT
	return c

# --- Sparks, smoke and the streak --------------------------------------------

func _spark(at: Vector2, many: int, speed: float) -> void:
	for i in many:
		_sparks.append({"at": at, "v": Vector2.from_angle(randf_range(-PI, 0.4)) * randf_range(0.4, 1.0) * speed, "left": randf_range(0.25, 0.55)})

func _puff(at: Vector2, many: int) -> void:
	for i in many:
		_smoke.append({"at": at + Vector2(randf_range(-8, 8), randf_range(-14, 0)), "v": Vector2(randf_range(-16, 16), randf_range(-120, -60)), "big": randf_range(5.0, 10.0), "t": -0.05 * i})

func _fly(delta: float) -> void:
	if _t < SWING and randf() < delta * 90.0:
		_spark(_on_screen(_fire), 1, 380.0)
	elif not _leaving and randf() < delta * 3.0:
		# Now and then one floats up.
		_sparks.append({"at": _on_screen(_fire) + Vector2(randf_range(-12, 12), -50), "v": Vector2(randf_range(-40, 40), randf_range(-190, -110)), "left": randf_range(0.5, 1.1), "rise": true})
	for s in _sparks:
		if s.has("rise"):
			s.v.x += sin(_t * 9.0 + s.at.y * 0.05) * 500.0 * delta
		else:
			s.v += Vector2(0, 1500.0 * delta)
		s.at += s.v * delta
		s.left -= delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return s.left > 0.0)
	for s in _smoke:
		s.t += delta
		s.v *= 1.0 - 1.4 * delta
		s.at += s.v * delta + Vector2(sin(s.t * 7.0) * 18.0 * delta, 0)
	_smoke = _smoke.filter(func(s: Dictionary) -> bool: return s.t < 0.7)

func _draw_fire() -> void:
	var mid := size * 0.5
	for s in _smoke:
		if s.t > 0.0:
			var k: float = s.t / 0.7
			_fx.draw_circle(mid + s.at, s.big * (0.6 + 1.5 * k), Color(0.60, 0.48, 0.75, 0.42 * (1.0 - k) * (1.0 - k)))
	for s in _sparks:
		if s.has("rise"):
			var big := 5.0 * minf(s.left * 3.0, 1.0)
			_fx.draw_circle(mid + s.at, big, Color("f5932a"))
			_fx.draw_circle(mid + s.at, big * 0.5, UIStyle.GOLD)
			continue
		var tail: Vector2 = s.v * 0.022
		_fx.draw_line(mid + s.at, mid + s.at - tail, UIStyle.INK, 8.0, true)
		_fx.draw_line(mid + s.at, mid + s.at - tail, UIStyle.GOLD if s.left > 0.18 else Color("f5932a"), 4.0, true)
	# Behind the swinging match, a sheet of fire.
	if _t < SWING + 0.16 and not _leaving:
		var way := PackedVector2Array()
		for i in 26:
			var t := _t - i * 0.0062
			if t > SWING:
				continue
			if t < 0.0:
				break
			way.append(mid + _on_screen(_head_of_swing(t)))
		_ribbon(way, 74.0)
	elif _streak.size() > 2 and _streak[0].distance_to(_streak[-1]) > 26.0:
		var way := PackedVector2Array()
		for p in _streak:
			way.append(mid + p - Vector2(0, 22))
		_ribbon(way, 20.0)

## A tail of fire in three flat colors, licking at the edges.
func _ribbon(way: PackedVector2Array, wide: float) -> void:
	if way.size() < 3:
		return
	var jump := floorf(_t * 24.0)
	for q in [[1.0, Color("c8362f")], [0.68, Color("f5932a")], [0.34, UIStyle.GOLD]]:
		var one := PackedVector2Array()
		var other := PackedVector2Array()
		var n := way.size()
		for i in n:
			var k := float(i) / (n - 1)
			if k > 0.35 + 0.65 * q[0]:
				break
			var dir := (way[mini(i + 1, n - 1)] - way[maxi(i - 1, 0)]).normalized().orthogonal()
			var fat: float = wide * q[0] * sqrt(minf(k * 7.0, 1.0)) * (1.0 - k / (0.35 + 0.65 * q[0]))
			var lick := 1.0 + 0.35 * sin(i * 1.9 + jump * 2.3) * minf(k * 4.0, 1.0)
			one.append(way[i] + dir * fat * lick)
			other.append(way[i] - dir * fat * (2.0 - lick) * 0.8)
		# In strips, so a sharp turn can't fold it over itself.
		for i in one.size() - 1:
			_fx.draw_primitive(PackedVector2Array([one[i], one[i + 1], other[i + 1], other[i]]), PackedColorArray([q[1], q[1], q[1], q[1]]), PackedVector2Array())
