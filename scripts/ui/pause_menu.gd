class_name PauseMenu
extends CanvasLayer
## Esc / P / Start. A giant matchbox (MatchBox): the options are matches in its
## drawer, the pages are printed on the front. Everything in it works with the
## mouse, the keyboard or a controller. The main menu opens the same thing with
## only the settings in it:
##   PauseMenu.settings_only(parent, on_close)

const TABS := ["Graphics", "Sound", "Camera", "Buttons", "Controller"]
const GROUND := [["LLL", "Lunge"], ["LLR", "Down strike"], ["LR", "Rising hook"], ["R", "Pierce"], ["RR", "Backstitch"], ["RRL", "Pinwheel"]]
const AIR := [["LL", "Uppercut"], ["LLR", "Meteor"], ["R", "Plunge"]]
const LAUNCHED := [["LLL", "Running stitch"], ["LLLL", "Bobbin spin"], ["LR", "Thread through"], ["LRR", "Loop back"], ["LRL", "Bobbin spin"]]
## Held arrows repeat after this long, then this often.
const HOLD := 0.34
const AGAIN := 0.085
## Seconds to press a button when changing one.
const LISTEN := 6.0

var _only_settings := false
var _on_close: Callable

var _root: Control
var _box: MatchBox
var _mid: Control
var _menu: MenuList
var _right: Control
var _list: MenuList
var _note: Label
var _tab := 0
var _tab_bar: Control
var _pages := {}
## The places to jump to, and how far that list is scrolled.
var _jump: MenuList
var _jump_top := 0.0
var _page := ""
## The arrows are on the settings, not on the menu at the left.
var _inside := false
var _prompts: Control
var _hero: Portrait
## What's printed on the box while you're not reading anything.
var _print: Control

var _held := Vector2i.ZERO
var _wait := 0.0
## Until the stick or the keys have been let go once.
var _stale := false

var _ask: Control
var _ask_list: MenuList
var _ask_do: Callable
var _listen := {}
var _listen_left := 0.0
var _listen_box: Control
var _listen_text: Label
var _leaving := false
## What to do once it's closed.
var _after := Callable()

static func settings_only(parent: Node, on_close: Callable) -> PauseMenu:
	var m := PauseMenu.new()
	m._only_settings = true
	m._on_close = on_close
	parent.add_child(m)
	m._show(true)
	return m

func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("pause_menu")
	_build()

# --- Building ----------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_box = MatchBox.new()
	_box.gone.connect(_on_gone)
	_mid = _box.inside
	if not _only_settings:
		var in_level := get_parent() is Level
		var rows: Array[Dictionary] = [
			{"id": "resume", "text": "Resume"},
			{"id": "moves", "text": "Moves"},
			{"id": "settings", "text": "Settings"},
			{"id": "checkpoint", "text": "Last checkpoint" if in_level else "Bring enemies back"},
			{"id": "restart", "text": "Start level over" if in_level else "Reset arena"},
			{"id": "menu", "text": "Main menu"},
			{"id": "quit", "text": "Quit game"},
		]
		if in_level and TestTools.usable():
			rows.insert(3, {"id": "jump", "text": "Jump to"})
		_box.options = rows.size()
		var words := MatchList.new()
		words.box = _box
		_menu = words
		var where := _box.rows_at()
		_menu.position = where.position
		_menu.size = Vector2(where.size.x, where.size.y * rows.size())
		_menu.row_height = where.size.y
		_menu.font_size = 46
		_mid.add_child(_menu)
		_menu.rows = rows
		_menu.moved.connect(func(_id: String) -> void: _peek())
		_menu.chosen.connect(_on_menu)
		_menu.touched.connect(func() -> void: _go_in(false))

	# The front of the box: the print, the light on it, and the page on top.
	var face := BoxFace.new()
	face.shape_seed = 51
	face.position = MatchBox.FACE.position
	face.size = MatchBox.FACE.size
	face.mouse_filter = Control.MOUSE_FILTER_STOP
	_mid.add_child(face)
	if not _only_settings:
		_build_print(face)
	var sheet := _box.light_sheet()
	sheet.size = face.size
	face.add_child(sheet)
	_right = Control.new()
	_right.position = MatchBox.FACE.position + Vector2(5, 4)
	_right.size = Vector2(1070, 752)
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mid.add_child(_right)
	_build_settings()
	if not _only_settings:
		if get_parent() is Level and TestTools.usable():
			_build_jump()
		_build_moves()
		_build_status()
		_build_hero()
	_root.add_child(_box)
	_prompts = Control.new()
	_prompts.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompts.draw.connect(_draw_prompts)
	_root.add_child(_prompts)
	_build_ask()
	_build_listen()
	if Settings.it:
		Settings.it.buttons_changed.connect(func() -> void:
			for c in [_prompts, _tab_bar, _pages.get("moves")]:
				if c: c.queue_redraw()
			if visible: _cursor())
	_open_page("settings" if _only_settings else "status")

