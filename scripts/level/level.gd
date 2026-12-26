class_name Level
extends Node3D
## Respawning, the three wing flames, and the ending.

@export var title := "The Unlit House"
@export var wing_flames: Array[NodePath] = []
## The words over the way to each of those, in the same order. They light up
## yellow once it's done.
@export var wing_signs: Array[NodePath] = []
## Counted out loud: "2 of 3 flames lit".
@export var wing_words := "flames lit"
@export var wings_done := "The Great Candle is waking up"
@export var goal: NodePath
## Shows up the moment the goal candle is lit. The level ends once it's beaten.
@export var boss_scene: PackedScene
@export var boss_name := "The Snuffer"
@export var boss_words := "It puts out every light"
## Blocks that disappear when the boss arrives.
@export var storm_blocks: Array[NodePath] = []

## What he's here to do. Said once, a moment after the name of the level.
@export var mission := ""

## Said on the card at the end, and where its "Next" button goes (empty: no button).
@export var end_words := "The house is lit"
@export_file("*.tscn") var next_scene := ""
## A glowing spot the camera starts on when you arrive from the last scene.
@export var arrive_at := Vector3.ZERO
## How dark the painted rooms are: 0 is bright, 1 is nearly night.
@export var dark := 0.85
## Lower than this and you've fallen out of the level.
@export var fall_y := -14.0
## Starts with him jumping onto the train (scripts/train_scene.gd).
@export var train_opening := false
## What he gets for finishing: "grapple" (scripts/gun_scene.gd). Empty: nothing.
@export var reward := ""
## Puzzles in here need the grapple: he has it, however you got to this level.
@export var gives_gun := false
## The hook holds in any wall or roof. Off: only in rings and handles.
@export var hook_anywhere := false
## Ends with the windows of the whole city coming on (`CityScene`).
@export var city_wakes := false

var boss: EnemyBase
## Keys for jumping around while testing (scripts/test_tools.gd).
var tools: TestTools

@export_group("Music")
@export var music: AudioStream
@export var music_volume := -13.0

var _song: AudioStreamPlayer
var _song_tween: Tween

var seconds := 0.0
var finished := false
## Golden matches picked up, and how many there are.
var found := 0
var hidden := 0
var _checkpoint: Checkpoint
var _lit := 0
var _busy := false
var _light := 0.0

@onready var player: Player = $Player
@onready var start: Marker3D = $PlayerStart

func _ready() -> void:
	add_to_group("level")
	_hold = SkipHold.on_scene(self, skip)
	# Its own copy, so a finished level doesn't start out in the morning next time.
	$Environment.environment = $Environment.environment.duplicate()
	_set_light(0.0)
	_set_dark(dark)
	if $Environment.environment.sky:
		$Environment.environment.sky.sky_material.set_shader_parameter("morning", 0.0)
	player.reset_to(start.global_position)
	player.facing = -start.global_basis.z
	player.camera_rig.yaw = start.global_rotation.y
	for p in wing_flames:
		(get_node(p) as PuzzleSwitch).changed.connect(_on_wing)
	for i in wing_signs.size():
		DoneSign.on_label(get_node(wing_signs[i]), get_node(wing_flames[i]))
	if not goal.is_empty():
		(get_node(goal) as PuzzleSwitch).changed.connect(_on_goal)
	player.died.connect(_on_died)
	if gives_gun:
		player.gun.have = true
	hidden = get_tree().get_nodes_in_group("gold_match").size()
	_write_words()
	if Settings.it:
		Settings.it.buttons_changed.connect(_write_words)
	if music:
		if "loop" in music:
			music.loop = true
		_song = AudioStreamPlayer.new()
		_song.stream = music
		_song.bus = &"Music"
		_song.volume_db = -40.0
		_song.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_song)
		_song.play()
		_fade_song(music_volume, 1.5)
	if TestTools.usable():
		tools = TestTools.new()
		add_child(tools)
		tools.setup(self)
	await get_tree().process_frame
	if tools and tools.landing():
		# Straight to a checkpoint: no opening, no speeches.
		Game.arriving = false
		tools.land()
		return
	if Game.arriving and arrive_at != Vector3.ZERO:
		await _arrive()
	Game.arriving = false
	if train_opening:
		await TrainScene.play(self)
	get_tree().call_group("hud", "toast", title, 3.0)
	if mission != "":
		await _pause(3.4)
		get_tree().call_group("hud", "toast", mission, 4.5)

