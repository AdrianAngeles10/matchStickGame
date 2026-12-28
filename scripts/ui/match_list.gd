class_name MatchList
extends MenuList
## The pause menu's options: the matches in the box, with the words on the wood.

var box: MatchBox

func select(i: int, quiet := false) -> void:
	i = wrapi(i, 0, rows.size())
	if i == at:
		return
	super(i, true)
	box.pick(at)
	if not quiet:
		Sfx.play("match_tick", -5.0, 1.0 + 0.04 * (rows.size() - at), 0.03)
		Sfx.play("page", -20.0, 1.6)

func accept() -> void:
	super()
	box.flare()

func _process(_delta: float) -> void:
	# The matches never lie quite still.
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	var brush: Font = load(UIStyle.BRUSH)
	for i in rows.size():
		var on := i == at
		var tint := Color("1f0c28") if active or on else Color(0.12, 0.05, 0.16, 0.80)
		var wide := brush.get_string_size(rows[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		# The hole in the box is only so wide.
		var fit := minf(1.0, (size.x - 152.0) / wide)
		draw_set_transform_matrix(Transform2D(0.0, -position) * box.words_at(i) * Transform2D(0.0, Vector2(fit, 1.0), 0.0, Vector2.ZERO))
		draw_string(brush, Vector2(0, font_size * 0.33), rows[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, tint)
	draw_set_transform(Vector2.ZERO)
