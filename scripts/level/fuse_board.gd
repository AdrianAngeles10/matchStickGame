@tool
class_name FuseBoard
extends PuzzleSwitch
## Floor tiles with bits of fuse on them. Stand on one and press the interact
## button: it turns. Light the red end (hit it with a flame) and the spark follows the fuse. Turns on when it gets out
## of the first exit. More exits can switch on other things.

## One letter per tile: I straight, L corner, dot nothing.
## Lower case is bolted down and can't be turned.
@export var rows: PackedStringArray = ["LI", "IL"]
## Quarter turns each tile starts with, same layout: "01", "20".
@export var turns: PackedStringArray = ["00", "00"]
@export var tile := 5.0
## Column, row, side. Sides: 0 back (-Z), 1 right (+X), 2 front, 3 left.
@export var start := Vector3i(0, 0, 0)
@export var exits: Array[Vector3i] = []
## What the second, third... exit turns on.
@export var exit_switches: Array[NodePath] = []
@export var step_seconds := 0.22
## A toy railway: a little engine runs along it instead of a spark.
@export var toy := false

const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const PLATE := preload("res://models/works/fuse_tile.glb")
const BOLTED := preload("res://models/works/fuse_tile_bolted.glb")
const DULL := preload("res://models/house/materials/winepaint_ink.tres")
const LIT := preload("res://models/house/materials/rosepaint_ink.tres")
const ENDS := {"I": [0, 2], "L": [0, 1]}

var body_radius := 1.1
var burning := false
var _turn := {}      # cell -> quarter turns
var _node := {}      # cell -> Node3D
var _cord := {}      # cell -> ShaderMaterial
var _plate := {}     # cell -> Node3D
var _done := {}
var _under := Vector2i(-1, -1)
var _spark: Node3D
var _wait := 0.0

func _ready() -> void:
	for r in rows.size():
		for c in rows[r].length():
			var ch := rows[r][c]
			if ch == ".":
				continue
			_make(Vector2i(c, r), ch, int(turns[r][c]))
	_end(start, Color("c8362f"), 0.5)
	for i in exits.size():
		_end(exits[i], Color("8a4a3c") if i == 0 else Color("ffc64a"), 0.8)
	if Engine.is_editor_hint():
		return
	add_to_group("usable")
	# The end you set fire to stays a job for the needle.
	if not toy:
		add_to_group("hittable")
	_spark = Node3D.new()
	_spark.add_child(FX.fire(18, 0.3, 0.35, 3.0, 0.1))
	var l := OmniLight3D.new()
	l.light_color = FX.GOLD
	l.light_energy = 3.0
	l.omni_range = 9.0
	_spark.add_child(l)
	if toy:
		_spark.get_child(0).queue_free()
		Block.fit(_spark, preload("res://models/train/toy_engine.glb"), Vector3.ONE * 1.25)
	_spark.visible = false
	add_child(_spark)

