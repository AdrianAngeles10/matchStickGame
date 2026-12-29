class_name CityWires
extends MeshInstance3D
## The telephone wires over the square. Every lamp in `lamps` feeds one of the lines:
## once it burns, its light runs up the wire to the clock tower.
## The mesh is made by a script, together with the poles.

@export var lamps: Array[NodePath] = []

var _fed := Vector4.ZERO

func _ready() -> void:
	# The paint is shared with the level he just restarted.
	_reach(0.0, 0)
	for i in lamps.size():
		var s := get_node_or_null(lamps[i]) as PuzzleSwitch
		if s == null:
			push_warning("%s: %s is not a lamp" % [name, lamps[i]])
			continue
		s.changed.connect(_feed.bind(i))
		if s.active:
			_feed(true, i)

func _feed(on: bool, i: int) -> void:
	var tw := create_tween()
	tw.tween_method(_reach.bind(i), _fed[i], 1.0 if on else 0.0, 2.2 if on else 0.4)

func _reach(k: float, i: int) -> void:
	_fed[i] = k
	(material_override as ShaderMaterial).set_shader_parameter("fed", _fed)
