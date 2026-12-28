class_name Bolt
extends MeshInstance3D

## A bolt of lightning, drawn: a bright zigzag with an ink edge that jumps to a new
## shape a few times and is gone.

const LOOK := preload("res://shaders/bolt.gdshader")

var from := Vector3.ZERO
var to := Vector3.ZERO
var wide := 0.28
var life := 0.22

var _t := 0.0
var _drawn := -1

static func strike(parent: Node, a: Vector3, b: Vector3, width := 0.28, seconds := 0.22) -> Bolt:
	var z := Bolt.new()
	z.from = a
	z.to = b
	z.wide = width
	z.life = seconds
	parent.add_child(z)
	return z

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = ImmediateMesh.new()
	var m := ShaderMaterial.new()
	m.shader = LOOK
	material_override = m
	_draw_it()

func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
	elif int(_t / 0.05) != _drawn:
		_draw_it()

func _draw_it() -> void:
	_drawn = int(_t / 0.05)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var im := mesh as ImmediateMesh
	im.clear_surfaces()
	var way := to - from
	var long := way.length()
	var n := clampi(int(long / 1.1), 4, 16)
	var side := way.cross(cam.global_position - (from + to) * 0.5).normalized()
	var p := PackedVector3Array()
	for i in n + 1:
		var k := i / float(n)
		var off := 0.0 if i == 0 or i == n else (1.0 if i % 2 == 0 else -1.0) * randf_range(0.25, 1.0) * minf(long * 0.07, 0.9)
		p.append(from + way * k + side * off)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in p.size():
		var d := (p[mini(i + 1, n)] - p[maxi(i - 1, 0)]).normalized()
		var s := d.cross(cam.global_position - p[i]).normalized()
		var w := wide * (1.0 - 0.75 * i / float(n)) * (1.0 - 0.5 * _t / life)
		for e: float in [-1.0, 1.0]:
			im.surface_set_uv(Vector2(i / float(n), e))
			im.surface_set_uv2(Vector2(w, w + 0.05))
			im.surface_add_vertex(p[i] + s * e * (w + 0.05))
	im.surface_end()
