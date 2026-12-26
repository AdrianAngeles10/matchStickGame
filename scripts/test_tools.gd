class_name TestTools
extends CanvasLayer
## For trying the game out quickly. Only there when it runs from Godot (or in a
## debug export), never in the finished game.
##
##   N   on to the next checkpoint. In a cutscene: skips it. In a boss fight: beats
##       him. At the end of a level: lights the last lamp, then the next level.
##   B   back one checkpoint, with everything there like new.
##   H   no damage, on and off.
## The pause menu has the whole list, under "Jump to".

const NEXT := KEY_N
const BACK := KEY_B
const SAFE := KEY_H

## Every place to go to in this level, in order: {name, area, at, face, goal}.
var stops: Array[Dictionary] = []
## The last one he got to.
var here := -1

## After loading a level: straight to this one.
static var _land_on := -1
static var _land_in := ""

var _level: Level
var _nodes := {}
var _big: Label
var _small: Label
var _show_left := 0.0
var _busy := false

static func usable() -> bool:
	return OS.is_debug_build()

## Nothing hurts him.
static func safe() -> bool:
	return usable() and Settings.value("safe") == 1

## For scenes that aren't levels: calls `what` when N is pressed.
static func on_next(parent: Node, what: Callable) -> void:
	if not usable():
		return
	var n := NextKey.new()
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	n.what = what
	parent.add_child(n)

class NextKey extends Node:
	var what: Callable
	func _unhandled_key_input(event: InputEvent) -> void:
		if TestTools._pressed(event, NEXT):
			get_viewport().set_input_as_handled()
			what.call()
			queue_free()

static func _pressed(event: InputEvent, key: Key) -> bool:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or k.physical_keycode != key:
		return false
	# He may have put something else on that key.
	for a in Settings.ACTIONS:
		if k.is_action(a[0]):
			return false
	return true

# --- Setting up --------------------------------------------------------------

func setup(l: Level) -> void:
	_level = l
	layer = 17
	process_mode = Node.PROCESS_MODE_ALWAYS
	var count := {}
	var list: Array[Checkpoint] = []
	for n in l.find_children("*", "Area3D", true, false):
		if n is Checkpoint:
			list.append(n)
			var a := _area(n)
			count[a] = count.get(a, 0) + 1
	var seen := {}
	for c in list:
		var a := _area(c)
		seen[a] = seen.get(a, 0) + 1
		var words := _plain(a)
		if count[a] > 1:
			words += " %d" % seen[a]
		_nodes[c] = stops.size()
		stops.append({"name": words, "area": a, "at": c.global_position, "face": c.face, "goal": false})
		if seen[a] < count[a]:
			continue
		for n in l.get_node(a).get_children():
			if n is BossFight:
				# Just inside, so it starts at once.
				var room := n as BossFight
				var mid := room.global_position
				var way := Vector3(c.global_position.x - mid.x, 0, c.global_position.z - mid.z).normalized()
				stops.append({"name": "The boss", "area": a, "at": mid + way * (room.size.z * 0.5 - 3.0), "face": -way, "goal": false})
	if not l.goal.is_empty():
		var spot := _beside(l.get_node(l.goal) as Node3D)
		stops.append({"name": "The end: " + l.boss_name if l.boss_scene else "The end", "area": "", "at": spot[0], "face": spot[1], "goal": true})
	_big = _line(36, 44, UIStyle.GOLD)
	_small = _line(25, 88, UIStyle.BONE)
	_say(l.title)

func _line(size: int, y: float, c: Color) -> Label:
	var t := UIStyle.label(self, "", size, Vector2.ZERO, c, UIStyle.BRUSH, 9)
	t.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	t.offset_left = -700
	t.offset_right = -26
	t.offset_top = y
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return t

func _area(n: Node) -> String:
	return _level.get_path_to(n).get_name(0)

## "SawLine" -> "Saw line".
static func _plain(s: String) -> String:
	var out := ""
	for i in s.length():
		var c := s[i]
		out += " " + c.to_lower() if i > 0 and c != c.to_lower() else c
	return out

## A spot on the floor next to the last thing to light, looking at it.
func _beside(n: Node3D) -> Array:
	var at := n.global_position
	var space := _level.get_world_3d().direct_space_state
	for far: float in [2.8, 3.6, 2.2]:
		for i in 8:
			var d := Vector3(sin(i * PI / 4.0), 0, cos(i * PI / 4.0))
			var over := at + d * far + Vector3.UP * 1.4
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 3.2, 1)) if space else {}
			if down and down.normal.y > 0.8:
				return [down.position, -d]
	return [at + Vector3(0, 0, 2.8), Vector3.FORWARD]

# --- Going places ------------------------------------------------------------

## This level was loaded to start somewhere else than at its beginning.
func landing() -> bool:
	return _land_on >= 0 and _land_in == _level.scene_file_path

