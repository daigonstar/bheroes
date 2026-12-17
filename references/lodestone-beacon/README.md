# Lodestone Beacon reference art

**References only. Nothing in this folder ships in Beacon Heroes.** Final assets are custom-made; use these to match the art style and to see what the old animations did.

Copied from [`daigonstar/lodestone`](https://github.com/daigonstar/lodestone) `main` at `9a59df97` on 2026-12-17.

| Folder | What it holds |
|---|---|
| `games/sprites/` | Hero sheets: 7 heroes in 6 outfits each, plus Takeda and Voss |
| `games/sprites/retired-armor/` | Older armor outfits, since removed from Lodestone (copied from an earlier checkout) |
| `games/fighter/` | Fighting game: hero sheets, 5 skin sets, stages, GIF previews, art prompts |
| `games/streets/` | Beat 'em up: enemies, bosses, props, backgrounds, art prompts |
| `games/brawl/`, `games/bomber/`, `games/cards/` | Art for the other three games |
| `games/portraits/`, `games/menu/`, `games/cosmetics/` | Portraits, menu and HUD art, profile frames, music discs, effect icons |
| `games/bgm/` | 17 music tracks (mp3, about 48 minutes) |
| `server-portraits/` | Second set of hero portraits, used by the Beacon server |
| `story/` | Season 1 episode text, illustrations and their prompts |
| `frame-data/` | Frame rectangles taken out of the game code, as JSON |

[`inventory.csv`](inventory.csv) lists every file with its size, frame count, frame rate and length where known.

## Why the old animation looks choppy

Each game redraws at display rate, but the sheets have few poses and swap them slowly.

| Set | Idle | Walk | Attacks |
|---|---|---|---|
| Heroes (`games/sprites/`) | 4 frames at 5.6 fps | 6 frames at about 8 to 9 fps (Streets, Brawl, Bomber) | 3 to 5 frames |
| Fighter data (`games/fighter/sprites/`) | 4 at 6 fps | 6 at 10 fps | 2 to 5 at 6 to 10 fps |
| Streets enemies | 1 (no idle animation) | 5 to 7 drawn, at 7.5 fps | 2 to 5 frames |
| Bombs | fuse loop at 4.5 fps | | 3 or 4 blast frames |

- Most Streets enemies play only the last 3 walk frames, back and forth, even when 5 or 6 are drawn. Only the four redesigned bosses (bruiser, shinobi, choir, pyro) and the hazmat enemy use more.
- `fighter.js` draws from the hero sheets in `games/sprites/`, so the rates in the `fighter/sprites/*_frames.json` files describe the previews, not the speed in play.
- `games/fighter/sprites/renji_walk.png` is an 8-frame walk trial.

Hero sheet rows, top to bottom: idle and walk, light, heavy, special, jump, hurt and block, air, sweep, second special, super, victory. Each frame in `frame-data/` is `[x, y, width, height, foot anchor x]`.

## Not here

- Sound effects: Beacon makes them in code (`sfx.js`), so there are no audio files.
- The raw, full-size hero sheets, which have never been published.
- Game code, apart from the frame data.
