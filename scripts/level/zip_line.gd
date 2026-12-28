@tool
class_name ZipLine
extends Node3D
## A washing line to slide down. E grabs the hook at this end, Space lets go early.
## The node is where he stands to grab it. How he hangs there is in
## matchstick_model.gd (_line_pose), how he swings under it is down here.

## The far end, seen from here: where his feet end up.
@export var to := Vector3(0, -10, -40)
@export var speed := 21.0
@export var hook := 3.2
@export var words := "Grab"

## The bar under the line, and how far his feet are below it when he hangs on it.
const BAR := 0.7
const HANG := 1.88
## The hop up to it.
const HOP := 0.20

## Seconds since he grabbed it, and until he's there.
var time := 0.0
var left := 9.0
## How far he swings out under the bar: x to the front, y to the side. Radians.
var swing := Vector2.ZERO

var _k := -1.0
var _p: Player
var _far := 1.0
var _handle: Node3D
var _pace := 0.0
var _swing_v := Vector2.ZERO
var _from := Vector3.ZERO
var _hum: AudioStreamPlayer
var _back: Tween

func _ready() -> void:
	var line := CityKit.paint(Color("e8b06c"), 0.4)
	var a := Vector3(0, hook, 0)
	var b := to + Vector3(0, hook, 0)
	var mid := (a + b) * 0.5 + Vector3.DOWN * 0.6
	CityKit.rod(self, 0.07, a, mid, line)
	CityKit.rod(self, 0.07, mid, b, line)
	var post := CityKit.paint(Color("50588f"), 0.12)
	CityKit.disc(self, 0.18, hook + 0.6, a - Vector3(0, (hook - 0.6) * 0.5, 0) + Vector3(1.1, 0, 0), post)
	CityKit.box(self, Vector3(1.4, 0.2, 0.2), Vector3(0.5, hook + 0.2, 0), post)
	_handle = Node3D.new()
	add_child(_handle)
	_handle.position = a
	# Square to the line, whichever way that goes.
	_handle.rotation.y = atan2(-to.x, -to.z)
	var hot := CityKit.paint(CityKit.HOT, 0.6)
	CityKit.box(_handle, Vector3(0.78, 0.09, 0.09), Vector3(0, -BAR, 0), hot)
	CityKit.box(_handle, Vector3(0.10, BAR, 0.10), Vector3(0, -BAR * 0.5, 0), hot)
	CityKit.box(_handle, Vector3(0.16, 0.26, 0.42), Vector3(0, 0.02, 0), post)
	_far = to.length()
	if not Engine.is_editor_hint():
		add_to_group("usable")
		_hum = Sfx.make_loop("reel_loop", self, -60.0)

func use_spot(_who: Player) -> Vector3:
	return global_position + Vector3.UP if _k < 0.0 else Vector3.INF

func use_word() -> String:
	return words

func use(p: Player) -> void:
	if _back:
		_back.kill()
	_handle.position = Vector3(0, hook, 0)
	_p = p
	_k = 0.0
	_pace = 0.0
	time = 0.0
	left = 9.0
	swing = Vector2(-0.10, 0.0)
	_swing_v = Vector2.ZERO
	_from = p.global_position
	p.line = self
	p.held = true
	p.velocity = Vector3.ZERO
	p.surfing = false
	var way := global_basis * to
	p.facing = Vector3(way.x, 0, way.z).normalized()
	p.visual.grab_line(self)
	Sfx.play("jump", -7.0, 1.15)

## The middle of the bar he hangs on.
func bar() -> Vector3:
	return _handle.global_position + Vector3.DOWN * BAR

