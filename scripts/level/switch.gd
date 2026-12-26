@tool
class_name PuzzleSwitch
extends Node3D
## Anything that can be on or off: candles, ropes, plates, whole puzzles.
## Doors, light blocks and so on listen to it through their `inputs` list.

signal changed(on: bool)

var active := false

func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	changed.emit(on)

## Calls `callback(on)` whenever the combined state of `paths` changes.
static func listen(node: Node, paths: Array[NodePath], any: bool, callback: Callable) -> void:
	var sources: Array[Node] = []
	for p in paths:
		var s := node.get_node_or_null(p)
		if s == null or not s.has_signal("changed"):
			push_warning("%s: input %s is not a switch" % [node.get_path(), p])
			continue
		sources.append(s)
	if sources.is_empty():
		return
	var check := func(_on: bool = false) -> void:
		var count := 0
		for s in sources:
			if s.active: count += 1
		callback.call(count > 0 if any else count == sources.size())
	for s in sources:
		s.changed.connect(check)
	check.call_deferred()
