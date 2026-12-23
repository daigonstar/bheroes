@tool
class_name MarketStall
extends Interactable
## A stall that sells one thing. Up asks the price, Up again pays it. Item Id
## is a piece of gear (data/items/, sold once) or a healing item
## (data/consumables/, sold for its own price as often as you like).

@export var item_id: StringName = &""
## For gear only: a healing item has its price in its own file.
@export var price := 200
## Shut until this mission has been cleared, so the stock changes as the story
## goes on. Empty: open from the start.
@export var opens_after: StringName = &""
## What the seller says about it. One "NAME: words" each.
@export var pitch := PackedStringArray()
## Said while the stall is still shut.
@export var shut_lines := PackedStringArray()

## True once the price has been said and the hero is still standing here.
var asked := false


func open() -> bool:
	return opens_after == &"" or Party.cleared_missions.has(opens_after)


func cost() -> int:
	var supply := Party.get_consumable(item_id)
	return supply.price if supply else price


func sold_out() -> bool:
	var supply := Party.get_consumable(item_id)
	return Party.count_of(item_id) >= supply.max_stack if supply else Party.owned.has(item_id)


func usable() -> bool:
	return not open() or not sold_out()


func item_name() -> String:
	var supply := Party.get_consumable(item_id)
	return supply.display_name if supply else Party.get_item(item_id).display_name


func _use() -> void:
	StoryCaption.hush(get_tree())
	if not open():
		StoryCaption.say(get_tree(), shut_lines)
		return
	if not asked:
		asked = true
		StoryCaption.say(get_tree(), pitch)
		return
	if Party.credits < cost():
		Sfx.play(&"ui_back")
		StoryCaption.say(get_tree(), ["STALL: Come back with %d credits." % cost()])
		return
	if Party.get_consumable(item_id):
		Party.buy(item_id)
	else:
		Party.credits -= cost()
		Party.give(item_id)
		asked = false
	Sfx.play(&"pickup")
	GameFeel.spark(get_parent(), global_position + Vector2(0, -44), accent, 14)
	Saves.request()


func _on_body_exited(body: Node) -> void:
	super(body)
	asked = false


func _draw() -> void:
	if not Engine.is_editor_hint():
		if not open():
			prompt = "SHUTTERED"
		elif asked:
			prompt = "PAY %d" % cost()
		else:
			prompt = "%s, %d CREDITS" % [item_name().to_upper(), cost()]
	super()
