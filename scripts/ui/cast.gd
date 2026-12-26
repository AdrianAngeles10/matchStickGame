class_name Cast
## Everyone who can appear in dialogue. Add a character by adding an entry.
## `pose` turns joints of the Blender model (radians) for the portrait.
## `eye` is the height the portrait camera looks at, `back` how far away it is.

const WHO := {
	"matchstick": {
		"name": "Matchstick", "model": "res://models/matchstick.glb", "height": 2.0,
		"turn": 0.38, "eye": 1.62, "back": 4.7, "voice": 1.5,
		"pose": {
			"Torso": Vector3(-0.12, 0.15, 0.06), "Head": Vector3(-0.05, 0.2, -0.12),
			"ArmR": Vector3(0.25, 0, 0.55), "ForeR": Vector3(1.75, 0, 0), "Needle": Vector3(0.75, 0, 0),
			"ArmL": Vector3(0.2, 0, -0.9), "ForeL": Vector3(1.5, 0, 0.9),
		},
	},
	"wick": {
		"name": "Old Wick", "model": "res://models/wax_drip.glb", "height": 1.6,
		"turn": 0.45, "eye": 1.05, "back": 5.3, "voice": 0.7, "pose": {}, "candle": true,
	},
	"stub": {
		"name": "Stub", "model": "res://models/matchstick.glb", "height": 2.0,
		"turn": 0.38, "eye": 1.5, "back": 4.7, "voice": 0.85, "pose": {},
	},
	"sponge": {
		"name": "Sponge", "model": "res://models/sponge.glb", "height": 1.25,
		"turn": 0.4, "eye": 0.72, "back": 4.2, "voice": 0.9, "pose": {},
	},
	"moth": {
		"name": "Moth", "model": "res://models/moth.glb", "height": 1.6,
		"turn": 0.4, "eye": 0.3, "back": 3.8, "voice": 2.1, "pose": {},
	},
	"drip": {
		"name": "Wax Drip", "model": "res://models/wax_drip.glb", "height": 1.6,
		"turn": 0.45, "eye": 1.05, "back": 5.3, "voice": 0.62, "pose": {},
	},
	"candelabrute": {
		"name": "Wax Drip", "model": "res://models/wax_drip_evolved.glb", "height": 3.0,
		"turn": 0.4, "eye": 2.2, "back": 7.5, "voice": 0.45, "pose": {}, "evolved": true,
	},
	"lantern_moth": {
		"name": "Moth", "model": "res://models/moth_evolved.glb", "height": 2.0,
		"turn": 0.4, "eye": 0.4, "back": 6.5, "voice": 1.35, "pose": {}, "evolved": true,
	},
	"ironwool": {
		"name": "Sponge", "model": "res://models/sponge_evolved.glb", "height": 2.4,
		"turn": 0.4, "eye": 1.3, "back": 7.5, "voice": 0.5, "pose": {}, "evolved": true,
	},
}
const FACES := {"normal": 0, "blink": 1, "hurt": 2, "attack": 3}
