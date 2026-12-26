class_name ConductorMoves
extends RefCounted
## The Conductor's whole moveset as poses: [from this moment, how fast he goes there, pose].
## Joints a pose leaves out go back to STAND (or BEAST in his second form), see
## scripts/conductor_model.gd. What a move does to you is in scripts/conductor.gd.
##
## Hands: his ticket punch points where the fist's thumb points, so
## "handr": (0, 0, 0) is straight ahead, x up tips it up, x down tips it down.

## How long each one takes.
const LENGTH := {
	"walk": 999.0, "still": 999.0,
	"slam": 2.05, "swipe": 1.80, "snap": 2.25, "tickets": 1.80, "stomp": 1.25, "whistle": 2.70, "daze": 3.70,
	"charge": 3.30, "pounce": 2.15, "antlers": 1.85, "embers": 2.50, "breath": 3.00, "pound": 2.75, "kick": 1.20, "roar": 1.90,
}

const CLIPS := {
	# --- First form ------------------------------------------------------------
	"slam": [   # the punch comes down like a hammer
		[0.0, 8.0, {"hips": Vector3(0, -0.15, 0.5), "body": Vector3(0.24, -0.35, 0), "neck": Vector3(-0.25, 0, 0), "head": Vector3(-0.05, 0.3, 0), "handr_at": Vector3(2.2, 9.1, 0.6), "handr": Vector3(1.9, 0, 0),
			"arml": Vector3(0.7, 0, -0.7), "forel": Vector3(1.0, 0, 0), "claws": Vector3(0.5, 0, 0), "footr": Vector3(0.35, 0, 0.7), "footl": Vector3(-0.25, 0, -0.6)}],
		[0.70, 30.0, {"hips": Vector3(0, -1.45, -0.6), "body": Vector3(-1.02, 0.15, 0), "neck": Vector3(0.20, 0, 0), "head": Vector3(0.62, 0, 0), "handr_at": Vector3(0.6, 1.28, -4.1), "handr": Vector3(-0.10, 0, 0),
			"arml": Vector3(-0.9, 0, -0.9), "forel": Vector3(0.3, 0, 0), "claws": Vector3(0.5, 0, 0), "footr": Vector3(0.35, 0, 0.8), "footl": Vector3(-0.30, 0, -1.0)}],
		[1.55, 6.0, {}]],
	"swipe": [  # bare claws across, and straight back again
		[0.0, 10.0, {"hips": Vector3(0, -0.8, 0.2), "body": Vector3(-0.45, 0.80, 0.05), "neck": Vector3(-0.2, -0.35, 0), "head": Vector3(0.35, -0.35, 0), "handl_at": Vector3(-3.3, 4.2, 1.2), "handl": Vector3(0.9, 0.9, 0), "claws": Vector3(0.45, 0, 0),
			"armr": Vector3(-0.3, 0, 0.4), "footl": Vector3(-0.35, 0, 0.9), "footr": Vector3(0.3, 0, -0.7)}],
		[0.50, 26.0, {"hips": Vector3(0, -1.35, -0.3), "body": Vector3(-0.92, 0.10, 0), "neck": Vector3(0.1, 0, 0), "head": Vector3(0.55, 0, 0), "handl_at": Vector3(-1.7, 1.75, -4.4), "handl": Vector3(1.15, 0.2, 0), "claws": Vector3(0.1, 0, 0),
			"armr": Vector3(-0.5, 0, 0.5), "footl": Vector3(-0.35, 0, 0.9), "footr": Vector3(0.3, 0, -0.8)}],
		[0.60, 26.0, {"hips": Vector3(0, -1.30, -0.4), "body": Vector3(-0.85, -0.65, 0), "neck": Vector3(0.1, 0.3, 0), "head": Vector3(0.50, 0.25, 0), "handl_at": Vector3(1.5, 2.0, -4.0), "handl": Vector3(1.1, -1.0, 0), "claws": Vector3(-0.2, 0, 0),
			"armr": Vector3(-0.7, 0, 0.6), "footl": Vector3(-0.35, 0, 0.9), "footr": Vector3(0.3, 0, -0.8)}],
		[1.04, 26.0, {"hips": Vector3(0, -1.35, -0.6), "body": Vector3(-0.92, 0.0, 0), "neck": Vector3(0.1, 0, 0), "head": Vector3(0.55, 0, 0), "handl_at": Vector3(-1.0, 1.75, -4.6), "handl": Vector3(1.15, 0.0, 0), "claws": Vector3(0.3, 0, 0),
			"armr": Vector3(-0.4, 0, 0.5), "footl": Vector3(-0.35, 0, -0.5), "footr": Vector3(0.3, 0, 0.8)}],
		[1.14, 26.0, {"hips": Vector3(0, -1.2, -0.5), "body": Vector3(-0.72, 0.80, 0), "neck": Vector3(0.0, -0.3, 0), "head": Vector3(0.45, -0.3, 0), "handl_at": Vector3(-3.7, 2.5, -1.2), "handl": Vector3(1.0, 1.1, 0), "claws": Vector3(0.5, 0, 0),
			"armr": Vector3(-0.2, 0, 0.4), "footl": Vector3(-0.35, 0, -0.5), "footr": Vector3(0.3, 0, 0.8)}],
		[1.42, 7.0, {}]],
	"snap": [   # tickets, please: three snaps, each one a step further
		[0.0, 10.0, {"hips": Vector3(0, -1.0, 0.5), "body": Vector3(-0.48, -0.55, 0), "neck": Vector3(-0.15, 0.3, 0), "head": Vector3(0.35, 0.25, 0.1), "handr_at": Vector3(2.3, 2.9, 0.2), "handr": Vector3(-0.05, 0, 0), "arml": Vector3(0.6, 0, -0.6), "forel": Vector3(1.0, 0, 0),
			"footr": Vector3(0.35, 0, 0.8), "footl": Vector3(-0.3, 0, -0.7), "jaws": Vector3(0.62, 0, 0)}],
		[0.60, 28.0, "SNAP_OUT"], [0.82, 14.0, "SNAP_IN"], [1.02, 28.0, "SNAP_OUT"], [1.24, 14.0, "SNAP_IN"], [1.44, 28.0, "SNAP_OUT"], [1.85, 7.0, {}]],
	"tickets": [ # deals them out like cards, one way and then the other
		[0.0, 11.0, {"hips": Vector3(0, -0.6, 0.1), "body": Vector3(-0.22, -0.65, 0), "neck": Vector3(-0.2, 0.3, 0), "head": Vector3(0.25, 0.3, 0.1), "handl_at": Vector3(1.5, 5.3, -2.2), "handl": Vector3(1.5, -1.3, 0), "claws": Vector3(-0.5, 0, 0), "armr": Vector3(-0.2, 0, 0.3)}],
		[0.58, 28.0, {"hips": Vector3(0, -0.8, -0.2), "body": Vector3(-0.42, 0.55, 0), "neck": Vector3(-0.1, -0.2, 0), "head": Vector3(0.3, -0.2, 0), "handl_at": Vector3(-3.6, 4.7, -2.6), "handl": Vector3(1.6, 0.9, 0), "claws": Vector3(0.4, 0, 0), "armr": Vector3(-0.4, 0, 0.4)}],
		[1.08, 28.0, {"hips": Vector3(0, -0.8, -0.3), "body": Vector3(-0.45, -0.60, 0), "neck": Vector3(-0.1, 0.2, 0), "head": Vector3(0.3, 0.2, 0), "handl_at": Vector3(1.2, 4.7, -3.2), "handl": Vector3(1.6, -1.0, 0), "claws": Vector3(0.4, 0, 0), "armr": Vector3(-0.2, 0, 0.3)}],
		[1.42, 7.0, {}]],
	"stomp": [  # get off his hooves
		[0.0, 13.0, {"hips": Vector3(-0.25, 0.05, 0.3), "body": Vector3(0.10, 0.1, 0.10), "neck": Vector3(-0.55, 0, 0), "head": Vector3(-0.15, 0, 0), "footr": Vector3(0.1, 2.7, -1.3), "heelr": Vector3(-0.5, 0, 0), "footl": Vector3(-0.1, 0, 0.3),
			"armr": Vector3(-0.4, 0, 0.8), "arml": Vector3(-0.3, 0, -1.0), "forel": Vector3(0.7, 0, 0), "claws": Vector3(0.4, 0, 0)}],
		[0.52, 34.0, {"hips": Vector3(0.1, -1.2, -0.3), "body": Vector3(-0.50, 0, 0), "neck": Vector3(-0.1, 0, 0), "head": Vector3(0.3, 0, 0), "footr": Vector3(0.1, 0, -1.3), "footl": Vector3(-0.2, 0, 0.7), "armr": Vector3(-0.6, 0, 0.5), "arml": Vector3(-0.6, 0, -0.7), "forel": Vector3(0.5, 0, 0)}],
		[0.90, 7.0, {}]],
	"whistle": [ # one long blow, and the coal comes down
		[0.0, 9.0, {"hips": Vector3(0, -0.3, 0.2), "body": Vector3(-0.22, 0, 0), "neck": Vector3(-0.22, 0, 0), "head": Vector3(0.10, 0, 0), "handl_at": Vector3(-0.55, 5.9, -3.9), "handl": Vector3(2.3, -0.9, 0), "claws": Vector3(-0.7, 0, 0), "handr_at": Vector3(2.9, 7.6, -0.6), "handr": Vector3(1.4, 0, 0)}],
		[0.55, 18.0, {"hips": Vector3(0, -0.1, 0.4), "body": Vector3(-0.02, 0, 0), "neck": Vector3(-0.16, 0, 0), "head": Vector3(0.18, 0, 0), "handl_at": Vector3(-0.55, 6.7, -3.6), "handl": Vector3(2.5, -0.9, 0), "claws": Vector3(-0.7, 0, 0), "handr_at": Vector3(2.7, 9.0, -0.2), "handr": Vector3(1.6, 0, 0)}],
		[1.35, 20.0, {"hips": Vector3(0, -0.6, 0), "body": Vector3(-0.30, 0, 0), "head": Vector3(0.25, 0, 0), "handl_at": Vector3(-3.0, 4.4, -1.6), "handl": Vector3(0.8, 0.5, 0), "handr_at": Vector3(2.4, 5.6, -3.0), "handr": Vector3(0.1, 0, 0)}],
		[2.20, 7.0, {}]],
	"daze": [   # down on one knee
		[0.0, 14.0, {"hips": Vector3(0, -2.35, 0.2), "body": Vector3(-0.62, 0.10, 0.10), "neck": Vector3(-0.45, 0, 0), "head": Vector3(-0.30, 0.1, 0.25), "earr": Vector3(0, 0.1, -0.7), "earl": Vector3(0, -0.1, 0.7), "handr_at": Vector3(1.9, 1.45, -2.7), "handr": Vector3(-0.05, 0, 0),
			"arml": Vector3(0.55, 0, -0.15), "forel": Vector3(0.3, 0, 0), "footr": Vector3(0.2, 0, -1.3), "footl": Vector3(-0.2, 0, 1.6), "heell": Vector3(0.9, 0, 0), "hat": Vector3(-0.25, 0, 0.12)}],
		[3.25, 6.0, {}]],
	# --- Second form -----------------------------------------------------------
	"charge": [ # antlers down
		[0.0, 9.0, {"hips": Vector3(0, -1.15, 2.4), "body": Vector3(-1.34, 0, 0), "neck": Vector3(0.10, 0, 0), "head": Vector3(0.18, 0, 0), "jaw": Vector3(-0.10, 0, 0), "earr": Vector3(0, -0.8, 0.2), "earl": Vector3(0, 0.8, -0.2), "handr_at": Vector3(1.7, 1.42, -2.2), "handl_at": Vector3(-1.7, 0.62, -1.9),
			"footr": Vector3(0.45, 0, 2.9), "footl": Vector3(-0.45, 0, 2.1)}],
		[0.90, 18.0, {"hips": Vector3(0, -0.8, 1.3), "body": Vector3(-1.36, 0, 0), "neck": Vector3(0.05, 0, 0), "head": Vector3(0.22, 0, 0), "jaw": Vector3(-0.30, 0, 0), "earr": Vector3(0, -0.9, 0.3), "earl": Vector3(0, 0.9, -0.3), "handr_at": Vector3(1.5, 1.42, -3.4), "handl_at": Vector3(-1.5, 0.62, -3.0), "footr": Vector3(0.4, 0, 1.7), "footl": Vector3(-0.4, 0, 1.5)}],
		[2.20, 16.0, {"hips": Vector3(0, -1.9, 1.9), "body": Vector3(-1.10, 0.05, 0.12), "neck": Vector3(-0.15, 0.15, 0), "head": Vector3(0.05, 0.1, 0.3), "jaw": Vector3(-0.35, 0, 0), "earr": Vector3(0, 0.1, -0.7), "earl": Vector3(0, -0.1, 0.7), "handr_at": Vector3(2.3, 1.42, -2.6), "handl_at": Vector3(-2.4, 0.62, -2.0), "footr": Vector3(0.7, 0, 2.6), "footl": Vector3(-0.7, 0, 2.3)}],
		[2.95, 7.0, {}]],
	"pounce": [
		[0.0, 11.0, {"hips": Vector3(0, -1.85, 2.2), "body": Vector3(-1.12, 0, 0), "neck": Vector3(0.45, 0, 0), "head": Vector3(0.62, 0, 0), "jaw": Vector3(-0.15, 0, 0), "handr_at": Vector3(1.9, 1.42, -2.4), "handl_at": Vector3(-1.9, 0.62, -2.0), "footr": Vector3(0.6, 0, 2.2), "footl": Vector3(-0.6, 0, 1.9)}],
		[0.52, 16.0, {"hips": Vector3(0, 0.2, 0.6), "body": Vector3(-0.75, 0, 0), "neck": Vector3(0.35, 0, 0), "head": Vector3(0.30, 0, 0), "jaw": Vector3(-0.55, 0, 0), "handr_at": Vector3(2.9, 6.6, -2.8), "handr": Vector3(-1.5, 1.2, 0), "handl_at": Vector3(-2.9, 6.6, -2.8), "handl": Vector3(2.2, 0.3, 0), "claws": Vector3(0.5, 0, 0),
			"footr": Vector3(0.5, 0.8, 2.6), "footl": Vector3(-0.5, 0.8, 2.2), "heelr": Vector3(0.9, 0, 0), "heell": Vector3(0.9, 0, 0)}],
		[1.20, 34.0, {"hips": Vector3(0, -1.6, 1.4), "body": Vector3(-1.34, 0, 0), "neck": Vector3(0.55, 0, 0), "head": Vector3(0.70, 0, 0), "jaw": Vector3(-0.45, 0, 0), "handr_at": Vector3(2.1, 1.42, -3.6), "handl_at": Vector3(-2.1, 0.62, -3.4), "footr": Vector3(0.7, 0, 1.9), "footl": Vector3(-0.7, 0, 1.6)}],
		[1.70, 7.0, {}]],
	"antlers": [ # a sweep of fire, low, both ways
		[0.0, 11.0, {"hips": Vector3(0, -1.1, 1.8), "body": Vector3(-1.30, 0.35, 0), "neck": Vector3(-0.05, 0.55, 0), "head": Vector3(0.10, 0.45, -0.25), "earr": Vector3(0, -0.8, 0.2), "earl": Vector3(0, 0.8, -0.2)}],
		[0.56, 24.0, {"hips": Vector3(0, -1.3, 1.5), "body": Vector3(-1.36, -0.45, 0), "neck": Vector3(-0.12, -0.70, 0), "head": Vector3(0.05, -0.60, 0.30), "jaw": Vector3(-0.35, 0, 0)}],
		[1.08, 24.0, {"hips": Vector3(0, -1.3, 1.4), "body": Vector3(-1.36, 0.45, 0), "neck": Vector3(-0.12, 0.70, 0), "head": Vector3(0.05, 0.60, -0.30), "jaw": Vector3(-0.35, 0, 0)}],
		[1.42, 7.0, {}]],
	"embers": [ # rears up and shakes the fire off
		[0.0, 10.0, {"hips": Vector3(0, -1.4, 1.6), "body": Vector3(-1.15, 0, 0), "neck": Vector3(0.1, 0, 0), "head": Vector3(0.2, 0, 0)}],
		[0.55, 15.0, {"hips": Vector3(0, -0.45, 0.7), "body": Vector3(-0.28, 0, 0), "neck": Vector3(-0.10, 0, 0), "head": Vector3(0.30, 0, 0), "jaw": Vector3(-0.55, 0, 0), "handr_at": Vector3(2.9, 5.2, -2.6), "handr": Vector3(-0.6, 1.2, 0), "handl_at": Vector3(-2.9, 5.2, -2.6), "handl": Vector3(1.6, 0.3, 0), "claws": Vector3(0.5, 0, 0), "footr": Vector3(0.5, 0, 1.0), "footl": Vector3(-0.5, 0, 0.6)}],
		[1.75, 20.0, {"hips": Vector3(0, -1.1, 1.5), "jaw": Vector3(-0.2, 0, 0)}],
		[2.10, 7.0, {}]],
	"breath": [
		[0.0, 10.0, {"hips": Vector3(0, -0.8, 1.9), "body": Vector3(-1.05, 0, 0), "neck": Vector3(0.65, 0, 0), "head": Vector3(0.75, 0, 0), "jaw": Vector3(-0.05, 0, 0)}],
		[0.82, 20.0, {"hips": Vector3(0, -1.0, 1.4), "body": Vector3(-1.24, 0, 0), "neck": Vector3(0.36, 0, 0), "head": Vector3(0.62, 0, 0), "jaw": Vector3(-0.72, 0, 0)}],
		[2.45, 9.0, {}]],
	"pound": [  # drums on the floor: jump every beat
		[0.0, 10.0, "BOTH_UP"], [0.62, 34.0, "RIGHT_DOWN"], [0.90, 16.0, "RIGHT_UP"], [1.16, 34.0, "LEFT_DOWN"], [1.44, 14.0, "BOTH_UP"], [1.86, 36.0, "BOTH_DOWN"], [2.35, 7.0, {}]],
	"kick": [   # nobody stands behind a deer
		[0.0, 13.0, {"hips": Vector3(0, -0.9, 0.4), "body": Vector3(-1.42, 0, 0), "neck": Vector3(0.4, 0.9, 0), "head": Vector3(0.3, 0.5, 0), "footr": Vector3(0.35, 0.3, 0.4), "footl": Vector3(-0.35, 0.3, 0.3)}],
		[0.40, 34.0, {"hips": Vector3(0, 0.0, 0.0), "body": Vector3(-1.75, 0, 0), "neck": Vector3(0.6, 0.6, 0), "head": Vector3(0.6, 0.4, 0), "jaw": Vector3(-0.4, 0, 0), "footr": Vector3(0.45, 2.1, 3.3), "footl": Vector3(-0.45, 2.1, 3.3), "heelr": Vector3(1.35, 0, 0), "heell": Vector3(1.35, 0, 0)}],
		[0.68, 11.0, {}]],
	"roar": [
		[0.0, 10.0, {"hips": Vector3(0, -1.0, 1.7), "body": Vector3(-1.25, 0, 0), "neck": Vector3(0.1, 0, 0), "head": Vector3(0.1, 0, 0)}],
		[0.42, 18.0, {"hips": Vector3(0, -0.7, 1.4), "body": Vector3(-1.05, 0, 0), "neck": Vector3(0.55, 0, 0), "head": Vector3(0.62, 0, 0), "jaw": Vector3(-0.74, 0, 0), "earr": Vector3(0, -0.8, 0.3), "earl": Vector3(0, 0.8, -0.3)}],
		[1.50, 8.0, {}]],
}

