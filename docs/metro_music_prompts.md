# Flooded metro music prompts (Suno and Google)

One prompt for each track Chapter 3 needs. The style is **guitar-led cyberpunk metalcore with a choir under the floor**: electric guitars carry every tune, a station chime and a hymn run through the main route, and synths are kept to a faint background. All are instrumental except the boss, which has lyrics.

## How to use them

1. **Suno:** turn on **Instrumental**. Paste the Suno prompt into **Styles**, and paste this into **Exclude styles**: `synth lead, synthwave, EDM, arpeggiator, techno, lead vocals, screaming, speech, fade out`. Using the tracks in a game needs a paid Suno plan at the time you download them.
2. **Google (Lyria):** paste the Google prompt as it is. Check Google's terms for commercial use, which I haven't confirmed.
3. Make a few versions and pick one whose middle is steady. To loop it cleanly, cut from the start of one bar to the start of another, 60 to 120 seconds later, and check the join by ear.
4. Save it under the file name in the table (`.ogg` is best, `.mp3` and `.wav` work) in `assets/music/`. The game plays it with no code to change. Intros and loop points are in [dev/music.md](dev/music.md).

If a version still comes out too electronic, put `electric guitars, real drums, live band` at the very start of the prompt. The first words count the most.

The boss song, "Keep the Shell" (`boss_glass_choir`), is in the game (Robb, 23 December 2026). It plays whole, and its last chord rings on under the opening as it starts again. **The other seven are still to make**; until then those places [borrow a finished track](dev/music.md#borrowed-tracks).

| File name | Plays in | Speed | Key |
|---|---|---|---|
| `metro_hall` | The station hall, and the stairs behind the shrine | 124 BPM | C# minor |
| `metro_tunnel` | The Choir tunnel | 136 BPM | C# minor |
| `metro_nave` | The server hall, up to the shrine | 88 BPM | C# minor |
| `boss_glass_choir` (done) | The trap at the Loom shrine | 170 BPM | C# minor |
| `metro_concourse` | The Dry Concourse | 84 BPM | E major |
| `metro_pumps` | The Pump Rooms | 112 BPM | B minor |
| `metro_robing` | The Robing Cars | 72 BPM | F# minor |
| `metro_halt` | Meridian Halt | 118 BPM | A major |

The speeds and keys are my suggestion. The hall, the tunnel, the server hall and the boss share a key because the game fades from one to the next as you walk.

## `metro_hall`: The station hall

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood in a flooded metro station, instrumental, 124 BPM, C# minor, empty, late, something humming below. A palm-muted guitar riff keeps time like a train over rail joints, two hits and a gap, two hits and a gap. A clean electric guitar with long echo plays a falling three-note station chime above it. Growling bass guitar, tight live drums with a ticking hi-hat. The lead guitar picks up the chime, bends it out of shape and carries it into a heavy half-time chorus. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a flooded metro station that a cult lives in. 124 BPM, in C# minor. Mood: empty, late, something humming below. A palm-muted guitar riff keeps time like a train over rail joints, two hits and a gap, two hits and a gap. A clean electric guitar with long echo plays a falling three-note station chime above it. Growling bass guitar, tight live drums with a ticking hi-hat. The lead guitar picks up the chime, bends it out of shape and carries it into a heavy half-time chorus.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Three-note chime on clean guitar] -> [Rail-joint riff] -> [Lead guitar melody] -> [Half-time chorus] -> [Rail-joint riff].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `metro_tunnel`: The Choir tunnel

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood in a flooded metro station, instrumental, 136 BPM, C# minor, walking towards voices you should walk away from. The rail-joint riff again, lower and tighter, with a second guitar playing the same notes a fraction late, so everything seems to have a shadow. Wordless low male choir hum far behind the guitars. Rolling tom-heavy drums, bass guitar slides. The lead guitar holds long feedback notes that turn into a grinding, stop-start breakdown. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a flooded metro station that a cult lives in. 136 BPM, in C# minor. Mood: walking towards voices you should walk away from. The rail-joint riff again, lower and tighter, with a second guitar playing the same notes a fraction late, so everything seems to have a shadow. Wordless low male choir hum far behind the guitars. Rolling tom-heavy drums, bass guitar slides. The lead guitar holds long feedback notes that turn into a grinding, stop-start breakdown.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Two guitars slightly apart] -> [Low riff with toms] -> [Feedback lead guitar] -> [Stop-start breakdown] -> [Low riff with toms].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `metro_nave`: The server hall

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood in a flooded metro station, instrumental, 88 BPM, C# minor, a cathedral that is listening. Huge slow doom-metal guitar chords, each left to ring until it nearly dies. Between them a clean guitar picks a small hymn-like melody, beautiful and very slightly wrong. Church-organ weight, but played entirely by layered distorted guitars. Sparse drums like doors closing. Wordless distant choir hum answers every fourth chord. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a flooded metro station that a cult lives in. 88 BPM, in C# minor. Mood: a cathedral that is listening. Huge slow doom-metal guitar chords, each left to ring until it nearly dies. Between them a clean guitar picks a small hymn-like melody, beautiful and very slightly wrong. Church-organ weight, but played entirely by layered distorted guitars. Sparse drums like doors closing. Wordless distant choir hum answers every fourth chord.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Clean hymn guitar] -> [Huge slow chords] -> [Lead guitar takes the hymn] -> [Heaviest chords] -> [Clean hymn guitar].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `boss_glass_choir`: "Keep the Shell", the trap at the Loom shrine

This one has **vocals**. The Cantor preaches, the Choir sings the chorus, and one furious voice won't have it. The chorus should be the prettiest thing in the chapter: that is the trap. In Suno, turn **Instrumental off**. Google takes the same lyrics under its own prompt.

**Suno, Styles box**

```text
guitar-driven cyberpunk metalcore with vocals, live band, down-tuned electric guitars, character-action boss battle anthem, 170 BPM, C# minor. A calm, velvety low male voice preaches like a kind priest, a whispering choir repeating every line a moment too late. A fierce female voice screams back at him in the pre-chorus. Enormous, beautiful, singable chorus sung by the whole choir, too lovely to trust. Twin drop-tuned guitars carry everything: bell-like harmonics in the intro, frantic palm-muted riffing, galloping double-kick, guitar chords that toll like church bells. One total stop to silence, one clean voice alone, then a crushing breakdown and a blazing guitar solo. Seductive, sorrowful, furious. Vocals and guitars loudest, punchy organic mix, only a faint synth pad far in the background
```

**Suno, Exclude styles**

```text
synth lead, synthwave, EDM, arpeggiator, techno, dubstep, trap, rap, pop, autotune, fade out
```

**Suno, Lyrics box**

```text
[Intro]
[Guitar harmonics ringing like glass bells]
[Whispering choir, each voice slightly late]
Give the memory... keep the shell...
(keep the shell... the shell...)
[Full band explodes]

[Verse 1]
[Calm low male voice, almost tender]
You carry so much, it must be heavy
Set it on the water, let it go
A name is only something they can call you
A face is only something they can know
[Fast palm-muted guitars]
Look at my hands, they never tremble
Look in the mirror, no one's there
I gave the fire, I gave the kitchen
I gave my mother's name to the air!

[Pre-Chorus]
[Fierce screamed female vocals, choir answering calmly]
THAT WASN'T YOURS TO TAKE! (Give the memory.)
THAT WASN'T YOURS TO BREAK! (Keep the shell.)
SAY YOUR NAME!
[Whisper]
...Which one?

[Chorus]
[Whole choir, soaring, beautiful]
Kneel in the black water, kneel and be still!
The Loom remembers, the Loom always will!
Nobody's grieving, nobody's cold,
Nobody's anyone, nobody's old!
Give up the memory, keep the shell!
Sing with us, sing with us, toll like a bell!

[Post-Chorus]
[Guitar chords toll four times]
(One... late... one... late...)

[Verse 2]
[Low male voice, double-kick]
Forty-one voices, one single sentence
A quarter-second out of time
Every one of them walked down smiling
Every one of them stood in line
[Voice begins to crack]
There was a dog, I think, there was a garden
There was a song up on a hill
I put them all in glass to keep them
I never look, I never will!

[Pre-Chorus]
[Fierce screamed female vocals, choir answering calmly]
THEY'RE SOMEBODY'S BROTHER! (Give the memory.)
THEY'RE SOMEBODY'S HOME! (Keep the shell.)
SAY YOUR NAME!
[Whisper]
...I had one.

[Chorus]
[Whole choir, soaring, beautiful]
Kneel in the black water, kneel and be still!
The Loom remembers, the Loom always will!
Nobody's grieving, nobody's cold,
Nobody's anyone, nobody's old!
Give up the memory, keep the shell!
Sing with us, sing with us, toll like a bell!

[Break]
[Everything stops. Total silence for one bar]
[One clean unaccompanied voice]
The water isn't falling.
Look up.

[Breakdown]
[Brutal half-time breakdown, screamed]
BREAK! THE! GLASS!
RING! THE! BELL!
THERE'S SOMEBODY LEFT INSIDE THE SHELL!
BREAK! THE! GLASS!
[Low male voice, lost]
I can't hear them
[Scream]
GOOD!

[Solo]
[Blazing lead guitar takes the chorus melody and sets it free]

[Final Chorus]
[Choir falling apart, one screaming voice over the top]
Kneel in the black water... (GET UP! GET UP!)
The Loom remembers... (SO DO WE!)
Somebody's grieving! Somebody's cold!
Somebody's someone! Somebody's old!
KEEP YOUR MEMORY! CRACK THE SHELL!
Sing it out, sing it out, break like a bell!

[Outro]
[Main riff, then only glass harmonics]
[Low male voice, very quiet]
What was I called?
[One bell. Sudden end]
```

**Google**

```text
Guitar-driven cyberpunk metalcore with vocals, played by a live band: a boss battle anthem for a fight against the leader of a cult in a flooded server hall. 170 BPM, in C# minor. A calm, velvety low male voice preaches like a kind priest while a whispering choir repeats each line a moment too late, and a fierce female voice screams back. The chorus is sung by the whole choir: huge, beautiful and too lovely to trust. Twin down-tuned electric guitars carry everything, with bell-like harmonics, galloping double-kick drums and guitar chords that toll like church bells. One total stop to silence, then a crushing half-time breakdown and a blazing guitar solo. Seductive, sorrowful and furious.
The vocals and electric guitars are the loudest parts. Synths only as a faint background pad, no synth lead, no arpeggios. Full-length song, no fade out.

Lyrics:
(paste the lyrics above here)
```

**Where the words come from**

| Line | In the game |
|---|---|
| "Give the memory, keep the shell", "The Loom remembers" | the Choir's own creed, from Episode 3 |
| "You carry so much, it must be heavy" | the Cantor's first line at the shrine |
| "I gave the fire, I gave the kitchen" | Davi in the Robing Cars, who gave away a fire first and then his family's kitchen |
| "Forty-one voices", "a quarter-second out of time" | what Volt counts in the tunnel |
| "Put them all in glass", "there was a dog" | the reeds in the vestry, which has a whole shelf marked "Dogs" |
| "Toll like a bell", "ring the bell" | the two glass bells you strike to break the Refrain |
| "The water isn't falling. Look up." | the drips stopping in the air, at 30% health |
| "I can't hear them", "What was I called?" | the Cantor's last lines |

It never says who comes down from the balcony, so the song gives nothing away on the clear screen.

## `metro_concourse`: The Dry Concourse

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood in a flooded metro station, instrumental, 84 BPM, E major, warm, tired, kind, people making do. A lightly overdriven electric guitar plays an easy lullaby tune with soft bends, a second guitar rocking gently underneath. Warm round bass guitar, brushed drums, a spoon tapped on a tin cup. Once in a while the whole band swells into a big, glad distorted chorus, then remembers that people are asleep and drops back down. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a flooded metro station that a cult lives in. 84 BPM, in E major. Mood: warm, tired, kind, people making do. A lightly overdriven electric guitar plays an easy lullaby tune with soft bends, a second guitar rocking gently underneath. Warm round bass guitar, brushed drums, a spoon tapped on a tin cup. Once in a while the whole band swells into a big, glad distorted chorus, then remembers that people are asleep and drops back down.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Lullaby guitar] -> [Band joins softly] -> [Glad distorted chorus] -> [Lullaby guitar].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `metro_pumps`: The Pump Rooms

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood in a flooded metro station, instrumental, 112 BPM, B minor, heavy machinery, water behind the wall. A thick groove-metal guitar riff in threes, like three pumps taking turns: thump, thump, thump. Pipe-clang percussion instead of a crash cymbal. Snarling bass guitar with a wet, bubbling wah. The lead guitar climbs one step at a time, slips back, and climbs again until it finally gets to the top. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a flooded metro station that a cult lives in. 112 BPM, in B minor. Mood: heavy machinery, water behind the wall. A thick groove-metal guitar riff in threes, like three pumps taking turns: thump, thump, thump. Pipe-clang percussion instead of a crash cymbal. Snarling bass guitar with a wet, bubbling wah. The lead guitar climbs one step at a time, slips back, and climbs again until it finally gets to the top.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Pipe clangs] -> [Three-pump riff] -> [Climbing lead guitar] -> [Heavier riff] -> [Pipe clangs].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `metro_robing`: The Robing Cars

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood in a flooded metro station, instrumental, 72 BPM, F# minor, somebody else's memories, handled gently. A clean electric guitar with tremolo plays a half-remembered song, stopping where the words would be forgotten. A second guitar finishes each line, a little too sweetly. Soft bass guitar, almost no drums, one low distorted guitar breathing underneath. Near the end the distorted guitar plays the whole song properly, once, loud and full of feeling. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a flooded metro station that a cult lives in. 72 BPM, in F# minor. Mood: somebody else's memories, handled gently. A clean electric guitar with tremolo plays a half-remembered song, stopping where the words would be forgotten. A second guitar finishes each line, a little too sweetly. Soft bass guitar, almost no drums, one low distorted guitar breathing underneath. Near the end the distorted guitar plays the whole song properly, once, loud and full of feeling.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Half-remembered guitar] -> [Second guitar answers] -> [Low distorted breath] -> [The whole song, loud] -> [Half-remembered guitar].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `metro_halt`: Meridian Halt

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood in a flooded metro station, instrumental, 118 BPM, A major, grand, hopeful, a station waking up. Bright, open, ringing electric guitar chords over a proud galloping rhythm, like an express pulling away. A twin-guitar harmony melody, soaring and a little old-fashioned, carries the tune. Driving bass guitar, big live drums, train-like snare rolls. A short nostalgic clean-guitar middle, then the full band again, brighter than before. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a flooded metro station that a cult lives in. 118 BPM, in A major. Mood: grand, hopeful, a station waking up. Bright, open, ringing electric guitar chords over a proud galloping rhythm, like an express pulling away. A twin-guitar harmony melody, soaring and a little old-fashioned, carries the tune. Driving bass guitar, big live drums, train-like snare rolls. A short nostalgic clean-guitar middle, then the full band again, brighter than before.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Snare like wheels] -> [Ringing chords] -> [Twin-guitar melody] -> [Clean guitar middle] -> [Twin-guitar melody].
Full-length track, steady energy, no fade out. Instrumental only.
```
