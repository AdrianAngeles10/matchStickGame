class_name ShockWave
extends MeshInstance3D
## A ring that runs along the floor. Jump over it.
##     ShockWave.send(parent, at, how far, meters per second, damage)

static var _strip: ArrayMesh

var far := 12.0
var pace := 15.0
var damage := 1
var _r := 0.6
var _hit := false
var _m: ShaderMaterial

static func send(parent: Node, at: Vector3, reach: float, speed: float, hurt := 1, hot := false) -> ShockWave:
	var w := ShockWave.new()
	w.far = reach
	w.pace = speed
	w.damage = hurt
	w.add_to_group("boss_mess")
	w.mesh = _ring()
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.custom_aabb = AABB(Vector3(-reach, -1, -reach), Vector3(reach * 2.0, 4, reach * 2.0))
	w._m = ShaderMaterial.new()
	w._m.shader = preload("res://shaders/wave.gdshader")
	w._m.set_shader_parameter("front", FX.GOLD if hot else FX.BONE)
	w._m.set_shader_parameter("back", FX.RED if hot else FX.SMOKE)
	w.material_override = w._m
	parent.add_child(w)
	w.global_position = at
	return w

static func _ring() -> ArrayMesh:
	if _strip:
		return _strip
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 120
	for i in n:
		for j in 2:
			var a := Vector2(float(i) / n, j * 0.5)
			var b := Vector2(float(i + 1) / n, j * 0.5)
			var c := Vector2(float(i + 1) / n, j * 0.5 + 0.5)
			var d := Vector2(float(i) / n, j * 0.5 + 0.5)
			for uv: Vector2 in [a, b, c, a, c, d]:
				st.set_uv(uv)
				st.add_vertex(Vector3(cos(uv.x * TAU), 0, sin(uv.x * TAU)))
	_strip = st.commit()
	return _strip

func _physics_process(delta: float) -> void:
	_r += pace * delta
	if _r > far:
		queue_free()
		return
	_m.set_shader_parameter("radius", _r)
	_m.set_shader_parameter("fade", smoothstep(far * 0.75, far, _r))
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.dead or _hit or _r > far * 0.96:
		return
	var to := p.global_position - global_position
	var off := absf(Vector2(to.x, to.z).length() - (_r - 0.4))
	if off > 0.65:
		return
	if to.y > -1.0 and to.y < 0.65:
		_hit = p.take_hit(global_position, damage)
	elif to.y >= 0.65 and to.y < 5.0:
		p.near_miss(true)
