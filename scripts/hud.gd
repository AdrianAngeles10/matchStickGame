extends CanvasLayer
## In-game HUD: flame meter, combo inputs, enemy health bars, talk prompt.

const FLAMES := [
	preload("res://ui/flame_ember.svg"), preload("res://ui/flame_flame.svg"), preload("res://ui/flame_blaze.svg"),
]
const LIT := preload("res://ui/match_lit.svg")
const UNLIT := preload("res://ui/match_unlit.svg")
const NEEDLE := preload("res://ui/needle.svg")
const GRAPPLE := preload("res://ui/grapple.png")
const MOVES := {
	"jab": "Jab", "slash": "Slash", "lunge": "Lunge", "launcher": "Rising hook",
	"pierce": "Pierce", "backstitch": "Backstitch", "whirl": "Pinwheel",
	"down_strike": "Down strike", "air_slash": "Air slash", "uppercut": "Uppercut",
	"plunge": "Plunge", "meteor": "Meteor",
	"flurry": "Running stitch", "bobbin": "Bobbin spin", "thread": "Thread through", "loop": "Loop back",
}
## Flame icon height for Ember, Flame, Blaze.
const FLAME_HEIGHTS := [66.0, 102.0, 142.0]

var _player: Player
var _gamepad := false
var _time := 0.0
var _flame_icon: TextureRect
var _flame_height := 100.0
var _matches: Array[TextureRect] = []
var _match_row: Control
var _lit := -1
var _combo: Control
var _combo_name: Label
var _hits: Label
var _hits_shown := 0
var _combo_patches: Array[ClothPatch] = []
var _combo_left := 0.0
var _bars: Control
var _prompt: Control
var _toast: Label
var _toast_left := 0.0
var _got: ItemPop
var _boss: EnemyBase
var _boss_box: Control
var _boss_line: Control
var _boss_shown := 1.0
var _boss_ghost := 1.0
var _lock_size := 0.0
var _title: Control
var _health: Control
var _health_shown := 1.0
var _health_ghost := 1.0
var _health_kick := 0.0
var _breath_alpha := 0.0
var _tint: ColorRect
var _weapons: Control
## 0 the needle, 1 the gun.
var _weapon_shown := 0.0
var _aim_size := 0.0
## Extra speed lines for cutscenes, 0 to 1.
var rush := 0.0

@onready var lines: ColorRect = $SpeedLines

func _ready() -> void:
	add_to_group("hud")
	# Dusk creeps in from the edges while the world is slowed down.
	_tint = ColorRect.new()
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tm := ShaderMaterial.new()
	tm.shader = load("res://shaders/slow_tint.gdshader")
	_tint.material = tm
	_tint.visible = false
	add_child(_tint)
	_player = get_tree().get_first_node_in_group("player")
	_bars = Control.new()
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	add_child(_bars)
	_build_meter()
	_build_health()
	_build_weapons()
	_build_combo()
	_build_prompt()
	_toast = UIStyle.label(self, "", 52, Vector2.ZERO, UIStyle.GOLD, UIStyle.BRUSH, 11)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_left = -500
	_toast.offset_right = 500
	_toast.offset_top = 70
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_player.flame_changed.connect(_on_flame)
	_player.combo_changed.connect(_on_combo)
	_flame_height = FLAME_HEIGHTS[_player.flame]
	_on_flame(_player.flame)

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		_gamepad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_gamepad = false

## A short message at the top of the screen.
func toast(words: String, seconds := 1.6) -> void:
	_toast.text = Settings.words(words)
	_toast_left = seconds

## He's got something: just its picture, at the top. Shows in cutscenes, too.
func got(picture: String, count := "", seconds := 1.7) -> void:
	if is_instance_valid(_got):
		_got.queue_free()
	_toast_left = 0.0
	_got = ItemPop.show_on(self, picture, count, seconds)

# --- Boss --------------------------------------------------------------------

