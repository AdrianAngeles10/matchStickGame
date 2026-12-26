@tool
class_name ClearWall
extends StaticBody3D
## An invisible wall. He can't get past it; shots and the view can.

@export var size := Vector3(10, 10, 1): set = _set_size
## Shows it as thin bars, so you can tell there's something there.
@export var bars := false
## A pane of glass (a roof over a street).
@export var glass := false

func _set_size(v: Vector3) -> void:
	size = v
	if is_node_ready():
		(get_node("_Shape") as CollisionShape3D).shape.set("size", v)

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	add_to_group("no_climb")
	var c := CollisionShape3D.new()
	c.name = "_Shape"
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	add_child(c)
	if glass:
		var pane := StandardMaterial3D.new()
		pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.cull_mode = BaseMaterial3D.CULL_DISABLED
		pane.albedo_color = Color(0.42, 0.55, 0.85, 0.10)
		CityKit.box(self, size, Vector3.ZERO, pane).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not bars:
		return
	var iron := CityKit.paint(Color("50588f"), 0.12)
	var side := size.z > size.x
	var long := maxf(size.x, size.z)
	var n := maxi(int(long / 1.4), 2)
	for i in n + 1:
		var k := (float(i) / n - 0.5) * long
		CityKit.box(self, Vector3(0.16, size.y, 0.16), Vector3(0, 0, k) if side else Vector3(k, 0, 0), iron)
	for y: float in [-0.5, 0.5]:
		CityKit.box(self, Vector3(0.24, 0.24, long) if side else Vector3(long, 0.24, 0.24), Vector3(0, y * size.y, 0), iron)
