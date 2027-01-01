extends Node
## Gear that belongs to each hero, the shared inventory, crafting materials, and
## the pause menu driven by its buttons.
##   godot --headless --path . res://tests/inventory_test.tscn

const TRY := 40

var failures: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		for i in 2:
			await get_tree().process_frame


func check_gear() -> void:
	print("Gear")
	Party.start_over()
	for id: StringName in [&"ward_coat", &"runner_visor", &"lucky_egg", &"kindred_ring", &"stormfang"]:
		Party.give(id, false)
	var bare := Party.stats_for(&"sakura").defense
	check(Party.equip(&"renji", &"body", &"ward_coat"), "Renji puts on the Ward Coat")
	check(Party.stats_for(&"sakura").defense == bare and Party.equipped(&"sakura", &"body") == null, "which does nothing for Sakura")
	check(Party.wearer_of(&"ward_coat").id == &"renji" and Party.wearer_of(&"lucky_egg") == null, "the inventory knows who has what on")
	check(Party.options_for(&"sakura", &"body").has(Party.get_item(&"ward_coat")), "Sakura can still pick it from the shared inventory")
	Party.equip(&"sakura", &"body", &"ward_coat")
	check(Party.equipped(&"renji", &"body") == null and Party.wearer_of(&"ward_coat").id == &"sakura", "and then Renji hands it over")
	Party.equip(&"renji", &"acc1", &"lucky_egg")
	Party.equip(&"renji", &"acc2", &"lucky_egg")
	check(Party.equipped(&"renji", &"acc1") == null and Party.equipped(&"renji", &"acc2") != null, "one accessory can't fill both slots")
	check(not Party.equip(&"sakura", &"weapon", &"stormfang"), "a katana made for Renji stays with Renji")
	check(not Party.equip(&"nobody", &"head", &"runner_visor"), "gear needs a hero to wear it")


func check_materials() -> void:
	print("Materials")
	Party.start_over()
	check(Party.materials.size() == 4, "there are 4 materials")
	var hero_scene: Node = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(hero_scene)
	await frames(5)
	var hero: HeroController = hero_scene.get_node("Hero")
	for i in 2:
		var cache: ItemPickup = load("res://scenes/items/item_pickup.tscn").instantiate()
		cache.item_id = &"ash_veil_steel"
		cache.amount = 3
		cache.mark_id = &"cache_test"
		cache.position = hero.position
		hero_scene.add_child(cache)
		await frames(5)
	check(Party.material_count(&"ash_veil_steel") == 3, "a marked cache is found once (%d)" % Party.material_count(&"ash_veil_steel"))
	for enemy_id: String in ["red_samurai", "choir_zealot", "choir_chanter", "riot_trooper", "trooper"]:
		var enemy: Enemy = load("res://scenes/enemies/%s.tscn" % enemy_id).instantiate()
		enemy.salvage_chance = 1.0
		enemy.supply_drop_mult = 0.0
		enemy.position = hero.position + Vector2(400, 0)
		hero_scene.add_child(enemy)
		await frames(2)
		var before := _pickups(hero_scene)
		enemy._drop_salvage()
		await frames(2)
		var dropped := _pickups(hero_scene).filter(func(p: ItemPickup) -> bool: return not before.has(p))
		var got: StringName = dropped[0].item_id if dropped.size() == 1 else &""
		var want: StringName = {"red_samurai": &"ash_veil_steel", "riot_trooper": &"aegis_glass", "trooper": &""}.get(enemy_id, &"loom_filament")
		check(got == want, "%s drops %s" % [enemy_id, want if want != &"" else &"nothing"])
		enemy.queue_free()
	var first := MissionData.all()[0]
	Party.clear_mission(first.scene)
	Party.clear_mission(first.scene)
	check(Party.material_count(&"boss_core") == 1, "finishing a chapter gives one Boss Core, once")
	hero_scene.free()
	await frames(2)


func _pickups(room: Node) -> Array:
	return room.get_children().filter(func(n: Node) -> bool: return n is ItemPickup and not n.is_queued_for_deletion())


