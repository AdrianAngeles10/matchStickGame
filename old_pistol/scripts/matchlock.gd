class_name Matchlock
extends Node3D
## The pistol. One shot, then it has to be loaded again. The blast throws
## whatever is in front of it, and throws him the other way just as hard, so it
## doubles as a way to get around. The Player owns one; he can use it once
## `have` is on (Game.has("matchlock"), or anywhere in the test arena).

signal switched(out: bool)

## Seconds to load it. On his hip it goes on, slower.
const RELOAD := 1.5
const HOLSTERED := 0.6
## How far it reaches. Up to CLOSE everything in the cone gets the full blast.
const RANGE := 34.0
## Bullseyes, ropes, lamps and the like it hits from much further away.
const MARK_RANGE := 80.0
const CLOSE := 6.0
const DAMAGE_CLOSE := 6
const DAMAGE_FAR := 3
## How hard it throws them, up close and at the far end, and how high.
const KNOCK_CLOSE := 17.0
const KNOCK_FAR := 9.0
const LAUNCH := 10.5
## How hard it throws him: standing, and in the air.
const KICK := 13.0
const KICK_AIR := 21.0
## Shooting the floor. Once per trip off the ground.
const BLAST_UP := 22.0
const BLAST_RADIUS := 3.6

var have := false
## Not to be seen yet: it's still on its way to him.
var hidden := false
## In his hand right now.
var out := false
## 0..1. 1 is loaded.
var loaded := 1.0
## Counts down while he holds the arm out after a shot.
var hold := 0.0
## Which way he's pointing it.
var aim := Vector3.FORWARD
## Seconds since the last shot.
var since := 9.0
## What it would hit right now, for the HUD.
var target: EnemyBase
## Or the piece of a puzzle: something in the group "shootable". Those have
##     func shot_center() -> Vector3
##     func shot_radius() -> float          how big it is
##     func wants_shot() -> bool            should the aim snap to it?
##     func on_shot(p: Player, way: Vector3) -> void
## and steel plates also   func bounce(way: Vector3) -> Vector3
var mark: Node3D
var spot := Vector3.ZERO

var _p: Player
var _queued := ""
var _queue_left := 0.0
var _blast_used := false
var _swap_wait := 0.0
var _rams := 0
var _cocked := true
var _model: Node3D
var _look: ToonLook
var _hammer: Node3D
var _match: Node3D
var _striker: Node3D
var _rod: Node3D
var _muzzle: Node3D
var _rod_home := Vector3.ZERO
var _light: OmniLight3D

func setup(p: Player) -> void:
	_p = p
	_model = (load("res://models/matchlock.glb") as PackedScene).instantiate()
	add_child(_model)
	_look = paint(_model)
	_hammer = _model.find_child("Hammer")
	_match = _model.find_child("Match")
	_striker = _model.find_child("Striker")
	_rod = _model.find_child("Rod")
	_rod_home = _rod.position
	_muzzle = _model.find_child("Muzzle")
	_light = OmniLight3D.new()
	_light.light_color = Color("ffc060")
	_light.omni_range = 13.0
	_light.light_energy = 0.0
	_muzzle.add_child(_light)
	_make_path()
	visible = false

## The gun's own paints: the game's palette with brass in it.
static func paint(model: Node3D) -> ToonLook:
	var l := ToonLook.new(model, 100.0)
	l.set_param("palette", load("res://models/textures/palette_gun.png"))
	return l

## Sliding back from a shot, eyes still on the target.
func recoiling() -> bool:
	return hold > 0.0 or (out and since < 1.3 and _p.wish_dir().length() < 0.1)

func is_ready() -> bool:
	return loaded >= 1.0

func muzzle() -> Vector3:
	return _muzzle.global_position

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
	_swap_wait = 0.16
	hold = 0.0
	_queued = ""
	_p.attack = ""
	_p.chain = ""
	_p._queued = ""
	_p._combo_window = 0.0
	_p.visual.kick_stretch(1.6)
	if out:
		Sfx.play("gun_cock", -5.0, 0.9)
	else:
		Sfx.play("shink", -9.0, 1.25)
	switched.emit(out)

## Start over: full, and put away.
func reset() -> void:
	loaded = 1.0
	_queued = ""
	_blast_used = false
	hold = 0.0

# --- Every tick --------------------------------------------------------------

