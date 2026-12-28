class_name Landlines
extends MeshInstance3D

## Loose wires between two moving things. They sag, swing, whip and can snap.
## All of them are one mesh: the shader reads their points from a small texture.

const COUNT := 12
const MAX := 64
const WIRE := preload("res://shaders/landline.gdshader")

class Wire:
	var a: Node3D
	var b: Node3D
	var long := 1.0
	var thick := 0.05
	var fixed := false              ## Its length never stretches with the pose.
	var p := PackedVector3Array()
	var q := PackedVector3Array()
	var color: Color
	var turns := 0.0
	var gone := false

var wires: Array[Wire] = []
## How far down they may hang.
var floor_y := 0.0
## A push on every wire, metres per second squared.
var wind := Vector3.ZERO
## 0 to 1: they jump about like something is on them.
var shaking := 0.0

var _data := PackedFloat32Array()
var _image: Image
var _tex: ImageTexture
var _skin: ShaderMaterial
var _left := 0.0
var _t := 0.0

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 40.0

## Hangs a wire from `a` to `b`. `slack` is how much longer it is than the way between
## them. `turns` winds it up like a telephone cord. `current`: sparks can run on it.
func hang(a: Node3D, b: Node3D, slack: float, color: Color, thick := 0.05, turns := 0.0, current := true) -> Wire:
	var w := Wire.new()
	w.a = a
	w.b = b
	w.thick = thick
	w.turns = turns
	w.color = Color(color, 1.0 if current else 0.0)
	var from := a.global_position
	var to := b.global_position
	w.long = maxf(from.distance_to(to), 0.05) * (1.0 + slack)
	for i in COUNT:
		var k := i / float(COUNT - 1)
		w.p.append(from.lerp(to, k) - Vector3.UP * 4.0 * k * (1.0 - k) * w.long * sqrt(maxf(slack, 0.0)) * 0.5)
	w.q = w.p.duplicate()
	wires.append(w)
	return w

## Call once after the last hang().
func weave() -> void:
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for r in wires.size():
		var w := wires[r]
		var n := 26 if w.turns < 0.5 else int(w.turns * 9.0)
		var start := verts.size()
		for i in n + 1:
			for s: float in [-1.0, 1.0]:
				verts.append(Vector3.ZERO)
				uv.append(Vector2(i / float(n), s))
				uv2.append(Vector2(r, w.turns))
				colors.append(w.color)
			if i < n:
				var o := start + i * 2
				index.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = verts
	parts[Mesh.ARRAY_TEX_UV] = uv
	parts[Mesh.ARRAY_TEX_UV2] = uv2
	parts[Mesh.ARRAY_COLOR] = colors
	parts[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	m.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1500, 8000))
	mesh = m
	_data.resize(COUNT * MAX * 4)
	_image = Image.create_empty(COUNT, MAX, false, Image.FORMAT_RGBAF)
	_tex = ImageTexture.create_from_image(_image)
	_skin = ShaderMaterial.new()
	_skin.shader = WIRE
	_skin.set_shader_parameter("points", _tex)
	_skin.set_shader_parameter("count", COUNT)
	material_override = _skin

func set_live(k: float) -> void:
	_skin.set_shader_parameter("live", k)

## Cuts a wire loose at one end. It whips back.
func snap(w: Wire, at_b := true, kick := Vector3.ZERO) -> void:
	if at_b:
		w.b = null
	else:
		w.a = null
	w.fixed = true
	for i in COUNT:
		w.q[i] -= kick * (i / float(COUNT - 1) if at_b else 1.0 - i / float(COUNT - 1)) / 60.0

## Where a wire is, 0 is its start and 1 its end.
func along(w: Wire, k: float) -> Vector3:
	var f := clampf(k, 0.0, 1.0) * (COUNT - 1)
	var i := mini(int(f), COUNT - 2)
	return w.p[i].lerp(w.p[i + 1], f - i)

func _process(delta: float) -> void:
	if mesh == null:
		return
	_t += delta
	_left = minf(_left + delta, 0.05)
	while _left >= 1.0 / 60.0:
		_left -= 1.0 / 60.0
		for w in wires:
			if not w.gone:
				_step(w)
	for r in wires.size():
		_write(r, wires[r])
	_image.set_data(COUNT, MAX, false, Image.FORMAT_RGBAF, _data.to_byte_array())
	_tex.update(_image)

func _step(w: Wire) -> void:
	var last := COUNT - 1
	var from := w.a.global_position if w.a else w.p[0]
	var to := w.b.global_position if w.b else w.p[last]
	# Far away in one frame: he was put somewhere else, so they come along.
	if w.a and from.distance_squared_to(w.p[0]) > 36.0:
		var jump := from - w.p[0]
		for i in COUNT:
			w.p[i] += jump
			w.q[i] += jump
	var fall := (Vector3(0, -20.0, 0) + wind * (0.6 + 0.4 * sin(_t * 1.7 + from.x))) / 3600.0
	for i in COUNT:
		var now := w.p[i]
		var v := (now - w.q[i]) * 0.975
		if shaking > 0.0:
			v += Vector3(sin(_t * 71.0 + i * 1.9), cos(_t * 63.0 + i * 2.3), sin(_t * 57.0 + i)) * 0.012 * shaking
		w.q[i] = now
		w.p[i] = now + v.limit_length(1.2) + fall
	var part := w.long / last
	if not w.fixed and w.a and w.b:
		part = maxf(w.long, from.distance_to(to) * 1.015) / last
	for n in 7:
		if w.a: w.p[0] = from
		if w.b: w.p[last] = to
		for i in last:
			var d := w.p[i + 1] - w.p[i]
			var l := d.length()
			if l > part and l > 0.0001:
				var move := d * ((l - part) / l)
				var half := 0.5
				if i == 0 and w.a: half = 0.0
				elif i == last - 1 and w.b: half = 1.0
				w.p[i] += move * half
				w.p[i + 1] -= move * (1.0 - half)
	if w.a: w.p[0] = from
	if w.b: w.p[last] = to
	for i in COUNT:
		if w.p[i].y < floor_y + 0.07:
			w.p[i].y = floor_y + 0.07
			w.q[i] = w.q[i].lerp(w.p[i], 0.3)

func _write(r: int, w: Wire) -> void:
	var o := r * COUNT * 4
	var last := COUNT - 1
	# The ends sit right on what they're tied to, also between two steps.
	if w.a: w.p[0] = w.a.global_position
	if w.b: w.p[last] = w.b.global_position
	for i in COUNT:
		var p := w.p[i]
		_data[o] = p.x
		_data[o + 1] = p.y
		_data[o + 2] = p.z
		_data[o + 3] = 0.0 if w.gone else w.thick
		o += 4
