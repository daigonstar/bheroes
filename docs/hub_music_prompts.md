# Bunker hub: music prompts (Suno and Google)

**In the game now:** "Safehouse Protocol", made by Robb with Suno on 23 December 2026.
Its ending rings out over its own quiet opening, then it carries on from 5.17
seconds (the **Loop Offset** in Godot's Import tab). To replace it, overwrite
`assets/music/hub.ogg` and set Loop Offset back to 0.

The bunker plays one track in every room, the slot called `hub`. Style for the whole game (Robb): **cyberpunk metalcore**, led by guitars, with synths
kept to a faint background.

The bunker is where the crew rests between fights, so this is the same band
after the show: the same down-tuned guitars, played clean and quiet, with one
heavier lift in the middle. It's written at 136 BPM in F minor because the
Noodle Street track right above it measures about the same, so walking from one
to the other should feel natural.

## 1. `hub`: the main version

### Suno

Custom mode, newest model, **Instrumental** on. Paste this into **Styles**:

```text
Instrumental cyberpunk metalcore, guitar-driven, calm and moody, safehouse theme for a dark video game. 136 BPM with a half-time feel, F minor. Two real electric guitars carry everything: a clean down-tuned arpeggio with chorus and long reverb, and a second guitar playing the slow, memorable lead melody with bends and light vibrato. Soft palm-muted chugs underneath, warm picked bass, slow half-time live drums with rim clicks. Tired but hopeful, late night, a warm light underground. Builds gently to one restrained heavy section where wide distorted rhythm guitars hold long chords and the lead guitar sings the same melody in harmony, no breakdown, then settles back to the opening clean guitar figure. Only a faint low drone and radio static behind the band. Steady energy, made to loop under gameplay, organic live-band mix, guitars loud and up front.
```

Paste this into **Exclude styles** (under More Options):

```text
vocals, screaming, choir, synth lead, synthwave, arpeggiated synth, synth pads, EDM drop, dubstep, trap, orchestral, fade out
```

### Google (Lyria, in Gemini)

Ask for a full-length track, not a 30-second clip:

```text
Guitar-driven cyberpunk metalcore, calm and moody. Create a full-length instrumental track for the safehouse in a dark cyberpunk video game, where the heroes rest between fights. 136 BPM with a half-time feel, in F minor.

Instruments: electric guitars lead the whole track. A clean down-tuned guitar arpeggio with chorus and long reverb, a second electric guitar playing the main melody with bends and light vibrato, soft palm-muted chugs, warm picked bass, slow half-time live drums with rim clicks. The only electronic sounds are a faint low drone and radio static, very quiet.

Structure: [Intro] clean guitar alone -> [Theme A] bass and slow drums join, lead guitar plays the melody -> [Theme B] the two guitars answer each other -> [Lift] wide distorted guitars hold long chords, lead guitars play the melody in harmony, heavy but restrained, no breakdown -> [Theme A] back to the clean guitar figure, ending at the same energy it began with.

Mood: tired but hopeful, late night, a warm light underground. Live-band sound with the guitars loudest in the mix. Keep the ending steady with no fade out. Instrumental only, no vocals.
```

## 2. `hub`: a heavier version

For the same slot, if the first feels too gentle beside the rest of the game.
Make both and keep the one you like.

### Suno

```text
Instrumental cyberpunk metalcore, riff-driven, mid-tempo groove, underground hideout theme for a dark video game. 136 BPM, F minor. Tight down-tuned palm-muted guitar riff at medium intensity, dual rhythm guitars panned wide, a second guitar playing a catchy lead hook with harmonised layers and pinch harmonics, gritty picked bass, punchy live drums with a laid-back half-time groove. Clean reverb guitar verses, warm gritty guitar choruses. A little glitchy percussion for the cyberpunk edge, kept low in the mix. Confident, close-knit crew, planning the next job. Steady energy, short sections, made to loop under gameplay and dialogue, no big breakdown, organic live-band mix, guitars loud and up front with room for sound effects.
```

Exclude styles:

```text
vocals, screaming, choir, synth lead, synthwave, arpeggiated synth, synth pads, EDM drop, dubstep, trap, orchestral, fade out
```

### Google

```text
Riff-driven cyberpunk metalcore, mid-tempo groove. Create a full-length instrumental track for a crew's underground hideout in a dark cyberpunk video game. 136 BPM, in F minor.

Instruments: electric guitars lead the whole track. Tight down-tuned palm-muted riff on dual rhythm guitars, a lead guitar with a catchy harmonised hook, gritty picked bass, punchy live drums with a laid-back half-time groove. A little glitchy percussion, low in the mix, is the only electronic sound.

Structure: [Intro] muted guitar alone -> [Riff] full band, medium intensity -> [Verse] clean reverb guitar, drums thin out -> [Riff] with the lead guitar hook on top -> [Verse] quieter -> [Riff] ending at the same energy as the first one.

Mood: confident, close-knit, planning the next job. Live-band sound with the guitars loudest in the mix. No big breakdown, no fade out. Instrumental only, no vocals.
```

## Picking a take

- Play it quietly for five minutes while doing something else. Hub music is
  heard for a long time, so pass on any take with a hook that nags.
- It has to sit under talking and menus. If the drums or lead jump out, add
  "background music, soft drums" and try again.
- If a take still comes out synth-heavy, delete the word "cyberpunk" and make it
  again. That word tends to pull in synths, and the guitars matter more.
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
