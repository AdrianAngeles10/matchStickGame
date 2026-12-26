extends CanvasLayer
## Scene changes with a fade. Autoload: Game.go("res://scenes/...")

const MENU := "res://scenes/main_menu.tscn"
const LEVEL_1 := "res://scenes/level_01.tscn"
const SMOKE_BREAK := "res://scenes/smoke_break.tscn"
const LEVEL_2 := "res://scenes/level_02.tscn"
const LEVEL_3 := "res://scenes/level_03.tscn"
const LEVEL_4 := "res://scenes/level_04.tscn"
const ARENA := "res://scenes/arena.tscn"

var _black: ColorRect
var _going := false
## Set when a scene hands over to a level with its own opening shot.
var arriving := false

const PROGRESS := "user://progress.cfg"
## Things he has picked up for good, like the "grapple".
var _owned := {}

func has(what: String) -> bool:
	return _owned.get(what, false)

func give(what: String) -> void:
	if has(what):
		return
	_owned[what] = true
	var f := ConfigFile.new()
	for k in _owned:
		f.set_value("owned", k, true)
	f.save(PROGRESS)

func _load_progress() -> void:
	var f := ConfigFile.new()
	if f.load(PROGRESS) == OK and f.has_section("owned"):
		for k in f.get_section_keys("owned"):
			# It was a pistol once.
			_owned["grapple" if k == "matchlock" else k] = true

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_black = ColorRect.new()
	_black.color = Color("140d22")
	_black.modulate.a = 0.0
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_black)
	Settings.start(self)
	_load_progress()

## The fade that's running now, if any.
var fading: Tween

func fade(dark: bool, seconds := 0.25) -> void:
	if fading:
		fading.kill()
	var tw := create_tween().set_ignore_time_scale(true)
	fading = tw
	tw.tween_property(_black, "modulate:a", 1.0 if dark else 0.0, seconds)
	# Not "finished": a newer fade may have taken over, and that never says so.
	while tw.is_valid() and tw.is_running():
		await get_tree().process_frame

## `color` is what the screen fades through.
func go(scene: String, color := Color("140d22"), seconds := 0.25) -> void:
	if _going:
		return
	_going = true
	_black.color = color
	await fade(true, seconds)
	# Leftover effects belong to the old scene.
	for c in FX.get_children():
		c.queue_free()
	get_tree().paused = false
	FX.end_slowmo()
	Engine.time_scale = 1.0
	Sfx.quiet(false)
	get_tree().change_scene_to_file(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	_going = false
	fade(false, 0.4)
