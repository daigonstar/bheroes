# Beacon Heroes

Story-driven action Metroidvania in Godot 4, PC first.

**Playable prototype:** open `project.godot` in Godot 4.5 and press F5 (boots to the [title screen](docs/title_screen.md)). Controls, structure and how to drop in new sprite sheets are in [docs/prototype.md](docs/prototype.md).

**Which document rules what:** [AGENTS.md](AGENTS.md) names the one master for the story, the design and everything else. All documents are listed in [docs/README.md](docs/README.md).

**Working on the game yourself:** start with the [developer guide](docs/dev/README.md): setup, how the code fits together, step-by-step recipes for heroes, moves, enemies, items and levels, the art pipeline, conventions and tests.

**Systems design** (equipment, Time Fractures endgame, levelling and progression across all five seasons): [docs/design/systems.md](docs/design/systems.md).

---

# Beacon Games asset pack

Snapshot of the Beacon Games assets from `daigonstar/lodestone` main (9a59df9, Lodestone 0.3.3-rc.11 / Beacon rc.11), plus the working art from the project shared folder. Packaged 2026-12-17.

## game-files/  (exact copy of beacon/app/ui/games/, paths intact, game code included)
- sprites/        hero sheets per costume (base, street, cyber, legend, yukata, beach) for Renji, Kuro, Astrella, Chrono, Ignis, Sakura, Volt (+ takeda); projectiles_core.png; base_frames_packed.json = frame/hitbox data for Streets
- fighter/        fighting game: fighter.js, per-hero *_frames.json (frame rects/hitboxes), sprites/, stages/, previews/, and the *-SPRITE-PROMPTS.md / STAGES-PROMPTS.md used to generate the art
- streets/        Beacon Streets (beat 'em up) art and stages
- brawl/ bomber/  atlases, stages, bomber bombs and parts
- cards/          card faces/backs, tables per hero, chips, props, portraits, rules/table JS
- portraits/ menu/ cosmetics/  character portraits, menu kit, frames/discs/VFX cosmetics
- bgm/            17 built-in music tracks (mp3)
- cosmetics.js    costume, shop and unlock definitions; sfx.js (synthesized sound effects, code only); input.js, lobby.js

## source-art/  (from the shared project folder; larger or earlier versions)
- boss-art/       boss reference art, base sheets, Takeda cuts, redesign prompts
- sprites-wip/    processed sheets + frames.json, cut/build scripts
- walk-kit/       costume-refs, cut animation frames (cuts, strips, walk-alts), final-sheets, raw-generated-sheets (Gemini sheets), slot-guides, Gemini prompt docs (*.md), sprite template

## docs/
lore/ (Beacon Fighters canon DRAFT, unmerged), repo-map.md (describes the pre-reorg layout), Beacon UI screenshots, web.rs (shows how music is served; needs HTTP Range support for looping).

## Not included / notes
- Raw hero JPG sheets (beacon/app/ui/games/sprites/raw/) exist only on Robb's PC, untracked.
- Sound effects are generated in code (sfx.js), no audio files.
- Gemini walk videos (mp4) are not in the cloud.
- Walk-kit "sheets/" (abandoned Artlist approach), grids and duplicate zips were left out.
- Licensing of AI-generated art and the music is Robb's call before any release.
