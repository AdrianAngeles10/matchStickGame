class_name LinemanMoves
extends RefCounted
## The Lineman's moves as poses: [from this moment, how fast he goes there, pose].
## Joints a pose leaves out go back to how he stands (sad or wild), see
## scripts/lineman_model.gd. His claws are on his +x side, his lantern on -x.

const LENGTH := {
	"still": 999.0, "lantern": 2.6, "rake": 1.9, "lamps": 3.4, "sob": 4.0, "knees": 3.6,
	"stab": 1.5, "flurry": 2.6, "scream": 3.0, "flail": 2.4, "leap": 2.0,
}

const CLIPS := {
	# --- Sad --------------------------------------------------------------------
	"lantern": [  # heaves his own lamp up over his head and brings it down
		[0.0, 5.5, {"body": Vector3(0.14, 0.22, 0.04), "bar": Vector3(0.14, 0.18, -0.12), "head": Vector3(0.16, -0.20, 0.05), "handl_at": Vector3(-4.4, 12.6, 1.6), "sling": Vector3(1.0, 0, 0), "armr": Vector3(-0.35, 0, 0.12), "forer": Vector3(0.4, 0, 0)}],
		[1.05, 20.0, {"body": Vector3(-0.10, -0.05, 0), "bar": Vector3(-0.10, -0.05, 0), "head": Vector3(-0.05, 0.05, 0.05), "handl_at": Vector3(-3.2, 11.0, -5.2), "sling": Vector3(0.9, 0, 0), "armr": Vector3(-0.5, 0, 0.25), "forer": Vector3(0.2, 0, 0)}],
		[1.17, 30.0, {"hips": Vector3(0, -0.35, 0), "body": Vector3(-0.28, -0.16, 0), "bar": Vector3(-0.34, -0.22, 0.10), "head": Vector3(-0.05, 0.10, 0.05), "handl_at": Vector3(-2.2, 4.0, -5.6), "sling": Vector3(0.12, 0, 0), "armr": Vector3(-0.5, 0, 0.25), "forer": Vector3(0.2, 0, 0)}],
		[1.85, 5.0, {}]],
	"rake": [     # three limp fingers across the floor
		[0.0, 7.0, {"body": Vector3(0.02, -0.40, 0), "bar": Vector3(-0.05, -0.35, 0.14), "head": Vector3(0.0, 0.35, 0.05), "handr_at": Vector3(7.6, 5.4, 2.2), "claw0": Vector3(0.3, 0, 0.5), "claw1": Vector3(0.7, 0, 0.2), "claw2": Vector3(0.3, 0, -0.1)}],
		[0.70, 18.0, {"body": Vector3(-0.22, -0.10, 0), "bar": Vector3(-0.30, -0.10, 0.05), "handr_at": Vector3(4.0, 2.3, -6.2), "claw0": Vector3(0.6, 0, 0.4), "claw1": Vector3(0.8, 0, 0), "claw2": Vector3(0.6, 0, -0.3)}],
		[0.84, 18.0, {"body": Vector3(-0.24, 0.35, 0), "bar": Vector3(-0.30, 0.30, -0.05), "handr_at": Vector3(-2.4, 2.4, -6.0), "claw0": Vector3(0.6, 0, -0.4), "claw1": Vector3(0.8, 0, -0.5), "claw2": Vector3(0.6, 0, -0.8)}],
		[1.25, 5.0, {}]],
	"lamps": [    # his two big lamps lean over and look at you, then they hum, then they strike
		[0.0, 3.2, {"head": Vector3(0.10, 0, 0.05), "lamp0_at": Vector3(2.6, 0, -9.0), "lamp1_at": Vector3(-2.6, 0, -9.0), "handr_at": Vector3(6.6, 5.0, -1.8), "handl_at": Vector3(-6.4, 6.0, -1.5)}],
		[2.70, 4.0, {}]],
	"sob": [      # hands in front of his eyes
		[0.0, 4.0, {"body": Vector3(-0.16, 0, 0), "bar": Vector3(-0.34, 0, 0.02), "head": Vector3(-0.30, 0, 0.10), "handr_at": Vector3(2.0, 6.6, -4.6), "claw0": Vector3(-2.2, 0, 0.3), "claw1": Vector3(-2.4, 0, 0), "claw2": Vector3(-2.2, 0, -0.3), "handl_at": Vector3(-3.4, 7.2, -4.2)}],
		[3.40, 4.0, {}]],
	"knees": [    # had enough for a moment
		[0.0, 9.0, {"hips": Vector3(0, -0.95, 0.3), "body": Vector3(-0.30, 0.05, 0.08), "bar": Vector3(-0.42, 0, 0.12), "head": Vector3(-0.30, 0.1, 0.22), "hat": Vector3(-0.10, 0, 0.12), "handr_at": Vector3(5.4, 1.9, -4.2)}],
		[3.10, 4.0, {}]],
	# --- Up on his posts --------------------------------------------------------
	"stab": [     # one steel leg, straight down
		[0.0, 10.0, {"body": Vector3(0.16, -0.12, 0.08), "head": Vector3(-0.10, 0.1, 0), "leg0_at": Vector3(3.6, 8.6, -7.6)}],
		[0.55, 30.0, {"hips": Vector3(0, 1.7, -0.8), "body": Vector3(-0.30, 0.10, -0.05), "head": Vector3(0.05, 0, 0), "leg0_at": Vector3(1.4, -0.1, -9.6)}],
		[1.05, 8.0, {}]],
	"flurry": [   # left, right, left, right, and then both
		[0.0, 12.0, {"body": Vector3(0.10, -0.10, 0.06), "leg0_at": Vector3(3.6, 7.6, -7.4)}],
		[0.40, 32.0, {"hips": Vector3(0, 1.8, -0.8), "body": Vector3(-0.24, 0.10, -0.05), "leg0_at": Vector3(1.8, -0.1, -8.8), "leg1_at": Vector3(-3.6, 7.2, -7.4)}],
		[0.78, 32.0, {"hips": Vector3(0, 1.8, -0.9), "body": Vector3(-0.24, -0.10, 0.05), "leg1_at": Vector3(-1.8, -0.1, -9.0), "leg0_at": Vector3(3.4, 7.2, -7.4)}],
		[1.14, 32.0, {"hips": Vector3(0, 1.8, -0.9), "body": Vector3(-0.24, 0.10, -0.05), "leg0_at": Vector3(1.2, -0.1, -9.4), "leg1_at": Vector3(-3.6, 9.0, -7.0)}],
		[1.40, 14.0, {"hips": Vector3(0, 3.0, 1.0), "body": Vector3(0.22, 0, 0), "leg0_at": Vector3(3.2, 9.6, -7.0), "leg1_at": Vector3(-3.2, 9.6, -7.0)}],
		[1.80, 34.0, {"hips": Vector3(0, 1.3, -1.2), "body": Vector3(-0.34, 0, 0), "leg0_at": Vector3(1.6, -0.1, -9.8), "leg1_at": Vector3(-1.6, -0.1, -9.8)}],
		[2.20, 7.0, {}]],
	"scream": [   # everything he never got to say on the phone
		[0.0, 9.0, {"hips": Vector3(0, 1.0, 0.6), "body": Vector3(-0.30, 0, 0), "bar": Vector3(-0.30, 0, 0), "head": Vector3(-0.30, 0, 0), "ribs": Vector3(0, 0, -0.06), "handr_at": Vector3(2.6, 5.8, -4.6), "handl_at": Vector3(-3.6, 6.4, -4.0)}],
		[0.75, 16.0, {"hips": Vector3(0, 3.1, 0), "body": Vector3(0.16, 0, 0), "bar": Vector3(0.12, 0, 0), "head": Vector3(0.10, 0, 0), "hat": Vector3(0.26, 0, 0), "ribs": Vector3(0, 0, 0.30), "armr": Vector3(0.2, 0, 1.1), "forer": Vector3(0.3, 0, 1.2), "arml": Vector3(0.2, 0, -0.5), "forel": Vector3(0.1, 0, -2.2)}],
		[2.55, 7.0, {}]],
	"flail": [    # the lantern goes all the way round, twice
		[0.0, 10.0, {"body": Vector3(-0.05, 0.40, 0), "bar": Vector3(-0.05, 0.35, 0), "handl_at": Vector3(-8.6, 9.0, 2.6), "sling": Vector3(0.7, 0, 0)}],
		[0.50, 22.0, {"body": Vector3(-0.20, 0, 0), "bar": Vector3(-0.15, -0.1, 0), "handl_at": Vector3(-4.4, 5.6, -5.6), "sling": Vector3(0.9, 0, 0)}],
		[0.66, 22.0, {"body": Vector3(-0.20, -0.45, 0), "bar": Vector3(-0.15, -0.5, 0), "handl_at": Vector3(1.6, 6.0, -6.4), "sling": Vector3(0.9, 0, 0)}],
		[0.92, 16.0, {"body": Vector3(0, 0.1, 0), "bar": Vector3(0.05, 0.1, 0), "handl_at": Vector3(-4.6, 14.6, 0.6), "sling": Vector3(1.0, 0, 0)}],
		[1.25, 24.0, {"body": Vector3(-0.20, 0, 0), "bar": Vector3(-0.15, -0.1, 0), "handl_at": Vector3(-4.4, 5.2, -5.8), "sling": Vector3(0.9, 0, 0)}],
		[1.40, 24.0, {"body": Vector3(-0.22, -0.45, 0), "bar": Vector3(-0.15, -0.5, 0), "handl_at": Vector3(1.6, 5.4, -6.4), "sling": Vector3(0.9, 0, 0)}],
		[1.80, 7.0, {}]],
	"leap": [     # gathers his legs and comes down on you
		[0.0, 10.0, {"hips": Vector3(0, 0.3, 0.5), "body": Vector3(-0.22, 0, 0), "head": Vector3(0.10, 0, 0)}],
		[0.50, 20.0, {"hips": Vector3(0, 3.6, 0), "body": Vector3(0.10, 0, 0), "leg0_at": Vector3(4.2, 4.6, -6.6), "leg1_at": Vector3(-4.2, 4.6, -6.6), "leg2_at": Vector3(6.4, 4.0, 4.4), "leg3_at": Vector3(-6.4, 4.0, 4.4)}],
		[1.10, 26.0, {"hips": Vector3(0, 0.8, 0), "body": Vector3(-0.20, 0, 0)}],
		[1.55, 7.0, {}]],
}

## What he does at this moment of a move: [speed, pose].
static func at(clip: String, t: float) -> Array:
	var now := [7.0, {}]
	for key: Array in CLIPS.get(clip, []):
		if t >= key[0]:
			now = [key[1], key[2]]
	return now
