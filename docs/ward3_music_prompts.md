# Ward-3 music prompts (Suno and Google)

**Still to make: all eight.** One prompt for each track Ward-3 needs. The style is **guitar-led cyberpunk metalcore**, like the other wards. What makes this ward its own is *stopping*: riffs that halt and leave one note hanging, beats that go missing, a melody whose last note never comes. Synths stay a faint background. Everything is instrumental except the boss fight, which has lyrics.

Until a track is in, the game [borrows a finished one](dev/music.md#borrowed-tracks), so do them in any order. If you only want to make two, make `boss_chrono` and `ward3_scar`.

## How to use them

1. **Suno:** turn on **Instrumental**. Paste the Suno prompt into **Styles**, and paste this into **Exclude styles**: `synth lead, synthwave, EDM, arpeggiator, techno, vocals, screaming, speech, fade out`. Using the tracks in a game needs a paid Suno plan at the time you download them.
2. **Google (Lyria):** paste the Google prompt as it is. Check Google's terms for commercial use, which I haven't confirmed.
3. Make a few versions and pick one whose middle is steady. To loop it cleanly, cut from the start of one bar to the start of another, 60 to 120 seconds later, and check the join by ear.
4. Save it under the file name in the table (`.ogg` is best, `.mp3` and `.wav` work) in `assets/music/`. The game plays it with no code to change. Intros and loop points are in [dev/music.md](dev/music.md).

If a version comes out too electronic, put `electric guitars, real drums, live band` at the very start of the prompt. The first words count the most.

| Done | File name | Plays in | Speed | Key |
|---|---|---|---|---|
| [ ] | `ward3_barrier` | Hikari Barrier and the relay yard | 96 BPM | D minor |
| [ ] | `ward3_avenue` | Brick Avenue | 138 BPM | D minor |
| [ ] | `ward3_intake` | Intake Square, the clinic vans | 116 BPM | C minor |
| [ ] | `ward3_scar` | The Scar Rim, the Fractured Crossing and the Stopped Square | 148 BPM | F sharp minor |
| [ ] | `ward3_tenements` | The Tenement Walkways | 92 BPM | G major |
| [ ] | `ward3_exchange` | The Telephone Exchange | 108 BPM | B minor |
| [ ] | `ward3_school` | Ward-3 Primary School | 72 BPM | E flat major |
| [ ] | `boss_chrono` | The fight with Chrono | 160 BPM | F sharp minor |

The speeds and keys are my suggestion. `boss_chrono` shares its key with `ward3_scar`, because one fades into the other.

## `ward3_barrier`: Hikari Barrier and the relay yard

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 96 BPM, D minor, holding its breath, cold morning light, a street where nothing has moved for three weeks. One clean electric guitar repeats a short, slightly uneven figure like a clock that keeps missing the same tick. A low bowed bass guitar holds long notes under it and brushed live drums stay sparse. Every sixteen bars down-tuned guitars swell in with slow, wide chords and fall silent all at once, leaving only the clean figure. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 96 BPM, in D minor. Mood: holding its breath, cold morning light, a street where nothing has moved for three weeks. One clean electric guitar repeats a short, slightly uneven figure like a clock that keeps missing the same tick. A low bowed bass guitar holds long notes under it and brushed live drums stay sparse. Every sixteen bars down-tuned guitars swell in with slow, wide chords and fall silent all at once, leaving only the clean figure.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Lone ticking clean guitar] -> [Bass and brushed drums] -> [Slow heavy swell, sudden stop] -> [Clean guitar alone] -> [Ticking guitar figure].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `ward3_avenue`: Brick Avenue

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 138 BPM, D minor, determined, wary, walking faster than you want to past people who are standing still. Tight palm-muted down-tuned riff with a hard stop at the end of every fourth bar, where one ringing note hangs like a telephone nobody answers. Driving live drums with a dry snare, picked bass guitar, and a restless lead guitar melody that climbs and never quite lands. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 138 BPM, in D minor. Mood: determined, wary, walking faster than you want to past people who are standing still. Tight palm-muted down-tuned riff with a hard stop at the end of every fourth bar, where one ringing note hangs like a telephone nobody answers. Driving live drums with a dry snare, picked bass guitar, and a restless lead guitar melody that climbs and never quite lands.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Palm-muted riff with stops] -> [Full band, driving groove] -> [Climbing lead guitar] -> [Half-time heavy section] -> [Palm-muted riff with stops].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `ward3_intake`: Intake Square, the clinic vans

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 116 BPM, C minor, polite and wrong, a friendly queue with something mechanical under it. A warm, almost gentle clean guitar melody over a stiff, marching drum beat. Under it a very low, grinding down-tuned guitar chugs in strict time and slowly gets louder until it swallows the melody, then drops back out as if nothing had happened. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 116 BPM, in C minor. Mood: polite and wrong, a friendly queue with something mechanical under it. A warm, almost gentle clean guitar melody over a stiff, marching drum beat. Under it a very low, grinding down-tuned guitar chugs in strict time and slowly gets louder until it swallows the melody, then drops back out as if nothing had happened.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Gentle clean melody over a march] -> [Low chug creeping in] -> [Chug takes over, crushing] -> [Sudden calm] -> [Gentle melody again].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `ward3_scar`: The Scar Rim, the Fractured Crossing and the Stopped Square

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 148 BPM, F sharp minor, vertigo, broken time, awe with an edge of panic. Heavy down-tuned guitars play an off-kilter riff in 7/8 that settles into 4/4 for the big sections. Reversed guitar swells pull each phrase backwards, volume-swelled lead guitar floats high above, and the live drums drop out for single beats as if time had skipped. Wide, soaring, desperate chorus melody on lead guitar. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 148 BPM, in F sharp minor. Mood: vertigo, broken time, awe with an edge of panic. Heavy down-tuned guitars play an off-kilter riff in 7/8 that settles into 4/4 for the big sections. Reversed guitar swells pull each phrase backwards, volume-swelled lead guitar floats high above, and the live drums drop out for single beats as if time had skipped. Wide, soaring, desperate chorus melody on lead guitar.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Reversed guitar swells] -> [Off-kilter heavy riff] -> [Wide soaring chorus in 4/4] -> [Sparse section with missing beats] -> [Off-kilter heavy riff].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `ward3_tenements`: The Tenement Walkways

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 92 BPM, G major, warm, stubborn, neighbours sharing a kitchen, tired but not beaten. Two clean electric guitars trade a homely, slightly bluesy melody over a relaxed live drum groove and round bass guitar, with an acoustic guitar strumming underneath. A gritty overdriven guitar joins for the second half and leans into the same tune, proud rather than angry. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 92 BPM, in G major. Mood: warm, stubborn, neighbours sharing a kitchen, tired but not beaten. Two clean electric guitars trade a homely, slightly bluesy melody over a relaxed live drum groove and round bass guitar, with an acoustic guitar strumming underneath. A gritty overdriven guitar joins for the second half and leans into the same tune, proud rather than angry.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Two clean guitars] -> [Relaxed full band] -> [Overdriven version, proud] -> [Acoustic guitar and bass] -> [Two clean guitars].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `ward3_exchange`: The Telephone Exchange

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 108 BPM, B minor, night shift, patient, lonely, little lights blinking in the dark. Muted, staccato clean guitar notes answer each other from left and right like lines being connected. Soft, steady live drums with cross-stick snare, warm bass guitar, and a slow tremolo lead guitar like a voice at the far end of a bad line. One heavy down-tuned section arrives, then leaves the lines talking again. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 108 BPM, in B minor. Mood: night shift, patient, lonely, little lights blinking in the dark. Muted, staccato clean guitar notes answer each other from left and right like lines being connected. Soft, steady live drums with cross-stick snare, warm bass guitar, and a slow tremolo lead guitar like a voice at the far end of a bad line. One heavy down-tuned section arrives, then leaves the lines talking again.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Staccato guitars answering each other] -> [Steady night-time groove] -> [Tremolo lead guitar] -> [Heavy section] -> [Staccato guitars].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `ward3_school`: Ward-3 Primary School

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 72 BPM, E flat major, tender, empty classrooms, chairs still pushed in, no sentimentality. A simple, childlike melody of single clean electric guitar notes, with the last note of the phrase always missing. Soft volume-swelled guitar chords behind it, barely-there live drums with brushes, slow bass guitar. Halfway through, distorted guitars enter very quietly and hold long, aching chords without ever getting loud. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 72 BPM, in E flat major. Mood: tender, empty classrooms, chairs still pushed in, no sentimentality. A simple, childlike melody of single clean electric guitar notes, with the last note of the phrase always missing. Soft volume-swelled guitar chords behind it, barely-there live drums with brushes, slow bass guitar. Halfway through, distorted guitars enter very quietly and hold long, aching chords without ever getting loud.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Simple single-note melody] -> [Soft swelled chords] -> [Quiet distorted long chords] -> [Bass and brushes] -> [Simple single-note melody].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `boss_chrono`: "One Minute to Six", the fight with Chrono

