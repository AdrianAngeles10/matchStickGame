class_name CityScene
extends RefCounted
## The end of the city: the great lamp burns, and the windows come on street by
## street. `city_wakes` on a level's root node switches it on.

static func wake(l: Level) -> void:
	var p := l.player
	var cam := p.camera_rig
	var hud := l.get_node("HUD")
	var tower := (l.get_node(l.goal) as Node3D).get_parent() as Node3D
	var t := tower.global_transform
	var top := (l.get_node(l.goal) as Node3D).global_position + Vector3.UP * 7.0
	p.held = true
	p.locked_on = null
	p.velocity = Vector3.ZERO
	p.gun.draw_it(false)
	hud.cutscene(true)
	FX.shake(0.5)
	Sfx.play("ignite", 4.0, 0.6)
	if l.has_node("Look"):
		(l.get_node("Look") as CityLook).wake()
	# From over the lanterns on the square, up at the lamp.
	cam.film(t * Vector3(-18, 17.5, 62), t * Vector3(0, 50, 0), 62.0)
	cam.film(t * Vector3(-13, 19.5, 55), top, 54.0, 1.6)
	await l._pause(1.5)
	# From behind the lamp, out over the roofs.
	cam.film(t * Vector3(-10, 79, -46), t * Vector3(6, 40, 150), 64.0)
	cam.film(t * Vector3(-7, 88, 2), t * Vector3(4, 4, 150), 68.0, 0.6)
	for i in 19:
		Sfx.play("flick", -7.0, randf_range(0.7, 1.3))
		await l._pause(0.3)
	hud.cutscene(false)
