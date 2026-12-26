@tool
class_name CityLamp
extends PuzzleSwitch
## A street lamp. Pull its chain and it lights, from any distance. So does a
## burning needle.
## The node stands on the ground.

@export var tall := 5.0
## Seconds until it goes out. 0: stays.
@export var seconds := 0.0
@export var starts_lit := false
## Hangs from something instead of standing on a post.
@export var hangs := false
@export var words := ""
## If set it can't be lit by hand: it burns while these are on.
@export var inputs: Array[NodePath] = []

var body_radius := 0.6
var _left := 0.0
var _bulb: ShaderMaterial
var _light: OmniLight3D
var _pull: Node3D

func _ready() -> void:
	var iron := CityKit.paint(Color("50588f"), 0.12)
	if hangs:
		CityKit.rod(self, 0.1, Vector3(0, tall, 0), Vector3(0, tall + 6.0, 0), iron)
	else:
		CityKit.disc(self, 0.2, tall, Vector3(0, tall * 0.5, 0), iron)
		CityKit.disc(self, 0.5, 0.5, Vector3(0, 0.25, 0), iron)
	CityKit.box(self, Vector3(1.5, 0.2, 1.5), Vector3(0, tall + 1.4, 0), iron)
	_bulb = CityKit.paint(CityKit.DULL, 0.2)
	CityKit.box(self, Vector3(1.1, 1.3, 1.1), Vector3(0, tall + 0.65, 0), _bulb)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffc060")
	_light.omni_range = 15.0
	_light.light_energy = 0.0
	_light.position.y = tall + 0.6
	add_child(_light)
	if Engine.is_editor_hint():
		return
	CityKit.solid(self, Vector3(1.1, 1.5, 1.1), Vector3(0, tall + 0.7, 0))
	if not hangs:
		CityKit.solid(self, Vector3(0.5, tall, 0.5), Vector3(0, tall * 0.5, 0))
	if not inputs.is_empty():
		PuzzleSwitch.listen(self, inputs, false, func(on: bool) -> void: light() if on else put_out())
		return
	if not hangs:
		add_to_group("hittable")
	_pull = Node3D.new()
	_pull.position = Vector3(0.95, tall + 1.3, 0)
	add_child(_pull)
	CityKit.rod(_pull, 0.06, Vector3.ZERO, Vector3(0, -1.5, 0), iron)
	CityKit.hoop(_pull, 0.42, Vector3(0, -1.9, 0), CityKit.paint(CityKit.RED, 0.6), 0.12)
	add_to_group("hookable")
	if starts_lit:
		light.call_deferred()

func top() -> Vector3:
	return global_position + Vector3.UP * (tall + 0.6)

func hook_point() -> Vector3:
	return _pull.to_global(Vector3(0, -1.9, 0)) if _pull else top()

func hook_size() -> float:
	return 1.0

func wants_hook() -> bool:
	return not active or seconds > 0.0

func hit_center() -> Vector3:
	return global_position + Vector3.UP * 1.2

func wants_hit() -> bool:
	return not active or seconds > 0.0

func on_player_hit(p: Player) -> void:
	if p.flame == 0:
		CityKit.toast(self, "Ember is too weak")
		return
	light()

func on_yank(_p: Player, _way: Vector3) -> void:
	var tw := _pull.create_tween()
	tw.tween_property(_pull, "scale:y", 1.5, 0.06)
	tw.tween_property(_pull, "scale:y", 1.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	light()

func light() -> void:
	_left = seconds
	if active:
		return
	CityKit.repaint(_bulb, CityKit.HOT, 1.0)
	_light.light_energy = 3.4
	Sfx.play_at("ignite", top(), 2.0, 1.1)
	FX.burst(top(), FX.EMBER, 9, 4.0, 0.25, FX.Shape.FLAME, 5.0)
	if words != "":
		CityKit.toast(self, words)
	set_active(true)

func put_out() -> void:
	if not active:
		return
	CityKit.repaint(_bulb, CityKit.DULL, 0.2)
	_light.light_energy = 0.0
	Sfx.play_at("fizzle", top(), -4.0)
	set_active(false)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not active or seconds <= 0.0:
		return
	_left -= delta
	if _left < 2.0:
		_light.light_energy = 3.4 if fmod(_left, 0.36) > 0.18 else 0.8
	if _left <= 0.0:
		put_out()
