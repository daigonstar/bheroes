# The tutorial

There is no tutorial level. Noodle Street, the first stretch of Cinder Ward, teaches
the controls while you play it: a small prompt comes up over Renji when a button is
useful, and goes away for good once you've pressed it. Nothing stops the game.

## What it teaches, in order

| Lesson | When it shows |
|---|---|
| Move | at the start |
| Jump | at the first crate |
| Light attack | at the first trooper. It takes three hits, so you see the combo |
| Heavy attack | at the first drone |
| Dodge | when the first rifle shot is about to hit. Time slows down once, so you can react |
| Crouch | when the next rifle or drone shot that a crouch gets under is about to hit. Hold down and it goes over your head |
| Drop down | on the skybridge |
| Flame Dash | next to the first trooper in the market, while its shield is up |
| Guard | when the riot trooper swings. Time slows down here too |
| Map | in a quiet moment after that |
| Flame Dash again | at the locked gate, which only heat opens. That's the last lesson |
| Gear | the first time you find something to wear, once the fighting stops. It goes away when you put something on |
| Climb, heal, super | the first time you hang from a ledge, are hurt, or have a full Ember bar |

Things on the ground show their own picture. Gear also has a beam of light. Come close
and the name and what it does appear over it. The pause menu opens on gear you haven't
looked at yet, marked NEW, and a gold line on that page says what to do next
(`help_line()` in `scripts/ui/menu/gear_page.gd`).

If you do something before its lesson, the lesson never shows. The row of controls at
the bottom of the screen starts with Move and Menu, and grows as you learn. Past the
gate it shows everything.

Lantern and Renji's talks in the street (`ShieldTalk`, `DodgeTalk`, `GuardTalk`) say
the same things as people would say them. The prompts say which button.

Players can turn the prompts off with **Tutorial hints** under Options on the title
screen. They also stay away once Cinder Ward has been finished.

## Change a lesson

1. Open `scenes/levels/cinder_ward.tscn` and find `Stage/Lessons`.
2. Click a lesson. In the editor it's a green line with a dashed line to show how far
   it reaches.
3. Drag it along the street, or change it in the Inspector:
   - **Text**: the words next to the button. Keep it short.
   - **Buttons**: names from the input map (Project > Project Settings > Input Map). The
     right picture for a keyboard or a controller is chosen while playing.
   - **When**: what has to be going on, such as Shot Coming or Hurt.
   - **Length** and **Height**: how far it reaches, in pixels.
   - **Enemy**: only while this enemy is still standing.
   - **Slow Down**: slows time for a moment, the first time it shows.

If two could show at once, the one higher up in the scene tree wins.

## Add a lesson

For something that is already in the **Teaches** list, duplicate a lesson (Ctrl+D) and
change it. For a new control:

1. Add its name to the list in `scripts/world/tutorial/lesson.gd`.
2. In `scripts/world/tutorial/lesson_guide.gd`, add its button to `GLYPHS`, and call
   `learn("your_name")` in `_watch()` when the hero does it.
3. If it's on the row at the bottom of the screen, add it to `CONTROLS` too.

To use lessons in another stage, add a node with `lesson_guide.gd` to it and put
`Lesson` nodes under that.

What has been learned is saved as marks: `lesson/dodge`, `lesson/guard` and so on. Starting a new
game starts the tutorial again. The test is `tutorial_test` ([testing.md](testing.md)).
