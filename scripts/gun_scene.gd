class_name GunScene
extends Node3D
## How he gets the grapple: something coughs it up, he catches it, tries it out,
## and finds out which one of them moves. Plays at the end of a level with a
## `reward`.
##   await GunScene.play(level)              out of the engine's chimney
##   await GunScene.play(level, where)       from anywhere, a beaten boss say

const UP_THERE := Vector3(-2.6, 7.0, 3.4)

static func play(l: Level, from := Vector3.INF) -> void:
	var s := GunScene.new()
	l.add_child(s)
	if from == Vector3.INF:
		from = l.player.global_position + Vector3(0, 3, -14)
		for n in l.find_children("*", "Node3D", true, false):
			if n is SmokeStack:
				from = n.global_position
	await s._run(l, from)
	s.queue_free()

func _clear(p: Player, a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, [p.get_rid()])).is_empty()

## Solid ground under him and a step to every side.
func _stands(p: Player, at: Vector3) -> bool:
	for d: Vector3 in [Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Vector3(0, 0, 0.5), Vector3(0, 0, -0.5)]:
		if _clear(p, at + d + Vector3.UP * 0.6, at + d + Vector3.DOWN * 0.5):
			return false
	return true

func _run(l: Level, from: Vector3) -> void:
	var p := l.player
	var cam := p.camera_rig
	var hud := l.get_node("HUD")
	var at := p.global_position
	p.held = true
	p.locked_on = null
	hud.cutscene(true)
	p.gun.draw_it(false)
	p.facing = Vector3.FORWARD
	var side := Vector3(signf(from.x - at.x) if absf(from.x - at.x) > 4.0 else 0.0, 0, -1).normalized()

	# It clears its throat. Twice.
	var see := from + Vector3(-7.5, 1.6, 8.0)
	cam.film(see, from + Vector3(0, 0.8, 0), 48.0)
	# While nobody's looking: a few steps back, clear of whatever he just hit, to
	# somewhere there's roof all around him.
	var across := side.cross(Vector3.UP)
	for q: Vector2 in [Vector2(6.4, -3.2), Vector2(6.4, 3.2), Vector2(6.4, 0), Vector2(3.6, 0), Vector2(3.6, -2), Vector2(3.6, 2), Vector2(2.4, -3), Vector2(2.4, 3), Vector2(0, 0)]:
		var spot := at - side * q.x + across * q.y
		var seen := _clear(p, spot + side * 2.9 - across * 2.6 + Vector3.UP * 0.9, spot + Vector3.UP * 1.5)
		if seen and _clear(p, at + Vector3.UP * 2.6, spot + Vector3.UP * 2.6) and _stands(p, spot):
			at = spot
			break
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	await l._pause(0.35)
	for i in 2:
		Sfx.play("smoke_exhale", 2.0, 0.55 + i * 0.12)
		Sfx.play("gun_ram", -2.0, 0.5)
		FX.shake(0.22)
		FX.burst(from + Vector3.UP * 0.4, FX.SMOKE.lightened(0.15), 7 + i * 4, 4.0, 0.5, FX.Shape.PUFF, 3.0)
		await l._pause(0.42)
	var prop := (load("res://models/grapple.glb") as PackedScene).instantiate() as Node3D
	add_child(prop)
	Grapple.paint(prop)
	prop.scale = Vector3.ONE * 2.3
	prop.global_position = from
	Sfx.play("slam", 3.0, 1.2)
	Sfx.play("whoosh_blaze", 2.0, 1.1)
	FX.shake(0.6)
	FX.star(from + Vector3.UP * 0.6, 2.6, FX.WHITE, FX.GOLD, 0.2)
	FX.burst(from + Vector3.UP * 0.6, FX.SMOKE.lightened(0.1), 20, 8.0, 0.6, FX.Shape.PUFF, 2.0)
	FX.sparks(from + Vector3.UP * 0.6, Vector3.UP, FX.GOLD, 26, 18.0, 35.0)
	var t := 0.0
	while t < 0.62:
		var d := get_physics_process_delta_time()
		t += d
		prop.global_position = from + UP_THERE * (1.0 - pow(1.0 - t / 0.62, 2.0))
		prop.rotate(Vector3(1, 0.25, 0.1).normalized(), 19.0 * d)
		cam.film(see, prop.global_position + Vector3(0, 0.4, 0), 52.0, 11.0)
		if fmod(t, 0.05) < d:
			FX.burst(prop.global_position, FX.EMBER, 2, 1.5, 0.34, FX.Shape.FLAME, 1.0)
		await l.tick()

	# He looks up. It comes down right where his hand is.
	var face := at + side * 2.9 + side.cross(Vector3.UP) * -2.6
	cam.film(face + Vector3.UP * 0.7, at + Vector3.UP * 1.9, 58.0)
	p.visual.play("catch")
	# Needle on his back, hand free.
	p.gun.hidden = true
	p.gun.have = true
	p.gun.reset()
	p.gun.out = true
	var start := at + side * 5.0 + Vector3.UP * 9.0
	t = 0.0
	while t < 0.72:
		var d := get_physics_process_delta_time()
		t += d
		var k := t / 0.72
		var hand := p.visual.hand()
		prop.global_position = start.lerp(hand, k) + Vector3.UP * sin(k * PI) * 1.4
		prop.rotate(Vector3(1, 0.2, 0).normalized(), 17.0 * d)
		prop.scale = Vector3.ONE * lerpf(2.0, 1.0, k)
		await l.tick()
	prop.queue_free()
	p.gun.hidden = false
	p.visual.show_gun()
	Game.give("grapple")
	var got := p.visual.hand()
	Sfx.play("shink", 1.0, 1.2)
	Sfx.play("gun_cock", 4.0)
	FX.star(got, 1.6, FX.WHITE, FX.GOLD, 0.22)
	FX.ring(got, 2.6, FX.GOLD, FX.EMBER, 0.45, true)
	FX.sparks(got, Vector3.UP, FX.GOLD, 24, 11.0, 80.0)
	FX.shake(0.25)
	cam.film(at + side * 2.3 + side.cross(Vector3.UP) * -1.5 + Vector3.UP * 1.25, at + Vector3.UP * 1.35, 50.0, 2.6)
	hud.boss_title("The Grapple", Settings.words("{swap_weapon}: take it out.  Hold {attack}: swing and pull.  {heavy}: fly to it"))
	await l._pause(2.6)
	hud.end_title()

	# Of course he has to try it. On the thing it came out of.
	p.visual.stop_act()
	var gun := p.gun
	var out := side.cross(Vector3.UP)
	var mid := at.lerp(from, 0.5)
	var wide := maxf(at.distance_to(from) * 1.15, 9.0)
	cam.film(at - out * 6.2 - side * 1.0 + Vector3.UP * 1.3, at + side * 1.0 + Vector3.UP * 1.7, 54.0)
	var bite := from + Vector3.UP * 0.2
	gun.staged = true
	gun.stage(bite, Grapple.IDLE)
	p.facing = Vector3(from.x - at.x, 0, from.z - at.z).normalized()
	t = 0.0
	while t < 0.7:
		t += get_physics_process_delta_time()
		gun.hold = 0.3
		gun.since = 9.0
		await l.tick()
	Sfx.play("hook_fire", 3.0)
	FX.star(gun.muzzle(), 1.0, FX.WHITE, FX.GOLD, 0.14)
	p.visual.kick_stretch(-3.0)
	gun.since = 0.0
	cam.film(mid - out * wide + Vector3.UP * 0.6, mid, 56.0, 9.0)
	t = 0.0
	while t < 0.16:
		t += get_physics_process_delta_time()
		gun.stage(bite, Grapple.FLY, t / 0.16)
		await l.tick()
	Sfx.play("hook_bite", 4.0)
	Sfx.play("clang", -4.0, 0.7)
	FX.sparks(bite, (at - from).normalized(), FX.GOLD, 24, 14.0, 60.0)
	FX.shake(0.2)
	# Two good tugs. Nothing.
	for i in 2:
		t = 0.0
		while t < 0.42:
			t += get_physics_process_delta_time()
			gun.stage(bite, Grapple.TUG)
			p.global_position = at - p.facing * 0.35 * sin(minf(t / 0.2, 1.0) * PI)
			p.velocity = Vector3.ZERO
			if t < get_physics_process_delta_time() * 1.5:
				Sfx.play("rope_creak", 0.0, 1.0 + i * 0.2)
				p.visual.kick_stretch(-2.5)
				FX.dust(at, 5, 3.0)
			await l.tick()
	# Then it's his turn.
	Sfx.play("whoosh_blaze", 1.0, 1.1)
	Sfx.play("reel_loop", 0.0, 1.3)
	FX.dust(at, 12, 7.0)
	FX.ring(at + Vector3.UP, 2.0, FX.WHITE, FX.EMBER, 0.25, true)
	cam.film(mid - out * wide + Vector3.UP * 1.6, bite, 60.0, 5.0)
	# Up onto the rim, on his side of it.
	var top := from + Vector3.UP * 0.35
	var high := -INF
	for r: float in [1.6, 2.0, 2.4, 2.8, 3.2]:
		var over := from - p.facing * r + Vector3.UP * 4.0
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 6.0, 1, [p.get_rid()]))
		if hit and hit.position.y > high + 0.05:
			high = hit.position.y
			top = hit.position + Vector3.UP * 0.05
	t = 0.0
	while t < 0.42:
		t += get_physics_process_delta_time()
		var k := clampf(t / 0.42, 0.0, 1.0)
		gun.stage(bite, Grapple.ZIP)
		gun.hang = minf(k * 5.0, 1.0)
		p.global_position = at.lerp(top - Vector3.UP * 1.6 - p.facing * 0.9, k * k)
		p.velocity = Vector3.ZERO
		await l.tick()
	gun.stage(bite, Grapple.IDLE)
	gun.reset()
	gun.hang = 0.0
	p.visual.flip(0.5)
	Sfx.play("wall_jump", 0.0, 1.0)
	var low := p.global_position
	t = 0.0
	while t < 0.55:
		t += get_physics_process_delta_time()
		var k := clampf(t / 0.55, 0.0, 1.0)
		p.global_position = low.lerp(top, k) + Vector3.UP * sin(k * PI) * 2.6
		p.velocity = Vector3.ZERO
		await l.tick()
	p.global_position = top
	p.visual.play("hero_land")
	Sfx.play("land", 2.0, 0.8)
	Sfx.play("smoke_exhale", 2.0, 0.6)
	FX.shake(0.3)
	FX.dust(top, 10, 5.0)
	# With him on it, it holds its breath.
	for n in l.find_children("*", "Node3D", true, false):
		if n is SmokeStack:
			(n as SmokeStack).hold()
	cam.film(top + side * -5.4 + out * 2.0 + Vector3.UP * 1.5, top + side * 14.0 + Vector3.UP * 1.4, 56.0, 3.4)
	t = 0.0
	while t < 1.9:
		t += get_physics_process_delta_time()
		p.global_position = top
		p.velocity = Vector3.ZERO
		await l.tick()
	gun.staged = false