## `button`: "" or "L" (shoot ahead) or "R" (shoot the floor).
func update(button: String, delta: float) -> void:
	# Back against a wall the camera is right behind his ear: only the crosshair then.
	visible = have and not hidden and not _p.camera_rig.too_close
	since += delta
	_swap_wait = maxf(_swap_wait - delta, 0.0)
	hold = maxf(hold - delta, 0.0)
	_queue_left -= delta
	if _p.is_on_floor():
		_blast_used = false
	if not have:
		return
	_load(delta)
	if not out or _p.held:
		target = null
		mark = null
		_path.visible = false
		return
	_find_aim()
	_show_path()
	if button != "":
		_queued = button
		# Pressed a moment too early still counts.
		_queue_left = 0.22
	if _queued == "" or _swap_wait > 0.0:
		return
	if is_ready():
		var b := _queued
		_queued = ""
		if b == "R" and _blast_used:
			b = "L"
		shoot(b == "R")
	elif _queue_left <= 0.0:
		_queued = ""
		Sfx.play("gun_click", -6.0)

func _load(delta: float) -> void:
	if loaded >= 1.0:
		return
	var before := loaded
	loaded = minf(loaded + delta / RELOAD * (1.0 if out else HOLSTERED), 1.0)
	if out:
		for at: float in [0.36, 0.60]:
			if before < at and loaded >= at:
				Sfx.play("gun_ram", -5.0, 0.95 if at < 0.5 else 1.08)
				_p.visual.kick_stretch(-1.2)
	if before < 0.74 and loaded >= 0.74 and out:
		# A new match in its teeth.
		FX.star(_match.global_position + Vector3.UP * 0.05, 0.35, FX.WHITE, FX.GOLD, 0.12)
	if loaded >= 1.0:
		Sfx.play("gun_cock", -3.0 if out else -12.0, 1.0 if out else 1.2)

## Where a shot would go: what he's locked onto, else whoever is closest to the
## middle of the view, else straight down the middle.
func _find_aim() -> void:
	var from := _p.global_position + Vector3.UP * 1.15
	target = _pick(from)
	mark = _pick_mark(from) if _p.locked_on == null else null
	if mark and target:
		# Both in sight: whichever is nearer the middle of the view.
		if _off(mark.call("shot_center")) < _off(target.aim_point()) * 0.8:
			target = null
		else:
			mark = null
	if target:
		spot = target.aim_point()
	elif mark:
		spot = mark.call("shot_center")
	else:
		var cam := _p.camera_rig.camera
		var way := -cam.global_basis.z
		var start := cam.global_position + way * maxf(way.dot(from - cam.global_position), 0.0)
		var hit := _ray(start, start + way * RANGE)
		spot = hit.position if hit else start + way * RANGE
		if spot.distance_to(from) < 1.2:
			spot = from + way * 4.0
	if hold <= 0.0:
		aim = (spot - from).normalized()

func _pick(from: Vector3) -> EnemyBase:
	if _p.locked_on and is_instance_valid(_p.locked_on):
		return _p.locked_on
	var cam := _p.camera_rig.camera
	var best: EnemyBase = null
	var best_score := INF
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if e.dead or e.doomed or not e.visible:
			continue
		var to := e.aim_point() - from
		var far := to.length()
		if far > RANGE:
			continue
		# Close by it doesn't need to be aimed well.
		# Left and right matters. Too high or too low it sorts out by itself.
		var c := cam.global_basis.inverse() * (e.aim_point() - cam.global_position)
		var off := Vector2(atan2(c.x, -c.z), atan2(c.y, Vector2(c.x, c.z).length()) * 0.4).length()
		var give := lerpf(0.55, 0.16, clampf((far - 3.0) / 12.0, 0.0, 1.0)) + atan2(e.body_radius, far) * 0.5
		if off > give:
			continue
		var score := off * 24.0 + far * 0.5
		if score < best_score and _ray(from, e.aim_point(), e).is_empty():
			best_score = score
			best = e
	return best

## How far from the middle of the view, in radians.
func _off(at: Vector3) -> float:
	var cam := _p.camera_rig.camera
	return (-cam.global_basis.z).angle_to(at - cam.global_position)

func _pick_mark(from: Vector3) -> Node3D:
	var best: Node3D = null
	var best_off := INF
	for n: Node3D in get_tree().get_nodes_in_group("shootable"):
		if not n.is_visible_in_tree() or not n.call("wants_shot"):
			continue
		var at: Vector3 = n.call("shot_center")
		var far := from.distance_to(at)
		if far > MARK_RANGE:
			continue
		var off := _off(at)
		var size: float = n.call("shot_radius")
		if off > 0.055 + atan2(size, far) or off > best_off:
			continue
		var hit := _ray(from, at)
		if hit and not (n == hit.collider or n.is_ancestor_of(hit.collider)) and (hit.position as Vector3).distance_to(at) > size * 0.8:
			continue
		best = n
		best_off = off
	return best

