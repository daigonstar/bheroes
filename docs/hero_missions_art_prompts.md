# Hero side missions: art and music prompts

What Sakura's mission, "The Lamp at the Gate", and Kuro's, "Thirty-Two", still need. Both are playable now with stand-ins, so do these in any order. Volt's list is added when her mission is built.

Sakura's:

| What | Kind | Stand-in today |
|---|---|---|
| The Shepherd | 1 sheet, 30 frames | Dock 19's loader mech, tinted dark |
| Nao | 1 sheet, 12 frames | a City Centre passer-by |
| Teo | 1 sheet, 4 frames | a City Centre child |
| Two music tracks | Suno or Google | borrowed tracks |

Kuro's ([jump to them](#kuro-thirty-two)):

| What | Kind | Stand-in today |
|---|---|---|
| Tam | 1 sheet, 34 frames | Kuro's sheet in brown and amber |
| The Tailor | 1 sheet, 30 frames | Director Shirane's sheet, recoloured |
| Suzu | 1 sheet, 8 frames | the small Sakura from Chiyo's memory, recoloured |
| Lio | 1 sheet, 6 frames | the bunker's courier, recoloured |
| Four music tracks | Suno or Google | borrowed tracks |

For each picture: paste the **Style block** from [cinder_side_art_prompts.md](cinder_side_art_prompts.md#style-block), then the character block. Save the full-size PNG under the name given. The Shepherd comes first: it's the one you look at longest.

## The Shepherd (`art_source/enemies/shepherd/shepherd.png`)

```text
CHARACTER: The Shepherd, an Archon collection machine built to look kind. A tall, stooped two-legged machine twice as tall as a person, with a rounded white enamel body like an old ambulance, chipped and rain-stained, over dark hydraulic legs. A smooth face with no features except one soft, round, pale-blue lamp. In its right hand a long steel shepherd's crook. On its back is an empty mast mount (do NOT draw the rail, hooks or any people: the game draws those). A small worn sign on its chest, no readable text. Accent colour: pale blue lamp only.

EXACT LAYOUT: 7 HORIZONTAL ROWS (30 sprites), left to right:
Row 1 - idle, looping (4): standing very still, head tilting slightly as if listening.
Row 2 - walk, looping (6): slow, heavy, careful steps, crook used like a walking stick.
Row 3 - swing (6): crook drawn far back, a wide low sweep, held at full reach, back to rest.
Row 4 - slam (5): crook lifted overhead in both hands, brought down upright on its foot.
Row 5 - charge, looping (4): head down, crook held across the body like a barrier, pushing forward.
Row 6 - hurt (2): rocked backwards, lamp flickering.
Row 7 - death (3): down on one knee, folded forward over the crook, lamp out.
```

## Nao (`art_source/npcs/gate_nao/gate_nao.png`)

Nao is Sakura's age. Attach Sakura's sheet for scale only.

```text
CHARACTER: Nao, about 19, Sakura's best friend from the lower streets. Slim, short untidy black hair tucked behind one ear, a dark green school-style jacket three years too small at the wrists, scarf, worn trainers soaked by rain. An open, trusting face. No weapon, no cybernetics except a small grey neural jack at the temple with no light in it. Accent colour: none.

EXACT LAYOUT: 4 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (4): standing, one hand held out low as if a child is holding it, breathing slowly.
Row 2 - look, looping (2): head lifted, looking up at something above.
Row 3 - turn (4): the head comes down, blinks, looks at both hands, turns to face right.
Row 4 - kneel, looping (2): crouched to a small child's height, both hands out.
```

## Teo (`art_source/npcs/gate_teo/gate_teo.png`)

```text
CHARACTER: Teo, 8, Nao's little brother. Small, round face, black hair under a knitted hat with ear flaps, a yellow raincoat, red wellington boots. One hand always held up at a grown-up's hand height. Empty eyes, not sad. A small grey neural jack at the temple. Accent colour: none.

EXACT LAYOUT: 2 HORIZONTAL ROWS (4 sprites), left to right:
Row 1 - idle, looping (2): standing still, one hand up as if holding somebody's hand.
Row 2 - lifted, looping (2): hanging limp by the back of the raincoat, boots pointing down.
```

## Portraits (optional)

Saved in `assets/ui/portraits_talk/`, they're used straight away: `nao.png`, `itsuki.png`, `shepherd.png`. Itsuki is Sakura's older brother and is only ever a voice behind the gate, so leave Itsuki's until the family is seen in Act 2.

## Music

Drop the finished files in `assets/music/`. Until then `cinder_gate_steps` borrows Ward-7's oath hall and `boss_shepherd` borrows the clinic director's track.

### The Gate Steps (`cinder_gate_steps`)

```text
Instrumental, slow, sorrowful Japanese-influenced post-metal, 70 bpm, D minor. Clean electric guitar with long reverb playing a simple lullaby melody, a koto doubling a few notes, very low distorted guitar swells far away, brushed drums that only enter halfway, rain-like texture. Patient and cold, never heroic. No vocals, no synth lead. Seamless loop, about 2 minutes.
```

### The Shepherd (`boss_shepherd`)

The entrance is about 25 seconds, so the song should kick in hard there.

```text
Instrumental cyberpunk metalcore boss theme, 140 bpm, D minor. Opens with 20 seconds of a slow music-box lullaby over a single tolling bell and mechanical footsteps, then drops into heavy down-tuned chugging guitars and double kick. The lullaby comes back on lead guitar in the chorus, bent out of tune. Half-time breakdown in the middle with the bell. Guitar-led, few synths, no vocals. Loop from the drop, about 3 minutes.
```

# Kuro: "Thirty-Two"

## Tam (`art_source/npcs/tam/tam.png`)

Attach Kuro's sheets: every pose is one of Kuro's, done by somebody smaller who doesn't want to be doing it.

```text
CHARACTER: Tam, 15, a thin roof runner from Ward-7. A head shorter than Kuro. Messy brown hair, frightened open face with no mask, an oversized tan hooded jacket with the sleeves rolled, patched trousers, bare shins with new steel-and-amber reflex implants around both ankles that look too small for him. Carries a length of pipe like a sword. Accent colour: amber light at the ankles only.

EXACT LAYOUT: 8 HORIZONTAL ROWS (34 sprites), left to right:
Row 1 - idle, looping (4): a fighter's stance, leaning away from his own feet.
Row 2 - run, looping (6): very fast and light, a small hop on every third step.
Row 3 - light attack (5): quick cut forward and back to stance.
Row 4 - heavy attack (5): overhead cut, both hands, on tiptoe.
Row 5 - rising attack (4): upward cut leaving the ground.
Row 6 - block (2): pipe held across the body.
Row 7 - bow (3): feet together, hands at sides, a proper bow, and up again.
Row 8 - fall and get up (5): knees go, sits down hard, looks at his feet, stands like anybody would.
```

## The Tailor (`art_source/enemies/tailor/tailor.png`)

```text
CHARACTER: The Tailor, 50s, narrow and very neat. Grey waistcoat, white shirt with sleeve garters, a tape measure round the neck, small round glasses, pins held between the lips. A harness of fine glowing amber threads runs down the spine and along both arms, moving the body like a puppet's strings. Polite expression in every frame, even when the body is doing something violent. Accent colour: amber thread.

EXACT LAYOUT: 7 HORIZONTAL ROWS (30 sprites), left to right:
Row 1 - idle, looping (4): hands folded, head tilted, measuring you by eye.
Row 2 - walk, looping (6): small tidy steps.
Row 3 - shoulder charge (5): suddenly huge and planted, driving forward.
Row 4 - stamp (4): one foot lifted high and brought down.
Row 5 - throw (4): a flick of the wrist, long needles leaving the fingers.
Row 6 - back-hand cut (4): appears turning, one low fast sweep.
Row 7 - hurt and undone (3): threads snapping, stumbling, sitting down among the scraps.
```

## Suzu (`art_source/npcs/suzu/suzu.png`)

```text
CHARACTER: Suzu, 9, Kuro's little sister. Small, quick, black hair tied up badly with a grey silk ribbon, a cut-down grey training uniform with one sleeve longer than the other, bare feet, a small brass bell on the left ankle. A gap in her teeth. Accent colour: brass.

EXACT LAYOUT: 3 HORIZONTAL ROWS (8 sprites), left to right:
Row 1 - idle, looping (2): bouncing slightly on her toes.
Row 2 - creep, looping (4): crossing a floor on tiptoe, arms out, a little hop on the last frame, left foot turned in.
Row 3 - talk, looping (2): both hands in the air, arguing.
```

## Lio (`art_source/npcs/lio/lio.png`)

```text
CHARACTER: Lio, 11, Tam's cousin. Stocky, dented bicycle helmet, dark red quilted jacket, paint on the fingers, a rucksack with a paint tin in it. Scowling so as not to cry. Accent colour: white paint.

EXACT LAYOUT: 2 HORIZONTAL ROWS (6 sprites), left to right:
Row 1 - idle, looping (2): arms folded.
Row 2 - run, looping (4): running with the rucksack bouncing.
```

## Portraits (optional)

`tam.png`, `tailor.png`, `suzu.png`, `lio.png` in `assets/ui/portraits_talk/`.

## Music

Drop the finished files in `assets/music/` under these names. Until then they borrow other tracks (`BORROWED` in `scripts/core/music.gd`).

**`ward7_tailor`** (loops, about 2 minutes)

```text
Instrumental. Dark cyberpunk metalcore held back. A neat, polite waltz-time clean guitar figure like a music box in an old shop, plucked koto doubling it, brushed drums, a low palm-muted guitar that comes in every eighth bar and stops again. Uneasy, tidy. 96 BPM, D minor. No vocals. Loop-friendly.
```

**`boss_tailor`** (loops, about 3 minutes)

```text
Instrumental. Heavy cyberpunk metalcore, guitar-led. Three distinct sections: a slow stomping breakdown groove, then a fast tremolo-picked lead with skittering drums, then half-time with one lonely shakuhachi line over chugging guitars. The shop waltz melody returns in each section, played by distorted guitar. 140 BPM, D minor. No vocals. Loop-friendly.
```

**`boss_tam`** (loops, about 3 minutes)

```text
Instrumental. Sad, driving post-metalcore. One clean guitar melody a child could hum, repeated and never resolved. Drums with a small skip on every third beat. Heavy guitars arrive underneath like weather, not anger. Shakuhachi and koto. It gets slower and quieter as it goes. 120 BPM, D minor to D major at the end. No vocals. Loop-friendly.
```

**`ward7_high_roof`** (loops, about 2 minutes)

```text
Instrumental. Quiet clean electric guitar with rain-like delay, one koto, no drums. The same melody a child could hum, slowly, with a small brass bell once every eight bars. City at night, somebody sitting still. 70 BPM, D major. No vocals. Loop-friendly.
```
