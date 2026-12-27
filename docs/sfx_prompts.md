# Sound Effects Prompts & Sourcing Guide

All 59 events in `scripts/core/sfx.gd` now have upgraded 44.1 kHz multi-variant
synthesised defaults in `assets/sfx/` (built by `tools/upgrade_sfx.py`), while
`assets/sfx/placeholder/` remains intact as fallback.

When you want to replace any sound with **studio foley** (Sonniss GDC /
Freesound CC0) or **AI-generated SFX** (ElevenLabs Sound Effects / Stable Audio),
drop the raw files into **`art_source/sfx_raw/`** named after the event
(plus `_2`, `_3`, `_4` for variations) and run:

```bash
python3 tools/master_sfx.py
```

That automatically trims leading silence (zero input lag), removes DC rumble,
normalizes loudness, soft-limits peaks, and writes 44.1 kHz 16-bit WAVs into
`assets/sfx/`.

---

## Style Direction (Matching Beacon Heroes)

The soundtrack is **guitar-led dark cyberpunk metalcore**, so SFX need to cut
through dense distorted guitars and live drums without turning muddy:
- **Crisp transients** (instant attack, no silence at the start).
- **Tight low end** (punchy 50–120 Hz thumps on heavy hits/bosses, clean HPF on UI/whooshes).
- **Metallic & neon-grit character** (blades, parries, industrial hydraulic impacts, crackling plasma, glass/aegis shatters).

---

## Tier 1 — Highest Priority (Replace First for Maximum Feel)

Aim for **3–4 variations** (`<name>.wav`, `<name>_2.wav`, `<name>_3.wav`) on every Tier 1 event.

| Event | Target Length | AI Prompt (ElevenLabs / Stable Audio) | Freesound / Foley Keywords |
|---|---|---|---|
| `swing_light` | 0.12–0.18s | `fast sharp katana blade whoosh through air, crisp light melee slash, dry, no music` | `fast sword whoosh light` |
| `swing_heavy` | 0.24–0.32s | `heavy powerful weapon swing whoosh, deep air displacement with steel edge, action game SFX, dry` | `heavy weapon whoosh swing` |
| `hit_light` | 0.08–0.14s | `punchy martial arts impact smack with crisp snap, anime action game light melee hit, dry` | `punch hit impact crisp` |
| `hit_heavy` | 0.18–0.28s | `visceral heavy melee impact crunch with deep chest thud and sharp crack, action RPG hit, dry` | `heavy punch crunch impact` |
| `hit_thump` | 0.18–0.26s | `deep sub-bass impact thump, cinematic low-end weight layer under a heavy blow, dry` | `sub bass impact thump` |
| `enemy_hit` | 0.10–0.16s | `armored cyberpunk trooper taking a melee body blow, leather and synthetic plate thwack, dry` | `armor body hit thud` |
| `guard_block` | 0.15–0.22s | `metallic sword block clang, sharp steel clash stopping an attack, tight decay, dry` | `sword parry block metal clang` |
| `parry` | 0.45–0.65s | `dramatic perfect parry steel blade ring, bright crystalline resonant clang with shockwave flash, action game` | `perfect parry metallic ring` |
| `jump` | 0.10–0.15s | `subtle athletic jump takeoff, boot scuff and quick cloth air lift, grounded action game SFX, dry` | `cloth jump whoosh footstep` |
| `double_jump` | 0.16–0.22s | `agile mid-air ninja double jump burst, crisp upward air snap with faint wind chime shimmer` | `air burst jump whoosh` |
| `land` | 0.08–0.12s | `quick grounded boot landing on concrete pavement, tight short foley thud, dry` | `boot land concrete footstep` |
| `land_hard` | 0.22–0.30s | `heavy superhero landing on asphalt, deep impact thud with gravel scatter, dry` | `heavy landing concrete thud` |
| `dodge` | 0.16–0.22s | `fast combat dodge roll whoosh, rushing jacket fabric and wind snap, dry` | `fast cloth dash whoosh` |
| `hero_hurt` | 0.16–0.24s | `sharp player damage impact hit, stinging blunt blow with brief grit, action game SFX` | `damage hit grunt impact` |
| `enemy_death` | 0.35–0.55s | `cyberpunk enemy defeated collapse, heavy hit followed by armor clatter falling to concrete` | `armor fall collapse impact` |

---

## Tier 2 — Hero Signature Abilities

| Event | Target Length | AI Prompt |
|---|---|---|
| `swing_super` | 0.55–0.70s | `massive anime super attack charge and release roar, fiery blade wind surge with deep bass swell` |
| `flame_dash` | 0.30–0.42s | `explosive fire dash ignition, roaring jet flame burst with sharp embers and low thump, dry` |
| `sakura_wave` | 0.40–0.55s | `mystical katana energy wave slash, razor wind gust layered with bright steel resonance` |
| `smoke_vanish` | 0.28–0.38s | `ninja smoke bomb vanish poof, tight muffled pop into dissipating air cloud` |
| `star_throw` | 0.18–0.25s | `three rapid metal shuriken throws, razor-sharp spinning steel flicks through air` |
| `plasma_beam` | 0.45–0.60s | `high-energy cyberpunk plasma laser beam blast, aggressive electric crackle and sub-bass discharge` |
| `emp_pulse` | 0.55–0.70s | `electromagnetic pulse shockwave detonation, deep bass drop with rising high-voltage static sweep` |
| `hover` | 0.35–0.45s | `compact sci-fi boot thruster ignition, tight jet air hiss and clean turbine hum` |
| `slam` | 0.40–0.55s | `plunging aerial slam into concrete, seismic shockwave thud with cracking stone debris` |

