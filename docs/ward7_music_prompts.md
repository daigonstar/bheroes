# Ward-7 music prompts (Suno and Google)

One prompt for each track Ward-7 needs. The style is **guitar-led cyberpunk metalcore with Japanese instruments**. Electric guitars carry every tune, shamisen, koto, shakuhachi and taiko play around them, and synths are kept to a faint background. All are instrumental except the boss fight, which has lyrics.

## How to use them

1. **Suno:** turn on **Instrumental**. Paste the Suno prompt into **Styles**, and paste this into **Exclude styles**: `synth lead, synthwave, EDM, arpeggiator, techno, vocals, screaming, speech, fade out`. Using the tracks in a game needs a paid Suno plan at the time you download them.
2. **Google (Lyria):** paste the Google prompt as it is. Check Google's terms for commercial use, which I haven't confirmed.
3. Make a few versions and pick one whose middle is steady. To loop it cleanly, cut from the start of one bar to the start of another, 60 to 120 seconds later, and check the join by ear.
4. Save it under the file name in the table (`.ogg` is best, `.mp3` and `.wav` work) in `assets/music/`. The game plays it with no code to change. Intros and loop points are in [dev/music.md](dev/music.md).

If a version still comes out too electronic, put `electric guitars, real drums, live band` at the very start of the prompt. The first words count the most.

**In the game now:** all eight tracks, made by Robb from these prompts on 23 December 2026. `ward7_rooftops` "Wet Roof Loop", `ward7_street` "End of the Street", `ward7_killing_floor` "Wrong Loop", `ward7_tower` "Rising Tension" `boss_relay_captain` "Blossoms in the Ash", and `ward7_yard`, `ward7_cold_store` and `ward7_oath_hall`. Each one's ending rings out over its own opening, then it carries on from the **Loop Offset** in Godot's Import tab. To replace one, overwrite the file and set Loop Offset back to 0.

| File name | Plays in | Speed | Key |
|---|---|---|---|
| `ward7_rooftops` | The rooftops, cranes and relay crown | 144 BPM | F minor |
| `ward7_street` | Tenement Row, the street and night market | 96 BPM | F minor |
| `ward7_killing_floor` | Inside the slaughterhouse | 120 BPM | C minor |
| `ward7_tower` | The climb up the relay tower | 160 BPM | E minor |
| `boss_relay_captain` | The relay captain fight | 160 BPM | C minor |
| `ward7_yard` | The Freight Canyon, the container yard | 132 BPM | D minor |
| `ward7_cold_store` | The Cold Store | 72 BPM | C minor |
| `ward7_oath_hall` | The Oath Hall | 140 BPM | C sharp minor |

The speeds and keys are my suggestion. `ward7_rooftops` carries on from Cinder Ward's rooftop track, and `ward7_street` shares its key because the game fades from one to the other when you go down to the street.

