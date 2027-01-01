# Beacon Heroes: systems design

Decisions made with Robb on 2026-12-17. The master is the game design doc
([AGENTS.md](../../AGENTS.md) says where it is); this file keeps the systems
decisions next to the code that implements them. If they disagree, the master
wins.

## Controls

Controller support ships from the first build. Every action has a gamepad
binding next to its keyboard one, and menus are built for a pad first
(d-pad or stick to move, A to choose, B to go back, Start for the menu).

Players can change every button, and the defaults follow what similar games use
(Robb, 2027-01-01). Details: [controls.md](../dev/controls.md).

## Crew archetypes and traversal abilities

Instead of picking up generic traversal items on one character, **recruiting
each hero unlocks their signature Metroidvania traversal ability**, alongside a
distinct combat archetype. Switching heroes mid-stride or mid-air chains their
abilities together.

| Hero | Archetype | Traversal ability | What it unlocks / how they fight |
|---|---|---|---|
| **Renji** | Balance | **Flame Dash** | Horizontal ground/air thermal dash that melts fences and shatters Phase-Weave Aegis barriers; balanced swordplay and counters |
| **Sakura** | Speed | **Petal Jump** | Mid-air double jump off a burst of compressed-air petals for high ledges and shafts; fast iaido flurries, multi-hit air strings and quick step-evades |
| **Kuro** | Stealth | **Mist Vanish** | *Symphony of the Night*-style mist form that slips through grates, security lasers and enemies; fast ambush strikes |
| **Volt** | Tech | **Hover** | Sustained thruster-boot glide across wide chasms; precision plasma tech |
| **Ignis** | Strength | **Wall Crash** | Heavy magma-gauntlet charge that smashes cracked concrete and reinforced bulkheads; slow, armour-crushing blows |

**Chrono** is never playable in the campaign, keeping his temporal abilities
and his descent across Seasons 4 and 5 out of the player's hands.

## Equipment

Weapons, armour and accessories in the style of the IGA-era Castlevanias,
found while exploring, each changing stats and adding effects. Equipment sits
beside the Beacon abilities and Lantern's gear upgrades, which unlock
traversal; equipment never gates the map.

| Slot | Who it belongs to | What it changes | Art cost |
|---|---|---|---|
| Weapon | Each hero, within their own weapon type (Renji: katanas) | Damage, speed, reach, element, sometimes a special on one move | Blade and trail tint on existing animations, plus an icon |
| Body armour | One hero at a time | Defence, element resistance | Icon |
| Head | One hero at a time | Defence, a secondary stat | Icon |
| Accessory x2 | One hero at a time | Effects: lifesteal, faster Ignis call-in, drop rate | Icon |
| Consumables | Shared, on a quick-use button | Healing, cures, throwables | Icon, small throw sprite |

- **Each hero wears their own gear; the inventory is shared** (Robb, 2026-12-23,
  replacing armour shared by the crew). There is one of each item, so giving it
  to another hero takes it off the first.
- Weapons stay inside each hero's type so every attack animation is drawn once.
- Sources: enemy drops (rare drops per family, recorded in a bestiary), the hub
  shop, secrets (breakable walls, hidden rooms, side challenges), boss rewards.
- The campaign has a few dozen handcrafted pieces. Randomised loot belongs to
  the Time Fractures only.

In the game: `EquipmentData` in `data/items/`, inventory and loadouts in
`Party`, the pause menu in `scripts/ui/equip_menu.gd` with its pages in
`scripts/ui/menu/`.

## Crafting materials & Weapon Upgrade Bench

One salvage pile for the crew, collected from chapter 1 and spent alongside
credits at the bunker's **Weapon Upgrade Bench** (`scripts/ui/weapon_bench.gd`):

- **Craftable parts** (tiers 0–4, per hero): **Blade** (*Emitter* on Volt) for
  Attack, **Hilt** (*Cuff* on Volt) for Speed, and **Core** (*Power Core* on
  Volt) for Crit & Attack. Weapons never grant Max HP.
