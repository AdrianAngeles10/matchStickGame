class_name Portrait
extends TextureRect
## A live close-up of a character's game model, used in dialogue.

const SIZE := 1000

var who := ""
var face := 0
var talking := false

var _view: SubViewport
var _model: Node3D
var _look: ToonLook
var _time := 0.0

func setup(character: String, on_left: bool) -> void:
	who = character
	var info: Dictionary = Cast.WHO[character]
	_view = SubViewport.new()
	_view.size = Vector2i(SIZE, SIZE)
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, -0.6, 0)
	_view.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26
	cam.position = Vector3(0, info.eye, info.back)
	_view.add_child(cam)
	_model = (load(info.model) as PackedScene).instantiate()
	# The models look away from the camera by default; turn them round, then
	# toward whoever they are talking to.
	_model.rotation.y = PI + (info.turn if on_left else -info.turn)
	_view.add_child(_model)
	_look = ToonLook.evolved(_model, info.height) if info.get("evolved", false) else ToonLook.new(_model, info.height)
	_look.flame.set_shader_parameter("heat", 0.5)
	for joint in info.pose:
		(_model.find_child(joint) as Node3D).rotation = info.pose[joint]
	if info.get("candle", false):
		NPC.light_wick(_model)
	texture = _view.get_texture()
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_time += delta
	_look.update(face, delta)
	# Breathes when quiet, bobs while speaking.
	var bob := absf(sin(_time * 13.0)) * 0.035 if talking else sin(_time * 2.2) * 0.008
	_model.scale = Vector3(1.0 - bob * 0.5, 1.0 + bob, 1.0 - bob * 0.5)