## `ward7_rooftops`: The rooftops, cranes and relay crown

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, Japanese instruments, dark cyberpunk mood, instrumental, 144 BPM, F minor, fast, driving, running over wet roofs. Twin down-tuned electric guitars carry the whole track: fast palm-muted chugs under a singing harmonised lead guitar melody in the Japanese hirajoshi scale. Tsugaru shamisen plays rapid picked runs that answer the lead guitar. Tight double-kick drums, growling bass guitar, taiko hits on the big accents. Wide half-time chorus with open guitar chords. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band with traditional Japanese instruments, for a dark cyberpunk action video game. 144 BPM, in F minor. Mood: fast, driving, running over wet roofs. Twin down-tuned electric guitars carry the whole track: fast palm-muted chugs under a singing harmonised lead guitar melody in the Japanese hirajoshi scale. Tsugaru shamisen plays rapid picked runs that answer the lead guitar. Tight double-kick drums, growling bass guitar, taiko hits on the big accents. Wide half-time chorus with open guitar chords.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Shamisen and guitar intro] -> [Palm-muted riff] -> [Harmonised lead guitar] -> [Half-time chorus] -> [Shamisen and guitar trade] -> [Main riff].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `ward7_street`: Tenement Row, the street and night market

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, Japanese instruments, dark cyberpunk mood, instrumental, 96 BPM, F minor, warm, worn, people still living here. Clean and lightly overdriven electric guitar picks a slow, bluesy melody in the hirajoshi scale, with koto plucking the notes in between and a soft shakuhachi flute phrase now and then. Round bass guitar, dusty laid-back drums. Heavy distorted guitar swells underneath for a few bars, like trouble at the end of the street, then falls away. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band with traditional Japanese instruments, for a dark cyberpunk action video game. 96 BPM, in F minor. Mood: warm, worn, people still living here. Clean and lightly overdriven electric guitar picks a slow, bluesy melody in the hirajoshi scale, with koto plucking the notes in between and a soft shakuhachi flute phrase now and then. Round bass guitar, dusty laid-back drums. Heavy distorted guitar swells underneath for a few bars, like trouble at the end of the street, then falls away.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Clean guitar and koto] -> [Slow groove] -> [Shakuhachi phrase] -> [Distorted guitar swell] -> [Clean guitar and koto].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `ward7_killing_floor`: Inside the slaughterhouse

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, Japanese instruments, dark cyberpunk mood, instrumental, 120 BPM, C minor, cold, heavy, wrong. Slow, crushing drop-C guitar riffs with long silences between them, scraping pick slides and dissonant bent notes. Sparse, detuned koto plucks hang in the gaps. Deep taiko and metal impacts for percussion, distorted bass guitar. Sorrowful and claustrophobic, never playful. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band with traditional Japanese instruments, for a dark cyberpunk action video game. 120 BPM, in C minor. Mood: cold, heavy, wrong. Slow, crushing drop-C guitar riffs with long silences between them, scraping pick slides and dissonant bent notes. Sparse, detuned koto plucks hang in the gaps. Deep taiko and metal impacts for percussion, distorted bass guitar. Sorrowful and claustrophobic, never playful.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Lone koto] -> [Crushing riff] -> [Silence and scrapes] -> [Heavier riff] -> [Lone koto].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `ward7_tower`: The climb up the relay tower

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, Japanese instruments, dark cyberpunk mood, instrumental, 160 BPM, E minor, rising tension that never lands. A single palm-muted electric guitar starts alone and every eight bars another part joins: taiko, second guitar, double-time drums, racing shamisen, then a climbing tremolo-picked lead guitar in the hirajoshi scale. Relentless and always rising. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band with traditional Japanese instruments, for a dark cyberpunk action video game. 160 BPM, in E minor. Mood: rising tension that never lands. A single palm-muted electric guitar starts alone and every eight bars another part joins: taiko, second guitar, double-time drums, racing shamisen, then a climbing tremolo-picked lead guitar in the hirajoshi scale. Relentless and always rising.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Single guitar] -> [Taiko joins] -> [Second guitar and drums] -> [Shamisen joins] -> [Tremolo lead guitar climb] -> [Full band].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `boss_relay_captain`: "Blossoms in the Ash", the relay captain fight

This one has **vocals**, like "Embers of Cinder Ward" in the Archon Escort fight. The captain screams the verses, and the clean chorus belongs to the duel itself.

In Suno, turn **Instrumental off**. Google takes the same lyrics under its own prompt.

**Suno, Styles box**

```text
guitar-driven cyberpunk metalcore with vocals, live band, down-tuned electric guitars, Japanese instruments, character-action boss battle anthem, 160 BPM, C minor. Male harsh screamed verses, spat fast like sword strikes; huge soaring clean male chorus, melodic and heroic; gang shouts. Twin drop-C guitars carry everything: ferocious palm-muted riffing, precise double-kick, a harmonised lead hook under the chorus. Furious Tsugaru shamisen trades phrases with the lead guitar like two blades. Taiko on the big accents, sharp shakuhachi blasts, quiet koto in the bridge. One crushing half-time breakdown, then a shred duel of guitar against shamisen, then full speed again. Vocals and guitars loudest, punchy organic mix, only a faint synth pad far in the background
```

**Suno, Exclude styles**

```text
synth lead, synthwave, EDM, arpeggiator, techno, dubstep, trap, rap, pop, fade out
```

**Suno, Lyrics box**

