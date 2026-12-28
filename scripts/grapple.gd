class_name Grapple
extends Node3D
## The grappling gun: an iron hook on a rope, and a winch strong enough for a
## bridge. The Player owns one; he can use it once `have` is on
## (Game.has("grapple"), or anywhere in the test arena).
##
## Attack, held down:  swing from what it bites into. Let go to fly on.
##                     Handles, levers, ropes and bridges it pulls instead,
##                     and an enemy is dragged over to him.
## Heavy:              pulls him all the way there. At a wall that's up onto the roof.
##
## Things it can grab are in the group "hookable" and have
##     func hook_point() -> Vector3
##     func hook_size() -> float            how big it is
##     func wants_hook() -> bool            should the aim snap to it?
##     func hook_kind() -> String           "swing", "pull" or "yank" (if missing: "yank")
##     func on_yank(p: Player, way: Vector3)      a "yank": one good tug
##     func on_pull(p: Player, delta) -> bool     a "pull": every tick he hauls. true: done
##     func on_slack()                            he let go before it was
##     func hook_reach() -> float                 from how far (if missing: RING_REACH)
## In a level with `hook_anywhere` on, it bites into walls and roofs too.

signal switched(out: bool)

enum { IDLE, FLY, SWING, ZIP, TUG, FOE, TOW, BACK }

## How far the hook goes: into walls, and to the rings, handles and enemies.
const REACH := 48.0
const RING_REACH := 66.0
const FOE_REACH := 34.0
## How fast it flies out.
const THROW := 170.0

## Swinging. Pull down, how hard he can steer, how fast the winch shortens the
## rope, and the fastest he gets.
const SWING_PULL := 34.0
const SWING_STEER := 27.0
const REEL := 13.0
const SWING_TOP := 35.0
## What he gets on top of his speed when he lets go, and how much lighter he is
## for a moment after.
const LET_GO_UP := 5.5
const LET_GO_AHEAD := 1.06
const FLOAT := 1.3
const FLOAT_PULL := 0.62
## Being hauled in.
const ZIP_START := 34.0
const ZIP_TOP := 62.0

var have := false
## Not to be seen yet: it's still on its way to him.
var hidden := false
## In his hand right now.
var out := false
var state := IDLE
## Counts down while he holds the arm out after firing.
var hold := 0.0
## Which way he's pointing it.
var aim := Vector3.FORWARD
## Seconds since he last fired.
var since := 9.0
## What it would grab right now, for the HUD: an enemy, a thing in the group
## "hookable", or just a spot on a wall.
var target: EnemyBase
var mark: Node3D
var spot := Vector3.ZERO
var has_spot := false
## Counts down after letting go: he drops slower.
var floating := 0.0
## 0..1: how much he's hanging from it.
var hang := 0.0
## A cutscene is running it, see stage().
var staged := false
## Which way he faces on the rope. Swinging back he keeps looking ahead.
var ahead := Vector3.FORWARD
## Being hauled in: how much of the way is behind him (0..1), seconds in, seconds to go.
var zip_done := 0.5
var zip_in := 0.3
var zip_left := 9.0

var _p: Player
var _queued := ""
var _queue_left := 0.0
var _swap_wait := 0.0
## What the hook is on its way to, or stuck in.
var _thing: Node3D
var _foe: EnemyBase
var _at := Vector3.ZERO
var _want := ""
var _fly := 0.0
var _fly_time := 0.1
var _t := 0.0
## Swinging: what he really turns around, how long the rope is and should be.
var _pivot := Vector3.ZERO
var _ring := false
var _len := 10.0
var _goal := 10.0
var _taut := false
var _fix := Vector3.ZERO
var _speed := 0.0
var _goal_spot := Vector3.ZERO
var _land := Vector3.ZERO
var _stuck := 0.0
var _cart: TowCart
var _zip_far := 1.0
var _look_wait := 0

var _model: Node3D
var _look: ToonLook
var _drum: Node3D
var _hook: Node3D
var _hook_home := Transform3D.IDENTITY
var _muzzle: Node3D
var _head := Vector3.ZERO
var _from := Vector3.ZERO
var _rope: Array[MultiMeshInstance3D] = []
var _wave := 0.0
var _reel: AudioStreamPlayer

const LINKS := 30

func setup(p: Player) -> void:
	_p = p
	_model = (load("res://models/grapple.glb") as PackedScene).instantiate()
	add_child(_model)
	_look = paint(_model)
	_drum = _model.find_child("Drum")
	_hook = _model.find_child("Hook")
	_hook_home = _hook.transform
	_muzzle = _model.find_child("Muzzle")
	_make_rope()
	_reel = Sfx.make_loop("reel_loop", self, -60.0)
	visible = false

## For cutscenes, with `staged` on: hook at `to`, doing `what`. While it's flying
## `k` says how far it's got.
func stage(to: Vector3, what: int, k := 1.0) -> void:
	state = what
	zip_done = 0.5
	zip_in = 0.3
	zip_left = 9.0
	_at = to
	_fly = k
	hold = 0.3
	aim = (to - _body()).normalized()
	if what == IDLE:
		_stow()

