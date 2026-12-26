class_name GrappleYard
extends RefCounted
## The part of the test arena for the grapple, to the right of the start: a street
## to swing down, rings, a bridge to pull and a handle.

static func build(arena: Node3D) -> void:
	var y := Node3D.new()
	y.name = "GrappleYard"
	arena.add_child(y)
	var dark := Color("2f3560")
	_block(y, Vector3(48, 1, 120), Vector3(74, -0.5, -10), dark)
	var paints := [Color("8a4a5c"), Color("3f4a80"), Color("7d3f46"), Color("3f5a5a"), Color("6a3260")]
	for i in 6:
		for s: float in [-1.0, 1.0]:
			var tall := 26.0 + fmod(i * 7.0 + (5.0 if s > 0.0 else 0.0), 16.0)
			var b := _block(y, Vector3(10, tall, 13), Vector3(74 + s * 21, tall * 0.5, 34 - i * 20), paints[(i + (2 if s > 0.0 else 0)) % 5])
			b.slippery = true
	for i in 3:
		var at := Vector3(74 + (5 if i % 2 else -5), 19, 14 - i * 26)
		var r := GrappleRing.new()
		r.position = at
		r.chain = 2.5
		r.wire = 18.0
		y.add_child(r)
	# Over the edge there's a bridge to bring down.
	_block(y, Vector3(30, 1, 26), Vector3(74, -0.5, -117), dark)
	var bridge := PullBridge.new()
	bridge.size = Vector3(7, 1, 33.8)
	bridge.position = Vector3(74, 0, -104)
	y.add_child(bridge)
	var sign := Label3D.new()
	sign.font = load(CityKit.FONT)
	sign.font_size = 120
	sign.outline_size = 22
	sign.pixel_size = 0.012
	sign.modulate = CityKit.HOT
	sign.outline_modulate = CityKit.INK
	sign.position = Vector3(44, 5.0, 2)
	sign.rotation.y = -PI * 0.5
	y.add_child(sign)
	var write := func() -> void: sign.text = Settings.words("Grapple\n{attack}: hold to swing, or pull\n{heavy}: fly to it")
	write.call()
	Settings.it.buttons_changed.connect(write)

static func _block(parent: Node, size: Vector3, at: Vector3, c: Color) -> Block:
	var b := Block.new()
	b.size = size
	b.color = c
	b.position = at
	parent.add_child(b)
	return b
