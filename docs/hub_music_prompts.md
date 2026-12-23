# Bunker hub: music prompts (Suno and Google)

**In the game now:** "Safehouse Protocol", made by Robb with Suno on 23 December 2026.
Its ending rings out over its own quiet opening, then it carries on from 5.17
seconds (the **Loop Offset** in Godot's Import tab). To replace it, overwrite
`assets/music/hub.ogg` and set Loop Offset back to 0.

The bunker plays one track in every room, the slot called `hub`. Style for the whole game (Robb): **cyberpunk metalcore**.

The bunker is where the crew rests between fights, so this is the same band
after the show: the same down-tuned guitars, played clean and quiet, with one
heavier lift in the middle. It's written at 136 BPM in F minor because the
Noodle Street track right above it measures about the same, so walking from one
to the other should feel natural.

## 1. `hub`: the main version

### Suno

Custom mode, newest model, **Instrumental** on. Paste this into **Styles**:

```text
Instrumental cyberpunk metalcore, calm and moody, safehouse theme for a dark video game. 136 BPM with a half-time feel, F minor. Clean down-tuned electric guitar arpeggios with chorus and long reverb, soft palm-muted chugs far back in the mix, warm round bass, slow half-time live drums with rim clicks and brushed hats. Dusty analog synth pads, a small music-box synth melody, faint radio static, rain on metal. Tired but hopeful, late night, a warm light underground. Builds gently to one restrained heavy section with wide distorted guitars holding long chords under the same melody, no breakdown, then settles back to the opening guitar figure. Simple memorable motif, steady energy, made to loop under gameplay, clean modern mix.
```

Paste this into **Exclude styles** (under More Options):

```text
vocals, screaming, choir, EDM drop, dubstep, trap, guitar solo, fade out, orchestral
```

### Google (Lyria, in Gemini)

Ask for a full-length track, not a 30-second clip:

```text
Cyberpunk metalcore, calm and moody. Create a full-length instrumental track for the safehouse in a dark cyberpunk video game, where the heroes rest between fights. 136 BPM with a half-time feel, in F minor.

Instruments: clean down-tuned electric guitar arpeggios with chorus and long reverb, soft palm-muted guitar chugs in the background, warm bass, slow half-time live drums with rim clicks, dusty analog synth pads, a small music-box synth melody, faint radio static and rain.

Structure: [Intro] clean guitar alone -> [Theme A] bass, slow drums and the synth melody join -> [Theme B] pads open up, melody answers the guitar -> [Lift] wide distorted guitars hold long chords under the same melody, heavy but restrained, no breakdown -> [Theme A] back to the clean guitar figure, ending at the same energy it began with.

Mood: tired but hopeful, late night, a warm light underground. Keep the ending steady with no fade out. Instrumental only, no vocals.
```

## 2. `hub`: a heavier version

For the same slot, if the first feels too gentle beside the rest of the game.
Make both and keep the one you like.

### Suno

```text
Instrumental cyberpunk metalcore, mid-tempo groove, underground hideout theme for a dark video game. 136 BPM, F minor. Tight down-tuned palm-muted guitar riff at medium intensity, gritty distorted bass, punchy live drums with a laid-back half-time groove, pulsing analog synth arpeggio, glitchy percussion, neon synth lead doubling the guitar hook. Clean reverb guitar verses, warm gritty choruses. Confident, close-knit crew, planning the next job. Catchy riff, steady energy, short sections, made to loop under gameplay and dialogue, no big breakdown, clean modern mix with room for sound effects.
```

Exclude styles:

```text
vocals, screaming, choir, EDM drop, dubstep, trap, long guitar solo, fade out, orchestral
```

### Google

```text
Cyberpunk metalcore, mid-tempo groove. Create a full-length instrumental track for a crew's underground hideout in a dark cyberpunk video game. 136 BPM, in F minor.

Instruments: tight down-tuned palm-muted guitar riff at medium intensity, gritty bass, punchy live drums with a laid-back half-time groove, pulsing analog synth arpeggio, glitchy percussion, a neon synth lead doubling the guitar hook.

Structure: [Intro] synth arpeggio and muted guitar -> [Riff] full band, medium intensity -> [Verse] clean reverb guitar, drums thin out -> [Riff] with the synth lead on top -> [Verse] quieter -> [Riff] ending at the same energy as the first one.

Mood: confident, close-knit, planning the next job. No big breakdown, no fade out. Instrumental only, no vocals.
```

## Picking a take

- Play it quietly for five minutes while doing something else. Hub music is
  heard for a long time, so pass on any take with a hook that nags.
- It has to sit under talking and menus. If the drums or lead jump out, add
  "background music, soft drums" and try again.
- If a take is too heavy, take out "distorted guitars" first. If it isn't metal
  enough, add "metalcore" once more near the end.
- Don't put real band names in the prompt. Describe the sound instead.

## Put it in the game

1. Download it (WAV if your plan has it, otherwise MP3).
2. Trim any silence at both ends, and cut on a bar line. These tools don't make
   perfect loops, so the join needs a check by ear.
3. Name it `hub.ogg`, `hub.mp3` or `hub.wav` and drop it in `assets/music/`.
4. Open `scenes/hub/safehouse.tscn` and press F6.

Loop points and intros are covered in [dev/music.md](dev/music.md).

## Before you sell the game

- **Suno** gives [commercial rights, games included](https://help.suno.com/en/articles/9601665),
  to songs downloaded while you're on a paid plan. Make the final version on one.
- **Google:** check the terms of the plan you use. They weren't checked for this page.
- Keep a note of which tool, plan and date made each track. Some game stores ask
  about AI-made content.