func land() -> void:
	var k := _land_on
	_land_on = -1
	await get_tree().physics_frame
	await get_tree().physics_frame
	_put(k)

## The level says so.
func reached(c: Checkpoint) -> void:
	here = _nodes.get(c, here)

## Forward goes straight there. Back (or the same one again) loads the level
## afresh, so its puzzles are unsolved again.
func jump(k: int) -> void:
	if _busy or stops.is_empty():
		return
	k = clampi(k, -1, stops.size() - 1)
	if k > here and not _level.player.dead and _level.boss == null:
		_busy = true
		await Game.fade(true, 0.07)
		_put(k)
		await get_tree().physics_frame
		await Game.fade(false, 0.12)
		_busy = false
		return
	_land_on = k
	_land_in = _level.scene_file_path
	Game.go(_land_in)

func _put(k: int) -> void:
	k = clampi(k, 0, stops.size() - 1)
	var s := stops[k]
	_clear_behind(k)
	here = k
	var p := _level.player
	p.held = false
	p.reset_to(s.at + Vector3.UP * 0.05)
	p.facing = s.face
	p.camera_rig.yaw = atan2(-s.face.x, -s.face.z)
	p.camera_rig.snap()
	if p.flame == Player.Flame.EMBER or s.goal:
		p.set_flame(Player.Flame.BLAZE if s.goal else Player.Flame.FLAME)
	p.heal(p.max_health)
	for c: Variant in _nodes:
		if _nodes[c] == k and is_instance_valid(c):
			_level._checkpoint = c
	_say(s.name)

## What you'd have done on the way: the lamps that open the last door, and
## whatever only happens once.
func _clear_behind(k: int) -> void:
	for path in _level.wing_flames:
		var f := _level.get_node_or_null(path) as PuzzleSwitch
		if f and not f.active and _behind(_area(f), k):
			if f is Candle:
				(f as Candle).light()
			else:
				f.set_active(true)
	for n in _level.find_children("*", "Node3D", true, false):
		if n is DropZone:
			for path in (n as DropZone).until:
				var w := n.get_node_or_null(path)
				if w and _behind(_area(w), k):
					(n as DropZone).over = true
		elif n is Uncoupler and _behind(_area(n), k):
			(n as Uncoupler).gone()

## Has he been through all of that part, once he's at stop `k`?
func _behind(area: String, k: int) -> bool:
	var last := -1
	for i in stops.size():
		if stops[i].area == area:
			last = i
	return last >= 0 and last < k

# --- The keys ----------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	if _pressed(event, NEXT):
		get_viewport().set_input_as_handled()
		next()
	elif get_tree().paused:
		return
	elif _pressed(event, BACK):
		get_viewport().set_input_as_handled()
		if here > 0:
			jump(here - 1)
		else:
			_land_on = -1
			Game.go(_level.scene_file_path)
	elif _pressed(event, SAFE):
		get_viewport().set_input_as_handled()
		Settings.put("safe", 1 - Settings.value("safe"))
		_say("No damage: %s" % ("on" if safe() else "off"))

func next() -> void:
	if _level.has_node("End"):
		if _level.next_scene != "":
			Game.go(_level.next_scene)
		return
	if get_tree().paused or _busy:
		return
	if _level._in_scene:
		_level.skip()
		return
	var b := _level.boss
	if b and is_instance_valid(b):
		_beat(b)
	elif here >= stops.size() - 1:
		_finish()
	else:
		jump(here + 1)

## The Conductor has two halves, so that takes two.
func _beat(b: EnemyBase) -> void:
	if b.get("mode") != Conductor.Mode.FIGHT:
		return
	var c := b as Conductor
	var much := b.hp - b.max_hp / 2 if c and not c.burning else b.hp + 1
	b.take_hit(maxi(much, 1), Vector3.ZERO, 0.0, false)

func _finish() -> void:
	var g := _level.get_node(_level.goal) as PuzzleSwitch
	if _level.finished or g.active:
		return
	if g is Candle:
		(g as Candle).light()
	elif g.has_method("use"):
		g.call("use", _level.player)
	else:
		g.set_active(true)

# --- What it says ------------------------------------------------------------

func _say(words: String) -> void:
	_big.text = words
	_show_left = 6.0

func _process(delta: float) -> void:
	var there := not get_tree().paused and not _level._in_scene
	visible = there and (_show_left > 0.0 or safe())
	if not there:
		return
	_show_left -= delta / maxf(Engine.time_scale, 0.01)
	var fresh := _show_left > 0.0
	_big.visible = fresh
	_big.modulate.a = clampf(_show_left, 0.0, 1.0)
	_small.modulate.a = 0.85
	_small.offset_top = 88.0 if fresh else 44.0
	_small.text = "%d of %d     N next     B back     H no damage: %s" % [maxi(here + 1, 0), stops.size(), "on" if safe() else "off"] if fresh else "No damage (H)"
