@tool
class_name OnceFloor
extends PuzzleSwitch
## A glass roof. Every pane carries him once: it lights up under his feet and
## breaks as soon as he's off it. Step on all of them to open what it opens.
## Fall through and it's whole again. The node is the middle of the near edge,
## at the height of the glass, and the panes go on toward -Z.

## # is a pane, . is a hole. The first line is the far side.
@export var rows: PackedStringArray = ["###", "###", "###"]
@export var pane := 5.0
## Room above the glass, so nobody just hops over it all.
@export var ceiling := 2.7
## Seconds a pane holds on after he's left it.
@export var holds := 0.12

const FRESH := 0
const LIT := 1
const GONE := 2

var state := {}
var _tiles := {}
var _under := Vector2i(-1, -1)
var _paints: Array[ShaderMaterial] = []

func _ready() -> void:
	_paints = [CityKit.paint(Color("6f8fc8"), 0.18), CityKit.paint(CityKit.HOT, 0.85)]
	var wide := rows[0].length()
	for r in rows.size():
		for c in wide:
			if rows[r][c] != "#":
				continue
			var s := StaticBody3D.new()
			s.collision_layer = 1
			s.collision_mask = 0
			s.position = spot(Vector2i(c, r)) + Vector3.DOWN * 0.15
			add_child(s)
			var cs := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = Vector3(pane, 0.3, pane)
			cs.shape = b
			s.add_child(cs)
			var mi := CityKit.box(s, Vector3(pane - 0.24, 0.3, pane - 0.24), Vector3.ZERO, _paints[0])
			_tiles[Vector2i(c, r)] = [s, cs, mi]
			state[Vector2i(c, r)] = FRESH
	if Engine.is_editor_hint():
		return
	# Stops him, not the camera and not a shot.
	CityKit.solid(self, Vector3(wide * pane, 1.0, rows.size() * pane), Vector3(0, ceiling + 0.5, -rows.size() * pane * 0.5), 8)
	for c in wide + 1:
		CityKit.box(self, Vector3(0.12, 0.12, rows.size() * pane), Vector3((c - wide * 0.5) * pane, ceiling, -rows.size() * pane * 0.5), CityKit.paint(CityKit.DULL, 0.3))

## Middle of a pane, in this node's own space.
func spot(at: Vector2i) -> Vector3:
	return Vector3((at.x - (rows[0].length() - 1) * 0.5) * pane, 0, -(rows.size() - at.y - 0.5) * pane)

func whole_again() -> void:
	_under = Vector2i(-1, -1)
	for k: Vector2i in _tiles:
		state[k] = FRESH
		var q: Array = _tiles[k]
		(q[0] as Node3D).position.y = -0.15
		(q[1] as CollisionShape3D).set_deferred("disabled", false)
		(q[2] as MeshInstance3D).visible = true
		(q[2] as MeshInstance3D).material_override = _paints[0]

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or active:
		return
	var p := CityKit.hero(self)
	if p == null:
		return
	var l := to_local(p.global_position)
	var deep := rows.size() * pane
	if l.y < -1.6 or absf(l.x) > rows[0].length() * pane * 0.5 + 1.0 or l.z > 1.0 or l.z < -deep - 1.0:
		if _under != Vector2i(-1, -1) and (l.y < -1.6 or l.z > 1.0 or p.dead):
			whole_again()
		return
	if not p.is_on_floor() or l.y > 0.8:
		return
	var at := Vector2i(floori(l.x / pane + rows[0].length() * 0.5), rows.size() - 1 - floori(-l.z / pane))
	if at == _under or not state.has(at):
		return
	var old := _under
	_under = at
	if state.has(old) and state[old] == LIT:
		_break(old)
	if state[at] == FRESH:
		state[at] = LIT
		(_tiles[at][2] as MeshInstance3D).material_override = _paints[1]
		Sfx.play_at("bell", p.global_position, -4.0, 1.0 + 0.06 * _count())
		if _count() == _tiles.size():
			set_active(true)
			Sfx.play("ignite", 2.0, 1.4)

func _count() -> int:
	var n := 0
	for k: Vector2i in state:
		if state[k] != FRESH:
			n += 1
	return n

func _break(at: Vector2i) -> void:
	state[at] = GONE
	await get_tree().create_timer(holds, false).timeout
	if state[at] != GONE or active:
		return
	var q: Array = _tiles[at]
	(q[1] as CollisionShape3D).set_deferred("disabled", true)
	(q[2] as MeshInstance3D).visible = false
	var g := (q[0] as Node3D).global_position
	FX.burst(g, Color("9fc0f0"), 14, 7.0, 0.3, FX.Shape.TWINKLE, -20.0)
	Sfx.play_at("shink", g, 1.0, 1.8)