## The long bar at the bottom of the screen.
func show_boss(boss: EnemyBase, boss_name: String) -> void:
	_boss = boss
	_boss_shown = 0.0
	_boss_ghost = 1.0
	_boss_box = Control.new()
	_boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_box.modulate.a = 0.0
	add_child(_boss_box)
	var l := UIStyle.label(_boss_box, boss_name, 46, Vector2(-330, -122), UIStyle.BONE, UIStyle.BRUSH, 9)
	l.size.x = 660
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_line = Control.new()
	_boss_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_line.draw.connect(_draw_boss)
	_boss_box.add_child(_boss_line)
	create_tween().tween_property(_boss_box, "modulate:a", 1.0, 0.5)

func hide_boss() -> void:
	_boss = null
	if _boss_box:
		var box := _boss_box
		_boss_box = null
		var tw := box.create_tween()
		tw.tween_property(box, "modulate:a", 0.0, 0.6)
		tw.tween_callback(box.queue_free)

func _draw_boss() -> void:
	var half := 330.0
	var y := -48.0
	_boss_line.draw_line(Vector2(-half - 9, y - 1), Vector2(half + 9, y + 1), UIStyle.INK, 22.0, true)
	_boss_line.draw_line(Vector2(-half, y), Vector2(half, y), Color("35234d"), 11.0, true)
	if _boss_ghost > 0.002:
		_boss_line.draw_line(Vector2(-half, y), Vector2(lerpf(-half, half, _boss_ghost), y), UIStyle.BONE, 11.0, true)
	if _boss_shown > 0.002:
		_boss_line.draw_line(Vector2(-half, y), Vector2(lerpf(-half, half, _boss_shown), y), Color("c8362f"), 11.0, true)
		_boss_line.draw_line(Vector2(-half, y - 3), Vector2(lerpf(-half, half, _boss_shown), y - 3), Color("f0703c"), 3.0, true)
	# The halfway mark.
	_boss_line.draw_line(Vector2(-4, y - 13), Vector2(4, y + 13), UIStyle.GOLD, 4.0, true)

## Big name across the screen when it shows up.
func boss_title(big: String, small: String) -> void:
	_title = Control.new()
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	add_child(_title)
	for row in [[big, 140, -330.0, UIStyle.GOLD, 16], [small, 48, -168.0, UIStyle.BONE, 10]]:
		var l := UIStyle.label(_title, row[0], row[1], Vector2(-700, row[2]), row[3], UIStyle.BRUSH, row[4])
		l.size.x = 1400
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.pivot_offset = Vector2(700, 80)
		l.scale = Vector2.ONE * 1.5
		l.modulate.a = 0.0
		var tw := l.create_tween().set_parallel()
		tw.tween_property(l, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "modulate:a", 1.0, 0.1)

func end_title() -> void:
	if _title:
		var box := _title
		_title = null
		var tw := box.create_tween()
		tw.tween_property(box, "modulate:a", 0.0, 0.25)
		tw.tween_callback(box.queue_free)

## Everything but the title goes away during a cutscene.
func cutscene(on: bool) -> void:
	get_tree().call_group("level", "scene_changed", on)
	for c in [_match_row.get_parent(), _flame_icon, _bars, _combo, _toast, _health, _weapons]:
		c.visible = not on

# --- Lock-on marker ----------------------------------------------------------

## Four short arcs around the target, with a pointer between each.
func _draw_lock(cam: Camera3D) -> void:
	var foe := _player.locked_on
	if not is_instance_valid(foe) or cam.is_position_behind(foe.aim_point()):
		return
	var at := cam.unproject_position(foe.aim_point())
	var near := clampf(9.0 / cam.global_position.distance_to(foe.aim_point()), 0.55, 1.2)
	var r := (24.0 + 9.0 * foe.body_radius) * near * _lock_size
	var turn := _time * 0.9
	for i in 4:
		var a := turn + (i + 0.5) * PI * 0.5
		_bars.draw_arc(at, r, a - 0.50, a + 0.50, 12, UIStyle.INK, 8.0, true)
		_bars.draw_arc(at, r, a - 0.45, a + 0.45, 12, UIStyle.GOLD, 3.5, true)
	for i in 4:
		var d := Vector2.from_angle(turn + i * PI * 0.5)
		_bars.draw_line(at + d * (r - 7.0), at + d * (r + 17.0), UIStyle.INK, 8.0, true)
		_bars.draw_line(at + d * (r - 5.0), at + d * (r + 14.0), Color("f6f7ea"), 3.5, true)

