@tool
class_name RingsOnly
extends Node3D
## In here the hook only holds in rings and handles, not in just any wall. For
## rooms with a puzzle you'd otherwise swing right over. The node is the middle
## of the floor.

@export var size := Vector3(30, 14, 30)
## Over once these are on: the bridge you'd have swung past is down, say.
@export var until: Array[NodePath] = []
## Said when he throws the hook at a wall in here anyway.
@export var words := ""

var over := false
var _said := -10.0

func _ready() -> void:
	add_to_group("rings_only")
	if not Engine.is_editor_hint() and not until.is_empty():
		PuzzleSwitch.listen(self, until, false, func(on: bool) -> void: over = on)

func holds(at: Vector3) -> bool:
	if over:
		return false
	var l := to_local(at)
	return absf(l.x) < size.x * 0.5 and absf(l.z) < size.z * 0.5 and l.y > -1.5 and l.y < size.y

func missed() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if words == "" or now - _said < 4.0:
		return
	_said = now
	CityKit.toast(self, words, 2.0)
