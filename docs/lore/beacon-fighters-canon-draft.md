# Beacon Fighters: Canon Draft (for Robb's approval)

> **Old draft from before the game, kept for reference.** The Story bible rules now ([AGENTS.md](../../AGENTS.md)).

Status: DRAFT. Nothing in the repo or in game has been changed. Once you pick the open questions in section 4, I will write the final canon into `beacon/LORE.md`, update the bot text in `beacon/server/src/bots.rs`, fix the in-game wording, and put it all through a PR into `test`.

Everything below comes from what is actually in the repo on `test` (047b553): `beacon/LORE.md`, `beacon/STORY-ROADMAP.md`, `beacon/story/` (episodes 1 to 12), the bot personas in `bots.rs`, hero and shop text in the games, and the sprite prompt files. Your movement notes (Kuro sneaky and animalistic, Astrella floats, Chrono high-born and smug, Ignis heavy and intimidating, Volt flies with her suit, Sakura very feminine) are used throughout. I found no hero lore in the shared project folder `walk-kit/` beyond those movement and look notes.

---

## 1. Where the lore lives today (six places that disagree)

| Place | What it holds |
|---|---|
| `beacon/LORE.md` | World, factions, backstories, relationship table |
| `beacon/story/season-1-episodes-*.md` | 12 episodes, the only place events actually happen |
| `beacon/STORY-ROADMAP.md` | Planned seasons 1 to 3 |
| `beacon/server/src/bots.rs` | `BEACON_SQUAD_LORE` plus a one-paragraph persona per hero (what the chat bots say) |
| Game files (`bomber.js`, `brawl.js`, `beatemup.js`, `fighter.js`, `cosmetics.js`) | Titles, special names, one-line descriptions, stage and enemy names, shop titles |
| `fighter/*-SPRITE-PROMPTS.md`, `COSTUMES-PROMPTS.md` | Looks and weapons |

---

## 2. Contradictions

**Story facts**

1. **Takeda's hollowing.** LORE and the bots say Renji and Ignis watched Takeda be hollowed "right in front of them", but only a rumor says his husk guards a vault. Episode 9 has Ignis say "I heard the rumor… tell me it's a lie", and Renji goes alone because he only suspects. Both can't be true.
2. **How long they've been apart.** Ep 4: "six months since we traded hits". Ep 10: "for three years they had fought alone". Ten years of training together is stated in eps 4 and 10, but nobody states their ages.
3. **Sakura's family.** LORE: the Kurogane house "refused to sell their dojo". Ep 1 (Sakura herself): "my family hid behind dojo walls while Voss hollowed half this city". Defiant or passive? Also the sprite prompt cites an image `ep10b-the-vault-breach.jpg` that doesn't exist.
4. **Chrono's home.** LORE: child prodigy at the Archon Temporal Institute, family erased for their research. Ep 5 and 11: "same burning ward, same dead family" as Renji (Cinder-Ward). Nothing says why a high-born Institute family lived in Cinder-Ward.
5. **Mira's secret.** LORE and every bot prompt say nobody knows what Mira built. Ep 7 reveals it to the whole team, so the bots are out of date, or episodes 7 onward are spoilers for them.
6. **Volt's origin.** LORE: built in an Archon black-site program, freed by Mira after a kill-switch nearly fried her. Ep 2: "freed my neural limiter six months ago". Ep 2 closing line calls her a "runaway cyborg". Bots say "freed from Archon control". Same idea, three different tellings, and "built" versus "cyborg" is never settled.
7. **Astrella's history is a hole.** She recognises Mira ("Dr. Vance's little spark") and calls Renji "of Cinder-Ward", but no reason is given. The Conclave is "now ash" with no cause.
8. **Takeda's two students, one style.** LORE says both were taught "flame-blade and Aegis-breaking". Renji has a flame blade, Ignis is an unarmed brawler.
9. **Ignis's "secret".** Volt announces his heart-rate spike out loud in ep 4, so Renji, Kuro and Sakura already heard it, yet every bio treats it as a secret.

**Roadmap versus episodes**

