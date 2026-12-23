# City Centre art that's finished

Kept so you can change a piece later. What's still missing is in [centre_art_prompts.md](centre_art_prompts.md), and so is the Style block that goes at the top of each character prompt.

---

## Director Shirane (`clinic_director`, 76 px, boss): done

Robb drew all four on 23 December 2026, and they are in the fight. To change one, save it over the sheet of the same name in `art_source/enemies/clinic_director/originals/`, then run `python3 tools/clean_director_sheets.py` and `python3 tools/pack_hero_sheets.py art_source/enemies/clinic_director/manifest.json`.

```text
CHARACTER: Director Shirane, who runs a private clinic and sincerely believes in it. A tall woman in her fifties, upright and tidy, silver-black hair pinned in a flat, exact bun, tired kind eyes, no smile. A spotless floor-length white medical coat over a slim, pale grey powered brace that covers the legs, spine and right arm, with thin violet light lines running along it. In the right hand a long white stun baton with a violet tip; on the left forearm a folded, see-through hexagonal shield projector. Nothing about her is dirty or torn. Accent colour: violet (brace lines, baton tip, shield).
```

**Sheet 1** (`clinic_director_01.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (23 sprites), left to right:
Row 1 - idle, looping (6): standing straight, baton held low behind the back like a ward sister on her rounds, slow breathing.
Row 2 - walk, looping (8): unhurried, even walk, coat hem swaying.
Row 3 - guard, looping (4): left forearm raised, small shield projector lit.
Row 4 - baton_1 (5): 1 baton drawn back level with the shoulder (anticipation), 2-3 one short, exact horizontal strike, 4-5 baton returned to her side.
```

**Sheet 2** (`clinic_director_02.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (27 sprites), left to right:
Row 1 - baton_3 (7): 1 baton low behind the hip, knees bent (anticipation), 2-4 a rising two-handed strike with a thin violet arc, 5-7 straightens her coat as she recovers.
Row 2 - shield_bash (6): 1 crouched, forearm shield up in front of her (anticipation), 2-4 a long gliding rush behind the shield, coat streaming, 5-6 stops upright.
Row 3 - shock_slam (8): 1-2 baton raised overhead in both hands, tip bright (anticipation, very clear), 3-4 driven straight down into the floor, 5-8 kneeling, then rising.
Row 4 - sidearm (6): 1 right arm brace opens at the wrist (anticipation), 2-5 arm level, three small needle-thin shots with tiny recoil, 6 arm lowers.
```

**Sheet 3** (`clinic_director_03.png`)
```text
EXACT LAYOUT: 1 HORIZONTAL ROW (8 sprites), left to right:
Row 1 - overcharge (8): 1-3 she reaches up, takes hold of a hanging violet cable and sets it into the socket at the back of her own neck, calm, eyes open; 4-6 head tips back, brace lines flare bright violet, coat lifts; 7-8 stands straight again, eyes violet.
```

**Sheet 4** (`clinic_director_04_reactions.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (14 sprites), left to right:
Row 1 - hurt (2): struck in the side, then a hunched flinch.
Row 2 - stagger, looping (5): down on one knee, shield flickering out, one hand on the floor.
Row 3 - launched, looping (2): knocked into the air, coat open, limbs loose.
Row 4 - ko (5): sinks to her knees, baton rolls from her hand, sits back against nothing with her head down, still breathing. She is beaten, not dead.
```

---

## Sheets 1 to 4: screens, shopfronts, props and gardens (done)

Robb painted all four on 23 December 2026. They are `screens_sheet.png`, `shopfronts_sheet.png`, `props_sheet.png` and `gardens_sheet.png` in `art_source/tilesets/centre/`, and `tools/slice_centre_props.py` cuts them up. What it changes on the way:

- The words on the screens are added by the script, in the game's own fonts.
- Voss's hair is darkened to charcoal streaked with silver, to match his portrait in `references/lodestone-beacon/games/portraits/voss.png`.
- The ground line under the shopfronts is cut off, and so is the red brick behind the posters.
- The clinic doors are saved twice: `clinic_doors`, and `glass_doors` without the crosses, for the arcade and the gardens.
- The reception desk is one end of the painted desk and its mirror image, without the room behind it.

To change a piece, repaint it on its sheet and run `python3 tools/slice_centre_props.py` (needs `pip install pillow numpy scipy`). If you change a piece's size in that script, rebuild the 3D too: [the ward's guide](dev/city-centre.md) says how.

## Sheet 5: surfaces (done)

Painted and in the game since 23 December. The sheet is
`art_source/tilesets/centre/surfaces_sheet.png`, sliced by
`tools/slice_centre_surfaces.py`. To change one, repaint it on the sheet and run
the script again. If a tile looks too bright under the lamps, lower its level in
the script.

| File | Pixels |
|---|---|
| `tower_blue.png` | 96 x 108 |
| `tower_violet.png` | 96 x 108 |
| `tower_white.png` | 128 x 108 |
| `pale_stone.png` | 96 x 64 |
| `light_paving.png` | 64 x 64 |
| `wet_road.png` | 128 x 96 |
| `clinic_tile.png` | 64 x 64 |
| `clinic_floor.png` | 64 x 32 |
| `ward_panel.png` | 64 x 64 |
| `loom_weave.png` | 96 x 96 |
| `back_brick.png` | 64 x 48 |
| `station_tile.png` | 64 x 64 |

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for a rich cyberpunk city centre and a private clinic (PlayStation 1 / Sega Saturn era). Flat, straight-on views, evenly lit, no perspective, no cast light, no text. One consistent chunky pixel size, hard edges, clean and well kept, never rusty. Every tile repeats seamlessly on all four edges.

EXACT LAYOUT: 3 ROWS of 4 tiles with clear transparent gaps:
Row 1: blue glass tower wall with lit and dark office windows (tower_blue); the same in violet glass (tower_violet); white-framed tower wall with a band of windows (tower_white); smooth pale stone panels (pale_stone).
Row 2: light square paving (light_paving); wet dark road with neon reflections (wet_road); white clinic wall tile with fine grey joints (clinic_tile); pale polished clinic floor strips (clinic_floor).
Row 3: dark violet-grey machine room panels (ward_panel); a black wall woven with thin violet glowing threads like a loom (loom_weave); dark blue-violet brick (back_brick); old cream and blue underground station tile with a red line (station_tile).
```
