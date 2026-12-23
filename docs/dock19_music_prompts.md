# Dock 19 music prompts (Suno and Google)

One prompt for each Dock 19 track. The style is **guitar-led cyberpunk metalcore with a harbour in it**: chains, hammers, bells and a sea-shanty sway, with electric guitars carrying every tune and synths kept to a faint background. All are instrumental except the duel with Ignis, which has lyrics.

## How to use them

1. **Suno:** turn on **Instrumental**. Paste the Suno prompt into **Styles**, and paste this into **Exclude styles**: `synth lead, synthwave, EDM, arpeggiator, techno, vocals, screaming, speech, fade out`. Using the tracks in a game needs a paid Suno plan at the time you download them.
2. **Google (Lyria):** paste the Google prompt as it is. Check Google's terms for commercial use, which I haven't confirmed.
3. Make a few versions and pick one whose middle is steady. To loop it cleanly, cut from the start of one bar to the start of another, 60 to 120 seconds later, and check the join by ear.
4. Save it under the file name in the table (`.ogg` is best, `.mp3` and `.wav` work) in `assets/music/`. The game plays it with no code to change. Intros and loop points are in [dev/music.md](dev/music.md).

If a version still comes out too electronic, put `electric guitars, real drums, live band` at the very start of the prompt. The first words count the most.

Seven of the eight are in the game (Robb, 23 December 2026). **Still to make: `dock19_light`.** Until it exists, the Harbour Light [borrows a finished track](dev/music.md#borrowed-tracks). The other prompts stay here in case you want another version.

- `boss_ignis` ("Old Fire, Same Scars"), `dock19_row`, `dock19_drydock` and `dock19_sheds` play whole, and their last notes ring on under the opening as they start again.
- `dock19_quay`, `dock19_fire` and `dock19_hold` jump back to a matching bar instead, so the last 17, 15 and 9 seconds of your files never play.

| File name | Plays in | Speed | Key |
|---|---|---|---|
| `dock19_quay` | The harbour gate and the crane line | 138 BPM | D minor |
| `dock19_fire` | The burning quay, up to the barge | 164 BPM | D minor |
| `dock19_hold` | Inside the barge, holds one and two | 84 BPM | D minor |
| `boss_ignis` | The duel with Ignis | 172 BPM | E minor |
| `dock19_row` | Harbour Row, the fishing street | 92 BPM | D minor |
| `dock19_drydock` | The Drydock | 116 BPM | A minor |
| `dock19_sheds` | The Quarantine Sheds | 76 BPM | C minor |
| `dock19_light` (still to make) | The Harbour Light, up to the great lamp | 128 BPM | D major |

The speeds and keys are my suggestion. `dock19_quay`, `dock19_fire` and `dock19_hold` share a key because the game fades from one to the next as you walk, and Harbour Row sits right behind the gate.

## `dock19_quay`: The harbour gate and the crane line

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk harbour mood, instrumental, 138 BPM, D minor, rain on steel, something burning ahead. Down-tuned electric guitars lock into a rolling, tide-like palm-muted riff, over and back, over and back. A clean delayed guitar rings above it like a harbour bell. Growling bass guitar, tight live drums with chain and anvil hits on the off-beats. The lead guitar bends one long, lonely melody over the top, then the whole band opens into a wide half-time chorus. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a harbour at night. 138 BPM, in D minor. Mood: rain on steel, something burning ahead. Down-tuned electric guitars lock into a rolling, tide-like palm-muted riff, over and back, over and back. A clean delayed guitar rings above it like a harbour bell. Growling bass guitar, tight live drums with chain and anvil hits on the off-beats. The lead guitar bends one long, lonely melody over the top, then the whole band opens into a wide half-time chorus.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Bell-like clean guitar] -> [Rolling riff] -> [Lead guitar melody] -> [Half-time chorus] -> [Rolling riff].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `dock19_fire`: The burning quay, up to the barge

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk harbour mood, instrumental, 164 BPM, D minor, urgent, running through a fire. The rolling riff from the quay again, now at full gallop: fast alternate-picked guitars, relentless double-kick, snare like a hammer. Two lead guitars chase each other in harmony. Pick scrapes and feedback swells rise like flames between the riffs. Short stop-start breaks that hit like falling steel, then straight back to speed. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a harbour at night. 164 BPM, in D minor. Mood: urgent, running through a fire. The rolling riff from the quay again, now at full gallop: fast alternate-picked guitars, relentless double-kick, snare like a hammer. Two lead guitars chase each other in harmony. Pick scrapes and feedback swells rise like flames between the riffs. Short stop-start breaks that hit like falling steel, then straight back to speed.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Feedback swell] -> [Galloping riff] -> [Harmonised lead guitars] -> [Stop-start breakdown] -> [Galloping riff].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `dock19_hold`: Inside the barge, holds one and two

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk harbour mood, instrumental, 84 BPM, D minor, hushed, dread, people in the dark. One muted, very low guitar pulses like an engine through a hull. A clean, tremolo guitar plays a small, sad lullaby melody far above it. Bowed bass guitar groans, drums only as slow floor-tom heartbeats and distant metal knocks. Halfway through one huge distorted chord blooms and is let ring until it dies. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a harbour at night. 84 BPM, in D minor. Mood: hushed, dread, people in the dark. One muted, very low guitar pulses like an engine through a hull. A clean, tremolo guitar plays a small, sad lullaby melody far above it. Bowed bass guitar groans, drums only as slow floor-tom heartbeats and distant metal knocks. Halfway through one huge distorted chord blooms and is let ring until it dies.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Engine pulse guitar] -> [Lullaby guitar] -> [Heartbeat toms] -> [One huge chord] -> [Engine pulse guitar].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `boss_ignis`: "Same Scars", the duel with Ignis

