@tool
class_name Searchlight
extends Node3D
## Sweeps the roof. Stand in it too long and the fire brigade gets you: a jet of
## water, and back to the checkpoint. Yank the ring under the lamp and it's dark for a while.
## The node is the lamp. It looks along -Z, `down` degrees down.

## How far to either side it swings, in degrees, and seconds for there and back.
@export var swing := 45.0
@export var seconds := 7.0
@export_range(0.0, 1.0) var phase := 0.0
@export var down := 32.0
## Half the angle of the beam, and how far it reaches.
@export var wide := 11.0
@export var reach := 46.0
## Seconds he can be in it.
@export var patience := 0.45
## Seconds it stays dark after a yank.
@export var dark_seconds := 6.0

var dark := 0.0
var seen := 0.0
var _clock := 0.0
var _head: Node3D
var _spot: SpotLight3D
var _bulb: ShaderMaterial
var _beam: MeshInstance3D
var _wait := 0.0

func _ready() -> void:
	_head = Node3D.new()
	add_child(_head)
	var tin := CityKit.paint(Color("50588f"), 0.1)
	CityKit.box(_head, Vector3(2.2, 2.2, 2.0), Vector3(0, 0, 0.6), tin)
	_bulb = CityKit.paint(CityKit.HOT, 1.0)
	CityKit.hoop(_head, 0.6, Vector3(0, -1.75, 0.2), CityKit.paint(CityKit.RED, 0.6), 0.16)
	CityKit.disc(_head, 1.0, 0.3, Vector3(0, 0, -0.45), _bulb).basis = Basis(Vector3.RIGHT, PI * 0.5)
	_spot = SpotLight3D.new()
	_spot.light_color = Color("ffe6a8")
	_spot.light_energy = 9.0
	_spot.spot_range = reach * 1.15
	_spot.spot_angle = wide * 1.15
	_spot.position.z = -0.6
	_head.add_child(_spot)
	_beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.height = reach
	c.top_radius = 0.8
	c.bottom_radius = reach * tan(deg_to_rad(wide))
	c.radial_segments = 20
	c.cap_bottom = false
	c.cap_top = false
	_beam.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.86, 0.5, 0.07)
	_beam.material_override = m
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position.z = -reach * 0.5
	_beam.basis = Basis(Vector3.RIGHT, PI * 0.5)
	_head.add_child(_beam)
	_clock = phase * seconds
	_aim()
	if Engine.is_editor_hint():
		return
	CityKit.solid(_head, Vector3(2.2, 2.2, 2.0), Vector3(0, 0, 0.5), 1, true)
	add_to_group("hookable")

func _aim() -> void:
	_head.rotation = Vector3(-deg_to_rad(down), deg_to_rad(swing) * sin(_clock / seconds * TAU), 0)

func hook_point() -> Vector3:
	return _head.to_global(Vector3(0, -1.75, 0.2))

func hook_size() -> float:
	return 1.4

func wants_hook() -> bool:
	return dark <= 0.0

func on_yank(_p: Player, _way: Vector3) -> void:
	dark = dark_seconds
	_head.create_tween().tween_property(_head, "rotation:x", -1.35, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	seen = 0.0
	Sfx.play_at("shink", global_position, 4.0, 1.7)
	Sfx.play_at("fizzle", global_position, 0.0, 0.7)
	FX.sparks(global_position, -_head.global_basis.z, FX.GOLD, 20, 14.0, 70.0)
	_lit(false)

func _lit(on: bool) -> void:
	_spot.visible = on
	_beam.visible = on
	CityKit.repaint(_bulb, CityKit.HOT if on else CityKit.DULL, 1.0 if on else 0.1)

## Is this point in the beam, with nothing in between?
func sees(at: Vector3) -> bool:
	var to := at - _head.global_position
	if dark > 0.0 or to.length() > reach or rad_to_deg((-_head.global_basis.z).angle_to(to)) > wide:
		return false
	var q := PhysicsRayQueryParameters3D.create(_head.global_position + to.normalized() * 2.4, at, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if dark > 0.0:
		dark -= delta
		if dark <= 0.0:
			Sfx.play_at("flick", global_position, 4.0, 0.7)
			_lit(true)
		return
	_clock += delta
	_aim()
	_wait -= delta
	var p := CityKit.hero(self)
	if p == null or p.dead or p.held or _wait > 0.0:
		return
	# Any part of him that sticks out counts.
	if sees(p.global_position + Vector3.UP * 1.5) or sees(p.global_position + Vector3.UP * 0.5):
		if seen == 0.0:
			Sfx.play("tell", 0.0, 1.3)
		seen += delta
		if seen >= patience:
			_caught(p)
	else:
		seen = maxf(seen - delta, 0.0)

func _caught(p: Player) -> void:
	seen = 0.0
	_wait = 2.0
	CityKit.toast(self, "Spotted!", 1.6)
	Sfx.play("signal_bell", 0.0, 1.4)
	FX.splash(p.global_position + Vector3.UP, 26, 10.0)
	p.douse()
	get_tree().call_group("level", "respawn")
