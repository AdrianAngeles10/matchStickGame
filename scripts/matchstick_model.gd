class_name MatchstickModel
extends Node3D
## Animates the Blender model by posing its joints. Every pose is a small table
## of angles (radians), so moves are easy to tweak without opening Blender.
## Limbs: x swings forward (+) / back (-), z swings out to the side.
## "aim" is where the needle points: 0 forward, + up, - down, PI behind.

## A foot just hit the ground. `power` is 0..1 from how fast he runs.
signal stepped(left: bool, power: float)

## How much his body bounces and twists at walking pace, and at full sprint.
## He steadies as he speeds up; only the legs and free arm keep pumping.
@export_range(0.0, 1.0) var sway_slow := 0.18
@export_range(0.0, 1.0) var sway_fast := 0.12

const JOINTS := ["Torso", "Head", "ArmL", "ArmR", "ForeL", "ForeR", "LegL", "LegR", "ShinL", "ShinR"]

## Seconds of standing still before he starts to fidget, and before he sits down.
@export var fidget_after := 3.5
@export var sit_after := 16.0

## Little scenes, as key poses: [time, {joints}]. Anything left out keeps the
## normal standing pose, and he glides from one key to the next.
const ACTS := {
	# Coils, drives off the back leg, then straightens into the run.
	"run_start": [
		[0.0, {"Torso": Vector3(-0.75, 0.35, 0), "Head": Vector3(0.55, -0.3, 0), "ArmL": Vector3(0.9, 0, -0.3), "ForeL": Vector3(1.4, 0, 0), "ArmR": Vector3(-0.7, 0, 0.5), "ForeR": Vector3(0.4, 0, 0), "LegL": Vector3(1.25, 0, -0.05), "ShinL": Vector3(-1.7, 0, 0), "LegR": Vector3(0.15, 0, 0.05), "ShinR": Vector3(-1.0, 0, 0), "aim": 3.6, "drop": 0.20}],
		[0.06, {"Torso": Vector3(-0.85, 0.35, 0), "Head": Vector3(0.65, -0.3, 0), "ArmL": Vector3(1.0, 0, -0.3), "ForeL": Vector3(1.4, 0, 0), "ArmR": Vector3(-0.8, 0, 0.5), "ForeR": Vector3(0.4, 0, 0), "LegL": Vector3(1.35, 0, -0.05), "ShinL": Vector3(-1.7, 0, 0), "LegR": Vector3(0.0, 0, 0.05), "ShinR": Vector3(-0.9, 0, 0), "aim": 3.6, "drop": 0.20}],
		[0.15, {"Torso": Vector3(-1.0, -0.35, 0), "Head": Vector3(0.80, 0.3, 0), "ArmL": Vector3(-1.4, 0, -0.35), "ForeL": Vector3(0.4, 0, 0), "ArmR": Vector3(-0.3, 0, 0.5), "ForeR": Vector3(0.3, 0, 0), "LegL": Vector3(1.55, 0, 0), "ShinL": Vector3(-1.35, 0, 0), "LegR": Vector3(-1.2, 0, 0.05), "ShinR": Vector3(0.0, 0, 0), "aim": 3.6, "drop": 0.13}],
		[0.22, {"Torso": Vector3(-1.0, -0.3, 0), "Head": Vector3(0.80, 0.25, 0), "ArmL": Vector3(-1.4, 0, -0.35), "ForeL": Vector3(0.4, 0, 0), "ArmR": Vector3(-0.3, 0, 0.5), "ForeR": Vector3(0.3, 0, 0), "LegL": Vector3(1.45, 0, 0), "ShinL": Vector3(-1.1, 0, 0), "LegR": Vector3(-1.25, 0, 0.05), "ShinR": Vector3(-0.1, 0, 0), "aim": 3.6, "drop": 0.12}],
		[0.36, {}],
	],
	# Heel out, leans back against it, rocks forward, stands up.
	"run_stop": [
		[0.0, {}],
		[0.07, {"Torso": Vector3(0.32, 0.45, 0), "Head": Vector3(-0.12, -0.35, 0), "ArmL": Vector3(0.7, 0, -1.2), "ForeL": Vector3(0.5, 0, 0), "ArmR": Vector3(-0.4, 0, 1.0), "ForeR": Vector3(0.3, 0, 0), "LegL": Vector3(1.05, 0, -0.1), "ShinL": Vector3(-0.15, 0, 0), "LegR": Vector3(0.15, 0, 0.15), "ShinR": Vector3(-1.15, 0, 0), "aim": 2.6, "drop": 0.15}],
		[0.17, {"Torso": Vector3(0.36, 0.45, 0), "Head": Vector3(-0.15, -0.35, 0), "ArmL": Vector3(0.8, 0, -1.3), "ForeL": Vector3(0.5, 0, 0), "ArmR": Vector3(-0.4, 0, 1.1), "ForeR": Vector3(0.3, 0, 0), "LegL": Vector3(1.05, 0, -0.1), "ShinL": Vector3(-0.15, 0, 0), "LegR": Vector3(0.15, 0, 0.15), "ShinR": Vector3(-1.2, 0, 0), "aim": 2.6, "drop": 0.17}],
		[0.30, {"Torso": Vector3(-0.38, 0.2, 0), "Head": Vector3(0.22, -0.15, 0), "ArmL": Vector3(-0.6, 0, -0.6), "ArmR": Vector3(0.6, 0, 0.5), "ForeR": Vector3(0.5, 0, 0), "LegL": Vector3(0.6, 0, -0.14), "ShinL": Vector3(-0.8, 0, 0), "aim": 0.2, "drop": 0.12}],
		[0.50, {}],
	],
	# From a sprint: sinks low and sideways, needle dragging, long slide.
	"sprint_stop": [
		[0.0, {}],
		[0.07, {"Torso": Vector3(0.45, 0.85, 0.05), "Head": Vector3(-0.2, -0.75, 0), "ArmL": Vector3(1.1, 0, -1.1), "ForeL": Vector3(0.3, 0, 0), "ArmR": Vector3(-0.9, 0, 0.6), "ForeR": Vector3(0.1, 0, 0), "LegL": Vector3(1.35, 0, -0.1), "ShinL": Vector3(-0.1, 0, 0), "LegR": Vector3(0.55, 0, 0.3), "ShinR": Vector3(-1.95, 0, 0), "aim": 3.5, "drop": 0.28}],
		[0.30, {"Torso": Vector3(0.52, 0.9, 0.05), "Head": Vector3(-0.25, -0.8, 0), "ArmL": Vector3(1.2, 0, -1.2), "ForeL": Vector3(0.3, 0, 0), "ArmR": Vector3(-0.9, 0, 0.6), "ForeR": Vector3(0.1, 0, 0), "LegL": Vector3(1.40, 0, -0.1), "ShinL": Vector3(-0.1, 0, 0), "LegR": Vector3(0.6, 0, 0.3), "ShinR": Vector3(-2.0, 0, 0), "aim": 3.5, "drop": 0.30}],
		[0.46, {"Torso": Vector3(-0.45, 0.3, 0), "Head": Vector3(0.28, -0.25, 0), "ArmL": Vector3(-0.8, 0, -0.7), "ArmR": Vector3(0.5, 0, 0.6), "ForeR": Vector3(0.5, 0, 0), "LegL": Vector3(0.75, 0, -0.14), "ShinL": Vector3(-0.95, 0, 0), "aim": 0.4, "drop": 0.15}],
		[0.70, {}],
	],
	# Out of breath: leans on the needle, other hand on his knee, heaving. Wipes
	# his forehead before he straightens up.
	"tired": [
		[0.0, {}],
		[0.16, {"Torso": Vector3(-1.02, 0.10, 0), "Head": Vector3(-0.10, 0, 0.05), "ArmL": Vector3(1.10, 0, 0.02), "ForeL": Vector3(0.35, 0, 0), "ArmR": Vector3(1.75, 0, 0.12), "ForeR": Vector3(0.25, 0, 0), "LegL": Vector3(0.62, 0, -0.20), "ShinL": Vector3(-0.95, 0, 0), "LegR": Vector3(0.30, 0, 0.26), "ShinR": Vector3(-0.72, 0, 0), "aim": -1.42, "drop": 0.12}],
		[0.40, {"Torso": Vector3(-0.80, 0.10, 0), "Head": Vector3(0.22, 0, 0.05), "ArmL": Vector3(0.92, 0, 0.02), "ForeL": Vector3(0.35, 0, 0), "ArmR": Vector3(1.55, 0, 0.12), "ForeR": Vector3(0.25, 0, 0), "LegL": Vector3(0.55, 0, -0.20), "ShinL": Vector3(-0.85, 0, 0), "LegR": Vector3(0.24, 0, 0.26), "ShinR": Vector3(-0.62, 0, 0), "aim": -1.42, "drop": 0.09}],
		[0.62, {"Torso": Vector3(-1.02, 0.10, 0), "Head": Vector3(-0.12, 0, -0.04), "ArmL": Vector3(1.10, 0, 0.02), "ForeL": Vector3(0.35, 0, 0), "ArmR": Vector3(1.75, 0, 0.12), "ForeR": Vector3(0.25, 0, 0), "LegL": Vector3(0.62, 0, -0.20), "ShinL": Vector3(-0.95, 0, 0), "LegR": Vector3(0.30, 0, 0.26), "ShinR": Vector3(-0.72, 0, 0), "aim": -1.42, "drop": 0.12}],
		[0.84, {"Torso": Vector3(-0.78, 0.10, 0), "Head": Vector3(0.25, 0, -0.04), "ArmL": Vector3(0.92, 0, 0.02), "ForeL": Vector3(0.35, 0, 0), "ArmR": Vector3(1.55, 0, 0.12), "ForeR": Vector3(0.25, 0, 0), "LegL": Vector3(0.55, 0, -0.20), "ShinL": Vector3(-0.85, 0, 0), "LegR": Vector3(0.24, 0, 0.26), "ShinR": Vector3(-0.62, 0, 0), "aim": -1.42, "drop": 0.09}],
		[1.02, {"Torso": Vector3(-0.92, 0.10, 0), "Head": Vector3(-0.05, 0, 0), "ArmL": Vector3(1.00, 0, 0.02), "ForeL": Vector3(0.35, 0, 0), "ArmR": Vector3(1.65, 0, 0.12), "ForeR": Vector3(0.25, 0, 0), "LegL": Vector3(0.58, 0, -0.20), "ShinL": Vector3(-0.90, 0, 0), "LegR": Vector3(0.27, 0, 0.26), "ShinR": Vector3(-0.67, 0, 0), "aim": -1.42, "drop": 0.10}],
		[1.20, {"Torso": Vector3(-0.30, 0.05, 0), "Head": Vector3(0.10, 0.10, 0), "ArmL": Vector3(1.95, 0, 0.28), "ForeL": Vector3(1.75, 0, 0), "ArmR": Vector3(1.05, 0, 0.20), "ForeR": Vector3(0.25, 0, 0), "aim": -1.42, "drop": 0.04}],
		[1.42, {"Torso": Vector3(-0.22, -0.15, 0), "Head": Vector3(0.15, -0.10, 0), "ArmL": Vector3(1.95, 0, -0.35), "ForeL": Vector3(1.55, 0, 0), "ArmR": Vector3(0.95, 0, 0.20), "ForeR": Vector3(0.25, 0, 0), "aim": -1.42, "drop": 0.04}],
		[1.70, {}],
	],
	# Reaches out and works something: a lever, a dial, a button.
	"use": [
		[0.0, {}],
		[0.07, {"Torso": Vector3(-0.32, -0.55, 0), "Head": Vector3(0.15, 0.45, 0), "ArmL": Vector3(1.75, 0, 0.12), "ForeL": Vector3(0.20, 0, 0), "ArmR": Vector3(-0.6, 0, 0.6), "LegL": Vector3(0.55, 0, -0.1), "ShinL": Vector3(-0.5, 0, 0), "drop": 0.09}],
		[0.17, {"Torso": Vector3(-0.45, -0.60, 0), "Head": Vector3(0.20, 0.50, 0), "ArmL": Vector3(1.10, 0, 0.12), "ForeL": Vector3(0.25, 0, 0), "ArmR": Vector3(-0.7, 0, 0.7), "LegL": Vector3(0.60, 0, -0.1), "ShinL": Vector3(-0.6, 0, 0), "drop": 0.13}],
		[0.36, {}],
	],
	# Drops out of a flip onto one hand, a knee and a long leg, needle up behind.
	"hero_land": [
		[0.0, {"Torso": Vector3(-0.95, 0.30, 0), "Head": Vector3(0.55, -0.20, 0), "ArmL": Vector3(1.05, 0, -0.10), "ForeL": Vector3(0.10, 0, 0), "ArmR": Vector3(-1.30, 0, 1.15), "ForeR": Vector3(0.10, 0, 0), "LegL": Vector3(1.75, 0, -0.55), "ShinL": Vector3(-2.35, 0, 0), "LegR": Vector3(0.30, 0, 1.15), "ShinR": Vector3(-0.15, 0, 0), "aim": 3.3, "drop": 0.50}],
		[0.10, {"Torso": Vector3(-1.18, 0.30, 0), "Head": Vector3(0.40, -0.20, 0), "ArmL": Vector3(1.20, 0, -0.10), "ForeL": Vector3(0.25, 0, 0), "ArmR": Vector3(-1.50, 0, 1.25), "ForeR": Vector3(0.10, 0, 0), "LegL": Vector3(1.90, 0, -0.55), "ShinL": Vector3(-2.45, 0, 0), "LegR": Vector3(0.30, 0, 1.22), "ShinR": Vector3(-0.10, 0, 0), "aim": 3.4, "drop": 0.56}],
		[0.42, {"Torso": Vector3(-1.02, 0.35, 0), "Head": Vector3(0.85, -0.25, 0), "ArmL": Vector3(1.05, 0, -0.10), "ForeL": Vector3(0.10, 0, 0), "ArmR": Vector3(-1.45, 0, 1.15), "ForeR": Vector3(0.10, 0, 0), "LegL": Vector3(1.75, 0, -0.55), "ShinL": Vector3(-2.35, 0, 0), "LegR": Vector3(0.30, 0, 1.18), "ShinR": Vector3(-0.10, 0, 0), "aim": 3.3, "drop": 0.52}],
		[1.75, {"Torso": Vector3(-1.00, 0.35, 0), "Head": Vector3(0.90, -0.30, 0), "ArmL": Vector3(1.03, 0, -0.10), "ForeL": Vector3(0.10, 0, 0), "ArmR": Vector3(-1.40, 0, 1.10), "ForeR": Vector3(0.10, 0, 0), "LegL": Vector3(1.72, 0, -0.55), "ShinL": Vector3(-2.33, 0, 0), "LegR": Vector3(0.30, 0, 1.18), "ShinR": Vector3(-0.10, 0, 0), "aim": 3.3, "drop": 0.52}],
		[2.15, {}],
	],
	# The finishing move, piece by piece (scripts/conductor_scene.gd). Low and
	# wound up, the needle on the floor behind him.
	"strike_ready": [
		[0.0, {"Torso": Vector3(-0.35, 0.45, 0), "Head": Vector3(0.30, -0.35, 0), "ArmL": Vector3(0.6, 0, -0.6), "ForeL": Vector3(0.8, 0, 0), "ArmR": Vector3(-0.4, 0, 0.6), "ForeR": Vector3(0.2, 0, 0), "LegL": Vector3(0.8, 0, -0.15), "ShinL": Vector3(-0.8, 0, 0), "LegR": Vector3(-0.4, 0, 0.2), "ShinR": Vector3(-0.4, 0, 0), "aim": 3.2, "drop": 0.12}],
		[0.24, {"Torso": Vector3(-0.92, 0.75, 0), "Head": Vector3(0.66, -0.62, 0), "ArmL": Vector3(1.30, 0, -0.45), "ForeL": Vector3(0.7, 0, 0), "ArmR": Vector3(-1.05, 0, 0.45), "ForeR": Vector3(0.05, 0, 0), "LegL": Vector3(1.60, 0, -0.2), "ShinL": Vector3(-1.65, 0, 0), "LegR": Vector3(-0.55, 0, 0.25), "ShinR": Vector3(-0.75, 0, 0), "aim": 3.72, "drop": 0.38}],
		[60.0, {"Torso": Vector3(-0.98, 0.78, 0), "Head": Vector3(0.70, -0.64, 0), "ArmL": Vector3(1.35, 0, -0.45), "ForeL": Vector3(0.7, 0, 0), "ArmR": Vector3(-1.08, 0, 0.45), "ForeR": Vector3(0.05, 0, 0), "LegL": Vector3(1.66, 0, -0.2), "ShinL": Vector3(-1.72, 0, 0), "LegR": Vector3(-0.55, 0, 0.25), "ShinR": Vector3(-0.78, 0, 0), "aim": 3.74, "drop": 0.40}],
	],
	# All needle, going through somebody.
	"strike_through": [
		[0.0, {"Torso": Vector3(-1.10, 0.30, 0), "Head": Vector3(0.92, -0.25, 0), "ArmL": Vector3(-1.1, 0, -0.5), "ForeL": Vector3(0.2, 0, 0), "ArmR": Vector3(2.60, 0, 0.05), "ForeR": Vector3(0.0, 0, 0), "LegL": Vector3(0.35, 0, -0.1), "ShinL": Vector3(-0.7, 0, 0), "LegR": Vector3(-1.25, 0, 0.1), "ShinR": Vector3(-0.1, 0, 0), "aim": 0.10, "drop": 0.10}],
		[60.0, {"Torso": Vector3(-1.10, 0.30, 0), "Head": Vector3(0.92, -0.25, 0), "ArmL": Vector3(-1.1, 0, -0.5), "ForeL": Vector3(0.2, 0, 0), "ArmR": Vector3(2.60, 0, 0.05), "ForeR": Vector3(0.0, 0, 0), "LegL": Vector3(0.35, 0, -0.1), "ShinL": Vector3(-0.7, 0, 0), "LegR": Vector3(-1.25, 0, 0.1), "ShinR": Vector3(-0.1, 0, 0), "aim": 0.10, "drop": 0.10}],
	],
	# Skids to a stop with his back to it, arm still out. Then the needle comes up.
	"strike_done": [
		[0.0, {"Torso": Vector3(-0.80, -0.75, 0), "Head": Vector3(0.45, 0.55, 0), "ArmL": Vector3(-0.6, 0, -0.9), "ForeL": Vector3(0.4, 0, 0), "ArmR": Vector3(0.95, 0, 1.15), "ForeR": Vector3(0.0, 0, 0), "LegL": Vector3(1.55, 0, -0.35), "ShinL": Vector3(-1.45, 0, 0), "LegR": Vector3(-0.75, 0, 0.35), "ShinR": Vector3(-0.35, 0, 0), "aim": -0.15, "drop": 0.36}],
		[0.30, {"Torso": Vector3(-0.66, -0.80, 0), "Head": Vector3(0.10, 0.50, 0), "ArmL": Vector3(-0.6, 0, -0.9), "ForeL": Vector3(0.4, 0, 0), "ArmR": Vector3(0.85, 0, 1.20), "ForeR": Vector3(0.0, 0, 0), "LegL": Vector3(1.45, 0, -0.35), "ShinL": Vector3(-1.40, 0, 0), "LegR": Vector3(-0.70, 0, 0.35), "ShinR": Vector3(-0.35, 0, 0), "aim": -0.10, "drop": 0.33}],
		[0.46, {"Torso": Vector3(-0.30, -0.35, 0), "Head": Vector3(-0.18, 0.25, 0), "ArmL": Vector3(0.2, 0, -0.5), "ForeL": Vector3(0.7, 0, 0), "ArmR": Vector3(1.05, 0, 0.15), "ForeR": Vector3(1.55, 0, 0), "LegL": Vector3(0.85, 0, -0.25), "ShinL": Vector3(-0.85, 0, 0), "LegR": Vector3(-0.35, 0, 0.25), "ShinR": Vector3(-0.35, 0, 0), "aim": 1.62, "drop": 0.15}],
		[60.0, {"Torso": Vector3(-0.28, -0.35, 0), "Head": Vector3(-0.20, 0.25, 0), "ArmL": Vector3(0.2, 0, -0.5), "ForeL": Vector3(0.7, 0, 0), "ArmR": Vector3(1.05, 0, 0.15), "ForeR": Vector3(1.55, 0, 0), "LegL": Vector3(0.80, 0, -0.25), "ShinL": Vector3(-0.80, 0, 0), "LegR": Vector3(-0.35, 0, 0.25), "ShinR": Vector3(-0.35, 0, 0), "aim": 1.62, "drop": 0.14}],
	],
	# Both feet first.
	"dropkick": [
		[0.0, {"Torso": Vector3(0.55, 0, 0), "Head": Vector3(-0.45, 0, 0), "ArmL": Vector3(-0.5, 0, -1.3), "ForeL": Vector3(0.6, 0, 0), "ArmR": Vector3(-0.5, 0, 1.3), "ForeR": Vector3(0.6, 0, 0), "LegL": Vector3(2.15, 0, -0.08), "ShinL": Vector3(-2.2, 0, 0), "LegR": Vector3(2.15, 0, 0.08), "ShinR": Vector3(-2.2, 0, 0), "aim": 2.4, "drop": 0.0}],
		[0.10, {"Torso": Vector3(0.75, 0, 0), "Head": Vector3(-0.65, 0, 0), "ArmL": Vector3(-0.6, 0, -1.5), "ForeL": Vector3(0.4, 0, 0), "ArmR": Vector3(-0.6, 0, 1.5), "ForeR": Vector3(0.4, 0, 0), "LegL": Vector3(2.05, 0, -0.08), "ShinL": Vector3(-2.0, 0, 0), "LegR": Vector3(2.05, 0, 0.08), "ShinR": Vector3(-2.0, 0, 0), "aim": 2.6, "drop": 0.0}],
		[0.17, {"Torso": Vector3(0.95, 0, 0), "Head": Vector3(-0.70, 0, 0), "ArmL": Vector3(-0.9, 0, -1.6), "ForeL": Vector3(0.1, 0, 0), "ArmR": Vector3(-0.9, 0, 1.6), "ForeR": Vector3(0.1, 0, 0), "LegL": Vector3(1.62, 0, -0.06), "ShinL": Vector3(-0.05, 0, 0), "LegR": Vector3(1.56, 0, 0.06), "ShinR": Vector3(-0.05, 0, 0), "aim": 2.8, "drop": 0.0}],
		[60.0, {"Torso": Vector3(0.95, 0, 0), "Head": Vector3(-0.70, 0, 0), "ArmL": Vector3(-0.9, 0, -1.6), "ForeL": Vector3(0.1, 0, 0), "ArmR": Vector3(-0.9, 0, 1.6), "ForeR": Vector3(0.1, 0, 0), "LegL": Vector3(1.62, 0, -0.06), "ShinL": Vector3(-0.05, 0, 0), "LegR": Vector3(1.56, 0, 0.06), "ShinR": Vector3(-0.05, 0, 0), "aim": 2.8, "drop": 0.0}],
	],
	# Squatting on an edge, elbow on his knee, looking down at somebody.
	"perch": [
		[0.0, {"Torso": Vector3(-0.72, 0, 0), "Head": Vector3(0.02, 0, 0.10), "ArmL": Vector3(1.00, 0, 0.05), "ForeL": Vector3(0.75, 0, 0), "ArmR": Vector3(0.60, 0, 0.55), "ForeR": Vector3(0.5, 0, 0), "LegL": Vector3(1.95, 0, -0.30), "ShinL": Vector3(-2.35, 0, 0), "LegR": Vector3(1.95, 0, 0.30), "ShinR": Vector3(-2.35, 0, 0), "aim": -0.45, "drop": 0.50}],
		[60.0, {"Torso": Vector3(-0.72, 0, 0), "Head": Vector3(0.02, 0, 0.10), "ArmL": Vector3(1.00, 0, 0.05), "ForeL": Vector3(0.75, 0, 0), "ArmR": Vector3(0.60, 0, 0.55), "ForeR": Vector3(0.5, 0, 0), "LegL": Vector3(1.95, 0, -0.30), "ShinL": Vector3(-2.35, 0, 0), "LegR": Vector3(1.95, 0, 0.30), "ShinR": Vector3(-2.35, 0, 0), "aim": -0.45, "drop": 0.50}],
	],
	# Same, and he flicks something off it with one finger. Lets go at 0.34.
	"perch_flick": [
		[0.0, {"Torso": Vector3(-0.72, 0, 0), "Head": Vector3(0.02, 0, 0.10), "ArmL": Vector3(1.00, 0, 0.05), "ForeL": Vector3(0.75, 0, 0), "ArmR": Vector3(0.60, 0, 0.55), "ForeR": Vector3(0.5, 0, 0), "LegL": Vector3(1.95, 0, -0.30), "ShinL": Vector3(-2.35, 0, 0), "LegR": Vector3(1.95, 0, 0.30), "ShinR": Vector3(-2.35, 0, 0), "aim": -0.45, "drop": 0.50}],
		[0.20, {"Torso": Vector3(-0.80, -0.25, 0), "Head": Vector3(0.05, 0.2, 0.10), "ArmL": Vector3(1.05, 0, 0.10), "ForeL": Vector3(1.75, 0, 0), "ArmR": Vector3(0.55, 0, 0.60), "ForeR": Vector3(0.5, 0, 0), "LegL": Vector3(1.95, 0, -0.30), "ShinL": Vector3(-2.35, 0, 0), "LegR": Vector3(1.95, 0, 0.30), "ShinR": Vector3(-2.35, 0, 0), "aim": -0.45, "drop": 0.50}],
		[0.30, {"Torso": Vector3(-0.80, -0.25, 0), "Head": Vector3(0.05, 0.2, 0.10), "ArmL": Vector3(1.05, 0, 0.10), "ForeL": Vector3(1.85, 0, 0), "ArmR": Vector3(0.55, 0, 0.60), "ForeR": Vector3(0.5, 0, 0), "LegL": Vector3(1.95, 0, -0.30), "ShinL": Vector3(-2.35, 0, 0), "LegR": Vector3(1.95, 0, 0.30), "ShinR": Vector3(-2.35, 0, 0), "aim": -0.45, "drop": 0.50}],
		[0.36, {"Torso": Vector3(-0.98, -0.40, 0), "Head": Vector3(0.15, 0.3, 0.10), "ArmL": Vector3(1.55, 0, 0.10), "ForeL": Vector3(0.0, 0, 0), "ArmR": Vector3(0.45, 0, 0.70), "ForeR": Vector3(0.5, 0, 0), "LegL": Vector3(1.95, 0, -0.30), "ShinL": Vector3(-2.35, 0, 0), "LegR": Vector3(1.95, 0, 0.30), "ShinR": Vector3(-2.35, 0, 0), "aim": -0.45, "drop": 0.50}],
		[0.70, {"Torso": Vector3(-0.92, -0.35, 0), "Head": Vector3(0.10, 0.3, 0.10), "ArmL": Vector3(1.45, 0, 0.10), "ForeL": Vector3(0.1, 0, 0), "ArmR": Vector3(0.45, 0, 0.70), "ForeR": Vector3(0.5, 0, 0), "LegL": Vector3(1.95, 0, -0.30), "ShinL": Vector3(-2.35, 0, 0), "LegR": Vector3(1.95, 0, 0.30), "ShinR": Vector3(-2.35, 0, 0), "aim": -0.45, "drop": 0.50}],
		[60.0, {"Torso": Vector3(-0.72, 0, 0), "Head": Vector3(0.02, 0, 0.10), "ArmL": Vector3(1.00, 0, 0.05), "ForeL": Vector3(0.75, 0, 0), "ArmR": Vector3(0.60, 0, 0.55), "ForeR": Vector3(0.5, 0, 0), "LegL": Vector3(1.95, 0, -0.30), "ShinL": Vector3(-2.35, 0, 0), "LegR": Vector3(1.95, 0, 0.30), "ShinR": Vector3(-2.35, 0, 0), "aim": -0.45, "drop": 0.50}],
	],
	# Knees give out, topples onto his face. Ends lying still.
	"die": [
		[0.0, {"Torso": Vector3(0.6, 0.2, 0.1), "Head": Vector3(-0.4, 0, 0.3), "ArmL": Vector3(1.2, 0, -1.2), "ArmR": Vector3(1.0, 0, 1.2), "aim": 1.4}],
		[0.35, {"Torso": Vector3(-0.15, 0.1, 0.05), "Head": Vector3(-0.5, 0.1, 0.1), "ArmL": Vector3(-0.1, 0, -0.25), "ForeL": Vector3(0.2, 0, 0), "ArmR": Vector3(0.1, 0, 0.3), "ForeR": Vector3(0.3, 0, 0), "LegL": Vector3(0.25, 0, -0.12), "ShinL": Vector3(-2.0, 0, 0), "LegR": Vector3(0.1, 0, 0.12), "ShinR": Vector3(-1.85, 0, 0), "aim": -0.9, "drop": 0.42}],
		[0.85, {"Torso": Vector3(-0.3, 0.05, 0.05), "Head": Vector3(-0.75, 0.0, 0.1), "ArmL": Vector3(0.0, 0, -0.2), "ForeL": Vector3(0.2, 0, 0), "ArmR": Vector3(0.2, 0, 0.3), "ForeR": Vector3(0.3, 0, 0), "LegL": Vector3(0.25, 0, -0.12), "ShinL": Vector3(-2.0, 0, 0), "LegR": Vector3(0.1, 0, 0.12), "ShinR": Vector3(-1.85, 0, 0), "aim": -0.9, "drop": 0.44}],
		[1.15, {"Torso": Vector3(-1.5, 0.1, 0.1), "Head": Vector3(0.1, 0.6, 0.1), "ArmL": Vector3(2.0, 0, -0.7), "ForeL": Vector3(0.3, 0, 0), "ArmR": Vector3(1.7, 0, 0.6), "ForeR": Vector3(0.2, 0, 0), "LegL": Vector3(-1.35, 0, -0.15), "ShinL": Vector3(-0.2, 0, 0), "LegR": Vector3(-1.45, 0, 0.15), "ShinR": Vector3(-0.1, 0, 0), "aim": 0.1, "drop": 0.62}],
		[60.0, {"Torso": Vector3(-1.5, 0.1, 0.1), "Head": Vector3(0.1, 0.6, 0.1), "ArmL": Vector3(2.0, 0, -0.7), "ForeL": Vector3(0.3, 0, 0), "ArmR": Vector3(1.7, 0, 0.6), "ForeR": Vector3(0.2, 0, 0), "LegL": Vector3(-1.35, 0, -0.15), "ShinL": Vector3(-0.2, 0, 0), "LegR": Vector3(-1.45, 0, 0.15), "ShinR": Vector3(-0.1, 0, 0), "aim": 0.1, "drop": 0.62}],
	],
	# Winds up and hurls a fireball with his free hand. Lets go at 0.6.
	"throw": [
		[0.0, {}],
		[0.36, {"Torso": Vector3(0.35, 0.75, 0.1), "Head": Vector3(-0.1, -0.6, 0), "ArmL": Vector3(-2.3, 0, -0.9), "ForeL": Vector3(1.3, 0, 0), "ArmR": Vector3(1.0, 0, 0.5), "ForeR": Vector3(0.4, 0, 0), "LegL": Vector3(-0.5, 0, -0.1), "LegR": Vector3(0.7, 0, 0.1), "ShinR": Vector3(-0.6, 0, 0), "drop": 0.08}],
		[0.52, {"Torso": Vector3(0.42, 0.85, 0.1), "Head": Vector3(-0.1, -0.7, 0), "ArmL": Vector3(-2.5, 0, -0.9), "ForeL": Vector3(1.5, 0, 0), "ArmR": Vector3(1.1, 0, 0.5), "ForeR": Vector3(0.4, 0, 0), "LegL": Vector3(-0.5, 0, -0.1), "LegR": Vector3(0.9, 0, 0.1), "ShinR": Vector3(-0.8, 0, 0), "drop": 0.08}],
		[0.66, {"Torso": Vector3(-0.55, -0.7, 0), "Head": Vector3(0.35, 0.5, 0), "ArmL": Vector3(1.7, 0, 0.1), "ForeL": Vector3(0.1, 0, 0), "ArmR": Vector3(-0.8, 0, 0.7), "ForeR": Vector3(0.3, 0, 0), "LegL": Vector3(0.9, 0, -0.1), "ShinL": Vector3(-0.5, 0, 0), "LegR": Vector3(-0.7, 0, 0.1), "drop": 0.16}],
		[1.1, {"Torso": Vector3(-0.6, -0.75, 0), "Head": Vector3(0.4, 0.55, 0), "ArmL": Vector3(1.4, 0, 0.2), "ForeL": Vector3(0.1, 0, 0), "ArmR": Vector3(-0.8, 0, 0.7), "ForeR": Vector3(0.3, 0, 0), "LegL": Vector3(0.9, 0, -0.1), "ShinL": Vector3(-0.5, 0, 0), "LegR": Vector3(-0.7, 0, 0.1), "drop": 0.16}],
		[1.6, {}],
	],
	# Looks up, reaches, and something heavy lands in his hand. Holds it up.
	"catch": [
		[0.0, {}],
		[0.22, {"Torso": Vector3(0.10, -0.15, 0), "Head": Vector3(0.55, 0.05, 0), "ArmL": Vector3(-0.5, 0, -1.0), "ForeL": Vector3(0.5, 0, 0), "ArmR": Vector3(0.6, 0, 0.6), "ForeR": Vector3(0.9, 0, 0), "drop": 0.10}],
		[0.62, {"Torso": Vector3(0.18, -0.35, 0), "Head": Vector3(0.60, 0.2, 0), "ArmL": Vector3(-0.6, 0, -1.1), "ForeL": Vector3(0.5, 0, 0), "ArmR": Vector3(2.75, 0, 0.35), "ForeR": Vector3(0.15, 0, 0), "LegL": Vector3(0.1, 0, -0.12), "ShinL": Vector3(-0.05, 0, 0), "drop": -0.02}],
		[0.76, {"Torso": Vector3(-0.35, -0.15, 0), "Head": Vector3(0.05, 0.1, 0), "ArmL": Vector3(-0.5, 0, -1.2), "ForeL": Vector3(0.4, 0, 0), "ArmR": Vector3(1.9, 0, 0.45), "ForeR": Vector3(0.75, 0, 0), "drop": 0.20}],
		[1.05, {"Torso": Vector3(0.12, -0.30, 0), "Head": Vector3(0.05, 0.30, 0.08), "ArmL": Vector3(-0.35, 0, -0.75), "ForeL": Vector3(1.6, 0, 0), "ArmR": Vector3(1.35, 0, 0.55), "ForeR": Vector3(1.05, 0, 0), "drop": 0.03}],
		[3.4, {"Torso": Vector3(0.12, -0.30, 0), "Head": Vector3(0.10, 0.45, 0.12), "ArmL": Vector3(-0.35, 0, -0.75), "ForeL": Vector3(1.6, 0, 0), "ArmR": Vector3(1.35, 0, 0.55), "ForeR": Vector3(1.05, 0, 0), "drop": 0.03}],
		[3.6, {}],
	],
	# Spins the needle twice and rests it on his shoulder.
	"twirl": [
		[0.0, {}],
		[0.30, {"Torso": Vector3(-0.05, -0.25, 0), "ArmR": Vector3(1.1, 0, 0.5), "ForeR": Vector3(0.7, 0, 0), "Head": Vector3(-0.1, 0.1, 0.1), "aim": 0.0}],
		[1.10, {"Torso": Vector3(0.0, -0.25, 0), "ArmR": Vector3(1.2, 0, 0.5), "ForeR": Vector3(0.7, 0, 0), "Head": Vector3(-0.1, 0.1, 0.1), "aim": 12.6}],
		[1.35, {"Torso": Vector3(0.12, 0.35, 0.05), "ArmR": Vector3(0.7, 0, 0.35), "ForeR": Vector3(1.9, 0, 0), "Head": Vector3(0.15, -0.5, 0.15), "ArmL": Vector3(-0.1, 0, -0.9), "ForeL": Vector3(1.5, 0, 0), "aim": 14.9}],
		[2.70, {"Torso": Vector3(0.12, 0.35, 0.05), "ArmR": Vector3(0.7, 0, 0.35), "ForeR": Vector3(1.9, 0, 0), "Head": Vector3(0.15, -0.2, 0.15), "ArmL": Vector3(-0.1, 0, -0.9), "ForeL": Vector3(1.5, 0, 0), "aim": 14.9}],
		[3.05, {"aim": 12.22}],
	],
	# Hand to the brow, scans one side, then the other.
	"look": [
		[0.0, {}],
		[0.35, {"Torso": Vector3(-0.30, 0.6, 0), "Head": Vector3(0.20, 0.5, 0), "ArmL": Vector3(1.9, 0, 0.15), "ForeL": Vector3(1.6, 0, 0), "LegL": Vector3(0.55, 0, -0.1), "ShinL": Vector3(-0.6, 0, 0)}],
		[1.15, {"Torso": Vector3(-0.30, 0.6, 0), "Head": Vector3(0.20, 0.5, 0), "ArmL": Vector3(1.9, 0, 0.15), "ForeL": Vector3(1.6, 0, 0), "LegL": Vector3(0.55, 0, -0.1), "ShinL": Vector3(-0.6, 0, 0)}],
		[1.45, {"Torso": Vector3(-0.30, -0.6, 0), "Head": Vector3(0.20, -0.6, 0), "ArmL": Vector3(1.9, 0, 0.15), "ForeL": Vector3(1.6, 0, 0), "LegL": Vector3(0.55, 0, -0.1), "ShinL": Vector3(-0.6, 0, 0)}],
		[2.25, {"Torso": Vector3(-0.30, -0.6, 0), "Head": Vector3(0.20, -0.6, 0), "ArmL": Vector3(1.9, 0, 0.15), "ForeL": Vector3(1.6, 0, 0), "LegL": Vector3(0.55, 0, -0.1), "ShinL": Vector3(-0.6, 0, 0)}],
		[2.65, {}],
	],
	# Big stretch, up on his toes, then shakes it out.
	"stretch": [
		[0.0, {}],
		[0.35, {"Torso": Vector3(-0.35, 0, 0), "Head": Vector3(-0.2, 0, 0), "ArmL": Vector3(0.6, 0, -0.2), "ArmR": Vector3(0.6, 0, 0.2), "drop": 0.12, "LegL": Vector3(0.8, 0, -0.1), "ShinL": Vector3(-1.0, 0, 0), "LegR": Vector3(0.4, 0, 0.1), "ShinR": Vector3(-0.9, 0, 0)}],
		[0.85, {"Torso": Vector3(0.35, 0, 0), "Head": Vector3(0.45, 0, 0), "ArmL": Vector3(2.9, 0, -0.35), "ForeL": Vector3(0.1, 0, 0), "ArmR": Vector3(2.9, 0, 0.35), "ForeR": Vector3(0.1, 0, 0), "aim": 1.5, "drop": -0.05, "LegL": Vector3(0.05, 0, -0.1), "ShinL": Vector3(-0.05, 0, 0), "LegR": Vector3(0.05, 0, 0.1), "ShinR": Vector3(-0.05, 0, 0)}],
		[1.65, {"Torso": Vector3(0.38, 0, 0.1), "Head": Vector3(0.45, 0, 0), "ArmL": Vector3(2.95, 0, -0.3), "ForeL": Vector3(0.1, 0, 0), "ArmR": Vector3(2.95, 0, 0.3), "ForeR": Vector3(0.1, 0, 0), "aim": 1.5, "drop": -0.05, "LegL": Vector3(0.05, 0, -0.1), "ShinL": Vector3(-0.05, 0, 0), "LegR": Vector3(0.05, 0, 0.1), "ShinR": Vector3(-0.05, 0, 0)}],
		[1.95, {"Torso": Vector3(-0.3, 0.5, 0), "Head": Vector3(0.1, 0.5, 0.2), "drop": 0.08}],
		[2.10, {"Torso": Vector3(-0.2, -0.5, 0), "Head": Vector3(0.1, -0.5, -0.2), "drop": 0.05}],
		[2.25, {"Torso": Vector3(-0.2, 0.4, 0), "Head": Vector3(0.1, 0.4, 0.1)}],
		[2.55, {}],
	],
}
const FIDGETS := ["twirl", "look", "stretch"]
## These run until the scene says otherwise, on the floor or off it.
const STAGED := ["strike_ready", "strike_through", "strike_done", "dropkick", "perch", "perch_flick"]