## Its own paints: the game's palette with brass in it.
static func paint(model: Node3D) -> ToonLook:
	var l := ToonLook.new(model, 100.0)
	l.set_param("palette", load("res://models/textures/palette_gun.png"))
	return l

func muzzle() -> Vector3:
	return _muzzle.global_position

func is_ready() -> bool:
	return state == IDLE or state == BACK

## Eyes on the target, not on where he's sliding.
func recoiling() -> bool:
	return state == TUG or state == FOE or state == TOW or (hold > 0.0 and state == FLY)

func swinging() -> bool:
	return state == SWING

func zipping() -> bool:
	return state == ZIP

## It decides how he moves this tick.
func moves_him() -> bool:
	return state == SWING or state == ZIP or (state in [TUG, FOE, TOW] and _p.is_on_floor())

## Where he is in the swing. x goes once round for there and back: 0 is the bottom
## going ahead, a quarter turn the front end, half a turn the bottom coming back,
## minus a quarter the back end. y is how big the swing is: 0.5 goes 60 degrees up.
func swing_beat() -> Vector2:
	var arm := (_body() - _pivot).normalized()
	var a := atan2(arm.dot(ahead), -arm.y)
	var v := _p.velocity - _fix
	var along := v.dot(ahead * cos(a) + Vector3.UP * sin(a))
	var high := sin(a * 0.5)
	var fast := along / (2.0 * sqrt(SWING_PULL * maxf(_len, 4.0)))
	return Vector2(atan2(high, fast), minf(Vector2(high, fast).length(), 1.0))

## From him to where the hook is.
func rope_way() -> Vector3:
	return (_head - _p.global_position - Vector3.UP).normalized()

# --- Switching ---------------------------------------------------------------

func swap() -> void:
	if not have or _swap_wait > 0.0 or _p.held or _p.balance.falling or _p.balance.down > 0.0:
		return
	if _p.attack != "":
		var a: Dictionary = Player.ATTACKS[_p.attack]
		if a.has("slam") or a.has("rush"):
			return
	draw_it(not out)

func draw_it(on: bool) -> void:
	if on == out:
		return
	out = on
	_swap_wait = 0.12
	_queued = ""
	if not on:
		let_go(false)
	hold = 0.0
	_p.attack = ""
	_p.chain = ""
	_p._queued = ""
	_p._combo_window = 0.0
	_p.visual.kick_stretch(1.6)
	Sfx.play("gun_cock" if out else "shink", -5.0 if out else -9.0, 0.9 if out else 1.25)
	switched.emit(out)

## Start over: wound up, and put away.
func reset() -> void:
	_end()
	state = IDLE
	_stow()
	_queued = ""
	hold = 0.0
	hang = 0.0
	floating = 0.0

# --- Every tick --------------------------------------------------------------

## `button`: "" or "L" (attack) or "R" (heavy), the moment it's pressed.
func update(button: String, delta: float) -> void:
	# Back against a wall the camera is right behind his ear: only the crosshair then.
	visible = have and not hidden and not _p.camera_rig.too_close
	since += delta
	_swap_wait = maxf(_swap_wait - delta, 0.0)
	hold = maxf(hold - delta, 0.0)
	_queue_left -= delta
	if _vault > 0.0:
		_vault -= delta
		if _p.is_on_floor() or _p.dead or state in [SWING, ZIP]:
			_vault = 0.0
		else:
			_p.velocity.x = _over.x
			_p.velocity.z = _over.z
	floating = maxf(floating - delta, 0.0) if not _p.is_on_floor() else 0.0
	hang = move_toward(hang, 1.0 if state == SWING or state == ZIP else 0.0, 7.0 * delta)
	_reel.volume_db = move_toward(_reel.volume_db, -9.0 if state in [ZIP, TUG, FOE, TOW] else -60.0, 400.0 * delta)
	if _reel.volume_db > -55.0 and not _reel.playing:
		_reel.play()
	elif _reel.volume_db <= -55.0 and _reel.playing:
		_reel.stop()
	if not have:
		return
	if staged:
		_move_hook(delta)
		return
	if _p.held or _p.dead or _p.walk or _p.balance.falling:
		if state != IDLE and state != BACK:
			let_go(false)
		target = null
		mark = null
		has_spot = false
		_move_hook(delta)
		return
	if out:
		_look_wait -= 1
		if _look_wait <= 0:
			_look_wait = 2
			_find()
	else:
		target = null
		mark = null
		has_spot = false
	if button != "":
		_queued = button
		_queue_left = 0.25
	if _queued != "" and _swap_wait <= 0.0:
		if is_ready() or (_queued == "R" and state == SWING):
			var b := _queued
			_queued = ""
			_find()
			fire(b)
		elif _queue_left <= 0.0:
			_queued = ""
	_move_hook(delta)
	_drive(delta)

## Is he still holding on?
func _holding() -> bool:
	return Input.is_action_pressed("heavy") if _want == "R" else (Input.is_action_pressed("attack") or Input.is_action_pressed("shoot"))

# --- Where it would go -------------------------------------------------------

