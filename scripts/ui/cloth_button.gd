class_name ClothButton
extends Button
## A button on a torn patch. Works with mouse, keys and gamepad.

var _patch: ClothPatch
var _label: Label

static func make(parent: Node, words: String, rect: Rect2, shape_seed: int, font_size := 42) -> ClothButton:
	var b := ClothButton.new()
	b.position = rect.position
	b.size = rect.size
	b.pivot_offset = rect.size * 0.5
	b.flat = true
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	parent.add_child(b)
	b._patch = UIStyle.patch(b, Rect2(Vector2.ZERO, rect.size), shape_seed, false, true)
	b._label = UIStyle.label(b, words, font_size)
	b._label.size = rect.size
	b._label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b._label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(b._glow.bind(true))
	b.focus_exited.connect(b._glow.bind(false))
	b.pressed.connect(func() -> void: Sfx.play("ignite", -6.0, 1.3))
	b._glow(false)
	return b

func _glow(on: bool) -> void:
	_patch.fill = Color("7d1a3c") if on else Color("3a2150")
	_patch.hot = on
	_patch.queue_redraw()
	_label.add_theme_color_override("font_color", UIStyle.GOLD if on else UIStyle.BONE)
	create_tween().tween_property(self, "scale", Vector2.ONE * (1.06 if on else 1.0), 0.1)
	if on and is_visible_in_tree():
		Sfx.play("page", -12.0, 1.3)