## Words on the walls that name a button say the one you really have to press.
func _write_words() -> void:
	for w: Label3D in find_children("*", "Label3D", true, false):
		var was: String = w.get_meta("was", w.text)
		var now := Settings.words(was)
		if now != w.text:
			if not w.has_meta("was"):
				w.set_meta("was", was)
				w.set_meta("big", w.pixel_size)
			w.text = now
			# Longer words get smaller, to stay on their board.
			w.pixel_size = w.get_meta("big") * minf(1.0, float(was.length() + 1) / maxf(now.length(), 1))

## The falling ember turns out to be a lit window. The camera backs away from
## it, over the whole yard, and settles behind him.
func _arrive() -> void:
	var cam := player.camera_rig
	player.held = true
	$HUD.cutscene(true)
	var back := start.global_basis.z
	cam.film(arrive_at + back * 0.8, arrive_at, 40.0)
	await _pause(0.5)
	cam.film(arrive_at + back * 24.0 + Vector3(-7, 3, 0), arrive_at + Vector3(-9, 0, 0), 62.0, 1.5)
	await _pause(2.0)
	cam.film(player.global_position + back * 6.0 + Vector3.UP * 2.6, player.global_position + Vector3.UP * 1.8 - back * 6.0, 75.0, 2.4)
	await _pause(1.5)
	cam.stop_film(start.global_rotation.y)
	$HUD.cutscene(false)
	player.held = false

## 0 is dusk, 1 is morning. Every painted room reads it.
func _set_light(v: float) -> void:
	_light = v
	RenderingServer.global_shader_parameter_set("house_light", v)

## How dark the unlit house is. Darker while the boss is around.
const DARK := 0.85
const BOSS_DARK := 1.05

func _set_dark(v: float) -> void:
	RenderingServer.global_shader_parameter_set("house_dark", v)

func _exit_tree() -> void:
	_set_dark(DARK)

func _process(delta: float) -> void:
	if not finished:
		seconds += delta

func _physics_process(_delta: float) -> void:
	ticked.emit()
	if player.global_position.y < fall_y and not player.held:
		respawn()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("respawn_enemies") or event.is_action_pressed("reset_player"):
		respawn()

func _fade_song(volume: float, seconds_long: float) -> void:
	if _song == null:
		return
	if _song_tween:
		_song_tween.kill()
	_song_tween = create_tween()
	_song_tween.tween_property(_song, "volume_db", volume, seconds_long)

## A golden match: more health for the rest of the level.
func found_match() -> void:
	found += 1
	player.max_health += 1
	player.heal(player.max_health)
	get_tree().call_group("hud", "toast", "Golden match %d of %d. More health!" % [found, hidden], 3.0)

## A new checkpoint also patches him up.
func reach(c: Checkpoint) -> void:
	if c == _checkpoint or boss:
		return
	_checkpoint = c
	player.heal(player.max_health)
	if tools:
		tools.reached(c)

func _on_died() -> void:
	_fade_song(music_volume - 12.0, 0.6)
	DeathScreen.open(self, _retry)

## Back to the last checkpoint. In the boss fight: straight into round two.
func _retry() -> void:
	_fade_song(music_volume, 1.0)
	get_tree().call_group("fire", "queue_free")
	if boss is Foreman and boss.mode != Foreman.Mode.DEAD:
		await ForemanScene.again(self)
		return
	if boss is Conductor and boss.mode != Conductor.Mode.DEAD:
		await ConductorScene.again(self)
		return
	if boss and boss.mode != Snuffer.Mode.DEAD:
		$HUD.hide_boss()
		boss.queue_free()
		for c in get_children():
			if c is FeatherDart:
				c.queue_free()
		boss = boss_scene.instantiate() as Snuffer
		add_child(boss)
		boss.arena = Vector3((get_node(goal) as Node3D).global_position.x + 0.5, 0, (get_node(goal) as Node3D).global_position.z)
		boss.global_position = boss.arena + Vector3(-4, 1.5, 12)
		boss.visual.rotation.y = PI
		boss.beaten.connect(_boss_beaten)
		player.revive(boss.arena + Vector3(-1.5, 0.05, 24))
		player.facing = Vector3.FORWARD
		player.camera_rig.yaw = 0.0
		player.camera_rig.snap()
		$HUD.show_boss(boss, boss_name)
		await _pause(0.9)
		boss.fight()
		player._lock_onto(boss)
		return
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if not e.dead and not e.has_meta("wave"):
			e.respawn()
	var at: Vector3 = _checkpoint.global_position if _checkpoint else start.global_position
	var dir: Vector3 = _checkpoint.face if _checkpoint else -start.global_basis.z
	player.revive(at + Vector3.UP * 0.05)
	player.facing = dir
	player.camera_rig.yaw = atan2(-dir.x, -dir.z)
	player.camera_rig.snap()

