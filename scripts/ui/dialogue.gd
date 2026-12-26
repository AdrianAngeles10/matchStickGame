extends CanvasLayer
## Dialogue box. Start one from anywhere:
##     Dialogue.start("res://dialogue/old_wick.txt")
##     await Dialogue.finished
## The game is paused while it is open.
##
## Script format, one line each (blank lines and # comments are skipped):
##     matchstick attack: You're dripping on my floor.
## Characters are listed in scripts/ui/cast.gd. The expression is optional:
## normal, blink, hurt or attack. The first speaker stands on the left.
##
## Dialogue.start(path, true) is for cutscenes: black bars and a line of text
## over the scene, no portraits.

signal finished
## A "* something" line was reached. Cutscenes listen to these.
signal cue(what: String)

const LETTERS_PER_SECOND := 48.0

var active := false

var _lines: Array[Dictionary] = []
var _index := -1
var _shown := 0.0
var _blip := 0.0
var _root: Control
var _box: Control
var _name_tag: ClothPatch
var _name: Label
var _text: Label
var _next: Control
var _portraits := {}
var _closing := false
var _stopped := false
var _cinema := false

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

static func parse(path: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cues: Array[String] = []
	for raw in FileAccess.get_file_as_string(path).split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("*"):
			cues.append(line.substr(1).strip_edges())
			continue
		var cut := line.find(":")
		var head := line.substr(0, maxi(cut, 0)).to_lower().split(" ", false)
		if cut < 0 or head.is_empty() or not Cast.WHO.has(head[0]):
			push_warning("%s: can't read this line: %s" % [path, line])
			continue
		var mood := head[1] if head.size() > 1 else "normal"
		if not Cast.FACES.has(mood):
			push_warning("%s: unknown expression '%s'" % [path, mood])
			mood = "normal"
		out.append({"who": head[0], "face": Cast.FACES[mood], "text": line.substr(cut + 1).strip_edges(), "cues": cues})
		cues = []
	return out

func start(path: String, cinema := false) -> void:
	if active:
		return
	_lines = parse(path)
	if _lines.is_empty():
		push_warning("No dialogue found in %s" % path)
		return
	active = true
	_closing = false
	_cinema = cinema
	get_tree().paused = true
	get_tree().call_group("hud", "hide")
	_build()
	visible = true
	_index = -1
	_advance()

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	if _cinema:
		_build_cinema()
		return
	var dim := ColorRect.new()
	dim.color = Color(0.047, 0.027, 0.086, 0.74)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	dim.modulate.a = 0.0

	# First two different speakers get the two sides.
	_portraits.clear()
	for l in _lines:
		if not _portraits.has(l.who) and _portraits.size() < 2:
			var left := _portraits.is_empty()
			var p := Portrait.new()
			_root.add_child(p)
			p.setup(l.who, left)
			var s := 1000.0 if left else 960.0
			p.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if left else Control.PRESET_BOTTOM_RIGHT)
			p.pivot_offset = Vector2(s * 0.5, s)
			p.offset_left = -185.0 if left else -s + 70.0
			p.offset_right = p.offset_left + s
			p.offset_bottom = 0.0 if left else 20.0
			p.offset_top = p.offset_bottom - s
			p.modulate = Color(0.55, 0.55, 0.6, 0.0)
			_portraits[l.who] = p

	_box = Control.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_root.add_child(_box)
	var cloth := UIStyle.patch(_box, Rect2(-450, -264, 970, 220), 41, true)
	cloth.fill = Color("261839")
	cloth.roughness = 6.0
	_text = UIStyle.label(cloth, "", 32, Vector2(48, 50), UIStyle.BONE, UIStyle.SERIF)
	_text.size = Vector2(860, 140)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	UIStyle.picture(_box, load("res://ui/needle.svg"), Rect2(410, -258, 170, 75))
	_name_tag = UIStyle.patch(_box, Rect2(-420, -324, 270, 82), 42, false, true)
	_name_tag.fill = Color("3a2150")
	_name_tag.rotation_degrees = -2.0
	_name = UIStyle.label(_name_tag, "", 46, Vector2.ZERO, UIStyle.GOLD)
	_name.size = _name_tag.size
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_next = Control.new()
	_next.position = Vector2(462, -82)
	_next.draw.connect(_draw_next)
	_box.add_child(_next)

	_box.modulate.a = 0.0
	_box.position.y += 60.0
	var tw := _root.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(dim, "modulate:a", 1.0, 0.2)
	tw.tween_property(_box, "modulate:a", 1.0, 0.15)
	tw.tween_property(_box, "position:y", _box.position.y - 60.0, 0.25)