static func _center(l: Label, box: Vector2) -> void:
	l.size = box
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _new_page(id: String) -> Control:
	var c := Control.new()
	c.size = _right.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.visible = false
	_right.add_child(c)
	_pages[id] = c
	return c

func _open_page(id: String) -> void:
	if id == _page:
		return
	_page = id
	for k in _pages:
		_pages[k].visible = k == id
	if _print:
		_print.visible = id == "status"
	# Stamped on: comes down on the cardboard, and the box feels it.
	var c: Control = _pages[id]
	if not visible:
		return
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ONE * 1.07
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel().set_ignore_time_scale(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.07)
	tw.tween_property(c, "scale", Vector2.ONE, 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(_box.bump.bind(1.0))

## The right side shows what the row at the left is about.
func _peek() -> void:
	_open_page({"moves": "moves", "settings": "settings", "jump": "jump"}.get(_menu.row().id, "status"))
	if _hero:
		# He'd rather you stayed.
		_hero.face = ToonLook.Face.HURT if _menu.row().id in ["menu", "quit"] else ToonLook.Face.NORMAL
	_prompts.queue_redraw()

# --- Jump to (for testing) ---------------------------------------------------

const JUMP_TALL := 643.5
const JUMP_ROW := 49.5

func _build_jump() -> void:
	var page := _new_page("jump")
	var help := UIStyle.label(page, "Going back starts\nthat place afresh.\n\nWhile playing:\nN   next place\nB   back one\nH   no damage\n\nIn a cutscene\nN skips it.", 30, Vector2(776, 70), Color("d9c39a"))
	help.name = "Help"
	var hole := Control.new()
	hole.position = Vector2(44, 62)
	hole.size = Vector2(668, JUMP_TALL)
	hole.clip_contents = true
	page.add_child(hole)
	_jump = MenuList.new()
	_jump.row_height = JUMP_ROW
	_jump.font_size = 33
	_jump.split = 0.6
	_jump.active = false
	_jump.touched.connect(func() -> void: _go_in(true))
	_jump.chosen.connect(_on_jump)
	_jump.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_jump_scroll(_jump_top + JUMP_ROW * (3 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -3)))
	hole.add_child(_jump)

func _fill_jump() -> void:
	var tools := (get_parent() as Level).tools
	if _jump == null or tools == null:
		return
	var rows: Array[Dictionary] = [{"id": "safe", "text": "No damage", "kind": "switch"}]
	for i in tools.stops.size():
		rows.append({"id": "stop_%d" % i, "text": "%d   %s%s" % [i + 1, tools.stops[i].name, "     (you are here)" if i == tools.here else ""], "kind": "button"})
	if (get_parent() as Level).next_scene != "":
		rows.append({"id": "next_level", "text": "Next level", "kind": "button"})
	_jump.size = Vector2(668, JUMP_ROW * rows.size())
	_jump.rows = rows
	_jump.at = clampi(tools.here + 2, 1, rows.size() - 1)
	_jump._slide = _jump.at
	_jump_scroll(_jump.at * JUMP_ROW - JUMP_TALL * 0.4)

func _jump_scroll(top: float) -> void:
	# Whole rows only.
	var first := clampi(roundi(top / JUMP_ROW), 0, maxi(_jump.rows.size() - roundi(JUMP_TALL / JUMP_ROW), 0))
	_jump_top = first * JUMP_ROW
	_jump.position.y = -_jump_top
	_jump.from = first
	_jump.to = first + roundi(JUMP_TALL / JUMP_ROW) - 1
	_jump.queue_redraw()

## Keeps the picked row in sight.
func _jump_follow() -> void:
	var y := _jump.at * JUMP_ROW
	if y < _jump_top:
		_jump_scroll(y)
	elif y + JUMP_ROW > _jump_top + JUMP_TALL:
		_jump_scroll(y + JUMP_ROW - JUMP_TALL)

func _on_jump(id: String) -> void:
	var l := get_parent() as Level
	if id == "next_level":
		Game.go(l.next_scene)
	elif id.begins_with("stop_"):
		var k := int(id.trim_prefix("stop_"))
		_leave(func() -> void: l.tools.jump(k))

## The list on the right that the arrows are on.
func _side_list() -> MenuList:
	return _jump if _page == "jump" else _list

# --- Where you are -----------------------------------------------------------

