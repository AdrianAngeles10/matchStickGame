@tool
class_name Press
extends AnimatableBody3D
## Stamping press. Hangs `lift` above the floor, shakes, then slams down.
## Under it: half your health. On top of it: a lift. Place the node on the floor.

@export var size := Vector3(6, 4, 5)
@export var lift := 7.0
@export var color := Color("7a3b45")
@export var damage := 4
@export var seconds_up := 1.5
@export var seconds_down := 0.45
## Seconds it is ahead, so a row of them goes off one after another.
@export var offset := 0.0
## Another head for it, made for 6.4 x 4 x 5.
@export var skin: PackedScene

const WIDE := preload("res://models/works/press_wide.glb")
const SQUARE := preload("res://models/works/press_square.glb")
const WARN := 0.45
const FALL := 0.10
const RISE := 0.75

var _clock := 0.0
var _stop := 0.0
var _home: Transform3D
var _slammed := false

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	Block.build(self, size, color, false, Vector3(0, lift + size.y * 0.5, 0))
	# The head with its striped edge, so the business end is easy to read.
	var square := size.x < size.z * 1.6
	if skin:
		Block.dress(self, skin, Vector3(0, lift, 0), 0.0, size / Vector3(6.4, 4, 5))
	else: Block.dress(self, SQUARE if square else WIDE, Vector3(0, lift, 0), 0.0, size / (Vector3(9, 5, 9) if square else Vector3(14, 5, 5)))
	add_to_group("no_climb")
	_home = transform
	_clock = offset

func cycle() -> float:
	return seconds_up + WARN + FALL + seconds_down + RISE

## Seconds until it starts falling. Used by the playtest bot.
func time_left() -> float:
	var hit := seconds_up + WARN
	return hit - _clock if _clock < hit else cycle() - _clock + hit

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock += delta
	if _clock >= cycle():
		_clock -= cycle()
		_slammed = false
	var c := _clock
	var down := 0.0
	var shiver := 0.0
	if c < seconds_up:
		down = 0.0
	elif c < seconds_up + WARN:
		shiver = sin(c * 90.0) * 0.07
		down = -0.35 * smoothstep(0.0, 1.0, (c - seconds_up) / WARN)
	elif c < seconds_up + WARN + FALL:
		down = lerpf(-0.35, lift, pow((c - seconds_up - WARN) / FALL, 1.6))
	elif c < seconds_up + WARN + FALL + seconds_down:
		down = lift
		if not _slammed:
			_land()
	else:
		down = lerpf(lift, 0.0, smoothstep(0.0, 1.0, (c - seconds_up - WARN - FALL - seconds_down) / RISE))
	# Somebody under it stops it just above the floor.
	if c >= seconds_up + WARN and not _slammed:
		_crush()
	if _stop > 0.0:
		down = minf(down, lift - _stop)
		if c > cycle() - RISE * 0.5:
			_stop = 0.0
	transform = _home.translated_local(Vector3(shiver, -down, 0))

func _under(at: Vector3, room := 0.45) -> bool:
	var l := _home.affine_inverse() * (get_parent() as Node3D).to_local(at)
	return absf(l.x) < size.x * 0.5 + room and absf(l.z) < size.z * 0.5 + room and l.y > -1.0 and l.y < lift - 0.5

func _crush() -> void:
	for n in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("enemy"):
		var b := n as CharacterBody3D
		# Beaten enemies stay in the scene, out of sight: they don't count.
		if b == null or b.dead or not _under(b.global_position):
			continue
		if b is Player:
			_stop = 2.0
			var out: Vector3 = b.global_position - global_position
			out.y = 0.0
			out = out.normalized() if out.length() > 0.2 else Vector3.BACK
			if b.take_hit(b.global_position - out, damage, false):
				b.velocity = out * 15.0 + Vector3.UP * 4.0
				b.visual.kick_stretch(-9.0)
		elif b is EnemyBase:
			b.take_hit(6, Vector3.ZERO, 0.0, false)
			# Flattened: nothing left to hold it up.
			_stop = 0.0 if b.dead else 2.0

func _land() -> void:
	_slammed = true
	Sfx.play_at("slam", global_position, 2.0, 0.6)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p:
		var d := p.global_position.distance_to(global_position)
		if d < 26.0:
			FX.shake(0.35 * (1.0 - d / 26.0))
			FX.dust(global_position + Vector3(0, 0.1, 0), 12, 9.0)
