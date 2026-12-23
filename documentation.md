# Flowshot, in pictures

What's in the project, how it fits together, and where to click to change it. Controls and the folder table are in the [README](README.md).

![Rocket hitting a target in the demo city](docs/images/play.jpg)

**Orange means breakable.** Every orange thing pays 100 points, multiplied by your speed: x1 standing still, x2 at 10 m/s, x4 at 30 m/s.

## The demo: hit 20 targets in a lap

Press F5. It's a 900 m loop with 20 orange windows. Hit all of them before the finish line. **F2 hides all the text** and **R** starts over.

![A target down the street](docs/images/demo_target.jpg)

- Only a lap with all 20 counts as your best. Miss some and it tells you how many.
- Crossing the start line puts every target back and sets the score to 0.
- Grey things shrug off rockets and pay nothing. You can still run through grey windows.

| To change | Do this |
| --- | --- |
| Which windows are targets | Open `maps/demo.tscn` and drag the pink markers (Target01 to Target20) onto other windows. The nearest one becomes the target when you play |
| How many | Duplicate or delete markers |
| Something other than a window | Put the marker on a car, trash can or lamp light |
| Everything orange again | Click **TargetRun** and untick **Enabled** |

To do the same in your own map, add `game/target_run.tscn` and drop in some `map_pieces/target.tscn`.

![The demo from above](docs/images/demo_map.jpg)

| Try this | Where |
| --- | --- |
| Run straight through a shop, in the front window and out the back | Any big ground-floor window. The backs open onto courtyards |
| Grapple up, then swing | Fire escapes, skybridges, lamp arms |
| Fly in one side of an office and out the other | Upper windows. Skybridges line up with some of them |
| Surf | The long street at the end of the loop: run up the wedge and drop onto the ramps, or press T to start at the top |

![The surf street](docs/images/demo_surf.jpg)

## Maps

| `maps/sample_street.tscn` | `maps/movement_gym.tscn` |
| --- | --- |
| ![Sample street from above](docs/images/sample_street.jpg) | ![Surf course from above](docs/images/surf_course.jpg) |
| 740 m of winding street with 60 houses of three types, street lamps, cars at the curb and in driveways | Fences, humps and the surf course. Press T to jump to the ramps |

To start your own, duplicate `maps/map_template.tscn`, drag pieces in, and press F6.

## Building blocks

Each block is made of smaller ones. Edit a small one and everything that uses it updates.

```mermaid
flowchart LR
  subgraph parts [buildings/parts]
    W[window]
    D[door]
    S[stairs]
  end
  W & D & S --> H[house]
  H --> L[lot]
  C[car] --> L
  M[mailbox] --> L
  T[trash can] --> L
  DR[driveway] --> L
  R[road segment] --> ST[Street]
  RC[road curve] --> ST
  L --> ST
  FL[floor] --> CB[city building]
  P[pane] --> FL
  CB --> ST
  ST --> MAP
  LA[street lamp] --> ST
  C --> ST
  MAP[your map]
```

**Houses** (`buildings/houses/`): cottage, two-storey, townhouse, ranch. All are hollow, so you can go in through anything you break.

![The four houses](docs/images/houses.jpg)

**City buildings** (`buildings/city/`): shop, brownstone, walk-up, loft, office, tower, from 10 to 53 m tall. They are hollow on every floor.

![The six city buildings](docs/images/city.jpg)

Each one is a stack of floors from `buildings/floors/`, and they snap together the same way road does.

| To do this | Do this |
| --- | --- |
| Make a building taller | Open it, click a floor, duplicate it. Everything above moves up |
| Change a floor | Drag another scene from `buildings/floors/` in, then move it up or down the list. The top of the list is the ground floor |
| Move or add a window | Open a floor, slide a pane or drag one in from `buildings/parts/`. The wall opens up around it |
| Change the color | Click the building, set **Wall** |

**Lots** (`buildings/lots/`): a house plus its driveway, car, mailbox, trash can and fence. Each is 20 m wide, so they line up side by side. There is a townhouse lot too.

![Three lots](docs/images/lots.jpg)

**Props** (`props/`): car, trash can and mailbox break. So do the hydrant and air conditioner. The fence, shed, water tower and fire escape are solid. A street lamp's pole is solid, so you can always grapple it, but its light breaks.

![Props](docs/images/props.jpg)

<img src="docs/images/lamp.jpg" alt="Street lamp with a breakable light" width="450">

### Drop-in parts

![Inside the two-storey house](docs/images/inside.jpg)

Drag `window.tscn`, `door.tscn` or `stairs.tscn` onto a house's **Shell** node and move it into place. Windows and doors cut their own hole in the wall. Stairs cut their own hole in the floor above.

## Shaping the street

![A bend in the sample street](docs/images/street_curve.jpg)

Open `maps/sample_street.tscn` and look under **Street** in the Scene dock. Each piece of road starts where the one above it ends, and holds its own houses, lamps and cars.

| To do this | Do this |
| --- | --- |
| Bend a curve more, less, or the other way | Click it, change **Angle** (plus is right, minus is left) and **Radius** |
| Make the street longer | Duplicate a Straight piece (Ctrl+D, or Cmd+D on a Mac). Its houses come with it |
| Add a curve | Drag `map_pieces/road_curve.tscn` onto **Street**, then drag it up or down the list |
| Move a house or car | Drag it, or put it under a different piece |