## Runs with the needle scraping along the floor behind him.
var dragging := false
var act := ""
var act_t := 0.0
var _still := 0.0
var _next_fidget := 0

var look: ToonLook
var _joint := {}
var _angle := {}
var _aim := 0.5
var _drop := 0.0
var _needle: Node3D
var _flame: Node3D
var _time := 0.0
var _run_phase := 0.0
var _hurt := 0.0
var _flip := 0.0
var _flip_time := 0.46
## Full turns in the somersault. Below zero he goes over backward.
var _flip_turns := 1.0
var _planted := 0.0
## 1 right after touching down, fading: knees soak up the landing.
var _landing := 0.0
var _burst := 0.0
var _tilt := Vector2.ZERO
var _tilt_v := Vector2.ZERO
var _last_velocity := Vector3.ZERO
var _last_step := 0
var _whirl := 0.0
var _pole := 0.0
var _tips := {}
## How far the model is moved so he stands on the floor, not in it.
var _fit := 0.0
var _crawl := 0.0
## 0 holding still down there, 1 on the move.
var _crawling := 0.0
var _low_t := 9.0
var _was_low := false
var _rise := 0.0
## The grappling gun, if he has one. Whichever weapon he isn't using rides on his back
## or his hip.
var gun: Grapple
var _needle_home := Vector3.ZERO
var _drawn := 0.0
## The zip line he's hanging on, how well he's got hold of it, and how much he's
## only hanging on by one hand.
var line: ZipLine
var _grip := 0.0
var _one := 0.0
## Swings with the other hand every time, like you'd expect.
var _in_left := false
var _left := 0.0
## What he does in the air after letting go: "" is an ordinary somersault.
var _trick := ""
var _tricks := 0
## Feet swung out ahead (+) or behind (-) of the rope, and belly down in a dive.
var _hip := 0.0
var _dive := 0.0
## Turns round his own axis on a long haul.
var _screw := 0.0
var _gun_way := Quaternion.IDENTITY
var _whirl_time := 1.0
var _stretch := 0.0
var _stretch_v := 0.0
var _wind := Vector3.ZERO
var flame_scale := 1.0
var _flame_tween: Tween