func _body() -> Vector3:
	return _p.global_position + Vector3.UP * 1.1

func _find() -> void:
	var from := _body()
	target = _pick_foe(from)
	mark = _pick_thing(from) if _p.locked_on == null else null
	if mark and target:
		# Both in sight: whichever is nearer the middle of the view.
		if _off(mark.call("hook_point")) < _off(target.aim_point()) * 1.2:
			target = null
		else:
			mark = null
	has_spot = false
	if target:
		spot = target.aim_point()
	elif mark:
		spot = mark.call("hook_point")
	else:
		_pick_wall(from)
	if state == IDLE and hold <= 0.0:
		aim = ((spot if target or mark or has_spot else from - _p.camera_rig.camera.global_basis.z * 20.0) - from).normalized()

func _pick_foe(from: Vector3) -> EnemyBase:
	if _p.locked_on and is_instance_valid(_p.locked_on):
		return _p.locked_on
	var best: EnemyBase = null
	var best_score := INF
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if e.dead or e.doomed or not e.visible:
			continue
		var far := from.distance_to(e.aim_point())
		if far > FOE_REACH:
			continue
		var off := _off(e.aim_point())
		if off > lerpf(0.30, 0.09, clampf((far - 3.0) / 14.0, 0.0, 1.0)) + atan2(e.body_radius, far):
			continue
		var score := off * 24.0 + far * 0.3
		if score < best_score and _clear(from, e.aim_point(), e):
			best_score = score
			best = e
	return best

## How far from the middle of the view, in radians.
func _off(at: Vector3) -> float:
	var cam := _p.camera_rig.camera
	return (-cam.global_basis.z).angle_to(at - cam.global_position)

func _pick_thing(from: Vector3) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for n: Node3D in get_tree().get_nodes_in_group("hookable"):
		if not n.is_visible_in_tree() or not n.call("wants_hook"):
			continue
		var at: Vector3 = n.call("hook_point")
		var far := from.distance_to(at)
		var most: float = n.call("hook_reach") if n.has_method("hook_reach") else RING_REACH
		if far > most or far < 2.5:
			continue
		var off := _off(at)
		var size: float = n.call("hook_size")
		# Rings to swing from it finds by itself while he's flying.
		var loose := _kind(n) == "swing" and not _p.is_on_floor()
		var straight := off < 0.085 + atan2(size, far)
		if not straight:
			# Up ahead and well above him, or it's no good for swinging.
			var flat := Vector2(at.x - from.x, at.z - from.z).length()
			if not loose or off > 0.70 or at.y < from.y + 2.5 or flat < 7.0:
				continue
		var score := off + (absf(far - 24.0) * 0.014 if loose else 0.0)
		if score < best_score and _clear(from, at, n, size):
			best = n
			best_score = score
	return best

static func _kind(n: Node3D) -> String:
	return n.call("hook_kind") if n.has_method("hook_kind") else "yank"

## Nothing in between?
func _clear(from: Vector3, at: Vector3, n: Node, size := 0.5) -> bool:
	# Handles behind bars it can reach. Swinging there would be no good.
	var hit := _ray(from, at, 1 if not n is EnemyBase and n.is_in_group("hookable") and _kind(n) != "swing" else 1 | 8)
	if hit.is_empty() or n == hit.collider or n.is_ancestor_of(hit.collider):
		return true
	return (hit.position as Vector3).distance_to(at) < size * 0.9 and not hit.collider is ClearWall

func _ray(a: Vector3, b: Vector3, mask := 1) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask, [_p.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)

## Does it hold in just any wall, here?
func _anywhere() -> bool:
	var l := get_tree().current_scene
	if not (l and "hook_anywhere" in l and l.hook_anywhere):
		return false
	for z: Node in get_tree().get_nodes_in_group("rings_only"):
		if (z as RingsOnly).holds(_p.global_position):
			return false
	return true

func _bites(hit: Dictionary) -> bool:
	return not hit.is_empty() and not hit.collider is ClearWall and not (hit.collider as Node).is_in_group("no_hook")

## A spot on a wall to swing from. Where he looks if that's up high; else it
## finds a good one ahead by itself: to the front, well above him, not too far.
func _pick_wall(from: Vector3) -> void:
	if not _anywhere():
		return
	var cam := _p.camera_rig.camera
	var way := -cam.global_basis.z
	var start := cam.global_position + way * maxf(way.dot(from - cam.global_position), 0.0)
	var hit := _ray(start, start + way * REACH, 1 | 8)
	if _bites(hit) and hit.position.y > from.y + 5.0 and _clear(from, hit.position, hit.collider):
		spot = hit.position
		has_spot = true
		return
	var ahead := Vector3(way.x, 0, way.z).normalized()
	var v := Vector3(_p.velocity.x, 0, _p.velocity.z)
	if v.length() > 9.0:
		ahead = (ahead * 1.5 + v.normalized()).normalized()
	var best := INF
	for turn: float in [0.0, 0.22, -0.22, 0.46, -0.46, 0.75, -0.75, 1.05, -1.05]:
		for up: float in [0.95, 0.72, 0.52]:
			var d := ahead.rotated(Vector3.UP, turn) * cos(up) + Vector3.UP * sin(up)
			var h := _ray(from, from + d * REACH, 1 | 8)
			if not _bites(h) or h.position.y < from.y + 5.0:
				continue
			var far := from.distance_to(h.position)
			# Straight over a wall he's right next to is no use.
			var score := absf(turn) * 1.1 + absf(up - 0.78) * 0.9 + absf(far - 27.0) * 0.035 + (1.0 if far < 9.0 else 0.0)
			if score < best:
				best = score
				spot = h.position
				has_spot = true

