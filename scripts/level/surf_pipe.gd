@tool
class_name SurfPipe
extends StaticBody3D
## Half-pipe to surf. The node sits at the middle of the bottom and the ride
## runs along its Z axis. Tilt it a few degrees and it becomes a slide.

@export var length := 40.0: set = _set_length
@export var radius := 8.5: set = _set_radius
## How far up the sides curve, in degrees. 90 is a full half circle.
@export_range(20.0, 90.0) var side_angle := 70.0: set = _set_angle
@export var color := Color("6a3260"): set = _set_color

## Model shown instead of the plain pieces.
@export var skin: PackedScene

const PIECES := 14
const THICK := 0.8

func _set_length(v: float) -> void:
	length = v
	if is_node_ready(): _build()
func _set_radius(v: float) -> void:
	radius = v
	if is_node_ready(): _build()
func _set_angle(v: float) -> void:
	side_angle = v
	if is_node_ready(): _build()
func _set_color(v: Color) -> void:
	color = v
	if is_node_ready(): _build()

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_build()
	if skin:
		add_child(skin.instantiate())

func _build() -> void:
	for c in get_children():
		if c.name.begins_with("_Piece"):
			c.free()
	var step := deg_to_rad(side_angle) * 2.0 / PIECES
	for i in PIECES:
		var a := (i + 0.5) * step - deg_to_rad(side_angle)
		var box := Vector3((radius + THICK) * tan(step * 0.5) * 2.0, THICK, length)
		var at := Transform3D(Basis(Vector3.BACK, a), Vector3(sin(a), -cos(a), 0) * (radius + THICK * 0.5) + Vector3.UP * radius)
		var mi := MeshInstance3D.new()
		mi.name = "_Piece%dMesh" % i
		mi.visible = skin == null
		var m := BoxMesh.new()
		m.size = box
		mi.mesh = m
		mi.material_override = Block.material(color)
		mi.transform = at
		add_child(mi)
		var cs := CollisionShape3D.new()
		cs.name = "_Piece%dShape" % i
		var s := BoxShape3D.new()
		s.size = box
		cs.shape = s
		cs.transform = at
		add_child(cs)

## Smooth surface direction under a point, or ZERO once it's past the edge.
func surface_normal(at: Vector3) -> Vector3:
	var l := to_local(at)
	if absf(l.z) > length * 0.5:
		return Vector3.ZERO
	var n := Vector3(-l.x, radius - l.y, 0)
	if absf(rad_to_deg(atan2(l.x, radius - l.y))) > side_angle:
		return Vector3.ZERO
	return (global_basis * n).normalized()

## World position on the surface: `along` is -0.5 to 0.5, `angle` in degrees.
func spot(along: float, angle: float) -> Transform3D:
	var a := deg_to_rad(angle)
	return transform * Transform3D(Basis(Vector3.BACK, a), Vector3(sin(a) * radius, radius - cos(a) * radius, along * length))