func _ready() -> void:
	look = ToonLook.new($Model, 2.0)
	for j in JOINTS:
		_joint[j] = $Model.find_child(j)
		_angle[j] = Vector3.ZERO
	_needle = $Model.find_child("Needle")
	_flame = $Model.find_child("Flame")
	_needle_home = _needle.position
	_find_tips()

func head_node() -> Node3D:
	return $Model.find_child("Head")

func flame_node() -> Node3D:
	return $Model.find_child("Flame")

func set_heat(size: int) -> void:
	look.flame.set_shader_parameter("heat", [0.0, 0.5, 1.0][size])
	kill_flame_tween()
	_flame_tween = create_tween()
	_flame_tween.tween_property(self, "flame_scale", [0.36, 0.85, 1.4][size], 0.22) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func kill_flame_tween() -> void:
	if _flame_tween:
		_flame_tween.kill()

func hurt() -> void:
	_hurt = 0.45
	look.flash()

func flip(seconds := 0.46, turns := 1.0, trick := "") -> void:
	_flip = 1.0
	_flip_time = seconds
	_flip_turns = turns
	_trick = trick

## Off the rope at speed. Never the same one twice in a row.
func let_go_trick(ahead: bool, up: float) -> void:
	if not ahead or up < 2.0:
		flip(0.60, -1.0 if ahead else 1.0, "" if ahead else "layout")
	else:
		match _tricks % 4:
			0: flip(0.62, 1.0)
			1: flip(0.66, 1.0, "twist")
			2: flip(0.70, -1.0, "layout")
			3: flip(0.72, 2.0)
		_tricks += 1
	# The next one's for the other hand.
	_in_left = not _in_left

