class_name DeathScreen
extends CanvasLayer
## "Burnt out": comes up when his health runs out. Try again, or go to the menu.

var _again: Callable

static func open(parent: Node, again: Callable) -> DeathScreen:
	var d := DeathScreen.new()
	d._again = again
	d.name = "DeathScreen"
	d.layer = 17
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(d)
	return d

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var dim := ColorRect.new()
	dim.color = Color("140d22")
	dim.modulate.a = 0.0
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var mid := Control.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(mid)
	var cloth := UIStyle.patch(mid, Rect2(-300, -190, 600, 360), 91, true)
	cloth.fill = Color("261839")
	cloth.pivot_offset = cloth.size * 0.5
	var l := UIStyle.label(cloth, "Burnt out", 92, Vector2(0, 40), UIStyle.GOLD)
	l.size.x = 600
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# A dead match, still smoking a little.
	var stick := Control.new()
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.draw.connect(func() -> void:
		stick.draw_line(Vector2(185, 178), Vector2(330, 172), UIStyle.INK, 17.0, true)
		stick.draw_line(Vector2(330, 172), Vector2(400, 184), UIStyle.INK, 14.0, true)
		stick.draw_line(Vector2(189, 178), Vector2(326, 172), Color("bd7446"), 9.0, true)
		stick.draw_line(Vector2(326, 172), Vector2(396, 183), Color("553656"), 6.0, true)
		stick.draw_circle(Vector2(326, 172), 4.5, Color("f5932a")))
	cloth.add_child(stick)
	var again := ClothButton.make(cloth, "Try again", Rect2(50, 226, 235, 82), 92)
	again.pressed.connect(_retry)
	var menu := ClothButton.make(cloth, "Main menu", Rect2(315, 226, 235, 82), 93)
	menu.pressed.connect(func() -> void: Game.go(Game.MENU))
	again.grab_focus.call_deferred()
	var tw := create_tween().set_parallel()
	tw.tween_property(dim, "modulate:a", 0.62, 0.35)
	cloth.scale = Vector2.ONE * 0.7
	cloth.modulate.a = 0.0
	tw.tween_property(cloth, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(cloth, "modulate:a", 1.0, 0.15)

func _retry() -> void:
	if not _again.is_valid():
		return
	var go := _again
	_again = Callable()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await Game.fade(true, 0.2)
	visible = false
	go.call()
	await Game.fade(false, 0.3)
	queue_free()
