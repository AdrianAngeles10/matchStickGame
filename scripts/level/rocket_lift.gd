@tool
class_name RocketLift
extends AnimatableBody3D
## A firework big enough to stand on. Light the fuse (or pull its cord), get on, hold
## tight. The node is the deck.

@export var size := Vector3(5, 0.8, 5)
@export var climb := 30.0
## Seconds between the spark and the bang.
@export var fuse := 3.2
@export var up_seconds := 2.0
## How long it hangs up there, wedged in, before it drops back down.
@export var stays := 5.0
@export var color := Color("a03038")
## Where the end of the fuse is, seen from the deck.
@export var fuse_end := Vector3(5, 0, 5)

## Its fuse can be hit and pulled like this one's node.
var body_radius := 0.8
var lit := 0.0
var _home := Vector3.ZERO
var _t := -1.0
var _spark: Node3D
var _tip: ShaderMaterial

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	_home = position
	Block.build(self, size, color)
	CityKit.disc(self, 1.9, 7.0, Vector3(0, -4.0, 0), CityKit.paint(Color("ffd766"), 0.3))
	for i in 3:
		CityKit.disc(self, 1.96, 0.6, Vector3(0, -1.8 - i * 2.0, 0), CityKit.paint(CityKit.RED, 0.3))
	_tip = CityKit.paint(CityKit.HOT, 0.8)
	var post := Node3D.new()
	post.top_level = true
	add_child(post)
	post.global_position = to_global(fuse_end)
	CityKit.box(post, Vector3(0.7, 1.3, 0.7), Vector3(0, 0.65, 0), CityKit.paint(Color("50588f"), 0.15))
	CityKit.disc(post, 0.4, 0.8, Vector3(0, 1.6, 0), _tip)
	_spark = post
	if not Engine.is_editor_hint():
		add_to_group("hittable")
		add_to_group("hookable")

func hit_center() -> Vector3:
	return _spark.global_position + Vector3.UP * 1.3

func hook_point() -> Vector3:
	return hit_center()

func hook_size() -> float:
	return 1.1

func wants_hit() -> bool:
	return lit <= 0.0 and _t < 0.0

func wants_hook() -> bool:
	return wants_hit()

func on_player_hit(p: Player) -> void:
	if p.flame == 0:
		CityKit.toast(self, "Ember is too weak")
		return
	spark()

func on_yank(_p: Player, _way: Vector3) -> void:
	spark()

func on_fire() -> void:
	spark()

func spark() -> void:
	if not wants_hit():
		return
	lit = fuse
	Sfx.play("ignite", 2.0, 1.4)
	CityKit.toast(self, "Get on!", 1.6)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if lit > 0.0:
		var before := lit
		lit -= delta
		var at := _spark.global_position.lerp(global_position + Vector3.DOWN * 1.0, 1.0 - lit / fuse)
		if fmod(lit, 0.05) < delta:
			FX.sparks(at + Vector3.UP * 0.6, Vector3.UP, FX.GOLD, 5, 6.0, 80.0)
		if ceili(before * 2.0) != ceili(lit * 2.0):
			Sfx.play("flick", -4.0, 1.8)
		if lit <= 0.0:
			_t = 0.0
			Sfx.play("wall_boom", 0.0, 1.4, 0.0)
			Sfx.play("flame_breath", 2.0, 1.1)
			FX.shake(0.7)
			FX.dust(global_position + Vector3.DOWN * 5.0, 24, 11.0)
		return
	if _t < 0.0:
		return
	_t += delta
	var k := clampf(_t / up_seconds, 0.0, 1.0)
	if _t > up_seconds + stays:
		k = 1.0 - clampf((_t - up_seconds - stays) / 2.5, 0.0, 1.0)
		if k <= 0.0:
			_t = -1.0
	position = _home + Vector3.UP * climb * (1.0 - pow(1.0 - k, 2.2) if _t <= up_seconds + stays else smoothstep(0.0, 1.0, k))
	if _t >= 0.0 and _t < up_seconds:
		FX.burst(global_position + Vector3.DOWN * 7.5, [FX.GOLD, FX.EMBER, FX.RED].pick_random(), 2, 6.0, 0.6, FX.Shape.FLAME, -6.0)