## Turning round on the rope to swing back the way he came.
func turn_round() -> void:
	kick_stretch(1.5)

func zip_off(far: float) -> void:
	_screw = 1.0 if far > 20.0 else 0.0
	_flip = 0.0
	kick_stretch(3.5)

func grab_line(z: ZipLine) -> void:
	line = z
	stop_act()
	_flip = 0.0
	_burst = 0.0
	_one = 0.0

func drop_line(early: bool) -> void:
	flip(0.70 if early else 0.52, -1.0 if early else 1.0, "layout" if early else "")
	kick_stretch(3.0)

## Hold the landing of a slam: crouched, needle stuck in the floor.
func plant() -> void:
	_flip = 0.0
	_planted = 0.24

## Knees bend on touchdown. power 0..1
func land(power: float) -> void:
	_landing = maxf(_landing, power)

## Flame gone for good.
func put_out() -> void:
	kill_flame_tween()
	flame_scale = 0.0

## Two full spins over `seconds`.
func whirl(seconds: float) -> void:
	_whirl = seconds
	_whirl_time = seconds

## + stretches tall, - flattens.
func kick_stretch(v: float) -> void:
	_stretch_v += v

func play(what: String) -> void:
	act = what
	act_t = 0.0
	if what == "run_start":
		# First stride of the run picks up from the leg he pushed off with.
		_run_phase = 0.3
		_last_step = floori((_run_phase - PI * 0.5) / PI)

func stop_act() -> void:
	act = ""
	# Unwind full spins, so he doesn't spin back out of a twirl.
	while _aim > 4.7:
		_aim -= TAU

func act_length(what: String) -> float:
	return ACTS[what][-1][0]

## The pose of an act at a moment, blended between its two nearest keys.
func _act_pose(base: Dictionary) -> Dictionary:
	var keys: Array = ACTS[act]
	var i := 0
	while i < keys.size() - 2 and act_t > keys[i + 1][0]:
		i += 1
	var k := smoothstep(keys[i][0], keys[i + 1][0], act_t)
	for j in base:
		base[j] = lerp(keys[i][1].get(j, base[j]), keys[i + 1][1].get(j, base[j]), k)
	return base

## Standing around. How he does it depends on how much flame he has.
func _idle(p: Player, pose: Dictionary) -> Dictionary:
	if _still > sit_after:
		# Sits down, legs out, needle across his lap, swinging a foot.
		var kick := sin(_time * 3.2) * 0.14
		var nod := sin(_time * 1.3)
		pose.Torso = Vector3(0.22 + nod * 0.03, 0, 0); pose.Head = Vector3(-0.15 + nod * 0.06, 0.15 * sin(_time * 0.5), 0.05)
		pose.LegL = Vector3(1.50, 0, -0.28); pose.ShinL = Vector3(-0.12 + kick, 0, 0)
		pose.LegR = Vector3(2.05, 0, 0.22); pose.ShinR = Vector3(-1.75, 0, 0)
		pose.ArmL = Vector3(-0.75, 0, -0.35); pose.ForeL = Vector3(0.1, 0, 0)
		pose.ArmR = Vector3(0.75, 0, 0.1); pose.ForeR = Vector3(0.9, 0, 0)
		pose.aim = 0.15; pose.drop = 0.47
		return pose
	match p.flame:
		Player.Flame.EMBER:
			# Cold: curled up, arms wrapped round himself, shivering.
			var shiver := sin(_time * 38.0) * 0.035
			pose.Torso = Vector3(-0.42, shiver, shiver); pose.Head = Vector3(-0.15, -shiver * 2.0, 0)
			pose.ArmL = Vector3(0.75, 0, 0.35 + shiver); pose.ForeL = Vector3(1.75, 0, 0)
			pose.ArmR = Vector3(0.6, 0, -0.25 + shiver); pose.ForeR = Vector3(1.3, 0, 0)
			pose.LegL = Vector3(0.45, 0, 0.02); pose.ShinL = Vector3(-0.75, 0, 0); pose.LegR = Vector3(0.35, 0, -0.02); pose.ShinR = Vector3(-0.75, 0, 0)
			pose.aim = -0.9; pose.drop = 0.07
		Player.Flame.BLAZE:
			# Too much energy: bouncing on his toes, needle up, itching to go.
			var hop := absf(sin(_time * 7.0))
			pose.Torso = Vector3(-0.28 - hop * 0.05, 0.35, 0); pose.Head = Vector3(0.22, -0.3, 0)
			pose.ArmL = Vector3(0.35 + hop * 0.15, 0, -0.75); pose.ForeL = Vector3(1.6, 0, 0)
			pose.ArmR = Vector3(0.75 + hop * 0.12, 0, 0.35); pose.ForeR = Vector3(1.05, 0, 0)
			pose.LegL = Vector3(0.75 - hop * 0.25, 0, -0.2); pose.ShinL = Vector3(-0.95 + hop * 0.45, 0, 0)
			pose.LegR = Vector3(-0.1 - hop * 0.1, 0, 0.25); pose.ShinR = Vector3(-0.75 + hop * 0.4, 0, 0)
			pose.aim = 0.45; pose.drop = 0.13 - hop * 0.12
		_:
			# Relaxed: slow breaths, weight rolling from one hip to the other.
			var breath := sin(_time * 2.4)
			var hip := sin(_time * 0.8)
			pose.Torso = Vector3(-0.08 + breath * 0.045, 0.25 + hip * 0.08, 0.05 * hip); pose.Head = Vector3(0.08 - breath * 0.05, -0.22 + hip * 0.12, -0.06 * hip)
			pose.ArmL = Vector3(-0.25 + breath * 0.05, 0, -0.45 - breath * 0.06); pose.ArmR = Vector3(0.25 - breath * 0.04, 0, 0.45 + breath * 0.05)
			pose.LegL = Vector3(0.30, 0, -0.14 + hip * 0.03); pose.LegR = Vector3(-0.18, 0, 0.16 + hip * 0.03)
			pose.aim = -0.35 + breath * 0.06; pose.drop = 0.05 - breath * 0.012
	return pose

## Keeps track of standing still and picks the next fidget.
func _update_idle(p: Player, speed: float, delta: float) -> void:
	var busy := p.attack != "" or not p.is_on_floor() or p.is_dashing() or p.surfing or p.skid > 0.0 or _hurt > 0.0 or _planted > 0.0
	if act == "die" or act == "hero_land" or act in STAGED or (act == "tired" and p.tired > 0.0) or (act == "use" and p.attack == ""):
		_still = 0.0
		return
	if act == "run_start" or act == "run_stop" or act == "sprint_stop":
		# Moving again cancels a stop, letting go cancels a start.
		if busy or (p.wish_dir().length() > 0.1) != (act == "run_start"):
			stop_act()
		_still = 0.0
		return
	if busy or speed > 0.8:
		_still = 0.0
		if act != "":
			stop_act()
		return
	var before := _still
	_still += delta
	if before == 0.0:
		_next_fidget = 0
	if act == "" and p.flame == Player.Flame.FLAME and _still > fidget_after and _still < sit_after - 3.5 and fmod(_still - fidget_after, 4.2) < delta * 1.5 and not p.enemy_near(12.0):
		play(FIDGETS[_next_fidget % FIDGETS.size()])
		_next_fidget += 1
	if p.enemy_near(12.0):
		_still = minf(_still, fidget_after)

func _pose(p: Player, speed: float) -> Dictionary:
	var pose := _base_pose(p, speed)
	return _act_pose(pose) if act != "" else pose

