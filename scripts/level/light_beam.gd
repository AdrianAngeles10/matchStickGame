@tool
class_name LightBeam
extends Node3D
## A lamp with a beam as thin as a thread. It goes straight on until something is
## in the way; a LightMirror sends it round the corner, and a LightEye wakes up
## when it gets there. The node is the lamp, it looks along -Z.

@export var reach := 90.0
@export var color := Color("ffdf8a")

const MOST := 8

var _bits: Array[Node3D] = []
var _path := PackedVector3Array()
var _wait := 0

func _ready() -> void:
	var tin := CityKit.paint(Color("50588f"), 0.12)
	CityKit.box(self, Vector3(1.6, 1.6, 1.5), Vector3(0, 0, 0.5), tin)
	CityKit.disc(self, 0.6, 0.3, Vector3(0, 0, -0.3), CityKit.paint(color, 1.0)).basis = Basis(Vector3.RIGHT, PI * 0.5)
	CityKit.box(self, Vector3(0.4, 1.2, 0.4), Vector3(0, -1.3, 0.5), tin)
	if Engine.is_editor_hint():
		return
	CityKit.solid(self, Vector3(1.6, 2.6, 1.5), Vector3(0, -0.5, 0.5))
	for i in MOST:
		var n := Node3D.new()
		n.top_level = true
		add_child(n)
		for q: Array in [[0.16, 1.0], [0.62, 0.16]]:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(color, q[1])
			if q[1] < 1.0:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var b := CityKit.box(n, Vector3(q[0], q[0], 1.0), Vector3(0, 0, -0.5), m)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		_bits.append(n)

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_wait -= 1
	if _wait > 0:
		return
	_wait = 4
	var path := PackedVector3Array([global_position])
	var way := LightMirror.straight(-global_basis.z)
	var skip: Array[RID] = [(get_child(get_child_count() - 1 - MOST) as CollisionObject3D).get_rid()]
	var eye: LightEye = null
	for i in MOST:
		var from := path[path.size() - 1]
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * reach, 1, skip))
		if hit.is_empty():
			path.append(from + way * reach)
			break
		var on: Node = (hit.collider as Node).get_parent()
		var mirror := (on.get_parent() if on else null) as LightMirror
		if mirror == null:
			path.append(hit.position)
			eye = on as LightEye
			break
		var middle := mirror.global_position
		middle.y = from.y
		path.append(middle)
		way = mirror.bounce(way)
		if way == Vector3.ZERO:
			break
		skip = [(hit.collider as CollisionObject3D).get_rid()]
	if eye:
		eye.shine()
	if path == _path:
		return
	_path = path
	for i in MOST:
		var there := i + 1 < path.size() and path[i].distance_to(path[i + 1]) > 0.05
		_bits[i].visible = there
		if there:
			_bits[i].global_transform = Transform3D(Basis.looking_at(path[i + 1] - path[i]).scaled_local(Vector3(1, 1, path[i].distance_to(path[i + 1]))), path[i])
			_bits[i].reset_physics_interpolation()
