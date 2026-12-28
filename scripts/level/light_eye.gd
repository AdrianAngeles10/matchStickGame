@tool
class_name LightEye
extends PuzzleSwitch
## Opens when a LightBeam falls on it, and stays open. It looks toward +Z.

@export var radius := 1.1

var _seen := 0.0
var _lid: ShaderMaterial
var _dot: ShaderMaterial

func _ready() -> void:
	var turn := Basis(Vector3.RIGHT, PI * 0.5)
	_lid = CityKit.paint(Color("50588f"), 0.15)
	_dot = CityKit.paint(CityKit.DULL, 0.2)
	for q: Array in [[1.15, 0.4, CityKit.paint(CityKit.INK, 0.0), 0.0], [1.0, 0.5, _lid, 0.08], [0.62, 0.6, CityKit.paint(CityKit.BONE, 0.3), 0.16], [0.36, 0.7, _dot, 0.23]]:
		CityKit.disc(self, radius * float(q[0]), q[1], Vector3(0, 0, q[3]), q[2]).basis = turn
	if not Engine.is_editor_hint():
		CityKit.solid(self, Vector3(radius * 2.0, radius * 2.0, 0.6))

## The beam says this, over and over, as long as it's on it.
func shine() -> void:
	if active:
		return
	_seen += 0.1
	CityKit.repaint(_dot, CityKit.HOT, clampf(_seen, 0.2, 1.0))
	if _seen >= 0.8:
		set_active(true)
		CityKit.repaint(_lid, CityKit.HOT, 0.7)
		Sfx.play("ignite", 1.0, 1.4)
		FX.star(global_position, radius * 2.0, FX.WHITE, FX.GOLD, 0.2)

func _physics_process(delta: float) -> void:
	if not active and _seen > 0.0:
		_seen = maxf(_seen - delta, 0.0)
