class_name ToonLook
extends RefCounted
## Puts the ink-and-palette look on an imported Blender model and controls it:
## drawn expressions, hit flash, and the soft-body bend.

enum Face { NORMAL, BLINK, HURT, ATTACK }

const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/toon_outline.gdshader")
const FLAME := preload("res://shaders/flame.gdshader")
const LAVA := preload("res://shaders/lava.gdshader")
const PALETTE := preload("res://models/textures/palette.png")
const FACES := preload("res://models/textures/faces.png")
const FACES_EVOLVED := preload("res://models/textures/faces_evolved.png")
const WINGS_EVOLVED := preload("res://models/textures/moth_wing_evolved.png")
const WINGS := preload("res://models/textures/moth_wing.png")

var flame: ShaderMaterial
var lava: ShaderMaterial
var _all: Array[ShaderMaterial] = []
var _faces: Array[ShaderMaterial] = []
var _body: Array[ShaderMaterial] = []
var _blink := randf_range(1.0, 4.0)
var _flash := 0.0

## The look for the evolved monsters: angrier faces, gold-edged wings.
static func evolved(model: Node, height := 1.6) -> ToonLook:
	return ToonLook.new(model, height, FACES_EVOLVED, WINGS_EVOLVED)

func _init(model: Node, height := 1.6, faces: Texture2D = FACES, wings: Texture2D = WINGS) -> void:
	var ink := ShaderMaterial.new()
	ink.shader = OUTLINE
	var body := _toon(0, null)
	body.next_pass = ink
	var face := _toon(1, faces)
	var wing := _toon(2, wings)
	wing.next_pass = ink
	flame = ShaderMaterial.new()
	flame.shader = FLAME
	lava = ShaderMaterial.new()
	lava.shader = LAVA
	_all = [body, face, wing, ink, lava]
	_body = [body, wing, lava]
	_faces = [face]
	set_param("height", height)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var n := src.resource_name if src else ""
			var m: Material = body
			if n.begins_with("Drawn"): m = face
			elif n.begins_with("Wing"): m = wing
			elif n.begins_with("Flame"): m = flame
			elif n.begins_with("Lava"): m = lava
			mi.set_surface_override_material(i, m)
			if m == flame:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _toon(mode: int, tex: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("palette", PALETTE)
	m.set_shader_parameter("mode", mode)
	if tex:
		m.set_shader_parameter("drawn", tex)
	return m

func set_param(param: String, value: Variant) -> void:
	for m in _all:
		m.set_shader_parameter(param, value)

func flash(amount := 1.0) -> void:
	_flash = amount

## Call every frame. Blinks by itself while the face is NORMAL.
func update(face: int, delta: float) -> void:
	_blink -= delta
	if _blink < -0.11:
		_blink = randf_range(1.5, 5.0)
	if face == Face.NORMAL and _blink < 0.0:
		face = Face.BLINK
	for m in _faces:
		m.set_shader_parameter("expression", float(face))
	_flash = move_toward(_flash, 0.0, 9.0 * delta)
	for m in _body:
		m.set_shader_parameter("flash", 1.0 if _flash > 0.35 else 0.0)
