# City Centre music prompts (Suno and Google)

**Still to make: `centre_arcade`, for the Silver Arcade.** Robb made the other twelve on 23 December 2026 and they are in the game. Their prompts stay here in case you want another version.

One prompt for each track the City Centre needs. The style is **guitar-led cyberpunk metalcore**, like the other wards, with one difference: this ward is rich, bright and untouched, so the street tracks are cleaner and catchier, and the heaviness is something that keeps pushing through from underneath. The nearer you get to Ward Zero, the more of it there is. Synths stay a faint background. Everything is instrumental except the boss fight, which has lyrics.

The arcade [borrows a finished track](dev/music.md#borrowed-tracks) until its own is in.

## How to use them

1. **Suno:** turn on **Instrumental**. Paste the Suno prompt into **Styles**, and paste this into **Exclude styles**: `synth lead, synthwave, EDM, arpeggiator, techno, vocals, screaming, speech, fade out`. Using the tracks in a game needs a paid Suno plan at the time you download them.
2. **Google (Lyria):** paste the Google prompt as it is. Check Google's terms for commercial use, which I haven't confirmed.
3. Make a few versions and pick one whose middle is steady. To loop it cleanly, cut from the start of one bar to the start of another, 60 to 120 seconds later, and check the join by ear.
4. Save it under the file name in the table (`.ogg` is best, `.mp3` and `.wav` work) in `assets/music/`. The game plays it with no code to change. Intros and loop points are in [dev/music.md](dev/music.md).

If a version comes out too electronic, put `electric guitars, real drums, live band` at the very start of the prompt. The first words count the most.

| File name | Plays in | Speed | Key |
|---|---|---|---|
| `centre_crossing` | Hikari Crossing and the plaza | 128 BPM | A major |
| `centre_arcade` | The Silver Arcade | 150 BPM | E minor |
| `centre_backstreets` | The Back Lanes | 90 BPM | F sharp minor |
| `centre_gardens` | The Skyline Gardens and Flat 40-01 | 104 BPM | D major |
| `centre_underpass` | Meridian Station, the last platform and the Buried River | 76 BPM | C minor |
| `centre_clinic` | The Cure Clinic, front and back | 84 BPM | B minor |
| `centre_heights` | Neon Heights, the roofs, and the High Platform | 156 BPM | A minor |
| `centre_ward_zero` | Ward Zero and the watching room | 112 BPM | C sharp minor |
| `centre_chiyo` | Chiyo: the garden memory and bed twelve | 60 BPM | G major |
| `centre_interchange` | The Interchange | 92 BPM | E minor |
| `centre_night_market` | The Night Market | 118 BPM | D minor |
| `centre_dead_air` | Dead Air, Kit's pirate station | 164 BPM | G major |
| `boss_clinic_director` | The Director Shirane fight | 152 BPM | C sharp minor |

The speeds and keys are my suggestion. `boss_clinic_director` shares its key with `centre_ward_zero`, because one fades into the other.

## `centre_crossing`: Hikari Crossing and the plaza

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 128 BPM, A major, bright, busy, showing off, a city that thinks it is fine. Two clean, chiming electric guitars pick a catchy interlocking riff over a bouncing slap-edged bass guitar and tight, danceable live drums. Every sixteen bars the whole band digs into a heavy palm-muted down-tuned version of the same riff, then steps back into the light. Lead guitar sings a wide, proud melody over open chords. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 128 BPM, in A major. Mood: bright, busy, showing off, a city that thinks it is fine. Two clean, chiming electric guitars pick a catchy interlocking riff over a bouncing slap-edged bass guitar and tight, danceable live drums. Every sixteen bars the whole band digs into a heavy palm-muted down-tuned version of the same riff, then steps back into the light. Lead guitar sings a wide, proud melody over open chords.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Clean guitar riff] -> [Full band, bouncing groove] -> [Heavy palm-muted version] -> [Wide lead guitar melody] -> [Clean guitar riff].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `centre_arcade`: The Silver Arcade

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 150 BPM, E minor, playful, fast, competitive. Fast, technical tapped electric guitar plays short hooks like a high score run, answered by chunky palm-muted chords. Snappy punk-speed live drums, picked bass guitar running underneath. Stop-start gaps, sudden double-time bursts, a cheeky call and answer between two guitars. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 150 BPM, in E minor. Mood: playful, fast, competitive. Fast, technical tapped electric guitar plays short hooks like a high score run, answered by chunky palm-muted chords. Snappy punk-speed live drums, picked bass guitar running underneath. Stop-start gaps, sudden double-time bursts, a cheeky call and answer between two guitars.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Tapped guitar hook] -> [Chunky riff] -> [Two guitars trade] -> [Double-time burst] -> [Tapped guitar hook].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `centre_backstreets`: The Back Lanes

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 90 BPM, F sharp minor, late, narrow, tired, honest. Gritty blues-rock electric guitar with a little fuzz plays a slow walking riff, a second guitar slides long notes behind it. Upright-sounding bass guitar, brushed and laid-back live drums. A heavier down-tuned riff pushes in for a few bars like someone following, then loses interest. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 90 BPM, in F sharp minor. Mood: late, narrow, tired, honest. Gritty blues-rock electric guitar with a little fuzz plays a slow walking riff, a second guitar slides long notes behind it. Upright-sounding bass guitar, brushed and laid-back live drums. A heavier down-tuned riff pushes in for a few bars like someone following, then loses interest.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Lone fuzzy guitar] -> [Slow walking groove] -> [Slide guitar] -> [Heavier riff] -> [Lone fuzzy guitar].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `centre_gardens`: The Skyline Gardens

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 104 BPM, D major, polished, expensive, slightly false. Glassy clean electric guitars in close harmony, elegant and too perfect, with nylon-string guitar and a light, exact drum kit. Under the last part a low, distorted down-tuned guitar holds one long note that does not belong to the chord, then vanishes. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 104 BPM, in D major. Mood: polished, expensive, slightly false. Glassy clean electric guitars in close harmony, elegant and too perfect, with nylon-string guitar and a light, exact drum kit. Under the last part a low, distorted down-tuned guitar holds one long note that does not belong to the chord, then vanishes.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Harmonised clean guitars] -> [Nylon guitar melody] -> [Light full band] -> [One wrong low note underneath] -> [Harmonised clean guitars].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `centre_underpass`: Meridian Station and the last platform

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 76 BPM, C minor, empty, echoing, waiting for an answer. A lone electric guitar in big natural reverb plays three knocked, muted notes, waits, then three more. Slow baritone guitar melody, soft kick drum like a far-off train, bowed bass guitar. Distorted chords swell once, wide and sad, and fall back to the knocking. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 76 BPM, in C minor. Mood: empty, echoing, waiting for an answer. A lone electric guitar in big natural reverb plays three knocked, muted notes, waits, then three more. Slow baritone guitar melody, soft kick drum like a far-off train, bowed bass guitar. Distorted chords swell once, wide and sad, and fall back to the knocking.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Three muted knocks, silence] -> [Baritone guitar melody] -> [Distorted swell] -> [Three muted knocks, silence].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `centre_clinic`: The Cure Clinic, front and back

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 84 BPM, B minor, calm, clean, wrong. A gentle clean electric guitar pattern repeats without changing, like waiting-room music. Soft precise drums. Behind it a down-tuned guitar scrapes and drones, slowly getting closer, and the bass guitar slips a half step under the tune. It never breaks into a full riff. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 84 BPM, in B minor. Mood: calm, clean, wrong. A gentle clean electric guitar pattern repeats without changing, like waiting-room music. Soft precise drums. Behind it a down-tuned guitar scrapes and drones, slowly getting closer, and the bass guitar slips a half step under the tune. It never breaks into a full riff.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Gentle repeating guitar] -> [Soft drums] -> [Scraping drone behind] -> [Bass slips underneath] -> [Gentle repeating guitar].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `centre_heights`: Neon Heights, the roofs

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 156 BPM, A minor, racing, exposed, exhilarating. Fast galloping palm-muted electric guitars under a soaring twin lead guitar melody, answering the bright street theme in a minor key. Driving double-kick live drums, growling bass guitar. A half-time chorus with huge open chords, like looking down at the lights. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 156 BPM, in A minor. Mood: racing, exposed, exhilarating. Fast galloping palm-muted electric guitars under a soaring twin lead guitar melody, answering the bright street theme in a minor key. Driving double-kick live drums, growling bass guitar. A half-time chorus with huge open chords, like looking down at the lights.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Galloping riff] -> [Twin lead melody] -> [Half-time chorus] -> [Tremolo-picked climb] -> [Galloping riff].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `centre_ward_zero`: Ward Zero

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 112 BPM, C sharp minor, cold anger, held down. Low, slow, syncopated drop-tuned guitar riff with machine-like gaps, two hundred and twelve people breathing in time. Heavy live drums, distorted bass guitar, high dissonant guitar notes hanging like wires. It grows heavier every time round but never speeds up. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 112 BPM, in C sharp minor. Mood: cold anger, held down. Low, slow, syncopated drop-tuned guitar riff with machine-like gaps, two hundred and twelve people breathing in time. Heavy live drums, distorted bass guitar, high dissonant guitar notes hanging like wires. It grows heavier every time round but never speeds up.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Wires: high dissonant guitar] -> [Syncopated low riff] -> [Drop to bass and drums] -> [Heaviest riff] -> [Wires].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `centre_chiyo`: Chiyo: the garden memory and bed twelve

