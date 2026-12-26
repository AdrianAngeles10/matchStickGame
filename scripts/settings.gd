class_name Settings
extends Node
## Every option the player can change. Saved to user://settings.cfg and put to
## work the moment it changes. Game starts it, so it runs in every scene.
##   Settings.value("shake")          read one
##   Settings.put("shake", 50)        change one, and save
##   Settings.key("jump")             "Space", or "A" on a controller
##   Settings.words("Hold {dash}")    text with the right button in it

signal changed(what: String)
## Went from keys to controller, or back, or a button was changed.
signal buttons_changed

const FILE := "user://settings.cfg"

const DEFAULTS := {
	# Graphics
	"quality": 2, "window": 0, "scale": 100, "vsync": 1, "fps": 5, "aa": 1, "shadows": 2, "glow": 1, "brightness": 50, "show_fps": 0,
	# Sound. 80 is how the game is mixed; there is a little headroom above it.
	"master": 80, "music": 80, "effects": 80, "quiet_away": 1,
	# Camera
	"fov": 75, "motion": 100, "shake": 100, "lines": 100, "mouse": 50, "stick": 50, "flip_y": 0, "flip_x": 0,
	# Controller
	"rumble": 80, "deadzone": 20, "icons": 0,
	# Testing: 1 means nothing hurts him (scripts/test_tools.gd).
	"safe": 0,
}
const FPS := [30, 60, 90, 120, 144, 0]
const SHADOW_SIZE := [0, 1024, 4096, 8192]
## quality: Low, Medium, High, Ultra. (Changing one of these by hand makes it Custom.)
const PRESETS := [
	{"scale": 65, "aa": 0, "shadows": 1, "glow": 0},
	{"scale": 85, "aa": 1, "shadows": 1, "glow": 1},
	{"scale": 100, "aa": 1, "shadows": 2, "glow": 1},
	{"scale": 100, "aa": 3, "shadows": 3, "glow": 1},
]
const CUSTOM := 4

## Buttons that can be changed: [action, name].
const ACTIONS := [
	["move_forward", "Forward"], ["move_back", "Back"], ["move_left", "Left"], ["move_right", "Right"],
	["jump", "Jump"], ["dash", "Dash"], ["attack", "Attack"], ["heavy", "Heavy attack"],
	["lock_on", "Lock on"], ["shoot", "Grapple"], ["swap_weapon", "Change weapon"], ["interact", "Talk, use"], ["respawn_enemies", "Last checkpoint"],
]
const STICK_ACTIONS := ["move_forward", "move_back", "move_left", "move_right"]

## Pad buttons by number, for each kind of controller. PlayStation's four are
## drawn as shapes, see KeyCap.
const PAD_NAMES := {
	"xbox": {0: "A", 1: "B", 2: "X", 3: "Y", 4: "View", 6: "Menu", 7: "LS", 8: "RS", 9: "LB", 10: "RB", 11: "D-up", 12: "D-down", 13: "D-left", 14: "D-right"},
	"playstation": {0: "Cross", 1: "Circle", 2: "Square", 3: "Triangle", 4: "Create", 6: "Options", 7: "L3", 8: "R3", 9: "L1", 10: "R1", 11: "D-up", 12: "D-down", 13: "D-left", 14: "D-right"},
	# Same places, other letters.
	"nintendo": {0: "B", 1: "A", 2: "Y", 3: "X", 4: "-", 6: "+", 7: "LS", 8: "RS", 9: "L", 10: "R", 11: "D-up", 12: "D-down", 13: "D-left", 14: "D-right"},
}
const TRIGGERS := {"xbox": ["LT", "RT"], "playstation": ["L2", "R2"], "nintendo": ["ZL", "ZR"]}
## How the buttons are written on the walls and in messages -> what they stand for.
const SAID := [
	["Q or middle click", "{lock_on}"], ["Space, space", "{jump}, {jump}"], ["A and D", "{sides}"], ["Hold Shift", "Hold {dash}"], ["Shift!", "{dash}!"],
]

