@tool
class_name GrappleRing
extends Node3D
## Something for the grapple to hang from: a big brass ring under an arm, a crane
## or a cable. Hold attack to swing from it, heavy to fly up to it. The node is
## the middle of the ring.

@export var radius := 0.95
## Length of the chain it hangs on. 0: no chain.
@export var chain := 2.0
## Hangs from a wire that goes this far to both sides (along X). 0: no wire.
@export var wire := 0.0
## Goes there and back.
@export var travel := Vector3.ZERO
@export var travel_seconds := 5.0
@export_range(0.0, 1.0) var phase := 0.0
## Only there while these are on.
@export var inputs: Array[NodePath] = []

var _paint: ShaderMaterial
var _home := Vector3.ZERO
var _clock := 0.0
var _on := true
var _turn: Node3D

func _ready() -> void:
	_turn = Node3D.new()
	add_child(_turn)
	_paint = CityKit.paint(CityKit.HOT, 0.75)
	CityKit.hoop(_turn, radius, Vector3.ZERO, _paint)
	var iron := CityKit.paint(Color("50588f"), 0.15)
	if chain > 0.0:
		CityKit.rod(self, 0.12, Vector3(0, radius, 0), Vector3(0, radius + chain, 0), iron)
	if wire > 0.0:
		var top := radius + chain
		for s: float in [-1.0, 1.0]:
			CityKit.rod(self, 0.10, Vector3(0, top, 0), Vector3(s * wire, top + wire * 0.07, 0), iron)
	if Engine.is_editor_hint():
		return
	_home = position
	_clock = phase * travel_seconds * 2.0
	add_to_group("hookable")
	if not inputs.is_empty():
		_show(false)
		PuzzleSwitch.listen(self, inputs, false, _show)

func _show(on: bool) -> void:
	_on = on
	CityKit.repaint(_paint, CityKit.HOT if on else CityKit.DULL, 0.75 if on else 0.2)

func hook_point() -> Vector3:
	return global_position

func hook_size() -> float:
	return radius

func wants_hook() -> bool:
	return _on

func hook_kind() -> String:
	return "swing"

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	# Always faces him, so it always reads as a ring.
	var p := CityKit.hero(self)
	if p:
		var to := p.global_position - global_position
		_turn.global_rotation.y = lerp_angle(_turn.global_rotation.y, atan2(to.x, to.z), 4.0 * delta)
	if travel != Vector3.ZERO and _on:
		_clock += delta
		position = _home + travel * (0.5 - 0.5 * cos(_clock / travel_seconds * PI))
