extends Node
## Healing items, the shop, and switching to the next hero when one falls.
##   godot --headless --path . res://tests/party_test.tscn

var failures: Array[String] = []
var input := ScriptedInput.new()
var wiped := false


func _ready() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func hit(hero: HeroController, damage: int) -> void:
	var h := HitInfo.new()
	h.damage = damage + hero.stats.defense
	h.facing = 1
	hero.take_hit(h)


func _run() -> void:
	Party.reset()
	print("Healing items (Party)")
	check(Party.count_of(&"ember_tonic") == 2, "start with 2 Ember Tonics")
	check(not Party.use_consumable(), "a tonic isn't used at full health")
	check(Party.count_of(&"ember_tonic") == 2, "...and none is spent")
	Party.set_hp(&"renji", 10)
	check(Party.use_consumable(), "tonic heals the lead")
	check(Party.get_hp(&"renji") == 50, "Renji 10 -> 50 HP (got %d)" % Party.get_hp(&"renji"))
	check(Party.count_of(&"ember_tonic") == 1, "one tonic spent")
	Party.set_hp(&"renji", Party.max_hp_of(&"renji") - 5)
	Party.use_consumable()
	check(Party.get_hp(&"renji") == Party.max_hp_of(&"renji"), "healing stops at max HP")
	check(Party.count_of(&"ember_tonic") == 0, "tonics run out")
	check(not Party.use_consumable(), "nothing to use when out")

	print("Stacks, shop, credits")
	check(Party.add_supply(&"ember_tonic", 20) == 9, "stack caps at 9")
	check(not Party.buy(&"phase_draught"), "can't buy without credits")
	Party.add_credits(130)
	check(Party.buy(&"phase_draught") and Party.credits == 10, "buy a Phase Draught for 120")
	Party.cycle_quick_item()
	check(Party.quick_item == &"phase_draught", "quick-use cycles to the next item")
	Party.set_hp(&"renji", 1)
	Party.use_consumable()
	check(Party.get_hp(&"renji") == 1 + roundi(Party.max_hp_of(&"renji") * 0.5), "Phase Draught heals 50%")

	print("Revive")
	Party.add_supply(&"phoenix_ampoule")
	check(not Party.use_consumable(&"phoenix_ampoule"), "revive needs someone fallen")
	Party.set_hp(&"sakura", 0)
	check(Party.use_consumable(&"phoenix_ampoule") and Party.get_hp(&"sakura") > 0, "revive brings Sakura back")

	print("Falling in a level")
	Party.reset()
	var room: Node = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	var hero: HeroController = room.get_node("Hero")
	hero.input = input
	hero.died.connect(func() -> void: wiped = true)
	await frames(20)
	var pos := hero.global_position
	check(hero.hero.id == &"renji", "Renji leads")
	input.tap(&"use_item")
	await frames(3)
	check(Party.count_of(&"ember_tonic") == 2, "use key at full HP spends nothing")
	hit(hero, 9999)
	check(hero.state == HeroController.State.DEAD, "Renji is down")
	await frames(30)
	check(hero.hero.id == &"renji", "a short beat before the swap")
	await frames(60)
	check(hero.hero.id == &"sakura", "Sakura takes over")
	check(not wiped, "no checkpoint while a hero is left")
	check(hero.state != HeroController.State.DEAD, "the new hero can act")
	check(hero.hp == Party.get_hp(&"sakura") and hero.hp > 0, "new hero has their own HP")
	check(hero.global_position.distance_to(pos) < 40.0, "stays where the fight is")
	input.tap(&"switch_hero")
	await frames(30)
	check(hero.hero.id == &"sakura", "can't switch to a fallen hero")
	# Heal with the key on the new lead.
	Party.set_hp(&"sakura", 20)
	await frames(2)
	input.tap(&"use_item")
	await frames(3)
	check(Party.get_hp(&"sakura") == 60 and hero.hp == 60, "use key heals the lead and syncs (%d)" % hero.hp)
	await frames(100)  # let the invulnerability end
	hit(hero, 9999)
	await frames(90)
	check(wiped, "last hero falling ends in a checkpoint")
	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures else 0)