## What the hook would go for: four ticks that close in on a ring, a handle or an
## enemy, and a small corner bracket on a bare wall.
func _draw_aim(cam: Camera3D) -> void:
	var g := _player.gun
	if not g.out or _player.held or _player.dead or _player.walk:
		return
	var at := _bars.size * 0.5
	var foe := g.target
	var on := false
	if g.state in [Grapple.SWING, Grapple.ZIP]:
		# Busy: only show the next one once he lets go.
		_aim_size = 1.0
		return
	if is_instance_valid(foe) and not cam.is_position_behind(foe.aim_point()):
		at = cam.unproject_position(foe.aim_point())
		on = true
	elif is_instance_valid(g.mark):
		var mid: Vector3 = g.mark.call("hook_point")
		if not cam.is_position_behind(mid):
			at = cam.unproject_position(mid)
			on = true
	elif g.has_spot and not cam.is_position_behind(g.spot):
		_draw_spot(cam.unproject_position(g.spot))
	_aim_size = lerpf(_aim_size, 0.0 if on else 1.0, 0.25)
	if _player.locked_on:
		return
	var ink := UIStyle.GOLD if on else UIStyle.BONE
	var r := lerpf(20.0, 13.0, _aim_size)
	for i in 4:
		var d := Vector2.from_angle(i * PI * 0.5 + (PI * 0.25 if on else 0.0))
		_bars.draw_line(at + d * (r - 2.0), at + d * (r + 11.0), UIStyle.INK, 8.0, true)
		_bars.draw_line(at + d * r, at + d * (r + 9.0), ink, 3.5, true)
	_bars.draw_circle(at, 4.5, UIStyle.INK)
	_bars.draw_circle(at, 2.5, ink)

## Where a swing would start: a little hook on the wall.
func _draw_spot(at: Vector2) -> void:
	var line := PackedVector2Array([at + Vector2(0, -15), at + Vector2(0, 4)])
	for i in 9:
		line.append(at + Vector2(-7, 4) + Vector2.from_angle(i / 8.0 * PI * 1.1) * 7.0)
	_bars.draw_polyline(line, UIStyle.INK, 9.0, true)
	_bars.draw_polyline(line, UIStyle.GOLD, 4.0, true)

# --- Balance -----------------------------------------------------------------