func respawn() -> void:
	if _busy or finished or player.dead:
		return
	_busy = true
	await Game.fade(true, 0.15)
	var at: Vector3 = _checkpoint.global_position if _checkpoint else start.global_position
	var dir: Vector3 = _checkpoint.face if _checkpoint else -start.global_basis.z
	player.reset_to(at + Vector3.UP * 0.05)
	player.facing = dir
	player.camera_rig.yaw = atan2(-dir.x, -dir.z)
	# Come back with a usable flame, so nobody gets stuck.
	if player.flame == Player.Flame.EMBER:
		player.set_flame(Player.Flame.FLAME)
	await Game.fade(false, 0.2)
	_busy = false

func _on_wing(on: bool) -> void:
	if on:
		_lit += 1
		create_tween().tween_method(_set_light, _light, 0.14 * _lit, 1.5)
		var left := wing_flames.size() - _lit
		get_tree().call_group("hud", "toast", "%d of %d %s" % [_lit, wing_flames.size(), wing_words] if left > 0 else wings_done, 3.0)

func _on_goal(on: bool) -> void:
	if not on or finished:
		return
	if boss_scene and boss == null:
		if boss_scene.resource_path.ends_with("foreman.tscn"):
			ForemanScene.enter(self)
		else:
			_boss_arrives()
		return
	finished = true
	var train := TrainRide.find(self)
	if train:
		await _drive_off(train)
		return
	if city_wakes:
		await CityScene.wake(self)
		_show_end()
		return
	FX.shake(0.8)
	FX.ring(player.global_position, 9.0, FX.GOLD, FX.RED, 0.9)
	# Morning comes to the house.
	var env: Environment = $Environment.environment
	var tw := create_tween().set_parallel()
	tw.tween_method(_set_light, _light, 0.85, 2.5)
	if env.sky:
		tw.tween_property(env.sky.sky_material, "shader_parameter/morning", 1.0, 2.5)
	tw.tween_property(env, "fog_light_color", Color("d9b3a8"), 2.5)
	tw.tween_property(env, "ambient_light_energy", 2.4, 2.5)
	tw.tween_property($Sun, "light_energy", 1.8, 2.5)
	await _pause(1.6 if reward != "" else 2.8)
	if reward == "grapple":
		await GunScene.play(self)
	if boss is Foreman:
		await EvolveScene.play(self)
	_show_end()

## The end of the night train: he doesn't stop it, he drives it. The first gray
## of the morning comes up behind the city.
func _drive_off(train: TrainRide) -> void:
	var env: Environment = $Environment.environment
	var tw := create_tween().set_parallel()
	tw.tween_interval(4.0)
	tw.chain().tween_method(_set_light, _light, 0.10, 6.0)
	if env.sky:
		tw.tween_property(env.sky.sky_material, "shader_parameter/morning", 0.17, 6.0)
	tw.tween_property(env, "fog_light_color", Color("4a3a68"), 6.0)
	await TrainScene.drive(self, train)
	if reward == "grapple":
		await GunScene.play(self)
	_show_end()

# --- Cutscenes ---------------------------------------------------------------

## Every physics tick of this level. Cutscenes wait for this one and not for the
## engine's own: it stops with the pause menu, and it's gone with the level, so a
## scene can't run on after you've left.
signal ticked

## Set while the rest of a cutscene is being rushed through behind a black screen.
var skipping := false
## Scenes that end in their own way when they're skipped put it here.
var on_skip := Callable()
var _rushed := 0
var _in_scene := false
var _hold: SkipHold
var _old_fx := {}