10. Roadmap Year 1 has 4 chapters, but the episodes already contain 12, and they cover Vex (planned Q2), Seraphine (Q3) and Takeda-0 (Q4) in Season 1.
11. Roadmap Y3 plans Renji versus Chrono "finally collide" (Ch 11), but they already collide in ep 11. Roadmap Y1 Q1 chapter is "After the Hollowing", which is also the Y3 finale title.
12. The roadmap ends with the Loom "shattered". Ep 12 only breaks the outer ring and Voss escapes.

**Names and wording in the games**

13. Titles drift: Voss is "The Hollow Architect" (roster) and "Weave Architect" (Streets boss). Ignis is "Inferno Brawler" and "Ember Brawler". Chrono is "Time Phantom" and "Time Keeper".
14. One move, many names: Renji's dash is Flame Dash, Dash Step (Bomber) and Cinder-Ward Overdrive (super). Ignis: Magma Ring (story), Magma Surge, Inferno Rush, Volcano Fist. Volt: Plasma Beam (story), Arc Pulse, Overclock Railbeam, EMP Pulse. Chrono: Time Surge (story), Time Rift, Phase Blink, Phase Rewind. Astrella: Starburst (story), Astral Comet, Star Detonation, Celestial Pillar.
15. Fighter stage labels don't match the story: "Ep. 2 · Sakura's Dojo" (ep 2 is Kuro on a rooftop), "Ep. 3 · Kuro's Territory" (ep 3 is the Glass Choir), "Ep. 5 · Volt's Sanctuary" (ep 5 is the Time Scar).
16. Shop title "Ash-Veil Runner" reads "Survived the neon rain above Cinder-Ward" (that's Renji's ep 1, not Ash-Veil).
17. "Beacon" means two things: Lantern's encrypted network in the story, and the Lodestone Beacon chat app. Fun if deliberate, confusing if not.
18. Streets has non-Season-1 enemies and bosses (Enforcer, Obsidian Golem, Iron Commander, Dr. Apex) that appear nowhere in the lore.

**Gaps**: ages for everyone, Chrono's family name, Mira's age and what happened to her hand, Vex and Seraphine's real names, what exactly Aegis and Hollows are physically, Voss's motive beyond "next step of human evolution", and what each hero actually wants once Voss is gone.

---

## 3. Proposed unified canon

**Fixed timeline.** *Year 0* is the Hollowing, three years before the story opens. Season 1 takes place over a few weeks, roughly Year 3.

1. **Takeda.** Former head of Voss's security who went off-grid in Cinder-Ward and took in Renji and Ignis (orphaned out of town, so they avoided mandatory birth neuralware). Takeda never removed his own implant, so on the night of the Hollowing he was hollowed and specifically taken by Voss (an absolute beast in combat) while Renji and Ignis were hurt and could not stop it. Rumour places his husk in a vault; he dies for real in Ep 10.
2. **Renji and Ignis.** Raised together by Takeda from boyhood (about ten years under him). Split after the Hollowing: Renji to Lantern, Ignis alone. They have clashed on and off since, most recently about six months before ep 4. Ep 10's "three years alone" becomes "three years apart".
3. **Takeda's teaching.** He taught one discipline, "Cinder-Ward style": breaking Aegis fields with heat and force. Renji took the blade, Ignis the fists. This fixes the weapon gap.
4. **Sakura.** The Kurogane house refused to sell and refused to fight: defiant on paper, hiding in practice. Sakura leaving to fight is her break with that. Lantern's briefing is how she found Renji.
5. **Chrono.** Used to work alongside Renji for Lantern before losing patience with the slow progress; he went out on a run with another runner, **killed them**, and caused mayhem—making Renji see him as low as Voss. Smug high-born manners are armour over a splintered mind. Surname left open (question A).
6. **Astrella and Mira.** Mira once consulted the Star-Spire Conclave for the Astral harmonics her "bridge" equations rely on. Voss took the Conclave's research and burned it. Astrella was the one who warned Mira and was ignored. This explains the recognition, her coldness, and the Conclave ash. (New invention, needs your OK. Question B.)
7. **Volt.** Strictly military-grade android (never commercial, only ten prototypes ever built)—created in Voss's black-site behind Polite Company (a legal cyberware front), where Cure Clinic patients' brains are stripped down and used purely as biological processing hardware for Voss's military AI (making Volt faster than any man-made AI). Stolen by Lantern and repurposed (freed) to be used against Voss. (Separately, the Hollowing is an attack on mandatory birth neural cyberware for ID/monitoring—why purely organic Renji/Ignis and selective Sakura/Kuro were unaffected; the unhollowing at the gate was a fluke, and **Chrono** has known the reason for months, mocking the crew and giving them answers and hints on how to break it in riddles.)
8. **Mira.** The reveal in ep 7 is canon from that point. Bots get a chapter gate (see below).
9. **Titles.** Final roster titles never change: Beacon Striker, Blossom Ronin, Shadow Shinobi, Cyber Valkyrie, Inferno Brawler, Time Phantom, Astral Mage, The Hollow Architect. Boss tags in Streets keep the title and append the role only in the boss-name line.
10. **Signature moves, one canonical name per hero**, with game variants allowed as "flavour": Flame Dash, Sakura Wave, Smoke Vanish (Shuriken Fan as variant), Plasma Beam (Arc Pulse as variant), Magma Ring (Inferno Rush as variant), Time Surge (Time Rift as variant), Starburst (Astral Comet as variant).
11. **Roadmap.** Season 1 = 12 episodes as written. Vex, Seraphine and Takeda-0 are Season 1. The roadmap's Y1 table becomes episode arcs. Seasons 2 and 3 keep their ideas, with Renji versus Chrono saved for a real duel in the finale, not a repeat of ep 11.
12. **Chapter gating for bots.** `BEACON_SQUAD_LORE` becomes a base layer (setting, relationships) plus per-chapter additions. Season 1 default includes the Mira reveal (ep 7) but not the ep 10 Takeda ending.