```text
[Intro]
[Taiko call, sharp shamisen strikes]
(Hah! Hah!)
[Explosive drop-C guitar riff]

[Verse 1]
[Harsh screamed vocals]
RAIN ON THE RAIL! RED ON THE TILE!
SCAVENGERS, YOU CLIMBED A WHILE!
EVERY ROOF FROM THE ROW TO THE CRANES
FLIES MY COLOURS! FEEDS MY FLAMES!
SIXTH DAY COMES AND THE LANTERNS DIE!
PAY ME IN COPPER, OR PAY ME IN KIND!

[Pre-Chorus]
[Gang shouts over taiko]
ONE NAME! (OURS!)
ONE STREET! (OURS!)
ONE DEBT! (YOURS!)
[Harsh scream]
NOW DRAW!

[Chorus]
[Soaring clean vocals, harmonised lead guitar]
Blossoms in the ash, falling where we stand,
One breath, one blade, one borrowed hand!
Faster than the thunder, faster than the rain,
But the wind still carries every stolen name!
Blossoms in the ash, scattered on the sky,
Only one is walking off this roof tonight!

[Post-Chorus]
[Shamisen and lead guitar trade phrases]
[Harsh scream]
散れ！ (CHIRE!)

[Verse 2]
[Harsh screamed vocals, fast double-kick]
I SOLD THIS STREET FOR A FASTER HAND!
LIGHTNING STITCHED IN A TIRED MAN!
PAID IT UPWARD! PAID IT ALL!
THEY SENT ME WIRE AND WATCHED ME CRAWL!
SOMEBODY DIED IN THE SPEED I WEAR!
BLINK, LITTLE RONIN! I'M ALREADY THERE!

[Pre-Chorus]
[Gang shouts over taiko]
ONE NAME! (OURS!)
ONE STREET! (OURS!)
ONE DEBT! (YOURS!)
[Harsh scream]
STEEL ON STEEL!

[Chorus]
[Soaring clean vocals, harmonised lead guitar]
Blossoms in the ash, falling where we stand,
One breath, one blade, one borrowed hand!
Faster than the thunder, faster than the rain,
But the wind still carries every stolen name!
Blossoms in the ash, scattered on the sky,
Only one is walking off this roof tonight!

[Bridge]
[Quiet koto and clean guitar, distant shakuhachi]
[Soft clean vocal]
Forty-two doors, and the lights are few...
Who lived upstairs? I never knew...
[Snare build, rising harsh scream]
DON'T ASK ME WHAT THE NAMES ARE FOR!

[Breakdown]
[Brutal half-time breakdown, taiko ensemble, guttural screams]
OVERCLOCK!
BURN THE NERVE!
THESE HANDS MOVE BEFORE I DO!
WHOSE HANDS?
WHOSE BLADE?
散れ！ 散れ！ (CHIRE! CHIRE!)
WHOSE! HANDS! ARE! THESE!

[Solo]
[Shredding lead guitar duels Tsugaru shamisen, double-kick]

[Final Chorus]
[Soaring clean vocals with harsh screamed backing, maximum intensity]
Blossoms in the ash, falling where we stand!
(FALLING WHERE WE STAND!)
One breath, one blade, no more borrowed hand!
Faster than the thunder, louder than the rain,
Now the whole Row's calling every stolen name!
(SAY THEIR NAMES!)
Blossoms in the ash, burning up the sky,
Only one is walking off this roof tonight!

[Outro]
[Main riff, taiko hits, harsh screams]
ONE NAME!
ONE STREET!
OFF MY ROOF!
[Sudden sharp final impact]
```

**Google**

```text
Guitar-driven cyberpunk metalcore with vocals, played by a live band with traditional Japanese instruments: a boss battle anthem for a sword duel on a rooftop in the rain. 160 BPM, in C minor. Male harsh screamed verses, a huge soaring clean male chorus, and gang shouts. Twin down-tuned electric guitars carry everything: ferocious palm-muted riffing, precise double-kick drums and a harmonised lead hook under the chorus. A furious Tsugaru shamisen trades phrases with the lead guitar like two blades. Taiko on the big accents, sharp shakuhachi blasts, quiet koto in the bridge, one crushing half-time breakdown.
The vocals and electric guitars are the loudest parts. Synths only as a faint background pad, no synth lead, no arpeggios. Full-length song, no fade out.

Lyrics:
(paste the lyrics above here)
```