func tick() -> void:
	if skipping and _rushed > 0:
		_rushed -= 1
		_push_tweens(get_physics_process_delta_time())
		return
	await ticked
	_rushed = 240 if skipping else 0

## Waits for an animation, skipping or not.
func done(tw: Tween) -> void:
	while tw.is_valid() and tw.is_running():
		await tick()

func _push_tweens(delta: float) -> void:
	for tw in get_tree().get_processed_tweens():
		if tw != Game.fading:
			tw.custom_step(delta)

## The player held the button. Goes black and plays the rest of the scene in one
## go, so everybody ends up exactly where they would have.
func skip() -> void:
	if skipping or not _in_scene:
		return
	await Game.fade(true, 0.18)
	if not _in_scene:
		Game.fade(false, 0.2)
		return
	Sfx.quiet(true)
	if on_skip.is_valid():
		on_skip.call()
		return
	_old_fx.clear()
	for c in FX.get_children():
		_old_fx[c.get_instance_id()] = true
	skipping = true

func _end_skip() -> void:
	Sfx.quiet(false)
	if not skipping:
		return
	skipping = false
	# Nobody wants thirty seconds of sparks at once.
	for c in FX.get_children():
		if not _old_fx.has(c.get_instance_id()):
			c.queue_free()
	FX.end_slowmo()
	Engine.time_scale = 1.0
	Game.fade(false, 0.35)

## The HUD calls this when a cutscene starts or ends.
func scene_changed(on: bool) -> void:
	_in_scene = on
	_end_skip()
	_hold.on = on

# --- The boss ----------------------------------------------------------------

## Waits in game time.
func _pause(seconds_left: float) -> void:
	while seconds_left > 0.0:
		await tick()
		seconds_left -= get_physics_process_delta_time()

