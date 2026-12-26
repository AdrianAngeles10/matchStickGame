class_name CityKit
## Small building helpers shared by the puzzle pieces of the city.

const INK := Color("140d22")
const DULL := Color("3a2f5c")
const HOT := Color("ffc64a")
const RED := Color("c8362f")
const BONE := Color("f6e6c4")
const FONT := "res://ui/fonts/caveat_brush.woff2"

## A plain glowing paint. `glow` 0 is a dark thing, 1 a lamp.
static func paint(c: Color, glow := 0.1) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flat_toon.gdshader")
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("glow", glow)
	return m

static func repaint(m: ShaderMaterial, c: Color, glow: float) -> void:
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("glow", glow)

## Only something to look at.
static func box(parent: Node, size: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = at
	mi.material_override = m
	parent.add_child(mi)
	return mi

static func disc(parent: Node, radius: float, thick: float, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = thick
	c.radial_segments = 24
	c.rings = 1
	mi.mesh = c
	mi.position = at
	mi.material_override = m
	parent.add_child(mi)
	return mi

## A ring to grab with the hook: red to pull, gold to swing from. It looks
## toward +Z.
static func hoop(parent: Node, radius: float, at: Vector3, m: Material, thick := 0.2) -> Node3D:
	var turn := Node3D.new()
	turn.position = at
	parent.add_child(turn)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = INK
	ink.cull_mode = BaseMaterial3D.CULL_FRONT
	for q: Array in [[thick * 1.5, ink], [thick, m]]:
		var t := TorusMesh.new()
		t.inner_radius = radius - float(q[0])
		t.outer_radius = radius + float(q[0]) * 0.55
		t.rings = 20
		t.ring_segments = 8
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.basis = Basis(Vector3.RIGHT, PI * 0.5)
		mi.material_override = q[1]
		turn.add_child(mi)
	return turn

static func rod(parent: Node, radius: float, a: Vector3, b: Vector3, m: Material) -> MeshInstance3D:
	var mi := disc(parent, radius, maxf(a.distance_to(b), 0.01), (a + b) * 0.5, m)
	var way := (b - a).normalized()
	if way.length() > 0.5 and absf(way.y) < 0.999:
		mi.basis = Basis(Quaternion(Vector3.UP, way))
	return mi

## Something solid around it, nothing to see. `layer` 1: everything bumps into it.
## 8: only he does, shots and the view go through.
static func solid(parent: Node, size: Vector3, at := Vector3.ZERO, layer := 1, moving := false) -> PhysicsBody3D:
	var s: PhysicsBody3D = AnimatableBody3D.new() if moving else StaticBody3D.new()
	s.collision_layer = layer
	s.collision_mask = 0
	s.add_to_group("no_climb")
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	s.add_child(c)
	s.position = at
	parent.add_child(s)
	return s

static func text(parent: Node, words: String, big: int, at: Vector3, c := HOT, pixel := 0.012) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font = load(FONT)
	l.font_size = big
	l.outline_size = 22
	l.pixel_size = pixel
	l.modulate = c
	l.outline_modulate = INK
	l.position = at
	parent.add_child(l)
	return l

static func hero(n: Node) -> Player:
	return n.get_tree().get_first_node_in_group("player") as Player

static func toast(n: Node, words: String, seconds := 2.0) -> void:
	n.get_tree().call_group("hud", "toast", words, seconds)
