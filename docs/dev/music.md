# Music

Every track in the game is a file in `assets/music/` named after the slot it
fills. Drop a file in and the game plays it; no code to change. A slot with no
file borrows another track (see [Borrowed tracks](#borrowed-tracks)) or is silent, so the game always runs, finished music or not.

The `Music` autoload (`scripts/core/music.gd`) does the rest: it plays one
track at a time on the **Music** bus (so the Music volume in Options works),
crossfades from one track to the next, loops, and keeps playing while the game
is paused.

## The track list

| File name (any of .ogg / .mp3 / .wav) | When it plays | Set in |
|---|---|---|
| `title_theme` | title screen; fades out on New Game | `scenes/ui/title_screen.tscn` → root node → **Music** |
| `cinder_street` | Cinder Ward: Noodle Street (the start) | `Stage/Zones/NoodleStreet` → **Music** |
| `cinder_yard` | Sector 4: Transformer Yard | `Stage/Zones/TransformerYard` |
| `cinder_tunnel` | Transit Tunnel, on through the dark tunnel, Service Shaft and The Quiet Block | `Stage/Zones/CourierLine` |
| `cinder_rooftop` | Tunnel Exit up to the Beacon relay | `Stage/Zones/BeaconRelay` |
| `cinder_lantern_row` | Cinder Ward: Lantern Row | `scenes/levels/cinder_side.tscn` → `Stage/Areas/LanternRow` → **Music** |
| `cinder_dojo` | the old dojo | the same scene, `Stage/Areas/OldDojo` |
| `cinder_stack` | the Cinder Stack | `scenes/areas/cinder_heights.tscn` → `Stage/Areas/CinderStack` → **Music** |
| `cinder_downworks` | the Downworks | the same scene, `Stage/Areas/Downworks` |
| `cinder_kiln_heights` | Kiln Heights | the same scene, `Stage/Areas/KilnHeights` |
| `cinder_dojo_memory` | Renji's memory in the dojo | the same scene, `Quests/Memory` → **Music** |
| `boss_escort` | Archon Escort fight; the zone's track comes back when it ends or resets | `Stage/BossArena` → **Music** |
| `ward7_rooftops` | Ward-7: the rooftops, cranes and slaughterhouse roof, and the crown | `scenes/levels/ward7.tscn` → `Stage/Zones/Rooftops` and `Crown` |
| `ward7_killing_floor` | Ward-7: inside the slaughterhouse | `Stage/Zones/KillingFloor` |
| `ward7_tower` | Ward-7: the climb | `Stage/Zones/RelayTower` |
| `ward7_street` | Ward-7: Tenement Row, the street under the rooftops | `scenes/areas/ward7_tenement_row.tscn` → `Stage/Areas/Row` → **Music** |
| `ward7_yard` | Ward-7: the Freight Canyon | `scenes/areas/ward7_freight_canyon.tscn` → `Stage/Areas/Area` → **Music** |
| `ward7_cold_store` | Ward-7: the Cold Store | `scenes/areas/ward7_cold_store.tscn` → `Stage/Areas/Area` → **Music** |
| `ward7_oath_hall` | Ward-7: the Oath Hall | `scenes/areas/ward7_oath_hall.tscn` → `Stage/Areas/Area` → **Music** |
| `boss_relay_captain` | Relay captain fight | `Stage/BossArena` → **Music** |
| `centre_crossing` | City Centre: the crossing | `scenes/levels/city_centre.tscn` → `Stage/Zones/HikariCrossing` |
| `centre_clinic` | City Centre: the intake bay, lobby and Recovery | `Stage/Zones/IntakeBay` and `Lobby`, and `scenes/areas/centre_recovery.tscn` |
| `centre_heights` | City Centre: the roofs | `Stage/Zones/Heights` |
| `centre_ward_zero` | City Centre: Ward Zero | `Stage/Zones/WardZero` |
| `centre_arcade` | City Centre: the Silver Arcade | `scenes/areas/centre_silver_arcade.tscn` → `Stage/Areas` → **Music** |
| `centre_backstreets` | City Centre: the Back Lanes | `scenes/areas/centre_backstreets.tscn`, the same way |
| `centre_gardens` | City Centre: the Skyline Gardens | `scenes/areas/centre_skyline_gardens.tscn` |
| `centre_underpass` | City Centre: Meridian Station | `scenes/areas/centre_last_platform.tscn` |
| `centre_chiyo` | City Centre: the garden memory and bed twelve | `Stage/Quests/ChiyoMemory` and Recovery's `Bed12` |
| `centre_interchange` | City Centre: the Interchange | `scenes/areas/centre_interchange.tscn` |
| `centre_night_market` | City Centre: the Night Market | `scenes/areas/centre_night_market.tscn` |
| `centre_dead_air` | City Centre: Dead Air, Kit's station | `scenes/areas/centre_hidden_rooms.tscn` |
| `boss_clinic_director` | City Centre: Director Shirane | `Stage/BossArena` → **Music** |
| `metro_hall` | Flooded Metro: the station hall, and behind the shrine | `scenes/levels/flooded_metro.tscn` → `Stage/Zones` |
| `metro_tunnel` | Flooded Metro: the Choir tunnel | the same |
| `metro_nave` | Flooded Metro: the server hall | the same |
| `boss_glass_choir` | the Arch-Cantor | `Stage/BossArena` → **Music** |
| `metro_concourse` | Flooded Metro: the Dry Concourse | `scenes/areas/metro_concourse.tscn` → `Stage/Areas` |
| `metro_pumps` | Flooded Metro: the Pump Rooms | `scenes/areas/metro_pumps.tscn` → `Stage/Areas` |
| `metro_robing` | Flooded Metro: the Robing Cars | `scenes/areas/metro_robing.tscn` → `Stage/Areas` |
| `metro_halt` | Flooded Metro: Meridian Halt | `scenes/areas/metro_halt.tscn` → `Stage/Areas` |
| `dock19_quay` | Dock 19: the harbour gate and the crane line | `scenes/levels/dock19.tscn` → `Stage/Zones` |
| `dock19_fire` | Dock 19: the burning quay, up to the barge | the same |
| `dock19_hold` | Dock 19: inside the barge, holds one and two | the same |
| `boss_ignis` | the duel with Ignis | `Stage/BossArena` → **Music** |
| `dock19_row` | Dock 19: harbour Row, the fishing street | `scenes/areas/dock19_harbour_row.tscn` → `Stage/Areas` |
| `dock19_drydock` | Dock 19: the Drydock | `scenes/areas/dock19_drydock.tscn` → `Stage/Areas` |
| `dock19_sheds` | Dock 19: the Quarantine Sheds | `scenes/areas/dock19_sheds.tscn` → `Stage/Areas` |
| `dock19_light` | Dock 19: the Harbour Light, up to the great lamp | `scenes/areas/dock19_light.tscn` → `Stage/Areas` |
| `ward3_barrier` | Ward-3: the barrier, and the relay yard at the end | `scenes/levels/ward3.tscn` → `Stage/Zones` |
| `ward3_avenue` | Ward-3: Brick Avenue | the same |
| `ward3_intake` | Ward-3: Intake Square | the same |
| `ward3_scar` | Ward-3: the Scar Rim up to the Stopped Square | the same |
| `boss_chrono` | the fight with Chrono | `Stage/BossArena` → **Music** |
| `ward3_tenements` | Ward-3: the Tenement Walkways | `scenes/areas/ward3_tenements.tscn` → `Stage/Areas` |
| `ward3_exchange` | Ward-3: the Telephone Exchange | `scenes/areas/ward3_exchange.tscn` → `Stage/Areas` |
| `ward3_school` | Ward-3: the primary school | `scenes/areas/ward3_school.tscn` → `Stage/Areas` |
| `mission_clear` | jingle at the relay, plays once | `scripts/world/cinder_ward.gd` (`_on_relay_entered`) |
| `hub` | the bunker, every room ([prompts](../hub_music_prompts.md)) | `scenes/hub/safehouse.tscn` → `Stage/Zones/LiftLanding` → **Music** |

## Borrowed tracks

Some tracks aren't made yet, so for now they borrow a finished one. The list is
`BORROWED` at the top of `scripts/core/music.gd`. Add a file with the track's
own name to `assets/music/` and it takes over by itself.

| Not made yet | Borrows |
|---|---|
| `cinder_lantern_row` | `ward7_street` |
| `cinder_dojo` | `ward7_oath_hall` |
| `cinder_dojo_memory` | `ward7_oath_hall` |
| `cinder_stack` | `ward7_tower` |
| `cinder_downworks` | `dock19_hold` |
| `cinder_kiln_heights` | `ward7_rooftops` |
| `metro_hall` | `centre_underpass` |
| `metro_tunnel` | `cinder_tunnel` |
| `metro_nave` | `centre_ward_zero` |
| `metro_concourse` | `dock19_row` |
| `metro_pumps` | `dock19_drydock` |
| `metro_robing` | `dock19_sheds` |
| `metro_halt` | `centre_crossing` |
| `dock19_light` | `centre_gardens` |
| `centre_arcade` | `centre_heights` |
| `ward3_barrier` | `centre_backstreets` |
| `ward3_avenue` | `ward7_street` |
| `ward3_intake` | `dock19_sheds` |
| `ward3_scar` | `centre_ward_zero` |
| `ward3_tenements` | `cinder_lantern_row` |
| `ward3_exchange` | `metro_halt` |
| `ward3_school` | `centre_gardens` |
| `boss_chrono` | `boss_ten` |

A side area whose track has no file and borrows nothing keeps the street's
music going.

The scenes are in `scenes/levels/cinder_ward.tscn` unless noted. Names are
only labels: rename a slot by typing a new name in the **Music** field and
naming your file to match.

Prompts for the tall Cinder Ward areas: [cinder_heights_art_prompts.md](../cinder_heights_art_prompts.md).
Prompts for the Ward-7 tracks (guitar-led, with Japanese instruments): [ward7_music_prompts.md](../ward7_music_prompts.md).
Prompts for the Flooded Metro, with the words to the boss song: [metro_music_prompts.md](../metro_music_prompts.md).
Prompts for Ward-3, with the words to Chrono's song: [ward3_music_prompts.md](../ward3_music_prompts.md).
Prompts for the City Centre: [centre_music_prompts.md](../centre_music_prompts.md).
Boss songs for the hero side missions, with their words: [hero_missions_music_prompts.md](../hero_missions_music_prompts.md).
Prompts for the Dock 19 tracks, with the words to the Ignis song: [dock19_music_prompts.md](../dock19_music_prompts.md).

## Add a track

1. Export from your DAW as **Ogg Vorbis** (`.ogg`), 44.1 kHz stereo. Quality
   around 6 is plenty. `.mp3` and `.wav` work too; `.wav` files are big.
2. Name it after its slot, e.g. `cinder_yard.ogg`, and put it in
   `assets/music/` (in Godot, drag it into that folder in the FileSystem
   dock, or copy it there in your file manager).
3. Run the game (F5) and walk into that zone. That's it.

Changing a track later: overwrite the file with the same name. Godot
re-imports it on its own.

## Loops and intros

Tracks loop by themselves, apart from short jingles listed in `PLAY_ONCE` at
the top of `scripts/core/music.gd` (`mission_clear`, `game_over`). Add a name
there for any track that should play once and stop.

For a seamless loop, export the track so the end runs straight into the start
(no silence at either end). For a track with an **intro** that plays once
before the loop:

1. Export intro + loop as one file.
2. Click the file in the FileSystem dock, open the **Import** tab (next to
   Scene, top left).
3. Tick **Loop**, set **Loop Offset** to the second where the loop section
   starts (e.g. `12.8`), and press **Reimport**.

Godot then plays the intro once and loops from that point forever. The game
keeps your Loop Offset.

## Give a zone or boss its music

Open the stage scene, click the zone's green dashed line under `Stage/Zones`
(or `Stage/BossArena`), and type the track name in **Music** in the Inspector.
The name shows next to the line in the editor. Leave **Music** empty to keep
whatever the zone before it was playing. Save the scene (Ctrl+S).

Zones farther along the level choose by where the hero is, so walking back
into a previous zone switches back to its track. Asking for the track that's
already playing never restarts it.

## From a script

```gdscript
Music.play(&"boss_escort")       # crossfade over 1 second
Music.play(&"boss_escort", 0.3)  # quicker crossfade; 0 cuts straight to it
Music.play_from(&"boss_escort", 9.0)  # start 9 seconds in
Music.stop()                     # fade to silence
Music.current                    # the track asked for last
```

A new scene (the hub, a new ward, a cutscene) only needs one line in its
`_ready()`, or an exported `music` field like the title screen's, so it can be
set in the Inspector.

## Test

`tests/music_test.tscn` checks crossfades, silent missing tracks, loops, the
title screen, every Cinder Ward zone and the boss fight. It makes its own
short silent sounds, so it passes with or without your files:

```
godot --headless --path . res://tests/music_test.tscn
```