func _base_pose(p: Player, speed: float) -> Dictionary:
	var breathe := sin(_time * 2.6)
	var pose := {
		"Torso": Vector3(-0.10 + breathe * 0.02, 0.25, 0.04), "Head": Vector3(0.08, -0.22, breathe * 0.05),
		"ArmL": Vector3(-0.25, 0, -0.45), "ForeL": Vector3(0.7, 0, 0),
		"ArmR": Vector3(0.25, 0, 0.45), "ForeR": Vector3(0.75 + breathe * 0.05, 0, 0),
		"LegL": Vector3(0.30, 0, -0.14), "ShinL": Vector3(-0.35, 0, 0),
		"LegR": Vector3(-0.18, 0, 0.16), "ShinR": Vector3(-0.22, 0, 0),
		"aim": -0.35, "drop": 0.05,
	}
	if p.attack != "":
		var k := clampf(p.attack_t / (Player.ATTACKS[p.attack].t * 0.5), 0.0, 1.0)
		k = 1.0 - pow(1.0 - k, 3.0)
		pose.LegL = Vector3(0.9, 0, -0.1); pose.ShinL = Vector3(-0.8, 0, 0)
		pose.LegR = Vector3(-0.8, 0, 0.1); pose.ShinR = Vector3(-0.2, 0, 0)
		pose.ArmL = Vector3(-1.1, 0, -0.7); pose.ForeL = Vector3(0.5, 0, 0)
		pose.drop = 0.16
		match p.attack:
			"jab":
				pose.Torso = Vector3(-0.25, lerpf(-0.7, 0.7, k), 0)
				pose.ArmR = Vector3(lerpf(0.5, 1.5, k), 0, 0); pose.ForeR = Vector3(lerpf(1.9, 0.05, k), 0, 0)
				pose.aim = 0.0
			"slash", "air_slash":
				pose.Torso = Vector3(-0.3, lerpf(-2.0, 2.0, k), 0.15)
				pose.Head = Vector3(0.2, lerpf(1.2, -1.2, k), 0)
				pose.ArmR = Vector3(1.45, 0, 0.25); pose.ForeR = Vector3(0.05, 0, 0)
				pose.aim = 0.0
			"flurry":
				# Arm hammers back and forth while the rest of him holds still.
				var beat := absf(sin(p.attack_t / 0.07 * PI))
				pose.Torso = Vector3(-0.35, 0.35 + beat * 0.25, 0); pose.Head = Vector3(0.25, -0.35, 0)
				pose.ArmR = Vector3(lerpf(0.7, 1.55, beat), 0, 0.1); pose.ForeR = Vector3(lerpf(1.7, 0.0, beat), 0, 0)
				pose.aim = 0.0
			"lunge", "pierce", "backstitch", "thread", "loop":
				pose.Torso = Vector3(-0.85, 0.5, 0); pose.Head = Vector3(0.7, -0.4, 0)
				pose.ArmR = Vector3(2.35, 0, 0); pose.ForeR = Vector3(0.0, 0, 0)
				pose.LegR = Vector3(-1.35, 0, 0.05); pose.LegL = Vector3(1.25, 0, -0.05); pose.ShinL = Vector3(-1.1, 0, 0)
				pose.aim = 0.85; pose.drop = 0.30
			"whirl", "bobbin":
				pose.Torso = Vector3(-0.35, 0, 0.1); pose.Head = Vector3(0.25, 0, 0)
				pose.ArmR = Vector3(1.0, 0, 1.1); pose.ForeR = Vector3(0.05, 0, 0); pose.ArmL = Vector3(0.3, 0, -1.5)
				pose.LegL = Vector3(0.7, 0, -0.4); pose.ShinL = Vector3(-0.9, 0, 0); pose.LegR = Vector3(-0.4, 0, 0.5)
				pose.aim = 0.1; pose.drop = 0.22
			"down_strike", "plunge", "meteor":
				if p.attack_t < Player.ATTACKS[p.attack].windup:
					# Needle high overhead, legs tucked.
					pose.Torso = Vector3(0.4, 0, 0); pose.ArmR = Vector3(2.9, 0, 0); pose.ForeR = Vector3(0.4, 0, 0)
					pose.ArmL = Vector3(2.7, 0, 0.3); pose.aim = 2.2
					pose.LegL = Vector3(1.3, 0, 0); pose.ShinL = Vector3(-1.9, 0, 0); pose.LegR = Vector3(0.9, 0, 0); pose.ShinR = Vector3(-1.9, 0, 0)
				else:
					# Both hands driving it straight down.
					pose.Torso = Vector3(-0.45, 0, 0); pose.Head = Vector3(-0.2, 0, 0)
					pose.ArmR = Vector3(1.35, 0, -0.2); pose.ForeR = Vector3(0.3, 0, 0); pose.ArmL = Vector3(1.35, 0, 0.2); pose.ForeL = Vector3(0.3, 0, 0)
					pose.aim = -1.57; pose.drop = 0.0
					pose.LegL = Vector3(-0.5, 0, -0.1); pose.ShinL = Vector3(-1.5, 0, 0); pose.LegR = Vector3(-0.9, 0, 0.1); pose.ShinR = Vector3(-1.2, 0, 0)
			"uppercut", "launcher":
				pose.Torso = Vector3(lerpf(-0.6, 0.35, k), lerpf(-0.8, 0.4, k), 0); pose.Head = Vector3(lerpf(0.1, 0.5, k), 0, 0)
				pose.ArmR = Vector3(lerpf(-0.6, 2.9, k), 0, 0.1); pose.ForeR = Vector3(0.1, 0, 0)
				pose.LegL = Vector3(lerpf(1.2, 0.1, k), 0, 0); pose.ShinL = Vector3(lerpf(-1.4, -0.2, k), 0, 0)
				pose.LegR = Vector3(-0.3, 0, 0); pose.aim = lerpf(-1.4, 1.75, k); pose.drop = -0.05
	elif (p.walk and not p.held) or p.balance.falling:
		_balance_pose(p, pose, speed)
	elif _planted > 0.0 and p.is_on_floor() and speed < 6.0:
		pose.Torso = Vector3(-0.75, 0, 0); pose.Head = Vector3(0.45, 0, 0)
		pose.ArmR = Vector3(1.5, 0, -0.15); pose.ForeR = Vector3(0.35, 0, 0)
		pose.ArmL = Vector3(1.5, 0, 0.15); pose.ForeL = Vector3(0.35, 0, 0)
		pose.LegL = Vector3(1.35, 0, -0.25); pose.ShinL = Vector3(-1.5, 0, 0)
		pose.LegR = Vector3(-0.15, 0, 0.3); pose.ShinR = Vector3(-1.35, 0, 0)
		pose.aim = -1.45; pose.drop = 0.25
	elif _flip > 0.24 and _trick == "layout":
		# Head back, chest out, arms wide: a big slow backflip.
		var open := smoothstep(1.0, 0.75, _flip)
		pose.Torso = Vector3(lerpf(-0.2, 0.42, open), 0, 0); pose.Head = Vector3(0.45, 0, 0)
		pose.LegL = Vector3(lerpf(1.2, -0.30, open), 0, -0.06); pose.ShinL = Vector3(lerpf(-1.4, -0.55, open), 0, 0); pose.LegR = Vector3(lerpf(0.9, -0.45, open), 0, 0.06); pose.ShinR = Vector3(lerpf(-1.4, -0.35, open), 0, 0)
		pose.ArmL = Vector3(0.1, 0, -1.75); pose.ForeL = Vector3(0.15, 0, 0); pose.ArmR = Vector3(0.1, 0, 1.75); pose.ForeR = Vector3(0.15, 0, 0)
		pose.aim = 1.6
	elif _flip > 0.24 and _trick == "twist":
		# Straight as a stick, arms tucked in, spinning.
		pose.Torso = Vector3(0.06, 0, 0); pose.Head = Vector3(0.20, 0, 0)
		pose.LegL = Vector3(0.05, 0, 0.02); pose.ShinL = Vector3(-0.20, 0, 0); pose.LegR = Vector3(-0.15, 0, -0.02); pose.ShinR = Vector3(-0.35, 0, 0)
		pose.ArmL = Vector3(0.75, 0, 0.45); pose.ForeL = Vector3(1.6, 0, 0); pose.ArmR = Vector3(0.75, 0, -0.45); pose.ForeR = Vector3(1.6, 0, 0)
		pose.aim = 1.2
	elif _flip > 0.24:
		# Tight ball, knees to the chest...
		pose.Torso = Vector3(-0.95, 0, 0); pose.Head = Vector3(-0.55, 0, 0)
		pose.LegL = Vector3(2.0, 0, -0.1); pose.ShinL = Vector3(-2.3, 0, 0); pose.LegR = Vector3(1.8, 0, 0.1); pose.ShinR = Vector3(-2.3, 0, 0)
		pose.ArmL = Vector3(1.3, 0, 0.25); pose.ForeL = Vector3(1.0, 0, 0); pose.ArmR = Vector3(0.9, 0, 0.35); pose.ForeR = Vector3(0.9, 0, 0)
		pose.aim = 1.2
	elif _burst > 0.0 and not p.is_on_floor():
		# ...then snaps open.
		pose.Torso = Vector3(0.30, 0, 0); pose.Head = Vector3(0.25, 0, 0)
		pose.LegL = Vector3(0.55, 0, -0.45); pose.ShinL = Vector3(-0.35, 0, 0); pose.LegR = Vector3(-0.75, 0, 0.45); pose.ShinR = Vector3(-0.5, 0, 0)
		pose.ArmL = Vector3(0.1, 0, -2.0); pose.ForeL = Vector3(0.1, 0, 0); pose.ArmR = Vector3(-0.3, 0, 1.9); pose.ForeR = Vector3(0.1, 0, 0)
		pose.aim = 2.9
	elif p.skid > 0.0:
		# Digging in: weight thrown back, front leg braced, looking where he's going next.
		pose.Torso = Vector3(0.62, 0.5, -0.12); pose.Head = Vector3(-0.35, -0.7, 0)
		pose.LegL = Vector3(1.25, 0, -0.15); pose.ShinL = Vector3(-0.05, 0, 0); pose.LegR = Vector3(0.35, 0, 0.25); pose.ShinR = Vector3(-1.5, 0, 0)
		pose.ArmL = Vector3(0.9, 0, -1.3); pose.ForeL = Vector3(0.3, 0, 0); pose.ArmR = Vector3(-1.0, 0, 0.9); pose.ForeR = Vector3(0.2, 0, 0)
		pose.aim = 3.6; pose.drop = 0.30
	elif _hurt > 0.0:
		pose.Torso = Vector3(0.7, 0.3, 0.1); pose.Head = Vector3(-0.5, 0, 0.3)
		pose.ArmL = Vector3(1.5, 0, -1.2); pose.ArmR = Vector3(1.3, 0, 1.3)
		pose.LegL = Vector3(1.1, 0, -0.3); pose.LegR = Vector3(0.7, 0, 0.3); pose.aim = 1.4
	elif p.is_dashing():
		pose.Torso = Vector3(-1.15, 0, 0); pose.Head = Vector3(0.95, 0, 0)
		pose.ArmL = Vector3(-1.0, 0, -0.35); pose.ForeL = Vector3(0.1, 0, 0)
		pose.ArmR = Vector3(-1.0, 0, 0.35); pose.ForeR = Vector3(0.1, 0, 0)
		pose.LegL = Vector3(0.7, 0, 0); pose.ShinL = Vector3(-1.7, 0, 0); pose.LegR = Vector3(-1.3, 0, 0); pose.ShinR = Vector3(-0.1, 0, 0)
		pose.aim = 3.9; pose.drop = 0.22
	elif p.surfing:
		# Side-on, low, one hand trailing on the ramp.
		var w := sin(_time * 7.0) * 0.07
		pose.Torso = Vector3(-0.45 + w, -1.0, 0.1); pose.Head = Vector3(0.2, 0.95, -0.1)
		pose.ArmL = Vector3(0.7, 0, -1.4 + w); pose.ForeL = Vector3(0.3, 0, 0)
		pose.ArmR = Vector3(-0.5, 0, 1.5 - w); pose.ForeR = Vector3(0.2, 0, 0)
		pose.LegL = Vector3(1.15, 0, -0.35); pose.ShinL = Vector3(-1.3, 0, 0)
		pose.LegR = Vector3(-0.35, 0, 0.5); pose.ShinR = Vector3(-1.0, 0, 0)
		pose.aim = 2.8; pose.drop = 0.22
	elif p.is_wall_sliding():
		pose.Torso = Vector3(0.25, 0.4, 0); pose.Head = Vector3(-0.1, 0.9, 0)
		pose.ArmL = Vector3(2.5, 0, -0.3); pose.ForeL = Vector3(0.3, 0, 0)
		pose.ArmR = Vector3(-0.6, 0, 0.7); pose.LegL = Vector3(1.5, 0, -0.2); pose.ShinL = Vector3(-1.7, 0, 0)
		pose.LegR = Vector3(0.5, 0, 0.2); pose.ShinR = Vector3(-0.8, 0, 0); pose.aim = -1.2
	elif not p.is_on_floor():
		_air_pose(pose, p.velocity.y)
	elif speed > 0.8:
		# One full stride per TAU. A foot lands each time sin() peaks.
		var r := clampf(speed / p.run_speed, 0.25, 1.25)
		var s := sin(_run_phase)
		var c := cos(_run_phase)
		var sway := lerpf(sway_slow, sway_fast, clampf((speed - 4.0) / 8.0, 0.0, 1.0))
		var air := 0.5 - 0.5 * cos(2.0 * (_run_phase - PI * 0.5) - 0.7)
		# Big bounding sprint: knees drive up, back leg kicks right through.
		pose.Torso = Vector3(-0.52 * r - air * 0.10 * sway, s * 0.42 * sway, c * 0.10 * sway)
		pose.Head = Vector3(0.42 * r + air * 0.10 * sway, -s * 0.42 * sway, -c * 0.10 * sway)
		pose.LegL = Vector3(0.38 + s * 1.30 * r, 0, -0.05)
		pose.LegR = Vector3(0.38 - s * 1.30 * r, 0, 0.05)
		pose.ShinL = Vector3(-0.20 - maxf(c, 0.0) * 2.0 * r - maxf(-s, 0.0) * 0.55, 0, 0)
		pose.ShinR = Vector3(-0.20 - maxf(-c, 0.0) * 2.0 * r - maxf(s, 0.0) * 0.55, 0, 0)
		# Free arm pumps against the legs, needle arm whips behind.
		pose.ArmL = Vector3(-0.25 - s * 1.25 * r, 0, -0.30); pose.ForeL = Vector3(1.35 - s * 0.35, 0, 0)
		pose.ArmR = Vector3(-0.80 * r + s * 0.40 * sway, 0, 0.45); pose.ForeR = Vector3(0.25 + s * 0.12 * sway, 0, 0)
		pose.aim = 3.45 + c * 0.14 * sway
		if dragging:
			pose.Torso += Vector3(-0.22, 0.25, 0); pose.Head += Vector3(0.18, -0.2, 0)
			pose.ArmR = Vector3(-0.95, 0, 0.35); pose.ForeR = Vector3(0.0, 0, 0)
			pose.aim = 3.72
		pose.drop = 0.10 - air * 0.30 * sway
	else:
		return _idle(p, pose)
	return pose

## On top of the train: arms out like a tightrope walker, needle for a pole.
## They work against the lean, and windmill when it's nearly lost.
func _balance_pose(p: Player, pose: Dictionary, speed: float) -> void:
	var b := p.balance
	# His left is the other way when he's turned round.
	var l := clampf(b.shown() * (global_basis.x.normalized().dot(p.walk.global_basis.x.normalized()) if p.walk else 1.0), -1.25, 1.25)
	var scared := smoothstep(0.35, 0.95, absf(l))
	var mill := sin(_time * 17.0) * scared
	var mill2 := cos(_time * 17.0) * scared
	if b.falling or b.down > 0.0 and b.down < 0.0:
		pose.Torso = Vector3(0.3, 0, 0); pose.Head = Vector3(-0.3, 0, 0.2)
		pose.ArmL = Vector3(sin(_time * 21.0), 0, -2.2); pose.ArmR = Vector3(cos(_time * 21.0), 0, 2.2)
		pose.LegL = Vector3(0.9 + sin(_time * 16.0) * 0.5, 0, -0.3); pose.ShinL = Vector3(-0.8, 0, 0)
		pose.LegR = Vector3(0.2 - sin(_time * 16.0) * 0.5, 0, 0.3); pose.ShinR = Vector3(-0.6, 0, 0)
		pose.aim = 1.6
		return
	if b.down > 0.0:
		# Flat out, both hands dug into the roof ahead of him.
		var get_up := smoothstep(0.35, 0.0, b.down)
		# His legs flap behind him in the wind.
		var flap := sin(_time * 15.0) * 0.30
		pose.Torso = Vector3(lerpf(-1.30, -0.9, get_up), 0, sin(_time * 15.0) * 0.05); pose.Head = Vector3(lerpf(0.85, 0.6, get_up), sin(_time * 9.0) * 0.15, 0)
		pose.ArmL = Vector3(lerpf(2.45, 1.3, get_up), 0, -0.28); pose.ForeL = Vector3(0.12, 0, 0)
		pose.ArmR = Vector3(lerpf(2.45, 1.3, get_up), 0, 0.28); pose.ForeR = Vector3(0.12, 0, 0)
		pose.LegL = Vector3(lerpf(-1.50 + flap * 0.15, 1.2, get_up), 0, -0.20); pose.ShinL = Vector3(lerpf(-1.05 + flap, -1.9, get_up), 0, 0)
		pose.LegR = Vector3(lerpf(-1.50 - flap * 0.15, 0.4, get_up), 0, 0.20); pose.ShinR = Vector3(lerpf(-1.05 - flap, -1.8, get_up), 0, 0)
		pose.aim = lerpf(0.0, 0.3, get_up); pose.drop = lerpf(0.42, 0.40, get_up)
		return
	# Short careful steps, feet close to one line.
	var s := sin(_run_phase) * clampf(speed / 4.0, 0.0, 1.0)
	var c := cos(_run_phase) * clampf(speed / 4.0, 0.0, 1.0)
	pose.Torso = Vector3(-0.30 + absf(l) * 0.10, l * 0.25, l * 0.45); pose.Head = Vector3(0.24, -l * 0.2, l * 0.35)
	pose.ArmL = Vector3(mill * 1.3, 0, -1.45 + l * 0.75 + mill2 * 0.35); pose.ForeL = Vector3(0.18, 0, 0)
	pose.ArmR = Vector3(-mill * 1.3, 0, 1.45 + l * 0.75 + mill2 * 0.35); pose.ForeR = Vector3(0.18, 0, 0)
	pose.LegL = Vector3(0.40 + s * 0.55, 0, 0.02 - maxf(l, 0.0) * 0.5); pose.ShinL = Vector3(-0.60 - maxf(c, 0.0) * 0.7, 0, 0)
	pose.LegR = Vector3(0.30 - s * 0.55, 0, -0.02 - minf(l, 0.0) * 0.5); pose.ShinR = Vector3(-0.60 - maxf(-c, 0.0) * 0.7, 0, 0)
	pose.aim = 0.0; pose.drop = 0.11
	if b.low > 0.01:
		var k := smoothstep(0.0, 1.0, b.low)
		var crawl := _low_pose(p)
		for j in crawl:
			pose[j] = lerp(pose[j], crawl[j], k)
	elif _rise > 0.0:
		# Back up: overshoots, chest out, arms flung wide.
		pose.Torso.x += 0.55 * _rise; pose.Head.x -= 0.35 * _rise
		pose.ArmL.z -= 0.75 * _rise; pose.ArmR.z += 0.75 * _rise

