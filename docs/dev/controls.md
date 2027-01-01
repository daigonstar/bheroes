# Controls and changing them

Players can change any button, for keyboard, mouse and controller. The screen is under
**System > Controls** in the pause menu and **Options > Controls** on the title screen.

- Pick a cell, press A (Enter), then press the new button. Esc or Start keeps the old one.
- If another action had that button, the two swap.
- Each action has two keys and one controller button. Y (R) takes a key off, but never the last one.
- "Put everything back" at the bottom returns to the defaults.

Changes are kept in `user://settings.cfg` with the other options, so they hold for every save slot.

## The defaults

The full table is in [prototype.md](../prototype.md#controls). They follow what similar games do:

| | Ours | The same in |
|---|---|---|
| Move, jump | WASD, Space / left stick, A | Dead Cells, Prince of Persia: The Lost Crown, Nine Sols, Belmont's Curse |
| Light attack | Left click / X | all four (Nine Sols: checked on keyboard only) |
| Heavy attack | Right click / Y | the second weapon in Dead Cells, the bow in The Lost Crown |
| Dodge | Shift | all four |
| Dodge on a controller | B | Dead Cells, Belmont's Curse |
| Map | Tab / Select | Dead Cells, The Lost Crown, Belmont's Curse |
| Menu | Esc / Start | Dead Cells, Belmont's Curse |

The second keys (J, K, L, U, I, O) are for playing without a mouse. Ctrl is left alone on purpose:
in the browser version Ctrl+W closes the tab.

To change a default, change it in **Project > Project Settings > Input Map**. Players who never
touched that action get the new one. `controls_test` fails if two actions share a button.

## What can't be changed

- **Esc and Start** always pause, and **the left stick** always moves.
- **Menus** have their own actions (`ui_*`, `menu_*`), so nobody can lock themselves out of the
  Controls screen. A new menu should use those, never `jump` or `guard`.

## Showing a button in a prompt

Never write "press E". Ask `ButtonMap` (`scripts/core/button_map.gd`), so the prompt is right after a change:

```gdscript
ButtonMap.word(&"use_item", GameFeel.using_pad)   # "C" or "R3"
ButtonMap.words(&"switch_hero")                   # "Q / RB", for text that stays up
ButtonMap.glyph(&"dash", GameFeel.using_pad)      # [picture in assets/ui/ui_glyphs/, letters on it]
```

The d-pad left and right and right stick pictures are made from the painted ones by
`tools/make_pad_glyphs.py`.