**Suno, Styles box**

```text
solo clean electric guitar, live, intimate, no drums, instrumental, 60 BPM, G major, tender, plain, a goodbye. Solo clean electric guitar, close and quiet, fingers audible on the strings, playing a simple lullaby of one phrase going under and one going over. A few koto notes answer it. No drums. Near the end the second phrase is left out and the guitar waits where it should have been. Dry, close, warm recording, almost silent background, video game cutscene
```

**Google**

```text
A quiet piece for solo clean electric guitar with a little koto, for the saddest scene in a dark cyberpunk action video game. 60 BPM, in G major. Mood: tender, plain, a goodbye. Solo clean electric guitar, close and quiet, fingers audible on the strings, playing a simple lullaby of one phrase going under and one going over. A few koto notes answer it. No drums. Near the end the second phrase is left out and the guitar waits where it should have been.
No drums, no synths, no distortion.
Structure: [Solo clean guitar lullaby] -> [Koto answers] -> [Lullaby again, softer] -> [The second phrase missing, silence].
Instrumental only. It ends in silence, not a fade.
```

## `centre_interchange`: The Interchange

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 92 BPM, E minor, hushed, patient, a big empty station that is only asleep. A slow, warm clean guitar riff with long echoes repeats like a train that never arrives, over a deep, steady bass guitar and brushed live drums. Muted down-tuned chugs come in underneath, one more each time, like carriages coupling. Every sixteen bars the whole band opens into a broad, hopeful half-time riff with a singing lead guitar, then lets it go quiet again. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 92 BPM, in E minor. Mood: hushed, patient, a big empty station that is only asleep. A slow, warm clean guitar riff with long echoes repeats like a train that never arrives, over a deep, steady bass guitar and brushed live drums. Muted down-tuned chugs come in underneath, one more each time, like carriages coupling. Every sixteen bars the whole band opens into a broad, hopeful half-time riff with a singing lead guitar, then lets it go quiet again.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Echoing clean riff] -> [Bass and brushed drums] -> [Muted chugs building] -> [Broad half-time riff with lead guitar] -> [Echoing clean riff].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `centre_night_market`: The Night Market

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 118 BPM, D minor, warm, crowded, secret, everybody eating. A swaggering, swung riff on two gritty mid-gain electric guitars trades phrases with a growling bass guitar, over loose live drums with rim clicks and cowbell. A shamisen-like picked guitar figure decorates the gaps. The heavy down-tuned version of the riff stomps in every sixteen bars with half-time drums, then everyone goes back to the swing. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 118 BPM, in D minor. Mood: warm, crowded, secret, everybody eating. A swaggering, swung riff on two gritty mid-gain electric guitars trades phrases with a growling bass guitar, over loose live drums with rim clicks and cowbell. A shamisen-like picked guitar figure decorates the gaps. The heavy down-tuned version of the riff stomps in every sixteen bars with half-time drums, then everyone goes back to the swing.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Swung gritty riff] -> [Bass answers] -> [Picked guitar figure] -> [Half-time stomp] -> [Swung gritty riff].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `centre_dead_air`: Dead Air, Kit's pirate station

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk mood, instrumental, 164 BPM, G major, cheap, fast, delighted, recorded in a cupboard. Scrappy, fast melodic hardcore with a live band in a tiny room: two bright overdriven electric guitars, a busy picked bass guitar and rattling live drums. A big, silly, sing-along lead guitar hook. A sudden down-tuned breakdown that sounds as if somebody dared them to, then straight back into the hook at full speed. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game. 164 BPM, in G major. Mood: cheap, fast, delighted, recorded in a cupboard. Scrappy, fast melodic hardcore with a live band in a tiny room: two bright overdriven electric guitars, a busy picked bass guitar and rattling live drums. A big, silly, sing-along lead guitar hook. A sudden down-tuned breakdown that sounds as if somebody dared them to, then straight back into the hook at full speed.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Count-in on sticks] -> [Fast melodic riff] -> [Sing-along lead hook] -> [Short breakdown] -> [Lead hook again].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `boss_clinic_director`: "Do No Harm", the Director Shirane fight

