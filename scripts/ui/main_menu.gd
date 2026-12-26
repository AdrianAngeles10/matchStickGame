extends Control
## Title screen.

var _buttons: Array[ClothButton] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var night := ColorRect.new()
	night.color = Color("17132e")
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(night)
	_embers()

	var hero := Portrait.new()
	add_child(hero)
	hero.setup("matchstick", false)
	hero.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hero.offset_left = -1010
	hero.offset_right = 40
	hero.offset_top = -1000
	hero.offset_bottom = 50

	var left := Control.new()
	left.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	add_child(left)
	var cloth := UIStyle.patch(left, Rect2(110, -310, 640, 190), 81, true)
	cloth.fill = Color("35234d")
	var t := UIStyle.label(cloth, "Matchstick", 122, Vector2.ZERO, UIStyle.GOLD)
	t.size = cloth.size
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIStyle.picture(left, load("res://ui/needle.svg"), Rect2(640, -325, 210, 93))

	var list := [
		["Play", func() -> void: Game.go(Game.LEVEL_1)],
		["Level 2", func() -> void: Game.go(Game.SMOKE_BREAK)],
		["Level 3", func() -> void: Game.go(Game.LEVEL_3)],
		["Level 4", func() -> void: Game.go(Game.LEVEL_4)],
		["Test arena", func() -> void: Game.go(Game.ARENA)],
		["Settings", _settings],
		["Quit", func() -> void: get_tree().quit()],
	]
	for i in list.size():
		var b := ClothButton.make(left, list[i][0], Rect2(150, -100 + i * 78, 380, 68), 82 + i, 44)
		b.pressed.connect(list[i][1])
		_buttons.append(b)
	_buttons[0].grab_focus.call_deferred()

## The same settings as in the pause menu.
func _settings() -> void:
	for b in _buttons:
		b.focus_mode = Control.FOCUS_NONE
	PauseMenu.settings_only(self, func() -> void:
		for b in _buttons:
			b.focus_mode = Control.FOCUS_ALL
		_buttons[5].grab_focus())

## Sparks drifting up behind everything.
func _embers() -> void:
	var p := CPUParticles2D.new()
	p.amount = 46
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(1000, 30)
	p.position = Vector2(800, 960)
	p.direction = Vector2(0.15, -1)
	p.spread = 16.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 170.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 6.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color("ffd766"), Color("f5932a"), Color(0.49, 0.1, 0.23, 0.0)])
	p.color_ramp = g
	add_child(p)