## Where heavy would take him: [goal, how he gets there]. A wall with a roof not
## far above: up over the edge.
func _zip_spot() -> Array:
	var from := _body()
	if target:
		return [target.aim_point(), "foe"]
	if mark:
		return [spot, "ring"]
	if not _anywhere():
		return []
	var cam := _p.camera_rig.camera
	var way := -cam.global_basis.z
	var start := cam.global_position + way * maxf(way.dot(from - cam.global_position), 0.0)
	var hit := _ray(start, start + way * REACH * 1.15, 1 | 8)
	if not _bites(hit) or not _clear(from, hit.position, hit.collider):
		return [spot, "wall"] if has_spot else []
	var n: Vector3 = hit.normal
	if n.y > 0.6:
		return [hit.position, "floor"] if from.distance_to(hit.position) > 4.0 else []
	var inside: Vector3 = hit.position - Vector3(n.x, 0, n.z).normalized() * 0.7
	var top := _ray(inside + Vector3.UP * 13.0, inside, 1 | 8)
	if _bites(top) and top.normal.y > 0.7 and _ray(inside + Vector3.UP * 13.0, inside + Vector3.UP * 13.1).is_empty():
		return [Vector3(hit.position.x, top.position.y, hit.position.z), "edge", n]
	return [hit.position, "wall", n]

# --- Firing ------------------------------------------------------------------

func fire(button: String) -> void:
	_end()
	_want = button
	_thing = null
	_foe = null
	_land = Vector3.ZERO
	var goal := []
	if button == "R":
		goal = _zip_spot()
	elif target:
		goal = [spot, "foe"]
	elif mark:
		goal = [spot, "thing"]
	elif has_spot:
		goal = [spot, "wall"]
	since = 0.0
	hold = 0.45
	_from = muzzle()
	var from := _body()
	var way := (((goal[0] as Vector3) if not goal.is_empty() else from - _p.camera_rig.camera.global_basis.z * REACH * 0.6) - from)
	aim = way.normalized()
	_ring = false
	if goal.is_empty():
		# Nothing there: out it goes, and back.
		_want = ""
		_at = from + aim * minf(way.length(), REACH * 0.6)
		var wall := _ray(from, _at)
		_clang = not wall.is_empty()
		if _clang:
			_at = wall.position
		for z: Node in get_tree().get_nodes_in_group("rings_only"):
			if (z as RingsOnly).holds(_p.global_position):
				(z as RingsOnly).missed()
	else:
		_at = goal[0]
		match goal[1] as String:
			"foe": _foe = target
			"thing", "ring": _thing = mark
		_ring = _thing != null
		if goal.size() > 2:
			_land = goal[2]
		_goal_spot = _at
		if goal[1] == "edge":
			_goal_spot = _at + _land * 0.55 + Vector3.UP * 1.9
		elif goal[1] == "wall" and _land != Vector3.ZERO:
			_goal_spot = _at + _land * 0.8
		elif goal[1] == "floor":
			_goal_spot = _at + Vector3.UP * 1.2
		_edge = goal[1] == "edge"
	_fly = 0.0
	_fly_time = maxf(_from.distance_to(_at) / THROW, 0.06)
	state = FLY
	_t = 0.0
	_wave = 1.0
	if _p.is_on_floor() or absf(aim.x) + absf(aim.z) > 0.2:
		_p.facing = Vector3(aim.x, 0, aim.z).normalized()
	_p.visual.hold_gun(self, 1.0)
	Sfx.play("hook_fire", -1.0, 1.0, 0.05)
	FX.star(muzzle() + aim * 0.2, 0.7, FX.WHITE, FX.GOLD, 0.1)
	FX.burst(muzzle() + aim * 0.3, FX.SMOKE.lightened(0.2), 4, 2.4, 0.22, FX.Shape.PUFF, 1.0)
	_p.camera_rig.punch(3.0)
	_p.visual.kick_stretch(-2.0)

var _edge := false
var _clang := false
## Counts down while he goes over the edge of a roof, and which way.
var _vault := 0.0
var _over := Vector3.ZERO

## Where the thing it's after has got to by now.
func _track() -> void:
	if _foe:
		if is_instance_valid(_foe) and not _foe.dead:
			_at = _foe.aim_point()
		else:
			_foe = null
			if state != FLY:
				_come_back()
	elif _thing:
		if is_instance_valid(_thing) and _thing.is_visible_in_tree():
			_at = _thing.call("hook_point")
		else:
			_thing = null