This one has **vocals**. Ignis screams, Renji answers clean, and they only agree in the chorus. In Suno, turn **Instrumental off**. Google takes the same lyrics under its own prompt.

**Suno, Styles box**

```text
guitar-driven cyberpunk metalcore with vocals, live band, down-tuned electric guitars, character-action rival battle anthem, 172 BPM, E minor. Two male singers arguing: one spits hot, harsh screamed lines, the other answers in a cool, low, clean voice; they collide in a huge soaring harmonised chorus. Twin drop-tuned guitars carry everything: frantic palm-muted riffing, galloping double-kick, two lead guitars that play the same melody a beat apart and fight over it. Gang shouts like a dojo counting drills. One quiet clean-guitar bridge, one crushing half-time breakdown, a duelling guitar solo, then full speed again. Fiery, reckless, brotherly, not tragic. Vocals and guitars loudest, punchy organic mix, only a faint synth pad far in the background
```

**Suno, Exclude styles**

```text
synth lead, synthwave, EDM, arpeggiator, techno, dubstep, trap, rap, pop, female vocals, fade out
```

**Suno, Lyrics box**

```text
[Intro]
[Lone palm-muted guitar, fire crackling]
[Gang shouts, like a dojo drill]
ICHI! NI! SAN!
[Full band explodes]

[Verse 1]
[Harsh screamed vocals]
LOOK WHO CRAWLED OUT OF THE BASEMENT NOW!
SUITS IN THE DARK SHOWED THE GHOST JUST HOW!
SIX MONTHS QUIET! SIX MONTHS COLD!
STILL DOING ONLY WHAT YOU'RE TOLD!
[Cool low clean vocals]
Step aside. Put the fire down.
There are names in the hold, and you'd let them drown.

[Pre-Chorus]
[Trading lines, harsh then clean]
YOU'RE A GHOST! (You're reckless!)
YOU'RE A GHOST! (You're reckless!)
[Gang shouts]
ICHI! NI! SAN!
[Harsh scream]
COME ON!

[Chorus]
[Both voices, soaring harmony]
Old fire, same scars!
Two kids counting under broken stars!
You took the shadow, I took the spark,
Swinging at each other in the same damn dark!
Old fire, same scars!
Hit me like you still remember who we are!

[Post-Chorus]
[Two lead guitars chase the same melody]
(Hey! Hey! Hey!)

[Verse 2]
[Harsh screamed vocals, fast double-kick]
GLASS TOWER LAUGHING WHILE YOU SKULK AND CREEP!
BURN THE WHOLE BARGE! LET HIM LOSE SOME SLEEP!
SEEN THAT! SAME SWING SINCE WE WERE TWELVE!
FIND A NEW ONE OR GO HIT YOURSELF!
[Cool low clean vocals]
Bed fifty-seven, on a page that's thin.
Burn the page, and you'll never find them again.

[Pre-Chorus]
[Trading lines, harsh then clean]
YOU'RE A GHOST! (You're reckless!)
YOU'RE A GHOST! (You're reckless!)
[Gang shouts]
ICHI! NI! SAN!
[Harsh scream]
HARDER!

[Chorus]
[Both voices, soaring harmony]
Old fire, same scars!
Two kids counting under broken stars!
You took the shadow, I took the spark,
Swinging at each other in the same damn dark!
Old fire, same scars!
Hit me like you still remember who we are!

[Bridge]
[Quiet clean guitar, rain]
[Soft clean vocals]
Two bowls on the counter, one gone cold.
He says he isn't waiting. He's been told.
[Harsh voice, nearly speaking]
I'm not waiting.
[Clean]
I know.
[Snare build]
I'M NOT!
[Clean]
I know.

[Breakdown]
[Brutal half-time breakdown, gang shouts]
ICHI!
WHO TAUGHT YOU THAT?
NI!
SAME MAN! SAME MAT!
SAN!
THEN WHY'D YOU GO SO QUIET?
WHY! DID! YOU! GO! SO! QUIET?

[Solo]
[Two lead guitars duel, trading faster and faster, then landing on the same note]

[Final Chorus]
[Both voices, harsh and clean together, maximum intensity]
Old fire, same scars!
(SAME SCARS!)
Two fools burning up a harbour dark!
You keep the shadow, I'll keep the spark,
Somebody's got to light you up when you go dark!
Old fire, same scars!
(ICHI! NI! SAN!)
Hit me, 'cause you still remember who we are!

[Outro]
[Main riff, full speed]
STOP IT? HE STARTED IT!
(You started it.)
HE STARTED IT!
[Sudden sharp final impact]
```