## Whose piece is this? Climbs up from what a ray ran into.
func _thing(n: Node) -> Node3D:
	while n and not n is Level:
		if n.is_in_group("shootable"):
			return n as Node3D
		n = n.get_parent()
	return null

## Where a shot goes from here, bouncing off steel plates: [points, what it ends
## on, the last ray].
func trace(from: Vector3, way: Vector3) -> Array:
	var points := PackedVector3Array([from])
	var at := from
	for i in 9:
		var hit := _ray(at, at + way * MARK_RANGE)
		if hit.is_empty():
			points.append(at + way * MARK_RANGE)
			return [points, null, {}]
		var thing := _thing(hit.collider as Node)
		if thing == null or not thing.has_method("bounce"):
			points.append(hit.position)
			return [points, thing, hit]
		var next: Vector3 = thing.call("bounce", way)
		var mid: Vector3 = thing.call("shot_center")
		points.append(mid)
		if next == Vector3.ZERO:
			return [points, null, hit]
		at = mid + next * 0.5
		way = next
	return [points, null, {}]

## Dots along the way a shot would bounce.
var _path := MultiMeshInstance3D.new()
var _path_t := 0.0

func _make_path() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := SphereMesh.new()
	s.radius = 0.09
	s.height = 0.18
	s.radial_segments = 6
	s.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ffd766")
	s.material = m
	mm.mesh = s
	mm.instance_count = 90
	_path.multimesh = mm
	_path.top_level = true
	_path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_path.visible = false
	add_child(_path)

func _show_path() -> void:
	_path.visible = mark != null and mark.has_method("bounce")
	if not _path.visible:
		return
	_path.global_transform = Transform3D.IDENTITY
	_path_t = fmod(_path_t + get_physics_process_delta_time() * 3.0, 1.0)
	var from := _p.global_position + Vector3.UP * 1.15
	var points: PackedVector3Array = trace(from, (spot - from).normalized())[0]
	var n := 0
	for i in points.size() - 1:
		var long := points[i].distance_to(points[i + 1])
		var d := _path_t
		while d < long and n < 90:
			_path.multimesh.set_instance_transform(n, Transform3D(Basis.IDENTITY, points[i].move_toward(points[i + 1], d)))
			n += 1
			d += 1.0
	_path.multimesh.visible_instance_count = n

func _ray(a: Vector3, b: Vector3, skip: CollisionObject3D = null) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1, [_p.get_rid()] if skip == null else [_p.get_rid(), skip.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)

# --- The shot ----------------------------------------------------------------

func shoot(at_floor := false) -> void:
	loaded = 0.0
	since = 0.0
	hold = 0.42
	var from := _p.global_position + Vector3.UP * 1.15
	if at_floor:
		var ahead := _p.wish_dir()
		if ahead.length() < 0.1:
			ahead = _p.facing
		aim = (Vector3.DOWN - ahead.normalized() * 0.42).normalized()
	else:
		aim = (spot - from).normalized()
		var flat := Vector3(aim.x, 0, aim.z)
		if flat.length() > 0.15:
			_p.facing = flat.normalized()
	_p.visual.hold_gun(self, 1.0)
	_bang()
	if at_floor:
		_blast_floor(from)
	else:
		_blast_ahead(from)
	_kick(at_floor)