---

## 4. Polished hero bios (draft in-game and canon text)

Each has a bio (comics and lore page), a blurb (one line for hero select and shop, spoiler-free) and a voice line (what the chat bots follow).

### Renji, Beacon Striker `#ff8426`
**Bio:** Renji was raised in Cinder-Ward under Master Takeda, who was everything to him. The night of the Hollowing took Takeda, Ignis running off felt like a betrayal, and Chrono killing a fellow runner under Lantern left Renji seeing him as low as Voss. Angry, guarded, and bitter, Renji carries a thermal-core katana and fights for Lantern's network because it points at Voss—slowly learning to trust again and let go of his bitterness alongside a crew where everyone carries their own weight.
**Blurb:** Cinder-Ward swordsman. Burns through shields, carries a ward's worth of grief.
**Voice:** Few words, steady, dry. Never loud.

### Sakura, Blossom Ronin `#f472b6`
**Bio:** The youngest daughter of the Kurogane ronin house grew up behind tradition, dojo walls, and an unspoken rule that Kurogane do not get involved. At nineteen she left with her blade and a pink scarf to stop watching a city fall. Graceful, bright, with an iron will under the ribbons, she cuts with petal-bright arcs of compressed air called Sakura Wave. She is the first person in three years to push Renji, the only one who can make Kuro blink, and she has no idea why Ignis goes red whenever she speaks.
**Blurb:** Leaves her family's dojo to fight. Bright, graceful, impossible to discourage.
**Voice:** Warm, quick, a little teasing, always sincere.

### Kuro, Shadow Shinobi `#f43f5e`
**Bio:** The Broken Skulls clan—cyber shinobi who surgically implant heavily encrypted enhancements into their bodies—taught Kuro stillness, precision and how to bury what he feels. Voss hired the Tailor to wipe them out, and Kuro is the one that was missed. He keeps his lower face covered behind his scarf, moves low and silent, more animal than man, and is hunting the ripped-out, stolen Broken Skull implants his enemies wear. He shares a rooftop with the team only because the targets overlap. Sakura's noise annoys him; he quietly keeps her blind side covered anyway.
**Blurb:** Last of the Broken Skulls. Silent, animal-quick, takes his clan's stolen implants back.
**Voice:** Cold, deadpan, minimal. One short sentence is plenty.

### Volt, Cyber Valkyrie `#38bdf8`
**Bio:** Androids are strictly military-grade, and Volt is one of ten prototypes ever built—created in Voss's black-site by running a military AI on biological brain hardware harvested from Cure Clinic patients, giving her faster processing than any man-made computer. Stolen by Lantern and repurposed (freed) to be used against Voss, she sorts everything into probabilities and ran 14,000 simulations to decide that Renji's cell was the best chance of stopping the Loom. Her armoured frame lets her fly, with thruster boots, a plasma gauntlet and a visor that reads the room. She is learning that Sakura's morale beats her math, and that she doesn't like how little she knew about Lantern.
**Blurb:** Stolen military-grade android tied to Voss, freed by Lantern. Flies, runs the odds, learning not to trust them blindly.
**Voice:** Precise and calm, quoting percentages, with occasional dry wit.