## The picture on the box: rays, and him in front of them.
func _build_print(face: BoxFace) -> void:
	_print = Control.new()
	_print.position = Vector2(30, 30)
	_print.size = face.size - Vector2(60, 60)
	_print.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(_print)
	var rays := Control.new()
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.draw.connect(func() -> void:
		var mid := Vector2(728, 430)
		# Cut off at the edge by hand: the box hangs crooked, and Godot only clips straight.
		var frame := BoxFace.notched(Rect2(Vector2.ZERO, _print.size), 26.0)
		frame.remove_at(frame.size() - 1)
		for i in 14:
			var a := TAU * i / 14.0 + 0.10
			var ray := PackedVector2Array([mid, mid + Vector2.from_angle(a) * 1300.0, mid + Vector2.from_angle(a + 0.225) * 1300.0])
			for cut in Geometry2D.intersect_polygons(ray, frame):
				rays.draw_colored_polygon(cut, Color("3f1c45"))
		rays.draw_circle(mid, 292.0, Color("d18a34"))
		rays.draw_circle(mid, 282.0, Color("4d1838"))
		rays.draw_circle(mid, 262.0, Color("7d1a3c")))
	_print.add_child(rays)

func _build_status() -> void:
	var page := _new_page("status")
	var big := UIStyle.label(page, "Paused", 148, Vector2(58, 52), UIStyle.GOLD, UIStyle.BRUSH, 22)
	big.rotation = -0.05
	big.position.y += 24.0
	for q in [["Name", 58, 272.0], ["Time", 38, 350.0], ["Gold", 38, 400.0]]:
		var l := UIStyle.label(page, "", q[1], Vector2(66, q[2]), UIStyle.BONE, UIStyle.BRUSH, 12)
		l.name = q[0]
	var row := Control.new()
	row.name = "Row"
	row.position = Vector2(62, 478)
	page.add_child(row)
	UIStyle.label(page, "Keep dry. Keep away from sponges.", 28, Vector2(66, 662), Color("d9a05c"), UIStyle.BRUSH, 10)

func _fill_status() -> void:
	var page: Control = _pages.status
	var l := get_parent() as Level
	page.get_node("Name").text = l.title if l else "Test arena"
	page.get_node("Time").text = "Time  %d:%02d" % [int(l.seconds) / 60, int(l.seconds) % 60] if l else "Try things out here"
	var row := page.get_node("Row")
	for c in row.get_children():
		c.queue_free()
	page.get_node("Gold").text = "Golden matches  %d of %d" % [l.found, l.hidden] if l and l.hidden > 0 else ""
	if l:
		for i in l.hidden:
			var gap := minf(48.0, 372.0 / l.hidden)
			UIStyle.picture(row, load("res://ui/match_lit.svg" if i < l.found else "res://ui/match_unlit.svg"), Rect2(i * gap, 0, 38, 104))

## Him, on the box. Built with the menu, so the first pause doesn't stutter.
func _build_hero() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_hero = Portrait.new()
	_pages.status.add_child(_hero)
	_pages.status.move_child(_hero, 0)
	_hero.setup("matchstick", false)
	_hero.process_mode = Node.PROCESS_MODE_DISABLED
	_hero.position = Vector2(306, -96)
	_hero.size = Vector2(840, 840)

# --- Moves -------------------------------------------------------------------

func _build_moves() -> void:
	var page := _new_page("moves")
	UIStyle.label(page, "Rising hook and Uppercut\nthrow enemies up. Hit them\nagain before they land.", 28, Vector2(66, 560), Color("d9c39a"))
	var tip := UIStyle.label(page, "On a launched enemy,\nfinish with a heavy\nfor Meteor.", 28, Vector2(396, 560), Color("d9c39a"))
	UIStyle.label(page, "Dash through an attack\nat the last moment:\ntime slows down.", 28, Vector2(718, 560), Color("d9c39a"))
	page.draw.connect(func() -> void:
		var brush: Font = load(UIStyle.BRUSH)
		var pad := Settings.it != null and Settings.it.gamepad
		var col := 0
		for q in [["On the ground", GROUND], ["In the air", AIR], ["On a launched enemy", LAUNCHED]]:
			var x: float = [66.0, 396.0, 718.0][col]
			if col > 0:
				page.draw_line(Vector2(x - 26, 70), Vector2(x - 27, 672), Color("7d1a3c"), 3.0, true)
			page.draw_string(brush, Vector2(x, 100), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 38, UIStyle.GOLD)
			var y := 128.0
			for entry in q[1]:
				var cx := x
				for letter: String in entry[0]:
					var e := Settings.event_of("attack" if letter == "L" else "heavy", pad)
					cx += KeyCap.paint(page, e, Vector2(cx, y + 3.0), 34.0) + 4.0
				page.draw_string(brush, Vector2(x + (150 if col == 2 else 122), y + 31), entry[1], HORIZONTAL_ALIGNMENT_LEFT, 182, 31, UIStyle.BONE)
				y += 66.0 if col != 1 else 58.0
			col += 1
		# The gun, once he has it.
		var p := get_tree().get_first_node_in_group("player") as Player
		if p and p.gun.have:
			page.draw_string(brush, Vector2(396, 354), "The grapple", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, UIStyle.GOLD)
			var at := 372.0
			for q in [["attack", "Hold: swing, pull"], ["heavy", "Fly to it"], ["swap_weapon", "Change weapon"], ["shoot", "Grapple right away"]]:
				var w := KeyCap.paint(page, Settings.event_of(q[0], pad), Vector2(396, at + 2.0), 33.0)
				page.draw_string(brush, Vector2(396 + maxf(w, 40.0) + 12.0, at + 29), q[1], HORIZONTAL_ALIGNMENT_LEFT, 234, 29, UIStyle.BONE)
				at += 44.0)
	tip.name = "Tip"

