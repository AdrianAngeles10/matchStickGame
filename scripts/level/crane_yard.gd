@tool
class_name CraneYard
extends PuzzleSwitch
## A pit full of stacks, and a crate on a crane line. Hook the ring on the line and
## pull: the crate comes sliding his way, along the pit or across it, whichever is
## more toward him and free. It stops at the first thing in its way, and on the mark.
## Arrows over the pit show where it would go from where he's standing.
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
## The arrows show while he is this close to the pit.
@export var arrows_from := 9.0

const WAYS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const ARROW := preload("res://shaders/yard_arrow.gdshader")

var at := Vector2i.ZERO
var _from := Vector2i.ZERO
var _load: AnimatableBody3D
var _line: MeshInstance3D
var _goal := Vector2i.ZERO
var _moving := false
var _arrows: MeshInstance3D
var _shown := Vector4i(-1, 0, 0, 0)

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
	_arrows = MeshInstance3D.new()
	_arrows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = ARROW
	_arrows.material_override = m
	add_child(_arrows)
	add_to_group("hookable")
	if again:
		(get_node(again) as PuzzleSwitch).changed.connect(func(_on: bool) -> void: _reset())

func hook_point() -> Vector3:
	return _load.to_global(Vector3(0, ring_at, 0))

func hook_size() -> float:
	return 1.4

func wants_hook() -> bool:
	return not active and not _moving

func on_yank(p: Player, _way: Vector3) -> void:
	slide(way_to(to_local(p.global_position)))

## Which way the crate goes for somebody standing at `l`: of all the ways it can
## move, the one that brings it most toward him. ZERO: none does.
func way_to(l: Vector3) -> Vector2i:
	var to := Vector2(l.x, l.z) - Vector2(spot(at).x, spot(at).z)
	if to.length() < 0.1:
		return Vector2i.ZERO
	to = to.normalized()
	var best := Vector2i.ZERO
	var most := 0.12
	for w in WAYS:
		var k := to.dot(Vector2(w))
		if k > most and ends(at, w) != at:
			most = k
			best = w
	return best

func spot(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * cell, 0, (c.y + 0.5) * cell)

func _free(c: Vector2i) -> bool:
	return c.y >= 0 and c.y < rows.size() and c.x >= 0 and c.x < rows[0].length() and rows[c.y][c.x] != "#"

## Where a pull from here ends.
func ends(from: Vector2i, way: Vector2i) -> Vector2i:
	var c := from
	while _free(c + way):
		c += way
		if c == _goal:
			break
	return c

func slide(way: Vector2i) -> void:
	if active or _moving:
		return
	var to := ends(at, way) if way != Vector2i.ZERO else at
	if to == at:
		Sfx.play_at("clang", _load.global_position, -4.0, 0.7)
		CityKit.toast(self, "It's stuck that way. Pull from another side", 1.8)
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
	if Engine.is_editor_hint():
		return
	_point()
	if not _moving:
		return
	_load.position = _load.position.move_toward(spot(at), speed * delta)
	if _load.position.is_equal_approx(spot(at)):
		_moving = false
		Sfx.play_at("slam", _load.global_position, -4.0, 1.2)
		FX.dust(_load.global_position, 8, 5.0)
		if at == _goal:
			set_active(true)
			Sfx.play("ignite", 2.0, 1.4)

# --- The arrows -----------------------------------------------------------------

## Keeps the arrows on the way it would go right now.
func _point() -> void:
	var p := CityKit.hero(self)
	var way := Vector2i.ZERO
	if p and not active and not _moving:
		var l := to_local(p.global_position)
		var near := l.x > -arrows_from and l.z > -arrows_from and l.x < rows[0].length() * cell + arrows_from and l.z < rows.size() * cell + arrows_from
		if near and l.y > 0.0 and l.y < 20.0:
			way = way_to(l)
	var now := Vector4i(at.x, at.y, way.x, way.y)
	if now == _shown:
		return
	_shown = now
	_arrows.visible = way != Vector2i.ZERO
	if _arrows.visible:
		_arrows.mesh = _draw_way(spot(at), spot(ends(at, way)))

## Arrow heads from the crate to where it stops, and a frame round that place. They
## float just over the stacks, so nothing hides them.
func _draw_way(a: Vector3, b: Vector3) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP * (stack_tall + 0.75)
	var d := (b - a).normalized()
	var s := d.cross(Vector3.UP)
	var long := a.distance_to(b)
	var n := maxi(int(roundf(long / 3.2)), 1)
	for i in n:
		var k := (i + 0.5) / n * (long - 1.2) + 0.2
		var o := a + up + d * k
		var w := 1.35
		for side: float in [-1.0, 1.0]:
			_quad(st, o + d * 1.10, o + d * 0.10, o + s * side * w - d * 0.25, o + s * side * w - d * 1.25, k)
	var h := cell * 0.5 - 0.15
	for q: Array in [[d, s], [s, d], [-d, s], [-s, d]]:
		var e: Vector3 = q[0]
		var f: Vector3 = q[1]
		var c := b + up + e * h
		_quad(st, c - f * h, c - f * h - e * 0.34, c + f * h, c + f * h - e * 0.34, long)
	return st.commit()

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, k: float) -> void:
	for v: Vector3 in [a, b, c, b, d, c]:
		st.set_uv(Vector2(k, 0.0))
		st.add_vertex(v)
