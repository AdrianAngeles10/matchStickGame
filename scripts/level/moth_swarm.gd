@tool
class_name MothSwarm
extends AnimatableBody3D
## A cloud of moths in a doorway. Nothing gets through, not even Ember. They leave
## for the brightest thing around: light one of their lamps and they're gone for
## as long as it burns. The node stands on the floor of the doorway.

@export var size := Vector3(8, 7, 2.5)
## Lamps they fly to. The last one lit wins.
@export var lamps: Array[NodePath] = []
@export var fly_speed := 26.0

var away := false
var _moths: CPUParticles3D
var _shape: CollisionShape3D
var _veil: MeshInstance3D
var _home := Vector3.ZERO
var _goal: CityLamp

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	add_to_group("no_climb")
	_shape = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	_shape.shape = b
	_shape.position.y = size.y * 0.5
	add_child(_shape)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.42, 0.36, 0.66, 0.6)
	_veil = CityKit.box(self, size, Vector3(0, size.y * 0.5, 0), m)
	_home = position
	if Engine.is_editor_hint():
		return
	_moths = FX.sprite_particles(FX.Shape.PUFF, FX.DUSK.lightened(0.25), 110, 0.5, 1.0)
	_moths.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_moths.emission_box_extents = size * 0.5
	_moths.position.y = size.y * 0.5
	_moths.gravity = Vector3.ZERO
	_moths.spread = 180.0
	_moths.initial_velocity_max = 2.4
	add_child(_moths)
	Sfx.make_loop_3d("moth_flutter", self, -2.0).play()
	for p in lamps:
		var l := get_node(p) as CityLamp
		l.changed.connect(func(on: bool) -> void:
			if on:
				_goal = l
				Sfx.play_at("moth_poof", global_position, 2.0, 0.8)
			elif _goal == l:
				_goal = null)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var to := _home
	if _goal:
		to = (get_parent() as Node3D).to_local(_goal.top()) + Vector3.DOWN * size.y * 0.5
	position = position.move_toward(to, fly_speed * delta)
	var now := _goal != null
	if now and not away:
		away = true
		_shape.set_deferred("disabled", true)
	elif not now and away and position.is_equal_approx(_home):
		# Never closes on top of him.
		var p := CityKit.hero(self)
		var l := to_local(p.global_position) if p else Vector3.ONE * 99.0
		if absf(l.x) > size.x * 0.5 + 0.7 or absf(l.z) > size.z * 0.5 + 0.7:
			away = false
			_shape.set_deferred("disabled", false)
	var k := 0.22 if away else 0.6
	var m := _veil.material_override as StandardMaterial3D
	m.albedo_color.a = move_toward(m.albedo_color.a, k, delta * 2.0)
	_veil.scale = _veil.scale.lerp(Vector3.ONE * (0.5 if away else 1.0), 1.0 - exp(-4.0 * delta))
