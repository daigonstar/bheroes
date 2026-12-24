extends Node
## Screenshots of every page of the pause menu, for review without playing.
## Needs a real renderer (not --headless):
##   godot --path . --rendering-driver opengl3 res://tools/godot/capture_menu.tscn -- out_dir

var out_dir := "user://captures"
var menu := PauseMenu.new()


func _ready() -> void:
	_run.call_deferred()


func snap(name: String) -> void:
	menu.queue_redraw()
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Party.start_over()
	for id: StringName in Party.items:
		Party.give(id, false)
	for id: StringName in Party.lore_items:
		Party.discover_lore(id)
	for id: StringName in Party.collectables:
		Party.mark(id)
	for gate in HeroGateData.all():
		Party.mark(HeroGateData.seen_mark(gate.id))
	for id: StringName in Party.quests:
		Party.start_quest(id)
	for id: StringName in Party.consumables:
		Party.add_supply(id, 3)
	for m: StringName in Party.materials:
		Party.add_material(m, 6 + m.length())
	Party.gain_xp(900)
	Party.add_credits(1280)
	Party.equip(&"renji", &"weapon", &"stormfang")
	Party.equip(&"renji", &"body", &"ward_coat")
	Party.equip(&"renji", &"acc1", &"kindred_ring")
	Party.equip(&"sakura", &"head", &"runner_visor")
	Party.equip(&"sakura", &"acc1", &"aegis_shard")
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.open()
	await snap("1_gear")
	menu.gear.show_hero(Party.get_hero(&"sakura"))
	menu.gear.show_item(Party.get_item(&"ward_coat"))
	await snap("2_gear_choosing")
	menu.show_page(menu.inventory)
	menu.inventory.index = 2
	await snap("3_weapons")
	menu.inventory.show_tab(InventoryPage.Tab.ACCESSORIES)
	await snap("4_accessories")
	menu.inventory.show_tab(InventoryPage.Tab.MATERIALS)
	await snap("5_materials")
	menu.inventory.show_tab(InventoryPage.Tab.CONSUMABLES)
	await snap("6_consumables")
	menu.inventory.show_tab(InventoryPage.Tab.KEY_ITEMS)
	await snap("7_key_items")
	menu.show_page(menu.quest_log)
	await snap("8_quests")
	var rows: Array[Dictionary] = menu.quest_log.rows()
	for i in rows.size():  # the first ward's ways in, for heroes to come back to
		if rows[i].has("gates"):
			menu.quest_log.index = i
			break
	menu.quest_log.queue_redraw()
	await snap("8b_ways_in")
	menu.show_page(menu.lore)
	await snap("9_lore")
	menu.show_page(menu.system)
	await snap("10_system")
	get_tree().quit()
