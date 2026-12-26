class_name ChimneyNet
extends PuzzleSwitch
## Chimneys on the same fire. The fewer are open, the harder it blows out of the
## rest: only one open one gets him all the way up. Turns on then.

@export var chimneys: Array[NodePath] = []
## Which lids each handle flips, by number: "0,1".
@export var flips: PackedStringArray = []
## How high it blows with a single one open.
@export var full := 20.0
@export var power := 19.0

var _list: Array[Chimney] = []

func _ready() -> void:
	for p in chimneys:
		var c := get_node(p) as Chimney
		_list.append(c)
		c.flipped.connect(_on_flip)
		var v := Vent.new()
		v.size = Vector3(c.size.x * 0.86, 4.0, c.size.z * 0.86)
		v.power = power
		v.position.y = c.size.y
		c.add_child(v)
		c.vent = v
	_blow()

func _on_flip(c: Chimney) -> void:
	for n in flips[_list.find(c)].split(","):
		_list[int(n)].flip()
	_blow()

func open_ones() -> int:
	return _list.filter(func(c: Chimney) -> bool: return c.open).size()

func _blow() -> void:
	var n := open_ones()
	for c in _list:
		var tall := maxf(full / maxf(n, 1.0) - (3.0 if n > 1 else 0.0), 1.5)
		c.vent.stretch(tall)
		c.vent._allowed = c.open
		c.vent.power = power if n == 1 else power * 0.62
	set_active(n == 1)
