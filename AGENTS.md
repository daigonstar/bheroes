# Working on Beacon Heroes

Read this before you change anything. It applies to every tool that works here (Claude, Antigravity and others) and to people.

## One master for each kind of document

| About | Master | Where it is |
|---|---|---|
| **Story**: people, events, chapters, tone | Story bible | private, see below |
| **Design**: how the game plays, looks and grows | Game design doc | private, see below |
| **Everything else**: how it's built, art and music prompts, how people talk | [docs/README.md](docs/README.md) | this repo |

If two documents disagree, the master wins. Fix the other one or say so. Don't start a new story or design document: add to the master.

### Reading the private ones

- **On Robb's laptop:** `private/story-bible.md` and `private/game-design-doc.md`. They are copies, so don't edit them. An edit there is lost the next time they are copied.
- **In a Claude project thread:** the [Story bible](https://claude.ai/artifact/AsEEXvZ62Ve2qib2ebbSaU) and the [game design doc](https://claude.ai/artifact/McLz9gTvx7DNQMBGegRCTQ). These are the originals.
- **If you can reach neither,** ask Robb before you invent any story.

### When Robb decides something new

- **In a Claude project thread:** write it into the master the same day.
- **Anywhere else:** add it to `private/new-canon.md` with the date and Robb's own words. It is moved into the master later. Until then, a newer entry there wins over the master.

## Rules

1. **This repo is public.** Nothing about later chapters or anybody's secret goes into a file, a commit message or a pull request here. `private/` is ignored by git and must stay that way.
2. **Read [docs/story/voices.md](docs/story/voices.md)** before you write a line for anyone.
3. **Keep ids.** Saves refer to the ids of items, quests, wards and marks. Change the name that is shown, not the id.
4. **Run the tests that cover what you changed** ([docs/dev/testing.md](docs/dev/testing.md)).
5. **Work on a branch** and open a pull request into `main`.