This one has **vocals**, like "Embers of Cinder Ward" and "Blossoms in the Ash". Director Shirane believes in the cure, so the verses are hers and they are gentle. The chorus belongs to everyone who has just walked past the beds.

In Suno, turn **Instrumental off**. Google takes the same lyrics under its own prompt.

**Suno, Styles box**

```text
guitar-driven cyberpunk metalcore with vocals, live band, down-tuned electric guitars, character-action boss battle anthem, 152 BPM, C sharp minor. Two female voices: a cold, calm, perfectly in-tune clean voice in the verses, almost a lullaby, that turns into ferocious harsh screams; and a huge soaring clean chorus. Gang shouts counting numbers. Twin drop-tuned guitars carry everything: precise, clinical, syncopated riffing like a machine that never misses, exact double-kick, a harmonised lead hook under the chorus. Clean guitar alone under the first lines. One crushing half-time breakdown where the screams answer the calm voice, a tremolo-picked lead guitar solo, then full speed again. Vocals and guitars loudest, punchy organic mix, only a faint synth pad far in the background
```

**Suno, Exclude styles**

```text
synth lead, synthwave, EDM, arpeggiator, techno, dubstep, trap, rap, pop, fade out
```

**Suno, Lyrics box**

```text
[Intro]
[Clean guitar alone, soft calm female voice]
Take a number, take a seat...
Leave your shoes and leave the street...
[Explosive drop-tuned riff]

[Verse 1]
[Cold clean female voice over tight syncopated riff]
Hold still, hold still, it's nearly done,
Nobody here disturbs the others, not one.
I wrote you down as calm, I wrote you down as well,
There's a bed in every row and not a name to tell.

[Pre-Chorus]
[Gang shouts, building drums]
ONE! (LIE DOWN!)
TWO! (LIE STILL!)
TWO HUNDRED AND TWELVE!
[Harsh female scream]
AND ROOM TO FILL!

[Chorus]
[Soaring clean vocals, harmonised lead guitar]
Do no harm, do no harm,
Said the white coat, with a needle in the arm!
If it's mercy, say it louder, let them hear,
Why is nobody waking up in here?
Do no harm, do no harm,
Every line you feed is pulling an alarm!

[Verse 2]
[Harsh screamed vocals, fast double-kick]
THEY WERE CRYING! NOW THEY'RE CALM!
I TOOK THE FEAR OUT WITH THE HARM!
YOU CUT ONE LINE, I'LL HANG IT TWICE!
SOMEBODY HAS TO PAY THE PRICE!
YOU NEVER SAT HERE THROUGH THE NIGHT!
YOU NEVER HELD THEM! I WAS RIGHT!

[Pre-Chorus]
[Gang shouts, building drums]
ONE! (LIE DOWN!)
TWO! (LIE STILL!)
TWO HUNDRED AND TWELVE!
[Harsh female scream]
AND ROOM TO FILL!

[Chorus]
[Soaring clean vocals, harmonised lead guitar]
Do no harm, do no harm,
Said the white coat, with a needle in the arm!
If it's mercy, say it louder, let them hear,
Why is nobody waking up in here?

[Bridge]
[Everything drops to one clean guitar, soft calm voice]
I would lie down where they lie...
I would close my own two eyes...
[Snare build, rising scream]
WATCH ME! WATCH ME! WATCH!

[Breakdown]
[Brutal half-time breakdown, guttural screams answered by the calm voice]
CUT THE LINE!
(Please be calm.)
CUT THE LINE!
(Please be calm.)
WHAT WAS HIS NAME?
(...It upsets them.)
WHAT! WAS! HIS! NAME!

[Solo]
[Tremolo-picked lead guitar over double-kick]

[Final Chorus]
[Soaring clean vocals with harsh screamed backing, maximum intensity]
Do no harm, do no harm,
(READ THEM OUT!)
Take the needle and the number off the arm!
Say it slowly, say it so the city hears,
(EVERY NAME!)
Everybody's waking up in here!
Do no harm, do no harm...

[Outro]
[Main riff stops dead, clean guitar alone, soft voice]
Who will sit with them now...
```

