@tool
class_name BurnRope
extends PuzzleSwitch
## Burns through when hit with a flame, then turns on.

@export var length := 3.0
## The grapple can tear it from far away.
@export var shoot := false

var body_radius := 0.5
var _mesh: MeshInstance3D
var _burning := false

func _ready() -> void:
	add_to_group("hittable")
	if shoot:
		add_to_group("hookable")
	_mesh = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.13
	c.bottom_radius = 0.13
	c.height = length
	c.radial_segments = 6
	_mesh.mesh = c
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flat_toon.gdshader")
	m.set_shader_parameter("color", Color("e8b06c"))
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://shaders/toon_outline.gdshader")
	m.next_pass = ink
	_mesh.material_override = m
	_mesh.position.y = length * 0.5
	add_child(_mesh)
	var knot := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.34
	s.height = 0.6
	s.radial_segments = 8
	s.rings = 5
	knot.mesh = s
	knot.material_override = m
	knot.position.y = -length * 0.5 + 0.1
	_mesh.add_child(knot)

func hit_center() -> Vector3:
	return global_position + Vector3.UP * 0.2

func hook_point() -> Vector3:
	return global_position + Vector3.UP * length * 0.4

func hook_size() -> float:
	return 0.9

func wants_hook() -> bool:
	return not _burning

func on_yank(_p: Player, _way: Vector3) -> void:
	on_fire()

func wants_hit() -> bool:
	return not _burning

func on_player_hit(p: Player) -> void:
	if p.flame == 0:
		get_tree().call_group("hud", "toast", "Ember is too weak")
		return
	on_fire()

func on_fire() -> void:
	if _burning:
		return
	_burning = true
	var f := FX.fire(16, 0.3, 0.5, 5.0, 0.2)
	add_child(f)
	Sfx.play_at("ignite", global_position)
	var tw := create_tween()
	tw.tween_property(f, "position:y", length, 0.8)
	tw.parallel().tween_property(_mesh, "scale:y", 0.02, 0.8)
	tw.parallel().tween_property(_mesh, "position:y", length, 0.8)
	tw.tween_callback(func() -> void:
		_mesh.visible = false
		f.emitting = false
		set_active(true))
