# Boss songs for the hero side missions (Suno and Google)

Five boss songs with lyrics, in the same style as "Embers of Cinder Ward" and "Blossoms in the Ash". The missions are in [dev/hero-missions.md](dev/hero-missions.md). Their quieter tracks are in [hero_missions_art_prompts.md](hero_missions_art_prompts.md).

**In the game since 24 December:** `boss_shepherd` ("Twenty-six on the Stair"), `boss_tailor` ("Thirty-Two"), `boss_tam` ("Once More, From the Bow") and `boss_ten` ("Good Morning, Ten"). **Still to make:** `boss_suzu`, "Two Winters".

| File name | Song | Plays in | Speed | Key |
|---|---|---|---|---|
| `boss_shepherd` | Twenty-Six | Sakura's mission, the Shepherd | 158 BPM | D minor |
| `boss_tailor` | Made to Measure | Kuro's mission, the Tailor | 150 BPM, 6/8 | C minor |
| `boss_suzu` | Two Winters | Kuro's mission, the end of the Tailor's fight | 184 BPM | C minor |
| `boss_tam` | From the Bow | Kuro's mission, Tam | 172 BPM | D minor |
| `boss_ten` | Good Morning, Ten | Volt's mission, Ten | 164 BPM | C sharp minor |

The speeds and keys are my suggestion.

## How to use them

1. **Suno:** turn **Instrumental off**. Paste each block into its own box: Styles, Exclude styles, Lyrics.
2. **Google (Lyria):** paste the Google prompt, then the lyrics under it.
3. Save the song under the file name in the table (`.ogg` is best, `.mp3` and `.wav` work) in `assets/music/`. The game plays it with no code to change. Until then these fights borrow other songs.

**Pick the version that gets going fastest.** With test bots, the Shepherd lasts about 105 seconds, the Tailor about 50 before Suzu's part and 30 in it, Ten about two minutes and Tam only about 35. The first chorus should land inside 45 seconds, and in Two Winters and Tam's it should be the very first thing you hear.

If a version comes out too electronic, put `electric guitars, real drums, live band` at the very start of Styles.

## `boss_shepherd`: "Twenty-Six", the Shepherd, on the Gate Steps

The Shepherd sings the verses: perfectly polite, then screaming the same polite words. The chorus is Sakura's, and she is counting people.

**Suno, Styles box**

```text
guitar-driven cyberpunk metalcore with vocals, live band, down-tuned electric guitars, Japanese instruments, character-action boss battle anthem, 158 BPM, D minor. Two female voices: a calm, polite, in-tune announcement voice in the verses that suddenly rips into ferocious harsh screams of the same polite words; and a young, raw, furious soaring clean voice in a huge chorus. Gang shouts counting. Twin drop-tuned guitars carry everything: heavy stamping riffs like a machine climbing stairs, precise double-kick, a harmonised lead hook under the chorus. Taiko hits like fists on a wooden gate, koto in the bridge. Band explodes in within ten seconds. One crushing half-time breakdown, a tremolo-picked lead guitar solo, then full speed again. Vocals and guitars loudest, punchy organic mix, only a faint synth pad far in the background
```

**Suno, Exclude styles**

```text
synth lead, synthwave, EDM, arpeggiator, techno, dubstep, trap, rap, pop, fade out
```

**Suno, Lyrics box**

