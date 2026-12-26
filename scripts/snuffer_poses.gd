class_name SnufferPoses
extends RefCounted
## Every pose and animation of the Snuffer, as lists of [time, pose].
## Wings are (roll, back, up) for both sides, so + always means back and up.
## Joints left out of a pose go to STAND, or to flapping if the clip is a flying one.

const FOLD := Vector3(0.1, 0.5, -1.05)
const FOLD2 := Vector3(0, 0.9, -0.2)

const STAND := {
	"body": Vector3(-0.14, 0, 0), "head": Vector3(0.12, 0, 0), "jaw": Vector3.ZERO, "tail": Vector3(0.1, 0, 0),
	"wr": FOLD, "wr2": FOLD2, "wl": FOLD, "wl2": FOLD2,
	"ll": Vector3.ZERO, "lr": Vector3.ZERO, "sl": Vector3.ZERO, "sr": Vector3.ZERO,
	"at": Vector3.ZERO, "turn": Vector3.ZERO,
}
const SPREAD := {
	"body": Vector3(0.22, 0, 0), "head": Vector3(-0.35, 0, 0), "jaw": Vector3(-0.7, 0, 0),
	"wr": Vector3(1.1, 0.1, 0.55), "wr2": Vector3(0, 0.1, 0.3), "wl": Vector3(1.1, 0.1, 0.55), "wl2": Vector3(0, 0.1, 0.3),
	"tail": Vector3(-0.5, 0, 0),
}
const TUCK := {"ll": Vector3(-1.1, 0, 0), "lr": Vector3(-1.0, 0, 0), "sl": Vector3(0.5, 0, 0), "sr": Vector3(0.4, 0, 0)}

