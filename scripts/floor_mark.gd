class_name FloorMark
extends Node3D
## A red ring on the floor where something is about to come down. The middle fills
## up: when it's full, it lands.
##     FloorMark.put(parent, where, radius, seconds)

static var _ring: ArrayMesh
static var _disc: ArrayMesh

var _t := 0.0
var _seconds := 1.0
var _size := 2.0
var _fill: MeshInstance3D
var _edge: MeshInstance3D

static func put(parent: Node, at: Vector3, radius: float, seconds: float) -> void:
	var m := FloorMark.new()
	m._size = radius
	m._seconds = seconds
	parent.add_child(m)
	m.global_position = at + Vector3.UP * 0.05

static func _flat(inner: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		# A little uneven, like it's drawn by hand.
		var ra := 1.0 + sin(a * 5.0) * 0.025 + sin(a * 3.0 + 1.0) * 0.02
		var rb := 1.0 + sin(b * 5.0) * 0.025 + sin(b * 3.0 + 1.0) * 0.02
		var va := Vector3(cos(a), 0, sin(a))
		var vb := Vector3(cos(b), 0, sin(b))
		for v: Vector3 in [va * inner, va * ra, vb * rb, va * inner, vb * rb, vb * inner]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()

func _part(mesh: ArrayMesh, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _ready() -> void:
	add_to_group("boss_mess")
	if _ring == null:
		_ring = _flat(0.84)
		_disc = _flat(0.0)
	_fill = _part(_disc, FX.WINE)
	_edge = _part(_ring, FX.RED)
	_edge.position.y = 0.02
	_fill.scale = Vector3.ONE * 0.01
	_edge.scale = Vector3.ONE * _size * 1.35

func _physics_process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / _seconds, 0.0, 1.0)
	_edge.scale = Vector3.ONE * _size * lerpf(1.35, 1.0, minf(k * 6.0, 1.0))
	_fill.scale = Vector3.ONE * _size * 0.86 * maxf(k, 0.01)
	# Blinks gold right before.
	(_edge.material_override as StandardMaterial3D).albedo_color = FX.GOLD if k > 0.7 and fmod(_t, 0.10) < 0.05 else FX.RED
	if _t >= _seconds:
		queue_free()