---

## Tier 3 — Enemies, Shields & Bosses

| Event | Target Length | AI Prompt |
|---|---|---|
| `enemy_windup` | 0.15–0.22s | `clear telegraph warning glint before enemy attack, tense rising metallic synth-blade cue` |
| `enemy_block` | 0.18–0.26s | `energy shield deflecting a melee blow, sci-fi forcefield hum with sharp electric spark` |
| `aegis_break` | 0.55–0.70s | `holographic energy shield shattering like crystal glass, dramatic electric power-down and impact` |
| `enemy_shot` | 0.12–0.16s | `cyberpunk plasma pistol bolt firing, snappy sci-fi blaster shot, dry` |
| `shock_slam` | 0.45–0.60s | `electrified heavy ground slam, massive seismic thud layered with high-voltage lightning crackle` |
| `turret_fire` | 0.12–0.18s | `heavy armored vehicle autocannon laser turret shot, punchy mechanical recoil and energy bolt` |
| `turret_cut` | 0.65–0.80s | `katana cleanly slicing through a steel gun turret, razor slash followed by heavy sheared metal clang` |
| `van_rev` | 0.85–1.05s | `armored sci-fi hover-van engine revving aggressively before a ram charge, deep mechanical growl` |
| `van_impact` | 0.70–0.85s | `armored vehicle slamming hard into a concrete wall, massive metallic crunch and bass shockwave` |
| `van_destroyed` | 1.20–1.50s | `armored sci-fi vehicle exploding, deep concussive blast with flying metal debris and sparks` |
| `van_crash` | 1.20–1.50s | `failing hover engine whining down while heavy metal scrapes and grinds across asphalt` |
| `boss_card` | 0.85–1.05s | `cinematic boss introduction title slam, deep taiko drum boom with dark brass hit and metallic ring` |
| `poise_break` | 0.55–0.75s | `boss stance broken stagger cue, dramatic resonant bronze gong crack with visceral impact` |
| `overcharge` | 0.80–0.95s | `dangerous power-core overcharge build-up, rising electrical hum and crackling voltage surge` |
| `horn` | 1.10–1.40s | `menacing armored convoy air horn echoing in a dark cyberpunk street, deep dissonant brass blast` |
| `bell_toll` | 2.00–2.40s | `heavy dark cathedral bronze bell tolling once in the distance, ominous resonant decay` |
| `small_bell` | 1.30–1.70s | `delicate single small silver ankle bell chime, bright pure ring hanging in quiet air` |

---

## Tier 4 — Movement Foley, Progression, UI & Story

| Event | Target Length | AI Prompt |
|---|---|---|
| `ledge_grab` | 0.08–0.12s | `gloved hands slapping and gripping a concrete ledge, quick foley grab` |
| `ledge_climb` | 0.20–0.28s | `quick athletic vault and scramble onto concrete ledge, cloth rustle and boot tap` |
| `hero_death` | 0.90–1.15s | `dramatic hero defeat sound, heavy blunt impact fading into a dark low-end drop` |
| `hero_switch` | 0.16–0.24s | `crisp futuristic tag-team character switch chime with quick air swoosh` |
| `ember_full` | 0.35–0.48s | `super meter full notification, warm glowing harmonic rise with bright ember shimmer` |
| `heal` | 0.40–0.55s | `warm restorative healing chime arpeggio with soft crystalline sparkle` |
| `pickup` | 0.22–0.32s | `satisfying crisp item pickup chime, clean rising harmonic pluck` |
| `level_up` | 0.80–1.05s | `triumphant concise RPG level-up fanfare chord, warm bright synth-bell shimmer, no drums` |
| `ui_move` | 0.03–0.05s | `minimal crisp cyberpunk UI cursor tick, subtle tactile micro-click, very short` |
| `ui_accept` | 0.12–0.18s | `clean confident cyberpunk UI confirm chime, two-tone tactile click` |
| `ui_back` | 0.12–0.18s | `subtle downward UI cancel blip, soft tactile click` |
| `menu_open` | 0.14–0.20s | `sleek tactical HUD menu opening swoosh with soft digital tone` |
| `menu_close` | 0.14–0.20s | `sleek tactical HUD menu closing swoosh, soft downward tone` |
| `equip` | 0.20–0.30s | `tactile mechanical gear lock click and metallic latch snap, equipment menu SFX` |
| `comm` | 0.22–0.32s | `short tactical radio squelch click, brief static breath, and two crisp comms beeps` |
| `static` | 0.25–0.38s | `harsh burst of radio interference static cutting out abruptly` |
| `phone_ring` | 1.00–1.20s | `distant old analog desk telephone ringing twice in an empty room` |
| `talk` | 0.04–0.07s | `subtle warm dialogue box open blip, soft muted wooden-synth tick` |
