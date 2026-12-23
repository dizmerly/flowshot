# Flowshot, in pictures

What's in the project, how it fits together, and where to click to change it. Controls and the folder table are in the [README](README.md).

![Rocket hitting a house on the sample street](docs/images/play.jpg)

**Orange means breakable.** Every orange thing pays 100 points, multiplied by your speed: x1 standing still, x2 at 10 m/s, x4 at 30 m/s.

## Maps

| `maps/sample_street.tscn` (F5) | `maps/movement_gym.tscn` |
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
  ST --> MAP
  LA[street lamp] --> ST
  C --> ST
  MAP[your map]
```

**Houses** (`buildings/houses/`): cottage, two-storey, townhouse, ranch. All are hollow, so you can go in through anything you break.

![The four houses](docs/images/houses.jpg)

**Lots** (`buildings/lots/`): a house plus its driveway, car, mailbox, trash can and fence. Each is 20 m wide, so they line up side by side. There is a townhouse lot too.

![Three lots](docs/images/lots.jpg)

**Props** (`props/`): car, trash can and mailbox break. The fence and shed are solid. A street lamp's pole is solid, so you can always grapple it, but its light breaks.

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

To use this in your own map, add a Node3D, attach `map_pieces/street.gd`, and drop road pieces under it.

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
| `street_test` | Curves from 5 to 180 degrees, editing the street, overlapping houses, and full runs from start to finish |
| `fuzz_test` | A bot mashing random buttons for six minutes of game time |
| `movement_test` | The physics maths, including 20,000 random collisions |
| `surf_test`, `weapon_test`, `map_test` | The surf course, weapon and grapple in real situations, and every map loading properly |

Bugs these tests found, now fixed: a lip that blocked the stairs, score popups running off the top of the screen, rockets still flying after a reset, and a lap timer that a frame hitch could throw off.