static var it: Settings

var gamepad := false
var pad_id := 0
var _now := DEFAULTS.duplicate()
var _env: Environment
var _fps_label: Label
var _save_in := -1.0
## action -> {"keys": what it had at the start}
var _stock := {}

static func start(parent: Node) -> void:
	if it:
		return
	it = Settings.new()
	it.name = "Settings"
	it.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(it)

static func value(what: String) -> int:
	return it._now[what] if it else DEFAULTS[what]

## 0..1 for the ones that are a percentage.
static func part(what: String) -> float:
	return value(what) / 100.0

static func put(what: String, v: int) -> void:
	if it == null or it._now[what] == v:
		return
	it._now[what] = v
	if what == "quality" and v < CUSTOM:
		for k in PRESETS[v]:
			it._now[k] = PRESETS[v][k]
			it._apply(k)
	elif PRESETS[0].has(what):
		it._now.quality = CUSTOM
		for i in PRESETS.size():
			if PRESETS[i].keys().all(func(k: String) -> bool: return it._now[k] == PRESETS[i][k]):
				it._now.quality = i
	it._apply(what)
	it.changed.emit(what)
	it._save_in = 0.4

func _ready() -> void:
	get_tree().node_added.connect(_on_node)
	_add_actions()
	for a in InputMap.get_actions():
		if not a.begins_with("ui_"):
			_stock[str(a)] = InputMap.action_get_events(a)
	# Godot leaves the controller's A and B out of its menus.
	for q in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new()
		e.device = -1
		e.button_index = q[1]
		if not InputMap.action_has_event(q[0], e):
			InputMap.action_add_event(q[0], e)
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_fps_label = UIStyle.label(layer, "", 26, Vector2.ZERO, UIStyle.GOLD, UIStyle.SERIF, 7)
	_fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps_label.offset_left = -170
	_fps_label.offset_right = -22
	_fps_label.offset_top = 14
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_load()
	for k in DEFAULTS:
		_apply(k)
	FX.shake_requested.connect(func(a: float) -> void:
		if a > 0.12:
			rumble(minf(a * 0.7, 1.0), minf(a * 1.3, 1.0), 0.10 + a * 0.3))
	Input.joy_connection_changed.connect(_on_pad)

# --- Saving ------------------------------------------------------------------

func _load() -> void:
	var f := ConfigFile.new()
	if f.load(FILE) != OK:
		return
	for k in DEFAULTS:
		var v: Variant = f.get_value("options", k, DEFAULTS[k])
		if v is int:
			_now[k] = v
	for a in _stock:
		for pad: bool in [false, true]:
			var said: String = f.get_value("buttons", "%s/%s" % [a, "pad" if pad else "keys"], "")
			var e := _read(said)
			if e:
				_bind(a, e, pad)
	_tidy()

func _save() -> void:
	var f := ConfigFile.new()
	for k in _now:
		if _now[k] != DEFAULTS[k]:
			f.set_value("options", k, _now[k])
	for a in _stock:
		for pad: bool in [false, true]:
			var e := event_of(a, pad)
			if _write(e) != _write(_first(_stock[a], pad)):
				f.set_value("buttons", "%s/%s" % [a, "pad" if pad else "keys"], _write(e))
	f.save(FILE)

static func _write(e: InputEvent) -> String:
	if e is InputEventKey:
		return "key %d" % (e.physical_keycode if e.physical_keycode else e.keycode)
	if e is InputEventMouseButton:
		return "mouse %d" % e.button_index
	if e is InputEventJoypadButton:
		return "pad %d" % e.button_index
	if e is InputEventJoypadMotion:
		return "axis %d %d" % [e.axis, signi(int(signf(e.axis_value)))]
	return ""

