class_name RoofWalk
extends Node3D
## A stretch where you have to keep your balance (scripts/balance.gd). The node
## sits in the middle of the walkway, on its surface; ahead is -Z.

## Width and length of the stretch.
@export var size := Vector2(5.2, 40.0)
## How hard the steady wind tips you.
@export var wind := 1.0
@export_group("Gusts")
## Seconds between gusts. 0: none.
@export var gust_every := 0.0
@export var gust_seconds := 1.5
@export var gust_power := 1.0
## A gust blows your flame out unless you're low behind something.
@export var snuffs := false
@export_group("Low signals")
## Seconds between bars you have to duck under. 0: none.
@export var bar_every := 0.0

const WARN := 0.95

## 0..1, how hard it's blowing right now.
var gust := 0.0
var side := 1.0
var _clock := 0.0
var _bar := 1.6
var _was := false
var _told := false
var _bare := 0.0

func holds(at: Vector3, room := 0.2) -> bool:
	var l := to_local(at)
	return absf(l.z) <= size.y * 0.5 and l.y > -0.4 and l.y < 9.0 and absf(l.x) < size.x * 0.5 + room

## Low, with something solid between you and the wind.
func sheltered(p: Player) -> bool:
	var from := p.global_position + Vector3.UP * 0.55
	var q := PhysicsRayQueryParameters3D.create(from, from - global_basis.z * 3.6, 1, [p.get_rid()])
	return p.balance.low > 0.5 and not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func warning() -> bool:
	return gust_every > 0.0 and _clock > gust_every - WARN and _clock < gust_every

func _physics_process(delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		return
	# Once he's up there it keeps him until he's well over the side.
	var here := holds(p.global_position, 6.0 if p.walk else 0.2)
	if here:
		p.walk = self
	elif p.walk == self:
		p.walk = null
		if not p.balance.falling:
			p.balance.reset()
	if not here or p.held:
		gust = move_toward(gust, 0.0, delta * 3.0)
		_clock = minf(_clock, maxf(gust_every - WARN - 0.8, 0.0))
		return
	if gust_every > 0.0:
		var before := _clock
		_clock += delta
		if before < gust_every - WARN and _clock >= gust_every - WARN:
			side = -1.0 if randf() < 0.5 else 1.0
			Sfx.play("wind_gust", -3.0)
			if not _told:
				_told = true
				get_tree().call_group("hud", "toast", "Here comes a gust. Hold {dash} to get low!", 2.6)
		var blowing := _clock >= gust_every
		gust = move_toward(gust, 1.0 if blowing else 0.0, delta * 4.5)
		if blowing:
			FX.shake(delta * 1.1)
			_bare = _bare + delta if gust > 0.6 and not sheltered(p) else 0.0
			if snuffs and _bare > 0.22 and p.flame > 0:
				p.set_flame(0)
				get_tree().call_group("hud", "toast", "The wind blew you out", 1.8)
		if _clock >= gust_every + gust_seconds:
			_clock = 0.0
	if bar_every > 0.0:
		_bar -= delta
		if _bar <= 0.0:
			_bar = bar_every
			_send_bar(p)

func _send_bar(p: Player) -> void:
	var s := Sweeper.new()
	s.box = Vector3(17, 0.7, 0.8)
	s.duck = true
	get_parent().add_child(s)
	s.global_position = Vector3(global_position.x, global_position.y + 1.85, p.global_position.z - 125.0)
	get_tree().call_group("hud", "toast", "Low signal! {dash}!", 1.4)
