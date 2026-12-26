class_name UIStyle
## Shared fonts, colors and label helper for every bit of UI.

# Loaded when first used, so opening the project before its files are
# imported doesn't break anything.
const BRUSH := "res://ui/fonts/caveat_brush.woff2"
const SERIF := "res://ui/fonts/vollkorn.woff2"
const GOLD := Color("ffd766")
const BONE := Color("f7e3b4")
const INK := Color("140d22")

static func label(parent: Node, text: String, size: int, pos := Vector2.ZERO, color := BONE, font := BRUSH, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", load(font))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", INK)
	parent.add_child(l)
	return l

static func patch(parent: Node, rect: Rect2, shape_seed: int, hot := false, small := false) -> ClothPatch:
	var c := ClothPatch.new()
	c.shape_seed = shape_seed
	c.hot = hot
	if small:
		c.roughness = 3.0
	c.position = rect.position
	c.size = rect.size
	parent.add_child(c)
	return c

static func picture(parent: Node, texture: Texture2D, rect: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = rect.position
	t.size = rect.size
	parent.add_child(t)
	return t

## L / R become X / Y when the last thing touched was a gamepad.
static func button_name(letter: String, gamepad: bool) -> String:
	if not gamepad:
		return letter
	return "X" if letter == "L" else "Y"