static func _read(said: String) -> InputEvent:
	var p := said.split(" ")
	if p.size() < 2 or not p[1].is_valid_int():
		return null
	var n := int(p[1])
	match p[0]:
		"key":
			var k := InputEventKey.new()
			k.physical_keycode = n as Key
			return k
		"mouse":
			var m := InputEventMouseButton.new()
			m.button_index = n as MouseButton
			return m
		"pad":
			var b := InputEventJoypadButton.new()
			b.device = -1
			b.button_index = n as JoyButton
			return b
		"axis":
			var a := InputEventJoypadMotion.new()
			a.device = -1
			a.axis = n as JoyAxis
			a.axis_value = float(p[2]) if p.size() > 2 else 1.0
			return a
	return null

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		if _save_in >= 0.0:
			_save_in = -1.0
			_save()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		if value("quiet_away"):
			AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		AudioServer.set_bus_mute(0, value("master") <= 0)

# --- Putting them to work ----------------------------------------------------

func _apply(what: String) -> void:
	var v: int = _now[what]
	var seen := DisplayServer.get_name() != "headless"
	var view := get_viewport()
	match what:
		"window":
			if seen and not Engine.is_embedded_in_editor():
				var mode: int = [DisplayServer.WINDOW_MODE_WINDOWED, DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN][v]
				var now := DisplayServer.window_get_mode()
				# A maximized window counts as a window: leave it be.
				if now != mode and not (v == 0 and now == DisplayServer.WINDOW_MODE_MAXIMIZED):
					DisplayServer.window_set_mode(mode)
		"scale":
			view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if v >= 100 else Viewport.SCALING_3D_MODE_FSR
			view.scaling_3d_scale = v / 100.0
		"vsync":
			if seen:
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v else DisplayServer.VSYNC_DISABLED)
		"fps":
			Engine.max_fps = FPS[v]
		"aa":
			view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][v]
		"shadows":
			if v > 0:
				RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZE[v], true)
			for s in get_tree().get_nodes_in_group("suns"):
				s.shadow_enabled = v > 0
		"glow", "brightness":
			_light_up(_env)
		"show_fps":
			_fps_label.visible = v > 0
		"master", "music", "effects":
			var bus := AudioServer.get_bus_index({"master": "Master", "music": "Music", "effects": "Effects"}[what])
			# Squared, so half way along sounds about half as loud.
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(pow(v / 80.0, 2.0), 0.0001)) + (Sfx.EFFECTS_VOLUME if what == "effects" else 0.0))
			AudioServer.set_bus_mute(bus, v <= 0)
			if what == "effects":
				# Same slider: the big sounds in cutscenes.
				var stage := AudioServer.get_bus_index("Stage")
				AudioServer.set_bus_volume_db(stage, AudioServer.get_bus_volume_db(bus))
				AudioServer.set_bus_mute(stage, v <= 0)
		"deadzone":
			for a in STICK_ACTIONS + ["look_left", "look_right", "look_up", "look_down"]:
				InputMap.action_set_deadzone(a, v / 100.0)
		"icons":
			buttons_changed.emit()

func _light_up(e: Environment) -> void:
	if e == null:
		return
	if not e.has_meta("glowed"):
		e.set_meta("glowed", e.glow_enabled)
	e.glow_enabled = e.get_meta("glowed") and _now.glow > 0
	var b: int = _now.brightness
	e.adjustment_enabled = b != 50
	# 0.6 at one end, 1 in the middle, 1.7 at the other.
	e.adjustment_brightness = lerpf(0.6, 1.0, b / 50.0) if b < 50 else lerpf(1.0, 1.7, (b - 50) / 50.0)