Everything after the piece you changed moves along with it. Two things you still check yourself: houses can end up overlapping after you re-bend a curve, and **Ground/Grass** may need to be bigger. `street_test` finds both.

To use this in your own map, add a Node3D, attach `map_pieces/chain.gd`, and drop road pieces under it.

## Running through windows

Hit a window at 5 m/s or more and you go straight through, keep your speed and get the points.

```mermaid
flowchart LR
  A[Running at a window] --> B{Fast enough,<br>straight on?}
  B -- no --> C[It stops you]
  B -- yes --> D[Glass breaks just<br>before you touch it]
  D --> E{Do you fit?}
  E -- yes --> F[You're nudged to line up<br>with the hole and fly through]
  E -- no, small window --> G[It breaks,<br>the wall stops you]
```

The speed needed is **Smash Speed** on the player, also in F1. To let any other opening break this way, tick **Smashable** on it. Doors have it off.

## Your weapon

| Sketch | In game |
| --- | --- |
| ![Launcher sketch](docs/images/sketch_launcher.jpg) | ![Launcher, left side](docs/images/launcher_side.jpg) ![Launcher, front left](docs/images/launcher.jpg) ![Launcher, front right](docs/images/launcher_right.jpg) |
| ![Rocket sketch](docs/images/sketch_rocket.jpg) | ![Rocket model](docs/images/rocket.jpg) |

The launcher is asymmetric on purpose: vents on the right, tube on the left, wires down both sides. To swing the vents further round, rotate **Vents** on Z.

Both are in `weapons/rocket_launcher/`. Every piece is a named part under **Model**: click one and edit its numbers in the Inspector.

## What happens when you shoot

```mermaid
flowchart LR
  A[Left mouse] --> B[launcher.gd<br>spawns a rocket]
  B --> C[rocket.gd<br>flies until it hits something]
  C --> D[breakable.gd<br>props in range shatter]
  C --> E[player.gd<br>pushes you: rocket jump]
  C --> F[blast.gd<br>flash]
  D --> G[debris.gd<br>orange chunks]
  D --> H[game.gd<br>works out points]
  H --> I[hud.gd<br>+points and total]
```

Walls stop the blast. A prop on the far side of a wall is safe.

## How surfing works

Godot's built-in movement treats a steep ramp as a wall. It cancels your push into the ramp and lets gravity pile up, so you just fell. The Source engine takes away only the part of your speed that points *into* the ramp, and the rest carries on along it. `_air_move` in `player/player.gd` now does the same.

| One second after dropping onto the first ramp | Before | Now |
| --- | --- | --- |
| Falling speed | 20 m/s | 0.8 m/s |
| Forward speed | 14 m/s, not growing | 16 m/s and climbing |
| Full course | fell off the first ramp | all four ramps, 11 to 34 m/s |

## How the grapple works

```mermaid
flowchart LR
  A[Hook lands] --> B[Rope always shortens<br>at least 6 m/s, even against gravity]
  B --> C[Sideways speed is kept,<br>so you swing and rise]
  C --> D[3 m from the hook:<br>lets go, you keep your speed]
```

It also lets go if you jump, release the button, or the thing you hooked gets destroyed.

## Changing the feel

| To change | Go to |
| --- | --- |
| Speed, jumps, air control, window smashing, grapple | `player/player.tscn`, root node, Inspector |
| Fire rate, rocket speed, blast size, rocket jump | `weapons/rocket_launcher/rocket_launcher.tscn`, root node |
| How much speed pays | `ui/hud.tscn`, Speed Bonus |
| Points for one kind of prop | that prop's scene, Points |
| Colors | `art/materials/` |
| Controls | Project Settings > Input Map |

F1 changes the first three while you play. **Save** there keeps your values for next time, and they win over the Inspector until you press Defaults and Save.

## Tests

| Test | What it tries to break |
| --- | --- |
| `clip_test` | Getting through or stuck in walls, corners, floors, ceilings, ramps, houses and stairs at up to 200 m/s |
| `destruction_test` | Rockets, splash, 30 breaks at once, resets, laps, saved settings |
| `window_test` | Going through windows at angles, off-center, falling, from inside, at 200 m/s, and what must not break |
| `street_test` | Every road joint in both streets, curves from 5 to 180 degrees, overlapping buildings, full laps, and the surf line |
| `target_test` | A bot that runs whole laps and has to hit all 20 targets, plus missed laps, resets and grey windows |
| `city_test` | Editing floors, every window fitting its hole, running and flying through buildings, walls at 200 m/s, roofs, and the cost of an explosion |
| `fuzz_test` | A bot mashing random buttons for nine minutes of game time |
| `movement_test` | The physics maths, including 20,000 random collisions |
| `surf_test`, `weapon_test`, `map_test` | The surf course, weapon and grapple in real situations, and every map loading properly |

Bugs these tests found, now fixed: a lip that blocked the stairs, score popups running off the top of the screen, rockets still flying after a reset, a lap timer that a frame hitch could throw off, an explosion that froze the game for 20 ms in a big map, and window frames that caught you while sliding along a wall.
