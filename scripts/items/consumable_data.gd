class_name ConsumableData
extends Resource
## A use-once item the whole crew shares: healing, reviving. The player picks
## one on the quick-use slot and presses the use button. Files live in
## data/consumables/ and are picked up automatically by Party.

@export var id: StringName = &""
@export var display_name := ""
@export_multiline var description := ""
@export var icon_color := Color(1.0, 0.45, 0.45)
## Most of one kind you can carry.
@export var max_stack := 9
## Cost in the hub shop, in credits.
@export var price := 40
## Chance (0 to 1) that a defeated enemy drops one, when it has no better drop.
@export_range(0.0, 1.0) var drop_weight := 0.0

@export_group("Effect")
## HP restored to the lead hero. 0 for none.
@export var heal_amount := 0
## Fraction of max HP restored (added to heal_amount).
@export_range(0.0, 1.0) var heal_fraction := 0.0
## Instead of healing the lead, bring back the first fallen hero.
@export var revives := false


func effect_line() -> String:
	if revives:
		return "Revive a fallen hero with %d%% HP" % roundi(heal_fraction * 100.0)
	var parts: PackedStringArray = []
	if heal_amount > 0:
		parts.append("%d HP" % heal_amount)
	if heal_fraction > 0.0:
		parts.append("%d%% HP" % roundi(heal_fraction * 100.0))
	return "Heal " + " + ".join(parts) if not parts.is_empty() else ""
