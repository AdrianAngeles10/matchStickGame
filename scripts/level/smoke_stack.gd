class_name SmokeStack
extends Node3D
## Smoke out of the engine's chimney. Trails back over the train, and thins out
## when the train slows down.

@export var size := 1.5

var _smoke: CPUParticles3D
var _train: TrainRide

func _ready() -> void:
	_train = TrainRide.find(self)
	_smoke = FX.sprite_particles(FX.Shape.PUFF, Color("4a4472"), 34, size, 2.6)
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_smoke.emission_sphere_radius = 1.2
	_smoke.spread = 9.0
	_smoke.gravity = Vector3(0, 1.5, 0)
	add_child(_smoke)

## No more smoke, and what there is is gone quickly.
func hold() -> void:
	_smoke.emitting = false
	_smoke.speed_scale = 3.5

func _process(_delta: float) -> void:
	var go := clampf(_train.speed / 46.0, 0.0, 1.0) if _train else 1.0
	_smoke.direction = Vector3(0, lerpf(1.0, 0.42, go), go)
	_smoke.initial_velocity_min = lerpf(4.0, 20.0, go)
	_smoke.initial_velocity_max = lerpf(6.0, 28.0, go)