## Low on the roof: three points down and the needle out behind him like a tail.
## Hands and feet really reach for the spot they're put on, so he scuttles along
## instead of sliding, and hugs the roof when a gust comes through.
func _low_pose(p: Player) -> Dictionary:
	var gust := p.walk.gust if p.walk else 0.0
	var m := _crawling
	var ph := _crawl
	# Drops past the pose, then settles into it.
	var dip := exp(-8.0 * _low_t) * cos(19.0 * _low_t)
	var shake := sin(_time * 51.0) * 0.030 * gust
	var hip := 0.36 - 0.07 * gust - 0.07 * dip + sin(_time * 2.9) * 0.010 * (1.0 - m) + absf(sin(ph)) * 0.035 * m
	var pitch := -1.10 - 0.16 * gust - 0.14 * dip + shake + 0.05 * sin(ph * 2.0) * m
	var yaw := sin(ph) * 0.24 * m + 0.10 * (1.0 - m)
	var out := {"Torso": Vector3(pitch, yaw, cos(ph) * 0.12 * m + shake)}
	# Has a look round while nothing's happening. Chin down when it blows.
	var glance := smoothstep(0.55, 0.9, absf(sin(_time * 0.8))) * signf(sin(_time * 0.8)) * 0.6 * (1.0 - m) * (1.0 - gust)
	out["Head"] = Vector3(-pitch - 0.10 - 0.40 * gust - 0.2 * dip, -yaw + glance, -cos(ph) * 0.10 * m)
	for left: bool in [true, false]:
		var q := ph if left else ph + PI
		var ahead := lerpf(0.17 if left else -0.02, 0.09 + cos(q) * STRIDE, m)
		var lift := 0.13 * maxf(0.0, -sin(q)) * m
		var leg := _limb(Vector2(ahead, lift - hip), 0.26, 0.29, 1.0)
		var s := -1.0 if left else 1.0
		out["LegL" if left else "LegR"] = Vector3(leg.x, 0, s * (0.30 + 0.08 * gust))
		# The foot sticks out in front of the ankle.
		out["ShinL" if left else "ShinR"] = Vector3(leg.y - 0.54, 0, 0)
	# The free hand goes with the other foot.
	var q := ph + PI + 0.35
	var shoulder := Vector2(sin(-pitch) * 0.64, hip - 0.03 + cos(pitch) * 0.64)
	var hand := Vector2(shoulder.x + lerpf(0.20, 0.10 + cos(q) * STRIDE * 0.95, m), 0.20 * maxf(0.0, -sin(q)) * m)
	var arm := _limb(hand - shoulder, 0.27, 0.37, -1.0)
	out["ArmL"] = Vector3(arm.x - pitch, 0, -0.16)
	out["ForeL"] = Vector3(arm.y, 0, 0)
	out["ArmR"] = Vector3(-0.70 - pitch + sin(ph) * 0.20 * m, 0, 0.80 - 0.15 * gust)
	out["ForeR"] = Vector3(0.30, 0, 0)
	out["aim"] = 2.92 + sin(ph) * 0.06 * m + dip * 0.2
	out["drop"] = 0.53 - hip
	return out

## How far each hand and foot reaches either way in a crawl.
const STRIDE := 0.25

## Bends a two-part limb so its end lands on `to` (forward, up) from where it
## hangs. Gives the upper part's angle and the lower part's, knee or elbow.
static func _limb(to: Vector2, upper: float, lower: float, bend: float) -> Vector2:
	var r := clampf(to.length(), absf(upper - lower) + 0.02, upper + lower - 0.004)
	var way := atan2(to.x, -to.y)
	var a := acos(clampf((upper * upper + r * r - lower * lower) / (2.0 * upper * r), -1.0, 1.0))
	var b := acos(clampf((upper * upper + lower * lower - r * r) / (2.0 * upper * lower), -1.0, 1.0))
	return Vector2(way + a * bend, (b - PI) * bend)

## The lowest any part of him gets, measured from the floor he's on.
func _lowest(floor_y: float) -> float:
	var y := 99.0
	for j in JOINTS:
		var t := (_joint[j] as Node3D).global_transform
		var row := Vector3(t.basis.x.y, t.basis.y.y, t.basis.z.y)
		for v: Vector3 in _tips[j]:
			y = minf(y, row.dot(v) + t.origin.y)
	return y - floor_y

## The outermost points of each part, so _lowest() doesn't go through them all.
func _find_tips() -> void:
	for j in JOINTS:
		var best := {}
		var points: PackedVector3Array = (_joint[j] as MeshInstance3D).mesh.get_faces()
		for x: float in [-1.0, 0.0, 1.0]:
			for y: float in [-1.0, 0.0, 1.0]:
				for z: float in [-1.0, 0.0, 1.0]:
					var far := -99.0
					var pick := Vector3.ZERO
					for v in points:
						# Not the loose ends of his sash.
						if j == "Torso" and Vector2(v.x, v.z).length() > 0.2:
							continue
						var d := v.dot(Vector3(x, y, z))
						if d > far:
							far = d
							pick = v
					best[pick] = true
		_tips[j] = PackedVector3Array(best.keys())

## Jump poses by vertical speed, fastest up first. Everything between is blended,
## so he uncoils off the ground, floats over the top and reaches for the landing.
const AIR := [
	[17.0, {"Torso": Vector3(-0.05, 0.25, 0), "Head": Vector3(0.35, -0.1, 0), "ArmL": Vector3(2.3, 0, -0.5), "ForeL": Vector3(0.25, 0, 0), "ArmR": Vector3(-0.9, 0, 0.5), "ForeR": Vector3(0.2, 0, 0),
		"LegL": Vector3(0.85, 0, -0.06), "ShinL": Vector3(-0.9, 0, 0), "LegR": Vector3(-0.75, 0, 0.08), "ShinR": Vector3(-0.05, 0, 0), "aim": 3.5}],
	[9.0, {"Torso": Vector3(-0.22, 0.15, 0), "Head": Vector3(0.28, 0, 0), "ArmL": Vector3(1.3, 0, -1.2), "ForeL": Vector3(0.4, 0, 0), "ArmR": Vector3(-0.7, 0, 0.8), "ForeR": Vector3(0.25, 0, 0),
		"LegL": Vector3(1.35, 0, -0.1), "ShinL": Vector3(-1.7, 0, 0), "LegR": Vector3(-0.35, 0, 0.1), "ShinR": Vector3(-0.6, 0, 0), "aim": 3.3}],
	[0.0, {"Torso": Vector3(-0.3, 0.0, 0), "Head": Vector3(0.12, 0, 0), "ArmL": Vector3(0.4, 0, -1.65), "ForeL": Vector3(0.35, 0, 0), "ArmR": Vector3(-0.3, 0, 1.45), "ForeR": Vector3(0.35, 0, 0),
		"LegL": Vector3(1.05, 0, -0.16), "ShinL": Vector3(-1.45, 0, 0), "LegR": Vector3(0.15, 0, 0.18), "ShinR": Vector3(-1.2, 0, 0), "aim": 2.7}],
	[-14.0, {"Torso": Vector3(-0.38, 0, 0), "Head": Vector3(-0.1, 0, 0), "ArmL": Vector3(0.2, 0, -2.15), "ForeL": Vector3(0.4, 0, 0), "ArmR": Vector3(-0.2, 0, 1.95), "ForeR": Vector3(0.4, 0, 0),
		"LegL": Vector3(0.62, 0, -0.2), "ShinL": Vector3(-0.55, 0, 0), "LegR": Vector3(-0.05, 0, 0.24), "ShinR": Vector3(-0.7, 0, 0), "aim": 2.2}],
	[-28.0, {"Torso": Vector3(-0.15, 0, 0), "Head": Vector3(-0.3, 0, 0), "ArmL": Vector3(0.1, 0, -2.5), "ForeL": Vector3(0.2, 0, 0), "ArmR": Vector3(-0.1, 0, 2.3), "ForeR": Vector3(0.2, 0, 0),
		"LegL": Vector3(0.45, 0, -0.26), "ShinL": Vector3(-0.3, 0, 0), "LegR": Vector3(0.1, 0, 0.3), "ShinR": Vector3(-0.4, 0, 0), "aim": 2.0}],
]

func _air_pose(pose: Dictionary, up: float) -> void:
	var i := 0
	while i < AIR.size() - 2 and up < AIR[i + 1][0]:
		i += 1
	var k := smoothstep(AIR[i][0], AIR[i + 1][0], up)
	for j in AIR[i][1]:
		pose[j] = lerp(AIR[i][1][j], AIR[i + 1][1][j], k)
	# Loose arms and feet once he's really dropping.
	var f := sin(_time * 15.0) * 0.16 * clampf(-up / 16.0, 0.0, 1.0)
	pose.ArmL += Vector3(0, 0, f)
	pose.ArmR += Vector3(0, 0, f)
	pose.LegL += Vector3(f * 0.6, 0, 0)
	pose.LegR -= Vector3(f * 0.6, 0, 0)

# --- The grapple --------------------------------------------------------------

## One swing, there and back. Degrees first, see Grapple.swing_beat(): 0 is the
## bottom going ahead, 90 the front end, 180 the bottom coming back, -90 the back
## end. Long and loose on the way down, knees to the chest through the bottom, then
## he kicks through and lays back. "hip" swings his feet out from under his hand.
const SWING := [
	[-135.0, {"Torso": Vector3(0.10, 0.30, 0), "Head": Vector3(0.22, -0.25, 0), "ArmL": Vector3(0.55, 0, -1.50), "ForeL": Vector3(0.40, 0, 0),
		"LegL": Vector3(-0.10, 0, -0.10), "ShinL": Vector3(-1.05, 0, 0), "LegR": Vector3(-0.70, 0, 0.14), "ShinR": Vector3(-0.40, 0, 0), "hip": -0.30}],
	[-90.0, {"Torso": Vector3(0.26, 0.40, 0), "Head": Vector3(0.36, -0.30, 0), "ArmL": Vector3(1.10, 0, -1.10), "ForeL": Vector3(0.30, 0, 0),
		"LegL": Vector3(0.05, 0, -0.16), "ShinL": Vector3(-1.50, 0, 0), "LegR": Vector3(-0.85, 0, 0.16), "ShinR": Vector3(-0.60, 0, 0), "hip": -0.30}],
	[-50.0, {"Torso": Vector3(0.20, 0.34, 0), "Head": Vector3(0.30, -0.28, 0), "ArmL": Vector3(-0.80, 0, -0.60), "ForeL": Vector3(0.25, 0, 0),
		"LegL": Vector3(-0.30, 0, -0.06), "ShinL": Vector3(-0.35, 0, 0), "LegR": Vector3(-0.62, 0, 0.08), "ShinR": Vector3(-1.00, 0, 0), "hip": -0.34}],
	[-24.0, {"Torso": Vector3(-0.58, 0.08, 0), "Head": Vector3(0.34, -0.05, 0), "ArmL": Vector3(3.20, 0, 0.16), "ForeL": Vector3(0.45, 0, 0),
		"LegL": Vector3(2.10, 0, -0.12), "ShinL": Vector3(-2.35, 0, 0), "LegR": Vector3(1.75, 0, 0.12), "ShinR": Vector3(-2.30, 0, 0), "hip": 0.02}],
	[3.0, {"Torso": Vector3(-0.48, -0.05, 0), "Head": Vector3(0.28, 0.05, 0), "ArmL": Vector3(2.60, 0, -0.20), "ForeL": Vector3(0.50, 0, 0),
		"LegL": Vector3(2.25, 0, -0.12), "ShinL": Vector3(-2.20, 0, 0), "LegR": Vector3(2.05, 0, 0.12), "ShinR": Vector3(-2.35, 0, 0), "hip": 0.18}],
	[22.0, {"Torso": Vector3(0.10, -0.35, 0), "Head": Vector3(-0.08, 0.26, 0), "ArmL": Vector3(0.10, 0, -1.55), "ForeL": Vector3(0.20, 0, 0),
		"LegL": Vector3(1.95, 0, -0.12), "ShinL": Vector3(-0.15, 0, 0), "LegR": Vector3(1.90, 0, 0.18), "ShinR": Vector3(-2.25, 0, 0), "hip": 0.46}],
	[46.0, {"Torso": Vector3(0.48, -0.48, 0), "Head": Vector3(-0.48, 0.34, 0), "ArmL": Vector3(-1.10, 0, -1.35), "ForeL": Vector3(0.12, 0, 0),
		"LegL": Vector3(1.45, 0, -0.22), "ShinL": Vector3(0.0, 0, 0), "LegR": Vector3(1.20, 0, 0.28), "ShinR": Vector3(-2.05, 0, 0), "hip": 0.40}],
	[90.0, {"Torso": Vector3(0.30, -0.55, 0.10), "Head": Vector3(-0.45, 0.48, 0), "ArmL": Vector3(-0.30, 0, -1.90), "ForeL": Vector3(0.30, 0, 0),
		"LegL": Vector3(1.05, 0, -0.38), "ShinL": Vector3(-0.55, 0, 0), "LegR": Vector3(0.20, 0, 0.36), "ShinR": Vector3(-1.20, 0, 0), "hip": 0.12}],
	[135.0, {"Torso": Vector3(-0.15, 0.10, 0), "Head": Vector3(-0.15, 0.10, 0), "ArmL": Vector3(0.60, 0, -1.30), "ForeL": Vector3(0.40, 0, 0),
		"LegL": Vector3(1.25, 0, -0.10), "ShinL": Vector3(-0.45, 0, 0), "LegR": Vector3(0.95, 0, 0.12), "ShinR": Vector3(-0.75, 0, 0), "hip": 0.34}],
	[180.0, {"Torso": Vector3(-0.42, 0.20, 0), "Head": Vector3(0.34, -0.20, 0), "ArmL": Vector3(3.10, 0, 0.16), "ForeL": Vector3(0.45, 0, 0),
		"LegL": Vector3(1.10, 0, -0.10), "ShinL": Vector3(-1.45, 0, 0), "LegR": Vector3(0.65, 0, 0.12), "ShinR": Vector3(-1.65, 0, 0), "hip": 0.10}],
]

## Smooth all the way round the clock, no corners at the keys.
func _swing_pose(beat: Vector2) -> Dictionary:
	var n := SWING.size()
	var deg := rad_to_deg(beat.x)
	var i := n - 1
	for k in n:
		if deg < SWING[k][0]:
			i = k - 1
			break
	if i < 0:
		i = n - 1
	var when := func(k: int) -> float: return SWING[posmod(k, n)][0] + 360.0 * floorf(float(k) / n)
	if deg < SWING[0][0]:
		deg += 360.0
	var t0: float = when.call(i - 1)
	var t1: float = when.call(i)
	var t2: float = when.call(i + 1)
	var t3: float = when.call(i + 2)
	var u := clampf((deg - t1) / (t2 - t1), 0.0, 1.0)
	var out := {}
	for j: String in SWING[0][1]:
		var p0 = SWING[posmod(i - 1, n)][1][j]
		var p1 = SWING[posmod(i, n)][1][j]
		var p2 = SWING[posmod(i + 1, n)][1][j]
		var p3 = SWING[posmod(i + 2, n)][1][j]
		var m1 = (p2 - p0) / (t2 - t0) * (t2 - t1) * 0.7
		var m2 = (p3 - p1) / (t3 - t1) * (t2 - t1) * 0.7
		var uu := u * u
		var uuu := uu * u
		out[j] = p1 * (2.0 * uuu - 3.0 * uu + 1.0) + m1 * (uuu - 2.0 * uu + u) + p2 * (3.0 * uu - 2.0 * uuu) + m2 * (uuu - uu)
	return out

