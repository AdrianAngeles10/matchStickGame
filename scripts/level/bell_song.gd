class_name BellSong
extends PuzzleSwitch
## The bells play a tune, you play it back. Each song in the list is one round.

@export var bells: Array[NodePath] = []
## Each round as bell numbers, counted from 0: "021".
@export var songs: PackedStringArray = ["021", "13204"]
## Starts once you're this close.
@export var reach := 9.0
@export var pace := 0.48

var showing := false
var round_now := 0
var _list: Array[Bell] = []
var _at := 0
var _begun := false
var _idle := 0.0

func _ready() -> void:
	for b in bells:
		var n := get_node(b) as Bell
		n.song = self
		_list.append(n)

func rung(b: Bell) -> void:
	if active:
		return
	_idle = 0.0
	var want := int(songs[round_now][_at])
	if _list[want] == b:
		_at += 1
		if _at < songs[round_now].length():
			return
		round_now += 1
		_at = 0
		if round_now >= songs.size():
			await get_tree().create_timer(0.35, false).timeout
			for x in _list:
				x.ring()
			set_active(true)
			get_tree().call_group("hud", "toast", "Dinner is served", 2.0)
			return
		get_tree().call_group("hud", "toast", "Once more", 1.4)
		_show(1.0)
	else:
		_at = 0
		Sfx.play("clang", -4.0, 0.6)
		get_tree().call_group("hud", "toast", "Wrong note. Listen again", 1.8)
		_show(0.9)

func _show(wait: float) -> void:
	showing = true
	await get_tree().create_timer(wait, false).timeout
	for c in songs[round_now]:
		_list[int(c)].ring()
		await get_tree().create_timer(pace, false).timeout
	showing = false
	_idle = 0.0

func _physics_process(delta: float) -> void:
	if active or showing:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.global_position.distance_to(global_position) > reach:
		return
	if not _begun:
		_begun = true
		_show(0.4)
		return
	# Stuck? They play it again.
	_idle += delta
	if _idle > 7.0:
		_at = 0
		_show(0.0)