## fly: wings flap where the pose doesn't say otherwise. t: length. hold: loops the last pose.
const CLIPS := {
	"stand": {"t": 1.0, "keys": [[0.0, {}]]},
	"fly": {"t": 1.0, "fly": 1.0, "keys": [[0.0, {}]]},
	# --- Showing off
	"scream": {"t": 2.6, "keys": [
		[0.0, {}],
		[0.30, {"body": Vector3(-0.75, 0, 0), "head": Vector3(-0.35, 0, 0), "wr": Vector3(0.2, 0.9, -1.1), "wl": Vector3(0.2, 0.9, -1.1)}],
		[0.46, SPREAD],
		[2.15, {"body": Vector3(0.28, 0, 0), "head": Vector3(-0.5, 0, 0), "jaw": Vector3(-0.85, 0, 0),
			"wr": Vector3(1.2, 0.0, 0.75), "wr2": Vector3(0, 0, 0.4), "wl": Vector3(1.2, 0.0, 0.75), "wl2": Vector3(0, 0, 0.4), "tail": Vector3(-0.6, 0, 0)}],
		[2.6, {}]]},
	"sharpen": {"t": 1.3, "keys": [   # drags the beak along the blades
		[0.0, {}],
		[0.25, {"body": Vector3(0.0, -0.4, 0), "head": Vector3(-0.1, -0.5, 0.3), "wr": Vector3(0.7, -0.9, 0.1), "wr2": Vector3(0, -0.9, 0.3)}],
		[0.6, {"body": Vector3(0.05, 0.1, 0), "head": Vector3(-0.2, 0.4, -0.3), "jaw": Vector3(-0.25, 0, 0), "wr": Vector3(0.7, -1.1, 0.2), "wr2": Vector3(0, -1.2, 0.5)}],
		[0.9, {"body": Vector3(0.0, -0.4, 0), "head": Vector3(-0.1, -0.5, 0.3), "wr": Vector3(0.7, -0.9, 0.1), "wr2": Vector3(0, -0.9, 0.3)}],
		[1.3, {}]]},
	"guard": {"t": 3.2, "keys": [     # steel wing snaps shut in front like a door
		[0.0, {}],
		[0.10, {"body": Vector3(-0.35, 0.25, 0), "head": Vector3(0.1, -0.2, 0), "wr": Vector3(1.35, -1.05, 0.42), "wr2": Vector3(0, -1.25, 0.1), "wl": Vector3(0.2, 0.8, -0.5), "ll": Vector3(0.3, 0, 0), "lr": Vector3(-0.3, 0, 0)}],
		[0.30, {"body": Vector3(-0.05, 0.3, 0), "head": Vector3(0.1, -0.2, 0), "wr": Vector3(1.35, -1.0, 0.42), "wr2": Vector3(0, -1.2, 0.1), "wl": Vector3(0.2, 0.9, -0.3), "ll": Vector3(0.3, 0, 0), "lr": Vector3(-0.3, 0, 0)}],
		[0.50, {"body": Vector3(-0.35, 0.25, 0), "head": Vector3(0.1, -0.2, 0), "wr": Vector3(1.35, -1.05, 0.42), "wr2": Vector3(0, -1.25, 0.1), "wl": Vector3(0.2, 0.8, -0.5), "ll": Vector3(0.3, 0, 0), "lr": Vector3(-0.3, 0, 0)}],
		[1.15, {"body": Vector3(-0.38, 0.25, 0), "head": Vector3(0.15, -0.2, 0.1), "wr": Vector3(1.35, -1.05, 0.36), "wr2": Vector3(0, -1.25, 0.05), "wl": Vector3(0.2, 0.8, -0.6), "ll": Vector3(0.3, 0, 0), "lr": Vector3(-0.3, 0, 0)}],
		[2.5, {"body": Vector3(-0.36, 0.0, 0), "head": Vector3(0.25, 0, 0.12), "wr": Vector3(1.2, -0.3, -0.45), "wr2": Vector3(0, -0.4, 0), "wl": Vector3(0.2, 0.7, -0.8)}],
		[3.2, {"body": Vector3(-0.38, 0.0, 0), "head": Vector3(0.27, 0, 0.12), "wr": Vector3(0.8, 0.1, -0.7), "wr2": Vector3(0, 0.2, 0), "wl": Vector3(0.2, 0.7, -0.8)}]]},
	# --- Steel wing
	"slash": {"t": 1.05, "keys": [    # wide swing across
		[0.0, {}],
		[0.36, {"body": Vector3(-0.15, -0.95, 0.12), "head": Vector3(0.1, 0.8, 0), "wr": Vector3(0.5, 0.75, 0.15), "wr2": Vector3(0, 0.5, 0.1), "wl": Vector3(0.3, -0.5, -0.4), "lr": Vector3(-0.4, 0, 0), "ll": Vector3(0.35, 0, 0)}],
		[0.46, {"body": Vector3(-0.15, -1.05, 0.12), "head": Vector3(0.1, 0.9, 0), "wr": Vector3(0.5, 0.85, 0.2), "wr2": Vector3(0, 0.6, 0.1), "wl": Vector3(0.3, -0.5, -0.4), "lr": Vector3(-0.4, 0, 0), "ll": Vector3(0.35, 0, 0)}],
		[0.60, {"body": Vector3(-0.35, 0.95, -0.1), "head": Vector3(0.2, -0.6, 0), "jaw": Vector3(-0.5, 0, 0), "wr": Vector3(0.5, -1.0, -0.25), "wr2": Vector3(0, -0.5, 0), "wl": Vector3(0.2, 0.9, 0.1), "wl2": Vector3(0, 0.5, 0.2), "lr": Vector3(0.5, 0, 0), "ll": Vector3(-0.4, 0, 0)}],
		[0.80, {"body": Vector3(-0.3, 1.1, -0.1), "head": Vector3(0.2, -0.7, 0), "wr": Vector3(0.5, -1.15, -0.3), "wr2": Vector3(0, -0.6, 0), "wl": Vector3(0.2, 0.9, 0.1), "lr": Vector3(0.5, 0, 0), "ll": Vector3(-0.4, 0, 0)}],
		[1.05, {}]]},
	"backhand": {"t": 0.85, "keys": [ # the same wing whips back
		[0.0, {"body": Vector3(-0.3, 1.1, -0.1), "wr": Vector3(0.5, -1.15, -0.3), "wr2": Vector3(0, -0.6, 0)}],
		[0.24, {"body": Vector3(-0.2, 1.25, -0.15), "head": Vector3(0.1, -0.9, 0), "wr": Vector3(-0.3, -1.35, 0.0), "wr2": Vector3(0, -0.9, 0), "wl": Vector3(0.2, 0.9, 0.0)}],
		[0.38, {"body": Vector3(-0.1, -0.9, 0.15), "head": Vector3(0.1, 0.7, 0), "jaw": Vector3(-0.5, 0, 0), "wr": Vector3(-0.3, 0.5, 0.15), "wr2": Vector3(0, 0.3, 0.1), "wl": Vector3(0.2, -0.4, -0.3), "lr": Vector3(-0.4, 0, 0), "ll": Vector3(0.45, 0, 0)}],
		[0.58, {"body": Vector3(-0.1, -1.0, 0.15), "head": Vector3(0.1, 0.8, 0), "wr": Vector3(-0.3, 0.6, 0.2), "wl": Vector3(0.2, -0.4, -0.3), "ll": Vector3(0.45, 0, 0)}],
		[0.85, {}]]},
	"slam": {"t": 2.35, "keys": [     # overhead, gets stuck in the floor
		[0.0, {}],
		[0.50, {"body": Vector3(0.35, -0.35, 0.1), "head": Vector3(-0.2, 0.3, 0), "wr": Vector3(0.0, -0.5, 1.45), "wr2": Vector3(0, 0.0, 0.25), "wl": Vector3(0.3, 0.2, -0.3), "wl2": Vector3(0, 0.3, 0), "ll": Vector3(0.3, 0, 0), "at": Vector3(0, 0.25, 0.3)}],
		[0.66, {"body": Vector3(0.45, -0.4, 0.1), "head": Vector3(-0.25, 0.35, 0), "wr": Vector3(0.0, -0.5, 1.6), "wr2": Vector3(0, 0.0, 0.3), "wl": Vector3(0.3, 0.2, -0.3), "ll": Vector3(0.35, 0, 0), "at": Vector3(0, 0.45, 0.4)}],
		[0.78, {"body": Vector3(-0.85, 0.35, 0), "head": Vector3(0.6, -0.2, 0), "jaw": Vector3(-0.4, 0, 0), "wr": Vector3(0.0, -1.25, -0.42), "wr2": Vector3(0, -0.1, -0.12), "wl": Vector3(0.4, 0.8, 0.8), "wl2": Vector3(0, 0.3, 0.3), "ll": Vector3(-0.5, 0, 0), "lr": Vector3(0.7, 0, 0), "at": Vector3(0, -0.25, -0.4)}],
		[1.15, {"body": Vector3(-0.8, 0.35, 0), "head": Vector3(0.5, -0.2, 0.2), "wr": Vector3(0.0, -1.25, -0.42), "wr2": Vector3(0, -0.1, -0.12), "wl": Vector3(0.4, 0.8, 0.3), "ll": Vector3(-0.5, 0, 0), "lr": Vector3(0.7, 0, 0), "at": Vector3(0, -0.25, -0.4)}],
		[1.40, {"body": Vector3(-0.55, 0.2, 0.15), "head": Vector3(0.3, -0.2, -0.2), "wr": Vector3(0.0, -1.25, -0.6), "wr2": Vector3(0, -0.1, -0.12), "wl": Vector3(0.4, 0.8, 0.7), "ll": Vector3(-0.5, 0, 0), "lr": Vector3(0.7, 0, 0), "at": Vector3(0, -0.2, -0.1)}],
		[1.62, {"body": Vector3(-0.8, 0.35, -0.1), "head": Vector3(0.5, -0.2, 0.2), "wr": Vector3(0.0, -1.25, -0.42), "wr2": Vector3(0, -0.1, -0.12), "wl": Vector3(0.4, 0.8, 0.2), "ll": Vector3(-0.5, 0, 0), "lr": Vector3(0.7, 0, 0), "at": Vector3(0, -0.25, -0.4)}],
		[1.95, {"body": Vector3(0.25, -0.3, 0), "head": Vector3(-0.2, 0.2, 0), "wr": Vector3(0.3, -0.3, 0.6), "wr2": Vector3(0, 0.2, 0.1), "wl": Vector3(0.4, 0.4, 0.5), "at": Vector3(0, 0.1, 0.2)}],
		[2.35, {}]]},
	"spin": {"t": 3.1, "keys": [      # a top made of scissors ("turn" is added in code)
		[0.0, {}],
		[0.55, {"body": Vector3(-0.35, -0.9, 0), "head": Vector3(0.2, 0.8, 0), "wr": Vector3(0.3, 0.6, 0.0), "wr2": Vector3(0, 0.4, 0), "wl": Vector3(0.3, -0.6, -0.2)}],
		[0.75, {"body": Vector3(-0.1, 0, 0), "head": Vector3(0.0, 0, 0), "jaw": Vector3(-0.5, 0, 0), "wr": Vector3(0.2, 0.15, -0.12), "wr2": Vector3(0, 0.1, 0.05), "wl": Vector3(0.2, 0.15, 0.1), "wl2": Vector3(0, 0.1, 0.05), "ll": Vector3(0, 0, 0.1), "lr": Vector3(-0.9, 0, 0), "sr": Vector3(1.0, 0, 0)}],
		[2.9, {"body": Vector3(-0.1, 0, 0), "head": Vector3(0.0, 0, 0), "jaw": Vector3(-0.5, 0, 0), "wr": Vector3(0.2, 0.15, -0.12), "wr2": Vector3(0, 0.1, 0.05), "wl": Vector3(0.2, 0.15, 0.1), "wl2": Vector3(0, 0.1, 0.05), "ll": Vector3(0, 0, 0.1), "lr": Vector3(-0.9, 0, 0), "sr": Vector3(1.0, 0, 0)}],
		[3.1, {}]]},
	# --- Beak and claws
	"peck": {"t": 1.25, "keys": [     # three quick stabs
		[0.0, {}],
		[0.28, {"body": Vector3(0.4, 0, 0), "head": Vector3(-0.5, 0, 0), "wr": Vector3(0.2, 0.8, -0.6), "wl": Vector3(0.2, 0.8, -0.6), "at": Vector3(0, 0, 0.3)}],
		[0.36, {"body": Vector3(-1.0, 0, 0), "head": Vector3(-0.1, 0, 0), "jaw": Vector3(-0.3, 0, 0), "wr": Vector3(0.2, 0.9, 0.2), "wl": Vector3(0.2, 0.9, 0.2), "at": Vector3(0, -0.1, -0.6)}],
		[0.52, {"body": Vector3(0.1, 0.2, 0), "head": Vector3(-0.4, 0, 0), "wr": Vector3(0.2, 0.8, -0.4), "wl": Vector3(0.2, 0.8, -0.4)}],
		[0.60, {"body": Vector3(-1.0, 0.15, 0), "head": Vector3(-0.1, 0, 0.2), "jaw": Vector3(-0.3, 0, 0), "wr": Vector3(0.2, 0.9, 0.2), "wl": Vector3(0.2, 0.9, 0.2), "at": Vector3(0, -0.1, -0.8)}],
		[0.76, {"body": Vector3(0.1, -0.2, 0), "head": Vector3(-0.4, 0, 0), "wr": Vector3(0.2, 0.8, -0.4), "wl": Vector3(0.2, 0.8, -0.4)}],
		[0.84, {"body": Vector3(-1.1, -0.15, 0), "head": Vector3(-0.1, 0, -0.2), "jaw": Vector3(-0.3, 0, 0), "wr": Vector3(0.2, 0.9, 0.4), "wl": Vector3(0.2, 0.9, 0.4), "at": Vector3(0, -0.15, -1.0)}],
		[1.0, {"body": Vector3(-0.9, 0, 0), "head": Vector3(0.1, 0, 0), "at": Vector3(0, -0.1, -0.8)}],
		[1.25, {}]]},
	"stomp": {"t": 2.0, "keys": [     # straight up, then talons first
		[0.0, {"body": Vector3(-0.6, 0, 0), "head": Vector3(-0.2, 0, 0), "wr": Vector3(0.1, 0.2, -0.9), "wl": Vector3(0.1, 0.2, -0.9), "at": Vector3(0, -0.4, 0)}],
		[0.2, {"body": Vector3(0.2, 0, 0), "wr": Vector3(0, 0.1, 1.0), "wl": Vector3(0, 0.1, 1.0), "ll": Vector3(-0.6, 0, 0), "lr": Vector3(-0.6, 0, 0)}],
		[0.8, {"body": Vector3(0.7, 0, 0), "head": Vector3(-1.0, 0, 0), "jaw": Vector3(-0.5, 0, 0), "wr": Vector3(0.2, 0.5, 1.2), "wr2": Vector3(0, 0.4, 0.3), "wl": Vector3(0.2, 0.5, 1.2), "wl2": Vector3(0, 0.4, 0.3), "ll": Vector3(1.1, 0, 0), "lr": Vector3(1.2, 0, 0), "sl": Vector3(-0.5, 0, 0), "sr": Vector3(-0.5, 0, 0), "tail": Vector3(0.7, 0, 0)}],
		[1.12, {"body": Vector3(0.7, 0, 0), "head": Vector3(-1.0, 0, 0), "jaw": Vector3(-0.5, 0, 0), "wr": Vector3(0.2, 0.6, 1.3), "wr2": Vector3(0, 0.5, 0.3), "wl": Vector3(0.2, 0.6, 1.3), "wl2": Vector3(0, 0.5, 0.3), "ll": Vector3(0.9, 0, 0), "lr": Vector3(1.0, 0, 0), "sl": Vector3(-0.5, 0, 0), "sr": Vector3(-0.5, 0, 0)}],
		[1.22, {"body": Vector3(-0.8, 0, 0), "head": Vector3(0.4, 0, 0), "wr": Vector3(0.3, 0.3, -0.2), "wl": Vector3(0.3, 0.3, -0.2), "ll": Vector3(0.6, 0, 0), "lr": Vector3(0.6, 0, 0), "sl": Vector3(-0.8, 0, 0), "sr": Vector3(-0.8, 0, 0), "at": Vector3(0, -0.6, 0)}],
		[1.6, {"body": Vector3(-0.6, 0, 0), "head": Vector3(0.3, 0, 0), "at": Vector3(0, -0.4, 0)}],
		[2.0, {}]]},
	# --- Cloth wing
	"feathers": {"t": 1.5, "fly": 0.4, "keys": [
		[0.0, {}],
		[0.34, {"body": Vector3(0.1, 0.8, 0), "head": Vector3(0.0, -0.7, 0), "wl": Vector3(0.6, 0.8, 0.5), "wl2": Vector3(0, 0.6, 0.4)}],
		[0.44, {"body": Vector3(-0.2, -0.7, 0), "head": Vector3(0.1, 0.6, 0), "jaw": Vector3(-0.4, 0, 0), "wl": Vector3(0.6, -1.0, -0.1), "wl2": Vector3(0, -0.6, -0.1)}],
		[0.62, {"body": Vector3(-0.2, -0.8, 0), "head": Vector3(0.1, 0.7, 0), "wl": Vector3(0.6, -1.1, -0.2), "wl2": Vector3(0, -0.7, -0.1)}],
		[0.86, {"body": Vector3(0.1, 0.7, 0), "head": Vector3(0.0, -0.6, 0), "wl": Vector3(-0.2, 0.7, -0.3), "wl2": Vector3(0, 0.5, 0)}],
		[0.96, {"body": Vector3(-0.1, -0.7, 0), "head": Vector3(0.1, 0.6, 0), "jaw": Vector3(-0.4, 0, 0), "wl": Vector3(-0.2, -1.0, 0.5), "wl2": Vector3(0, -0.6, 0.2)}],
		[1.15, {"body": Vector3(-0.1, -0.7, 0), "head": Vector3(0.1, 0.6, 0), "wl": Vector3(-0.2, -1.0, 0.6)}],
		[1.5, {}]]},
	"gust": {"t": 2.3, "keys": [      # leans back and beats the air at you
		[0.0, {}],
		[0.45, {"body": Vector3(0.55, 0, 0), "head": Vector3(-0.6, 0, 0), "wr": Vector3(0.9, 0.9, 0.7), "wr2": Vector3(0, 0.6, 0.3), "wl": Vector3(0.9, 0.9, 0.7), "wl2": Vector3(0, 0.6, 0.3), "ll": Vector3(0.4, 0, 0), "lr": Vector3(-0.3, 0, 0)}],
		[1.95, {"body": Vector3(0.35, 0, 0), "head": Vector3(-0.4, 0, 0), "jaw": Vector3(-0.3, 0, 0), "ll": Vector3(0.4, 0, 0), "lr": Vector3(-0.3, 0, 0)}],
		[2.3, {}]]},
	# --- In the air
	"rise": {"t": 0.85, "fly": 1.4, "keys": [
		[0.0, {"body": Vector3(0.0, 0, 0)}],
		[0.6, {"body": Vector3(0.35, 0, 0), "head": Vector3(-0.6, 0, 0), "jaw": Vector3(-0.3, 0, 0)}],
		[0.85, {"body": Vector3(-0.8, 0, 0), "head": Vector3(0.4, 0, 0), "wr": Vector3(0, 0.6, 0.9), "wl": Vector3(0, 0.6, 0.9)}]]},
	"swoop": {"t": 1.0, "keys": [     # wings swept back like a dart
		[0.0, {"body": Vector3(-1.25, 0, 0), "head": Vector3(1.0, 0, 0), "wr": Vector3(0, 0.75, 0.35), "wr2": Vector3(0, 0.45, -0.1), "wl": Vector3(0, 0.75, 0.35), "wl2": Vector3(0, 0.45, -0.1), "tail": Vector3(-0.9, 0, 0)}],
		[1.0, {"body": Vector3(-1.2, 0, 0), "head": Vector3(1.0, 0, 0), "jaw": Vector3(-0.5, 0, 0), "wr": Vector3(0, 0.1, 0.05), "wr2": Vector3(0, 0.1, 0.0), "wl": Vector3(0, 0.1, 0.05), "wl2": Vector3(0, 0.1, 0.0), "tail": Vector3(-0.9, 0, 0)}]]},
	"glide": {"t": 1.0, "keys": [
		[0.0, {"body": Vector3(-1.05, 0, 0), "head": Vector3(0.85, 0, 0), "wr": Vector3(0, 0.05, 0.18), "wr2": Vector3(0, 0.1, 0.12), "wl": Vector3(0, 0.05, 0.18), "wl2": Vector3(0, 0.1, 0.12), "tail": Vector3(-0.8, 0, 0)}]]},
	"hop": {"t": 0.6, "keys": [       # flaps backward out of reach
		[0.0, {"body": Vector3(-0.3, 0, 0), "wr": Vector3(0.3, -0.2, 1.0), "wl": Vector3(0.3, -0.2, 1.0), "at": Vector3(0, -0.3, 0)}],
		[0.16, {"body": Vector3(0.5, 0, 0), "head": Vector3(-0.4, 0, 0), "wr": Vector3(0.9, -0.7, -0.4), "wr2": Vector3(0, -0.4, 0), "wl": Vector3(0.9, -0.7, -0.4), "wl2": Vector3(0, -0.4, 0), "ll": Vector3(0.7, 0, 0), "lr": Vector3(0.5, 0, 0)}],
		[0.6, {}]]},
	# --- Taking it
	"flinch": {"t": 0.32, "keys": [
		[0.0, {"body": Vector3(0.45, 0.35, 0.2), "head": Vector3(-0.5, -0.4, 0.3), "jaw": Vector3(-0.6, 0, 0), "wr": Vector3(0.3, 0.3, 0.2), "wl": Vector3(0.3, 0.3, 0.3)}],
		[0.32, {}]]},
	"daze": {"t": 3.0, "keys": [      # belly up, then sits there seeing stars
		[0.0, {"body": Vector3(0.9, 0.3, 0.4), "head": Vector3(-0.7, 0, 0.4), "jaw": Vector3(-0.8, 0, 0), "wr": Vector3(0.3, 0, 0.9), "wl": Vector3(0.3, 0, 0.9), "ll": Vector3(1.0, 0, 0), "lr": Vector3(1.2, 0, 0)}],
		[0.35, {"body": Vector3(0.55, 0, 0.15), "head": Vector3(-0.2, 0.3, 0.5), "jaw": Vector3(-0.5, 0, 0), "wr": Vector3(0.0, 0.2, -0.38), "wr2": Vector3(0, 0.2, 0.2), "wl": Vector3(0.0, 0.2, -0.38), "wl2": Vector3(0, 0.2, 0.2), "ll": Vector3(1.3, 0, -0.25), "lr": Vector3(1.4, 0, 0.25), "sl": Vector3(-0.2, 0, 0), "at": Vector3(0, -1.15, 0.2), "tail": Vector3(-0.7, 0, 0)}],
		[1.2, {"body": Vector3(0.40, 0, -0.15), "head": Vector3(0.2, -0.3, -0.5), "jaw": Vector3(-0.2, 0, 0), "wr": Vector3(0.0, 0.2, -0.33), "wr2": Vector3(0, 0.2, 0.2), "wl": Vector3(0.0, 0.2, -0.42), "wl2": Vector3(0, 0.2, 0.2), "ll": Vector3(1.3, 0, -0.25), "lr": Vector3(1.4, 0, 0.25), "at": Vector3(0, -1.15, 0.2), "tail": Vector3(-0.7, 0, 0)}],
		[2.1, {"body": Vector3(0.50, 0, 0.15), "head": Vector3(-0.1, 0.3, 0.5), "jaw": Vector3(-0.4, 0, 0), "wr": Vector3(0.0, 0.2, -0.42), "wr2": Vector3(0, 0.2, 0.2), "wl": Vector3(0.0, 0.2, -0.33), "wl2": Vector3(0, 0.2, 0.2), "ll": Vector3(1.3, 0, -0.25), "lr": Vector3(1.4, 0, 0.25), "at": Vector3(0, -1.15, 0.2), "tail": Vector3(-0.7, 0, 0)}],
		[2.55, {"body": Vector3(-0.6, 0, 0), "head": Vector3(0.3, 0.6, 0), "wr": Vector3(0.0, 0.4, 0.1), "wl": Vector3(0.0, 0.4, 0.1), "at": Vector3(0, -0.4, 0)}],
		[3.0, {}]]},
	"die": {"t": 2.6, "keys": [
		[0.0, {"body": Vector3(0.9, 0, 0.3), "head": Vector3(-1.1, 0, 0), "jaw": Vector3(-0.9, 0, 0), "wr": Vector3(0.6, 0.2, 1.1), "wl": Vector3(0.6, 0.2, 1.1), "ll": Vector3(0.6, 0, 0), "lr": Vector3(0.9, 0, 0)}],
		[0.7, {"body": Vector3(0.6, 0.5, -0.2), "head": Vector3(-1.0, 0.4, 0), "jaw": Vector3(-0.9, 0, 0), "wr": Vector3(0.4, 0.5, 0.2), "wl": Vector3(0.6, -0.3, 1.2)}],
		[1.3, {"body": Vector3(-0.3, -0.5, 0.3), "head": Vector3(-0.8, -0.5, 0), "jaw": Vector3(-0.9, 0, 0), "wr": Vector3(0.1, 0.3, -0.7), "wl": Vector3(0.4, 0.5, 0.6), "at": Vector3(0, -0.4, 0)}],
		[1.8, {"body": Vector3(-1.45, 0, 0.25), "head": Vector3(0.4, 0.5, 0.6), "jaw": Vector3(-0.3, 0, 0), "wr": Vector3(0, -0.2, -0.1), "wr2": Vector3(0, 0.1, 0), "wl": Vector3(0, 0.1, -0.05), "wl2": Vector3(0, 0.1, 0), "ll": Vector3(-1.4, 0, 0), "lr": Vector3(-1.4, 0, 0), "at": Vector3(0, -1.0, 0)}],
		[2.6, {"body": Vector3(-1.5, 0, 0.25), "head": Vector3(0.3, 0.5, 0.7), "jaw": Vector3(-0.2, 0, 0), "wr": Vector3(0, -0.2, -0.1), "wr2": Vector3(0, 0.1, 0), "wl": Vector3(0, 0.1, -0.05), "wl2": Vector3(0, 0.1, 0), "ll": Vector3(-1.4, 0, 0), "lr": Vector3(-1.4, 0, 0), "at": Vector3(0, -1.0, 0)}]]},
}

