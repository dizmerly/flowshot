# Flowshot

Built for former players of fast paced first person shooters. The goal is to make a game that is fast paced enough and difficult enough for people with good aim that it makes it fun enough to play even though that it is a single player game. 4.8 (GDScript). Current state: grey-box movement prototype.

Run: open `project.godot` in Godot 4.8 and press F5.

Controls: WASD move, Shift sprint, Space jump (hold to bunny hop, press in air to double jump or wall jump), Ctrl or C slide, E or right mouse grapple (hold), left mouse fire rocket (hold), R reset run, T jump to the surf course, F1 tuning panel, Esc free mouse.

Style: every object is low poly with flat-shaded facets (build them with `low_poly.gd`). Orange means breakable. The launcher is built from the director's sketch in `Launcher.build_model()`. The rocket is still a placeholder, in `Rocket.build_model()`.

Self-tests:

```
godot --headless --path . -s res://tests/movement_test.gd
godot --headless --path . --fixed-fps 120 -s res://tests/surf_test.gd
godot --headless --path . --fixed-fps 120 -s res://tests/weapon_test.gd
```
