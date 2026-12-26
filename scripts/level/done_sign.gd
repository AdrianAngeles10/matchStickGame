class_name DoneSign
extends Node3D
## A glass tube round the words over a doorway. Dark until what's behind that door
## is finished, then the whole sign lights up yellow with a tick next to it, so you
## can see from anywhere in the hall where you still have to go.
##     DoneSign.on_label(label, switch)

const DARK := Color("3a2f5c")
const LIT := Color("ffbf2e")

var _label: Label3D
var _glass := ShaderMaterial.new()
var _tick: Node3D
var _board: MeshInstance3D
var _lamp: OmniLight3D
var _buzz := 0.0
var _on := false
var _was := Color.WHITE

static func on_label(label: Label3D, what: PuzzleSwitch) -> DoneSign:
	var s := DoneSign.new()
	s.name = "DoneSign"
	s._label = label
	label.add_child(s)
	what.changed.connect(s.show_done)
	if what.active:
		s.show_done(true)
	return s

func _ready() -> void:
	_was = _label.modulate
	_glass.shader = preload("res://shaders/flat_toon.gdshader")
	var box := _label.get_aabb()
	var half := Vector2(box.size.x, box.size.y) * 0.5 + Vector2(0.55, 0.30)
	var mid := box.get_center()
	position = Vector3(mid.x, mid.y, 0.12)
	# Bent by hand: corners cut off, sides not quite straight.
	var c := 0.45
	var loop: Array[Vector2] = [Vector2(-half.x + c, half.y), Vector2(half.x - c, half.y + 0.06), Vector2(half.x, half.y - c), Vector2(half.x + 0.04, -half.y + c),
		Vector2(half.x - c, -half.y), Vector2(-half.x + c, -half.y - 0.05), Vector2(-half.x, -half.y + c), Vector2(-half.x - 0.04, half.y - c)]
	for i in loop.size():
		_tube(self, loop[i], loop[(i + 1) % loop.size()], 0.085)
	# The board itself, lit from behind. The words move up a little to make room.
	_label.translate_object_local(Vector3(0, 0, 0.07))
	_board = MeshInstance3D.new()
	var plate := _plate(loop)
	_board.mesh = plate
	_board.material_override = _glass
	_board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_board.position.z = -0.155
	_board.visible = false
	add_child(_board)
	_tick = Node3D.new()
	add_child(_tick)
	_tick.position = Vector3(half.x + 1.15, -0.05, 0)
	_tube(_tick, Vector2(-0.55, 0.0), Vector2(-0.15, -0.5), 0.13)
	_tube(_tick, Vector2(-0.15, -0.5), Vector2(0.65, 0.75), 0.13)
	_tick.visible = false
	_lamp = OmniLight3D.new()
	_lamp.light_color = LIT
	_lamp.light_energy = 0.0
	_lamp.omni_range = 13.0
	_lamp.position = Vector3(0, -0.6, 2.2)
	add_child(_lamp)
	_paint(0.0)

func _plate(loop: Array[Vector2]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	for i in range(1, loop.size() - 1):
		for v: Vector2 in [loop[0], loop[i], loop[i + 1]]:
			st.add_vertex(Vector3(v.x, v.y, 0))
	return st.commit()

func _tube(parent: Node3D, a: Vector2, b: Vector2, r: float) -> void:
	for q in [[r + 0.05, true], [r, false]]:
		var mi := MeshInstance3D.new()
		var m := CapsuleMesh.new()
		m.radius = q[0]
		m.height = a.distance_to(b) + float(q[0]) * 2.0
		m.radial_segments = 8
		m.rings = 2
		mi.mesh = m
		mi.position = Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0)
		mi.rotation.z = atan2(a.x - b.x, b.y - a.y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if q[1]:
			var ink := StandardMaterial3D.new()
			ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ink.albedo_color = Color("140d22")
			ink.cull_mode = BaseMaterial3D.CULL_FRONT
			mi.material_override = ink
		else:
			mi.material_override = _glass
		parent.add_child(mi)

func _paint(k: float) -> void:
	_glass.set_shader_parameter("color", DARK.lerp(LIT, k))
	_glass.set_shader_parameter("glow", 0.6 * k)
	_board.visible = k > 0.5
	_label.modulate = _was.lerp(Color("fff6da"), k)
	_lamp.light_energy = 4.5 * k

func show_done(on: bool) -> void:
	if on == _on:
		return
	_on = on
	_buzz = 0.9 if on else 0.0
	_tick.visible = on
	_paint(1.0 if on else 0.0)

## Stutters on like an old tube.
func _process(delta: float) -> void:
	if _buzz <= 0.0:
		return
	_buzz -= delta
	_paint(1.0 if _buzz <= 0.0 or fmod(_buzz * 9.0, 1.0) < 0.55 + (0.9 - _buzz) * 0.5 else 0.15)
