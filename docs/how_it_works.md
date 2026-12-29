# How Matchstick works
Everything about how the game is built and how to change it. The short version, with pictures, is in the [README](../README.md).

- [House rules](#house-rules) · [Dodging](#dodging-and-running-out-of-breath) · [The Grapple](#the-grapple) · [The pause menu](#the-pause-menu)
- [Level 1](#level-1-the-unlit-house) · [Level 2](#level-2-the-match-works) · [Level 3](#level-3-the-night-train) · [Level 4](#level-4-the-city)
- [The look of each level](#the-house) · [Tuning](#tuning) · [Art](#art) · [UI and dialogue](#ui-and-dialogue)
- [The Foreman](#the-foreman-level-2-boss) · [The Conductor](#the-conductor-level-3-boss) · [Cutscenes](#cutscenes)

**Answers to the puzzles are in here too**, under each level.

## House rules
- 3 landed hits grow the flame one size. Any enemy hit drops one size.
- Moth at normal Flame hovers and dives occasionally. At Blaze it calls 4 small moths.
- Sponge burns for a shorter time than the others (it's wet). Hard hits (lunge, uppercut) knock it
  tumbling; it bounces off floors and walls, and can't douse you until it lands upright.
- Every hit also burns a piece off his health match. At zero he's burnt out and goes back to the last checkpoint.
- In the test arena dead enemies return after 6 seconds, or right away with R.

## Dodging and running out of breath
- **Dash as something hits you** (or get out from under it in time) and it misses: the world slows down for half a second. Jumping a boss's shockwave counts too. `dodge_time`, `dodge_slow` and `dodge_seconds` on the Player.
- A dash doesn't get you through machines: presses, blades, stoves, barrels, signals and sliding luggage.
- **Spamming heavy attacks takes his breath.** He has five in him (the puffs under the health match). Use them all in a row and he stops, bends over and pants. Leave it for a second, or mix in light attacks, and it comes back. A heavy that ends a combo (L L R, L R) is free. `breath_max`, `breath_back` and `tired_time` on the Player.

## The Grapple
An iron hook, a long rope and a winch.

| What | How |
|---|---|
| Swing | Jump and hold attack. Let go on the way up. Any wall in the city will do, and he finds a good spot by himself. Gold rings are the best ones |
| On the rope | Dash gives him a kick, jump throws him off upward. Letting go gives the double jump and the dash back |
| Fly to it | Heavy. At a wall that's up and over the edge, 13 meters above where the hook bites |
| Pull | Hold attack on anything with a red ring: handles, ropes, lamps, bridges |
| Enemies | Attack drags them over and pops them up, with the needle already drawn. Heavy flies him into them. The big ones don't come, so he goes |
| On a cart or barge | Hook a gold ring ahead and hold: it comes along |

Steel (the plain blue stuff) doesn't take a hook. He gets it at the end of level 3 and keeps it (`user://progress.cfg`). In levels 1 to 3 it only catches enemies. The test arena has a yard for it, to the right of the start.
With it in his hand, R does nothing.

- **Numbers** (reach, swing speed, winch, release): the top of `scripts/grapple.gd`.
- **Model:** `models/grapple.glb`, editable in `models/source/grapple.blend`. Drum, Hook and Muzzle are separate parts, keep their names. Its colors are `models/textures/palette_gun.png`.
- **How he gets it:** `scripts/gun_scene.gd`. `reward` on a level's root node switches it on. When there's a boss to drop it: `await GunScene.play(level, where_it_fell)`.
- **Swinging from walls in a level of yours:** turn on `hook_anywhere` on its root node. Steel on a block (`steel`) keeps the hook out, and a `RingsOnly` box does it for a whole room.
- **The old pistol** is in `old_pistol/`, script, model and picture. Nothing uses it.

Enemies get heavier the longer you juggle and drop after `juggle_limit` air hits (on each enemy, 26 by default).
An enemy that runs out of health in the air bursts within `burst_delay` (0.3 seconds), however much you hit it.

Long route: L R (up), L L L L R.

- **Dash jump:** jump during a dash to keep the dash speed.
- **Surf:** land on a ramp or half-pipe and you ride by yourself. A/D carve up and down, W goes faster, S rides back,
  Shift bursts, Space launches. Go over the edge of a half-pipe and you fly up and drop back in.
- **Air strafe:** when moving fast, steer gradually to keep your speed.

## The pause menu
A burning match swings across the screen and the game goes dark behind it. A matchbox comes flying after it, stops, and its drawer keeps going until it bangs into the end. Every option is a match in that drawer.

- **What's in it:** `scripts/ui/pause_menu.gd`. The pages, the words, what each option does. A new option is one more line in `rows` in `_build()`; the drawer makes room by itself.
- **The box:** `scripts/ui/match_box.gd`. A small 3D scene of its own over the game.
  - `SWING`, `PIVOT`, `RADIUS`, `WIDE`: the match that swings across.
  - `AWAY` and `NEAR`: where the box hangs, how crooked and how big, before and after you go into a page.
  - `_move()`: the springs. In every `_pull(...)` the second to last number is how stiff, the last how much it wobbles (lower wobbles more).
  - `_spill()`: what flies out when the drawer hits its end.
  - `WOOD` and `TIP`: the colors of the matches, from dark to lit. The box itself is painted in `_build()`.
- **The loose matches:** `scripts/ui/loose_matches.gd`. Godot's physics stands still while the game is paused, so they have their own: `PULL` is gravity, `BOUNCE` how much they bounce. The mouse pushes them around.
- **The words on the matches:** `scripts/ui/match_list.gd`. **The print on the box:** `scripts/ui/box_face.gd` and `_build_print()` in the pause menu.
- **Light:** `shaders/pause_dark.gdshader` is the game behind it, `box_toon.gdshader` the box, `box_light.gdshader` the front of it. All three get dark in rings around the match you're on.
- **Sounds:** `match_strike`, `box_open`, `box_shut` and `match_tick` in `sfx/`.
- Settings are remembered in `user://settings.cfg`. **Graphics:** full screen only does something when the game runs in its own window, not inside the editor. **Sound:** 80 is how the game was mixed. Pulling the controller out pauses the game.

## Level 1: The Unlit House
`scenes/level_01.tscn`. An entrance hall teaches the basics, then the Great Hall opens into three wings you can do in
any order. Light the flame at the end of each wing and the climb up the Great Candle appears.

**Solutions**
- Entrance: light the candle. Jump and swing at the rope. Dash the orange strip, then hit the wax wall.
- Drawing room: light gold, blue, red, white. Then hit the 2nd and 4th candle of the row. Then light the short candle and run.
- Washroom: take a flame from the red strip and cross while each waterfall is off. Lure the Sponge onto the pink plate.
  Light the ferry candle and ride across.
- Attic: wall jump up. Stand in the basin to go dark, then walk through the moths. Beat everything. Light the three candles
  within 14 seconds. Surf home, and carve over the orange strips for speed.

The three wing flames have to burn before the Great Candle will catch (`locked_until` on `Hall/Goal`). The candle is too slick to climb,
and a drape and a shower curtain close off the far side of both water crossings until their own candle is lit. `slippery` on any block or mover turns wall jumps off.

**Health:** the match under the flame meter. `max_health` is on the player. Hits still shrink the flame, and also burn off a piece of the match
(heavy boss attacks burn off two). Finishing an enemy or knocking the boss down gives one back, a new checkpoint fills it up.
At zero you get the "Burnt out" screen (`scripts/ui/death_screen.gd`) and go back to the last checkpoint, or straight into a fresh boss fight.

**Music:** `music/unlit_house.ogg`, set on the level's `music`. `music_volume` is right under it.

### The Snuffer
Lighting the Great Candle wakes the boss. `_fly_in` is its lap of the hall with the camera behind it. Its cutscene and the ending are in `scripts/level/level.gd` (`_boss_arrives`, `_boss_beaten`).
- `scenes/snuffer.tscn`: health (`max_hp`) and `poise`, the damage it takes before it falls over. It takes extra damage while it's down.
- `scripts/snuffer.gd`: what each attack does. `_choose` decides which ones it uses at which distance. Below half health it speeds up and learns the spin.
- `scripts/snuffer_poses.gd`: every pose and animation, as lists of [time, pose].
- Slash its thrown feathers to send them back. Get it to dive into the candle or a wall and it knocks itself out. Jump over the slam rings.
- Model source: `models/source/snuffer.blend`.

## Level 2: The Match Works
`scenes/level_02.tscn`, reached through `scenes/smoke_break.tscn`.
First half: yard, saw line, dip hall, tower, press line, chute, boiler room. Lighting the furnace opens the way through it.
Second half: the engine hall and its three wings, in any order (splint room, steam shaft, sorting floor). Each has a burner.
All three burners start the lift, up to the last line and the Foreman's floor, where he comes through the wall.

Eight golden matches are hidden around the level. Each gives one more health until the level ends.

New pieces in `scripts/level/`:
- `conveyor.gd`: carries you along its -Z. `reversed_by` flips it with a switch.
- `press.gd`: slams down, 2 damage. `offset` staggers a row of them.
- `saw_blade.gd`: slides along `travel`, 1 damage.
- `vent.gd`: hot air that lifts you, always on or timed.
- `tip_vat.gd`: red tip mix that blows you upward at full Blaze.
- `fuse.gd`: light one end, a spark runs to the other. Running water stops it.
- `big_wheel.gd`: turning wheel with level platforms.
- `fuse_board.gd`: floor tiles you turn by swinging on them. `rows` is the layout (I straight, L corner, lower case = bolted), `turns` how each one starts.
- `valve.gd`: a wheel to hit. `seconds` makes it turn itself off, `linked` keeps valves in step. Vents and doors take it as an input.
- `arena_waves.gd`: locks you in and sends enemies in `waves`. `time_limit` puts it on a clock.
- `cracked_wall.gd`: breaks after a few hits. `gold_match.gd`: the reward behind it.

Jumping: one double jump per trip off the ground. Wall kicks chain between walls that face each other, plus one spare kick off the same wall. `wall_grace` and `wall_reach` on the player set how forgiving they are.

### The scene in between
`scripts/smoke_break.gd` runs it, `dialogue/smoke_break.txt` holds the lines. Lines starting with `*` are cues: camera shots
(`wide`, `him`, `stub`, `both`) and what he does (`drag`, `exhale`, `lookup`). `Dialogue.start(file, true)` shows any dialogue this way.

### Building your own puzzles
Everything is a normal node under `Intro`, `Hall`, `West`, `Washroom` or `Attic`. Duplicate one, move it, change it in the Inspector.
Or add a StaticBody3D or Node3D and drop a script from `scripts/level/` on it.
If you change the size of a piece and it looks the same, save and reopen the scene (plain blocks update right away).

| Script | What it is |
|---|---|
| `block.gd` | Plain block: size, color. `blocked_above` stops players from getting over it |
| `candle.gd` | Light it by hitting it. `burn_time` makes it go out, `needs_flame` 2 needs Blaze |
| `candle_puzzle.gd` | Groups candles: all lit, in the right order, or neighbors toggle |
| `rope.gd`, `plate.gd`, `enemy_gate.gd` | Burn it, weigh it down with a Sponge, beat these enemies |
| `mover.gd` | Door, lift or moving platform |
| `light_block.gd` | Block that is only solid while something is lit |
| `striker.gd` | Strip that raises your flame when you dash over it |
| `water.gd`, `waterfall.gd` | Puts you out. Deep water also sends you to the checkpoint |
| `wax_wall.gd`, `moth_curtain.gd` | Only Blaze gets through / only Ember gets through |
| `surf_pipe.gd` | Half-pipe: length, radius, how far the sides curve. Tilt it to make a slide |
| `boost_strip.gd` | Shoots you forward while surfing |
| `checkpoint.gd` | Where you come back |

To connect things, add the candle, puzzle, rope, plate or gate to the `inputs` list of a door, platform or light block.
It switches on when all of them are on (or any of them, with `any_input`).

## Level 3: The Night Train
`scenes/level_03.tscn`. Pick it on the main menu, or press Next after level 2.

The train stands still and the night moves past it, so floors and jumps behave as usual. That's the `Train` node (`scripts/level/train_ride.gd`): speed, rocking, scenery and the wheel noise.

From back to front: **the roof** (no enemies), **the safe room**, luggage, dining car, kitchen, sleeper, along the outside, the other train, mail, *let the back half go*, cage car, toy car, cellar, cranes, parlor, runaway luggage, the dark car, coal chutes, tender, the engine. After the last fight in the tender, the lever at the back cuts off everything but that one car. The goal is the lever at the very front: he doesn't stop the train, he drives it to the city. 9 golden matches.

The levers, dials, bells and the toy railway are all worked with **E**, so a combo next to them can't set them off (`scripts/level/usable.gd` says how to make your own). Things you light or break are still hit.

### Keeping your balance
- **A / D** throw his weight left and right. **Hold Shift** to get low: slow, but steady. **Space** hops, even straight out of a crouch.
- Lean too far and he slaps down and holds on. Over the edge and he's back at the last checkpoint.
- **Gusts** push hard and blow your flame out unless you're low behind something. **Low signals** (striped bars): get under them.
- How wobbly he is: the numbers at the top of `scripts/balance.gd`. `TOPPLE` is the big one: lower is easier. Wind, gusts and signals are set on each `Walk` node (`scripts/level/roof_walk.gd`).

### New pieces to build with
| Node | What it does |
|---|---|
| `TrackLever` | A lever (E). **After** keeps it stuck until something else is done. With **Leans** on, the whole train leans with it |
| `Trunk` | Slides across the car when its lever flips. **Contrary** goes the other way |
| `Rocker` | Makes the train lean back and forth by itself |
| `BarrelRun` | Barrels that roll to the low side. Slash them or stay high |
| `Bell` + `BellSong` | They play a tune, you play it back (E) |
| `Dial` + `DialLock` | Number wheels (E) and the right code |
| `Thought` | Something he says to himself once a switch is on |
| `EnemyRest` | These enemies stop coming back once a switch is on |
| `HotPlate` | Glows, then flares |
| `Swing` | A crate on a crane |
| `DriveRod` | A platform that goes round and round |
| `PoleRun`, `Sweeper` | Things that whip past the train |
| `Uncoupler` | Rolls parts of the level away for good |
| `Curio` | Something to look at. What he says is a file in `dialogue/train/` |
| `QuietRoom`, `DarkZone` | Muffled music, lights out |

### The opening
`scripts/train_scene.gd`: the bridge, the jump, hanging off the back rail and drawing the needle. The poses are in the table at the top. Turn off **Train Opening** on the level's root node to skip it while you're working.

### The end
`TrainScene.drive()` in the same file. The city is three painted cards, `models/city/*.png`, put up by `scripts/level/city_line.gd`.

## Level 4: The City
`scenes/level_04.tscn`. Pick it on the main menu, or press Next after level 3. He has the grapple here from the start.

### Six episodes
The city is told like an anthology: every part is an episode with its own art style, and they all share one night. No title cards: the old picture melts into the new one as he walks in.

| Episode | Where | Drawn as |
|---|---|---|
| 1 The Last Train In | All the rooftops | Cut paper, lit from behind |
| 2 Don't Walk | Alley, car street, market, moth lane, plaza, square | A cheap printed comic: flat inks, fat lines, neon |
| 3 Low Water | Canal, crane yard, warehouse | A woodblock print |
| 4 After Closing | Dummies, clocks, toy shop | A painted toy theater |
| 5 Mind the Gap | Gas works, points, rocket hall | Pale metal ink on midnight blue |
| 6 The Big Lamp | Clock tower | The same in gold |

Which area is in which style, sky, fog and moonlight: the tables at the top of `scripts/level/city_look.gd`. (`scripts/ui/episode_card.gd` is the old title card. Nothing uses it.) How each style draws: `shaders/city_paper`, `city_print`, `city_wood`, `city_stage` and `city_gold.gdshader`, colors in `shaders/city_palette.gdshaderinc`.

Everything you see is under the node **Look** (one mesh per area, in `models/city/look/`). The blocks are still there for the collision, with **Show Block** off. So moving a block in the editor doesn't move its picture: turn its **Show Block** on again if you want to change something.

Fifteen rooftops, a lift down, a sunken street full of cars, and then the city around the square. From there: the canal (south), the department store (east) and the trains (west). Each of those ends at a street lamp, and so does the way in through the market. Four lamps open the clock tower (north). The goal is the great lamp on top. There's room up there for a boss.

From the lift on you can go anywhere, over the roofs or through the streets. Four golden matches are on high roofs around the square, with guards.
Fall off a roof before the lift and he's back at the last checkpoint. Down in the streets he just lands.

The people in the street (`models/city/folk.png`) aren't solid, they hop out of his way. Crates, pots, tables and street things are: bodies called **Things** and **Crates** in each area.

Long things to pull down: the bridge after the station, the dead chimney, the drawbridge at the end of the car street.

He can clear about 46 m with nothing but jumps and dashes, and much more with attacks in the air. So the gaps are 47 to 66 m, nothing is built in them, and behind every bridge is a gate with the bridge in its **Inputs**: it only opens once the bridge is down. While it's up, a `RingsOnly` zone called **OnlyTheRing** lies over the gap: the hook holds in the red ring there and in nothing else. Once the bridge is down he can swing anywhere again.

### Answers
| Where | Answer |
|---|---|
| Hotel sign | Pull off the E and the L (the other letters are bolted on). Then ride the steam up |
| Big glass roof | 21 panes, one path. Numbers count from the near left corner: (2,1) (3,1) (4,1) (5,1), (5,2) (4,2) (3,2), (3,3) (2,3), (2,2) (1,2), (1,3) (1,4) (1,5), (2,5) (3,5), (3,4) (4,4) (5,4), (5,5) (4,5) |
| Weather vanes | Red once, teal once, yellow twice, purple once |
| Chimneys | Hit handles 2 and 3, only the third stays open |
| Lift | 4 2 5 |
| Scales | The sacks of 1, 4 and 5 |
| Canal lock | Barge all the way in, back gate, water, front gate. Start over: the lever on the quay, or a white ring on the left wall |
| Crane pit | Pull from the far side, left, near, right, far, right, far |
| Warehouse | Blue mirror three pulls. Red one, yellow one |
| Clock shop | +45 four times, +20 twice (3:40) |
| Gas works | Red, blue and yellow, once each |
| Bells | Yellow, red, green, blue, purple. It's on the wall |

### New pieces to build with
| Node | What it does |
|---|---|
| `GrappleRing` | A gold ring to swing from. **Wire** hangs it across a street, **Travel** makes it go to and fro |
| `PullBridge` | Stands on end, comes down toward +Z when he hauls. **Size** is width, thickness, length. **Round Shape** makes it a chimney. The longer it is, the further away you can hook it |
| `PullRing` | A handle on a plate. **Seconds** makes it snap back, **Toggles** flips it with every pull |
| `RingRow`, `DuckGallery` | Several of them: all, in order, or popping up |
| `HangingLoad` | Pull the ring in its rope, it drops. **Must Hit** makes it aim for a spot, **Carries** hangs a keg on it |
| `PowderKeg` | Blows up `CrackedWall`s with **Tough** on, and the next keg |
| `TowCart` | He tows himself along on it |
| `LightBeam`, `LightMirror`, `LightEye` | A beam, a mirror that turns an eighth with every pull, and what it has to reach |
| `CityLamp`, `MothSwarm` | A lamp with a pull chain, and moths that leave for it |
| `CityWires` | The telephone wires high over the square (`Look/SquareWires`). Each of the four lamps has its own line: once it burns, its light runs up the wire to the clock tower. Colors and how thin the wires get far away: `shaders/city_wire.gdshader` |
| `NeonSign`, `WindowWall` | Letters you can pull out, windows that light up. With **Loose** set (00011) only those letters come off, and nobody can get it wrong |
| `RingsOnly` | In here the hook only holds in rings and handles. **Until** ends it: a bridge that's down, say. **Words** is what he's told when he tries a wall anyway |
| `ItemPop` | The picture at the top of the screen when he picks something up (`scripts/ui/item_pop.gd`). For a new item: put its picture in `ui/` and call `get_tree().call_group("hud", "got", "res://ui/my_item.png")` |
| `MatchAura` | The fire around him in the city and around every golden match (`scripts/match_aura.gd`). `MatchAura.put(...)` puts it on anything |
| `Searchlight` | Sweeps. Yank it and it's dark for a while |
| `Turner` | Turns a quarter every time one of its switches flips |
| `OnceFloor` | Panes that hold once. Draw the floor with `#` and `.` |
| `Chimney` + `ChimneyNet` | Lids that flip each other |
| `MarketScales`, `TownClock`, `GasNet` + `GasValve`, `CraneYard` | One puzzle each, all numbers in the Inspector. The crane's crate slides his way, along the pit or across it, whichever is more toward him and free. Arrows show where it would go from where he stands, and it stops on the mark |
| `Mannequin` | Walks while nobody looks, heavy enough for a plate |
| `TrafficLane` | Cars or a tram, stopped by a switch |
| `CanalLock`, `PointsRide`, `RocketLift` | Things to ride. The lock has a list `again`: any switch in it puts the barge, the water and both gates back, and him on the quay |
| `ZipLine` | E: he hops up to the bar and swings under it all the way down. Left and right sway him, Space lets go early. How he swings: `carry()` in `scripts/level/zip_line.gd`. What he does with his arms and legs: `_line_pose()` in `scripts/matchstick_model.gd` |
| `ClearWall` | Invisible. Stops him, not the camera. **Bars** or **Glass** makes it something to see |
| `StandOn` | On when he stands there |

**How he looks on the rope.** One swing, there and back, is a table of ten poses called `SWING` in `scripts/matchstick_model.gd`: long on the way down, knees up through the bottom, a kick on the way up, and the same going back. He keeps looking ahead when he swings back, unless you steer him the other way. Every swing uses the other hand, and letting go picks one of the tricks in `let_go_trick()`.

## The house
Everything you see in level 1 was modeled in Blender. The game still collides with the simple blocks from before; they're
just invisible now (`show_block` on a block brings it back).
- **Editable file:** `models/source/house.blend`, one collection per room or prop. To change one, edit it, select everything in
  its collection, and export glTF Binary over the same file in `models/house/` (Images: None, Vertex Colors on, Apply Modifiers on).
  If you move a wall or floor, move the matching block in Godot too.
- **Props:** drag any `.glb` from `models/house/` into a level. Collision is included. The level's own props are under `PropsHall`,
  `PropsAttic` and so on.
- **Colors:** each `.tres` in `models/house/materials/` is one painted material: shadow, base and light colors, plus a second set for
  patterns. Change it once and it changes everywhere. The `_ink` versions add the outline.
- **Texture and normal maps:** `models/house/textures/`. In the plain ones red is lighter/darker, green picks the second color, blue is ink.
- **How dark it is:** the shader global `house_dark`, 0 (bright) to 1 (nearly night), in Project Settings > Globals > Shader Globals. It starts at 0.85.
- **Morning:** the shader global `house_light` goes from 0 (dusk) to 1 (morning). `level.gd` raises it as you light the wings.

### The evolved three

- **Candelabrute, Lantern Moth, Ironwool:** `scenes/candelabrute.tscn`, `lantern_moth.tscn`, `ironwool.tscn`. Drag one into any level. Health, damage, speed and how often Ironwool spins are in the Inspector. All three stand in the test arena, behind you on the right.
- **How they evolve:** `scripts/evolve_scene.gd` runs after the Foreman. What they say is in `dialogue/evolve.txt` and `dialogue/evolve_end.txt`.
- **The transformation itself:** `scripts/transformation.gd` (`await Transformation.play(parent, "moth")`). Camera shots, colors and the moment each part grows are in the lists at the top. Models are in `models/evolve/`, sound is `sfx/evolve_cue.wav`.
- **New cutscenes:** wait with `await level.tick()` or `await level._pause(seconds)`, never with `get_tree().physics_frame`. That one keeps ticking behind the pause menu.
- **Music:** each level has its own `Music` and `Music Volume` on the root node. Level 1 plays `music/jazz_break.ogg`.

### The Match Works

- **Rooms:** `models/works/room_*.glb`, one per area. They only do the looking good. The solid parts are still the plain blocks in
  `scenes/level_02.tscn`, with **Show Block** turned off. Turn it back on for a block to see where it is.
- **Machines:** presses, saws, valves, doors, shutters, rafts and chutes are in `models/works/` too, and stretch to the size set in the Inspector.
- **Colors:** `models/works/materials/`, same idea as the house: shadow, base and light for each paint. Change one and every wall with that paint changes.
- **Edit a model:** File > Import > glTF in Blender, change it, export over the same file (Images: None, Vertex Colors on).

### The Night Train
- **Cars:** `models/train/`, one model per car, plus an `_out` one for the outside. The solid parts are the plain blocks in `scenes/level_03.tscn`, with **Show Block** turned off.
- **Colors:** `models/train/materials/`. The train goes from teal at the tail to wine and ink at the engine. Change one paint and every car with it changes.
- **How dark it is:** **Dark** on the level's root node (0 is bright, 1 is nearly night). Lamps are the `Lamp` lights inside each car.
- **Trees:** flat drawings, 16 of them on one sheet, `models/train/trees.png` (4 by 4). Paint over it in any image editor. `TREE_DECK` at the top of `scripts/level/train_ride.gd` says how often each one turns up. `shaders/passing_card.gdshader` turns them to face you.
- **The rest of the night outside:** the `land_*` models. How many there are and how close is in `scripts/level/train_ride.gd`. The moon is `shaders/moon.gdshader`.
- **Moving pieces:** trunks, doors, bells, levers, hanging crates, rods and wheels are in `models/train/` too.
- **Editable file:** `models/source/train.blend`, one collection per model.

## Tuning
- Movement: select the Player node in `scenes/player.tscn`; numbers are in the Inspector.
- Surf speed and carving: the "Surf" group on the Player node.
- Camera: select `CameraRig` in `scenes/player.tscn`. `motion` turns all the extra movement up or down (0 = steady),
  `punch_power` is only the zoom punches, and "Surf view" has the ramp camera. With a wall right behind him it swings up and looks down (`ROOMY` at the top of `scripts/camera_rig.gd` is how soon).
- Combo damage, reach, timing, launch: `ATTACKS` table at the top of `scripts/player.gd`.
- Button patterns: `GROUND_COMBOS` and `AIR_COMBOS`, right below it.
- Level: drag or duplicate the blocks under `Level` in `scenes/arena.tscn`.
  Any slope between roughly 47 and 72 degrees can be surfed.
- Sounds: overwrite any file in `sfx/` with your own, same name.
- Music: on each level's root node, under Music. Level 2 plays `music/night_shift.ogg`: 140 BPM, plays from the top once, then jumps from 1:22.29 back to 0:06.86 (44 bars). The jump is `loop_offset` in the Import tab, and the file ends where it jumps.

## Art
- **Models:** `models/*.glb`, made in Blender. The editable file is `models/source/matchstick_characters.blend`.
  To change one: edit it, select that character's objects, export glTF Binary over the same `.glb`
  (Images: None, Shape Keys on). Keep the joint names (ArmR, ForeR, Needle...), the animation uses them.
- **Palette:** every color is one of 32 swatches in `models/textures/palette.png`.
  Columns are ink / shadow / base / light. Repaint it and the character bodies change.
- **Enemy deaths:** each enemy has its own in `scripts/deaths.gd` (wax crown, moth powder, sponge pop), with a second version if it was on fire.
  A new enemy gets a plain puff until you override `_explode()`.
  Effect colors are the constants at the top of `scripts/fx.gd`; arena colors are on the blocks in `arena.tscn`.
- **Faces:** drawn in `models/textures/faces.png`. Rows: Matchstick, Wax Drip, Moth, Sponge.
  Columns: normal, blink, hurt, attack. Paint over it in any image editor.
- **Shading:** `shaders/toon.gdshader` (hue shift, ink hatching) and `toon_outline.gdshader`.
- **On the train roof:** getting low and crawling is `_low_pose` in `scripts/matchstick_model.gd` (`STRIDE` is how far he reaches). `_fit` keeps his feet on the floor, not in it, in every move.
- **Poses:** tables of joint angles in `scripts/matchstick_model.gd`. Starting to run, stopping and the idle fidgets are in `ACTS` at the top,
  written as key poses with times. `fidget_after` and `sit_after` are on the Visual node in `scenes/player.tscn`.
- **Sponge physics:** Sponge node, "Squishy physics" in the Inspector (bounciness, wobble, tumble threshold).

## UI and dialogue
- **HUD:** `scripts/hud.gd`. Flame meter, combo inputs, enemy health bars, talk prompt.
- **Panels:** `scripts/ui/cloth_patch.gd` draws the torn dark shapes. Change the seed for a different one, the colors are at the top.
- **Pause menu:** `scripts/ui/pause_menu.gd` is what's in it, `scripts/ui/match_box.gd` is the matchbox. See [The pause menu](#the-pause-menu).
- **Settings:** `scripts/settings.gd`. `DEFAULTS` at the top is what a new player starts with.
- **Button names in signs and messages:** write `{jump}`, `{dash}`, `{attack}`... and the player sees the button they really use.
- **Pictures:** `ui/*.svg` (flames, matches, needle).
- **Write a conversation:** make a text file in `dialogue/`, one line each: `matchstick attack: You're dripping on my floor.`
  The expression (normal, blink, hurt, attack) is optional. The first speaker stands on the left.
- **Someone to talk to:** drag `scenes/npc_old_wick.tscn` into a level and set its `dialogue` file in the Inspector.
- **From code:** `Dialogue.start("res://dialogue/old_wick.txt")`, then `await Dialogue.finished`.
- **New characters:** add an entry in `scripts/ui/cast.gd` (name, model, portrait camera, voice pitch).
- Fonts: Caveat Brush and Vollkorn, both free under the SIL Open Font License (license files in `ui/fonts`).

## Wax Drip throws
`scripts/wax_drip.gd`: from `throw_from` to `throw_to` meters it rips a lump off its head and throws it (`throws` off turns that off).
`scripts/wax_blob.gd` is the lump. Slash it to send it back. Puddle size and time are at the top of the file.

## The Foreman (level 2 boss)
- `scripts/foreman.gd`: the fight. `LENGTH` is how long each move takes, `_choose` picks them, `_want` holds the poses. Health and size are in `scenes/foreman.tscn`.
- `scripts/foreman_scene.gd`: the entrance, step by step.
- `scripts/slag_blob.gd`, `scripts/slag_puddle.gd`: his lava lumps (slash them back) and burning floor.
- `models/foreman.glb`: one long mesh. `shaders/toon.gdshaderinc` bends it, `shaders/lava.gdshader` is the lava.
At half health the silver shell bursts, he speeds up, and he coughs up a match that fills your health back up (`scripts/level/health_drop.gd`).
You can't walk, dash or pierce into him: `BULK` is his shape, as circles down his back.

## The Conductor (level 3 boss)
He's in the wagon behind the engine. Walk in and the way out shuts. At half health his coat burns off, he goes down on all fours and something that fills you up falls out of his hat. If you die while he's red, you start again with him red.
- `scenes/conductor.tscn`: **Max Hp** (420) is how long he lasts, **Poise** (85) is how much damage puts him on one knee.
- `scripts/conductor.gd`: the fight. `FIRST` and `SECOND` are his moves in each form, `_choose()` picks one by how far away you are, `_behave()` is what each one does and when it hurts.
- `scripts/conductor_moves.gd`: how long every move takes and all its poses.
- `scripts/conductor_scene.gd`: how he comes in, how he changes, how he goes, and starting over.
  - `_arrive()` is the door: three knocks, then `FEET`, `TOP` and `OUT` say how many seconds the camera is on his hooves, up at the antlers, and all the way back. `_dragged()` is how fast the door opens.
  - `_finish()`, `_off()` and `_gone()` are the finishing move: strike anywhere, over the side, off the train.
- `scripts/level/heavy_door.gd`: his door. `slide(0 to 1)`, `rattle(0 to 1)`, `slam_shut()`. **Inputs** open it for good, like any other door.
- `strut` on his body (`conductor_model.gd`) is his walk in scenes: half the length of a step, with his hips, shoulders, arms and neck in it. 0 is the quick walk he fights with.
- Sounds: `deer_stomp1` to `3`, `deer_hoof`, `deer_snort`, `deer_bellow`, `deer_fall`, `door_grind`, `door_bang` and `scrape` in `sfx/`.
- `scripts/level/boss_fight.gd` (`Tender/Fight` in level 3): the room, and the gates that shut.
- What he throws: `ticket_card.gd` and `antler_fire.gd` (both can be slashed back at him), `coal_drop.gd` (coal from the sky), `shock_wave.gd` (the ring you jump over). `floor_mark.gd` is the red ring that shows where something lands.
- `scripts/conductor_model.gd`: his body. `go(pose, delta)` moves him, `STAND` and `BEAST` are his two ways of standing, `set_line(metres)` moves the burning line up him, `set_fire(0 to 1)` lights the antlers.
- `models/conductor.glb`, Blender file in `models/source/conductor.blend`, skin in `shaders/conductor.gdshader`.

| First form | What it does | Way out |
| --- | --- | --- |
| Hole Punch | hammers the ticket punch into the floor, a ring runs out | get out from under it, jump the ring |
| Claw Swipe | there and back | stay out of reach |
| Snap Snap Snap | three lunges in a row | step to the side |
| Tickets | a fan of tickets, twice | slash one and it flies back |
| Stomp | when you hug his legs | jump |
| Whistle | coal falls out of the sky | watch the red rings |

| Red form | What it does | Way out |
| --- | --- | --- |
| The Express | charges the length of the wagon | dash aside, he gets stuck in the wall |
| Pounce | leaps on you | leave the ring before he lands |
| Antler Sweep | both ways, on fire | stay back |
| Antler Fire | nine fireballs | slash them back |
| Fire Breath | sweeps it across | dash through |
| Drum Roll | left fist, right fist, both | jump three rings |
| Back Kick | for anyone behind him | don't stand there |

## The Lineman (level 4 boss, not in the level yet)

He is made of street-lamp posts and landlines, with a porcelain mask that broke once and was mended with gold. His body, his moves and both of his forms are done. The fight comes next.

- `scripts/lineman_model.gd` is his body. Every post is a curve: its ends go where the pose says, its middle hangs on springs and comes after, so nothing on him moves stiffly. `go(pose, delta, speed)` moves him to a pose, `change(0 to 1)` runs him from sad to angry, `ringing` rings his telephone, `twitch` runs current through him, `look` turns his eyes to a spot, `charge` turns all his lamps up or down. He walks by himself: move the node and his feet follow. After putting him somewhere else in one jump, call `settle()`.
- `scripts/lineman_moves.gd` holds every move as poses with times. Sad: `lantern`, `rake`, `lamps`, `sob`, `knees`. Angry: `stab`, `flurry`, `scream`, `flail`, `leap`.
- `scripts/landlines.gd` is the net of wires. `hang(a, b, slack, color)` ties one between two nodes, `weave()` makes the mesh once they all hang, `snap(wire)` cuts one loose. You can use it for any loose cable, not only his.
- `scripts/bolt.gd` draws a bolt of lightning: `Bolt.strike(parent, from, to)`.
- He has three colors: white, gold and red. They are in two small palettes, `models/textures/palette_lineman.png` (his shadows go to violet) and `palette_lineman_wild.png` (they go to crimson). Each row goes from shade to light, and every step is another hue.
- The gold on his mask is painted from `models/textures/lineman_mask.png`, a picture of how far each spot is from a gold line. So the lines stay sharp up close and nothing lies on top of anything.
- Nothing on him can flicker: the light on him is drawn in his shader (`shaders/lineman.gdshader`) instead of coming from the level, and his ink line lies a bit deeper than what it goes round.
- Lamps go out one by one: `lamps["Bell0_"]["alive"] = 0.0` kills that one.

## Cutscenes
Hold **E** to skip one. The rest of the scene is played in one go behind a black screen, so everybody ends up where they should. For that to work, wait with `await level.tick()`, `await level._pause(seconds)` or `await level.done(tween)`, never with `get_tree()`, and tell the HUD when it starts and ends: `$HUD.cutscene(true)`.

## Heavy monsters
`footing` on an enemy is how much damage it takes before a launcher gets it off the ground (Candelabrute 5, Ironwool 9). `juggle_limit` and `float_time` are how long it can be kept up there.

## Signs that light up
**Wing Signs** on a level's root node: the words over each doorway. They get a yellow light and a tick once the flame at the same place in **Wing Flames** is lit.