func _paint(c: Color, glow := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flat_toon.gdshader")
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("glow", glow)
	return m

func _bar(parent: Node3D, s: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.position = at
	mi.material_override = m
	parent.add_child(mi)
	return mi

func spot(cell: Vector2i) -> Vector3:
	return Vector3((cell.x - (rows[0].length() - 1) * 0.5) * tile, 0.1, (cell.y - (rows.size() - 1) * 0.5) * tile)

## Where a fuse end lies, just off the edge of the board.
func end_spot(e: Vector3i) -> Vector3:
	var d: Vector2i = DIRS[e.z]
	return spot(Vector2i(e.x, e.y)) + Vector3(d.x, 0, d.y) * (tile * 0.5 + 1.6)

func _make(cell: Vector2i, ch: String, quarter: int) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = spot(cell)
	_node[cell] = n
	_turn[cell] = quarter
	n.rotation.y = -quarter * PI * 0.5
	var bolted := ch != ch.to_upper()
	_plate[cell] = Block.fit(n, BOLTED if bolted else PLATE, Vector3(tile / 5.0, 1, tile / 5.0))
	var m := _paint(Color("e8b06c"))
	_cord[cell] = m
	for d: int in ENDS[ch.to_upper()]:
		var v := Vector3(DIRS[d].x, 0, DIRS[d].y)
		_bar(n, Vector3(0.36, 0.24, 0.36) + v.abs() * (tile * 0.5 - 0.15), v * (tile * 0.25 - 0.07) + Vector3.UP * 0.16, m)

## The tile under your feet turns a lighter red.
func _shine(plate: Node3D, on: bool) -> void:
	for mi in [plate] + plate.find_children("*", "MeshInstance3D", true, false):
		if mi is MeshInstance3D:
			for i in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(i) == DULL:
					mi.set_surface_override_material(i, LIT if on else null)

func _end(e: Vector3i, c: Color, r: float) -> void:
	var d: Vector2i = DIRS[e.z]
	var v := Vector3(d.x, 0, d.y)
	var at := end_spot(e)
	_bar(self, Vector3(0.36, 0.24, 0.36) + v.abs() * 1.5, at - v * 0.8 + Vector3.UP * 0.1, _paint(Color("e8b06c")))
	var mi := MeshInstance3D.new()
	var s := CylinderMesh.new()
	s.top_radius = r
	s.bottom_radius = r
	s.height = r * 1.8
	s.radial_segments = 12
	mi.mesh = s
	mi.position = at + Vector3.UP * r * 0.8
	mi.material_override = _paint(c, 0.35)
	add_child(mi)

func _tile_at(world: Vector3) -> Vector2i:
	var l := to_local(world)
	if l.y < -1.0 or l.y > 2.6:
		return Vector2i(-1, -1)
	var c := Vector2i(roundi(l.x / tile + (rows[0].length() - 1) * 0.5), roundi(l.z / tile + (rows.size() - 1) * 0.5))
	return c if _node.has(c) else Vector2i(-1, -1)

func hit_center() -> Vector3:
	return to_global(end_spot(start)) + Vector3.UP * 0.6

func wants_hit() -> bool:
	return not burning and _done.size() < exits.size()

func on_player_hit(p: Player) -> void:
	if burning or _wait > 0.0 or _done.size() >= exits.size():
		return
	_wait = 0.25
	if p.flame == 0:
		get_tree().call_group("hud", "toast", "Ember is too weak")
	else:
		on_fire()

## The tile under his feet, or the button that starts the toy train.
func use_spot(p: Player) -> Vector3:
	if burning:
		return Vector3.INF
	var c := _tile_at(p.global_position)
	if c != Vector2i(-1, -1):
		return p.global_position + Vector3.UP * 0.3
	return hit_center() if toy and _done.size() < exits.size() else Vector3.INF

func use_word() -> String:
	return "Turn" if _under != Vector2i(-1, -1) else "Start"

func use(p: Player) -> void:
	if burning or _wait > 0.0:
		return
	_wait = 0.12
	var c := _tile_at(p.global_position)
	if c == Vector2i(-1, -1):
		on_fire()
		return
	var ch := rows[c.y][c.x]
	if ch != ch.to_upper():
		get_tree().call_group("hud", "toast", "Bolted down")
		Sfx.play_at("clang", p.global_position, -10.0, 1.8)
		return
	_turn[c] = (_turn[c] + 1) % 4
	var n: Node3D = _node[c]
	n.create_tween().tween_property(n, "rotation:y", n.rotation.y - wrapf(n.rotation.y + _turn[c] * PI * 0.5, 0.0, TAU), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play_at("slam", p.global_position, -10.0, 1.7)

func on_fire() -> void:
	if not burning and _done.size() < exits.size():
		_run()

func _has_end(c: Vector2i, side: int) -> bool:
	if not _node.has(c):
		return false
	for d: int in ENDS[rows[c.y][c.x].to_upper()]:
		if (d + _turn[c]) % 4 == side:
			return true
	return false

func _out(c: Vector2i, entered: int) -> int:
	for d: int in ENDS[rows[c.y][c.x].to_upper()]:
		if (d + _turn[c]) % 4 != entered:
			return (d + _turn[c]) % 4
	return entered

func _move(to: Vector3, seconds: float) -> void:
	if toy:
		var way := to + Vector3.UP * 0.35 - _spark.position
		if Vector2(way.x, way.z).length() > 0.1:
			_spark.rotation.y = atan2(-way.x, -way.z)
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(_spark, "position", to + Vector3.UP * 0.35, seconds)
	await tw.finished
	FX.sparks(_spark.global_position, Vector3.UP, FX.GOLD, 6, 9.0, 70.0)
	Sfx.play_at("needle_hit", _spark.global_position, -16.0, 2.2)

func _run() -> void:
	burning = true
	_spark.position = end_spot(start) + Vector3.UP * 0.5
	_spark.visible = true
	Sfx.play_at("ignite", hit_center(), 2.0)
	var cell := Vector2i(start.x, start.y)
	var side := start.z
	await _move(end_spot(start).lerp(spot(cell), 0.4), step_seconds)
	while true:
		if not _has_end(cell, side):
			await _fail()
			return
		await _move(spot(cell), step_seconds)
		_cord[cell].set_shader_parameter("color", Color("f5932a"))
		_cord[cell].set_shader_parameter("glow", 0.7)
		var out := _out(cell, side)
		await _move(spot(cell) + Vector3(DIRS[out].x, 0, DIRS[out].y) * tile * 0.5, step_seconds)
		var i := exits.find(Vector3i(cell.x, cell.y, out))
		if i >= 0:
			await _move(end_spot(exits[i]), step_seconds)
			_win(i)
			return
		cell += DIRS[out]
		side = (out + 2) % 4

func _win(i: int) -> void:
	var at := to_global(end_spot(exits[i]))
	burning = false
	_spark.visible = false
	FX.ring(at, 4.0, FX.GOLD, FX.RED, 0.4, true)
	FX.star(at + Vector3.UP, 2.4, FX.WHITE, FX.EMBER, 0.2)
	FX.burst(at, FX.EMBER, 18, 9.0, 0.3, FX.Shape.FLAME, 4.0)
	FX.shake(0.4)
	Sfx.play_at("ignite", at, 3.0, 0.8)
	_done[i] = true
	if i == 0:
		set_active(true)
	elif i - 1 < exit_switches.size():
		(get_node(exit_switches[i - 1]) as PuzzleSwitch).set_active(true)
	_cool()

func _fail() -> void:
	FX.burst(_spark.global_position, FX.SMOKE, 8, 2.5, 0.25, FX.Shape.PUFF, 3.0)
	Sfx.play_at("fizzle", _spark.global_position, 2.0)
	_spark.visible = false
	get_tree().call_group("hud", "toast", "Dead end")
	await get_tree().create_timer(0.5).timeout
	burning = false
	_cool()

func _cool() -> void:
	for c in _cord:
		_cord[c].set_shader_parameter("color", Color("e8b06c"))
		_cord[c].set_shader_parameter("glow", 0.0)

## The tile you're standing on lights up.
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_wait -= delta
	var p := get_tree().get_first_node_in_group("player") as Player
	var c := _tile_at(p.global_position) if p else Vector2i(-1, -1)
	if c == _under:
		return
	for q in [_under, c]:
		if _plate.has(q) and rows[q.y][q.x] == rows[q.y][q.x].to_upper():
			_shine(_plate[q], q == c)
	_under = c