This one has **vocals**. One voice is Chrono's: cool, elegant and bored. The other is Renji's: low and plain. They agree about nothing. In Suno, turn **Instrumental off**. Google takes the same lyrics under its own prompt.

**Suno, Styles box**

```text
guitar-driven cyberpunk metalcore with vocals, live band, down-tuned electric guitars, elegant duel anthem, 160 BPM, F sharp minor. One smooth, cold, theatrical male clean voice against one low, plain, steady male voice; harsh screams only in the breakdown. A precise, waltzing clean guitar intro like a clock, then the whole band crashes in. Tight palm-muted riffs with sudden dead stops, reversed guitar swells before every chorus, double-kick drums, a fluid neoclassical lead guitar that always seems one step ahead. Huge, bitter, singable chorus. A half-time breakdown where the beat stumbles and rewinds. Vocals and guitars loudest, punchy organic mix, only a faint synth pad far in the background
```

**Suno, Exclude styles**

```text
synth lead, synthwave, EDM, arpeggiator, techno, dubstep, trap, rap, pop, female vocals, fade out
```

**Google**

```text
Guitar-driven cyberpunk metalcore with vocals, played by a live band, for a boss fight in a dark cyberpunk action video game. 160 BPM, in F sharp minor. An elegant duel: one smooth, cold, theatrical male clean voice against one low, plain, steady male voice, with harsh screams only in the breakdown. A precise clean guitar intro like a clock, then the whole band crashes in. Tight palm-muted riffs with sudden dead stops, reversed guitar swells before every chorus, double-kick drums, fluid lead guitar. Huge, bitter, singable chorus.
The electric guitars and voices are the loudest. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Clean guitar intro] -> [Verse] -> [Chorus] -> [Verse] -> [Chorus] -> [Half-time breakdown] -> [Guitar solo] -> [Final chorus].
Full-length track, no fade out.
```

