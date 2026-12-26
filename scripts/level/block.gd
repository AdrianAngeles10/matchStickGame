@tool
class_name Block
extends StaticBody3D
## A box to build levels from. Set `size` and `color` in the Inspector.

const GRID := preload("res://scripts/grid.gdshader")
static var _materials := {}

@export var size := Vector3(4, 1, 4): set = _set_size
@export var color := Color("2b2a55"): set = _set_color
@export var round_shape := false: set = _set_round
## Adds an invisible wall this tall on top, so nobody climbs or looks over.
@export var blocked_above := 0.0
## On: too slick to slide down or wall jump off.
@export var slippery := false
## Steel: the grapple doesn't bite in it.
@export var steel := false
## Off: only the collision is left, for places where a model does the looking good.
@export var show_block := true: set = _set_show

func _rebuild() -> void:
	build(self, size, color, round_shape)
	$_Mesh.visible = show_block
func _set_show(v: bool) -> void:
	show_block = v
	if is_node_ready(): $_Mesh.visible = v
func _set_size(v: Vector3) -> void:
	size = v
	if is_node_ready(): _rebuild()
func _set_color(v: Color) -> void:
	color = v
	if is_node_ready(): _rebuild()
func _set_round(v: bool) -> void:
	round_shape = v
	if is_node_ready(): _rebuild()

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	build(self, size, color, round_shape)
	$_Mesh.visible = show_block
	if slippery or steel:
		add_to_group("no_climb")
	if steel:
		add_to_group("no_hook")
	if blocked_above > 0.0 and not Engine.is_editor_hint():
		var top := StaticBody3D.new()
		top.collision_layer = 8 | 1  # 1 also keeps the camera in
		top.collision_mask = 0
		top.add_to_group("no_climb")
		var s := BoxShape3D.new()
		s.size = Vector3(size.x, blocked_above, size.z)
		var c := CollisionShape3D.new()
		c.shape = s
		top.add_child(c)
		add_child(top)
		top.position.y = (size.y + blocked_above) * 0.5

## Puts a model on a body in place of its plain box.
static func dress(body: Node3D, model: PackedScene, at := Vector3.ZERO, turn := 0.0, stretch := Vector3.ONE) -> Node3D:
	if body.has_node("_Mesh"):
		body.get_node("_Mesh").visible = false
	var m := model.instantiate() as Node3D
	m.name = "_Model"
	for c in m.find_children("*", "StaticBody3D", true, false):
		c.free()
	body.add_child(m)
	m.position = at
	m.rotation.y = turn
	m.scale = stretch
	return m

## Same, for parts that aren't a body with a plain box (blades, wheels, tiles).
static func fit(parent: Node3D, model: PackedScene, stretch := Vector3.ONE, at := Vector3.ZERO) -> Node3D:
	var m := model.instantiate() as Node3D
	parent.add_child(m)
	m.position = at
	m.scale = stretch
	return m

static func material(c: Color) -> ShaderMaterial:
	if not _materials.has(c):
		var m := ShaderMaterial.new()
		m.shader = GRID
		m.set_shader_parameter("base_color", c)
		_materials[c] = m
	return _materials[c]

## Gives any physics body a box (or cylinder) mesh and collision.
static func build(body: Node3D, box: Vector3, c: Color, is_round := false, offset := Vector3.ZERO) -> MeshInstance3D:
	for old in ["_Mesh", "_Shape"]:
		if body.has_node(old):
			body.get_node(old).free()
	var mi := MeshInstance3D.new()
	mi.name = "_Mesh"
	var cs := CollisionShape3D.new()
	cs.name = "_Shape"
	if is_round:
		var cyl := CylinderMesh.new()
		cyl.top_radius = box.x * 0.5
		cyl.bottom_radius = box.x * 0.5
		cyl.height = box.y
		cyl.radial_segments = 24
		mi.mesh = cyl
		var s := CylinderShape3D.new()
		s.radius = box.x * 0.5
		s.height = box.y
		cs.shape = s
	else:
		var b := BoxMesh.new()
		b.size = box
		mi.mesh = b
		var s := BoxShape3D.new()
		s.size = box
		cs.shape = s
	mi.material_override = material(c)
	mi.position = offset
	cs.position = offset
	body.add_child(mi)
	body.add_child(cs)
	return mi