# --- Settings ----------------------------------------------------------------

func _tab_rows(i: int) -> Array[Dictionary]:
	match i:
		0:
			return [
				{"id": "quality", "text": "Quality", "kind": "choice", "options": ["Low", "Medium", "High", "Ultra", "Custom"], "custom": true, "note": "Sets the next four at once. Lower is faster."},
				{"id": "scale", "text": "Sharpness", "kind": "slider", "low": 50, "high": 100, "unit": "%", "note": "How finely the 3D picture is drawn. The best one to lower if the game runs slowly."},
				{"id": "aa", "text": "Smooth edges", "kind": "choice", "options": ["Off", "2x", "4x", "8x"], "note": "Takes the jagged steps off edges (MSAA)."},
				{"id": "shadows", "text": "Shadows", "kind": "choice", "options": ["Off", "Low", "High", "Ultra"], "note": "How crisp the shadows are."},
				{"id": "glow", "text": "Glow", "kind": "switch", "note": "The soft light around flames and lamps."},
				{"id": "brightness", "text": "Brightness", "kind": "slider", "note": "Turn it up if you can't see into the dark corners."},
				{"id": "window", "text": "Screen", "kind": "choice", "options": ["Window", "Full screen", "Exclusive"], "note": "Godot is showing the game inside the editor, so this only works in its own window." if Engine.is_embedded_in_editor() else "Exclusive can feel a touch quicker, but alt-tab is slower."},
				{"id": "vsync", "text": "V-sync", "kind": "switch", "note": "Stops the picture from tearing. Off reacts a little faster."},
				{"id": "fps", "text": "Frame limit", "kind": "choice", "options": ["30", "60", "90", "120", "144", "None"], "note": "Lower keeps a laptop cooler and quieter."},
				{"id": "show_fps", "text": "Show frame rate", "kind": "switch", "note": "A small number in the top right corner."},
				{"id": "reset", "text": "Back to normal", "kind": "reset", "note": "Puts this page back the way it was."},
			]
		1:
			return [
				{"id": "master", "text": "Everything", "kind": "slider", "note": "The volume of the whole game."},
				{"id": "music", "text": "Music", "kind": "slider", "note": "You can hear it change right now."},
				{"id": "effects", "text": "Sound effects", "kind": "slider", "note": "Hits, flames, footsteps and voices."},
				{"id": "quiet_away", "text": "Mute when you leave", "kind": "switch", "note": "Goes quiet when you alt-tab to something else."},
				{"id": "reset", "text": "Back to normal", "kind": "reset", "note": "Puts this page back the way it was."},
			]
		2:
			return [
				{"id": "fov", "text": "Field of view", "kind": "slider", "low": 60, "high": 100, "unit": "\u00b0", "note": "How much you see at once. It still widens when you go fast."},
				{"id": "motion", "text": "Camera movement", "kind": "slider", "note": "Leaning, zooming and rolling. Turn it down if it makes you queasy."},
				{"id": "shake", "text": "Screen shake", "kind": "slider", "note": "How hard the screen shakes on big hits."},
				{"id": "lines", "text": "Speed lines", "kind": "slider", "note": "The streaks at the edges when you're fast."},
				{"id": "mouse", "text": "Mouse speed", "kind": "slider", "low": 5, "high": 100, "note": "How fast the camera turns with the mouse."},
				{"id": "stick", "text": "Stick speed", "kind": "slider", "low": 5, "high": 100, "note": "How fast the camera turns with the right stick."},
				{"id": "flip_y", "text": "Flip up and down", "kind": "switch", "note": "Push up to look down."},
				{"id": "flip_x", "text": "Flip left and right", "kind": "switch", "note": "Push left to look right."},
				{"id": "reset", "text": "Back to normal", "kind": "reset", "note": "Puts this page back the way it was."},
			]
		3:
			var rows: Array[Dictionary] = []
			for a in Settings.ACTIONS:
				rows.append({"id": a[0], "text": a[1], "kind": "bind", "note": "Pick one and press the new button. Two things can't share a button, so they swap."})
			rows.append({"id": "reset", "text": "Back to normal", "kind": "reset", "note": "Every button back to how it started."})
			return rows
	return [
		{"id": "rumble", "text": "Vibration", "kind": "slider", "note": "How hard the controller shakes on hits."},
		{"id": "deadzone", "text": "Stick dead zone", "kind": "slider", "low": 5, "high": 60, "note": "Turn it up if he walks on his own when you're not touching the stick."},
		{"id": "stick", "text": "Stick speed", "kind": "slider", "low": 5, "high": 100, "note": "How fast the camera turns with the right stick."},
		{"id": "icons", "text": "Button pictures", "kind": "choice", "options": ["Automatic", "Xbox", "PlayStation", "Nintendo"], "note": "Which buttons the game shows you."},
		{"id": "reset", "text": "Back to normal", "kind": "reset", "note": "Puts this page back the way it was."},
	]