## A curved line with a match standing on it. Red ends: that's too far.
func _draw_balance() -> void:
	if _player.walk == null or _player.held or _player.balance.falling:
		return
	var b := _player.balance
	var size := _bars.size
	var mid := Vector2(size.x * 0.5, size.y - 230.0)
	var r := 165.0
	var spot := func(k: float, out := 0.0) -> Vector2: return mid + Vector2.from_angle(PI * 0.5 - k * 0.85) * (r + out)
	var line := PackedVector2Array()
	for i in 25:
		line.append(spot.call(lerpf(-1.0, 1.0, i / 24.0)))
	_bars.draw_polyline(line, UIStyle.INK, 13.0, true)
	_bars.draw_polyline(line, UIStyle.BONE, 5.0, true)
	for s: float in [-1.0, 1.0]:
		var end := PackedVector2Array()
		for i in 7:
			end.append(spot.call(s * lerpf(0.70, 1.0, i / 6.0)))
		_bars.draw_polyline(end, Color("c8362f"), 7.0, true)
	_bars.draw_line(spot.call(0.0, -8.0), spot.call(0.0, 8.0), UIStyle.GOLD, 4.0, true)
	var k := clampf(b.lean / Balance.LIMIT, -1.05, 1.05)
	var at: Vector2 = spot.call(k)
	var up := (mid - at).normalized().rotated(k * 0.9)
	var tall := lerpf(46.0, 24.0, b.low)
	var hot := absf(k) > 0.7
	_bars.draw_line(at, at + up * tall, UIStyle.INK, 14.0, true)
	_bars.draw_line(at, at + up * tall, Color("e8b06c"), 7.0, true)
	_bars.draw_circle(at + up * tall, 11.0, UIStyle.INK)
	_bars.draw_circle(at + up * tall, 8.0, Color("ffd766") if hot and fmod(_time, 0.2) < 0.1 else Color("c8362f"))
	# Which way the wind is about to push.
	var w := _player.walk
	if w.warning() or w.gust > 0.3:
		var dir := w.side
		var base := mid + Vector2(-dir * 150.0, r - 60.0)
		for i in 3:
			var y := -14.0 + i * 14.0
			var slide := fmod(_time * 3.0 + i * 0.35, 1.0) * 26.0 * dir
			_bars.draw_line(base + Vector2(slide - 26.0 * dir, y), base + Vector2(slide + 26.0 * dir, y), Color(UIStyle.INK, 0.9), 9.0, true)
			_bars.draw_line(base + Vector2(slide - 24.0 * dir, y), base + Vector2(slide + 24.0 * dir, y), Color("a8bcf0"), 4.0, true)

# --- Flame meter -------------------------------------------------------------

func _build_meter() -> void:
	var count := _player.hits_to_grow
	var cloth := UIStyle.patch(self, Rect2(74, 50, 92 + count * 48, 104), 5, true)
	_match_row = Control.new()
	cloth.add_child(_match_row)
	for i in count:
		var m := UIStyle.picture(_match_row, UNLIT, Rect2(70 + i * 48, -22, 38, 114))
		m.pivot_offset = Vector2(19, 76)
		m.rotation_degrees = [-6.0, 5.0, -3.0][i % 3]
		_matches.append(m)
	_flame_icon = UIStyle.picture(self, FLAMES[1], Rect2())

# --- Health ------------------------------------------------------------------

const HEALTH_WIDTH := 262.0

## A match lying on its side that burns down as he gets hurt.
func _build_health() -> void:
	_health = Control.new()
	_health.position = Vector2(78, 192)
	_health.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health.draw.connect(_draw_health)
	add_child(_health)
	_player.health_changed.connect(func(_now: int, change: int) -> void:
		if change != 0:
			_health_kick = 1.0 if change < 0 else -0.6)

## What's in his hand, with the other one waiting behind it. Only once he has two.
func _build_weapons() -> void:
	_weapons = Control.new()
	_weapons.position = Vector2(66, 234)
	_weapons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapons.draw.connect(_draw_weapons)
	add_child(_weapons)

func _draw_weapons() -> void:
	var g := _player.gun
	if not g.have:
		return
	var k := smoothstep(0.0, 1.0, _weapon_shown)
	for q in [[NEEDLE, 1.0 - k, 340.0 / 150.0, 1.15], [GRAPPLE, k, 312.0 / 204.0, 1.0]]:
		var on: float = q[1]
		var h: float = lerpf(44.0, 78.0, on) * q[3]
		var spot := Vector2(134, 20).lerp(Vector2(4, 4), on)
		_weapons.draw_texture_rect(q[0], Rect2(spot, Vector2(h * q[2], h)), false, Color(1, 1, 1).lerp(Color(0.42, 0.38, 0.55, 0.85), 1.0 - on))
	KeyCap.paint(_weapons, Settings.event_of("swap_weapon", _gamepad), Vector2(214, 30), 30.0, false)