## Poses that come back more than once.
const PARTS := {
	"SNAP_OUT": {"hips": Vector3(0, -1.35, -0.8), "body": Vector3(-0.86, 0.45, 0), "neck": Vector3(0.1, -0.2, 0), "head": Vector3(0.5, -0.15, 0), "handr_at": Vector3(0.35, 2.15, -4.6), "handr": Vector3(-0.08, 0.05, 0), "arml": Vector3(-0.6, 0, -0.7), "forel": Vector3(0.4, 0, 0), "footr": Vector3(0.35, 0, 0.9), "footl": Vector3(-0.3, 0, -1.1)},
	"SNAP_IN": {"hips": Vector3(0, -1.1, 0.0), "body": Vector3(-0.62, -0.25, 0), "neck": Vector3(0.0, 0.1, 0), "head": Vector3(0.4, 0.1, 0), "handr_at": Vector3(1.7, 2.6, -1.9), "handr": Vector3(-0.05, 0, 0), "arml": Vector3(0.2, 0, -0.6), "forel": Vector3(0.7, 0, 0), "footr": Vector3(0.35, 0, 0.8), "footl": Vector3(-0.3, 0, -0.8), "jaws": Vector3(0.62, 0, 0)},
	"BOTH_UP": {"hips": Vector3(0, -0.6, 1.0), "body": Vector3(-0.52, 0, 0), "neck": Vector3(-0.1, 0, 0), "head": Vector3(0.35, 0, 0), "jaw": Vector3(-0.3, 0, 0), "handr_at": Vector3(2.0, 7.4, -3.0), "handr": Vector3(-1.4, 1.2, 0), "handl_at": Vector3(-2.0, 7.4, -3.0), "handl": Vector3(2.0, 0.2, 0), "footr": Vector3(0.6, 0, 1.4), "footl": Vector3(-0.6, 0, 1.0)},
	"RIGHT_UP": {"hips": Vector3(0, -1.0, 1.2), "body": Vector3(-0.95, -0.2, 0), "neck": Vector3(0.1, 0, 0), "head": Vector3(0.5, 0, 0), "jaw": Vector3(-0.3, 0, 0), "handr_at": Vector3(2.0, 1.42, -4.0), "handl_at": Vector3(-2.0, 6.0, -3.4), "handl": Vector3(2.0, 0.2, 0), "footr": Vector3(0.6, 0, 1.5), "footl": Vector3(-0.6, 0, 1.2)},
	"RIGHT_DOWN": {"hips": Vector3(0, -1.2, 1.2), "body": Vector3(-1.12, 0.25, 0), "neck": Vector3(0.2, 0, 0), "head": Vector3(0.6, 0, 0), "jaw": Vector3(-0.4, 0, 0), "handr_at": Vector3(1.6, 1.42, -4.4), "handl_at": Vector3(-2.2, 5.4, -3.0), "handl": Vector3(2.0, 0.2, 0), "footr": Vector3(0.6, 0, 1.5), "footl": Vector3(-0.6, 0, 1.2)},
	"LEFT_DOWN": {"hips": Vector3(0, -1.2, 1.2), "body": Vector3(-1.12, -0.25, 0), "neck": Vector3(0.2, 0, 0), "head": Vector3(0.6, 0, 0), "jaw": Vector3(-0.4, 0, 0), "handr_at": Vector3(2.2, 4.6, -3.2), "handr": Vector3(-1.0, 1.2, 0), "handl_at": Vector3(-1.6, 0.62, -4.4), "footr": Vector3(0.6, 0, 1.5), "footl": Vector3(-0.6, 0, 1.2)},
	"BOTH_DOWN": {"hips": Vector3(0, -1.5, 1.2), "body": Vector3(-1.28, 0, 0), "neck": Vector3(0.3, 0, 0), "head": Vector3(0.7, 0, 0), "jaw": Vector3(-0.5, 0, 0), "handr_at": Vector3(1.6, 1.42, -4.5), "handl_at": Vector3(-1.6, 0.62, -4.5), "footr": Vector3(0.6, 0, 1.6), "footl": Vector3(-0.6, 0, 1.3)},
}

## The pose for a moment of a move, and how fast to get there: [pose, speed].
static func at(clip: String, t: float) -> Array:
	var keys: Array = CLIPS.get(clip, [])
	var found := [{}, 9.0]
	for k: Array in keys:
		if t >= k[0]:
			found = [PARTS[k[2]] if k[2] is String else k[2], k[1]]
	return found