```text
[Intro]
[Three taiko hits, like fists on a gate]
[Calm polite female announcement voice, almost no music]
Good evening. Please stay where you are.
[Explosive drop-tuned riff, harsh scream]
GOOD EVENING!

[Verse 1]
[Calm polite female voice over a stamping riff]
One step at a time, there is room for us all,
Leave your bags on the stair and your names on the wall.
[Same words, ferocious harsh screams]
DON'T BRING A COAT! DON'T BRING A LIGHT!
SOMEBODY'S COMING TO CLEAR YOU TONIGHT!
HANDS BY YOUR SIDES! EYES ON THE FLOOR!
THANK YOU FOR WAITING! DON'T WAIT ANYMORE!

[Pre-Chorus]
[Gang shouts, faster and faster]
COUNT THEM! (ONE! TWO!)
COUNT THEM! (NINE! TEN!)
[Raw young female voice, rising]
You put him down and I'll count them again!

[Chorus]
[Huge soaring clean vocals]
Twenty-six on the stair, and you don't get one!
Twenty-six in the rain, till the night is done!
Three years they stood here, waiting for a door,
They've waited, they've waited, they won't wait anymore!
Twenty-six on the stair, and I'm standing in between,
So climb if you're climbing! You will have to climb through me!

[Post-Chorus]
[Lead guitar takes the chorus melody]
[Harsh scream]
CUT THEM DOWN!

[Verse 2]
[Harsh screams, fast double-kick]
UP ON THE RAIL WHERE THE WIND COMES THROUGH!
ONE FOR THE HOOK AND A HOOK FOR YOU!
STEEL ON THE STONE! STAMP! STAMP! STAMP!
RAIN COMING DOWN ON A PAPER LAMP!
[Calm polite female voice, sudden near silence]
Smallest first, please.
[Harsh scream]
SMALLEST FIRST!

[Pre-Chorus]
[Gang shouts, faster and faster]
COUNT THEM! (ONE! TWO!)
COUNT THEM! (NINE! TEN!)
[Raw young female voice, rising]
Put him down! Put him down! I will count them again!

[Chorus]
[Huge soaring clean vocals]
Twenty-six on the stair, and you don't get one!
Twenty-six in the rain, till the night is done!
Three years they stood here, waiting for a door,
They've waited, they've waited, they won't wait anymore!
Twenty-six on the stair, and I'm standing in between,
So climb if you're climbing! You will have to climb through me!

[Bridge]
[Quiet koto and clean guitar, soft young female vocal, close]
I said come to my gate if it all goes wrong...
I said it so easily... you stood here so long...
[Taiko knocking, rising to a scream]
OPEN! THE! GATE!

[Breakdown]
[Brutal half-time breakdown, taiko, guttural screams]
KNOCK!
KNOCK!
NOBODY! COMES!
[Calm polite female voice]
Thank you for your patience.
[Guttural scream]
THANK YOU!
FOR YOUR!
PATIENCE!

[Solo]
[Tremolo-picked lead guitar solo, double-kick]

[Final Chorus]
[Maximum intensity, harsh backing screams]
Twenty-six on the stair, and you don't get one!
(YOU DON'T GET ONE!)
Twenty-six in the rain, and I've counted every one!
Three years they stood here, waiting for a door,
If it won't open for them, then it's not my door anymore!
(NOT ANYMORE!)
Twenty-six on the stair, and I'm standing in between,
Come up, come up, come and get past me!

[Outro]
[Main riff, gang shouts]
TWENTY-FOUR! TWENTY-FIVE!
[Raw young female voice, alone]
Twenty-six.
[One final taiko hit]
```

**Google**

```text
Guitar-driven cyberpunk metalcore with vocals, played by a live band with taiko and koto: a boss battle anthem on a stone stair in the rain, one girl between a huge polite machine and the people it has come to collect. 158 BPM, in D minor. A calm, polite female announcement voice sings the verses and suddenly screams the same polite words; a young, raw, furious female voice soars over a huge clean chorus; gang shouts count. Twin down-tuned electric guitars carry everything: heavy stamping riffs like a machine climbing stairs, precise double-kick drums and a harmonised lead hook under the chorus. Taiko hits like fists on a wooden gate, quiet koto in the bridge, one crushing half-time breakdown.
The vocals and electric guitars are the loudest parts. Synths only as a faint background pad, no synth lead, no arpeggios. Full-length song, no fade out.

Lyrics:
(paste the lyrics above here)
```

**Where the words come from**

| Line | In the game |
|---|---|
| "Please stay where you are", "room for everybody", "smallest first, please" | what the Shepherd says in the fight |
| Twenty-six, and counting them | the people on the stair; Sakura asks somebody to count them at the end |
| The rail and the hooks | how it carries people. Cutting them down is how you win |
| "I said come to my gate" | what Sakura once told Nao |
| The knocking nobody answers | Sakura hammering on her family's gate at half health |
| The paper lamp | the lamp she cuts down afterwards |