func _build_cinema() -> void:
	_portraits.clear()
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color("0a0612")
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		_root.add_child(bar)
		var tw := bar.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(bar, "offset_bottom" if top else "offset_top", 92.0 if top else -176.0, 0.5)
	_box = Control.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_root.add_child(_box)
	_name = UIStyle.label(_box, "", 40, Vector2(-560, -164), UIStyle.GOLD)
	_name.size = Vector2(1120, 50)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text = UIStyle.label(_box, "", 32, Vector2(-560, -112), UIStyle.BONE, UIStyle.SERIF)
	_text.size = Vector2(1120, 90)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_next = Control.new()
	_next.position = Vector2(560, -60)
	_next.draw.connect(_draw_next)
	_box.add_child(_next)

## A small arrow: "press to go on".
func _draw_next() -> void:
	for q in [[15.0, UIStyle.INK], [10.0, UIStyle.GOLD]]:
		var r: float = q[0]
		_next.draw_colored_polygon(PackedVector2Array([Vector2(13 - r, -r * 0.95), Vector2(13 + r, 0), Vector2(13 - r, r * 0.95)]), q[1])

func _advance() -> void:
	_index += 1
	if _index >= _lines.size():
		_close()
		return
	var line := _lines[_index]
	for c in line.cues:
		cue.emit(c)
	var info: Dictionary = Cast.WHO[line.who]
	_text.text = line.text
	_text.visible_characters = 0
	_shown = 0.0
	_name.text = info.name
	if not _cinema:
		Sfx.play("page", -8.0)
	for who in _portraits:
		var p: Portrait = _portraits[who]
		var speaking: bool = who == line.who
		p.talking = speaking
		if speaking:
			p.face = line.face
			p.get_parent().move_child(p, _portraits.size())
		var tw := p.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "modulate", Color.WHITE if speaking else Color(0.5, 0.48, 0.58), 0.18)
		tw.tween_property(p, "scale", Vector2.ONE * (1.0 if speaking else 0.95), 0.22)

## Who is talking right now, and with which face. For cutscenes.
func speaker() -> Dictionary:
	return _lines[_index] if active and _index >= 0 and _index < _lines.size() else {}

func _typing() -> bool:
	return _text.visible_characters >= 0 and _text.visible_characters < _text.text.length()

func _process(delta: float) -> void:
	if not active or _closing:
		return
	if _typing():
		var before := _text.visible_characters
		_shown += delta * LETTERS_PER_SECOND
		_text.visible_characters = mini(int(_shown), _text.text.length())
		_blip -= delta
		if _text.visible_characters > before and _blip <= 0.0 \
				and _text.text[_text.visible_characters - 1] != " ":
			_blip = 0.065
			Sfx.play("talk", -10.0, Cast.WHO[_lines[_index].who].voice, 0.14)
	else:
		var p: Portrait = _portraits.get(_lines[_index].who)
		if p:
			p.talking = false
	_next.visible = not _typing()
	_next.position.x = (560.0 if _cinema else 462.0) + sin(Time.get_ticks_msec() * 0.006) * 4.0

func _input(event: InputEvent) -> void:
	if not active or _closing:
		return
	for action in ["interact", "jump", "attack", "ui_accept"]:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			if _typing():
				_text.visible_characters = _text.text.length()
			else:
				_advance()
			return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()

## Shuts it right now, whatever they were saying.
func stop() -> void:
	if not active:
		return
	_stopped = true
	_closing = true
	_root.queue_free()
	_portraits.clear()
	visible = false
	get_tree().paused = false
	get_tree().call_group("hud", "show")
	active = false
	finished.emit()

func _close() -> void:
	_closing = true
	_stopped = false
	var tw := _root.create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.15)
	while tw.is_valid() and tw.is_running():
		await get_tree().process_frame
	if _stopped:
		return
	# Hand control back only once the buttons have been quiet for a moment, so
	# mashing through the last line doesn't also jump or attack.
	var quiet := 0
	while quiet < 4:
		await get_tree().physics_frame
		quiet += 1
		for action in ["jump", "attack", "heavy", "dash", "interact"]:
			if Input.is_action_pressed(action) or Input.is_action_just_pressed(action):
				quiet = 0
	# Not in the middle of a physics step: the engine complains about it.
	await get_tree().process_frame
	if _stopped:
		return
	_root.queue_free()
	_portraits.clear()
	visible = false
	get_tree().paused = false
	get_tree().call_group("hud", "show")
	active = false
	finished.emit()