**Where the words come from**

| Line | In the game |
|---|---|
| "Scavengers", "off my roof" | the captain's first line in the fight |
| "Sixth day", "pay me in copper" | the Red Circuit's rent notice in the flats |
| "One name, one street, one debt" | the oath painted on the Oath Hall's wall |
| "Paid it upward", "they sent me wire" | the street ledger: everything goes up, used reflex rigs come back |
| "Borrowed hand", "somebody died in the speed I wear" | the stolen Broken Skulls implants Kuro comes to take back |
| "Forty-two doors" | the Block 9 register |
| "What the names are for" | the last, underlined line of the ledger |
| "Overclock" | the captain's second phase, at half health |
| "Chire" (散れ, "scatter", said to falling petals) | the mission's name, Blossoms in the Ash |

The song never says who "upward" is or why anyone wants the names, so it gives nothing away this early.

## `ward7_yard`: The Freight Canyon, the container yard

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, Japanese instruments, dark cyberpunk mood, instrumental, 132 BPM, D minor, wide, heavy, swinging steel. Mid-tempo groove metal guitar riff with the slow swing of a crane, thick bass guitar, big open drums. Taiko and struck-metal percussion like containers landing. A shakuhachi flute calls over the riff like a far-off ship, and the lead guitar bends the same tune back. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band with traditional Japanese instruments, for a dark cyberpunk action video game. 132 BPM, in D minor. Mood: wide, heavy, swinging steel. Mid-tempo groove metal guitar riff with the slow swing of a crane, thick bass guitar, big open drums. Taiko and struck-metal percussion like containers landing. A shakuhachi flute calls over the riff like a far-off ship, and the lead guitar bends the same tune back.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Struck metal and taiko] -> [Groove riff] -> [Shakuhachi call] -> [Lead guitar answer] -> [Groove riff].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `ward7_cold_store`: The Cold Store

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, Japanese instruments, dark cyberpunk mood, instrumental, 72 BPM, C minor, quiet, sad, breath on cold glass. Sparse, lonely clean electric guitar with long echo, answered by a slow koto in the Japanese in scale. A distant, breathy shakuhachi. No drums until halfway, then only a soft heartbeat taiko. One gentle swell of distorted guitar near the end that fades back to the clean guitar. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band with traditional Japanese instruments, for a dark cyberpunk action video game. 72 BPM, in C minor. Mood: quiet, sad, breath on cold glass. Sparse, lonely clean electric guitar with long echo, answered by a slow koto in the Japanese in scale. A distant, breathy shakuhachi. No drums until halfway, then only a soft heartbeat taiko. One gentle swell of distorted guitar near the end that fades back to the clean guitar.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Clean guitar] -> [Koto answers] -> [Shakuhachi] -> [Heartbeat taiko and guitar swell] -> [Clean guitar].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `ward7_oath_hall`: The Oath Hall

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, Japanese instruments, dark cyberpunk mood, instrumental, 140 BPM, C sharp minor, a ceremony before a hard fight. Ceremonial taiko ensemble and wooden clappers, then a stomping down-tuned guitar riff locked to the taiko. Low shamisen doubles the guitar riff note for note. Snarling bass guitar, a menacing lead guitar line in the hirajoshi scale, and a tight breakdown that lands like a gavel. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band with traditional Japanese instruments, for a dark cyberpunk action video game. 140 BPM, in C sharp minor. Mood: a ceremony before a hard fight. Ceremonial taiko ensemble and wooden clappers, then a stomping down-tuned guitar riff locked to the taiko. Low shamisen doubles the guitar riff note for note. Snarling bass guitar, a menacing lead guitar line in the hirajoshi scale, and a tight breakdown that lands like a gavel.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Taiko ceremony] -> [Stomping riff with shamisen] -> [Menacing lead guitar] -> [Gavel breakdown] -> [Stomping riff].
Full-length track, steady energy, no fade out. Instrumental only.
```
