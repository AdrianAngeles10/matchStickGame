class_name SquishBody
extends RefCounted
## Spring physics for soft things. Feed it the body's velocity every tick: the
## top drags behind, landings flatten it, hits dent it, and it wobbles back.

var stiffness := 150.0
var damping := 7.0
var sway := 0.055        ## how far sideways changes in speed throw the top
var bounce := 0.16       ## how hard vertical impacts flatten it

var lean := Vector3.ZERO
var squash := 0.0
var dent := Vector3.ZERO
var dent_pos := Vector3.ZERO
var _lean_v := Vector3.ZERO
var _squash_v := 0.0
var _dent_v := Vector3.ZERO
var _last := Vector3.ZERO

func reset() -> void:
	lean = Vector3.ZERO
	squash = 0.0
	dent = Vector3.ZERO
	_lean_v = Vector3.ZERO
	_squash_v = 0.0
	_dent_v = Vector3.ZERO
	_last = Vector3.ZERO

## Shove a dent into the surface. Both vectors are in the model's local space.
func poke(local_pos: Vector3, local_push: Vector3) -> void:
	dent_pos = local_pos
	_dent_v += local_push * 9.0
	_squash_v -= local_push.length() * 1.5

func push_flat(amount: float) -> void:
	_squash_v -= amount

func step(velocity: Vector3, to_local: Basis, delta: float) -> void:
	var change := (velocity - _last).limit_length(24.0)
	_last = velocity
	var side := to_local * Vector3(change.x, 0, change.z)
	_lean_v -= side * sway * 14.0
	_squash_v -= change.y * bounce * (1.0 if change.y > 0.0 else 0.25)
	# Damped springs, sub-stepped so they stay stable during frame drops.
	var n := maxi(1, ceili(delta / 0.006))
	var dt := delta / n
	for i in n:
		_lean_v += (-stiffness * lean - damping * _lean_v) * dt
		lean = (lean + _lean_v * dt).limit_length(0.75)
		_squash_v += (-stiffness * 1.25 * squash - damping * _squash_v) * dt
		squash = clampf(squash + _squash_v * dt, -0.55, 0.6)
		_dent_v += (-stiffness * 1.7 * dent - damping * 1.3 * _dent_v) * dt
		dent = (dent + _dent_v * dt).limit_length(0.5)

func apply(look: ToonLook) -> void:
	look.set_param("lean", lean)
	look.set_param("squash", squash)
	look.set_param("dent", dent)
	look.set_param("dent_pos", dent_pos)