func _drive(delta: float) -> void:
	_t += delta
	match state:
		FLY:
			_track()
			hold = maxf(hold, 0.2)
			_fly += delta / _fly_time
			if _fly >= 1.0:
				_bite()
		SWING:
			if not _holding():
				let_go(true)
		TUG:
			_haul(delta)
		FOE:
			_drag(delta)
		TOW:
			_tow(delta)
		BACK:
			_fly += delta / _fly_time
			if _fly >= 1.0:
				state = IDLE
				_stow()
				Sfx.play("hook_back", -9.0, 1.0, 0.05)
				_p.visual.kick_stretch(-0.8)

func _bite() -> void:
	if _want == "":
		if _clang:
			# Steel. It won't bite in that.
			Sfx.play_at("clang", _at, 2.0, 1.5)
			FX.sparks(_at, -aim, FX.GOLD, 12, 10.0, 60.0)
			FX.star(_at, 0.7, FX.WHITE, FX.GOLD, 0.1)
		else:
			Sfx.play("gun_click", -8.0)
		_come_back()
		return
	_t = 0.0
	_wave = 0.5
	var way := (_at - _body()).normalized()
	Sfx.play_at("hook_bite", _at, 6.0, 1.0)
	Sfx.play("hook_bite", -13.0, 1.0)
	FX.star(_at, 1.1, FX.WHITE, FX.GOLD, 0.14)
	FX.sparks(_at, -way, FX.GOLD, 14, 12.0, 55.0)
	if _foe:
		_start_foe()
		return
	if _want == "R":
		_start_zip()
		return
	if _thing and _kind(_thing) != "swing":
		state = TUG
		_speed = 0.0
		return
	for c: TowCart in get_tree().get_nodes_in_group("tow"):
		if c.carries(_p):
			_cart = c
			state = TOW
			return
	if not _holding():
		_come_back()
		return
	if _ring and _at.y < _body().y + 2.0:
		# Too low to swing from.
		_goal_spot = _at
		_start_zip()
		return
	_start_swing()

func _come_back() -> void:
	_end()
	state = BACK
	_from = _head
	_fly = 0.0
	_fly_time = clampf(_head.distance_to(muzzle()) / (THROW * 1.1), 0.08, 0.32)
	_wave = 0.7

## Whatever was going on is over.
func _end() -> void:
	if state == TUG and is_instance_valid(_thing) and _thing.has_method("on_slack"):
		_thing.call("on_slack")
	_cart = null
	_fix = Vector3.ZERO

func _stow() -> void:
	_hook.top_level = false
	_hook.transform = _hook_home
	_hook.reset_physics_interpolation()

## Lets go of the rope. `fly`: with a last shove, out of a swing.
func let_go(fly: bool) -> void:
	if state == IDLE or state == BACK:
		return
	var was := state
	if was == SWING:
		_p.velocity -= _fix
	_come_back()
	if was != SWING or not fly:
		return
	var v := _p.velocity
	var flat := Vector3(v.x, 0, v.z) * LET_GO_AHEAD
	_p.velocity = flat + Vector3.UP * (v.y + LET_GO_UP * clampf(0.35 + v.y / 12.0, 0.35, 1.0))
	floating = FLOAT
	_free_air()
	var fast := v.length()
	if fast > 15.0:
		_p.visual.let_go_trick(v.dot(ahead) > 0.0, v.y)
		Sfx.play("whoosh", -5.0, 1.15)
		_p.camera_rig.kick(5.0)
	_p.visual.kick_stretch(2.5)

## The double jump and the dash come back.
func _free_air() -> void:
	_p._air_jump = true
	_p._air_dash = true
	_p._coyote = 0.0
	_p._last_kick = Vector3.ZERO
	_p._spare_kick = true

# --- Swinging ----------------------------------------------------------------

func _start_swing() -> void:
	state = SWING
	var p := _p
	var v := p.velocity
	var flat := Vector3(v.x, 0, v.z)
	var wish := p.wish_dir()
	ahead = flat.normalized()
	if flat.length() < 6.0:
		ahead = wish.normalized() if wish.length() > 0.2 else Vector3(_at.x - p.global_position.x, 0, _at.z - p.global_position.z).normalized()
	if ahead == Vector3.ZERO:
		ahead = p.facing
	# Hooked into a wall off to one side he'd only swing into that wall. So he
	# turns around a spot over his own path instead, and nobody will notice.
	var to := _at - _body()
	var side := Vector3(to.x, 0, to.z)
	side -= ahead * side.dot(ahead)
	_pivot = _at - side * (0.25 if _ring else 0.85)
	_len = _pivot.distance_to(_body())
	# Short enough to stay off the ground.
	var low := 40.0
	var under := _ray(_pivot, _pivot + Vector3.DOWN * 70.0)
	for q: Vector3 in [_body(), _body() + ahead * 9.0]:
		var g := _ray(q, q + Vector3.DOWN * 40.0)
		if g and (under.is_empty() or g.position.y > under.position.y):
			under = g
	if under:
		low = maxf(_pivot.y - under.position.y - 3.0, 4.0)
	_goal = clampf(_len * 0.86, 5.0, minf(low, 38.0))
	_taut = false
	_fix = Vector3.ZERO
	if p.is_on_floor():
		# A hop, so he's hanging and not scraping along.
		p.velocity.y = 9.0
		p.velocity += ahead * 5.0
	p.surfing = false
	p._surf_time = 0.0
	p._surf_air = 0.0
	p._dash_left = 0.0
	p._wall_lock = 0.0
	p._buffer = 0.0
	p.attack = ""
	floating = 0.0
	_free_air()
	p.camera_rig.kick(4.0)
	Sfx.play("rope_creak", -12.0, 1.3)

