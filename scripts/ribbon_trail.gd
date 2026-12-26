class_name RibbonTrail
extends MeshInstance3D
## Flat brush ribbon that follows a node. Set `strength` 0..1 each frame.

var target: Node3D
var width := 0.35
var life := 0.32
var strength := 0.0

var _pts: Array[Dictionary] = []
var _mesh := ImmediateMesh.new()

static func attach(parent: Node, to: Node3D, w: float, life_s: float, hot: Color, mid: Color, edge: Color) -> RibbonTrail:
	var t := RibbonTrail.new()
	t.target = to
	t.width = w
	t.life = life_s
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/slash.gdshader")
	m.set_shader_parameter("progress", 0.38)
	m.set_shader_parameter("c_hot", hot)
	m.set_shader_parameter("c_mid", mid)
	m.set_shader_parameter("c_edge", edge)
	m.set_shader_parameter("ragged", 0.45)
	t.material_override = m
	parent.add_child(t)
	return t

func _ready() -> void:
	top_level = true
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	global_transform = Transform3D.IDENTITY
	extra_cull_margin = 200.0

func _process(delta: float) -> void:
	for p in _pts:
		p.age += delta
	while not _pts.is_empty() and _pts[0].age > life:
		_pts.pop_front()
	var pos := target.global_position
	# A teleport (reset key) should not draw a line across the arena.
	if not _pts.is_empty() and pos.distance_to(_pts[-1].pos) > 6.0:
		_pts.clear()
	if _pts.is_empty() or pos.distance_to(_pts[-1].pos) > 0.12:
		_pts.append({"pos": pos, "age": 0.0, "w": strength})
	_mesh.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if _pts.size() < 3 or cam == null:
		return
	var strongest := 0.0
	for p in _pts:
		strongest = maxf(strongest, p.w)
	# Too short to be a streak: shrink it away instead of leaving a flat shard.
	var length: float = _pts[0].pos.distance_to(_pts[-1].pos)
	strongest *= clampf(length - 0.6, 0.0, 1.0)
	if strongest < 0.05:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _pts.size()
	for i in n:
		var here: Vector3 = _pts[i].pos
		var dir: Vector3 = _pts[mini(i + 1, n - 1)].pos - _pts[maxi(i - 1, 0)].pos
		var side := dir.cross(cam.global_position - here).normalized()
		var fresh: float = 1.0 - _pts[i].age / life
		var w: float = width * fresh * _pts[i].w * clampf(length - 0.6, 0.0, 1.0)
		# Right past the camera it would fill half the screen.
		w = minf(w, cam.global_position.distance_to(here) * 0.021)
		# UV.x under the slash shader's tail value is torn away, above it is solid.
		var u := lerpf(0.10, 1.0, fresh)
		_mesh.surface_set_uv(Vector2(u, 0.0))
		_mesh.surface_add_vertex(here + side * w)
		_mesh.surface_set_uv(Vector2(u, 0.7))
		_mesh.surface_add_vertex(here - side * w)
	_mesh.surface_end()