## The same pose, seen in a mirror.
static func _mirror(pose: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	var other := Vector3(1, -1, -1)
	for j: String in ["Torso", "Head"]:
		out[j] = pose[j] * other
	for j: String in ["Arm", "Fore", "Leg", "Shin"]:
		out[j + "L"] = pose[j + "R"] * other
		out[j + "R"] = pose[j + "L"] * other
	return out

## Hanging off the bar of a zip line: up onto it, legs left behind when it pulls
## away, then to and fro under it. On a long one he lets go with a hand and has a
## look round. Feet up for the far end.
func _line_pose(pose: Dictionary, delta: float) -> void:
	var t := line.time
	var hop := smoothstep(ZipLine.HOP * 1.3, 0.0, t)
	var go := line.swing.x
	var beat := clampf(go * 1.7 + line._swing_v.x * 0.30, -1.0, 1.0)
	var front := maxf(beat, 0.0)
	var back := maxf(-beat, 0.0)
	var stop := smoothstep(0.45, 0.12, line.left)
	var look := smoothstep(2.3, 2.6, fmod(t, 5.0)) if fmod(t, 5.0) < 4.2 and line.left > 0.9 and t > 2.0 else 0.0
	_one = move_toward(_one, 1.0 if look > 0.5 else 0.0, 4.5 * delta)
	var one := smoothstep(0.0, 1.0, _one)
	var flap := sin(_time * 14.0) * 0.07 * clampf(line._pace / 20.0, 0.0, 1.0)
	pose.Torso = Vector3(0.05 + back * 0.22 - front * 0.22, sin(t * 1.9) * 0.10, 0)
	pose.Head = Vector3(0.02 + back * 0.15 + front * 0.10, -sin(t * 1.9) * 0.10, 0)
	pose.LegL = Vector3(0.42 + front * 1.40 - back * 0.75 + flap, 0, -0.08); pose.ShinL = Vector3(-0.75 + front * 0.30 + back * 0.25 - flap, 0, 0)
	pose.LegR = Vector3(0.05 + front * 1.45 - back * 0.65 - flap, 0, 0.10); pose.ShinR = Vector3(-0.85 - front * 0.45 - back * 0.20 + flap, 0, 0)
	# Pushing off.
	pose.LegL = pose.LegL.lerp(Vector3(1.55, 0, -0.10), hop); pose.ShinL = pose.ShinL.lerp(Vector3(-1.9, 0, 0), hop)
	pose.LegR = pose.LegR.lerp(Vector3(-0.35, 0, 0.10), hop); pose.ShinR = pose.ShinR.lerp(Vector3(-0.3, 0, 0), hop)
	# Bracing for the roof.
	pose.LegL = pose.LegL.lerp(Vector3(1.75, 0, -0.12), stop); pose.ShinL = pose.ShinL.lerp(Vector3(-0.45, 0, 0), stop)
	pose.LegR = pose.LegR.lerp(Vector3(1.50, 0, 0.12), stop); pose.ShinR = pose.ShinR.lerp(Vector3(-0.70, 0, 0), stop)
	if one > 0.0:
		pose.Torso += Vector3(0.0, -0.55, 0.0) * one
		pose.Head = pose.Head.lerp(Vector3(-0.22, 0.75, 0.0), one)
		pose.LegL = pose.LegL.lerp(Vector3(0.75 + flap, 0, -0.30), one); pose.ShinL = pose.ShinL.lerp(Vector3(-1.35, 0, 0), one)
		pose.LegR = pose.LegR.lerp(Vector3(-0.15 - flap, 0, 0.14), one); pose.ShinR = pose.ShinR.lerp(Vector3(-0.35, 0, 0), one)
	pose.ArmR = Vector3(3.04 - pose.Torso.x, 0, lerpf(0.22, 0.04, one)); pose.ForeR = Vector3(0.06, 0, 0)
	pose.ArmL = Vector3(3.04 - pose.Torso.x, 0, -0.26).lerp(Vector3(0.35, 0, -1.45 + sin(_time * 5.0) * 0.12), one); pose.ForeL = Vector3(lerpf(0.06, 0.45, one), 0, 0)
	pose.drop = 0.0

## What he does with it in hand: arm out straight when he fires, hanging off the
## rope, hauled along behind it, heels dug in when it's a bridge on the hook, and
## up by his shoulder when nothing's going on.
func _gun_pose(p: Player, pose: Dictionary, speed: float) -> void:
	var lean: float = pose.Torso.x
	if _flip > 0.24:
		return
	if gun.state == Grapple.SWING:
		var beat := gun.swing_beat()
		var now := _swing_pose(beat)
		# A small swing is mostly just hanging there.
		var big := smoothstep(0.08, 0.42, beat.y)
		var calm := {"Torso": Vector3(0.02, 0.15, 0), "Head": Vector3(0.05, -0.12, 0), "ArmL": Vector3(-0.25, 0, -0.55), "ForeL": Vector3(0.5, 0, 0),
			"LegL": Vector3(0.45, 0, -0.10), "ShinL": Vector3(-0.85, 0, 0), "LegR": Vector3(0.0, 0, 0.12), "ShinR": Vector3(-0.45, 0, 0), "hip": 0.0}
		for j: String in calm:
			pose[j] = lerp(calm[j], now[j], big)
		pose.ArmR = Vector3(3.06 - pose.Torso.x - pose.hip, 0, -0.08); pose.ForeR = Vector3(0.10, 0, 0)
		pose.drop = 0.0
	elif gun.state == Grapple.ZIP:
		# Curls up as it yanks him off his feet, then long and straight behind the
		# hook, then feet first at whatever's coming.
		var yank := smoothstep(0.13, 0.03, gun.zip_in)
		var stop := smoothstep(0.17, 0.05, gun.zip_left)
		var flap := sin(_time * 24.0) * 0.05
		pose.Torso = Vector3(0.05, 0.22, 0).lerp(Vector3(-0.55, 0.1, 0), yank).lerp(Vector3(-0.35, 0, 0), stop); pose.Head = Vector3(0.50, -0.15, 0).lerp(Vector3(0.30, 0, 0), maxf(yank, stop))
		pose.LegL = Vector3(-0.10 + flap, 0, 0.0).lerp(Vector3(1.8, 0, -0.1), yank).lerp(Vector3(1.75, 0, -0.16), stop); pose.ShinL = Vector3(-0.12, 0, 0).lerp(Vector3(-2.1, 0, 0), yank).lerp(Vector3(-1.05, 0, 0), stop)
		pose.LegR = Vector3(-0.30 - flap, 0, 0.02).lerp(Vector3(1.3, 0, 0.1), yank).lerp(Vector3(1.45, 0, 0.16), stop); pose.ShinR = Vector3(-0.55, 0, 0).lerp(Vector3(-2.0, 0, 0), yank).lerp(Vector3(-1.30, 0, 0), stop)
		pose.ArmL = Vector3(-0.45, 0, -0.32).lerp(Vector3(2.9, 0, 0.15), yank).lerp(Vector3(0.6, 0, -1.2), stop); pose.ForeL = Vector3(0.10, 0, 0).lerp(Vector3(0.8, 0, 0), yank)
		pose.hip = 1.0 * stop + 0.25 * yank
		pose.ArmR = Vector3(3.10 - pose.Torso.x - pose.hip, 0, -0.05); pose.ForeR = Vector3(0.03 + 0.7 * yank, 0, 0)
		pose.drop = 0.0
	elif gun.hold > 0.0:
		var way := global_basis.orthonormalized().inverse() * gun.aim
		var up := asin(clampf(way.y, -1.0, 1.0))
		var pull := 1.0 if gun.state in [Grapple.TUG, Grapple.FOE, Grapple.TOW] else 0.0
		var strain := sin(_time * 42.0) * 0.025 * pull
		var kick := exp(-gun.since * 9.0) * 0.5
		pose.Torso = Vector3(lerpf(-0.10 + kick * 0.5, 0.42, pull) + strain, 0.50 - 0.35 * pull, 0); pose.Head = Vector3(0.08 - 0.45 * pull, -0.48 + 0.35 * pull, 0)
		if p.is_on_floor():
			pose.LegL = Vector3(lerpf(0.75, 1.05, pull), 0, -0.16 - 0.10 * pull); pose.ShinL = Vector3(lerpf(-0.55, -0.35, pull), 0, 0); pose.LegR = Vector3(lerpf(-0.55, 0.30, pull), 0, 0.18 + 0.10 * pull); pose.ShinR = Vector3(lerpf(-0.25, -1.05, pull), 0, 0)
			pose.drop = 0.16 * pull
		else:
			pose.LegL = Vector3(1.25, 0, -0.25); pose.ShinL = Vector3(-1.15, 0, 0); pose.LegR = Vector3(0.35, 0, 0.20); pose.ShinR = Vector3(-1.35, 0, 0)
		pose.ArmR = Vector3(PI * 0.5 + up + kick * 0.6 - pose.Torso.x, -pose.Torso.y, 0.06); pose.ForeR = Vector3(0.05 + kick * 0.5 + 0.35 * pull, 0, 0)
		pose.ArmL = Vector3(-0.4, 0, -1.0 - kick * 0.8).lerp(Vector3(PI * 0.5 + up * 0.8 - pose.Torso.x, 0.42, 0.10), pull); pose.ForeL = Vector3(lerpf(0.5, 0.30, pull), 0, 0)
	elif not p.is_on_floor() and _sailing(p):
		# Between two swings: reaches up on the way up, then drops belly first with
		# everything spread, looking for the next one.
		var fall := smoothstep(4.0, -7.0, p.velocity.y)
		var flap := sin(_time * 17.0) * 0.07 * fall
		pose.Torso = Vector3(0.12, 0.25, 0).lerp(Vector3(0.30, 0, 0), fall); pose.Head = Vector3(0.15, -0.2, 0).lerp(Vector3(0.62, 0, 0), fall)
		pose.ArmL = Vector3(2.2, 0, -0.75).lerp(Vector3(0.15, 0, -1.75 + flap), fall); pose.ForeL = Vector3(0.35, 0, 0)
		pose.ArmR = Vector3(0.7, 0, 0.95).lerp(Vector3(0.35, 0, 1.55 - flap), fall); pose.ForeR = Vector3(0.7, 0, 0)
		pose.LegL = Vector3(1.55, 0, -0.14).lerp(Vector3(0.45, 0, -0.42), fall); pose.ShinL = Vector3(-1.75, 0, 0).lerp(Vector3(-1.45 + flap, 0, 0), fall)
		pose.LegR = Vector3(-0.35, 0, 0.16).lerp(Vector3(-0.40, 0, 0.34), fall); pose.ShinR = Vector3(-0.80, 0, 0).lerp(Vector3(-0.70 - flap, 0, 0), fall)
		pose.dive = 0.85 * smoothstep(0.0, -12.0, p.velocity.y)
		pose.drop = 0.0
	elif not p.is_on_floor():
		pose.ArmR = Vector3(0.45 - lean, 0, 0.75); pose.ForeR = Vector3(1.2, 0, 0)
	elif speed > 0.8:
		var s := sin(_run_phase)
		pose.ArmR = Vector3(0.10 - lean * 0.7 + s * 0.10, 0, 0.30); pose.ForeR = Vector3(1.45 + s * 0.08, 0, 0)
	else:
		pose.ArmR = Vector3(0.15 - lean, -0.1, 0.62); pose.ForeR = Vector3(1.75 + sin(_time * 2.4) * 0.05, 0, 0)

## Still flying from the last swing.
func _sailing(p: Player) -> bool:
	return gun.floating > 0.0 or gun.since < 3.0 and p.velocity.length() > 14.0

## Which way the barrel points, in his own space (forward is -Z).
func _gun_dir(p: Player, speed: float) -> Vector3:
	if act == "catch":
		return Vector3(-0.35, 0.92, 0.10)
	if not p.is_on_floor():
		return Vector3(0.15, 0.55, -0.85)
	if speed > 0.8:
		return Vector3(-0.05, 0.30, -0.95)
	return Vector3(0.24, 0.80, -0.55)

## Puts both weapons where they belong: one in his hand, the other put away.
func _carry(p: Player, speed: float, delta: float) -> void:
	_drawn = move_toward(_drawn, 1.0 if gun.out and line == null else 0.0, 7.5 * delta)
	if _grip > 0.0:
		_sheathe(_grip)
	if not gun.have:
		return
	var body := global_basis.orthonormalized()
	var way := body * _gun_dir(p, speed).normalized()
	var fast := 22.0
	if gun.hold > 0.0:
		# The muzzle jumps, then settles back on target.
		var climb := exp(-gun.since * 9.0) * (1.0 - exp(-gun.since * 60.0)) * 0.5
		var axis := gun.aim.cross(Vector3.UP)
		way = gun.aim.rotated(axis.normalized(), climb) if axis.length() > 0.1 else gun.aim
		fast = 60.0
	# Sights up; toward him when it points at the sky.
	var top := Vector3.UP + body.z * way.y
	_gun_way = _gun_way.slerp(Basis.looking_at(way, top).get_rotation_quaternion(), 1.0 - exp(-fast * delta)).normalized()
	var k := smoothstep(0.0, 1.0, _drawn)
	var hand := (_joint.ForeR as Node3D).global_transform
	var torso := (_joint.Torso as Node3D).global_transform.orthonormalized()
	var grip := hand * _needle_home
	if _left > 0.0:
		var other := (_joint.ForeL as Node3D).global_transform * (_needle_home * Vector3(-1, 1, 1))
		grip = grip.lerp(other, smoothstep(0.0, 1.0, _left))
	var held := Transform3D(Basis(_gun_way), grip)
	var hip := torso * Transform3D(Basis.looking_at(Vector3(0.10, -0.62, 0.78), Vector3(0, 0.78, 0.62)).scaled(Vector3.ONE * 0.8), Vector3(0.17, 0.10, 0.02))
	gun.global_transform = hip.interpolate_with(held, k)
	if k > 0.0 and _grip <= 0.0:
		_sheathe(k)

## The needle goes on his back.
func _sheathe(k: float) -> void:
	var torso := (_joint.Torso as Node3D).global_transform.orthonormalized()
	var back := torso * Transform3D(Basis.looking_at(Vector3(-0.77, -0.63, 0.06), Vector3.BACK), Vector3(0.40, 0.76, 0.17))
	_needle.global_transform = _needle.global_transform.interpolate_with(back, k)

## Where his right hand is.
func hand() -> Vector3:
	return (_joint.ForeR as Node3D).global_transform * _needle_home

func other_hand() -> Vector3:
	return (_joint.ForeL as Node3D).global_transform * (_needle_home * Vector3(-1, 1, 1))

## It's in his hand already, no drawing it.
func show_gun() -> void:
	_drawn = 1.0

## Snaps the gun onto its target the instant it fires, so the flash comes out of
## the barrel and not from where his arm used to be.
func hold_gun(g: Grapple, _k: float) -> void:
	var p := g._p
	rotation.y = atan2(-p.facing.x, -p.facing.z)
	var pose := {}
	for j in JOINTS:
		pose[j] = _angle[j]
	pose.hip = 0.0
	pose.dive = 0.0
	if _in_left:
		pose = _mirror(pose)
	_gun_pose(p, pose, 0.0)
	if _in_left:
		pose = _mirror(pose)
	_left = 1.0 if _in_left else 0.0
	for j in ["Torso", "ArmR", "ForeR", "ArmL", "ForeL"]:
		_angle[j] = pose[j]
		(_joint[j] as Node3D).rotation = _angle[j]
	_drawn = 1.0
	_gun_way = Basis.looking_at(g.aim, Vector3.UP + global_basis.orthonormalized().z * g.aim.y).get_rotation_quaternion()
	_carry(p, 0.0, 0.0)
	# The trail of the flourish would show, so nothing here is eased.

## Getting down, scuttling about and getting back up.
func _update_low(p: Player, speed: float, delta: float) -> void:
	var low := p.walk != null and not p.held and p.balance.low > 0.5 and p.balance.down <= 0.0 and p.is_on_floor()
	_low_t += delta
	_rise = move_toward(_rise, 0.0, 4.0 * delta)
	if low != _was_low:
		_was_low = low
		if low:
			_low_t = 0.0
			_crawl = 0.6
			kick_stretch(-3.0)
			Sfx.play("land", -9.0, 1.5)
			FX.dust(global_position - global_basis.z.normalized() * 0.7, 6, 3.5)
		elif p.balance.down <= 0.0 and p.is_on_floor():
			_rise = 1.0
			kick_stretch(3.2)
			Sfx.play("whoosh", -14.0, 1.5)
	_crawling = move_toward(_crawling, 1.0 if low and speed > 0.5 else 0.0, 7.0 * delta)
	if not low or speed < 0.3:
		return
	var before := floori(_crawl / PI)
	_crawl += delta * TAU * speed / (4.0 * STRIDE)
	if floori(_crawl / PI) != before:
		Sfx.play("footstep%d" % randi_range(1, 3), -11.0, 1.35, 0.06)
		FX.dust(global_position + global_basis.x.normalized() * (0.2 if before % 2 else -0.2), 1, 1.5)

## Turns the whole of him round a point.
static func _pivot_at(model: Node3D, at: Vector3, axis: Vector3, angle: float) -> void:
	var r := Basis(axis, angle)
	model.global_transform = Transform3D(r, at - r * at) * model.global_transform

func animate(p: Player, delta: float) -> void:
	_time += delta
	_hurt = maxf(_hurt - delta, 0.0)
	_planted = maxf(_planted - delta, 0.0)
	var speed := Vector2(p.velocity.x, p.velocity.z).length()
	_burst = maxf(_burst - delta, 0.0)
	_update_low(p, speed, delta)
	# Stride grows with speed, so the feet match the ground instead of sliding.
	if p.is_on_floor() and speed > 0.8 and p.balance.low < 0.5:
		_run_phase += delta * PI * speed / (1.30 + speed * 0.09)
		var step := floori((_run_phase - PI * 0.5) / PI)
		if step != _last_step and p.attack == "" and not p.is_dashing() and p.skid <= 0.0 and not act.ends_with("stop"):
			stepped.emit(step % 2 == 0, clampf(speed / p.sprint_speed, 0.0, 1.0))
		_last_step = step

	_update_idle(p, speed, delta)
	if act != "":
		act_t += delta
		if act_t >= act_length(act):
			stop_act()
	var pose := _pose(p, speed)
	_landing = move_toward(_landing, 0.0, 4.2 * delta)
	if _landing > 0.0 and p.is_on_floor() and p.attack == "" and act != "die":
		var give := _landing * _landing * (1.0 if speed < 6.0 else 0.55)
		pose.drop += 0.34 * give
		pose.Torso += Vector3(-0.35, 0, 0) * give
		pose.Head += Vector3(0.25, 0, 0) * give
		pose.LegL += Vector3(0.95, 0, -0.1) * give
		pose.ShinL += Vector3(-1.5, 0, 0) * give
		pose.LegR += Vector3(0.55, 0, 0.1) * give
		pose.ShinR += Vector3(-1.3, 0, 0) * give
	pose.hip = 0.0
	pose.dive = 0.0
	if p.is_on_floor() or gun == null or not gun.out:
		_in_left = false
	_left = move_toward(_left, 1.0 if _in_left else 0.0, 7.0 * delta)
	if line:
		_line_pose(pose, delta)
	elif gun and _drawn > 0.3 and not act in ["die", "catch", "hero_land"] and not act in STAGED and not p.balance.falling and p.balance.low < 0.5 and p.balance.down <= 0.0:
		if _in_left:
			pose = _mirror(pose)
		_gun_pose(p, pose, speed)
		if _in_left:
			pose = _mirror(pose)
	var rate := 1.0 - exp(-(45.0 if act in STAGED or p.attack != "" or p.is_on_floor() or _flip > 0.0 or _burst > 0.0 else 17.0) * delta)
	if act == "" and _still > 0.0:
		rate = 1.0 - exp(-(11.0 if _still > 0.25 else 24.0) * delta)  # settle, don't snap
	if line:
		rate = 1.0 - exp(-16.0 * delta)
	elif gun and gun.state == Grapple.SWING:
		rate = 1.0 - exp(-24.0 * delta)
	elif gun and gun.state == Grapple.ZIP:
		rate = 1.0 - exp(-32.0 * delta)
	elif gun and gun.hold > 0.0:
		rate = 1.0 - exp(-55.0 * delta)
	for j in JOINTS:
		_angle[j] = (_angle[j] as Vector3).lerp(pose[j], rate)
		(_joint[j] as Node3D).rotation = _angle[j]
	# His weight pulls the arm he hangs by a bit longer.
	var hung_on := 0.16 * gun.hang if gun else 0.0
	(_joint.ArmR as Node3D).scale.y = 1.0 + 0.34 * _grip + hung_on * (1.0 - _left)
	(_joint.ArmL as Node3D).scale.y = 1.0 + 0.34 * _grip * (1.0 - _one) + hung_on * _left
	_aim = lerpf(_aim, pose.aim, rate)
	_needle.position = _needle_home
	_needle.scale = Vector3.ONE
	_needle.rotation = Vector3(_aim - _angle["ArmR"].x - _angle["ForeR"].x - _angle["Torso"].x, 0, 0)
	_drop = lerpf(_drop, pose.drop, rate)
	_hip = lerpf(_hip, pose.hip, rate)
	_dive = lerpf(_dive, pose.dive, 1.0 - exp(-(24.0 if p.is_on_floor() or p.attack != "" else 7.0) * delta))

	# Somersault: explodes into the spin, then eases out and pops open.
	var was := _flip
	_flip = move_toward(_flip, 0.0, delta / _flip_time)
	if was > 0.24 and _flip <= 0.24:
		_burst = 0.20
		_stretch_v += 5.0
	var model: Node3D = $Model
	var turn := -TAU * _flip_turns * (1.0 - pow(_flip, 2.3 if absf(_flip_turns) < 1.5 else 1.5)) if _flip > 0.0 else 0.0

	# Body leans into speeding up, braking and cornering.
	var push := (p.velocity - _last_velocity).limit_length(3.0)
	_last_velocity = p.velocity
	push = global_basis.orthonormalized().inverse() * Vector3(push.x, 0, push.z)
	if p.is_on_floor():
		_tilt_v += Vector2(push.z * 0.45, -push.x * 0.8)
	_tilt_v += (-190.0 * _tilt - 27.0 * _tilt_v) * delta
	_tilt = (_tilt + _tilt_v * delta).limit_length(0.35)
	_whirl = maxf(_whirl - delta, 0.0)
	var twist := TAU * 2.0 * (1.0 - _whirl / _whirl_time) if _whirl > 0.0 else 0.0
	if gun and gun.state == Grapple.ZIP and _screw > 0.0 and not gun.staged:
		# Once round his own axis on the way over.
		twist += TAU * smoothstep(0.18, 0.80, gun.zip_done) * (-1.0 if _in_left else 1.0)
	var mid := Vector3.UP * 1.0
	var pose_basis := Basis(Vector3.UP, twist) * Basis(Vector3.RIGHT, turn)
	if _flip > 0.0 and _trick == "twist":
		# Lies flat in the air and spins like a drill.
		var k := 1.0 - _flip
		pose_basis = Basis(Vector3.RIGHT, -1.25 * sin(PI * pow(k, 0.8))) * Basis(Vector3.UP, -TAU * 2.0 * smoothstep(0.0, 1.0, k) * (-1.0 if _in_left else 1.0))
	if _dive > 0.001:
		pose_basis = Basis(Vector3.RIGHT, -_dive) * pose_basis
	var lean := Basis(Vector3.RIGHT, _tilt.x) * Basis(Vector3.BACK, _tilt.y)
	if p.walk and not p.held or p.balance.falling:
		# The whole stick tips over from the feet.
		var side := p.walk.global_basis.x if p.walk else Vector3.RIGHT
		var tip := global_basis.orthonormalized().inverse() * (side * p.balance.shown())
		lean = Basis(Vector3.BACK, -tip.x) * Basis(Vector3.RIGHT, tip.z) * lean
	model.transform = Transform3D(lean) * Transform3D(pose_basis, mid - pose_basis * mid + Vector3.DOWN * _drop)
	if gun and gun.hang > 0.0 and _flip <= 0.0:
		# On the rope all of him points along it.
		var up := (global_basis.orthonormalized().inverse() * gun.rope_way()).normalized()
		var hung := Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, up), gun.hang * (0.92 * (1.0 - 0.6 * smoothstep(0.17, 0.05, gun.zip_left)) if gun.state == Grapple.ZIP else 0.88))) if up.y > -0.98 else Basis.IDENTITY
		model.transform = Transform3D(hung, mid - hung * mid) * model.transform
		if absf(_hip) > 0.001:
			_pivot_at(model, (hand() if _left < 0.5 else other_hand()), model.global_basis.x.normalized(), _hip)
	_grip = move_toward(_grip, 1.0 if line and line.time > ZipLine.HOP * 0.45 else 0.0, delta / 0.09)
	if line:
		# Swings under the bar with both hands on it, or one.
		var hold := (hand() + other_hand()) * 0.5
		_pivot_at(model, hold, global_basis.x.normalized(), line.swing.x * _grip)
		_pivot_at(model, hold, global_basis.z.normalized(), line.swing.y * _grip)
		hold = ((hand() + other_hand()) * 0.5).lerp(hand(), smoothstep(0.0, 1.0, _one))
		model.global_position += (line.bar() - hold) * _grip

	# He stands on the floor, never in it. On top of the train whatever is lowest
	# (feet, hand, belly) sits right on the surface. Everywhere else he's only ever
	# lifted, and let down slowly, so a run doesn't turn into bobbing.
	if line == null and p.is_on_floor() and (not p.held or act == "hero_land") and not p.surfing and p.get_floor_normal().y > 0.97:
		var exact := (p.walk != null and p.attack == "") or act == "hero_land"
		var want := -_lowest(p.global_position.y)
		if exact:
			_fit = want if want > _fit else lerpf(_fit, want, 1.0 - exp(-30.0 * delta))
		else:
			want = maxf(want, 0.0)
			_fit = lerpf(_fit, want, 1.0 - exp(-(50.0 if want > _fit else 2.5) * delta))
	else:
		_fit = move_toward(_fit, 0.0, 2.5 * delta)
	model.position.y += _fit / maxf(scale.y, 0.1)

	# Held out sideways for a balancing pole.
	var pole := 1.0 if p.walk and not p.held and p.attack == "" and p.balance.low < 0.5 and p.balance.down <= 0.0 else 0.0
	_pole = move_toward(_pole, pole, 5.0 * delta)
	if _pole > 0.0:
		_needle.rotation = _needle.rotation.lerp(Vector3(-0.2, -PI * 0.5, 0), _pole)

	if gun:
		_carry(p, speed, delta)

	# Squash and stretch spring.
	_stretch_v += (-260.0 * _stretch - 15.0 * _stretch_v) * delta
	_stretch = clampf(_stretch + _stretch_v * delta, -0.4, 0.45)
	var sy := 1.0 + _stretch
	scale = Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy))

	# Flame streams away from the direction of travel.
	var flicker := 1.0 + sin(_time * 29.0) * 0.04 + sin(_time * 47.0) * 0.03
	_flame.scale = Vector3.ONE * maxf(flame_scale * flicker, 0.05)
	var drag := (-p.velocity * 0.042).limit_length(1.05)
	if p.walk:
		# The wind up there does it for him.
		drag = p.walk.global_basis.z * (0.95 + p.walk.gust * 0.5) + p.walk.global_basis.x * p.walk.side * p.walk.gust * 0.5
	_wind = _wind.lerp(_flame.global_basis.orthonormalized().inverse() * drag, 1.0 - exp(-14.0 * delta))
	look.flame.set_shader_parameter("wind", _wind)

	var face := ToonLook.Face.NORMAL
	if act == "die":
		face = ToonLook.Face.HURT if act_t < 0.8 else ToonLook.Face.BLINK
	elif _hurt > 0.0:
		face = ToonLook.Face.HURT
	elif act == "tired":
		face = ToonLook.Face.BLINK if act_t < 1.25 else ToonLook.Face.HURT
	elif act == "hero_land" or act in STAGED:
		face = ToonLook.Face.ATTACK
	elif p.walk and not p.held and (absf(p.balance.lean) > 0.55 or p.balance.down > 0.0) or p.balance.falling:
		face = ToonLook.Face.HURT
	elif p.attack != "" or p.is_dashing() or p.surfing or p.skid > 0.0 or gun and gun.moves_him():
		face = ToonLook.Face.ATTACK
	look.update(face, delta)