func _boss_arrives() -> void:
	_busy = true
	var candle := get_node(goal) as Candle
	var cam := player.camera_rig
	var top := candle.global_position + Vector3.UP * candle.height
	var env: Environment = $Environment.environment
	var hud := $HUD
	candle.sealed = true
	candle.locked_words = "%s won't let it burn" % boss_name
	player.held = true
	player.locked_on = null
	player.velocity = Vector3.ZERO
	hud.cutscene(true)

	# For a moment it looks like it worked.
	var tw := create_tween().set_parallel()
	tw.tween_method(_set_light, _light, 0.55, 0.45)
	cam.film(top + Vector3(6.5, 1.0, 7.5), top + Vector3(0, 0.2, 0), 52.0)
	FX.ring(top, 5.0, FX.GOLD, FX.RED, 0.6)
	await _pause(0.75)

	# Then the wind.
	Sfx.play("gust", 5.0)
	FX.shake(0.6)
	_wind_streaks(top + Vector3(-9, 1, -3), Vector3(1, 0.05, 0.35))
	await _pause(0.4)
	candle.put_out()
	_fade_song(-50.0, 0.5)
	Sfx.play("fizzle", 3.0, 0.8)
	FX.burst(top + Vector3.UP * 0.6, FX.SMOKE, 22, 4.0, 0.5, FX.Shape.PUFF, 3.0)
	tw.kill()
	tw = create_tween().set_parallel()
	tw.tween_method(_set_light, _light, 0.0, 0.3)
	tw.tween_method(_set_dark, dark, BOSS_DARK, 0.3)
	tw.tween_property($Sun, "light_energy", 0.45, 0.4)
	tw.tween_property(env, "ambient_light_energy", env.ambient_light_energy * 0.75, 0.4)
	await _pause(0.7)

	# The small fry know when to leave.
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if not e.dead and Vector2(e.global_position.x - top.x, e.global_position.z - top.z).length() < 45.0:
			e.respawn_time = 0.0
			e.die()

	# Something big is flying around out there.
	var side := Vector3(0.64, 0, 0.77)      # from the candle toward him
	var across := Vector3(0.77, 0, -0.64)
	var stand := Vector3(top.x, candle.global_position.y, top.z) + side * 3.6
	boss = boss_scene.instantiate() as Snuffer
	add_child(boss)
	boss.arena = Vector3(candle.global_position.x + 0.5, 0, candle.global_position.z)
	boss.visible = false
	for i in 3:
		Sfx.play("wing_flap", -11.0 + i * 5.0, 0.72 + i * 0.05)
		FX.shake(0.12 + i * 0.08)
		for k in 2:
			Snuffer.loose_feather(self, top + Vector3(randf_range(-1, 4), 4.5, randf_range(-1.0, 4.0)))
		await _pause(0.42 - i * 0.04)

	# It tears around the hall with the camera right on its tail.
	await _fly_in(top, side)
	boss._play("stand", 20.0)
	Sfx.play("land", 4.0, 0.5)
	Sfx.play("clang", -4.0, 0.7)
	FX.shake(0.6)
	FX.dust(top, 18, 8.0)

	# Its back is turned. He takes the shot.
	player.global_position = stand + Vector3.UP * 0.05
	player.reset_physics_interpolation()
	player.velocity = Vector3.ZERO
	player.facing = -side
	player.visual.rotation.y = atan2(side.x, side.z)
	cam.film(top + side * 9.5 + across * 3.2 + Vector3(0, 2.0, 0), top + Vector3(0, 2.0, 0), 58.0, 5.0)
	await _pause(0.55)
	cam.film(top + side * 3.6 - across * 8.6 + Vector3(0, 0.5, 0), top + side * 1.6 + Vector3(0, 1.2, 0), 56.0)
	player.visual.play("throw")
	var ball := _fireball()
	ball.scale = Vector3.ONE * 0.05
	ball.create_tween().tween_property(ball, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("ignite", 0.0, 1.2)
	var hand := player.visual.find_child("ForeL", true, false) as Node3D
	var wait := 0.6
	while wait > 0.0:
		ball.global_position = hand.to_global(Vector3(0, -0.42, 0))
		await tick()
		wait -= get_physics_process_delta_time()
	Sfx.play("whoosh_blaze", 3.0)
	cam.film(top + side * 5.6 - across * 7.6 + Vector3(0, 1.8, 0), top + side * 1.2 + Vector3(0, 2.4, 0), 56.0, 5.0)
	var from := ball.global_position
	var target := top + side * 2.5 + Vector3.UP * 3.0
	tw = create_tween()
	tw.tween_method(func(k: float) -> void:
		ball.global_position = from.lerp(target, k) + Vector3.UP * sin(k * PI) * 0.7, 0.0, 1.0, 0.42)
	await _pause(0.17)

	# It whips around and the steel wing slams shut in front of it.
	boss._play("guard", 30.0)
	var turned := boss.visual.rotation.y
	boss.create_tween().tween_property(boss.visual, "rotation:y", turned + PI, 0.17).set_ease(Tween.EASE_OUT)
	Sfx.play("shink", 3.0, 1.2)
	Sfx.play("wing_flap", 2.0, 1.4)
	await done(tw)
	ball.queue_free()
	Sfx.play("clang", 5.0, 0.85)
	Sfx.play("slam", 1.0, 1.1)
	FX.star(target, 3.6, FX.WHITE, FX.GOLD, 0.22)
	FX.ring(target, 4.5, FX.GOLD, FX.RED, 0.4, true)
	FX.burst(target, FX.EMBER, 34, 11.0, 0.5, FX.Shape.FLAME, 2.0)
	FX.sparks(target, side + Vector3.UP * 0.4, FX.GOLD, 40, 24.0, 75.0)
	FX.shake(0.7)
	FX.hitstop(0.1)
	await _pause(0.22)

	# Right up against the smoking blades...
	var smoke := _wing_smoke()
	Sfx.play("fizzle", 2.0, 0.7)
	cam.film(top + side * 7.4 - across * 0.6 + Vector3(0, 3.2, 0), top + side * 1.0 + Vector3(0, 3.5, 0), 48.0)
	await _pause(0.75)
	# ...then the camera eases out as the wing comes slowly down.
	Sfx.play("shink", -2.0, 0.6)
	cam.film(top + side * 11.0 + across * 1.2 + Vector3(0, 2.2, 0), top + Vector3(0, 3.5, 0), 58.0, 1.4)
	await _pause(1.0)
	smoke.emitting = false
	await _pause(0.85)

	# And it lets him have it.
	boss._play("scream", 26.0)
	boss.t = 0.18
	cam.film(top + side * 7.0 + across * 1.2 + Vector3(0, 2.0, 0), top + Vector3(0, 3.7, 0), 74.0, 9.0)
	await _pause(0.26)
	Sfx.play("screech", 6.0, 0.95)
	Sfx.play("screech", 5.0, 0.6)
	Sfx.play("gust", 2.0, 0.8)
	hud.boss_title(boss_name, boss_words)
	for i in 8:
		FX.shake(0.8)
		if i % 2 == 0:
			FX.ring(boss._joint.head.global_position - side * 2.5, 9.0, FX.WHITE, FX.RED, 0.45, true)
		await _pause(0.16)
	await _pause(0.6)

	# One beat of its wings and you're off the candle.
	hud.end_title()
	boss._play("gust")
	boss.t = 0.45
	Sfx.play("gust", 5.0, 1.15)
	Sfx.play("wing_flap", 5.0, 0.8)
	FX.shake(0.8)
	for b in storm_blocks:
		var block := get_node(b) as LightBlock
		if block.on:
			FX.burst(block.global_position, FX.EMBER, 8, 5.0, 0.3, FX.Shape.FLAME, -4.0)
			block._apply(false)
	await _pause(0.25)
	player.global_position = Vector3(boss.arena.x + 1.0, player.global_position.y + 0.6, 3.6)
	player.velocity = Vector3(-1.6, 9.0, 17.0)
	player.reset_physics_interpolation()
	player.facing = Vector3.FORWARD
	boss.beaten.connect(_boss_beaten)
	# Seen from the floor: he drops out of the dark, hits the boards, and his flame goes out.
	var floor_cam := Vector3(boss.arena.x + 2.6, 1.0, 27.4)
	cam.film(floor_cam, player.global_position + Vector3.UP, 62.0)
	var falling := 0.0
	while falling < 3.0 and (falling < 0.4 or not player.is_on_floor()):
		cam.film(floor_cam, player.global_position + Vector3.UP * 0.9, 58.0, 14.0)
		await tick()
		falling += get_physics_process_delta_time()
	if skipping:
		# Nobody saw the fall, so he never fell: put him where he'd have landed.
		player.global_position = boss.arena + Vector3(-0.5, 0.05, 25)
		player.reset_physics_interpolation()
	player.velocity = Vector3.ZERO
	player.set_flame(Player.Flame.EMBER, false)
	Sfx.play("slam", 2.0, 1.1)
	Sfx.play("fizzle", 5.0, 0.75)
	FX.ring(player.global_position, 3.4, FX.BONE, FX.SMOKE, 0.4)
	FX.dust(player.global_position, 18, 8.0)
	FX.burst(player.head.global_position + Vector3.UP * 0.3, FX.SMOKE.lightened(0.15), 18, 3.0, 0.32, FX.Shape.PUFF, 4.0)
	FX.shake(0.7)
	player.visual.hurt()
	player.visual.plant()
	boss._play("fly", 9.0)
	await _pause(0.95)
	cam.stop_film(0.0)
	hud.cutscene(false)
	hud.show_boss(boss, boss_name)
	hud.toast("Your flame's out! Land hits to light it again", 3.2)
	player.held = false
	_busy = false
	if _song:
		# From the top, for the fight.
		_song.play()
	_fade_song(music_volume + 2.0, 0.3)
	boss.fight()
	if player.locked_on == null:
		player._lock_onto(boss)
	await _pause(3.4)
	if is_instance_valid(boss) and boss.mode == Snuffer.Mode.FIGHT:
		hud.toast("{lock_on}: lock on / off", 3.5)

## One and a half laps of the hall, low to high, then over his head and onto the candle.
func _fly_in(top: Vector3, side: Vector3) -> void:
	var cam := player.camera_rig
	var end := atan2(side.z, side.x)
	var pts: Array[Vector3] = []
	var laps := 11
	for i in laps:
		var k := i / float(laps - 1)
		var a := end + deg_to_rad(lerpf(-470.0, -62.0, k))
		pts.append(Vector3(top.x + cos(a) * 21.0, lerpf(5.5, top.y + 3.0, k * k), top.z + sin(a) * 21.0))
	for c in [[-32.0, 18.5, 4.5], [-9.0, 13.0, 4.2]]:
		var a: float = end + deg_to_rad(c[0])
		pts.append(top + Vector3(cos(a) * c[1], c[2], sin(a) * c[1]))
	pts.append(top + side * 6.0 + Vector3.UP * 3.0)
	pts.append(top - Vector3.UP * 0.05)
	var path := Curve3D.new()
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0
		path.add_point(pts[i], -t, t)
	var total := path.get_baked_length()
	var gone := 0.0
	var clock := 0.0
	var roll := 0.0
	var beat := 0.0
	boss.visible = true
	boss._play("swoop", 20.0)
	Sfx.play("whoosh_blaze", 5.0, 0.6)
	Sfx.play("gust", 5.0, 1.2)
	$HUD.rush = 1.0
	while gone < total - 0.05:
		var delta := get_physics_process_delta_time()
		clock += delta
		# Flat out, braking only for the landing.
		var speed := minf(58.0, 7.0 + (total - gone) * 4.2)
		gone = minf(gone + speed * delta, total)
		var at := path.sample_baked(gone, true)
		var ahead := path.sample_baked(minf(gone + 3.0, total), true)
		var way := (ahead - at) if total - gone > 3.0 else -side
		var braking := total - gone < 15.0
		boss.global_position = at - Vector3.UP * (0.0 if braking else 2.0) * clampf((total - gone - 15.0) / 10.0, 0.0, 1.0)
		boss.visual.rotation.y = lerp_angle(boss.visual.rotation.y, atan2(-way.x, -way.z), 1.0 if clock < 0.05 else 1.0 - exp(-14.0 * delta))
		# Leaning into the turn, with a full roll halfway round.
		if clock > 1.25 and roll > -TAU:
			roll = maxf(roll - delta * 11.0, -TAU)
		boss.show_roll = lerpf(boss.show_roll, 0.0 if braking else -0.75, 1.0 - exp(-7.0 * delta))
		boss.show_spin = roll
		beat -= delta
		if beat <= 0.0 and not braking:
			# A couple of hard wing beats between glides.
			var flapping: bool = boss.move == "swoop"
			boss._play("fly" if flapping else "swoop", 20.0)
			beat = 0.42 if flapping else 0.6
			if flapping:
				Sfx.play("wing_flap", 4.0, 1.15)
				Sfx.play("whoosh_blaze", 0.0, 0.8)
		if braking and boss.move != "fly":
			boss._play("fly", 16.0)
			Sfx.play("wing_flap", 5.0, 0.85)
		if fmod(clock, 0.09) < delta and not braking:
			FX.burst(boss.aim_point(), [FX.DUSK, FX.WHITE][randi() % 2], 2, 3.0, 0.16, FX.Shape.PUFF, 0.0)
		# The camera waits for it to rush past, then hangs on behind.
		var back := path.sample_baked(maxf(gone - 8.0, 12.0), true) + Vector3.UP * 1.9
		var focus := boss.aim_point().lerp(ahead + Vector3.UP, 0.25)
		if braking:
			# Swing wide for the landing instead of running into it.
			var ease_out := 1.0 - clampf((total - gone) / 15.0, 0.0, 1.0)
			back = back.lerp(top + side * 9.5 + Vector3(2.4, 2.0, -2.0), smoothstep(0.0, 1.0, ease_out))
		if gone < 4.0:
			cam.film(back, focus, 88.0)
		else:
			cam.film(back, focus, 82.0 if not braking else 64.0, 24.0)
		FX.shake(delta * 2.2)
		$HUD.rush = move_toward($HUD.rush, 0.0 if braking else 1.0, delta * 4.0)
		await tick()
	$HUD.rush = 0.0
	boss.show_roll = 0.0
	boss.show_spin = 0.0
	boss.global_position = pts[-1]
	boss.visual.rotation.y = atan2(side.x, side.z)

func _fireball() -> Node3D:
	var ball := Node3D.new()
	add_child(ball)
	ball.add_child(FX.fire(30, 0.5, 0.4, 2.5, 0.22))
	var core := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.3
	s.height = 0.6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = FX.GOLD * 1.5
	s.material = m
	core.mesh = s
	ball.add_child(core)
	var glow := OmniLight3D.new()
	glow.light_color = FX.EMBER
	glow.light_energy = 5.0
	glow.omni_range = 11.0
	ball.add_child(glow)
	return ball

## Trails up from between the scissor blades.
func _wing_smoke() -> CPUParticles3D:
	var p := FX.sprite_particles(FX.Shape.PUFF, FX.SMOKE.lightened(0.25), 44, 0.21, 1.4)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.3, 0.3, 0.9)
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0, 1.6, 0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.2
	boss._joint.wr2.add_child(p)
	p.position = Vector3(1.2, 0.0, 0.8)
	get_tree().create_timer(6.0).timeout.connect(p.queue_free)
	return p

