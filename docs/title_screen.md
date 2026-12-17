# Title screen

The game now boots to the title screen (`scenes/ui/title_screen.tscn`). **New Game** fades out and loads Cinder Ward.

![Menu](images/title/title_menu.png)

## What's on it

- **Background:** the Cinder Ward 3D set, seen from across Noodle Street. The camera dollies slowly along the street and back (about 70 seconds each way) while it rains.
- **The Beacon:** a tower behind the skyline with a searchlight that sweeps the clouds. It's a 3D cone with an additive shader (`shaders/beacon_beam.gdshader`), so it stays in place as the camera moves.
- **Foreground (2D):** Renji on a rooftop, drawn as a dark silhouette with a warm rim, using his idle frames. The roof, railing and antenna are placeholder shapes.
- **Logo:** "BEACON" lights up letter by letter like a neon sign, then "HEROES" and "SEASON ONE" fade in. One letter flickers now and then afterwards. Any button skips the intro.
- **Press start**, then the menu: New Game, Continue (greyed out until there is a save system), Options, Quit.
- **Options:** fullscreen, music volume, sound volume. Saved to `user://settings.cfg` by the new `Settings` autoload, which also creates the `Music` and `SFX` audio buses.
- **Button prompts** in the corner switch between keyboard keys and controller buttons depending on what you last pressed.

![Options with controller prompts](images/title/title_options.png)

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Skip intro, press start | Any key | Any button |
| Move | Arrows or W / S | D-pad or left stick |
| Choose | Enter or Space | A |
| Back | Esc | B |
| Change an option | Left / right | D-pad or stick left / right |

## Drop-in hooks for your own assets

Put a file at any of these paths and the title screen uses it instead of the placeholder. No code changes needed.

| File | What it replaces |
|---|---|
| `assets/music/title_theme.ogg` (or `.mp3` / `.wav`) | Title music, looped, on the Music bus |
| `assets/ui/title_logo.png` | The text logo. Drawn centred at native size, so aim for about 320 x 90 px |
| `assets/ui/title_foreground.png` | The rooftop and Renji. A 640 x 360 PNG with a transparent sky |
| `assets/sfx/ui_move.wav`, `ui_accept.wav`, `ui_back.wav` | Menu sounds, on the SFX bus |

Image prompts for the logo and the foreground are in `docs/title_screen_prompts.md`.

## Tests and screenshots

- `godot --headless --path . res://tests/title_screen_test.tscn` checks the intro skip, controller start, menu navigation (Continue is skipped without a save), options, and that New Game loads Cinder Ward. It runs in CI.
- `godot --path . --rendering-driver opengl3 --script res://tools/godot/capture_title.gd -- <out_dir>` saves screenshots.