**Suno, Lyrics box**

```text
[Intro]
[Clean guitar ticking like a clock]
[Everything stops]
[Full band crashes in]

[Verse 1]
[Smooth cold clean vocals]
You're late again, but so is everyone
A street of open mouths beneath a painted sun
I only leaned on what was cracked before
I only wondered what the crack was for

[Verse 1, answer]
[Low plain vocals]
There's a man in a white shirt waiting for a bus
Somebody's waiting up for each of us

[Pre-Chorus]
[Trading lines]
It's so small (It's enough)
It's so small (It's enough)
[Dead stop]

[Chorus]
[Both voices, huge]
One minute to six, and it never comes
All of your blankets and all of your crumbs
Hold back the hour, hold back the night
One minute to six, and you're still in the light

[Verse 2]
[Smooth cold clean vocals, fast double-kick]
Forty tonight, and forty when you wake
How many hands do you suppose it takes?
I've seen this step, I've seen where it will fall
I've had all day. I've had no day at all

[Verse 2, answer]
[Low plain vocals]
Four vans went by and you just watched them go
You knew the time. I only want to know

[Pre-Chorus]
[Trading lines]
It's so small (It's enough)
It's so small (It's enough)
[Dead stop]

[Chorus]
[Both voices, huge]
One minute to six, and it never comes
All of your blankets and all of your crumbs
Hold back the hour, hold back the night
One minute to six, and you're still in the light

[Breakdown]
[Half-time, the beat stumbles and rewinds]
[Harsh screams]
GO BACK! GO BACK!
AGAIN! AGAIN!
STAND STILL!

[Guitar Solo]

[Bridge]
[Quiet, one clean guitar]
[Low plain vocals]
Thirty chairs. Thirty names. I'll read them all.

[Final Chorus]
[Both voices, everything]
One minute to six, let the last one come
Count every blanket and count every crumb
Let go of the hour, let go of the night
Six in the morning, and look at the light

[Outro]
[A clock ticks once]
[End]
```

### After you put it in

The fight is timed to the song it borrows now (`boss_ten`). Listen for the second where the drums come in and the seconds where each chorus starts, and type them into **Song Kicks In** and **Choruses** on `Stage/BossArena` in `scenes/levels/ward3.tscn` ([boss-fights.md](dev/boss-fights.md#the-entrance-and-the-song)).