## Actions that aren't in the project settings: changing weapons, and the
## grapple button, which draws the gun and fires it in one go.
func _add_actions() -> void:
	for a in ["swap_weapon", "shoot"]:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.5)
	if InputMap.action_get_events("swap_weapon").is_empty():
		var key := InputEventKey.new()
		key.device = -1
		key.physical_keycode = KEY_F
		InputMap.action_add_event("swap_weapon", key)
		for n in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var wheel := InputEventMouseButton.new()
			wheel.device = -1
			wheel.button_index = n
			InputMap.action_add_event("swap_weapon", wheel)
	if not InputMap.action_get_events("shoot").any(func(e: InputEvent) -> bool: return not _is_pad(e)):
		var c := InputEventKey.new()
		c.device = -1
		c.physical_keycode = KEY_C
		InputMap.action_add_event("shoot", c)
		for n in [MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
			var thumb := InputEventMouseButton.new()
			thumb.device = -1
			thumb.button_index = n
			InputMap.action_add_event("shoot", thumb)
	for q in [["swap_weapon", JOY_AXIS_TRIGGER_LEFT], ["shoot", JOY_AXIS_TRIGGER_RIGHT]]:
		if InputMap.action_get_events(q[0]).any(func(e: InputEvent) -> bool: return _is_pad(e)):
			continue
		var pull := InputEventJoypadMotion.new()
		pull.device = -1
		pull.axis = q[1]
		pull.axis_value = 1.0
		InputMap.action_add_event(q[0], pull)

func _on_node(n: Node) -> void:
	if n is DirectionalLight3D and n.shadow_enabled and n.get_viewport() == get_viewport():
		n.add_to_group("suns")
		n.shadow_enabled = _now.shadows > 0

func _process(delta: float) -> void:
	# Levels swap in their own copy, so look at what is really in use.
	var w := get_viewport().world_3d
	var e: Environment = w.environment if w else null
	if e != _env:
		_env = e
		_light_up(e)
	if _fps_label.visible:
		_fps_label.text = "%d fps" % Engine.get_frames_per_second()
	if _save_in >= 0.0:
		_save_in -= delta / maxf(Engine.time_scale, 0.01)
		if _save_in < 0.0:
			_save()

# --- Keys and controllers ----------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad_id = event.device
		_switch(true)
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length() > 6.0):
		_switch(false)

func _switch(pad: bool) -> void:
	if pad != gamepad:
		gamepad = pad
		buttons_changed.emit()

func _on_pad(id: int, on: bool) -> void:
	if not on and gamepad and id == pad_id:
		_switch(false)
		# Battery died in the middle of a fight: stop the game.
		get_tree().call_group("pause_menu", "pad_lost")
	buttons_changed.emit()

static func rumble(weak: float, strong: float, seconds: float) -> void:
	if it == null or not it.gamepad or value("rumble") <= 0 or it.get_tree().paused:
		return
	var k := part("rumble")
	Input.start_joy_vibration(it.pad_id, clampf(weak * k, 0.0, 1.0), clampf(strong * k, 0.0, 1.0), seconds)

## "xbox", "playstation" or "nintendo".
static func pad_kind() -> String:
	var v := value("icons")
	if v > 0:
		return ["xbox", "playstation", "nintendo"][v - 1]
	if it == null:
		return "xbox"
	var n := Input.get_joy_name(it.pad_id).to_lower()
	for w in ["playstation", "ps3", "ps4", "ps5", "dualshock", "dualsense", "sony", "wireless controller"]:
		if w in n and not "xbox" in n:
			return "playstation"
	for w in ["nintendo", "switch", "joy-con"]:
		if w in n:
			return "nintendo"
	return "xbox"

static func _is_pad(e: InputEvent) -> bool:
	return e is InputEventJoypadButton or e is InputEventJoypadMotion

static func _first(list: Array, pad: bool) -> InputEvent:
	for e in list:
		if _is_pad(e) == pad:
			return e
	return null

## The button an action is on: the first one, if there are more.
static func event_of(action: String, pad: bool) -> InputEvent:
	# Mouse buttons before their spare keys.
	var list := InputMap.action_get_events(action)
	return _first(list, pad)

