@tool
class_name CoalHeap
extends StaticBody3D
## The solid part of a heap of coal: a mound, not a box. The coal you see is in
## the wagon's model.

## Width, height, length.
@export var size := Vector3(3, 2, 6)

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("no_climb")
	var points := PackedVector3Array()
	for ring: Array in [[0.94, 0.0], [0.94, 0.10], [0.72, 0.48], [0.40, 0.84], [0.12, 0.98]]:
		for i in 10:
			var a := TAU * i / 10.0
			points.append(Vector3(cos(a) * size.x * 0.5 * ring[0], size.y * ring[1], sin(a) * size.z * 0.5 * ring[0]))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var c := CollisionShape3D.new()
	c.shape = shape
	add_child(c)