func check_menu() -> void:
	print("The pause menu")
	Party.start_over()
	Party.join(&"sakura")
	for id: StringName in Party.items:
		Party.give(id, false)
	Party.add_material(&"loom_filament", 5)
	var menu := PauseMenu.new()
	add_child(menu)
	await frames(2)
	await press(&"pause")
	check(menu.is_open and menu.gear.visible and menu.gear.hero == Party.lead, "it opens on the leader's gear")
	var lead := Party.lead
	await press(&"menu_tab_next")
	check(menu.gear.hero.id == &"sakura" and Party.lead == lead, "RB shows Sakura's gear without changing who leads")
	await press(&"ui_down")
	await press(&"ui_accept")
	var coat := menu.gear.options[menu.gear.option_index]
	await press(&"ui_accept")
	check(Party.equipped(&"sakura", &"body") == coat and not menu.gear.choosing, "she puts on a coat")
	await press(&"ui_accept")
	await press(&"ui_cancel")
	check(menu.is_open and not menu.gear.choosing, "B steps back out of the list first")

	await press(&"menu_page_next")
	check(menu.inventory.visible and not menu.gear.visible, "RT turns to the inventory")
	var seen := 0
	for i in InventoryPage.TAB_NAMES.size():
		for entry in menu.inventory.entries:
			seen += 1 if entry.has("item") else 0
		if menu.inventory.tab == InventoryPage.Tab.MATERIALS:
			check(menu.inventory.entries.size() == 1 and menu.inventory.entries[0].count == 5, "materials are listed with how many")
		await press(&"menu_tab_next")
	var shown := Party.owned.filter(func(id: StringName) -> bool: return not menu.inventory._is_secret(Party.get_item(id))).size()
	check(seen == shown, "every piece of gear is in one of the tabs (%d of %d)" % [seen, shown])
	check(menu.inventory.tab == InventoryPage.Tab.WEAPONS, "the tabs go round")
	await press(&"menu_tab_next")
	for i in TRY:
		if menu.inventory.entries[menu.inventory.index].item == coat:
			break
		await press(&"ui_right")
	await press(&"ui_accept")
	check(menu.gear.visible and menu.gear.choosing and menu.gear.options[menu.gear.option_index] == coat, "A on a coat goes to the gear page, on that coat")
	var wearer := menu.gear.hero
	await press(&"ui_accept")
	check(Party.wearer_of(coat.id) == wearer, "where it can be put on")

	menu.show_page(menu.inventory)
	menu.inventory.show_tab(InventoryPage.Tab.CONSUMABLES)
	Party.set_hp(Party.lead.id, 10)
	await press(&"ui_accept")
	check(Party.get_hp(Party.lead.id) == 40 + roundi(Party.max_hp_of(Party.lead.id) * 0.15), "A drinks a tonic")
	Party.unlocked.erase(&"sakura")
	menu.inventory.show_tab(InventoryPage.Tab.WEAPONS)
	check(menu.inventory.entries.all(func(e: Dictionary) -> bool: return e.id != &"kurogane_blade"), "the blade of a hero who hasn't joined isn't shown")
	check(menu.gear.heroes().size() == 1, "and neither is the hero")
	StoryCaption.heard.assign([{"who": "LANTERN", "comm": true, "text": "Eat something."}, {"who": "RENJI", "comm": false, "text": "Later."}])
	for page in menu.pages:
		menu.show_page(page)
		await frames(2)
	menu.show_page(menu.comms)
	await press(&"menu_page_next")
	check(menu.system.visible and not menu.comms.visible, "Comms sits before System")
	await press(&"pause")
	await frames(3)
	check(not menu.is_open and not get_tree().paused, "Start closes it")
	get_tree().paused = true
	await press(&"pause")
	check(not menu.is_open, "it stays shut while another screen has the game paused")
	get_tree().paused = false
	menu.free()


## Ward-3's gear hasn't been painted yet, so it shows as a coloured square. Take
## each one out of here when its icon is in.
const AWAITING_ART: Array[StringName] = [&"arrester_gauntlet", &"chrono_visor_shard", &"holdout_quilt",
	&"operators_headset", &"register_ribbon", &"stopped_ninjato"]


func check_pickup_icons() -> void:
	print("Pickup icons")
	var missing_items: Array[String] = []
	for id: StringName in Party.items:
		if MenuPage.icon_art(String(id)) == null and not id in AWAITING_ART:
			missing_items.append(String(id))
	check(missing_items.is_empty(), "every equipment item has an icon (%s)" % ", ".join(missing_items))
	var missing_cons: Array[String] = []
	for id: StringName in Party.consumables:
		if MenuPage.icon_art(String(id)) == null:
			missing_cons.append(String(id))
	check(missing_cons.is_empty(), "every consumable has an icon (%s)" % ", ".join(missing_cons))
	var missing_mats: Array[String] = []
	for id: StringName in Party.materials:
		if MenuPage.icon_art(String(id)) == null:
			missing_mats.append(String(id))
	check(missing_mats.is_empty(), "every material has an icon (%s)" % ", ".join(missing_mats))
	var missing_colls: Array[String] = []
	for c: CollectableData in Party.collectables.values():
		var icon_id := MenuPage.collectable_icon_id(c)
		if MenuPage.icon_art(icon_id) == null:
			missing_colls.append("%s->%s" % [c.id, icon_id])
	check(missing_colls.is_empty(), "every collectable resolves a set icon (%s)" % ", ".join(missing_colls))
	check(MenuPage.icon_art("lore_terminal") != null and MenuPage.icon_art("lore_terminal_read") != null, "lore pickup icons load")


func _run() -> void:
	check_gear()
	check_pickup_icons()
	await check_materials()
	await check_menu()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(4)
	get_tree().quit(1 if failures else 0)
