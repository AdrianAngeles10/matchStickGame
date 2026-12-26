@tool
class_name CraneYard
extends PuzzleSwitch
## A pit full of stacks, and a crate on a crane line. Hook the ring on the line from
## any side of the pit and pull: the crate comes sliding toward that side, and it
## never stops halfway, only when something is in its way. Get it onto the mark.
## The node is the far left corner of the pit, on its floor.

## # stack, S where the load starts, G the mark. The first line is the far side.
@export var rows: PackedStringArray = ["....G", "..#..", "S...#"]
@export var cell := 4.0
@export var stack_tall := 5.0
## How high above the floor its ring hangs.
@export var ring_at := 8.6
## Puts the load back where it started.
@export var again: NodePath
@export var speed := 15.0
@export var color := Color("a03038")

var at := Vector2i.ZERO
var _from := Vector2i.ZERO
var _load: AnimatableBody3D
var _line: MeshInstance3D
var _goal := Vector2i.ZERO
var _moving := false

func _ready() -> void:
	for r in rows.size():
		for c in rows[r].length():
			match rows[r][c]:
				"#":
					var b := StaticBody3D.new()
					b.collision_layer = 1
					b.collision_mask = 0
					b.position = spot(Vector2i(c, r))
					add_child(b)
					Block.build(b, Vector3(cell - 0.3, stack_tall, cell - 0.3), [Color("474a86"), Color("7a4a3a"), Color("6a3260")][(r + c) % 3], false, Vector3(0, stack_tall * 0.5, 0))
				"S":
					_from = Vector2i(c, r)
				"G":
					_goal = Vector2i(c, r)
					CityKit.box(self, Vector3(cell - 0.4, 0.12, cell - 0.4), spot(_goal) + Vector3.UP * 0.06, CityKit.paint(CityKit.HOT, 0.7))
	at = _from
	_load = AnimatableBody3D.new()
	_load.collision_layer = 1
	_load.collision_mask = 0
	_load.sync_to_physics = false
	add_child(_load)
	Block.build(_load, Vector3(cell - 0.5, 2.8, cell - 0.5), color, false, Vector3(0, 1.6, 0))
	_line = CityKit.disc(_load, 0.12, 20.0, Vector3(0, 13.0, 0), CityKit.paint(CityKit.INK, 0.0))
	CityKit.hoop(_load, 0.85, Vector3(0, ring_at, 0), CityKit.paint(CityKit.RED, 0.6), 0.2)
	_load.position = spot(at)
	if Engine.is_editor_hint():
		return
	add_to_group("hookable")
	if again:
		(get_node(again) as PuzzleSwitch).changed.connect(func(_on: bool) -> void: _reset())

func hook_point() -> Vector3:
	return _load.to_global(Vector3(0, ring_at, 0))

func hook_size() -> float:
	return 1.4

func wants_hook() -> bool:
	return not active and not _moving

## Toward the side of the pit he's standing on.
func on_yank(p: Player, _way: Vector3) -> void:
	var l := to_local(p.global_position)
	var wide := rows[0].length() * cell
	var long := rows.size() * cell
	var over := {Vector2i.LEFT: -l.x, Vector2i.RIGHT: l.x - wide, Vector2i.UP: -l.z, Vector2i.DOWN: l.z - long}
	var best := Vector2i.DOWN
	for w: Vector2i in over:
		if float(over[w]) > float(over[best]):
			best = w
	slide(best)

func spot(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * cell, 0, (c.y + 0.5) * cell)

func _free(c: Vector2i) -> bool:
	return c.y >= 0 and c.y < rows.size() and c.x >= 0 and c.x < rows[0].length() and rows[c.y][c.x] != "#"

## Where a push from here ends.
func ends(from: Vector2i, way: Vector2i) -> Vector2i:
	var c := from
	while _free(c + way):
		c += way
	return c

func slide(way: Vector2i) -> void:
	if active or _moving:
		return
	var to := ends(at, way)
	if to == at:
		Sfx.play_at("clang", _load.global_position, -4.0, 0.7)
		return
	at = to
	_moving = true
	Sfx.play_at("skid", _load.global_position, 0.0, 0.6)

func _reset() -> void:
	if active:
		return
	at = _from
	_moving = true

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not _moving:
		return
	_load.position = _load.position.move_toward(spot(at), speed * delta)
	if _load.position.is_equal_approx(spot(at)):
		_moving = false
		Sfx.play_at("slam", _load.global_position, -4.0, 1.2)
		FX.dust(_load.global_position, 8, 5.0)
		if at == _goal:
			set_active(true)
			Sfx.play("ignite", 2.0, 1.4)
