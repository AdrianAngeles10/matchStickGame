class_name ShotGallery
extends PuzzleSwitch
## The shooting gallery in the toy department. Pull its lever: bullseyes pop up,
## one at a time, and moths you'd better leave alone. The pistol needs a second
## and a half to load, so wait for the right one.

@export var targets: Array[NodePath] = []
## The ones not to hit, same places in `script_` as letters: a, b, c.
@export var decoys: Array[NodePath] = []
@export var start: NodePath
## What pops up, turn by turn. Numbers are bullseyes, letters are moths.
@export var turns: PackedStringArray = ["0", "2a", "1b", "3ab", "0c", "4ac"]
@export var up_seconds := 2.6
@export var need := 5

var score := 0
var running := false
var _list: Array[ShotTarget] = []
var _bad: Array[ShotTarget] = []

func _ready() -> void:
	for p in targets:
		_list.append(get_node(p) as ShotTarget)
	for p in decoys:
		_bad.append(get_node(p) as ShotTarget)
	for t in _list:
		_lay(t, true, 0.0)
		t.struck.connect(func(x: ShotTarget) -> void:
			if running:
				score += 1
				CityKit.toast(self, "%d" % score, 0.9)
				_lay(x, true, 0.15))
	for t in _bad:
		_lay(t, true, 0.0)
		t.struck.connect(func(x: ShotTarget) -> void:
			if running:
				score -= 1
				CityKit.toast(self, "Not the moths!", 1.2)
				Sfx.play("moth_poof", 2.0)
				_lay(x, true, 0.15))
	(get_node(start) as PuzzleSwitch).changed.connect(func(_on: bool) -> void:
		if not running and not active:
			_play())

## Lies flat behind the counter, or stands up.
func _lay(t: ShotTarget, flat: bool, seconds: float) -> void:
	t.down = flat
	var to := -PI * 0.5 if flat else 0.0
	if seconds <= 0.0:
		t.rotation.x = to
		t.visible = not flat
		return
	t.visible = true
	var tw := t.create_tween()
	tw.tween_property(t, "rotation:x", to, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if flat:
		tw.tween_callback(func() -> void: t.visible = false)

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout

func _play() -> void:
	running = true
	score = 0
	CityKit.toast(self, "Hit %d of %d. Leave the moths alone" % [need, turns.size()], 2.2)
	await _wait(1.6)
	for t in turns:
		var up: Array[ShotTarget] = []
		for c in t:
			up.append(_bad[c.unicode_at(0) - 97] if c >= "a" else _list[int(c)])
		Sfx.play("flick", 1.0, 0.8)
		for x in up:
			x.set_active(false)
			x._show()
			_lay(x, false, 0.18)
		await _wait(up_seconds)
		for x in up:
			if not x.down:
				_lay(x, true, 0.15)
		await _wait(0.45)
	running = false
	if score >= need:
		set_active(true)
		Sfx.play("ignite", 2.0, 1.4)
		CityKit.toast(self, "Winner!", 2.0)
	else:
		Sfx.play("clang", -3.0, 0.6)
		CityKit.toast(self, "%d of %d. Pull the lever to try again" % [maxi(score, 0), need], 2.6)
