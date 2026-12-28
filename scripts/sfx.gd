extends Node
## All sound effects. Replace any .wav in res://sfx/ with your own (keep the name).

const NAMES := [
	"ignite", "whoosh", "whoosh_blaze", "needle_hit", "burn_loop", "fizzle",
	"wax_squish", "moth_flutter", "sponge_squelch", "footstep1", "footstep2",
	"footstep3", "jump", "double_jump", "wall_jump", "land", "dash",
	"wind_loop", "enemy_die", "tell", "pierce", "slam", "talk", "page", "skid",
	"wax_burst", "moth_poof", "sponge_pop", "wing_flap", "gust", "screech",
	"squawk", "clang", "shink", "lock_on",
	"smoke_drag", "smoke_exhale", "flick", "drip",
	"train_loop", "train_whistle", "wind_gust", "bell", "signal_bell",
	"slag_roar", "grate_clang", "lava_loop", "flame_breath", "floor_quake", "wall_boom",
	"gun_fire", "gun_click", "gun_ram", "gun_cock", "dodge",
	"hook_fire", "hook_bite", "hook_back", "rope_creak", "reel_loop",
	"deer_stomp1", "deer_stomp2", "deer_stomp3", "deer_hoof", "deer_snort", "deer_bellow", "deer_fall",
	"door_grind", "door_bang", "scrape",
	"match_strike", "match_tick", "box_open", "box_shut",
	"phone_ring", "zap", "wire_snap", "lamp_moan", "post_step1", "post_step2", "mask_crack",
]

## Turn all sound effects up or down here (dB). Music has its own volume on
## each level's root node.
const EFFECTS_VOLUME := -4.0
## Sounds that carry a scene. They skip the squeezer, so the first knock on a door
## really is quieter than the third.
const STAGE := ["deer_stomp1", "deer_stomp2", "deer_stomp3", "deer_snort", "deer_bellow", "deer_fall", "door_grind", "door_bang", "lamp_moan"]
## The same sound can't start twice within this many seconds.
const REPEAT_GAP := 0.045

var streams := {}
var _last := {}
var _door: AudioEffectLowPassFilter
var _door_tween: Tween
var _shut := false
var _hushed := false
var _quiet := false

## Effects go through their own channel with a squeezer on it, so a flurry of
## hits stays punchy without piling up over the music.
func _mix() -> void:
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Effects")
	AudioServer.set_bus_send(bus, "Master")
	AudioServer.set_bus_volume_db(bus, EFFECTS_VOLUME)
	var squeeze := AudioEffectCompressor.new()
	squeeze.threshold = -14.0
	squeeze.ratio = 3.0
	squeeze.attack_us = 3000.0
	squeeze.gain = 3.0
	squeeze.release_ms = 140.0
	AudioServer.add_bus_effect(bus, squeeze)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	AudioServer.add_bus()
	bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Stage")
	AudioServer.set_bus_send(bus, "Master")
	AudioServer.set_bus_volume_db(bus, EFFECTS_VOLUME)
	# Music, with a door that can be shut on it.
	AudioServer.add_bus()
	bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Music")
	AudioServer.set_bus_send(bus, "Master")
	_door = AudioEffectLowPassFilter.new()
	_door.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(bus, _door)

## Music from the other side of a wall.
func muffle(on: bool) -> void:
	_shut = on
	_close_door(0.5)

## The same, a bit less, while the pause menu is up.
func hush(on: bool) -> void:
	if on != _hushed:
		_hushed = on
		_close_door(0.25)

## Nothing new, and what's still ringing stops: a cutscene is being skipped.
func quiet(on: bool) -> void:
	if on and not _quiet:
		for c in get_children():
			if c is AudioStreamPlayer or c is AudioStreamPlayer3D:
				c.queue_free()
	_quiet = on

func _close_door(seconds: float) -> void:
	if _door_tween:
		_door_tween.kill()
	var to := 520.0 if _shut else (900.0 if _hushed else 20000.0)
	_door_tween = create_tween().set_ignore_time_scale(true)
	_door_tween.tween_property(_door, "cutoff_hz", to, seconds).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT if to < _door.cutoff_hz else Tween.EASE_IN)

func _too_soon(sound: String) -> bool:
	if _quiet:
		return true
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last.get(sound, -1.0) < REPEAT_GAP:
		return true
	_last[sound] = now
	return false

func _ready() -> void:
	_mix()
	# Menu and dialogue sounds must play while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		streams[n] = load("res://sfx/%s.wav" % n)

## Non-positional sound (player actions).
func play(sound: String, volume_db := 0.0, pitch := 1.0, jitter := 0.06) -> void:
	if _too_soon(sound):
		return
	var p := AudioStreamPlayer.new()
	p.bus = &"Stage" if sound in STAGE else &"Effects"
	p.stream = streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(1.0 - jitter, 1.0 + jitter)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

## Positional sound (enemies, world).
func play_at(sound: String, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	if _too_soon(sound):
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = &"Effects"
	p.stream = streams[sound]
	p.volume_db = volume_db
	p.unit_size = 8.0
	p.pitch_scale = pitch * randf_range(0.92, 1.08)
	add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()

func _looped(sound: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = streams[sound].duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s

## A looping positional player, parented to `parent`. Starts stopped.
func make_loop_3d(sound: String, parent: Node, volume_db := 0.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = &"Effects"
	p.stream = _looped(sound)
	p.volume_db = volume_db
	p.unit_size = 6.0
	p.max_distance = 45.0
	parent.add_child(p)
	return p

func make_loop(sound: String, parent: Node, volume_db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = &"Effects"
	p.stream = _looped(sound)
	p.volume_db = volume_db
	parent.add_child(p)
	return p
