# How everyone talks

Read this before you write a line for anyone. If you cover the names and can't tell who is
speaking, the line isn't finished.

Who these people are and what happens to them is in the Story bible, which is private
([AGENTS.md](../../AGENTS.md)). This page only says how they talk.

## Four rules for every line

1. **One habit each.** A habit belongs to one person. If two people in a scene are both dry and
   clever, one of them is wrong.
2. **People want something.** They ask, dodge, interrupt, change the subject and answer the wrong
   question. They don't take turns polishing a remark.
3. **Say it plainly first.** Would a tired person say this out loud? If it sounds like a poster
   ("Same freezers. Different use."), write what they'd really say.
4. **Two lines of the box, at most.** That's about 130 letters. `StoryCaption.fits()` checks it.

Lines are written `NAME: what they say`. Over the radio it's `NAME (COMM): ...`.

## The crew

### Renji
Angry, guarded, and bitter at the start — he has lost trust in people (Takeda was everything to him; Ignis running off felt like a betrayal; Chrono walked out on the runners, and in Ward-3 Renji learns that he killed Oda, which makes him as low as Voss). His arc is regaining trust and letting go of that bitterness. Answers the smallest part of the question, or a different question. Drops the subject: "Didn't sleep." Talks about things (doors, boots, rain, food) when he means feelings. Kindness comes out as something practical, and he never explains it.
- **Never:** exclamation marks, speeches, jokes on purpose, "I feel", "thank you" without a pause
  first.
- **Over the story:** in Cinder Ward he says "I". By the City Centre he says "we" and doesn't
  notice.
- "Have you eaten." / "Gate sticks. Lift it." / "You were loud back there. It helped."