## Moves him along. Called by the player instead of running and falling.
func carry(p: Player, delta: float) -> void:
	var before := time
	time += delta
	var way := global_basis * to
	var grip := Vector3.UP * (hook - BAR - HANG)
	if time < HOP:
		# Up to the bar.
		var k := time / HOP
		var up := _from.lerp(global_position + grip, k * k * (3.0 - 2.0 * k))
		p.velocity = (up - p.global_position) / delta
		return
	if before < HOP:
		Sfx.play("shink", 0.0, 1.2)
		Sfx.play("rope_creak", -6.0, 1.2)
		FX.sparks(_handle.global_position, Vector3.UP, FX.GOLD, 8, 6.0, 60.0)
		p.visual.kick_stretch(3.0)
		p.camera_rig.kick(4.0)
		_pace = 5.0
		_swing_v.x = -2.2
	var was := _pace
	_pace = move_toward(_pace, speed, 26.0 * delta)
	_k = minf(_k + _pace * delta / _far, 1.0)
	left = (1.0 - _k) * _far / maxf(_pace, 1.0)
	# He hangs on it like a bell: left behind when it pulls away, then swinging
	# to and fro under it. Steering sways him to the side.
	var steep := clampf(-way.normalized().y, 0.0, 0.6)
	var wind := minf(_pace * _pace * 0.00026, 0.18)
	var rest := steep * 0.30 - wind
	var side := Input.get_axis("move_left", "move_right") if not p.dead else 0.0
	var pull := (_pace - was) / delta
	_swing_v.x += (-21.0 * (swing.x - rest) - 0.7 * _swing_v.x - pull * 0.36) * delta
	_swing_v.y += (-15.0 * (swing.y - side * 0.42) - 2.2 * _swing_v.y) * delta
	# He keeps it going with a push of his legs every time he comes through.
	if swing.x < rest and swing.x + _swing_v.x * delta >= rest and left > 0.5:
		_swing_v.x = maxf(_swing_v.x, 2.7)
	# Feet first at the end.
	if left < 0.42:
		_swing_v.x += 24.0 * delta
	swing = (swing + _swing_v * delta).clamp(Vector2(-0.85, -0.6), Vector2(1.0, 0.6))
	var at := global_position + way * _k + Vector3.DOWN * sin(_k * PI) * 0.6
	if p.global_position.distance_to(at + grip) > 1.2 and time > HOP + 0.1:
		p.global_position = at + grip
	p.velocity = (at + grip - p.global_position) / delta
	p.facing = Vector3(way.x, 0, way.z).normalized()
	_handle.global_position = at + Vector3.UP * hook
	if fmod(_k * _far, 1.2) < _pace * delta:
		FX.sparks(_handle.global_position, -way.normalized() + Vector3.UP * 0.4, FX.GOLD, 3, 7.0, 40.0)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var on := _k >= 0.0 and time > HOP
	_hum.volume_db = move_toward(_hum.volume_db, -11.0 if on else -60.0, (500.0 if on else 260.0) * delta)
	_hum.pitch_scale = 0.75 + _pace / 40.0
	if on and not _hum.playing:
		_hum.play()
	elif _hum.volume_db <= -58.0 and _hum.playing:
		_hum.stop()
	if _k < 0.0:
		return
	if not is_instance_valid(_p) or _p.dead or _p.line != self:
		lose()
		return
	if _k >= 1.0 or (time > HOP + 0.15 and Input.is_action_just_pressed("jump")):
		_leave(_k < 1.0)

## Off he goes: a big jump if he let go early, a somersault down onto his feet at
## the end.
func _leave(early: bool) -> void:
	var p := _p
	var way := (global_basis * to).normalized()
	var pace := _pace
	lose()
	p.held = false
	p.velocity = way * pace * 0.7
	p.velocity.y = 13.0 if early else 7.5
	p._air_jump = true
	p._air_dash = true
	p.visual.drop_line(early)
	p.camera_rig.kick(5.0 if early else 3.0)
	Sfx.play("whoosh", -5.0, 1.1)
	FX.star(bar(), 0.8, FX.WHITE, FX.GOLD, 0.12)

## Nobody's on it any more.
func lose() -> void:
	if _k < 0.0:
		return
	_k = -1.0
	if is_instance_valid(_p) and _p.line == self:
		_p.line = null
		_p.visual.line = null
	_back = _handle.create_tween()
	_back.tween_property(_handle, "position", Vector3(0, hook, 0), 1.2).set_delay(0.3)