## The pose of a clip at a moment. `flap` runs forever; one turn is one wing beat.
static func sample(clip: String, t: float, flap: float) -> Dictionary:
	var c: Dictionary = CLIPS[clip]
	var base := STAND.duplicate()
	var fly: float = c.get("fly", 0.0)
	if fly > 0.0:
		var beat := sin(flap)
		var late := sin(flap - 0.9)     # the tips follow the shoulders
		base.wr = Vector3(cos(flap) * 0.22, 0.1 - beat * 0.12, 0.18 + beat * 0.72)
		base.wl = base.wr
		base.wr2 = Vector3(0, 0.12 + late * 0.1, late * 0.55)
		base.wl2 = base.wr2
		base.body = Vector3(-0.42 + late * 0.07, 0, 0)
		base.head = Vector3(0.38 - late * 0.07, 0, 0)
		base.tail = Vector3(-0.25 - late * 0.2, 0, 0)
		base.at = Vector3(0, -late * 0.22, 0)
		base.merge(TUCK, true)
	var keys: Array = c.keys
	var a: Array = keys[0]
	var b: Array = keys[-1]
	for i in keys.size() - 1:
		if t >= keys[i][0] and t < keys[i + 1][0]:
			a = keys[i]
			b = keys[i + 1]
			break
		if t >= keys[-1][0]:
			a = b
	var k := 0.0 if a == b else smoothstep(0.0, 1.0, (t - a[0]) / maxf(b[0] - a[0], 0.001))
	for j in base:
		var from: Vector3 = a[1].get(j, base[j])
		var to: Vector3 = b[1].get(j, base[j])
		base[j] = from.lerp(to, k)
	return base