static func name_of(e: InputEvent) -> String:
	if e is InputEventKey:
		var code: int = e.physical_keycode if e.physical_keycode else e.keycode
		var seen := code
		if e.physical_keycode and DisplayServer.get_name() != "headless":
			# What's printed on that key, on this keyboard.
			seen = DisplayServer.keyboard_get_keycode_from_physical(code as Key)
		var s := OS.get_keycode_string(seen if seen else code)
		return {"Escape": "Esc", "Control": "Ctrl", "PageUp": "PgUp", "PageDown": "PgDn", "Delete": "Del"}.get(s, s)
	if e is InputEventMouseButton:
		return {1: "Left click", 2: "Right click", 3: "Middle click", 4: "Wheel up", 5: "Wheel down"}.get(e.button_index, "Mouse %d" % e.button_index)
	var kind := pad_kind()
	if e is InputEventJoypadButton:
		return PAD_NAMES[kind].get(e.button_index, "Button %d" % e.button_index)
	if e is InputEventJoypadMotion:
		if e.axis >= JOY_AXIS_TRIGGER_LEFT:
			return TRIGGERS[kind][0 if e.axis == JOY_AXIS_TRIGGER_LEFT else 1]
		return "Left stick" if e.axis <= JOY_AXIS_LEFT_Y else "Right stick"
	return "-"

## What to press, on whatever was touched last.
static func key(action: String) -> String:
	return name_of(event_of(action, it != null and it.gamepad))

## Swaps {jump} and friends for the right button. Also understands the way the
## buttons are written in the levels ("Hold Shift").
static func words(text: String) -> String:
	for q in SAID:
		text = text.replace(q[0], q[1])
	if not "{" in text:
		return text
	var pad := it != null and it.gamepad
	text = text.replace("{sides}", "Left stick" if pad else "%s and %s" % [name_of(event_of("move_left", false)), name_of(event_of("move_right", false))])
	for a in ACTIONS:
		text = text.replace("{%s}" % a[0], key(a[0]))
	return text

## Puts an action on another button. Returns the action that had it before (they
## swap), or "".
static func rebind(action: String, e: InputEvent, pad: bool) -> String:
	var old := event_of(action, pad)
	var other := ""
	for a in it._stock:
		if a == action or a in STICK_ACTIONS and pad or a.begins_with("flame_") or a in ["warp_surf", "reset_player"] or a.begins_with("look_"):
			continue
		var had := event_of(a, pad)
		if had and _write(had) == _write(e):
			other = a
			if old:
				it._bind(a, old, pad)
	it._bind(action, e, pad)
	it._tidy()
	it._save_in = 0.4
	it.buttons_changed.emit()
	return other

## Some actions have a spare button (J also attacks). It goes away when that
## button gets another job.
func _tidy() -> void:
	var taken := {}
	for a in ACTIONS:
		for pad: bool in [false, true]:
			if not (pad and a[0] in STICK_ACTIONS):
				taken[_write(event_of(a[0], pad))] = a[0]
	for a in _stock:
		for s in InputMap.action_get_events(a):
			if taken.get(_write(s), a) != a and not a.begins_with("flame_") and not a in ["warp_surf", "reset_player"]:
				InputMap.action_erase_event(a, s)

func _bind(action: String, e: InputEvent, pad: bool) -> void:
	var list := InputMap.action_get_events(action)
	var old := _first(list, pad)
	InputMap.action_erase_events(action)
	var done := false
	for x in list:
		if x == old:
			InputMap.action_add_event(action, e)
			done = true
		elif _write(x) != _write(e):
			InputMap.action_add_event(action, x)
	if not done:
		InputMap.action_add_event(action, e)

static func reset_buttons() -> void:
	for a in it._stock:
		InputMap.action_erase_events(a)
		for e in it._stock[a]:
			InputMap.action_add_event(a, e)
	it._save_in = 0.4
	it.buttons_changed.emit()

static func reset(list: Array) -> void:
	for k in list:
		put(k, DEFAULTS[k])