## One tick on the rope. Called instead of running and falling.
func move(wish: Vector3, delta: float) -> void:
	if state == ZIP:
		_zip(delta)
		return
	if state != SWING:
		# Heels dug in.
		_p.velocity.x = move_toward(_p.velocity.x, 0.0, 80.0 * delta)
		_p.velocity.z = move_toward(_p.velocity.z, 0.0, 80.0 * delta)
		_p.velocity.y = -2.0
		return
	if _ring and is_instance_valid(_thing):
		var now: Vector3 = _thing.call("hook_point")
		_pivot += now - _at
		_at = now
	var v := _p.velocity - _fix
	v.y -= SWING_PULL * delta
	var arm := _body() - _pivot
	var d := maxf(arm.length(), 0.1)
	var away := arm / d
	var push := wish * SWING_STEER * delta
	v += push - away * push.dot(away)
	# Off the ground first, and quickly.
	var low := _ray(_body(), _body() + Vector3.DOWN * 3.2)
	_len = move_toward(_len, _goal, REEL * (2.8 if low and _t < 1.2 else 1.0) * delta)
	_fix = Vector3.ZERO
	if d > _len - 0.05:
		var slip := v.dot(away)
		if slip > 0.0:
			var along := v - away * slip
			if not _taut and along.length() > 1.5:
				# The fall turns into swing, all of it.
				along = along.normalized() * v.length()
			v = along
		if not _taut:
			_taut = true
			_wave = maxf(_wave, 0.35)
			_p.visual.kick_stretch(3.0)
		_fix = -away * minf((d - _len) * 13.0, 22.0)
		# A little help through the bottom. Just hanging on he keeps going to and
		# fro, about as high every time.
		var fast := v.length()
		var free := wish.length() < 0.1
		var big := swing_beat().y if free else 0.0
		if fast > 3.0 and fast < 29.0 and away.y < -0.55 and big < 0.56 and (free or wish.dot(v) > 0.0):
			v += v / fast * 13.0 * delta
		elif big > 0.62:
			v *= 1.0 - (big - 0.62) * 2.6 * delta
	v = v.limit_length(SWING_TOP)
	_p.velocity = v + _fix
	_turn(wish, v, delta)
	if _p.is_on_floor() and _t > 0.3:
		_goal = maxf(_goal - 3.0 * delta, 4.0)
	# Over the top: that's as far as it goes.
	if away.y > 0.12 and v.y < 3.0 and _t > 0.2:
		let_go(true)

## Follows the swing round corners, but coming back he doesn't spin round. Only if
## that's where you're steering him.
func _turn(wish: Vector3, v: Vector3, delta: float) -> void:
	var flat := Vector3(v.x, 0, v.z)
	var speed := flat.length()
	if speed < 4.0:
		return
	var way := flat / speed
	if way.dot(ahead) < 0.0:
		if wish.length() > 0.3 and wish.normalized().dot(way) > 0.35:
			ahead = way
			_p.visual.turn_round()
			return
		way = -way
	ahead = ahead.slerp(way, 1.0 - exp(-minf(speed * 0.5, 9.0) * delta)).normalized() if ahead.dot(way) > -0.98 else way

## Dash on the rope: a kick along the swing.
func boost() -> void:
	var v := _p.velocity - _fix
	var way := v.normalized() if v.length() > 2.0 else _p.facing
	_p.velocity = (v + way * 10.0).limit_length(SWING_TOP) + _fix

## Jump on the rope.
func jump_off() -> void:
	var off := _p.get_wall_normal() if _p.is_on_wall() else Vector3.ZERO
	let_go(true)
	_p.velocity.y = maxf(_p.velocity.y, 3.0) + 6.5
	_p.velocity += Vector3(off.x, 0, off.z) * 12.0
	Sfx.play("jump", -4.0, 1.1)
	FX.ring(_p.global_position + Vector3.UP * 0.6, 1.8, FX.GOLD, FX.EMBER, 0.3, true)

# --- Hauling himself in ------------------------------------------------------

