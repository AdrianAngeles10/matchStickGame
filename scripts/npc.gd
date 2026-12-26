class_name NPC
extends StaticBody3D
## Someone you can talk to. Set `dialogue` to a file in res://dialogue/.

@export_file("*.txt") var dialogue := "res://dialogue/old_wick.txt"
@export var talk_distance := 3.2
@export var model_height := 1.6
## Puts a small burning flame on the model (for friendly candles).
@export var lit_candle := true
## Next to the button on screen.
var prompt := "Talk"

var look: ToonLook
var _soft := SquishBody.new()
var _time := randf() * 5.0

@onready var visual: Node3D = get_node_or_null("Visual")

func _ready() -> void:
	add_to_group("npc")
	look = ToonLook.new(visual, model_height)
	if lit_candle:
		light_wick(visual)

## Friendly candles are lit; the Wax Drips that attack you have gone out.
static func light_wick(model: Node3D) -> void:
	var body: Node3D = model.find_child("Body", true, false)
	var f := FX.fire(9, 0.15, 0.5, 2.6, 0.03)
	f.position = Vector3(0.18, 1.70, -0.38)
	# Follow the model, so it also works inside portraits.
	f.local_coords = true
	body.add_child(f)

## The closest NPC in talking range, or null.
static func nearest_talker(p: Player) -> NPC:
	var best: NPC = null
	for n: NPC in p.get_tree().get_nodes_in_group("npc"):
		var d := n.global_position.distance_to(p.global_position)
		if d < n.talk_distance and p.is_on_floor() and (best == null or d < best.global_position.distance_to(p.global_position)):
			best = n
	return best

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and not Dialogue.active:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p and nearest_talker(p) == self:
			get_viewport().set_input_as_handled()
			p.velocity = Vector3.ZERO
			Dialogue.start(dialogue)

func _physics_process(delta: float) -> void:
	_time += delta
	look.update(ToonLook.Face.NORMAL, delta)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and p.global_position.distance_to(global_position) < 9.0:
		var to := p.global_position - global_position
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-to.x, -to.z), minf(1.0, 4.0 * delta))
	look.set_param("lean", Vector3(sin(_time * 1.3) * 0.05, 0, 0))
	look.set_param("squash", sin(_time * 2.1) * 0.02)
