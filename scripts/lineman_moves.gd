class_name LinemanMoves
extends RefCounted
## The Lineman's moves as poses: [from this moment, how fast he goes there, pose].
## What a pose leaves out goes back to how he stands (sad or wild), see
## scripts/lineman_model.gd. His claws are on his +x side, his lantern on -x.

const LENGTH := {
	"still": 999.0, "lantern": 2.9, "rake": 2.2, "lamps": 3.6, "sob": 4.2, "knees": 3.8,
	"stab": 1.6, "flurry": 2.9, "scream": 3.2, "flail": 2.6, "leap": 2.2,
}

const CLIPS := {
	# --- Sad --------------------------------------------------------------------
	"lantern": [  # heaves his own lantern up over his head and brings it down
		[0.0, 7.0, {"hips": Vector3(0.5, 0.1, 0.4), "lean": Vector3(0.14, 0.20, -0.06), "chest": Vector3(0.16, 0.22, -0.14), "head": Vector3(0.10, -0.25, 0.10), "handl": Vector3(-4.2, 14.6, 2.4), "sling": Vector3(1.0, 0, 0), "handr": Vector3(5.6, 3.6, -1.8)}],
		[1.10, 22.0, {"hips": Vector3(0, 0, -0.2), "lean": Vector3(-0.12, 0, 0), "chest": Vector3(-0.10, 0, 0), "head": Vector3(0.0, 0.0, 0.10), "handl": Vector3(-3.2, 12.0, -6.4), "sling": Vector3(1.0, 0, 0), "handr": Vector3(6.2, 5.2, 0.6)}],
		[1.24, 30.0, {"hips": Vector3(-0.2, -0.55, -0.4), "lean": Vector3(-0.30, -0.16, 0.04), "chest": Vector3(-0.24, -0.20, 0.10), "head": Vector3(0.10, 0.05, 0.12), "handl": Vector3(-2.4, 4.9, -6.8), "sling": Vector3(0, 1.0, 0), "handr": Vector3(6.6, 6.0, 1.8)}],
		[1.95, 6.0, {}]],
	"rake": [     # long limp fingers all the way across the floor
		[0.0, 8.0, {"hips": Vector3(-0.3, 0, 0.3), "lean": Vector3(0.04, -0.30, 0.05), "chest": Vector3(0, -0.35, 0.14), "head": Vector3(0.0, 0.45, 0.05), "handr": Vector3(8.4, 7.2, 2.6), "clawr": Vector3(-0.2, 1.1, 0)}],
		[0.75, 20.0, {"hips": Vector3(0.2, -0.4, -0.4), "lean": Vector3(-0.26, -0.05, 0), "chest": Vector3(-0.22, -0.05, 0.05), "handr": Vector3(5.2, 1.9, -6.6), "clawr": Vector3(0.7, 0.9, 0)}],
		[0.92, 20.0, {"hips": Vector3(-0.2, -0.4, -0.4), "lean": Vector3(-0.28, 0.35, 0), "chest": Vector3(-0.22, 0.35, -0.05), "handr": Vector3(-3.0, 2.0, -6.4), "clawr": Vector3(0.7, 0.9, 0)}],
		[1.35, 6.0, {}]],
	"lamps": [    # his two big lamps come round and look at you, they hum, then they strike
		[0.0, 4.5, {"head": Vector3(0.12, 0, 0.05), "chest": Vector3(0.02, 0, 0), "lamp0_at": Vector3(3.0, 0, -8.6), "lamp1_at": Vector3(-3.0, 0, -8.6), "handr": Vector3(6.2, 4.6, -1.8), "handl": Vector3(-6.2, 6.4, -0.6), "clawr": Vector3(0.1, 1.0, 0)}],
		[2.75, 5.0, {}]],
	"sob": [      # his face in his hand
		[0.0, 5.0, {"hips": Vector3(0, -0.3, 0.2), "lean": Vector3(-0.12, 0, 0), "chest": Vector3(-0.22, 0, 0.03), "head": Vector3(-0.42, 0, 0.10), "handr": Vector3(1.3, 7.7, -4.9), "clawr": Vector3(0.8, 0.6, 0), "handl": Vector3(-3.4, 4.7, -1.8)}],
		[3.50, 5.0, {}]],
	"knees": [    # had enough for a moment
		[0.0, 9.0, {"hips": Vector3(0, -1.35, 0.3), "lean": Vector3(-0.22, 0.05, 0.08), "chest": Vector3(-0.30, 0, 0.14), "head": Vector3(-0.36, 0.1, 0.24), "handr": Vector3(4.8, 1.7, -4.4), "clawr": Vector3(-0.3, 0.9, 0), "handl": Vector3(-5.2, 4.4, -1.6)}],
		[3.20, 5.0, {}]],
	# --- Up on his posts --------------------------------------------------------
	"stab": [     # one long leg, straight down
		[0.0, 11.0, {"hips": Vector3(-0.4, 1.2, 0.6), "lean": Vector3(-0.10, -0.12, 0.08), "head": Vector3(0.10, 0.1, 0), "leg0_at": Vector3(4.6, 6.4, -8.4)}],
		[0.55, 30.0, {"hips": Vector3(0.2, 0.1, -0.8), "lean": Vector3(-0.42, 0.10, -0.05), "head": Vector3(0.40, 0, 0), "leg0_at": Vector3(1.6, 0, -10.0)}],
		[1.05, 9.0, {}]],
	"flurry": [   # left, right, left, right, and then both
		[0.0, 13.0, {"hips": Vector3(-0.4, 1.0, 0.3), "lean": Vector3(-0.14, -0.10, 0.06), "leg0_at": Vector3(4.4, 5.8, -8.2)}],
		[0.42, 30.0, {"hips": Vector3(0.2, 0.3, -0.5), "lean": Vector3(-0.38, 0.10, -0.05), "leg0_at": Vector3(2.0, 0, -9.2), "leg1_at": Vector3(-4.4, 5.8, -8.2)}],
		[0.84, 30.0, {"hips": Vector3(-0.2, 0.3, -0.6), "lean": Vector3(-0.38, -0.10, 0.05), "leg1_at": Vector3(-2.0, 0, -9.4), "leg0_at": Vector3(4.4, 5.8, -8.2)}],
		[1.26, 30.0, {"hips": Vector3(0.2, 0.3, -0.6), "lean": Vector3(-0.38, 0.10, -0.05), "leg0_at": Vector3(1.4, 0, -9.8), "leg1_at": Vector3(-4.6, 6.6, -7.4)}],
		[1.56, 14.0, {"hips": Vector3(0, 2.0, 1.2), "lean": Vector3(0.10, 0, 0), "chest": Vector3(0.05, 0, 0), "head": Vector3(0.10, 0, 0), "leg0_at": Vector3(4.4, 8.0, -7.2), "leg1_at": Vector3(-4.4, 8.0, -7.2)}],
		[2.05, 32.0, {"hips": Vector3(0, -0.4, -1.2), "lean": Vector3(-0.48, 0, 0), "head": Vector3(0.46, 0, 0), "leg0_at": Vector3(1.8, 0, -10.2), "leg1_at": Vector3(-1.8, 0, -10.2)}],
		[2.45, 8.0, {}]],
	"scream": [   # everything he never got to say on the phone
		[0.0, 10.0, {"hips": Vector3(0, -0.7, 0.8), "lean": Vector3(-0.38, 0, 0), "chest": Vector3(-0.30, 0, 0), "head": Vector3(-0.20, 0, 0), "ribs": Vector3(-0.16, 0, 0), "handr": Vector3(3.4, 5.2, -4.6), "handl": Vector3(-4.0, 6.2, -4.0), "clawr": Vector3(1.2, 0.2, 0)}],
		[0.80, 17.0, {"hips": Vector3(0, 1.9, 0.2), "lean": Vector3(-0.02, 0, 0), "chest": Vector3(0.10, 0, 0), "head": Vector3(0.12, 0, 0), "ribs": Vector3(0.42, 0, 0), "handr": Vector3(8.6, 12.6, -2.2), "handl": Vector3(-8.6, 12.4, -2.2), "clawr": Vector3(-0.3, 1.5, 0)}],
		[2.60, 8.0, {}]],
	"flail": [    # the lantern goes all the way round, twice
		[0.0, 11.0, {"lean": Vector3(-0.20, 0.35, 0), "chest": Vector3(-0.05, 0.30, 0), "handl": Vector3(-9.0, 8.6, 3.0), "sling": Vector3(0.8, 0, 0)}],
		[0.50, 22.0, {"lean": Vector3(-0.34, 0, 0), "chest": Vector3(-0.15, 0, 0), "handl": Vector3(-5.4, 5.4, -7.0), "sling": Vector3(1.0, 0, 0)}],
		[0.68, 22.0, {"lean": Vector3(-0.34, -0.40, 0), "chest": Vector3(-0.15, -0.40, 0), "handl": Vector3(2.8, 6.0, -8.0), "sling": Vector3(1.0, 0, 0)}],
		[0.94, 18.0, {"lean": Vector3(-0.10, 0.1, 0), "chest": Vector3(0.05, 0.1, 0), "handl": Vector3(-5.2, 14.6, 0.6), "sling": Vector3(1.0, 0, 0)}],
		[1.28, 24.0, {"lean": Vector3(-0.34, 0, 0), "chest": Vector3(-0.15, 0, 0), "handl": Vector3(-5.4, 5.0, -7.2), "sling": Vector3(1.0, 0, 0)}],
		[1.46, 24.0, {"lean": Vector3(-0.36, -0.40, 0), "chest": Vector3(-0.15, -0.40, 0), "handl": Vector3(2.8, 5.6, -8.2), "sling": Vector3(1.0, 0, 0)}],
		[1.90, 8.0, {}]],
	"leap": [     # gathers his legs and comes down on you
		[0.0, 11.0, {"hips": Vector3(0, -1.6, 0.6), "lean": Vector3(-0.36, 0, 0), "head": Vector3(0.36, 0, 0)}],
		[0.50, 20.0, {"hips": Vector3(0, 2.4, 0), "lean": Vector3(-0.10, 0, 0), "leg0_at": Vector3(5.0, 3.8, -6.6), "leg1_at": Vector3(-5.0, 3.8, -6.6), "leg2_at": Vector3(6.6, 3.4, 4.6), "leg3_at": Vector3(-6.6, 3.4, 4.6)}],
		[1.10, 26.0, {"hips": Vector3(0, -1.0, 0), "lean": Vector3(-0.40, 0, 0), "head": Vector3(0.40, 0, 0)}],
		[1.60, 8.0, {}]],
}

## What he does at this moment of a move: [speed, pose].
static func at(clip: String, t: float) -> Array:
	var now := [7.0, {}]
	for key: Array in CLIPS.get(clip, []):
		if t >= key[0]:
			now = [key[1], key[2]]
	return now
