# The browser version (itch.io)

The game can be played in a browser. This page is how to make that version and
put it on itch.io.

## Make it

1. The first time only: in Godot, **Editor → Manage Export Templates →
   Download and Install**. The templates must match your Godot version.
2. **Project → Export**, pick **Web (itch.io)**, press **Export Project**, and
   save as `export/web/index.html`. Untick **Export With Debug**, so testers
   don't get the "All wards (test)" option.
3. Zip what's *inside* `export/web`, so `index.html` is at the top of the zip:

   ```
   cd export/web && zip -r ../beacon-heroes-web.zip . -x .gitkeep
   ```

Or do steps 2 and 3 from a terminal in the project folder:

```
godot --headless --path . --export-release "Web (itch.io)"
cd export/web && zip -r ../beacon-heroes-web.zip . -x .gitkeep
```

To try it on your own computer, double-clicking `index.html` won't work;
browsers block it. Run `python3 -m http.server` in `export/web` and open
<http://localhost:8000>.

## Put it on itch.io

On the game's edit page:

- **Kind of project**: HTML.
- Upload the zip and tick **This file will be played in the browser**.
- **Embed options**: Embed in page, 1280 × 720. The picture only grows in whole
  steps of 640 × 360, so other sizes get black bars.
- Tick **Fullscreen button**. Leave **Mobile friendly** off (there are no touch
  controls) and **SharedArrayBuffer support** off (it isn't needed).

To update it, upload the new zip on the same page and delete the old one.
Players keep their saves.

## How it differs from the desktop game

- **Songs load one at a time.** itch.io allows 200 MB per file and the songs are
  more than that together. `addons/web_export` leaves them out of the game file
  and copies them to a `music` folder next to it, and the `Music` autoload
  fetches each one when it's asked for. You don't have to do anything for a new
  song. In a script, `Music.get_ready_for(&"boss_escort")` fetches one early, so
  it starts on time.
- **Saves live in the player's browser.** Clearing the site's data or using
  a private window loses them.
- **Quit is greyed out**, since a browser tab can't close itself.
- itch.io's limits for the whole upload are 500 MB unzipped and 1,000 files.
  Check `du -sh export/web` as the game grows.

The Music and SFX buses are in `default_bus_layout.tres`. Keep them there: buses
made while the game runs have no sound effects in a browser.