func _wind_streaks(at: Vector3, dir: Vector3) -> void:
	for i in 3:
		var p := FX.sprite_particles(FX.Shape.PUFF, [FX.DUSK, FX.WHITE, FX.SMOKE][i], 26, 0.22, 0.9)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(1, 3, 5)
		p.direction = dir
		p.spread = 5.0
		p.gravity = Vector3.ZERO
		p.initial_velocity_min = 20.0
		p.initial_velocity_max = 34.0
		FX._one_shot(p, at)

## Its last sparks fly back up to the candle.
func _boss_beaten() -> void:
	var candle := get_node(goal) as Candle
	var top := candle.global_position + Vector3.UP * (candle.height + 0.5)
	$HUD.hide_boss()
	player.locked_on = null
	_busy = true
	await _pause(0.9)
	player.held = true
	$HUD.cutscene(true)
	var cam := player.camera_rig
	var from := boss.global_position + Vector3.UP * 2.0
	var spark := Node3D.new()
	add_child(spark)
	spark.global_position = from
	spark.add_child(FX.fire(36, 0.45, 0.6, 3.0, 0.3))
	var glow := OmniLight3D.new()
	glow.light_color = FX.EMBER
	glow.light_energy = 4.0
	glow.omni_range = 14.0
	spark.add_child(glow)
	Sfx.play("ignite", 0.0, 1.3)
	cam.film(top + Vector3(9.0, 2.0, 11.0), from, 62.0)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var mid := from.lerp(top, k)
		var out := (1.0 - k) * 7.0 * minf(k * 5.0, 1.0)
		spark.global_position = Vector3(top.x, mid.y, top.z).lerp(mid, 1.0 - minf(k * 5.0, 1.0)) + Vector3(cos(k * 11.0), 0, sin(k * 11.0)) * out
		cam.film(top + Vector3(9.0, 2.0, 11.0), spark.global_position, 62.0, 12.0), 0.0, 1.0, 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await done(tw)
	spark.queue_free()
	FX.shake(0.8)
	FX.ring(top, 9.0, FX.GOLD, FX.RED, 0.9)
	cam.film(top + Vector3(10.0, 3.5, 13.0), top, 64.0, 2.0)
	candle.sealed = false
	create_tween().tween_method(_set_dark, BOSS_DARK, dark, 1.5)
	candle.light()

