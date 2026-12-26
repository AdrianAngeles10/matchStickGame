class_name CandlePuzzle
extends PuzzleSwitch
## Watches a set of candles and turns on when they're solved.

enum Rule {
	ALL,     ## Every candle lit at the same time.
	ORDER,   ## Lit in the order of the list. A mistake puts them all out.
	TOGGLE,  ## Hitting one flips it and its neighbors in the list.
}

@export var candles: Array[NodePath] = []
@export var rule := Rule.ALL

var _list: Array[Candle] = []
var _next := 0

func _ready() -> void:
	for p in candles:
		var c := get_node(p) as Candle
		c.puzzle = self
		c.changed.connect(_check)
		_list.append(c)

func candle_hit(c: Candle) -> void:
	if active:
		return
	match rule:
		Rule.ALL:
			c.light()
		Rule.ORDER:
			if c.active:
				return
			if c == _list[_next]:
				_next += 1
				c.light()
			else:
				_next = 0
				c.light()
				await get_tree().create_timer(0.35).timeout
				for o in _list:
					o.put_out()
		Rule.TOGGLE:
			var i := _list.find(c)
			for j in [i - 1, i, i + 1]:
				if j >= 0 and j < _list.size():
					if _list[j].active: _list[j].put_out()
					else: _list[j].light()

func _check(_on: bool) -> void:
	if active or not _list.all(func(c: Candle) -> bool: return c.active):
		return
	if rule == Rule.ORDER and _next < _list.size():
		return
	for c in _list:
		c.hold()
	set_active(true)
	Sfx.play("ignite", 2.0, 1.4)
	get_tree().call_group("hud", "toast", "Solved")