func _start_zip() -> void:
	state = ZIP
	_speed = maxf(ZIP_START, _p.velocity.length())
	_stuck = 0.0
	_zip_far = maxf(_goal_spot.distance_to(_body()), 1.0)
	zip_done = 0.0
	zip_in = 0.0
	_p.visual.zip_off(_zip_far)
	if _ring:
		_goal_spot = _at + Vector3.DOWN * 1.2
	_p.surfing = false
	_p._surf_time = 0.0
	_p._surf_air = 0.0
	_p._dash_left = 0.0
	_p.attack = ""
	_free_air()
	_p.camera_rig.kick(9.0)
	Sfx.play("whoosh", -2.0, 0.95)
	FX.ring(_p.global_position + Vector3.UP * 0.9, 1.6, FX.WHITE, FX.EMBER, 0.24, true)
	if _p.is_on_floor():
		FX.dust(_p.global_position, 9, 6.0)
		_p.global_position.y += 0.15

func _zip(delta: float) -> void:
	if _ring and is_instance_valid(_thing):
		_at = _thing.call("hook_point")
		_goal_spot = _at + Vector3.DOWN * 1.2
	if _foe:
		_goal_spot = _at
	_speed = move_toward(_speed, ZIP_TOP, 150.0 * delta)
	var to := _goal_spot - _body()
	var far := to.length()
	zip_in += delta
	zip_done = clampf(1.0 - far / _zip_far, 0.0, 1.0)
	zip_left = maxf(far - 0.9 - (_foe.body_radius + 0.8 if _foe else 0.0), 0.0) / _speed
	if far < maxf(_speed * delta * 1.2, 0.9) + (_foe.body_radius + 0.8 if _foe else 0.0):
		_arrive()
		return
	var moved := _p.get_real_velocity().length()
	_stuck = _stuck + delta if moved < _speed * 0.3 and _t > 0.08 else 0.0
	if _stuck > 0.10 or _t > 1.6:
		_arrive()
		return
	_p.velocity = to / far * minf(_speed, far / delta)

func _arrive() -> void:
	var p := _p
	var way := (_at - _body())
	var foe := _foe
	var ring := _ring
	var land := _land
	var edge := _edge and _t < 1.6
	var dir := p.velocity.normalized()
	_come_back()
	_free_air()
	floating = 0.6
	if foe:
		# Feet first into it.
		p.velocity = -Vector3(dir.x, 0, dir.z).normalized() * 5.0 + Vector3.UP * 11.0
		foe.take_hit(3, Vector3(dir.x, 0, dir.z).normalized() * 9.0, 10.5, p.flame == Player.Flame.BLAZE)
		p.hits += 1
		p._hits_left = 1.6
		p.gain_charge()
		FX.impact(foe.aim_point(), dir, true, p.flame == Player.Flame.BLAZE)
		FX.hitstop(0.09)
		p.camera_rig.punch(8.0)
		Sfx.play_at("needle_hit", foe.global_position, 4.0, 0.7)
		draw_it(false)
	elif edge:
		p.velocity = -land * 7.5 + Vector3.UP * 8.0
		_vault = 0.4
		_over = -land * 7.5
		p.visual.flip(0.42)
		Sfx.play("wall_jump", -4.0, 1.15)
		FX.dust(_at, 6, 4.0)
	elif ring:
		# On past it, and up.
		p.velocity = Vector3(dir.x, 0, dir.z) * 15.0 + Vector3.UP * 14.0
		p.visual.flip(0.5)
		Sfx.play("wall_jump", -3.0, 1.1)
		FX.star(p.global_position + Vector3.UP, 1.1, FX.WHITE, FX.EMBER, 0.16)
	elif land != Vector3.ZERO:
		# Feet against the wall. Jump from here if you like.
		p.velocity = land * 1.5 + Vector3.UP * 5.0
		p._wall_normal = Vector3(land.x, 0, land.z).normalized()
		p._wall_time = 0.35
		Sfx.play("land", -4.0, 1.2)
		FX.dust(_at, 6, 4.0)
	else:
		p.velocity = Vector3(dir.x, 0, dir.z) * 12.0 + Vector3.UP * 3.0
	p.camera_rig.shove(way.normalized() if way.length() > 0.1 else dir, 5.0)

# --- Pulling -----------------------------------------------------------------

## A handle, a rope, a bridge.
func _haul(delta: float) -> void:
	_track()
	hold = 0.2
	if _thing == null:
		_come_back()
		return
	var way := _at - _body()
	aim = way.normalized()
	if _p.is_on_floor():
		_p.facing = Vector3(aim.x, 0, aim.z).normalized()
	if _kind(_thing) == "pull":
		if not _holding() and _t > 0.12:
			_come_back()
			return
		_speed += delta
		if fmod(_t, 0.42) < delta:
			Sfx.play("rope_creak", -5.0, 0.85 + minf(_t, 1.5) * 0.25)
			FX.dust(_p.global_position + _p.facing * 0.5, 4, 3.0)
			_p.camera_rig.shove(-aim, 1.5)
			_p.visual.kick_stretch(-1.4)
		if _thing.call("on_pull", _p, delta):
			_come_back()
	elif _t > 0.11:
		var t := _thing
		t.call("on_yank", _p, aim)
		_wave = 1.0
		_p.camera_rig.shove(-aim, 5.0)
		_p.camera_rig.punch(3.0)
		_p.visual.kick_stretch(-2.5)
		_come_back()

