class_name Uncoupler
extends PuzzleSwitch
## Cuts loose everything behind you. Once its inputs are on, the listed parts
## of the level roll away into the dark, and then it turns on.

@export var inputs: Array[NodePath] = []
@export var cars: Array[NodePath] = []
## Where the camera stands to watch them go, and what it looks at.
@export var camera_from := Vector3(9, 6, -12)
@export var camera_at := Vector3(0, 2, 20)

var _gone := 0.0
var _rolling := false
var _speed := 0.0

func _ready() -> void:
	PuzzleSwitch.listen(self, inputs, false, func(on: bool) -> void:
		if on and not _rolling:
			_let_go())

func _let_go() -> void:
	_rolling = true
	var level := get_tree().get_first_node_in_group("level") as Level
	var p := level.player
	var cam := p.camera_rig
	for path in cars:
		for n in get_node(path).find_children("*", "", true, false):
			# Nobody rides along, and nothing back there is listening any more.
			if n is EnemyBase:
				n.respawn_time = 0.0
				n.dead = true
				n.visible = false
				n.set_physics_process(false)
			elif n is RoofWalk or n is Checkpoint or n is ArenaWaves or n is QuietRoom or n is Curio:
				n.set_physics_process(false)
				n.remove_from_group("npc")
	p.held = true
	p.locked_on = null
	level.get_node("HUD").cutscene(true)
	Sfx.play("grate_clang", 5.0, 0.7)
	Sfx.play("wall_boom", -3.0, 1.2)
	FX.shake(0.7)
	FX.sparks(global_position, Vector3.BACK + Vector3.UP * 0.5, FX.GOLD, 40, 20.0, 60.0)
	cam.film(to_global(camera_from), to_global(camera_at), 62.0)
	await level._pause(2.6)
	cam.film(to_global(camera_from + Vector3(-3, 3, 0)), to_global(camera_at + Vector3(0, 0, 40)), 48.0, 1.2)
	await level._pause(1.9)
	cam.stop_film(0.0)
	level.get_node("HUD").cutscene(false)
	p.held = false
	set_active(true)

## As if it had all happened long ago (for jumping ahead).
func gone() -> void:
	if active or _rolling:
		return
	for path in cars:
		var n := get_node_or_null(path)
		if n:
			n.queue_free()
	cars.clear()
	set_physics_process(false)
	_rolling = true
	set_active(true)

func _physics_process(delta: float) -> void:
	if not _rolling:
		return
	_speed = minf(_speed + 6.5 * delta, 40.0)
	_gone += _speed * delta
	for path in cars:
		var n := get_node_or_null(path) as Node3D
		if n:
			n.position.z += _speed * delta
	if _gone > 420.0:
		_rolling = false
		set_physics_process(false)
		for path in cars:
			var n := get_node_or_null(path)
			if n:
				n.queue_free()
