class_name StandOn
extends PuzzleSwitch
## Turns on when he steps onto the spot, once the things in `after` are on (a lift
## that leaves as soon as he's in it). The node is the middle of the floor.

@export var size := Vector3(6, 3, 6)
@export var after: Array[NodePath] = []
@export var wait := 0.5

var _ready_ := true
var _left := 0.0

func _ready() -> void:
	_left = wait
	if not after.is_empty():
		_ready_ = false
		PuzzleSwitch.listen(self, after, false, func(on: bool) -> void: _ready_ = on)

func _physics_process(delta: float) -> void:
	if active or not _ready_:
		return
	var p := CityKit.hero(self)
	if p == null or p.dead:
		return
	var l := to_local(p.global_position)
	if absf(l.x) < size.x * 0.5 and absf(l.z) < size.z * 0.5 and l.y > -0.6 and l.y < size.y:
		_left -= delta
		if _left <= 0.0:
			set_active(true)
	else:
		_left = wait