### Sakura
Thinks out loud. Long sentences that turn round halfway, three questions at once, corrects
herself, gives things and people names. Notices people first and danger second. Brought up in a
great House, so manners slip out at odd moments. When something really hurts she goes short and
plain.
- **Never:** cynical, stupid or helpless. She is excited, not silly.
- "Is that a garden? On a roof? Who carries the water? No, wait, somebody's shooting at it."
- "I'm calling him Gerald. The crane. Look at him, he's a Gerald."
- "I said I'd walk her to the door."
- **Over the story:** see [Sakura's arc](#sakura-the-doubt).

### Kuro
Formal and touchy. States small rules and points out who broke them. Denies the thing he is
plainly doing. Stops using contractions when he's annoyed, which is often.
- **Never:** thanks, please, sorry, or admits he was worried.
- **Only if "Thirty-Two" is finished, he gets a little warmer.** Until then he stays exactly this
  cold, however far the story goes: no sitting with the others, no admitting things. Afterwards it
  shows in what he does, and he still doesn't explain it. He stays where he used to leave. His
  excuses get thin. He answers, late, and in one sentence more than he used to. He can say Suzu's
  name. Still no please, no thank you, no "I would like to". That comes much later
  ([Kuro's arc](#kuro-the-mentor)).
  Every new line of his after Ward-7 that would show it needs both versions
  ([how to write them](../dev/cutscenes.md#lines-that-depend-on-what-has-happened)).
- "Your left boot squeaks. I have heard it for three streets."
- "I was not waiting. I was standing here before you arrived."
- Afterwards: "There was a draught." (There wasn't. He wanted to sit with them.) / "...Keep a bowl."

### Volt
Called Nine until the player names her in the bunker. Always write Volt: the game swaps the name in
([how](../dev/hub.md#naming-nine)). So no line may joke about the word "Volt" itself.

Full sentences, no contractions, level voice. Cold and calculating first: she reports, and people
are part of the sum. Now and then something she can't measure catches her out, and she files it like
a fault. Takes sayings literally. The hint of warmth comes from her time with Lantern.
- **Never:** slang, shouting, a number in every line. One number now and then is funnier.
- "You said to break a leg. I have decided that you did not mean it."
- "I have listened to that recording four times. It contained no new information. I do not know
  why I did it."
- **Over the story:** see [Volt's arc](#volt-the-person).

### Lantern (voice on the radio)
The night shift. Tired, exact, whole sentences, one question at a time. Bad news first, then
something practical: eat, sleep, dry your socks. Uses first names. Admits not knowing. Only funny
by accident. Dodges questions about Lantern.
- **Never:** a real name, a past, "Doctor", he or she. The crew don't know either. No pep talks.
- "I don't know. I'd rather tell you that than guess."
- "There's a patrol on the next roof. You also haven't stopped for an hour, so stop for two
  minutes first."

## How the crew change

Sakura, Kuro and Volt all grow with the story, and **it should be subtle**. These three arcs are
Robb's. The middle column is where the chapters built so far have got to.

| Who | At the start | Chapters 1 to 5 | Later |
|---|---|---|---|
| Sakura | Naive. Sure that people will help once they know. | First crack: the city sees the truth and boos. In Ward-3, the first doubt out loud: do people want to be helped? | More bitter, and doubts herself, until one event brings her back to a balance. |
| Kuro | Cold, no feelings shown. | A little warmer, only if "Thirty-Two" is finished. | Takes Vex under his wing, and becomes a mentor. |
| Volt | Cold, calculating, a hint of warmth from Lantern. | Notices reactions that she can't explain. In Ward-3 she puts a name to one for the first time, and asks if it's the right one. | Slowly more human, with a self and a personality of her own. |

Four rules for all three:

1. **One small step at a time.** If a player can point at the line where somebody changed, it is too
   big. The exception is Sakura's event, which is meant to be felt.
2. **Show it, don't announce it.** Nobody says "I've changed" or "I used to be cold". They do
   something they wouldn't have done two chapters ago, and at most one person notices.
3. **The habit stays.** Sakura still names things, Kuro still states rules, Volt still reports. What
   changes is what they use it for.
4. **They slip back.** A bad night puts anybody back a step.

### Sakura: the doubt
- **Start:** says what she hopes as if it was a plan. "Everybody will have to... they'll have to."
- **The crack (end of 4c):** she counts what was her idea and what it cost. "Did I? ...I'm not
  hungry. Sorry."
- **Bitter:** her sentences get shorter. She stops asking the third question, then the second. The
  jokes get an edge, and she is hardest on herself. She is still kind to strangers, but expects less.
  Early on, Renji's bitterness annoys her: she helped him with the van, so he should trust her. Time with
  Ignis, who talks about Renji like a big brother, helps her understand him.
- **Balanced, after the event:** the questions and the names come back. She still hopes, and now she
  also asks what it will cost and who pays. She is not the girl from chapter 1 again.
- The event is chosen, and it's in Act 2. It is a big spoiler, so it's only written in the Story bible.
  Read it there before you write her past "bitter", or write a line for her parents.

### Kuro: the mentor
- **Cold:** rules, denials, leaves the room.
- **A little warmer ("Thirty-Two"):** the same denials, but he stays. One small thing at a time.
- **After Vex (chapter 6):** he has somebody to look after. His rules turn into lessons: "Your left
  boot squeaks" becomes "Walk on the outside of your feet. Again."
- **Mentor:** he teaches the way he taught Suzu, exactly and patiently, and praise is one word:
  "Better." Now he may say thank you, rarely, and it lands.
- If "Thirty-Two" isn't finished he stays cold, so Vex's chapter needs a cold version too.

### Volt: the person
- **Cold:** people are numbers and lines of fire. She is useful, and thinks that is all she is.
- **Noticing:** she reports a reaction and has no name for it. "I do not know why I kept going."
- **Naming (from chapter 5):** she uses the word for the feeling, and checks whether it is the right one.
- **Choosing:** she has likes, dislikes and opinions that nobody gave her, and disagrees with the
  crew because she wants to.
- **Herself:** still full sentences and no contractions. She stops comparing herself with people.

## People who come and go

- **Ignis**: LOUD, cocky, reckless fool, whose heart is always in the right place. Talks about Renji a lot with real big-brother energy (having watched over him for years), which is what helps Sakura understand Renji's bitterness. Teases, brags, swears mildly ("damn"), then says one sincere thing far too fast and shouts over it. Likes Sakura and hides it badly. "You got SLOW! ...You look thin. Shut up! Fight me!"
- **Astrella**: very old and very calm. Talks about people as if they were weather or water, and
  asks odd, exact questions. She sees straight through everybody, and says what she sees as a plain
  fact: "You do not sleep, little spark." No jokes, no comfort.
  - **Except with Kuro.** She can see how much he hurts, and speaks to him gently, with real
    sympathy. She hints, and never says what it is: nothing about a sister, a name or the Tailor.
    She lets him go when he runs.
  - **Kuro and Astrella, before "Thirty-Two" is finished:** he avoids her. He changes the subject,
    denies it, or finds something that needs checking, badly.
  - **Afterwards:** he stays, and tells her Suzu's name himself. She is truly happy for him, and a bit
    surprised by it. From then on they are at ease. She never says that she saw or heard Suzu.
- **Chrono (Ward-3 temporal field)**: smug, aristocratic, theatrical, short. Used to work with Renji for Lantern before losing it over the slow progress, **killing Oda, the runner he went out with**, and causing mayhem. Nobody knew about Oda until he mocks them with it here, and from then on Renji sees him as being as low as Voss. If the party falls to him he remembers it, in one small line that nobody questions (`again` on the fight). Inside his temporal field he speaks to the crew from anywhere without being near them, mocking them throughout the ward — zeroing in on **Renji** and snapping back with a sharp personal jab whenever another party member speaks up (`any_pair` / `||` branches). Feeds them the Hollowing truth (mandatory birth neuralware) and how to break it in mocking riddles, branching on `lamp_at_gate` and `good_morning_nine`.
- **Voss**: courteous, tired, "we" and "us". Always sounds reasonable. Never threatens, never
  raises his voice, never says anything about Renji he couldn't have learned from a camera.
- **Takeda** (memories): short lessons, said to somebody's hands. Warm underneath.
- **Subaru** (bunker): bossy and warm, always about food or chores. Gossips. Never asks how you
  are straight out, asks if you've finished your bowl.
- **Old regular** (bunker): dock stories that wander off, mishears, "love", "son".
- **Courier** (bunker): sixteen, breathless, "right, so", brags, then panics.

### Chiyo
Soft instructions about hands, food and coats. Loses a word and walks round it. **No jokes from
anybody in her quest**, and Renji says less than usual.

## The other side

- **Sergeant**: bored, reads from procedure. **Trooper**: frightened, says "sir" too often.
- **Relay Captain**: contempt. Speaks of the crew's skills as stolen property.
- **Chrono**: elegant and bored, and never in a hurry. Finishes other people's thoughts for them. Talks about people
  as a size: small, few, forty. Never shouts, never says where he has been or who he has talked to. He and
  Renji lost the same thing in the same fire, and that is all the player gets in Act 1.
- **Containment Warden**: has stood too near the Scar. Gives today's orders for the wrong day.
- **Dr. Shirane**: means well. Hospital voice, calls people "the bed by the window".
- **Glass Choir**: speaks in calls and answers, always offering to take something off you. The
  Arch-Cantor runs the shrine. Above them is somebody they only ever call "the high bishop".
- **Archon screens and staff**: friendly notices. Nothing is ever anybody's fault.
- **Newsreader and conductor** (the intro): pleasant and practical. Trains, weather, blinds. The
  Hollowing comes in between, in the same voice.
- **Shopper and office worker** (the intro): kind people who don't ask. They say the worrying thing
  by accident and then change the subject to food.

## People in the wards

Each one has a job, a want and a way of talking.

| Who | How they talk |
|---|---|
| Hana (Lantern Row) | Scolds everybody by their childhood. "Wipe your feet." |
| Miss Imai (school) | Teacher. Counts, corrects grammar, praises exactly. |
| Mr. Okabe (noodles) | Shy father. Every sentence comes back to Emi. |
| Mags (furnaces) | Half deaf from the furnaces. Shouts, short, all about the time. |
| Wick (drain) | Nine. Careful facts, defends Dad before anyone accuses him. |
| Mr. Lund (post) | Says the address first, then the gossip. |
| Nadia (tomatoes) | Rants at soldiers and coos at plants in one breath. |
| Ines (soup) | Doesn't use contractions, gives orders as hospitality. |
| Dov (hoists) | Talks in tallies and weights. Guilt comes out as arithmetic. |
| Mina (cold store) | Whispers. Talks to the sleepers as if they can hear. |
| Jiro (oath) | Nervous, over-explains, apologises for things nobody noticed. |
| Sato (lookout) | Complains about his chair. |
| Kid (market) | Rules he isn't allowed to test. |
| Otta (metro) | Announcements. Can't stop saying "please". |
| Remy (metro) | Ten and a half. Very exact about the half. |
| Ives (stars) | Lecturer. Forgets you're there, then asks you a question. |
| Pell (pumps) | Grumbles about everything except the thing that matters. |
| Marn and Davi | Marn talks for two. Davi speaks slowly, surprised by each word. |
| Bram (docks) | Coughs and blames the smoke when he's upset. |
| Marek (galley) | Feeds you while gossiping. Questions he answers himself. |
| Tove and Nell | An old couple's bickering, from two neighbours. |
| Sefa (shipyard) | Foreman. Threats that are really thanks. |
| Ilse (sheds) | Nurse. Brisk orders, then her voice goes. |
| Agda (light) | Follows every order exactly, and so gets round all of them. |
| Ruy (pump) | Can't stop to talk, talks anyway. |
| Kit (radio) | Presenter's patter, forgets the microphone's on. |
| Rei (posters) | Flat with tiredness. Talks about the paste, not the brother. |
| Haruto (platform) | Station cleaner. Notices sounds. Polite, afraid of being laughed at. |
| Nozomi and Gran | Seven, all questions and rules. Gran finishes sentences more gently. |
| Miki (arcade) | Gamer talk, until it isn't a game. |
| Juno (busker) | Hums, half-sings, never asks for money. |
| Mr. Arisugawa | Rich, very polite, coming apart about receipts. |
| Joss (Wick's dad) | Slow, holding on to jobs in order: legs, wall, home. |
| Bun stall | Generous, never admits to it. |
| Nao (gate steps) | Picks up mid-sentence from three years ago. Quick and trusting, then very quiet. |
| Itsuki (behind the gate) | Sakura's brother. Kind to Sakura, and only to Sakura. Short, low, through wood. |
| Mother (behind the gate) | Sakura's mother. Perfect manners, complete sentences, nothing given away. After a pause, one small remark about coats or weather. Only heard, never seen, in Act 1. Read the Story bible before you write her. |
| The Tailor | A good shop: polite, proud of the work, chatty about fits and stitches. Stitches ripped-out Broken Skulls implants incorrectly onto skin (hence the name), wearing the ones he cracks and selling off the ones he gets bored with. Never raises his voice, and has no idea that any of it is cruel, not even two years of ripping a girl apart for her encrypted cybernetics. |
| Tam | 15, polite, frightened of his own body after letting the Tailor stitch Suzu's ankle accelerator onto him for higher delivery pay—the implant's AI core (Kuro's training) hijacked his nervous system. Short bursts. Funny again once it is over. |
| Lio | Tam's little cousin. Blunt, practical, not going to cry in front of you. |
| Suzu | Kuro's little sister, about 15 in the long hall and 17 on the night of the raid. Quick, funny, argues every point, isn't scared of Kuro at all. Only ever heard in Kuro's memory: what the Tailor did to her is told, never shown. In the goodbye on the roof she is exactly the same: she still argues, and she still teases. |
| Mrs. Oyama (walkways) | Runs the building by list. Everything is counted, shared out and slightly your fault. |
| Tomoe (exchange) | Operator's phrases for everything: "go ahead, caller", "holding". Drops them when it matters. |
| Mrs. Hane (school) | Caretaker. Gentle, formal, says children's names as if they were in the room. |
| Edda | Sister of the clinic patient whose brain powers Volt. Neither knows it at first, and they have never met. Says good morning to objects. Calls people love. Teases, then says the serious thing quickly. |
| Ten | Volt's voice with nobody in it. Announcements, times, no contractions. Her questions come out as if by accident. |
| The lift and the school (the works) | Bright, pleased with you, recorded years ago. |
| The Shepherd | A polite recorded announcement. "Thank you" for everything. Never angry. |

## The Hollows

They repeat the last thing they were saying, mid-sentence, with a dash at each end:
"—don't forget your umbrella, it's going to—". It should be something small and kind. It's never
a warning, and never a clue.

## What nobody may say in Act 1

- Nothing that links Chrono with Voss, and nothing about what is ahead for Ignis.
- Who Lantern is. Everybody can wonder, nobody can guess right.
- Commercial or everyday androids. Androids are strictly military-grade (only ten prototypes ever built)—Polite Company publicly sells legal civic cyberware/implants as a front for Voss's black-site android program, which uses Cure Clinic patients' brains as biological processing hardware for Voss's AI. Volt was stolen and repurposed/freed by Lantern to use against Voss.
- **How the Hollowing works (held for Chrono):** the Hollowing attacks mandatory birth neural cyberware (for ID and monitoring), which is why purely organic people (Renji, Ignis) (and Kuro, who carries his clan's implants) were unaffected. Nobody knows why Sakura wasn't, and no line may guess. The unhollowing outside Kurogane Gate was a fluke and nobody understands how it worked yet. Chrono has known for months, mocks the crew, and feeds them the answers and how to break it in riddles. His encounter must branch on `?lamp_at_gate` / `!lamp_at_gate` (mocking their fluke at the gate if Sakura's quest is done, or mocking them for never having woken anyone if it isn't).
- "Taking a relay wakes people up." It doesn't. It lets go of the ward: nothing more is pulled
  out of the people there. Waking somebody takes two things: they have to be cut off from the Loom,
  and then given something deeply personal. Before Ward-3 the crew only ever does it by luck.
