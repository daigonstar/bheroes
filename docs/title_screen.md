# Title screen

The game boots to the title screen (`scenes/ui/title_screen.tscn`). **New Game** plays the mission comic, then loads Cinder Ward.

The title and logo appear first. Selecting **New Game** starts a four-panel comic intro about Renji accepting Lantern's mission to intercept an Archon courier in the Line 3 tunnel. It contains no later story reveals and shows Renji alone. Any key/button advances a panel; Esc or controller B skips directly into the game. Panels auto-advance after a short pause. The original panels are composed from the game's sprites and Cinder-Ward textures; regenerate them with `python3 tools/make_intro_panels.py`.

![Menu](images/title/title_menu.png)

## What's on it

- **Background:** the Cinder Ward 3D set, seen from across Noodle Street. The camera dollies slowly along the street and back (about 70 seconds each way) while it rains.
- **The Beacon:** a tower behind the skyline with a searchlight that sweeps the clouds. It's a 3D cone with an additive shader (`shaders/beacon_beam.gdshader`), so it stays in place as the camera moves.
- **Foreground (2D):** Robb's rooftop art with Renji (`assets/ui/title_foreground.png`), drawn 80 px left of centre so he stands clear of the menu. Without that file, a placeholder roof and Renji silhouette are drawn instead.
- **Logo:** Robb's neon logo (`assets/ui/title_logo.png`, 300 x 98) fades in, with the dead "O" tube. Without that file, a text logo is drawn: "BEACON" lights up letter by letter like a neon sign, then "HEROES" and "SEASON ONE" fade in. One letter flickers now and then afterwards. Any button skips the intro.
- **Press start**, then the menu: New Game, Continue (greyed out until there is a save; see [saving](dev/saving.md)), Options, Quit.
- **Options:** fullscreen, music volume, sound volume, and while testing [All wards](dev/hub.md#the-city-map). Saved to `user://settings.cfg` by the new `Settings` autoload, which also creates the `Music` and `SFX` audio buses.
- **Button prompts** in the corner switch between keyboard keys and controller buttons depending on what you last pressed.

![Options with controller prompts](images/title/title_options.png)

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Mission comic next / skip | Any key / Esc | A / B |
| Skip logo intro, press start | Any key | Any button |
| Move | Arrows or W / S | D-pad or left stick |
| Choose | Enter or Space | A |
| Back | Esc | B |
| Change an option | Left / right | D-pad or stick left / right |

## Drop-in hooks for your own assets

Put a file at any of these paths and the title screen uses it instead of the placeholder. No code changes needed.

| File | What it replaces |
|---|---|
| `assets/music/title_theme.ogg` (or `.mp3` / `.wav`) | Title music, looped, on the Music bus (see [dev/music.md](dev/music.md)) |
| `assets/ui/title_logo.png` | The text logo. Drawn centred at native size, so aim for about 320 x 90 px |
| `assets/ui/title_foreground.png` | The rooftop and Renji. A 640 x 360 PNG with a transparent sky |
| `assets/sfx/ui_move.wav`, `ui_accept.wav`, `ui_back.wav` | Menu sounds, on the SFX bus |

Image prompts for the logo and the foreground are in `docs/title_screen_prompts.md`. The full-size originals are in `art_source/title/`; `tools/shrink_title_art.py` has the downscale used (premultiplied box filter, hard alpha, palette quantise).

## Tests and screenshots

- `godot --headless --path . res://tests/title_screen_test.tscn` checks the logo intro, menu navigation (Continue is skipped without a save), options, the New Game mission comic, and Cinder Ward loading. It runs in CI.
- `godot --path . --rendering-driver opengl3 --script res://tools/godot/capture_title.gd -- <out_dir>` saves screenshots.
