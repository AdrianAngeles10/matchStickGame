class_name Usable
## Puzzle pieces you work with the interact button instead of the needle, so a
## combo next to them can't set them off. They sit in the group "usable" and have:
##     func use_spot(p: Player) -> Vector3    where it is, or Vector3.INF: not now
##     func use_word() -> String              next to the button on screen
##     func use(p: Player) -> void

## How close he has to be, and how far above or below.
const REACH := 3.0
const TALL := 2.4

## The one the button would work right now, or null.
static func nearest(p: Player) -> Node3D:
	if p.held or p.dead or not p.is_on_floor():
		return null
	var best: Node3D = null
	var best_score := INF
	var from := p.global_position + Vector3.UP * 0.9
	for o: Node3D in p.get_tree().get_nodes_in_group("usable"):
		var at: Vector3 = o.use_spot(p)
		if at == Vector3.INF:
			continue
		var to := at - from
		if absf(to.y) > TALL:
			continue
		to.y = 0.0
		var d := to.length()
		if d > REACH:
			continue
		# Whichever he's facing wins over one behind him.
		var score := d - (to.normalized().dot(p.facing) * 1.2 if d > 0.3 else 1.2)
		if score < best_score and p._can_touch(o, at):
			best_score = score
			best = o
	return best
