@tool
class_name PullBridge
extends PuzzleSwitch
## A long bridge that stands on end on the far side. Hook the handle at its top
## and haul: it leans, it tips, and down it comes across the gap. Let go before
## it tips and it swings back up. The node is the hinge; the bridge comes down
## toward +Z.

@export var size := Vector3(6, 1.0, 40)
@export var color := Color("7a4a3a")
## How far it's leaning over to start with, in degrees. 0 is straight up.
@export var lean := 4.0
## How far down it ends, in degrees. 90 is level, less is a ramp.
@export var down := 90.0
## Seconds of hauling until it tips.
@export var haul := 1.1
## A round tower or chimney that topples, instead of a plank.
@export var round_shape := false
## Rails along both sides.
@export var rails := true

var angle := 0.0
var _body: AnimatableBody3D
var _handle: Node3D
var _paint: ShaderMaterial
var _pulled := 0.0
var _speed := 0.0
var _falling := false
var _slack := true
var _groan := 0.0

func _ready() -> void:
	angle = lean
	_body = AnimatableBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	_body.sync_to_physics = false
	_body.add_to_group("no_climb")
	_body.add_to_group("no_hook")
	add_child(_body)
	# Built standing up, on his side of the hinge. Once it's down the hinge line is
	# level with the side he walks on.
	if round_shape:
		Block.build(_body, Vector3(size.x, size.z, size.x), color, true, Vector3(0, size.z * 0.5, size.x * 0.5))
	else:
		Block.build(_body, Vector3(size.x, size.z, size.y), color, false, Vector3(0, size.z * 0.5, size.y * 0.5))
		if rails:
			for s: float in [-1.0, 1.0]:
				CityKit.box(_body, Vector3(0.35, size.z, 0.9), Vector3(s * (size.x * 0.5 - 0.27), size.z * 0.5, -0.47), CityKit.paint(CityKit.HOT, 0.25))
			for i in int(size.z / 5.0):
				CityKit.box(_body, Vector3(size.x - 0.8, 0.5, 0.12), Vector3(0, 2.5 + i * 5.0, size.y + 0.03), CityKit.paint(color.darkened(0.35), 0.05))
	_handle = Node3D.new()
	_body.add_child(_handle)
	_handle.position = Vector3(0, size.z - 1.6, (size.x if round_shape else size.y) + 0.9)
	_paint = CityKit.paint(CityKit.RED, 0.6 if size.z < 45.0 else 0.95)
	# Bigger on the long ones, or you'd never see it from the other roof.
	CityKit.hoop(_handle, _big(), Vector3.ZERO, _paint, 0.22 * _big())
	_place()
	if not Engine.is_editor_hint():
		add_to_group("hookable")

func _place() -> void:
	_body.rotation.x = deg_to_rad(angle)

func hook_point() -> Vector3:
	return _handle.global_position if _handle else global_position

func hook_size() -> float:
	return 1.5 * _big()

func _big() -> float:
	return clampf(size.z / 34.0, 1.0, 1.8)

## It can be seen from a long way off, so it can be hooked from there.
func hook_reach() -> float:
	return maxf(66.0, size.z * 1.6)

func hook_kind() -> String:
	return "pull"

func wants_hook() -> bool:
	return not active and not _falling

func on_pull(_p: Player, delta: float) -> bool:
	if active or _falling:
		return true
	_slack = false
	_pulled += delta
	var k := clampf(_pulled / haul, 0.0, 1.0)
	angle = lean + 13.0 * k * k + sin(_pulled * 31.0) * 0.35
	_place()
	if _pulled >= haul:
		_falling = true
		_speed = 16.0
		angle = lean + 13.0
		Sfx.play_at("rope_creak", hook_point(), 8.0, 0.6)
		FX.shake(0.25)
		return true
	return false

func on_slack() -> void:
	_slack = true

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or active:
		return
	if _falling:
		# The longer it is, the longer it takes to come down.
		_speed += 95.0 * minf(1.0, sqrt(42.0 / size.z)) * sin(deg_to_rad(maxf(angle, 14.0))) * delta
		angle += _speed * delta
		if angle >= down:
			angle = down
			_place()
			_slam()
			return
		_place()
		_knock()
	elif _slack and angle > lean:
		_pulled = maxf(_pulled - delta * 1.6, 0.0)
		angle = move_toward(angle, lean, 18.0 * delta)
		_place()

## Better not to stand under it.
func _knock() -> void:
	var p := CityKit.hero(self)
	if p == null or p.dead or angle < 50.0:
		return
	var l := _body.to_local(p.global_position + Vector3.UP * 1.2)
	if absf(l.x) < size.x * 0.5 + 0.4 and l.y > 1.0 and l.y < size.z + 0.5 and l.z > size.y - 0.4 and l.z < size.y + 2.0:
		p.global_position += global_basis.x.normalized() * (signf(l.x + 0.01) * (size.x * 0.5 + 0.9) - l.x)
		p.velocity = global_basis.x.normalized() * signf(l.x + 0.01) * 9.0 + Vector3.UP * 4.0

func _slam() -> void:
	set_active(true)
	CityKit.repaint(_paint, CityKit.HOT, 0.8)
	Sfx.play_at("slam", hook_point(), 8.0, 0.7)
	Sfx.play("wall_boom", 0.0, 0.8, 0.0)
	FX.shake(0.85)
	var n := int(size.z / 6.0)
	for i in n + 1:
		var at := _body.to_global(Vector3(0, size.z * i / float(n), 0))
		FX.dust(at + global_basis.x * size.x * 0.4, 6, 7.0)
		FX.dust(at - global_basis.x * size.x * 0.4, 6, 7.0)
	# Bounces once, in the hinge.
	var tw := create_tween()
	tw.tween_property(_body, "rotation:x", deg_to_rad(down - 2.2), 0.10).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_body, "rotation:x", deg_to_rad(down), 0.12).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
