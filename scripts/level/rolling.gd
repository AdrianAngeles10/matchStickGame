class_name Rolling
extends Node3D
## A wheel. Turns with the speed of the train, or at its own pace.

@export var radius := 2.2
## Seconds for one turn. 0: as fast as the train rolls.
@export var seconds := 0.0
@export_range(0.0, 1.0) var phase := 0.0

var _train: TrainRide
var _clock := 0.0

func _ready() -> void:
	_train = TrainRide.find(self)
	_clock = phase * seconds

func _physics_process(delta: float) -> void:
	if seconds > 0.0:
		# Same clock as the driving rods, so the pins stay under them.
		_clock += delta
		rotation.x = PI * 0.5 - _clock / seconds * TAU
	elif _train:
		# Past about this speed it would look like it turns backwards.
		rotation.x = wrapf(rotation.x - minf(_train.speed / radius, 17.0) * delta, -PI, PI)
