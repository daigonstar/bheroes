# UI and character pose coverage

## Character sheets

The runtime loads every animation row from each hero's `anims.json` through `SpriteSheet`. Combat actions use the animation name on their `AttackData`, so combo, heavy, launcher, air, counter, dash, and super poses are data-driven.

Additional authored poses are used in context:

- `jump_squat` plays briefly on grounded takeoff.
- `pick_up` plays when equipment is collected; `use_item` plays when a consumable succeeds.
- `interact` plays when reading a lore terminal or using a linked door.
- `tag_out` and `tag_in` play when an active hero is switched.
- `victory` plays at the relay after the mission clear.
- Sakura's wave attack uses `petal_step`; her light-chain `light4` remains separate.

## Current interface

The HUD uses its authored plate, HP and Ember fills, XP strip, level badge, quick slot, credit icon, bench frames, combo plate, and toast ribbon. The matching event banners are shown for parries, Aegis breaks, a full super meter, low health, hero down, level up, mission clear, and a party wipe. The footer switches between keyboard and gamepad glyphs based on the last input device.

The gear and inventory pages use the item icons by item ID; an item without one shows its slot marker in its own colour. The menu shows glyphs for the last device used.

The shop tabs, price tags, sold-out stamp, save cards, save-terminal animation, and saved banner belong to shop/save flows that are not implemented yet. The HUD portrait set also has an Ignis variant, but Ignis is not in the current playable roster. These assets remain reserved until those features or characters are added.