func _start_foe() -> void:
	if _want == "R" or _foe.is_solid() or _foe.body_radius > 1.2:
		# Too heavy: then he goes to it.
		_want = "R"
		_start_zip()
		return
	state = FOE
	_speed = 0.0
	Sfx.play("rope_creak", -6.0, 1.4)
	_foe.look.flash()

## Over here.
func _drag(delta: float) -> void:
	_track()
	hold = 0.2
	if _foe == null:
		return
	var front := _p.global_position + _p.facing * 2.1 + Vector3.UP * 0.6
	var to := front - _foe.global_position
	aim = (_at - _body()).normalized()
	if _p.is_on_floor():
		_p.facing = Vector3(aim.x, 0, aim.z).normalized()
	_speed = move_toward(_speed, 42.0, 210.0 * delta)
	_foe.stun = maxf(_foe.stun, 0.25)
	_foe.velocity = to.normalized() * _speed + Vector3.UP * 3.0
	if to.length() < 1.6 or _t > 0.9:
		var foe := _foe
		# In front of him and off its feet: needle out, all yours.
		foe.take_hit(1, _p.facing * 1.5, 13.0, false)
		_p.hits += 1
		_p._hits_left = 1.6
		_p.gain_charge()
		FX.impact(foe.aim_point(), Vector3.UP, false, false)
		FX.hitstop(0.05)
		Sfx.play_at("needle_hit", foe.global_position, 2.0, 0.85)
		_come_back()
		draw_it(false)

## He's on a cart: it goes where the hook is.
func _tow(delta: float) -> void:
	_track()
	hold = 0.2
	aim = (_at - _body()).normalized()
	if not _holding() or _cart == null or not is_instance_valid(_cart) or not _cart.carries(_p) or not _cart.tow(_at, delta):
		_come_back()

# --- The hook and its rope ---------------------------------------------------

func _move_hook(_delta: float) -> void:
	match state:
		IDLE:
			_head = muzzle()
		FLY:
			_head = muzzle().lerp(_at, clampf(_fly, 0.0, 1.0))
		BACK:
			_head = _from.lerp(muzzle(), clampf(_fly, 0.0, 1.0))
		_:
			_head = _at
	if state in [SWING, ZIP]:
		aim = (_head - _body()).normalized()
		hold = 0.15

func _make_rope() -> void:
	for q: Array in [[0.085, CityKit.INK, 0.0, true], [0.050, Color("e8b06c"), 0.35, false]]:
		var c := CylinderMesh.new()
		c.top_radius = q[0]
		c.bottom_radius = q[0]
		c.height = 1.0
		c.radial_segments = 5
		c.rings = 1
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		if q[3]:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = q[1]
			m.cull_mode = BaseMaterial3D.CULL_FRONT
			c.material = m
		else:
			c.material = CityKit.paint(q[1], q[2])
		mm.mesh = c
		mm.instance_count = LINKS
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.top_level = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 200.0
		mi.visible = false
		add_child(mi)
		_rope.append(mi)

func _process(delta: float) -> void:
	if _model == null:
		return
	var flying := state != IDLE and have
	for r in _rope:
		r.visible = flying
	if not visible and not flying:
		return
	_look.update(ToonLook.Face.NORMAL, delta)
	_wave = move_toward(_wave, 0.0, delta * (1.2 if state == FLY else 2.6))
	var a := muzzle()
	var b := _head
	if state == FLY:
		b = a.lerp(_at, clampf(_fly, 0.0, 1.0))
	elif state == BACK:
		b = _from.lerp(a, clampf(_fly, 0.0, 1.0))
	if not flying:
		return
	var line := b - a
	var far := line.length()
	var way := line / far if far > 0.05 else aim
	_drum.rotate_object_local(Vector3.RIGHT, delta * (38.0 if state in [FLY, BACK] else (22.0 if state in [ZIP, TUG, FOE, TOW] else 0.0)) * (-1.0 if state == FLY else 1.0))
	# The hook looks where it's going, and out of the wall it's in.
	_hook.top_level = true
	var side := way.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
	var up := side.cross(way).normalized()
	var big := lerpf(1.0, 2.0, clampf(far / 6.0, 0.0, 1.0))
	_hook.global_transform = Transform3D(Basis(side, up, -way).scaled(Vector3.ONE * big), b - way * 0.30 * big)
	var end := b - way * 0.30 * big
	line = end - a
	far = line.length()
	# Loose while it flies, straight as a needle under load.
	var amp := _wave * minf(far * 0.05, 1.1)
	var turns := clampf(far * 0.16, 1.5, 5.0)
	var last := a
	for i in LINKS:
		var k := float(i + 1) / LINKS
		var bulge := sin(k * PI)
		var w := k * turns * TAU - since * 34.0
		var at := a + line * k + (side * cos(w) + up * sin(w)) * amp * bulge
		var step := at - last
		var l := maxf(step.length(), 0.001)
		var y := step / l
		var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
		var t := Transform3D(Basis(x, y * (l + 0.03), x.cross(y)), (last + at) * 0.5)
		for r in _rope:
			r.multimesh.set_instance_transform(i, t)
		last = at