### Ignis, Inferno Brawler `#fbbf24`
**Bio:** Ignis is the biggest man in any room, and he knows it. Takeda raised him beside Renji; after the Hollowing he refused to take orders from anyone and set out to burn his way to Voss alone. He fights with magma-wrapped fists, loud and heavy, and he frightens people on purpose. Under it is a decent man who still grieves his master and still checks on his brother's flank. He tells everyone he is not on anyone's team. He is quietly in love with Sakura, and has lost that secret to Volt's sensors.
**Blurb:** Takeda's other student. Heavy, loud and fearless. Fights alone, and fights for you.
**Voice:** Loud, blunt, easily flustered about Sakura.

### Chrono, Time Phantom `#34d399`
**Bio:** Born into a high house of the Archon Temporal Institute, Chrono was a prodigy who never doubted he was the cleverest person alive. Then Voss erased his family for their research. He stole the Chronos-Fracture rig and wired it into his own spine, becoming a god of time at the cost of a mind that no longer holds together. He is elegant, contemptuous and bored by lesser beings, and his Time Scars are tearing the city apart. He will help anyone whose aims line up with his revenge, and he will kill anyone who gets in the way.
**Blurb:** Prodigy, thief of time. Brilliant, smug and a danger to everyone near him.
**Voice:** Smug, aristocratic, mocking, short.

### Astrella, Astral Mage `#c084fc`
**Bio:** The last of the Star-Spire Conclave floats above the world rather than walking in it. She commands Astral harmonics older than any chrome, and her task is not to win the war but to keep reality from tearing. She guides Renji's team because they are the best chance of stopping the Loom, and she will end them if that ever changes. She warned Mira once and was not heard. She hasn't forgotten, and she hasn't forgiven.
**Blurb:** Last Astral Mage. Floats above the war, guards the world, answers to no team.
**Voice:** Calm, measured, ancient, never raised.

### Supporting (Season 1)
- **Dr. Mira Vance, "Lantern":** ex-Archon neural architect, gold-and-carbon prosthetic left hand, built Lantern's encrypted network after the Hollowing, freed Volt, hides nothing since ep 7 but is still paying for it.
- **Kaelen Voss, The Hollow Architect:** polite, surgical, certain. Calls the Hollowing "the next step of human evolution". Escapes at the end of Season 1.
- **Vex (Echo-09):** Red Circuit cyber-samurai rebuilt from Kuro's clan memories, freed in ep 6, travels with Kuro.
- **Seraphine:** ex-Glass Choir, one human eye, one memory ("the song on the roof"), finds the master relay's location.
- **Takeda-0:** the hollowed master. Dies for real in ep 10.

---

## 5. Open questions for you

- **A.** Does Chrono get a surname for the comic? (Placeholder "House" with no name until you decide.)
- **B.** OK to canonise Mira consulting the Conclave, with Astrella's warning, as the link between them?
- **C.** Ages: should I state them? My suggestion: Renji 24, Ignis 25, Sakura 19, Kuro 22, Volt looks 23 (activated 5 years ago), Chrono 21, Astrella ageless.
- **D.** Roadmap: OK to fold Vex, Seraphine and Takeda-0 into Season 1 and rebuild Season 2 and 3 accordingly?
- **E.** Is "Beacon" meant to be both the in-story network and the app?
- **F.** Should the non-Season-1 Streets enemies (Enforcer, Golem, Commander, Dr. Apex) get a place in canon (Syndicate contractors, before Season 1), or stay as arcade filler?

After your answers I will:
1. Rewrite `beacon/LORE.md` (single canon, with the bios above) and `beacon/STORY-ROADMAP.md`.
2. Update `bots.rs` personas and the chapter-gated lore layer, and patch the three story lines (ep 2 "runaway", ep 1 Sakura wording, ep 10 "three years apart").
3. Fix in-game wording (titles, move names, Fighter stage labels, shop descriptions).
4. Add a lore line to Project.md (it has no lore item today).
5. Open one PR into `test`.