**Google**

```text
Guitar-driven cyberpunk metalcore with vocals, played by a live band: a rival battle anthem for a fist-against-sword duel on a burning barge. 172 BPM, in E minor. Two male singers arguing: one harsh and screaming, one cool, low and clean, who join in a huge soaring harmonised chorus. Twin down-tuned electric guitars carry everything, with galloping double-kick drums and two lead guitars that chase the same melody a beat apart. Gang shouts like a dojo counting drills, a quiet clean-guitar bridge, one crushing half-time breakdown and a duelling guitar solo. Fiery, reckless and brotherly, not tragic.
The vocals and electric guitars are the loudest parts. Synths only as a faint background pad, no synth lead, no arpeggios. Full-length song, no fade out.

Lyrics:
(paste the lyrics above here)
```

**Where the words come from**

| Line | In the game |
|---|---|
| "Crawled out of the basement", "suits in the dark" | Ignis's first line in the duel |
| "Six months" | how long they haven't spoken |
| "You're a ghost" / "You're reckless" | what they shout when their guards lock, at 65% health |
| "Ichi, ni, san" | the count from the old dojo's morning drills |
| "Same swing since we were twelve" | Ignis reading a move you use too often |
| "Glass tower" | where Ignis says Voss sits while Renji hides in alleys |
| "Bed fifty-seven" | the crane fitter in hold two, on the manifest Renji wants whole and Ignis wants burned |
| "Two bowls on the counter" | Marek's customer, who pays for two and eats one |
| "Stop it, both of you" | how the fight ends, at 30% health |

The song stays on the grudge and the dojo. It says nothing about how Ignis left or what comes later.

