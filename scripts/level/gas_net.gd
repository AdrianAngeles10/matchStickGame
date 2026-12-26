@tool
class_name GasNet
extends PuzzleSwitch
## Gas pipes on a wall. Valves let it through or send it another way; lamps burn
## where it arrives. Turns on once every lamp burns. The pipes lie in this node's
## XY plane.

## Where the joints are.
@export var joints: PackedVector2Array = []
## One pipe each: "0 1" always open, "1 2 v0" open while valve 0 is on,
## "1 3 !v0" while it's off.
@export var pipes: PackedStringArray = []
@export var valves: Array[NodePath] = []
## Joints with a lamp on them. Joint 0 is where the gas comes in.
@export var lamps: PackedInt32Array = []

var burning: PackedInt32Array = []
var _tubes: Array[ShaderMaterial] = []
var _bulbs: Array[ShaderMaterial] = []
var _lights: Array[OmniLight3D] = []

func _ready() -> void:
	for q in pipes:
		var w := q.split(" ")
		var m := CityKit.paint(PIPE, 0.35)
		var a := joints[int(w[0])]
		var b := joints[int(w[1])]
		CityKit.rod(self, 0.16, Vector3(a.x, a.y, 0.2), Vector3(b.x, b.y, 0.2), m)
		_tubes.append(m)
		if w.size() > 2:
			# A colored ring that says which valve this one listens to.
			var n := int(w[2].trim_prefix("!").trim_prefix("v"))
			var mid := (a + b) * 0.5
			var r := CityKit.rod(self, 0.36, Vector3(mid.x, mid.y, 0.2) - Vector3(b.x - a.x, b.y - a.y, 0).normalized() * 0.3, Vector3(mid.x, mid.y, 0.2) + Vector3(b.x - a.x, b.y - a.y, 0).normalized() * 0.3, CityKit.paint(PAINTS[n % PAINTS.size()], 0.7))
			r.name = "Ring%d" % _tubes.size()
	for j in joints:
		CityKit.disc(self, 0.26, 0.5, Vector3(j.x, j.y, 0.2), CityKit.paint(CityKit.INK, 0.0)).basis = Basis(Vector3.RIGHT, PI * 0.5)
	for i in lamps:
		var at := Vector3(joints[i].x, joints[i].y, 0.7)
		var m := CityKit.paint(PIPE, 0.35)
		CityKit.disc(self, 0.7, 1.3, at, m)
		_bulbs.append(m)
		var l := OmniLight3D.new()
		l.light_color = Color("ffc060")
		l.omni_range = 16.0
		l.light_energy = 0.0
		l.position = at + Vector3(0, 0, 1.0)
		add_child(l)
		_lights.append(l)
	if Engine.is_editor_hint():
		return
	for v in valves:
		(get_node(v) as PuzzleSwitch).changed.connect(func(_on: bool) -> void: _flow())
	_flow.call_deferred()

## The colors of the valves, in order.
const PIPE := Color("7d84ba")
const PAINTS := [Color("e2574c"), Color("4fb6c6"), Color("ffd766"), Color("9a6cd0"), Color("7fc46a")]

func open_pipe(i: int) -> bool:
	var w := pipes[i].split(" ")
	if w.size() < 3:
		return true
	var not_ := w[2].begins_with("!")
	var v := get_node(valves[int(w[2].trim_prefix("!").trim_prefix("v"))]) as PuzzleSwitch
	return v.active != not_

func _flow() -> void:
	var full := {0: true}
	var grew := true
	while grew:
		grew = false
		for i in pipes.size():
			var w := pipes[i].split(" ")
			var a := int(w[0])
			var b := int(w[1])
			if open_pipe(i) and full.has(a) != full.has(b):
				full[a] = true
				full[b] = true
				grew = true
	for i in pipes.size():
		var w := pipes[i].split(" ")
		var on := open_pipe(i) and full.has(int(w[0]))
		CityKit.repaint(_tubes[i], Color("f5932a") if on else PIPE, 0.8 if on else 0.35)
	burning = []
	for i in lamps.size():
		var on := full.has(lamps[i])
		if on:
			burning.append(i)
		if on and _lights[i].light_energy < 0.1:
			Sfx.play_at("ignite", _lights[i].global_position, 0.0, 1.2)
		CityKit.repaint(_bulbs[i], CityKit.HOT if on else PIPE, 1.0 if on else 0.35)
		_lights[i].light_energy = 3.0 if on else 0.0
	if burning.size() == lamps.size():
		set_active(true)
		CityKit.toast(self, "All burning", 1.6)