## A row of puffs under the health match: heavy attacks he still has in him.
## Out of sight while he's fresh.
func _draw_breath() -> void:
	if _breath_alpha <= 0.01:
		return
	var n := _player.breath_max
	var a := _breath_alpha
	var no := _player.no_breath
	for i in n:
		var full := clampf(_player.breath - i, 0.0, 1.0)
		var at := Vector2(8.0 + i * 25.0 + sin(_time * 60.0) * 3.0 * no, 27.0)
		var r := lerpf(5.0, 8.5, full)
		_health.draw_circle(at, r + 3.5, Color(UIStyle.INK, a))
		var ink := Color("4b3a72").lerp(Color("c8362f"), maxf(no, 1.0 if _player.tired > 0.0 else 0.0))
		_health.draw_circle(at, r, Color(ink, a))
		if full > 0.05:
			_health.draw_circle(at, r * full, Color(Color("a8bcf0") if full >= 1.0 else Color("7f93bd"), a))

func _draw_health() -> void:
	_draw_breath()
	var w := HEALTH_WIDTH
	var at := clampf(_health_shown, 0.0, 1.0) * w
	var ghost := clampf(_health_ghost, 0.0, 1.0) * w
	var low := _player.health <= 2
	var pulse := (0.5 + 0.5 * sin(_time * 9.0)) if low else 0.0
	# Burnt part: thin, black, sagging.
	var burnt := PackedVector2Array()
	for i in 13:
		var x := lerpf(at, w, i / 12.0)
		var k := (x - at) / w
		burnt.append(Vector2(x, 9.0 * k * k + sin(x * 0.11) * 1.4))
	if at < w - 2.0:
		_health.draw_polyline(burnt, UIStyle.INK, 13.0, true)
		_health.draw_polyline(burnt, Color("553656"), 6.0, true)
	if ghost > at + 1.0:
		_health.draw_line(Vector2(at, 0), Vector2(ghost, 0), UIStyle.BONE, 12.0, true)
	if at > 3.0:
		_health.draw_line(Vector2(-6, 0), Vector2(at + 4, 0), UIStyle.INK, 25.0, true)
		var wood := Color("bd7446").lerp(Color("c8362f"), pulse)
		_health.draw_line(Vector2(0, 0), Vector2(at, 0), wood, 14.0, true)
		_health.draw_line(Vector2(0, -4), Vector2(at, -4), Color("e8b06c").lerp(Color("f0703c"), pulse), 4.0, true)
		for i in range(1, _player.max_health):
			var x := w * i / _player.max_health
			if x < at - 6.0:
				_health.draw_line(Vector2(x - 1, -7), Vector2(x + 1, 7), Color(UIStyle.INK, 0.5), 2.0, true)
	if at > w - 3.0:
		# Unused: still has its red head.
		_health.draw_circle(Vector2(w + 5, 0), 17.0, UIStyle.INK)
		_health.draw_circle(Vector2(w + 5, 0), 12.0, Color("c8362f"))
		_health.draw_circle(Vector2(w + 2, -4), 4.5, Color("f0703c"))
	elif at > 3.0:
		var glow := 9.0 + sin(_time * 21.0) * 1.2 + pulse * 3.0
		_health.draw_circle(Vector2(at + 2, 0), glow + 4.0, UIStyle.INK)
		_health.draw_circle(Vector2(at + 2, 0), glow, Color("f5932a"))
		_health.draw_circle(Vector2(at + 1, 0), glow * 0.55, Color("ffd766"))

