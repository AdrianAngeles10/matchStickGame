class_name Balance
extends RefCounted
## Keeping upright on top of a moving train. He's a stick standing on its end:
## the further he leans, the faster he goes over. A and D throw his weight the
## other way, the wind and the rocking push him around, and wherever he leans
## is where his feet drift. Holding dash gets him low and steady.

## How fast a lean grows by itself.
const TOPPLE := 3.8
## How hard A and D push.
const PUSH := 9.8
## Slows the wobble a little so it can be caught.
const DRAG := 2.1
## Past this (radians) he goes down.
const LIMIT := 1.02
const WALK := 5.6
const CRAWL := 2.2
## Sideways drift for each radian of lean.
const DRIFT := 3.4
const HOP := 13.5

var lean := 0.0
var speed := 0.0
## 0 standing, 1 right down low.
var low := 0.0
## Seconds left flat on his face, holding on.
var down := 0.0
## Went over the side. Nothing to do but fall.
var falling := false
var _time := 0.0
## Seconds since he got up here. The wind lets him find his feet first.
var _here := 0.0
var _down_side := 1.0
var _was_air := false
## Which way he's turned: 1 toward the engine, -1 back down the train.
var _way := 1.0
## A jump pressed while he's still down: he gets up and goes.
var _hop := 0.0

## What you see: a bit more than what counts, and never quite still.
func shown() -> float:
	return lean * 1.25 + (sin(_time * 3.1) * 0.075 + sin(_time * 7.3 + 1.0) * 0.045) * (1.0 - low) * (0.0 if falling or down > 0.0 else 1.0)

func reset() -> void:
	lean = 0.0
	speed = 0.0
	low = 0.0
	down = 0.0
	falling = false
	_here = 0.0

func move(p: Player, wish: Vector3, delta: float) -> void:
	_time += delta
	_here += delta
	if falling:
		p.velocity.y -= 45.0 * delta
		lean += 5.0 * signf(lean) * delta
		return
	var w := p.walk
	var side := w.global_basis.x.normalized()
	var ahead := -w.global_basis.z.normalized()
	var off := w.to_local(p.global_position).x
	var on_floor := p.is_on_floor()
	# Pull back and he turns round and walks the other way.
	var turned := p.facing.dot(ahead)
	if absf(wish.dot(ahead)) > 0.3:
		turned = wish.dot(ahead)
	if down > 0.0:
		turned = 1.0
	if absf(turned) > 0.2:
		_way = signf(turned)
	if p.attack == "" and p.gun.hold <= 0.0:
		p.facing = ahead * _way

	if down > 0.0:
		# Flat on the roof, fingers dug in, sliding back a bit.
		down -= delta
		lean = lerpf(lean, 0.0, 1.0 - exp(-7.0 * delta))
		speed = 0.0
		low = 1.0
		var slip := clampf(down * 1.6, 0.0, 1.0)
		p.velocity = side * -signf(off) * minf(absf(off), 1.0) * 2.4 * slip - ahead * 4.0 * slip + Vector3.UP * (p.velocity.y - 45.0 * delta)
		if fmod(down, 0.06) < delta and slip > 0.2:
			FX.sparks(p.global_position + ahead * 0.8, -ahead + Vector3.UP * 0.4, FX.GOLD, 3, 7.0, 30.0)
		_edge(p, off, w, side)
		return

	_hop = maxf(_hop - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		_hop = 0.22
	var want_low := Input.is_action_pressed("dash") and on_floor and _hop <= 0.0
	low = move_toward(low, 1.0 if want_low else 0.0, delta * (14.0 if _hop > 0.0 else 8.0))
	var steady := low

	# Everything that tips him.
	var push := wish.dot(side) * PUSH * lerpf(1.0, 0.5, steady)
	var blow := (sin(_time * 0.9) + sin(_time * 2.3 + 1.0) * 0.6 + sin(_time * 0.37 + 2.0)) * 0.68 * w.wind * smoothstep(0.0, 3.0, _here)
	blow += w.gust * w.gust_power * w.side * 10.5
	blow *= lerpf(1.0, 0.16, steady)
	# Too close to the edge his heel finds nothing.
	var near := clampf((absf(off) / (w.size.x * 0.5) - 0.55) / 0.45, 0.0, 1.0)
	blow += signf(off) * near * 3.2 * lerpf(1.0, 0.3, steady)
	var topple := lerpf(TOPPLE, -14.0, steady) * sin(lean)
	speed += (topple + push + blow - speed * lerpf(DRAG, 6.0, steady)) * delta
	lean += speed * delta

	# Feet follow the lean.
	var go := wish.dot(ahead)
	var pace := lerpf(WALK, CRAWL, steady) * (1.0 - 0.45 * absf(lean) / LIMIT)
	var drift := side * lean * DRIFT * lerpf(1.0, 0.25, steady)
	if on_floor:
		p.velocity.x = move_toward(p.velocity.x, (ahead * go * pace + drift).x, 60.0 * delta)
		p.velocity.z = move_toward(p.velocity.z, (ahead * go * pace + drift).z, 60.0 * delta)
		# A gust walks him backwards.
		p.velocity -= ahead * w.gust * 26.0 * delta * (1.0 - steady)
		if _was_air:
			speed += (1.5 if randf() < 0.5 else -1.5)
			FX.dust(p.global_position, 5, 3.0)
	else:
		p.velocity += drift * delta * 1.2
		var on := p.velocity.dot(ahead)
		p.velocity += ahead * (move_toward(on, go * 7.5, 26.0 * delta) - on) * absf(go)
	_was_air = not on_floor
	if on_floor and low < 0.3 and _hop > 0.0:
		_hop = 0.0
		p.velocity.y = HOP
		p.velocity += ahead * go * 4.2
		Sfx.play("jump", -4.0)
		p.visual.kick_stretch(3.0)
	else:
		p.velocity.y -= 45.0 * delta

	if absf(lean) > LIMIT and on_floor:
		knock_down(p, signf(lean))
	_edge(p, off, w, side)

## Slaps down onto the roof and holds on.
func knock_down(p: Player, way: float) -> void:
	if down > 0.0 or falling:
		return
	down = 1.15
	_down_side = way
	Sfx.play("land", 0.0, 0.8)
	Sfx.play("skid", -6.0)
	FX.shake(0.4)
	FX.dust(p.global_position, 8, 5.0)
	p.visual.kick_stretch(-4.0)

func _edge(p: Player, off: float, w: RoofWalk, side: Vector3) -> void:
	if absf(off) < w.size.x * 0.5 + 0.12 or p.global_position.y < w.global_position.y - 0.3:
		return
	falling = true
	lean = signf(off) * maxf(absf(lean), 0.6)
	p.collision_mask = 0
	p.velocity = side * signf(off) * 7.0 + Vector3.UP * 5.0 + w.global_basis.z * 9.0
	Sfx.play("whoosh", 0.0, 0.7)
	p.visual.hurt()
	p.get_tree().create_timer(0.75, false).timeout.connect(func() -> void:
		if falling:
			p.get_tree().call_group("level", "respawn"))
