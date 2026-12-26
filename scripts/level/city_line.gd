class_name CityLine
extends Node3D
## The city on the horizon: three painted cards (models/city/*.png), one behind
## the other. `near` brings it closer: 0 is only a glow behind the hills, 1 fills
## the view. The node is where the track goes into it.

## [picture, how wide, how far behind the first one, haze, up]
const CARDS := [
	["far", 900.0, 130.0, 0.55, 10.0],
	["mid", 760.0, 60.0, 0.20, 2.0],
	["near", 640.0, 0.0, 0.06, -4.0],
]

var near := 0.0:
	set(v):
		near = v
		_place()

var _cards: Array[MeshInstance3D] = []
var _glow: MeshInstance3D

func _ready() -> void:
	for c: Array in CARDS:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(c[1], c[1] * 1152.0 / 4096.0)
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/city_card.gdshader")
		m.set_shader_parameter("paint", load("res://models/city/city_%s.png" % c[0]))
		m.set_shader_parameter("haze", c[3])
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 300.0
		add_child(mi)
		_cards.append(mi)
	# All those lamps on the underside of the clouds.
	_glow = MeshInstance3D.new()
	var g := QuadMesh.new()
	g.size = Vector2(1500, 460)
	_glow.mesh = g
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/city_glow.gdshader")
	_glow.material_override = gm
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.extra_cull_margin = 300.0
	add_child(_glow)
	_place()

func _place() -> void:
	if _cards.is_empty():
		return
	var k := smoothstep(0.0, 1.0, near)
	for i in _cards.size():
		var tall: float = CARDS[i][1] * 1152.0 / 4096.0
		var big := lerpf(0.55, 1.0, k)
		# Comes up from behind the curve of the land.
		_cards[i].scale = Vector3(big, big, 1)
		_cards[i].position = Vector3(0, tall * big * (0.5 - 0.95 * (1.0 - smoothstep(0.0, 0.8, near))) + float(CARDS[i][4]), -float(CARDS[i][2]))
		(_cards[i].material_override as ShaderMaterial).set_shader_parameter("show", clampf(near * 3.0 - 0.1 * i, 0.0, 1.0))
	_glow.position = Vector3(0, 90, -150)
	(_glow.material_override as ShaderMaterial).set_shader_parameter("power", lerpf(0.0, 0.55, smoothstep(0.0, 0.6, near)))