func _blast_ahead(from: Vector3) -> void:
	var hot := _p.flame == Player.Flame.BLAZE
	var hit: Array[EnemyBase] = []
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if e.dead:
			continue
		var to := e.spot_near(from) + Vector3.UP * 0.7 - from
		var near := to.length() < CLOSE + e.body_radius and (to.length() < 1.6 or aim.angle_to(to) < 0.55)
		if (e == target or near) and (e == target or _ray(from, e.aim_point(), e).is_empty()):
			hit.append(e)
	for e in hit:
		var to := e.aim_point() - from
		var far := clampf((to.length() - CLOSE) / 16.0, 0.0, 1.0)
		var dir := Vector3(to.x, 0, to.z).normalized() if Vector2(to.x, to.z).length() > 0.2 else _p.facing
		_hurt(e, roundi(lerpf(DAMAGE_CLOSE, DAMAGE_FAR, far)), dir * lerpf(KNOCK_CLOSE, KNOCK_FAR, far), lerpf(LAUNCH, 8.5, far), hot, dir)
	# Levers, bells and wax walls: from about as far as a good lunge.
	_p._already_hit.clear()
	_p._hit_objects(CLOSE, 50.0)
	var end := spot
	if target == null or not hit.has(target):
		var way := trace(from, aim)
		var points: PackedVector3Array = way[0]
		var wall: Dictionary = way[2]
		var thing: Node3D = mark if mark and not mark.has_method("bounce") else way[1]
		for i in points.size() - 2:
			_streak(points[i] if i > 0 else muzzle(), points[i + 1])
			FX.sparks(points[i + 1], points[i] - points[i + 1], FX.GOLD, 14, 14.0, 50.0)
			Sfx.play_at("clang", points[i + 1], 2.0, 1.7 + i * 0.1)
		end = points[-1] if thing == null or thing != mark else spot
		if thing and thing.has_method("on_shot"):
			thing.call("on_shot", _p, aim)
			FX.star(end, 1.2, FX.WHITE, FX.GOLD, 0.16)
		elif wall and end.distance_to(from) < RANGE * 1.6:
			FX.star(end + wall.normal * 0.1, 1.1, FX.WHITE, FX.GOLD, 0.16)
			FX.sparks(end + wall.normal * 0.1, wall.normal, FX.GOLD, 16, 15.0, 60.0)
			FX.burst(end + wall.normal * 0.2, FX.SMOKE, 7, 4.0, 0.28, FX.Shape.PUFF, 1.0)
		if points.size() > 2:
			_streak(points[-2], end)
			return
	_streak(muzzle(), end)

func _blast_floor(from: Vector3) -> void:
	_blast_used = true
	var hit := _ray(from, from + Vector3.DOWN * 7.0)
	var ground: Vector3 = hit.position if hit else from + Vector3.DOWN * 3.0
	if hit and from.y - ground.y < 5.0:
		FX.slam(ground, BLAST_RADIUS, false)
		FX.scorch(ground, 1.1, 3.0)
		for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
			var to := e.spot_near(ground) - ground
			var side := Vector3(to.x, 0, to.z)
			if e.dead or side.length() > BLAST_RADIUS + e.body_radius or absf(to.y) > 2.4 or not _p.can_reach(e):
				continue
			var dir := side.normalized() if side.length() > 0.1 else _p.facing
			_hurt(e, 3, dir * 13.0, 12.0, _p.flame == Player.Flame.BLAZE, dir)
	_streak(muzzle(), ground)

func _hurt(e: EnemyBase, damage: int, knock: Vector3, up: float, hot: bool, dir: Vector3) -> void:
	e.take_hit(damage, knock, up, hot)
	_p.hits += 1
	_p._hits_left = 1.6
	_p.gain_charge()
	Sfx.play_at("needle_hit", e.global_position, 4.0, 0.7)
	FX.impact(e.aim_point() - dir * e.body_radius * 0.5, dir + Vector3.UP * 0.4, true, hot)
	FX.hitstop(0.10)

## He goes the other way.
func _kick(at_floor: bool) -> void:
	var p := _p
	p._dash_left = 0.0
	p.skid = 0.0
	for c: RecoilCart in get_tree().get_nodes_in_group("recoil"):
		if not at_floor and c.carries(p):
			# The cart takes the kick.
			c.push(-aim)
			p.camera_rig.punch(6.0)
			p.camera_rig.shove(-aim, 8.0)
			p.visual.kick_stretch(-3.5)
			return
	for r: PointsRide in get_tree().get_nodes_in_group("steady"):
		if not at_floor and r.running and r.rides(p):
			# Sitting tight in a moving cart.
			p.camera_rig.punch(6.0)
			p.camera_rig.shove(-aim, 8.0)
			p.visual.kick_stretch(-3.5)
			return
	if p.surfing:
		p.velocity -= aim * 7.0
	elif at_floor:
		var ahead := Vector3(-aim.x, 0, -aim.z).normalized()
		var going := maxf(Vector3(p.velocity.x, 0, p.velocity.z).dot(ahead), 0.0)
		var run := ahead * maxf(going, 7.0)
		var up := BLAST_UP * (0.62 if p.walk else 1.0)
		p.velocity = Vector3(run.x, maxf(up, p.velocity.y), run.z)
		p.visual.flip(0.5)
	elif p.walk:
		# Up on the train it nearly has him over.
		p.velocity = -Vector3(aim.x, 0, aim.z) * 9.0 + Vector3.UP * 4.0
		p.balance.speed += 1.6 if randf() < 0.5 else -1.6
	elif p.is_on_floor():
		p.velocity = -Vector3(aim.x, 0, aim.z).normalized() * KICK + Vector3.UP * (5.0 + maxf(-aim.y, 0.0) * 7.0)
	else:
		p.velocity = p.velocity * 0.25 - aim * KICK_AIR + Vector3.UP * 3.0
		# Aimed down it's a jump, and he only gets one of those off the ground.
		if p.velocity.y > 9.0:
			if _blast_used:
				p.velocity.y = 4.0
			_blast_used = true
	if not p.walk and not p.surfing:
		# For a moment there's no steering against it.
		p._wall_lock = maxf(p._wall_lock, 0.12 if at_floor else 0.24)
		p._buffer = 0.0
		p._coyote = 0.0
	p.camera_rig.punch(9.0)
	p.camera_rig.kick(5.0)
	p.camera_rig.shove(-aim, 13.0)
	p.visual.kick_stretch(4.0 if at_floor else -3.5)

