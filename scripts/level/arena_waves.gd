@tool
class_name ArenaWaves
extends PuzzleSwitch
## A fight you get locked into. Walk in and the shutters drop; the enemies come
## in waves. Turns on once they're all beaten. Leaving (or dying) resets it.

## The room. The fight starts once you're this far inside.
@export var size := Vector3(30, 14, 30)
@export var enemies: Array[NodePath] = []
## How many of them come at a time, in order: [3, 2, 4].
@export var waves: PackedInt32Array = [3]
## Doorways to close, from this node: the middle of the floor of each one.
@export var gates: PackedVector3Array = []
@export var gate_sizes: PackedVector3Array = []
## Beat them all in this many seconds, or it starts over. 0 = no clock.
@export var time_limit := 0.0
@export var words := ""

var running := false
var wave := 0
var _list: Array[EnemyBase] = []
var _shutters: Array[AnimatableBody3D] = []
var _pause := 0.0
var _left := 0.0
var _shut := 0.0
var _again := 0.0

func _ready() -> void:
	for i in gates.size():
		var b := AnimatableBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		b.add_to_group("no_climb")
		b.position = gates[i]
		add_child(b)
		Block.build(b, gate_sizes[i], Color("a03038"), false, Vector3(0, gate_sizes[i].y * 0.5, 0))
		var side := gate_sizes[i].z > gate_sizes[i].x
		var wide := maxf(gate_sizes[i].x, gate_sizes[i].z)
		Block.dress(b, preload("res://models/works/shutter.glb"), Vector3(0.013, 0.0, 0.017), PI * 0.5 if side else 0.0, Vector3(wide / 8.0, gate_sizes[i].y / 7.0, 1))
		_shutters.append(b)
	if Engine.is_editor_hint():
		return
	for p in enemies:
		var e := get_node(p) as EnemyBase
		e.set_meta("wave", true)
		_list.append(e)
	(func() -> void:
		for e in _list: _hide(e)).call_deferred()
	_place(0.0)

func _hide(e: EnemyBase) -> void:
	e.respawn_time = 0.0
	e._respawn_left = 0.0
	e.dead = true
	e._extinguish()
	e.visible = false
	e.get_node("Shape").set_deferred("disabled", true)
	e._set_sounds(false)

func _inside(margin: float) -> bool:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.dead:
		return false
	var l := to_local(p.global_position)
	return absf(l.x) < size.x * 0.5 + margin and absf(l.z) < size.z * 0.5 + margin and l.y > -2.0 and l.y < size.y

## 0 = open (tucked into the floor), 1 = shut.
func _place(k: float) -> void:
	_shut = k
	for i in _shutters.size():
		_shutters[i].position = gates[i] + Vector3.DOWN * (gate_sizes[i].y + 0.1) * (1.0 - k)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var goal := 1.0 if running else 0.0
	if _shut != goal:
		_place(move_toward(_shut, goal, delta / 0.22))
	_again -= delta
	if active:
		return
	if not running:
		if _again <= 0.0 and _inside(-3.0):
			_begin()
		return
	if not _inside(3.0):
		_reset()
		return
	if time_limit > 0.0:
		var before := ceili(_left)
		_left -= delta
		if ceili(_left) != before:
			get_tree().call_group("hud", "toast", str(maxi(ceili(_left), 0)), 1.2)
			Sfx.play("flick", -6.0, 1.6 if _left > 5.0 else 2.1)
		if _left <= 0.0:
			_reset()
			_again = 2.5
			get_tree().call_group("hud", "toast", "Too slow. Again", 2.0)
			return
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			_send()
		return
	var from := _first(wave)
	for i in range(from, from + waves[wave]):
		if not _list[i].dead:
			return
	wave += 1
	if wave >= waves.size():
		running = false
		set_active(true)
		get_tree().call_group("hud", "toast", "Clear", 2.0)
		Sfx.play("ignite", 2.0, 1.4)
	else:
		_pause = 0.7

func _first(w: int) -> int:
	var n := 0
	for i in w:
		n += waves[i]
	return n

func _begin() -> void:
	running = true
	wave = 0
	_pause = 0.5
	_left = time_limit
	Sfx.play("slam", -2.0, 0.8)
	FX.shake(0.4)
	if words != "":
		get_tree().call_group("hud", "toast", words, 2.0)

func _send() -> void:
	var from := _first(wave)
	for i in range(from, from + waves[wave]):
		_list[i].respawn()
	Sfx.play("tell", -4.0, 0.8)

func _reset() -> void:
	running = false
	for e in _list:
		_hide(e)