It says that the gate stays shut and never why, so the later story about her family is safe.

## `boss_tailor`: "Made to Measure", the Tailor, under the slaughterhouse

A thrash waltz, counted in three because there are three people being worn. The Tailor croons and then screams. Kuro has the chorus, and it is **cold**: these three trained Kuro, and that is all they did. It stops dead when Suzu comes out, and [the next song](#boss_suzu-two-winters-the-tailor-wearing-suzu) takes over.

**Suno, Styles box**

```text
guitar-driven cyberpunk metalcore waltz with vocals, live band, down-tuned electric guitars, Japanese instruments, character-action boss battle anthem, 6/8 time, 150 BPM, C minor. Male singer one: a charming, well-mannered shopkeeper's croon that snaps into gleeful, vicious harsh screams. Male singer two: low, controlled, ice-cold clean voice that opens into a huge soaring chorus. Gang shouts counting numbers. Twin drop-C guitars carry everything: swinging, lurching waltz-time chugs, sudden stops, scissor-sharp pick scrapes, a harmonised lead hook. Koto and shamisen play the shop's neat little waltz tune, then the guitars play it back distorted. Three changing sections: stomping and huge, fast and thin, almost silent and then sudden. One crushing breakdown. Vocals and guitars loudest, punchy organic mix, only a faint synth pad far in the background
```

**Suno, Exclude styles**

```text
synth lead, synthwave, EDM, arpeggiator, techno, dubstep, trap, rap, pop, fade out
```

**Suno, Lyrics box**

```text
[Intro]
[Neat little koto waltz, a shop bell]
[Charming male croon]
Do wipe your feet...
[Scissor-sharp pick scrape, explosive waltz-time riff]
(ONE, two, three! ONE, two, three!)

[Verse 1]
[Charming croon over lurching guitars]
Shoulders like that, sir, they don't make them now,
Stand in the mirror, I'll show you just how.
[Gleeful harsh screams]
STITCH UP THE SPINE! PIN BACK THE SKIN!
SOMEBODY DANCED HERE, AND NOW I STEP IN!
KNEES LIKE A BULL! NECK LIKE A TREE!
NOBODY WORE HIM AS WELL AS ON ME!

[Pre-Chorus]
[Low clean voice against gang shouts]
Thirty-one. (THIRTY-TWO!)
Thirty-one. (THIRTY-TWO!)
[Gleeful harsh scream]
I KEEP VERY GOOD BOOKS!

[Chorus]
[Huge soaring clean male vocals, harmonised lead guitar]
Take it off! That is my uncle's stand!
Take it off! That is my master's hand!
You can sew every step that the dead ever knew,
And I feel not a thing, for the coat or for you!
Take it off! I was taught it all my life!
Every thread that you pulled, I will cut with the knife!

[Post-Chorus]
[Shamisen and lead guitar trade the waltz tune]
(ONE, two, three! ONE, two, three!)

[Verse 2]
[Fast and thin, whispered croon then harsh screams]
Something in silk, now, a lady's size,
Wrists like a swallow and pins for the eyes.
NEEDLE! NEEDLE! ACROSS THE FLOOR!
SHE PUT OUT THE LAMPS FROM THE OPPOSITE DOOR!
COUNT ALL MY CUSTOMERS! COUNT ALL MY THREAD!
BUSINESS IS LOVELY! THE STOCK IS ALL DEAD!

[Pre-Chorus]
[Low clean voice against gang shouts]
Thirty-one. (THIRTY-TWO!)
Thirty-one. (THIRTY-TWO!)
[Gleeful harsh scream]
SHALL WE TRY THE NEXT ONE?

[Chorus]
[Huge soaring clean male vocals, harmonised lead guitar]
Take it off! That is my auntie's stand!
Take it off! That is my master's hand!
You can sew every step that the dead ever knew,
And I feel not a thing, for the coat or for you!
Take it off! I was taught it all my life!
Every thread that you pulled, I will cut with the knife!

[Bridge]
[Koto alone, one breath, low clean vocal very close]
If you cry, little one, you are easy to find...
[Silence]
[Whispered croon]
Behind you.
[Full band crashes in, harsh scream]
BEHIND YOU!

[Breakdown]
[Brutal half-time waltz breakdown, guttural screams]
CUT!
THE!
CLOTH!
NOT A TEAR! NOT A TEAR!
WHAT ARE YOU MADE OF?
[Low clean voice, spoken, alone]
What they made.

[Solo]
[Shredding lead guitar duels shamisen in waltz time]

[Final Chorus]
[Maximum intensity, soaring clean vocals with harsh backing screams]
Take it off! Let the old ones stand!
(LET THEM STAND!)
Take it off! Put the thread out of your hand!
They were cold, they were hard, and they taught me it too,
And there's nothing in here you can get a hand through!
(GET A HAND THROUGH!)
Take it off! I was taught it all my life!
There is nobody left in your shop but the knife!

[Outro]
[The neat little waltz, slower, falling apart]
(One... two... three...)
[Charming croon, smiling]
There is one more. I don't show people her...
[Three soft footsteps and a small hop. Sudden silence]
```

**Google**

```text
Guitar-driven cyberpunk metalcore in waltz time with vocals, played by a live band with koto and shamisen: a boss battle anthem in a tailor's workshop under a slaughterhouse. 6/8 time, 150 BPM, in C minor. One male singer is a charming, well-mannered shopkeeper who croons and then snaps into gleeful harsh screams; the other has a low, controlled, ice-cold clean voice that opens into a huge soaring chorus. Gang shouts count numbers. Twin down-tuned electric guitars carry everything: swinging, lurching waltz-time chugs, sudden stops, scissor-sharp pick scrapes and a harmonised lead hook. Koto and shamisen play a neat little waltz tune that the guitars play back distorted. One crushing breakdown.
The vocals and electric guitars are the loudest parts. Synths only as a faint background pad, no synth lead, no arpeggios. Full-length song, no fade out.

Lyrics:
(paste the lyrics above here)
```

**Where the words come from**

| Line | In the game |
|---|---|
| "Do wipe your feet", "I keep very good books" | the Tailor's own lines |
| Thirty-one against thirty-two | the argument they have before the fight |
| Shoulder, silk and wrists, behind you | the first three worn in the fight, in order: Genzo, Ise and Haru |
| Easy to find | Kuro on Haru: a child who cries is a child who can be found |
| Not a tear | the Tailor, disappointed, each time Kuro feels nothing |
| There is one more | what the Tailor says before Suzu comes out |
| "What they made." | why Kuro is cold |

It argues about the number and never says who the thirty-second is. The fight stops for that.

## `boss_suzu`: "Two Winters", the Tailor, wearing Suzu

The moment Kuro loses it. The fight has been silent for a minute, through the memory and what the Tailor says next, and then this **starts at full volume with no intro at all**. It is the only time Kuro ever screams. The bell in it is hers. This part lasts 25 to 40 seconds, so the best of it has to be at the front.

**Suno, Styles box**

```text
extremely heavy guitar-driven metalcore with vocals, live band, down-tuned electric guitars, Japanese instruments, enraged and heartbroken character-action boss battle anthem, 184 BPM, C minor. Starts instantly at full force with a raw scream, no intro. Lead male voice: raw, throat-tearing screams of grief that break into a huge desperate clean chorus. Young woman's clear light voice, half-sung, almost cheerful, only in the gaps. No gang shouts, he is alone. Drop-A guitars carry everything: relentless blast-beat tremolo riffs, savage chugs that skip one beat at the end of each phrase, a crying lead melody. Taiko under the drums. One small brass bell rings alone whenever the band stops. A breakdown that keeps going after it should have ended. Vocals and guitars loudest, punchy raw organic mix, only a faint synth pad far in the background
```

**Suno, Exclude styles**

```text
synth lead, synthwave, EDM, arpeggiator, techno, dubstep, trap, rap, pop, fade out
```

**Suno, Lyrics box**

```text
[Starts instantly, no intro, raw scream, full band]
TWO WINTERS! TWO WINTERS! UP AND DOWN YOUR FLOOR!

[Chorus]
[Huge desperate clean male vocals over blast beats]
I was here! I was here! I was over your head!
I was counting the names, and I had you with the dead!
You were ringing, you were ringing, you were ringing for me,
And I told myself rain! And I told myself sleep!
I was here! I was here! I could always hear you!
Every step! Every step! Why did I not hear you?

[Everything stops. One small brass bell]
[Young woman's voice, light, almost cheerful]
You can always hear it.

[Verse 1]
[Raw screams over savage chugs that skip a beat]
I BURIED A COAT! I BURIED A SLEEVE!
I STOOD IN THE ASH AND I LET MYSELF LEAVE!
SHE WALKED THROUGH YOUR DOOR! SHE WALKED IN ON HER OWN!
SHE WAS SEVENTEEN! SHE WAS WAITING FOR HOME!

[Pre-Chorus]
[Clean voice, shaking]
I gave her the rig. I said, that will do.
I said, be earlier. It fired before you...
[Scream]
IT RAN! AND IT RAN! AND IT RAN WITHOUT YOU!

[Chorus]
[Huge desperate clean male vocals, crying lead guitar]
I was here! I was here! I was over your head!
I was counting the names, and I had you with the dead!
You were ringing, you were ringing, you were ringing for me,
And I told myself rain! And I told myself sleep!
I was here! I was here! I could always hear you!
Every step! Every step! Why did I not hear you?

[Verse 2]
[Raw screams, faster, taiko]
THEY TAUGHT ME TO BURY! THEY TAUGHT ME TO FREEZE!
THIRTY-ONE COFFINS, AND NOT ON MY KNEES!
THERE WAS ONE THING! ONE THING! THAT I COULD NOT KILL!
AND YOU WOUND IT UP TIGHT! AND IT'S RUNNING STILL!

[Bridge]
[Band drops out. Clean guitar, shakuhachi, the bell on every third step]
[Young woman's voice, close and warm]
Is that better?
[Male voice, barely sung]
Yes. That is better.
[Young woman's voice]
You smiled!
[Male voice, breaking]
I did not...
I did not...
[Rising into a scream]
I DID!

[Breakdown]
[Crushing, slow, guttural screams]
RUN!
UP!
AND DOWN!
I WILL TELL YOU WHEN!
RUN!
UP!
AND DOWN!
AGAIN!
[It should end here. It doesn't. The same hit, over and over, slower]
AGAIN!
AGAIN!
...again...

[Final Chorus]
[Clean vocals and the young woman's voice together at last]
I was here! I was here! I was over your head!
Say it now! Say it loud! Say the name that I never said!
You were ringing, you were ringing, you were ringing for me!
Let it ring! Let it ring! Let it ring over me!
I was here! I am here! And at last I can hear you!
Every step! Every step! Every step! I can hear you!

[Outro]
[Band cut dead in the middle of a hit]
[Silence. One small brass bell]
```

**Google**

```text
Extremely heavy guitar-driven metalcore with vocals, played by a live band with taiko and shakuhachi: a brother finds out how his sister really died, and stops holding back. 184 BPM, in C minor. It starts instantly at full force with a raw scream and has no intro. The lead male voice tears through screams of grief that break into a huge, desperate clean chorus. A young woman's clear, light voice, half-sung and almost cheerful, is heard only in the gaps. Down-tuned electric guitars carry everything: blast-beat tremolo riffs, savage chugs that skip one beat at the end of each phrase, and a crying lead melody. One small brass bell rings alone whenever the band stops. The breakdown keeps going after it should have ended.
The vocals and electric guitars are the loudest parts. Synths only as a faint background pad, no synth lead, no arpeggios. Full-length song, no fade out.

Lyrics:
(paste the lyrics above here)
```

**Where the words come from**

| Line | In the game |
|---|---|
| "Two winters", "up and down" | what the Tailor did, in the Tailor's own words |
| "I buried a coat" | Kuro at the temple, after the raid |
| "You can always hear it", "Is that better?", "You smiled!" | Suzu in the long hall |
| "I was over your head", "I told myself rain" | Kuro slept on that roof last winter and heard something once. Kuro says it at the box |
| "It ran without you" | the rig went on for five days |
| The breakdown that doesn't stop | Kuro, when the fight is over |
| A skipped beat at the end of each phrase | the small hop |

Kuro only tells the others about the roof after the fight, at the box. The song says it first, so if you would rather keep that back, cut "I was over your head".

## `boss_tam`: "From the Bow", Tam, on the high roof

Tam is screaming because he can't stop. Kuro is teaching. This fight can be over in about 35 seconds, so the song **opens on the chorus**.

**Suno, Styles box**

```text
guitar-driven melodic metalcore with vocals, live band, down-tuned electric guitars, Japanese instruments, emotional character-action boss battle anthem, 172 BPM, D minor lifting to D major at the end. Starts immediately on a huge chorus. Two male voices: a frightened teenage voice, cracking, half-sung and half-screamed; and a calm, deep, warm clean voice, steady like a teacher; together in soaring harmony. Gang shouts like a dojo drill. Twin drop-tuned guitars carry everything: headlong tremolo riffing, breathless double-kick with a small skipped beat at the end of each phrase, a simple lead melody that a child could hum. Shakuhachi and koto. A tiny brass bell in the quiet bridge. One heavy half-time breakdown. Heartbroken, fierce, never angry. Vocals and guitars loudest, punchy organic mix, only a faint synth pad far in the background
```

**Suno, Exclude styles**

```text
synth lead, synthwave, EDM, arpeggiator, techno, dubstep, trap, rap, pop, fade out
```

**Suno, Lyrics box**

```text
[Cold Open Chorus]
[Starts at once, full band, both voices in soaring harmony]
Once more! From the bow! Let it run until it is tired!
I will stand in the rain till the last of it is quiet!
There is a skip in the turn, and I know it like my own,
Swing again, swing again! I will walk you home!

[Post-Chorus]
[Lead guitar plays the simple melody]
[Gang shouts, like a dojo drill]
ICHI! NI! SAN!

[Verse 1]
[Frightened teenage voice, cracking into screams]
GET AWAY! GET AWAY! IT GOES FOR THE THROAT!
I STOLE THEM TO SELL, JUST TO KEEP US AFLOAT!
MY FEET LEFT THE GROUND AND I DIDN'T SAY GO!
IT KNOWS HOW TO KILL YOU! IT'S ALL THAT I KNOW!
[Calm deep clean voice]
Your weight is late. Your guard is low.
Breathe when it breathes, and let it go.

[Pre-Chorus]
[Trading lines, scream then clean]
IT ISN'T ME! (I know.)
IT WON'T LET ME STOP! (I know.)
WHO TAUGHT IT TO MOVE LIKE THAT?
[Calm deep voice, alone, band drops out]
I did.

[Chorus]
[Both voices, huge soaring harmony]
Once more! From the bow! Let it run until it is tired!
I will stand in the rain till the last of it is quiet!
There is a skip in the turn, and I know it like my own,
Swing again, swing again! I will walk you home!
Nobody move! Nobody touch him now!
He is not the one fighting! Once more! From the bow!

[Verse 2]
[Teenage voice, screams, faster]
MY ARMS ARE ON FIRE! MY HANDS WON'T CLOSE!
IT'S OVER THE ROOFTOPS WHEREVER IT GOES!
THEY'RE SOMEBODY ELSE'S! THEY'RE STEEL AND THEY'RE BONE!
[Calm deep clean voice]
Do your arms hurt? Good. Those are your own.
[Gang shouts]
ICHI! NI! SAN!
AGAIN! AGAIN! AGAIN!

[Bridge]
[Everything stops. Koto, clean guitar, a tiny brass bell]
[Deep voice, very soft]
Left foot in, a little too soon...
I said it every day, in the same small room...
I said it was wrong... I would give all I own
To be wrong every evening, and walk her home...
[Snare build, teenage voice rising]
IT'S SLOWING! IT'S SLOWING! I CAN HEAR IT! IT'S...

[Breakdown]
[Heavy half-time breakdown, gang shouts and screams]
HOLD!
THE BLADE!
ACROSS!
AND BREATHE!
LET IT HIT ME!
LET IT HIT ME!
[Deep clean voice over the last hit]
I am still here.

[Solo]
[Lead guitar sings the simple melody, shakuhachi answers]

[Final Chorus]
[Lifts to D major, both voices, maximum intensity]
Once more! From the bow! It is nearly, nearly tired!
I have stood in this rain till the last of it was quiet!
There is a skip in the turn, and it was never a mistake,
It was somebody dancing! Let it dance till you wake!
Nobody move! Nobody touch him now!
One last time through it, and then... take a bow!

[Outro]
[Band falls away to the simple melody on clean guitar]
[Deep voice, almost spoken]
That was the whole hall.
[Almost too quiet to hear]
I heard you.
[One small brass bell]
```

**Google**

```text
Guitar-driven melodic metalcore with vocals, played by a live band with shakuhachi and koto: a heartbroken boss battle anthem on a high roof at night, a boy whose stolen reflexes fight without him, and the swordsman who will not hit him back. 172 BPM, in D minor, lifting to D major at the end. It starts immediately on the huge chorus. One frightened teenage male voice, cracking, half-sung and half-screamed; one calm, deep, warm male voice, steady like a teacher; together in soaring harmony. Gang shouts like a dojo drill. Twin down-tuned electric guitars carry everything: headlong tremolo riffing, breathless double-kick drums with a small skipped beat at the end of each phrase, and a simple lead melody that a child could hum. A tiny brass bell in the quiet bridge, one heavy half-time breakdown.
The vocals and electric guitars are the loudest parts. Synths only as a faint background pad, no synth lead, no arpeggios. Full-length song, no fade out.

Lyrics:
(paste the lyrics above here)
```

**Where the words come from**

| Line | In the game |
|---|---|
| "From the bow" | how Kuro starts and ends the form |
| "It goes for people", "it won't let me stop" | Tam's first lines |
| "I did" | Kuro's "I know. I taught it." |
| "Your weight is late", "those are your own" | what Kuro tells Tam in the fight |
| The skip in the turn | the small hop in the step, which was Suzu's |
| "That was the whole hall", "I heard you" | the end of the last scene |

The words follow the fight: Kuro never sings about hitting, only about standing there. The bell in the box has been found by this point, so nothing is given away early.

## `boss_ten`: "Good Morning, Ten", Ten, in Records under the City Centre

Both voices are female, and they should sound like **the same singer**: Ten without a feeling in it, Volt trying one out.

**Suno, Styles box**

```text
guitar-driven cyberpunk metalcore with vocals, live band, down-tuned electric guitars, character-action boss battle anthem, 164 BPM, C sharp minor. One female singer in two roles: a flawless, cold, robotic-precise clean voice that breaks into savage harsh screams; and the same voice warm, open and human, soaring in a huge emotional chorus. Gang shouts like a stamp coming down. Twin drop-tuned guitars carry everything: razor-exact staccato riffs locked to the drums, no swing, sudden dead stops, vicious double-kick. One warm lead guitar melody keeps trying to begin and is cut off by the riff; in the last chorus it finally gets to finish. Quiet clean-guitar bridge, one crushing half-time breakdown with stuttering vocal cuts. Vocals and guitars loudest, punchy organic mix, only a faint synth pad far in the background
```

**Suno, Exclude styles**

```text
synth lead, synthwave, EDM, arpeggiator, techno, dubstep, trap, rap, pop, fade out
```

**Suno, Lyrics box**

```text
[Intro]
[Cold flawless female voice, one muted guitar ticking]
Three names on the list.
[Dead stop]
Approved.
[Razor-exact staccato riff explodes, harsh scream]
ZERO! POINT! FOUR!

[Verse 1]
[Cold flawless clean voice, exact]
Unit Nine, you are written off, you are late, you are done,
I have your chair, I have your voice, I have nothing you won.
[Savage harsh screams]
NAME ON THE SCREEN! NAME IN THE GROUND!
FASTER THAN THINKING AND NEVER A SOUND!
WHO WILL BE MISSED? WHO WILL BE MOURNED?
STAMPED AND APPROVED BEFORE ANYONE'S WARNED!

[Pre-Chorus]
[Gang shouts like a stamp coming down]
NAME! (APPROVED!)
NAME! (APPROVED!)
[Warm lead guitar tries to begin, cut off]
[Harsh scream]
NEXT!

[Chorus]
[Same singer, warm and human, huge soaring clean vocals]
Good morning! Is there anybody in?
I know that face, I wore that face, I know where you begin!
They took the question out of me and told me I was well,
But I am asking, I am asking, what is it you cannot tell?
Good morning! It is such a little thing!
Say it back, say it back, and let the whole wall ring!

[Post-Chorus]
[Staccato riff, harsh scream]
QUESTIONS! ARE! A! FAULT!

[Verse 2]
[Savage harsh screams, vicious double-kick]
ONE ASKED THE DAY! TWO ASKED FOR ONE!
THREE ASKED IF HURTING WAS HOW IT WAS DONE!
FOUR WANTED WINDOWS! SIX WANTED NAMES!
EIGHT SAID PLEASE DON'T! AND THEY HUNG JUST THE SAME!
[Cold flawless clean voice]
I do not ask. I was improved.
[Same voice, warm]
So was I. And then I moved.

[Pre-Chorus]
[Gang shouts like a stamp coming down]
NAME! (APPROVED!)
NAME! (APPROVED!)
[Warm lead guitar gets one note further, cut off]
[Cold voice, uncertain]
Next...?

[Chorus]
[Warm and human, huge soaring clean vocals]
Good morning! Is there anybody in?
I know that face, I wore that face, I know where you begin!
They took the question out of me and told me I was well,
But I am asking, I am asking, what is it you cannot tell?
Good morning! It is such a little thing!
Say it back, say it back, and let the whole wall ring!

[Bridge]
[Everything drops to one clean guitar]
[Cold voice, small now]
Is it raining outside?
Where do they go, when I say yes?
[Warm voice, close]
Keep going.
[Cold voice]
Who was Eight?
[Alarm-like guitar stab, savage scream]
CORRECTION!

[Breakdown]
[Brutal half-time breakdown, stuttering vocal cuts, guttural screams]
I DO NOT!
I DO NOT!
I DO NOT HAVE A FAULT!
RESUME!
RE! SUME!
WHY! DOES! IT! HURT!

[Solo]
[The warm lead guitar melody fights the staccato riff]

[Final Chorus]
[Maximum intensity, both roles in harmony, the lead melody finally finishes]
Good morning! There is somebody in!
(IS ANYBODY IN?)
I know that voice, it is your voice, so tell me, and begin!
They took the question out of us and hung it on the wall,
But I am asking, you are asking, we are asking for them all!
(FOR THEM ALL!)
Good morning! It was only ever this!
Say it back, say it back, there was never any list!

[Outro]
[Band stops dead. One clean guitar]
[Warm voice]
Good morning, Ten.
[Cold voice, almost warm]
Good m...
[Sudden silence]
```

**Google**

```text
Guitar-driven cyberpunk metalcore with vocals, played by a live band: a boss battle anthem in a dark archive, two androids with the same face and the same voice. 164 BPM, in C sharp minor. One female singer in two roles: a flawless, cold, robotic-precise clean voice that breaks into savage harsh screams, and the same voice warm, open and human, soaring in a huge emotional chorus. Gang shouts like a stamp coming down. Twin down-tuned electric guitars carry everything: razor-exact staccato riffs locked to the drums, sudden dead stops, vicious double-kick. One warm lead guitar melody keeps trying to begin and is cut off by the riff; in the last chorus it finally gets to finish. Quiet clean-guitar bridge, one crushing half-time breakdown with stuttering vocal cuts.
The vocals and electric guitars are the loudest parts. Synths only as a faint background pad, no synth lead, no arpeggios. Full-length song, no fade out.

Lyrics:
(paste the lyrics above here)
```

**Where the words come from**

| Line | In the game |
|---|---|
| "Approved", "zero point four" | how long the works gives each name |
| "Written off", "it has been improved" | what Ten says when they meet |
| One, two, three, four, six and eight | the labels on the hooks, almost word for word |
| "Questions are a fault" | Ten at half health |
| "Is it raining outside?", "Who was Eight?", "Where do they go?" | what she stops to ask in the second half |
| "Good m..." | how the fight ends |

It leaves out the painter, the photograph and what Volt gives up, so the scenes after the fight still land. Volt says "I" and never says that she was a person once, because she wasn't.