**Google**

```text
Guitar-driven cyberpunk metalcore with vocals, played by a live band: a boss battle anthem for a fight between rows of sleeping patients. 152 BPM, in C sharp minor. A cold, calm, perfectly in-tune female voice sings the verses almost like a lullaby and turns into ferocious harsh screams; the chorus is huge, soaring and clean; gang shouts count numbers. Twin down-tuned electric guitars carry everything: precise, syncopated, clinical riffing, exact double-kick drums and a harmonised lead hook under the chorus. One crushing half-time breakdown where screams answer the calm voice, then a tremolo-picked guitar solo.
The vocals and electric guitars are the loudest parts. Synths only as a faint background pad, no synth lead, no arpeggios. Full-length song, no fade out.

Lyrics:
(paste the lyrics above here)
```

**Where the words come from**

| Line | In the game |
|---|---|
| "Take a number, take a seat" | the clinic lobby's sign, and Chiyo's ticket |
| "Two hundred and twelve" | the manifest from Dock 19 and the intake ledger |
| "I wrote you down as calm" | the clinic's records: "Outcome: calm" |
| "Not a name to tell", "it upsets them" | the ledger's "Names: not supplied", and what she says when she's beaten |
| "Cut one line, I'll hang it twice" | the three lines that feed her Aegis, and her orderlies hooking them back up |
| "I would lie down where they lie" | her second phase, when she hooks herself to the line |
| "Who will sit with them now" | her last words in the fight |

It never says what the lines are for or who built them, so it gives nothing away.