func _on_flame(size: int) -> void:
	var full: bool = size == Player.Flame.BLAZE
	var now := _matches.size() if full else _player.charge
	for i in _matches.size():
		var lit := i < now
		_matches[i].texture = LIT if lit else UNLIT
		if lit and i >= _lit and _lit >= 0:
			_pop(_matches[i], 1.45)
	_lit = now
	if _flame_icon.texture != FLAMES[size]:
		_flame_icon.texture = FLAMES[size]
		create_tween().tween_property(self, "_flame_height", FLAME_HEIGHTS[size], 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _pop(c: Control, amount: float) -> void:
	c.scale = Vector2.ONE * amount
	c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# --- Combo inputs ------------------------------------------------------------

func _build_combo() -> void:
	_combo = Control.new()
	_combo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_combo.modulate.a = 0.0
	add_child(_combo)
	for i in 5:
		var c := UIStyle.patch(_combo, Rect2(40 + i * 90, -116 - (i % 2) * 4, 78, 74), 21 + i, false, true)
		c.pivot_offset = c.size * 0.5
		var l := UIStyle.label(c, "L", 38, Vector2.ZERO, UIStyle.GOLD, UIStyle.SERIF)
		l.size = c.size
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var ink := Control.new()
		ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ink.draw.connect(func() -> void:
			if _gamepad:
				var e := Settings.event_of(ink.get_meta("action", "attack"), true)
				KeyCap.paint(ink, e, (c.size - Vector2(KeyCap.width(e, 46.0), 46.0)) * 0.5, 46.0))
		c.add_child(ink)
		_combo_patches.append(c)
	_combo_name = UIStyle.label(_combo, "", 40, Vector2.ZERO, UIStyle.BONE, UIStyle.BRUSH, 8)
	_hits = UIStyle.label(_combo, "", 46, Vector2(44, -178), UIStyle.GOLD, UIStyle.BRUSH, 9)

func _on_combo(chain: String, move: String, finisher: bool) -> void:
	for i in _combo_patches.size():
		var c := _combo_patches[i]
		c.visible = i < chain.length()
		if c.visible:
			# L and R for the mouse, a picture of the button for a controller.
			(c.get_child(0) as Label).text = "" if _gamepad else chain[i]
			var ink := c.get_child(1) as Control
			ink.set_meta("action", "attack" if chain[i] == "L" else "heavy")
			ink.queue_redraw()
	if chain.length() > 0:
		_pop(_combo_patches[mini(chain.length(), 5) - 1], 1.35)
	_combo_name.text = MOVES[move]
	_combo_name.position = Vector2(52 + mini(chain.length(), 5) * 90, -106)
	_combo_name.modulate = UIStyle.GOLD if finisher else Color.WHITE
	_combo_left = 1.6 if finisher else 1.1

# --- Talk prompt -------------------------------------------------------------

func _build_prompt() -> void:
	_prompt = Control.new()
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.visible = false
	add_child(_prompt)
	var c := UIStyle.patch(_prompt, Rect2(-92, -152, 74, 70), 31, false, true)
	var l := UIStyle.label(c, "E", 36, Vector2.ZERO, UIStyle.GOLD, UIStyle.SERIF)
	l.size = c.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.name = "Key"
	UIStyle.label(_prompt, "Talk", 42, Vector2(0, -144), UIStyle.BONE, UIStyle.BRUSH, 8).name = "Word"

# --- Enemy health ------------------------------------------------------------

func _draw_bars() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_draw_lock(cam)
	_draw_aim(cam)
	_draw_balance()
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		var left := e.bar_time
		if e.dead or left <= 0.0 or e.max_hp <= 1:
			continue
		var top := e.global_position + Vector3.UP * (e.model_height + 0.45)
		if cam.is_position_behind(top):
			continue
		var near := clampf(11.0 / cam.global_position.distance_to(top), 0.45, 1.3)
		var half := 50.0 * near
		var at := cam.unproject_position(top)
		var a := clampf(left * 2.0, 0.0, 1.0)
		var full := clampf(float(e.hp) / e.max_hp, 0.0, 1.0)
		_bars.draw_line(at - Vector2(half + 4, -1), at + Vector2(half + 4, -1), Color(UIStyle.INK, a), 11.0 * near + 2.0, true)
		_bars.draw_line(at - Vector2(half, -1), at + Vector2(lerpf(-half, half, full), 1.0 - 2.0 * full), Color(Color("ffb03a"), a), 5.0 * near, true)

# --- Every frame -------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	# Icon sways and flickers a little; it sits on the same baseline at any size.
	var beat := floorf(_time * 9.0)
	var h := _flame_height * (1.0 + sin(beat * 2.3) * 0.025)
	_flame_icon.size = Vector2(h * 200.0 / 260.0, h)
	_flame_icon.position = Vector2(80 - _flame_icon.size.x * 0.5, 162 - h)

	# Hit count only shows up once it's worth bragging about.
	if _player.hits != _hits_shown:
		_hits_shown = _player.hits
		_hits.text = "%d hits" % _hits_shown if _hits_shown >= 5 else ""
		if _hits_shown >= 5:
			_combo_left = maxf(_combo_left, 1.2)
			_pop(_hits, 1.25)
	_combo_left = maxf(_combo_left - delta, 0.0)
	_combo.modulate.a = clampf(_combo_left * 3.5, 0.0, 1.0)
	_toast_left = maxf(_toast_left - delta, 0.0)
	_toast.modulate.a = clampf(_toast_left * 3.0, 0.0, 1.0)
	# Words make room for a picture.
	_toast.offset_top = 236.0 if is_instance_valid(_got) else 70.0
	var talker := NPC.nearest_talker(_player)
	var thing: Node3D = Usable.nearest(_player) if talker == null else null
	_prompt.visible = (talker != null or thing != null) and not Dialogue.active and not _player.held
	if _prompt.visible:
		# Clear of the balance meter on top of the train.
		_prompt.offset_top = -190.0 if _player.walk else 0.0
		_prompt.offset_bottom = _prompt.offset_top
		(_prompt.find_child("Word", true, false) as Label).text = talker.prompt if talker else thing.use_word()
		(_prompt.find_child("Key", true, false) as Label).text = Settings.key("interact")
	_bars.queue_redraw()
	var hp := float(_player.health) / _player.max_health
	_health_shown = lerpf(_health_shown, hp, 1.0 - exp(-14.0 * delta))
	_health_ghost = move_toward(_health_ghost, maxf(hp, _health_shown), delta * 0.35)
	_health_kick = move_toward(_health_kick, 0.0, delta * 3.2)
	_health.position = Vector2(78, 192) + Vector2(sin(_time * 70.0), cos(_time * 57.0)) * 7.0 * maxf(_health_kick, 0.0)
	_health.scale = Vector2.ONE * (1.0 + absf(_health_kick) * 0.10)
	_health.queue_redraw()
	var full_breath: bool = _player.breath >= _player.breath_max - 0.05
	_breath_alpha = move_toward(_breath_alpha, 0.0 if full_breath and _player.no_breath <= 0.0 else 1.0, delta * (2.0 if full_breath else 8.0))
	_weapon_shown = move_toward(_weapon_shown, 1.0 if _player.gun.out else 0.0, 6.0 * delta)
	_weapons.queue_redraw()
	# Snaps shut around whoever you lock onto.
	if _player.locked_on:
		_lock_size = lerpf(_lock_size, 1.0, 1.0 - exp(-16.0 * delta))
	else:
		_lock_size = 2.4
	if is_instance_valid(_boss) and _boss_line:
		var full := clampf(float(_boss.hp) / _boss.max_hp, 0.0, 1.0)
		_boss_shown = move_toward(_boss_shown, full, delta * 1.6)
		_boss_ghost = move_toward(_boss_ghost, maxf(full, _boss_shown), delta * 0.16)
		_boss_line.queue_redraw()

	var slowed := clampf((1.0 - FX.slow) / 0.7, 0.0, 1.0)
	_tint.visible = slowed > 0.01
	if _tint.visible:
		(_tint.material as ShaderMaterial).set_shader_parameter("amount", slowed)

	var mat := lines.material as ShaderMaterial
	var goal := maxf(clampf((_player.velocity.length() - 16.0) / 20.0, 0.0, 1.0) * (0.3 if _player.line else (0.45 if _player.gun.hang > 0.0 or _player.gun.floating > 0.0 else 1.0)), rush)
	mat.set_shader_parameter("strength", lerpf(mat.get_shader_parameter("strength"), goal * Settings.part("lines"), minf(1.0, 8.0 * delta)))