- **Findable-only build parts** (`data/weapon_parts/`, never craftable):
  **Charm** and **Guard** (*Vambrace* on Volt) — basic ones found in story
  wards, rare build-defining ones found in Time Fractures.

| Material | Where it comes from |
|---|---|
| Aegis Glass | Enemies with an Aegis, 35% of the time |
| Loom Filament | Zealots and chanters of the Glass Choir, 35% |
| Broken Skull Steel | Red Circuit samurai, 35% |
| Boss Core | One for each chapter, the first time it's finished |

All of them except Boss Cores can also be hidden in wards as caches. Files:
`MaterialData` in `data/materials/`.

## Endgame: Time Fractures

After the final boss, time fractures open from the hub as a bridge between
Season 1 and Season 2: sealed, replayable maps built from wards the player has
already been through, with randomised enemies and fracture-only loot.

**Story.** The fractures are remnants of Chrono's meddling with time. With
Voss's Weave dissipating after the finale, Lantern can open them from the hub
and "resolve" them one run at a time. Seasons 4 and 5 cover Chrono's descent
into becoming Voss, so Season 1 gives nothing away: no Chrono dialogue, logs,
items or bosses appear in fractures.

**A run:**

1. Spend a fracture shard at the hub. Shards are found in wards from chapter 7
   onward and held until Lantern can use them after the finale. Each fracture
   copies a known ward layout, cut into a contained map.
2. Enemy packs, elites and placement are rolled per run from every enemy family
   met so far.
3. Modifiers are rolled per run (more elites, an element resisted, no healing
   items, faster enemies); harder modifiers raise rewards.
4. A fracture guardian waits at the end: a remixed boss or an elite pack.
5. Clearing raises the tier, from 1 up to 20.

**Failing:** every fracture has a timer and allows 3 deaths. When time runs out
or the third death happens, the fracture closes and the shard is spent.

**Loot (fracture only):**

| Rarity | Rolls |
|---|---|
| Common | Base stats |
| Magic | Base stats + 1 to 2 affixes |
| Rare | Base stats + 3 to 4 affixes |
| Unique | Fixed, named, with a build-changing effect |

Fracture gear uses the same slots and the per-hero weapon rule. Also after the
credits: New Game+ carrying gear, a boss rush, map completion percentage, and
Vex as a playable hero once unlocked.

## Seasons

Five seasons, one game, one save. All five are built as parts of the same
game, not as expansions: new wards and story join the city map, and levels,
gear and fracture progress carry over. The recommended way to play is one run through
all five seasons. The save format, level scaling and fracture tiers are built
to extend.

## Progression across seasons

**Levelling.** Kills give XP; each level raises attack, defence and max HP
automatically. Each hero has their own level fed from a shared pool: the lead
gets full XP, benched heroes 75%. Big jumps come from exploring (hidden HP and
MP max-ups, Beacon abilities, gear). No skill trees in the campaign.

| Season | Campaign ends near | Level cap (with fractures) |
|---|---|---|
| 1 | 30 | 40 |
| 2 | 50 | 55 |
| 3 | 65 | 70 |
| 4 | 80 | 85 |
| 5 | 95 | 99 |

**Gear power.** Every item has a power rating set by its season. Early drops in
a new season match the previous season's best fracture gear. Lantern can
re-forge a favourite unique up to the current season's power, at a cost.

**Fracture Points.** Every level past a season's campaign level gives a point
for a small per-hero passive board. Bonuses are capped, never reset, and each
season adds a ring to the board.

**Fractures per season.** Each season brings its own fractures, tiers 1 to 20,
dropping that season's gear. Older fractures stay open and scale to the
player's level.

**Starting at a later season.** A season-start option sets the heroes to the
previous season's cap, gives a standard gear set at the new baseline and plays
a story recap.

**Estimated play time** (genre benchmarks, to revisit once Season 1 is playable):

| Playthrough | Per season | All five seasons |
|---|---|---|
| Story only | 10 to 14 h | 50 to 70 h |
| 100% map and secrets | 20 to 25 h | 100 to 125 h |
| Everything, including fracture tier 20 | 35 to 50 h | 175 to 250 h |