func _build_settings() -> void:
	var page := _new_page("settings")
	_tab_bar = Control.new()
	_tab_bar.position = Vector2(50, 36)
	_tab_bar.size = Vector2(970, 56)
	_tab_bar.draw.connect(_draw_tabs)
	_tab_bar.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_go_in(true)
			_set_tab(clampi(int((e.position.x - 60.0) / 170.0), 0, TABS.size() - 1)))
	page.add_child(_tab_bar)
	_list = MenuList.new()
	_list.position = Vector2(44, 104)
	_list.touched.connect(func() -> void: _go_in(true))
	_list.moved.connect(func(_id: String) -> void: _say_note())
	_list.chosen.connect(_on_setting)
	page.add_child(_list)
	_note = UIStyle.label(page, "", 28, Vector2(70, 684), Color("d9c39a"))
	_note.size = Vector2(940, 40)
	_set_tab(0, true)
	_list.active = false

func _set_tab(i: int, quiet := false) -> void:
	i = wrapi(i, 0, TABS.size())
	if i == _tab and _list.rows.size() > 0:
		return
	_tab = i
	_list.at = 0
	_list.column = 1 if Settings.it and Settings.it.gamepad else 0
	var rows := _tab_rows(i)
	_list.row_height = 41.5 if i == 3 else 52.0
	_list.font_size = 30 if i == 3 else 34
	_list.split = 0.46 if i != 3 else 0.40
	_list.size = Vector2(982, _list.row_height * rows.size())
	_list.rows = rows
	_tab_bar.queue_redraw()
	_say_note()
	if not quiet:
		Sfx.play("page", -8.0, 1.0)
		_list.modulate.a = 0.0
		_list.create_tween().set_ignore_time_scale(true).tween_property(_list, "modulate:a", 1.0, 0.12)
	# Volume is easier to set when you hear the real thing.
	if visible:
		Sfx.hush(not (_inside and _tab == 1) and not _only_settings)

func _say_note() -> void:
	_note.text = _list.row().get("note", "") if _inside else ""
	_prompts_later()

func _prompts_later() -> void:
	if _prompts:
		_prompts.queue_redraw()