## `dock19_row`: Harbour Row, the fishing street

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk harbour mood, instrumental, 92 BPM, D minor, weathered, warm, stubborn. Clean and lightly overdriven electric guitar plays a slow sea-shanty tune with bluesy bends, a second guitar strumming the sway underneath. Round bass guitar, brushed drums, a foot stomping on wooden boards. Every so often the whole band leans in with a warm distorted chorus, like a room that knows the words, then settles down again. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a harbour at night. 92 BPM, in D minor. Mood: weathered, warm, stubborn. Clean and lightly overdriven electric guitar plays a slow sea-shanty tune with bluesy bends, a second guitar strumming the sway underneath. Round bass guitar, brushed drums, a foot stomping on wooden boards. Every so often the whole band leans in with a warm distorted chorus, like a room that knows the words, then settles down again.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Solo guitar shanty] -> [Band joins] -> [Distorted chorus] -> [Solo guitar shanty].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `dock19_drydock`: The Drydock

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk harbour mood, instrumental, 116 BPM, A minor, heavy work, a ship half pulled apart. A thick groove-metal guitar riff built like a work song: heave, strike, heave, strike. Hammer-on-hull percussion takes the place of the snare. Snarling bass guitar, big open drums with lots of room. The lead guitar answers each riff with a climbing line that gets one step higher every time round. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a harbour at night. 116 BPM, in A minor. Mood: heavy work, a ship half pulled apart. A thick groove-metal guitar riff built like a work song: heave, strike, heave, strike. Hammer-on-hull percussion takes the place of the snare. Snarling bass guitar, big open drums with lots of room. The lead guitar answers each riff with a climbing line that gets one step higher every time round.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Hammers] -> [Work-song riff] -> [Climbing lead guitar] -> [Heavier riff] -> [Hammers].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `dock19_sheds`: The Quarantine Sheds

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk harbour mood, instrumental, 76 BPM, C minor, clean, polite, wrong. A gentle clean guitar picks a pretty waiting-room melody in which one note is always slightly out of tune. A second guitar, distorted and very quiet, shadows it a half-step lower. Sparse bass guitar, drums only as a soft clock-like tick. Near the end the distorted guitar slowly swallows the clean one, then lets go. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a harbour at night. 76 BPM, in C minor. Mood: clean, polite, wrong. A gentle clean guitar picks a pretty waiting-room melody in which one note is always slightly out of tune. A second guitar, distorted and very quiet, shadows it a half-step lower. Sparse bass guitar, drums only as a soft clock-like tick. Near the end the distorted guitar slowly swallows the clean one, then lets go.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Waiting-room guitar] -> [Shadow guitar joins] -> [Ticking drums] -> [Distorted swell] -> [Waiting-room guitar].
Full-length track, steady energy, no fade out. Instrumental only.
```

## `dock19_light`: The Harbour Light, up to the great lamp

**Suno, Styles box**

```text
guitar-driven metalcore, live band, down-tuned electric guitars, dark cyberpunk harbour mood, instrumental, 128 BPM, D major, climbing out of the dark, wind and hope. Starts with one clean arpeggiated electric guitar turning like a lamp. Every eight bars another layer joins: second guitar, bass guitar, tom-heavy drums, then a soaring harmonised lead guitar melody. Big, open, ringing chords, the first hopeful music in the harbour, with grit still on it. Punchy organic mix, guitars loudest, only a faint synth pad far in the background, steady energy, video game loop
```

**Google**

```text
Guitar-driven metalcore played by a live band, for a dark cyberpunk action video game set in a harbour at night. 128 BPM, in D major. Mood: climbing out of the dark, wind and hope. Starts with one clean arpeggiated electric guitar turning like a lamp. Every eight bars another layer joins: second guitar, bass guitar, tom-heavy drums, then a soaring harmonised lead guitar melody. Big, open, ringing chords, the first hopeful music in the harbour, with grit still on it.
The electric guitars are the loudest instrument and carry the melody. Synths only as a faint background pad, no synth lead, no arpeggios.
Structure: [Turning clean guitar] -> [Second guitar] -> [Drums join] -> [Soaring lead guitar] -> [Turning clean guitar].
Full-length track, steady energy, no fade out. Instrumental only.
```
