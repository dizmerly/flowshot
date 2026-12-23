# Flowshot

A fast single-player FPS for people who already have good aim: Quake-style movement, surfing, grappling and rocket jumping through a low-poly neighborhood you smash for points. Godot 4.8, GDScript. Current state: grey-box prototype.

**New here? See the [picture guide](documentation.md).**

Open `project.godot` in Godot 4.8. **F5** plays the demo city, **F6** plays whichever map is open.

**Controls:** WASD move, Shift sprint, Space jump (hold to bunny hop, press in air to double jump or wall jump), Ctrl or C slide, left mouse fire, E or right mouse grapple (hold), R reset run, T jump to the surf ramps (demo and movement gym), F1 tuning panel, F2 hide the text, Esc free mouse. Change them in Project Settings > Input Map.

## Where things are

| Folder | What's in it |
| --- | --- |
| `maps/` | Playable maps. `demo` (city loop), `sample_street` (suburb), `movement_gym` (surf course and obstacles), `map_template` (copy this to start a new map) |
| `buildings/houses/` | Premade houses: cottage, two-storey, townhouse, ranch |
| `buildings/city/`, `buildings/floors/` | City buildings, and the floors they are stacked from |
| `buildings/lots/` | A house with its driveway, car, mailbox, trash can and fence, 20 m wide |
| `buildings/parts/` | Windows, doors and stairs that cut their own hole, and glass panes for city floors |
| `props/breakable/`, `props/solid/` | Cars, trash cans, mailboxes, hydrants, air conditioners, lamp lights / street lamps, fences, sheds, water tower, fire escape |
| `map_pieces/` | Road segments, road curves, driveway, road hump, skybridge, launch ramp, surf ramp, lap gate, target marker, lighting |
| `player/`, `weapons/`, `ui/`, `game/` | Player and movement, rocket launcher, HUD and tuning panel, scoring, lap and target rules |
| `art/materials/`, `art/low_poly/` | Shared colors, and the mesh shapes all models are made of |
| `tests/` | Automated checks |

## Building a map

1. Duplicate `maps/map_template.tscn` and open the copy.
2. Drag lots, houses, props and road segments from the FileSystem dock into the 3D view. Turn on grid snap (Y). Lots are 20 m wide, and fronts face +Z (the blue arrow). For a road that joins itself up, see [Shaping the street](documentation.md#shaping-the-street).
3. Press F6. Anything breakable scores by itself, with no wiring.

## Common edits

- **Change every window (or car, or trash can):** edit its scene once and all copies update.
- **Add a window to a house:** open the house, drag `window.tscn` onto its `Shell` node and slide it into a wall.
- **New house or prop:** duplicate the closest scene and change it. Give breakable props the `breakable.gd` script and set `points`.
- **Colors:** edit a file in `art/materials/`. Orange (`breakable.tres`) always means breakable.
- **Movement and weapon feel:** select the root of `player.tscn` or `rocket_launcher.tscn` and use the Inspector, or press F1 in game. Any `@export_range` value on them shows up in F1 by itself.
- **Models:** click a part and edit its mesh numbers. Every object stays low poly, so use the `LowPoly...` meshes.

## Tests

```
for t in movement surf weapon map clip destruction window street city target fuzz; do godot --headless --path . --fixed-fps 120 -s res://tests/${t}_test.gd; done
```