func _draw_tabs() -> void:
	var brush: Font = load(UIStyle.BRUSH)
	var pad := Settings.it != null and Settings.it.gamepad
	var caps := [_pad(JOY_BUTTON_LEFT_SHOULDER), _pad(JOY_BUTTON_RIGHT_SHOULDER)] if pad else [_key(KEY_Q), _key(KEY_E)]
	KeyCap.paint(_tab_bar, caps[0], Vector2(0, 8), 38.0, _inside)
	KeyCap.paint(_tab_bar, caps[1], Vector2(970.0 - KeyCap.width(caps[1], 38.0), 8), 38.0, _inside)
	for i in TABS.size():
		var x := 60.0 + i * 170.0
		var on := i == _tab
		_tab_bar.draw_string(brush, Vector2(x, 38), TABS[i], HORIZONTAL_ALIGNMENT_CENTER, 170.0, 36, UIStyle.GOLD if on else Color(UIStyle.BONE, 0.6))
		if on:
			var w := brush.get_string_size(TABS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
			var a := Vector2(x + 85.0 - w * 0.5, 50)
			_tab_bar.draw_line(a, a + Vector2(w, -1), Color("c8362f"), 5.0, true)

static func _pad(n: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = n as JoyButton
	return e

static func _key(n: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = n as Key
	return e

func _on_setting(id: String) -> void:
	if id == "reset":
		if _tab == 3:
			Settings.reset_buttons()
		else:
			var ids := []
			for r in _list.rows:
				if Settings.DEFAULTS.has(r.id):
					ids.append(r.id)
			# The big one last, or it would turn into Custom on the way.
			ids.reverse()
			Settings.reset(ids)
		_note.text = "Done. Everything on this page is back to normal."
	elif _tab == 3:
		_start_listening(id, _list.column == 1)

# --- The bottom line ---------------------------------------------------------

func _draw_prompts() -> void:
	var brush: Font = load(UIStyle.BRUSH)
	var pad := Settings.it != null and Settings.it.gamepad
	var kind: String = (_side_list() if _inside else _menu).row().get("kind", "button") if _inside or _menu else "button"
	var said := []
	var ok: InputEvent = _pad(JOY_BUTTON_A) if pad else _key(KEY_ENTER)
	if _inside:
		if kind in ["slider", "choice", "switch"]:
			said.append([[_pad(JOY_BUTTON_DPAD_LEFT)] if pad else [_key(KEY_A), _key(KEY_D)], "Change"])
		else:
			said.append([[ok], "Change" if kind == "bind" else "Select"])
		if _page == "settings":
			said.append([[_pad(JOY_BUTTON_LEFT_SHOULDER), _pad(JOY_BUTTON_RIGHT_SHOULDER)] if pad else [_key(KEY_Q), _key(KEY_E)], "Page"])
		said.append([[_pad(JOY_BUTTON_B) if pad else _key(KEY_ESCAPE)], "Back"])
	else:
		said.append([[ok], "Select"])
		said.append([[_pad(JOY_BUTTON_B) if pad else _key(KEY_ESCAPE)], "Resume"])
	# At the bottom right, away from the loose matches.
	var wide := -32.0
	for q in said:
		for e in q[0]:
			wide += KeyCap.width(e, 40.0) + 6.0
		wide += 44.0 + brush.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	var x := 745.0 - wide
	var top := _root.size.y * 0.5 - 66.0
	for q in said:
		for e in q[0]:
			x += KeyCap.paint(_prompts, e, Vector2(x, top + 6.0), 40.0) + 6.0
		x += 6.0
		_prompts.draw_string_outline(brush, Vector2(x, top + 37.0), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 10, UIStyle.INK)
		_prompts.draw_string(brush, Vector2(x, top + 37.0), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, UIStyle.BONE)
		x += brush.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 38.0

# --- "Are you sure?" ---------------------------------------------------------

func _veil() -> Control:
	var v := ColorRect.new()
	v.color = Color(0.047, 0.027, 0.086, 0.72)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_STOP
	v.visible = false
	_root.add_child(v)
	return v

## A small card in the same print as the box.
func _card(parent: Control, rect: Rect2, shape_seed: int) -> BoxFace:
	var c := BoxFace.new()
	c.shape_seed = shape_seed
	c.plain = true
	c.fill = Color("4a1f45")
	c.low = Color("6d1a3a")
	c.position = rect.position
	c.size = rect.size
	c.pivot_offset = rect.size * 0.5
	parent.add_child(c)
	return c

## Slaps a card down.
func _drop_card(c: Control) -> void:
	c.scale = Vector2.ONE * 1.35
	c.rotation = 0.14
	var tw := c.create_tween().set_parallel().set_ignore_time_scale(true)
	tw.tween_property(c, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(c, "rotation", -0.015, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(_box.bump.bind(1.6))

func _build_ask() -> void:
	_ask = _veil()
	var mid := Control.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_ask.add_child(mid)
	var cloth := _card(mid, Rect2(-320, -170, 640, 330), 58)
	for q in [["Big", 52, 30.0, UIStyle.GOLD], ["Small", 30, 100.0, UIStyle.BONE]]:
		var l := UIStyle.label(cloth, "", q[1], Vector2(0, q[2]), q[3])
		l.name = q[0]
		l.size.x = 640
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ask_list = MenuList.new()
	_ask_list.position = Vector2(150, 164)
	_ask_list.size = Vector2(340, 124)
	_ask_list.row_height = 62.0
	_ask_list.font_size = 40
	cloth.add_child(_ask_list)
	_ask_list.chosen.connect(func(id: String) -> void:
		_ask.visible = false
		if id == "yes":
			_ask_do.call())

func _ask_first(big: String, small: String, yes: String, what: Callable) -> void:
	var cloth := _ask_list.get_parent()
	cloth.get_node("Big").text = big
	cloth.get_node("Small").text = small
	# Starts on the safe one.
	_ask_list.at = 0
	var rows: Array[Dictionary] = [{"id": "no", "text": "Keep playing", "center": true}, {"id": "yes", "text": yes, "center": true}]
	_ask_list.rows = rows
	_ask_do = what
	_ask.visible = true
	_drop_card(cloth)
	Sfx.play("page", -4.0, 0.8)

# --- Changing a button -------------------------------------------------------

func _build_listen() -> void:
	_listen_box = _veil()
	var mid := Control.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_listen_box.add_child(mid)
	var cloth := _card(mid, Rect2(-340, -120, 680, 230), 59)
	_listen_text = UIStyle.label(cloth, "", 46, Vector2(0, 40), UIStyle.GOLD)
	_listen_text.size.x = 680
	_listen_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var small := UIStyle.label(cloth, "", 30, Vector2(0, 124))
	small.name = "Small"
	small.size.x = 680
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _start_listening(action: String, pad: bool) -> void:
	var called := ""
	for a in Settings.ACTIONS:
		if a[0] == action:
			called = a[1]
	if pad and Input.get_connected_joypads().is_empty() and DisplayServer.get_name() != "headless":
		_note.text = "Plug in a controller first."
		return
	_listen = {"action": action, "pad": pad, "name": called}
	_listen_left = LISTEN
	_listen_text.text = "Press a %s for %s" % ["controller button" if pad else "key or mouse button", called]
	_listen_box.visible = true
	_drop_card(_listen_text.get_parent())

func _stop_listening(said := "") -> void:
	_listen = {}
	_listen_box.visible = false
	_stale = true
	if said != "":
		_note.text = said

## Takes the next button that fits. Returns true if the event was used up.
func _hear(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		return true
	if not event.is_pressed() or event.is_echo():
		if not (event is InputEventJoypadMotion and event.axis >= JOY_AXIS_TRIGGER_LEFT):
			return true
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START):
		_stop_listening("Nothing changed.")
		return true
	var pad: bool = _listen.pad
	var fits := false
	if pad:
		fits = event is InputEventJoypadButton or (event is InputEventJoypadMotion and event.axis >= JOY_AXIS_TRIGGER_LEFT and event.axis_value > 0.6)
	else:
		fits = event is InputEventKey or event is InputEventMouseButton
	if not fits:
		return true
	var said: String = Settings._write(event)
	var other := Settings.rebind(_listen.action, Settings._read(said), pad)
	Sfx.play("ignite", -4.0, 1.2)
	var line := "%s is now on %s." % [_listen.name, Settings.name_of(Settings.event_of(_listen.action, pad))]
	for a in Settings.ACTIONS:
		if a[0] == other:
			line = "%s and %s swapped buttons." % [_listen.name, a[1]]
	_stop_listening(line)
	return true

# --- Picking things ----------------------------------------------------------

func _on_menu(id: String) -> void:
	match id:
		"resume":
			_leave()
		"moves":
			_peek()
		"settings", "jump":
			_go_in(true)
		"checkpoint":
			var up := get_parent()
			_leave(func() -> void:
				if up is Level: up.respawn()
				else: up.respawn_enemies())
		"restart":
			_ask_first("Start over?", "You go back to the beginning of this level.", "Start over", func() -> void:
				Game.go(get_tree().current_scene.scene_file_path))
		"menu":
			_ask_first("Leave this level?", "You'll start it from the beginning next time.", "Main menu", func() -> void:
				Game.go(Game.MENU))
		"quit":
			_ask_first("Quit the game?", "You'll start this level from the beginning next time.", "Quit", func() -> void:
				Settings.it._notification(NOTIFICATION_WM_CLOSE_REQUEST)
				get_tree().quit())

## Move between the menu at the left and the settings.
func _go_in(on: bool) -> void:
	if _only_settings:
		on = true
	if on and _page not in ["settings", "jump"]:
		return
	if on == _inside:
		return
	_inside = on
	_box.come_near(on)
	_list.active = on and _page != "jump"
	if _jump:
		_jump.active = on and _page == "jump"
	if _menu:
		_menu.active = not on
	_list.column = 1 if Settings.it and Settings.it.gamepad else 0
	_say_note()
	_tab_bar.queue_redraw()
	if visible:
		Sfx.hush(not (on and _tab == 1 and _page == "settings") and not _only_settings)
		Sfx.play("page", -8.0, 1.1)

# --- Input -------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible:
		# Something else has already stopped the game (the end card, the death screen).
		if not _only_settings and event.is_action_pressed("pause") and not Dialogue.active and not get_tree().paused:
			get_viewport().set_input_as_handled()
			_show(true)
		return
	if _leaving:
		get_viewport().set_input_as_handled()
		return
	if not _listen.is_empty():
		if _hear(event):
			get_viewport().set_input_as_handled()
		return
	# The mouse goes to the lists.
	if event is InputEventMouse:
		_cursor()
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	var start: bool = event.is_action_pressed("pause") and not event.is_action_pressed("ui_cancel")
	if _ask.visible:
		if event.is_action_pressed("ui_cancel") or start:
			_ask.visible = false
			Sfx.play("page", -8.0)
		elif event.is_action_pressed("ui_accept"):
			_ask_list.accept()
		return
	if start and not _only_settings:
		_leave()
	elif event.is_action_pressed("ui_cancel") or start:
		if _inside and not _only_settings:
			_go_in(false)
		else:
			_leave()
	elif event.is_action_pressed("ui_accept"):
		(_side_list() if _inside else _menu).accept()
	elif _inside and _page == "settings":
		var by := 0
		if event is InputEventKey:
			by = {KEY_Q: -1, KEY_PAGEUP: -1, KEY_E: 1, KEY_PAGEDOWN: 1, KEY_TAB: -1 if event.shift_pressed else 1}.get(event.physical_keycode if event.physical_keycode else event.keycode, 0)
		elif event is InputEventJoypadButton:
			by = {JOY_BUTTON_LEFT_SHOULDER: -1, JOY_BUTTON_RIGHT_SHOULDER: 1}.get(event.button_index, 0)
		if by != 0:
			_set_tab(_tab + by)

## Arrows, WASD, the D-pad or the stick.
func _arrows() -> Vector2i:
	var v := Vector2i(
		int(Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D)) - int(Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S)) - int(Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W)))
	# A stick is never quite straight: the stronger way wins.
	if v.x != 0 and v.y != 0:
		if absf(Input.get_axis("ui_left", "ui_right")) > absf(Input.get_axis("ui_up", "ui_down")):
			v.y = 0
		else:
			v.x = 0
	return v

func _process(delta: float) -> void:
	if not visible:
		return
	delta /= maxf(Engine.time_scale, 0.01)
	if not _listen.is_empty():
		_listen_left -= delta
		_listen_box.find_child("Small", true, false).text = "%s keeps it as it is   %d" % ["Esc" if not (Settings.it and Settings.it.gamepad) else Settings.name_of(_pad(JOY_BUTTON_START)), ceili(_listen_left)]
		if _listen_left <= 0.0:
			_stop_listening("Nothing changed.")
		return
	if _leaving:
		return
	var way := _arrows()
	if _stale:
		# Still holding W from before the pause.
		_stale = way != Vector2i.ZERO
		_held = Vector2i.ZERO
		return
	if way == Vector2i.ZERO:
		_held = way
		return
	if way != _held:
		_held = way
		_wait = HOLD
		_nudge(way)
	else:
		_wait -= delta
		if _wait <= 0.0:
			_wait = AGAIN
			_nudge(way)

func _nudge(way: Vector2i) -> void:
	if _ask.visible:
		if way.y != 0:
			_ask_list.nudge(way)
		return
	if _inside:
		if _page == "jump" and way.x < 0 and _jump.row().get("kind", "") == "button":
			_go_in(false)
			return
		_side_list().nudge(way)
		if _page == "jump":
			_jump_follow()
	elif way.y != 0:
		_menu.nudge(way)
	elif way.x > 0 and _menu.row().id in ["settings", "jump"]:
		_go_in(true)

func _cursor() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want := Input.MOUSE_MODE_HIDDEN if Settings.it and Settings.it.gamepad else Input.MOUSE_MODE_VISIBLE
	if visible and Input.mouse_mode != want:
		Input.mouse_mode = want

func _notification(what: int) -> void:
	# Alt-tabbing away mid-fight pauses too.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not _only_settings and not visible and not get_tree().paused and not Dialogue.active \
			and not Engine.is_editor_hint() and DisplayServer.get_name() != "headless":
		set_open(true)

## The controller went away while playing.
func pad_lost() -> void:
	if not _only_settings and not visible and not get_tree().paused and not Dialogue.active:
		set_open(true)
		get_tree().call_group("hud", "toast", "Controller disconnected", 2.5)

# --- Opening and closing -----------------------------------------------------

func set_open(open: bool) -> void:
	if open != visible:
		_show(open)

func _show(open: bool) -> void:
	visible = open
	_leaving = false
	if _hero:
		_hero.process_mode = Node.PROCESS_MODE_INHERIT if open else Node.PROCESS_MODE_DISABLED
	if not _only_settings:
		get_tree().paused = open
		get_tree().call_group("hud", "hide" if open else "show")
		Sfx.hush(open)
	if not open:
		_ask.visible = false
		_listen = {}
		_listen_box.visible = false
		if not _only_settings and DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	_stale = true
	Input.stop_joy_vibration(0)
	_cursor()
	if _menu:
		_menu.at = 0
		_menu._slide = 0.0
		_fill_status()
		if _jump:
			_fill_jump()
		_open_page("status")
		if _hero:
			_hero.face = ToonLook.Face.NORMAL
	_box.enter()
	_inside = true
	_go_in(false)
	if _only_settings:
		_inside = true
		_list.active = true
		_box.come_near(true)
		_say_note()
	_prompts.modulate.a = 0.0
	create_tween().set_ignore_time_scale(true).tween_property(_prompts, "modulate:a", 1.0, 0.2).set_delay(0.35)

## Closes, but gives the game back only after the button that closed it is old
## news: or Space on "Resume" would also make him jump.
func _leave(after := Callable()) -> void:
	if _leaving:
		return
	_leaving = true
	_after = after
	_prompts.modulate.a = 0.0
	_box.leave()

## The box is off the screen.
func _on_gone() -> void:
	for i in 3:
		await get_tree().physics_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_show(false)
	if _only_settings:
		if _on_close.is_valid():
			_on_close.call()
		queue_free()
	elif _after.is_valid():
		_after.call()