func _bang() -> void:
	var at := muzzle()
	Sfx.play("gun_fire", 3.0, 1.0, 0.04)
	FX.shake(0.62)
	FX.star(at + aim * 0.25, 1.5, FX.WHITE, FX.GOLD, 0.13)
	FX.star(at + aim * 0.7, 1.0, FX.GOLD, FX.RED, 0.18)
	FX.ring(at + aim * 0.3, 1.5, FX.WHITE, FX.EMBER, 0.22, true)
	FX.sparks(at, aim, FX.GOLD, 26, 26.0, 20.0)
	for i in 5:
		FX.burst(at + aim * (0.2 + i * 0.32), FX.EMBER if i < 3 else FX.GOLD, 3, 3.0, 0.34 - i * 0.04, FX.Shape.FLAME, 2.0)
	# Old powder: a lot of smoke, and it hangs around.
	FX.burst(at + aim * 0.5, FX.SMOKE.lightened(0.22), 11, 2.6, 0.42, FX.Shape.PUFF, 1.5)
	FX.burst(at + aim * 1.2, FX.SMOKE.lightened(0.10), 8, 4.0, 0.34, FX.Shape.PUFF, 1.0)
	FX.burst(_match.global_position, FX.EMBER, 5, 3.0, 0.14, FX.Shape.FLAME, 3.0)
	_light.light_energy = 9.0
	_light.create_tween().tween_property(_light, "light_energy", 0.0, 0.14)
	_look.flash(0.6)

## The line it draws through the air.
func _streak(from: Vector3, to: Vector3) -> void:
	var way := to - from
	if way.length() < 0.5:
		return
	for q in [[0.075, FX.EMBER, 0.20], [0.034, FX.WHITE, 0.13]]:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.height = way.length()
		c.bottom_radius = q[0]
		c.top_radius = q[0] * 0.25
		c.radial_segments = 6
		c.rings = 1
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = (q[1] as Color) * 1.6
		c.material = m
		mi.mesh = c
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		FX.add_child(mi)
		var y := way.normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
		mi.global_transform = Transform3D(Basis(x, y, x.cross(y)), from + way * 0.5)
		var tw := mi.create_tween()
		tw.tween_property(mi, "scale", Vector3(0.02, 1.0, 0.02), q[2]).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(mi.queue_free)

# --- Its moving parts --------------------------------------------------------

func _process(delta: float) -> void:
	if not visible:
		return
	_look.update(ToonLook.Face.NORMAL, delta)
	# Hammer: falls on the shot, comes back up with the new match.
	var back := smoothstep(0.80, 0.97, loaded)
	_hammer.rotation.x = lerpf(-0.10, 0.42, back)
	var open := (1.0 - smoothstep(0.70, 0.84, loaded)) if loaded < 1.0 else 0.0
	_striker.rotation.x = -0.75 * open
	var fresh := smoothstep(0.72, 0.80, loaded)
	_match.visible = fresh > 0.01
	_match.scale = Vector3.ONE * maxf(fresh * (1.0 + sin(fresh * PI) * 0.6), 0.01)
	# Ramrod: out from under the barrel, round, and down it twice.
	var on := out and loaded > 0.16 and loaded < 0.70
	var pump := ram()
	if on:
		var lift := smoothstep(0.16, 0.26, loaded) * (1.0 - smoothstep(0.62, 0.70, loaded))
		var axis := _model.find_child("Muzzle").position as Vector3
		_rod.position = _rod_home.lerp(Vector3(0, axis.y, axis.z + 0.42 - pump * 0.40), lift)
	else:
		_rod.position = _rod.position.lerp(_rod_home, 1.0 - exp(-20.0 * delta))

## 0 out, 1 all the way out of the barrel. Two strokes while loading.
func ram() -> float:
	if loaded >= 1.0 or loaded < 0.16 or loaded > 0.70:
		return 0.0
	return 0.5 + 0.5 * cos((loaded - 0.24) / 0.24 * TAU)