func _show_end() -> void:
	scene_changed(false)
	get_tree().paused = true
	get_tree().call_group("hud", "hide")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	layer.name = "End"
	layer.layer = 18
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var mid := Control.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	layer.add_child(mid)
	var cloth := UIStyle.patch(mid, Rect2(-330, -210, 660, 400), 71, true)
	cloth.fill = Color("261839")
	var rows := [[end_words, 66, 44, UIStyle.GOLD], ["Your time: %d:%02d" % [int(seconds) / 60, int(seconds) % 60], 42, 146, UIStyle.BONE]]
	if hidden > 0:
		rows[1][2] = 132
		rows.append(["Golden matches: %d of %d" % [found, hidden], 38, 186, UIStyle.GOLD if found == hidden else UIStyle.BONE])
	for row in rows:
		var l := UIStyle.label(cloth, row[0], row[1], Vector2(0, row[2]), row[3])
		l.size.x = 660
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var three := next_scene != ""
	var x := 32.0 if three else 60.0
	var w := 186.0 if three else 250.0
	if three:
		var next := ClothButton.make(cloth, "Next", Rect2(x, 252, w, 82), 74)
		next.pressed.connect(func() -> void: Game.go(next_scene))
		next.grab_focus.call_deferred()
		x += 205.0
	var again := ClothButton.make(cloth, "Again" if three else "Play again", Rect2(x, 252, w, 82), 72)
	again.pressed.connect(func() -> void: Game.go(scene_file_path))
	var menu := ClothButton.make(cloth, "Menu" if three else "Main menu", Rect2(x + (205.0 if three else 290.0), 252, w, 82), 73)
	menu.pressed.connect(func() -> void: Game.go(Game.MENU))
	if not three:
		menu.grab_focus.call_deferred()
