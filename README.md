<p align="center"><img src="docs/pictures/cover.jpg" alt="The matchstick running across a rooftop at night" width="100%"></p>

# Matchstick

A fast 3D hack and slash platformer about a match with his head on fire. He fights with a sewing needle, kicks off walls, rides half-pipes and swings through a paper city on a grappling hook.

The flame is his strength. Land hits and it grows, get hit and it shrinks. Burning full blast he melts straight through wax walls. Nearly out, he can sneak past the moths.

- **Four levels**: a house, a match factory, a night train and a city, with puzzles, secret rooms and golden matches to find
- **Three bosses**: a bird, a furnace and a train conductor
- **14 combos** on the ground, in the air and on enemies you've thrown up there
- **Keyboard and mouse or a controller**, and every button can be changed

![Swinging between the rooftops](docs/pictures/swing.gif)

## Play it
1. Get [Godot 4.7](https://godotengine.org/download).
2. Download this project, open Godot, press **Import** and pick `project.godot`.
3. Press **F5**. The first start takes a moment while Godot imports everything.

## The levels

### 1. The Unlit House
Somebody put out all the lights. Get a flame to the end of each wing and light the Great Candle.

| | |
|---|---|
| ![The great hall](docs/pictures/hall.jpg) | ![The candle puzzle in the drawing room](docs/pictures/candles.jpg) |

### 2. The Match Works
Where matches come from. Saws, presses, conveyor belts and hot air, and three burners to light.

| | |
|---|---|
| ![The saw line](docs/pictures/saws.jpg) | ![The engine hall](docs/pictures/engine.jpg) |

### 3. The Night Train
From the last wagon to the engine: over the roof, through the dining car, along the outside. Then he takes the train to the city.

| | |
|---|---|
| ![The dining car](docs/pictures/dining.jpg) | ![Riding the coal cars](docs/pictures/coalcar.jpg) |

### 4. The City
Rooftops first, then down into the streets. He has the grapple now. Every part of town is drawn in its own style.

| | |
|---|---|
| ![Paper rooftops](docs/pictures/paper.jpg) | ![Comic book streets](docs/pictures/comic.jpg) |
| ![The canal, like a woodblock print](docs/pictures/canal.jpg) | ![The toy theater](docs/pictures/theater.jpg) |
| ![The gas works, in pale ink](docs/pictures/gas.jpg) | ![The clock tower, in gold ink](docs/pictures/tower.jpg) |

## The bosses

| The Snuffer | The Foreman | The Conductor |
|---|---|---|
| ![The Snuffer](docs/pictures/snuffer.jpg) | ![The Foreman](docs/pictures/foreman.jpg) | ![The Conductor](docs/pictures/conductor.jpg) |
| It puts out every light. | A furnace that crawls. | Nobody rides for free. |

## Who's in the way

| Wax Drip | Moth | Sponge |
|---|---|---|
| ![Wax Drip](docs/pictures/wax_drip.jpg) | ![Moth](docs/pictures/moth.jpg) | ![Sponge](docs/pictures/sponge.jpg) |
| Slow, but it tears a lump off its own head and throws it. | Comes for your flame. The bigger it is, the more of them. | Soaked. Put it down before it puts you out. |

After the second boss, all three of them evolve.

## Fighting

![A fight in the match factory](docs/pictures/fight.gif)

Combos (L = attack, R = heavy). Press the next button within about 0.4 seconds.

| Where | Input | Move | What it does |
|---|---|---|---|
| Ground | L L L | Lunge | Jab, slash, long thrust |
| Ground | L L R | Down strike | Leap and drive the needle into the floor, shockwave |
| Ground | L R | Rising hook | Launches the enemy, you go up with it |
| Ground | R | Pierce | Dash straight through; nothing can hit you |
| Ground | R R | Backstitch | Pierce back through what you just passed |
| Ground | R R L | Pinwheel | Double spin, big knockback all around |
| Air | L L | Uppercut | Slash, then launch higher |
| Air | L L R | Meteor | Spike the enemy into the floor, huge shockwave |
| Air | R | Plunge | Dive straight down; works after a single L too |

**On a launched enemy** (Rising hook and Uppercut launch them). Hits keep you both floating, and give back your
air combo, double jump and dash.

| Input | Move | What it does |
|---|---|---|
| L L L | Running stitch | Five fast stabs |
| L L L L | Bobbin spin | Spin that hits everything around you |
| L R | Thread through | Dash straight through the enemy in mid-air |
| L R R | Loop back | Dash back through |
| L R L | Bobbin spin | Spin right after threading through |
| ...then R | Meteor | Spike it into the floor |

Dash away at the last moment and the world slows down. The whole list is also in the pause menu, under Moves.

## The pause menu
A burning match swings across the screen, and everything goes dark behind it. The matchbox flies in, its drawer bangs open, and every option is a match. The loose ones really fall out, and you can push them around with the mouse.

![Pausing the game](docs/pictures/pause.gif)

| | |
|---|---|
| ![The pause menu](docs/pictures/pause.jpg) | ![The settings, on the front of the box](docs/pictures/settings.jpg) |

## Controls
| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move / look | WASD / mouse | left / right stick |
| Jump, double jump, wall jump | Space | A |
| Dash (one per airtime) | Shift | B or RB |
| Lock on / off (flick the mouse or stick sideways to switch) | Q or middle click | Right stick click |
| Attack (L) | Left click or J | X |
| Heavy (R) | Right click or K | Y |
| Change weapon (once he has two) | F or mouse wheel | LT |
| Swing, pull (grapple in hand, hold it) | Left click | X |
| Fly to it, up onto a roof (grapple in hand) | Right click | Y |
| Grapple right away, whatever is in his hand | C or a side button on the mouse | RT |
| Test arena: set the flame to Ember / Flame / Blaze | 1 / 2 / 3 | D-pad left / down / right |
| Test arena: to the surf lane | 4 | D-pad up |
| Back to the last checkpoint (in the test arena: enemies back) | R | Back |
| Talk, look, work a lever, dial, bell or tile | E | LB |
| Skip a cutscene | Hold E | Hold LB |
| Test arena: back to the start | T | |
| Pause | Esc or P | Start |

These are the starting buttons. All but the arena ones can be changed in the pause menu, under Settings, Buttons.

## Testing
These only work when the game runs from Godot. A finished, exported game doesn't have them (`scripts/test_tools.gd`).

| Key | What it does |
|---|---|
| N | On to the next checkpoint. In a cutscene it skips it, in a boss fight it beats him, at the end of a level it goes to the next one. Pressing only N takes you through the whole game |
| B | Back one checkpoint, with its puzzles unsolved again |
| H | No damage, on and off |

The pause menu has every checkpoint of the level under **Jump to**. Jumping ahead lights the lamps you skipped, so the last door opens.

## How it's made
Made in Godot 4.7, with the models built in Blender. How every level, enemy, boss, puzzle piece and menu works, and which number to change for what, is in **[docs/how_it_works.md](docs/how_it_works.md)**. The puzzle answers are in there too.

| Folder | What's in it |
|---|---|
| `scenes/` | The levels, the player, the enemies |
| `scripts/` | All the code. `scripts/level/` are the pieces levels are built from, `scripts/ui/` the menus |
| `models/` | Models and their textures. The Blender files are in `models/source/` |
| `shaders/` | The ink lines, the flat colors, the fire |
| `dialogue/` | Everything anybody says, as plain text |
| `sfx/`, `music/` | Sounds and music. Replace any file with your own, same name |
| `docs/` | This page's pictures and the long version |

Fonts: Caveat Brush and Vollkorn, both free under the SIL Open Font License (`ui/fonts/`).
