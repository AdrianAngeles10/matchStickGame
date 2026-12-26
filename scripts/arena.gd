extends Node3D
## Test-arena hotkeys: respawn, reset, set flame size, warp to the surf lane.

## The hook holds in anything here.
var hook_anywhere := true

@onready var player: Player = $Player
@onready var start: Marker3D = $PlayerStart
@onready var surf_start: Marker3D = $SurfStart

func _ready() -> void:
	# Both weapons, right from the start.
	player.gun.have = true
	var sign: Label3D = $Signs/WallSign.duplicate()
	sign.set_meta("words", "{swap_weapon}: CHANGE WEAPON")
	$Signs.add_child(sign)
	sign.global_position = start.global_position + Vector3(-7.5, 2.4, -7)
	sign.pixel_size = 0.006
	var write := func() -> void: sign.text = Settings.words(sign.get_meta("words")).to_upper()
	write.call()
	Settings.it.buttons_changed.connect(write)
	GrappleYard.build(self)
	player.died.connect(func() -> void:
		DeathScreen.open(self, func() -> void:
			respawn_enemies()
			player.revive(start.global_position)
			player.camera_rig.snap()))

func _physics_process(_delta: float) -> void:
	if player.global_position.y < -12.0:
		player.reset_to(start.global_position)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("respawn_enemies"):
		respawn_enemies()
	elif event.is_action_pressed("reset_player"):
		player.reset_to(start.global_position)
	elif event.is_action_pressed("warp_surf"):
		player.reset_to(surf_start.global_position)
		player.camera_rig.yaw = 0.0
		player.facing = Vector3.FORWARD
	for i in 3:
		if event.is_action_pressed("flame_%d" % (i + 1)):
			player.set_flame(i)

func respawn_enemies() -> void:
	for e: EnemyBase in get_tree().get_nodes_in_group("enemy"):
		if e.get("is_minion"):
			e.queue_free()
		else:
			if e.has_method("clear_swarm"):
				e.clear_swarm()
			e.respawn()
	get_tree().call_group("fire", "queue_free")
