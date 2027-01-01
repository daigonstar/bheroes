extends Node
## Headless test for the bunker Weapon Upgrade Bench: craftable parts (Hilt,
## Blade, Core), non-craftable findable build-defining parts (Charm, Guard),
## Volt's arm equivalents, no-HP guarantee, save/load persistence, and bunker
## bench interaction + 2D station sprites. Run:
##   godot --headless --path . --fixed-fps 60 res://tests/weapon_bench_test.tscn

const HUB := preload("res://scenes/hub/safehouse.tscn")

var failures: Array[String] = []


func _ready() -> void:
	HubNpc.stay_home = true
	StoryScene.openings = false
	HubVisit.forced = 0
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func _run() -> void:
	print("Weapon Upgrade Bench test")
	_test_part_definitions()
	_test_craftable_upgrades()
	_test_findable_charms_and_guards()
	_test_save_roundtrip()
	await _test_bunker_bench_and_sprites()
	print("weapon_bench_test: %s" % ("all good" if failures.is_empty() else "%d failed" % failures.size()))
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_part_definitions() -> void:
	print("Part definitions & Volt arm equivalents")
	check(WeaponUpgrades.SLOTS.size() == 5, "every weapon has 5 parts")
	check(WeaponUpgrades.part_label(&"renji", &"blade") == "Blade", "Renji uses Blade")
	check(WeaponUpgrades.part_label(&"renji", &"hilt") == "Hilt", "Renji uses Hilt")
	check(WeaponUpgrades.part_label(&"renji", &"guard") == "Guard", "Renji uses Guard")
	check(WeaponUpgrades.part_label(&"renji", &"charm") == "Charm", "Renji uses Charm")
	check(WeaponUpgrades.part_label(&"renji", &"core") == "Core", "Renji uses Core")

	check(WeaponUpgrades.is_arm_weapon(&"volt"), "Volt uses arm weapon equivalents")
	check(not WeaponUpgrades.is_arm_weapon(&"renji"), "Renji uses a blade, not arms")
	check(WeaponUpgrades.part_label(&"volt", &"blade") == "Emitter", "Volt's Blade slot is Emitter")
	check(WeaponUpgrades.part_label(&"volt", &"hilt") == "Cuff", "Volt's Hilt slot is Cuff")
	check(WeaponUpgrades.part_label(&"volt", &"guard") == "Vambrace", "Volt's Guard slot is Vambrace")
	check(WeaponUpgrades.part_label(&"volt", &"core") == "Power Core", "Volt's Core slot is Power Core")
	check(WeaponUpgrades.part_label(&"volt", &"charm") == "Charm", "Volt's Charm slot is Charm")

	check(WeaponUpgrades.is_craftable(&"blade") and WeaponUpgrades.is_craftable(&"hilt") and WeaponUpgrades.is_craftable(&"core"),
		"Blade, Hilt and Core are craftable")
	check(not WeaponUpgrades.is_craftable(&"charm") and not WeaponUpgrades.is_craftable(&"guard"),
		"Charm and Guard are never craftable")


func _test_craftable_upgrades() -> void:
	print("Craftable upgrades & no-HP guarantee")
	Party.start_over()
	Party.join(&"volt")
	var base := Party.stats_for(&"renji")
	var base_hp := Party.max_hp_of(&"renji")

	# Cannot upgrade without credits/materials.
	check(not Party.can_upgrade_weapon_part(&"renji", &"blade"), "cannot upgrade blade with 0 credits and materials")
	check(not Party.upgrade_weapon_part(&"renji", &"blade"), "upgrade_weapon_part refuses when unaffordable")
	check(not Party.upgrade_weapon_part(&"renji", &"charm"), "charms cannot be crafted")
	check(not Party.upgrade_weapon_part(&"renji", &"guard"), "guards cannot be crafted")

	# Give ample credits and materials.
	Party.credits = 5000
	Party.add_material(&"aegis_glass", 20)
	Party.add_material(&"loom_filament", 20)
	Party.add_material(&"ash_veil_steel", 20)
	Party.add_material(&"boss_core", 10)

	check(Party.upgrade_weapon_part(&"renji", &"blade"), "upgrading Renji's Blade to tier 1 succeeds")
	check(Party.weapon_part_tier(&"renji", &"blade") == 1, "Blade tier is now 1")
	check(Party.credits < 5000, "upgrading spends credits")
	check(Party.stats_for(&"renji").attack > base.attack, "Blade upgrade raises ATK")
	check(Party.max_hp_of(&"renji") == base_hp, "Blade upgrade does not grant HP")

	check(Party.upgrade_weapon_part(&"renji", &"hilt"), "upgrading Renji's Hilt to tier 1 succeeds")
	check(Party.stats_for(&"renji").speed_mult > base.speed_mult, "Hilt upgrade raises speed")
	check(Party.max_hp_of(&"renji") == base_hp, "Hilt upgrade does not grant HP")

	check(Party.upgrade_weapon_part(&"renji", &"core"), "upgrading Renji's Core to tier 1 succeeds")
	check(Party.stats_for(&"renji").crit_bonus > base.crit_bonus, "Core upgrade raises crit chance")
	check(Party.max_hp_of(&"renji") == base_hp, "Core upgrade does not grant HP")

	# Max out Blade to MAX_TIER and confirm cap.
	for i in range(1, WeaponUpgrades.MAX_TIER):
		check(Party.upgrade_weapon_part(&"renji", &"blade"), "Blade upgrades to tier %d" % (i + 1))
	check(Party.weapon_part_tier(&"renji", &"blade") == WeaponUpgrades.MAX_TIER, "Blade reaches MAX_TIER")
	check(not Party.can_upgrade_weapon_part(&"renji", &"blade"), "cannot upgrade past MAX_TIER")
	check(not Party.upgrade_weapon_part(&"renji", &"blade"), "upgrade past MAX_TIER returns false")
	check(Party.max_hp_of(&"renji") == base_hp, "maxed craftable parts never grant HP")

	# Upgrades are per hero: Volt is still tier 0.
	check(Party.weapon_part_tier(&"volt", &"blade") == 0, "Volt's Emitter starts at tier 0 independently")


func _test_findable_charms_and_guards() -> void:
	print("Findable build-defining Charms & Guards")
	Party.start_over()
	Party.join(&"volt")
	check(Party.weapon_parts.size() >= 10, "data/weapon_parts/ loads basic story and rare fracture charms & guards")

	var has_basic_charm := false
	var has_rare_charm := false
	var has_basic_guard := false
	var has_rare_guard := false
	for p: WeaponPartData in Party.weapon_parts.values():
		if p.kind == WeaponPartData.Kind.CHARM and p.rarity == WeaponPartData.Rarity.BASIC:
			has_basic_charm = true
		elif p.kind == WeaponPartData.Kind.CHARM and p.rarity == WeaponPartData.Rarity.RARE:
			has_rare_charm = true
		elif p.kind == WeaponPartData.Kind.GUARD and p.rarity == WeaponPartData.Rarity.BASIC:
			has_basic_guard = true
		elif p.kind == WeaponPartData.Kind.GUARD and p.rarity == WeaponPartData.Rarity.RARE:
			has_rare_guard = true
	check(has_basic_charm and has_rare_charm, "both Story (Basic) and Fracture (Rare) charms exist")
	check(has_basic_guard and has_rare_guard, "both Story (Basic) and Fracture (Rare) guards exist")

	var base_hp := Party.max_hp_of(&"renji")
	var base := Party.stats_for(&"renji")

	# Cannot equip unowned part.
	check(not Party.equip_weapon_part(&"renji", &"charm", &"glass_fang"), "cannot equip an unowned charm")
	check(Party.give_weapon_part(&"glass_fang"), "finding glass_fang adds it to owned_weapon_parts")
	check(not Party.give_weapon_part(&"glass_fang"), "cannot duplicate an already-owned part")
	# Cannot equip a charm into the guard slot.
	check(not Party.equip_weapon_part(&"renji", &"guard", &"glass_fang"), "a charm does not fit in the guard slot")
	check(Party.equip_weapon_part(&"renji", &"charm", &"glass_fang"), "equipping glass_fang in charm slot succeeds")
	var with_fang := Party.stats_for(&"renji")
	check(with_fang.attack > base.attack and with_fang.defense < base.defense, "glass_fang trades defence for attack")
	check(Party.max_hp_of(&"renji") == base_hp, "charms do not grant HP")

	# Unique part moves when equipped on another hero.
	check(Party.equip_weapon_part(&"volt", &"charm", &"glass_fang"), "equipping glass_fang on Volt moves it from Renji")
	check(Party.equipped_weapon_part(&"renji", &"charm") == null, "Renji's charm slot is now empty")
	check(Party.equipped_weapon_part(&"volt", &"charm").id == &"glass_fang", "Volt now carries glass_fang")

	# Rare fracture guard: Aegis Guard removes guard chip damage.
	check(Party.give_weapon_part(&"aegis_tsuba"), "finding rare aegis_tsuba succeeds")
	check(Party.equip_weapon_part(&"volt", &"guard", &"aegis_tsuba"), "equipping aegis_tsuba on Volt's Vambrace slot succeeds")
	check(Party.stats_for(&"volt").guard_chip_mult == 0.0, "aegis_tsuba sets guard_chip_mult to 0")
	check(Party.get_weapon_part(&"aegis_tsuba").name_for(&"volt") != Party.get_weapon_part(&"aegis_tsuba").name_for(&"renji"),
		"Volt sees arm-themed name for guards")

	# Unequip works.
	check(Party.equip_weapon_part(&"volt", &"guard", &""), "unequipping guard slot succeeds")
	check(Party.equipped_weapon_part(&"volt", &"guard") == null, "Volt's guard slot is empty again")


func _test_save_roundtrip() -> void:
	print("Save / load round-trip")
	Party.start_over()
	Party.join(&"volt")
	Party.credits = 2000
	Party.add_material(&"aegis_glass", 10)
	Party.add_material(&"loom_filament", 10)
	check(Party.upgrade_weapon_part(&"renji", &"blade") and Party.upgrade_weapon_part(&"volt", &"hilt"), "both upgrades can be paid for")
	Party.give_weapon_part(&"ember_tassel")
	Party.give_weapon_part(&"mirror_tsuba")
	Party.equip_weapon_part(&"renji", &"charm", &"ember_tassel")
	Party.equip_weapon_part(&"volt", &"guard", &"mirror_tsuba")

	# Through JSON, as it is in a save file.
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(Party.save_state()))
	Party.start_over()
	check(Party.weapon_part_tier(&"renji", &"blade") == 0 and Party.owned_weapon_parts.is_empty(),
		"start_over clears weapon upgrades and parts")
	Party.load_state(snapshot)
	check(Party.weapon_part_tier(&"renji", &"blade") == 1, "Renji's Blade tier restored")
	check(Party.weapon_part_tier(&"volt", &"hilt") == 1, "Volt's Cuff tier restored")
	check(Party.owned_weapon_parts.has(&"ember_tassel") and Party.owned_weapon_parts.has(&"mirror_tsuba"),
		"owned weapon parts restored")
	check(Party.equipped_weapon_part(&"renji", &"charm").id == &"ember_tassel", "Renji's equipped charm restored")
	check(Party.equipped_weapon_part(&"volt", &"guard").id == &"mirror_tsuba", "Volt's equipped vambrace restored")


func _test_bunker_bench_and_sprites() -> void:
	print("Bunker Workbench station, UI & 2D station sprites")
	Party.start_over()
	Party.join(&"volt")
	Party.credits = 1000
	Party.add_material(&"aegis_glass", 10)
	Party.give_weapon_part(&"ember_tassel")

	var hub: SafehouseHub = HUB.instantiate()
	add_child(hub)
	await frames(15)

	var bench_station := hub.get_node_or_null(^"Stations/Workbench") as HubStation
	check(bench_station != null and bench_station.action == HubStation.Action.BENCH, "bunker has a Workbench station with Action.BENCH")
	check(InteractIcons.get_icon(InteractIcons.station_icon(bench_station)) != null, "Workbench resolves to a custom interact icon")

	# Every major bunker station has a 2D HubProp sprite under Props.
	for prop_name in [
		"StationWorkbench", "StationMapTable", "StationSaveTerminal", "StationJukebox",
		"StationCourierBoard", "StationDrinksMachine", "StationCommsDesk",
		"StationBunk1", "StationTub", "StationKeepsake", "StationCaseWall",
		"StationHatch", "StationPlans", "StationRota", "StationRunnerWall", "StationLift",
	]:
		var prop := hub.get_node_or_null("Props/" + prop_name) as HubProp
		check(prop != null and prop.texture != null, "2D sprite prop Props/%s exists with texture" % prop_name)

	# Opening the weapon bench UI pauses the tree and shows the selected hero's weapon.
	hub.open_bench()
	await frames(6)
	check(hub.weapon_bench.is_open and get_tree().paused, "open_bench opens the WeaponBench UI and pauses")
	check(hub.weapon_bench.current_hero_id() == &"renji", "bench opens on Renji")
	hub.weapon_bench.switch_hero(1)
	check(hub.weapon_bench.current_hero_id() == &"volt", "switching hero moves to Volt (arm display)")
	hub.weapon_bench.close()
	await frames(12)
	check(not hub.weapon_bench.is_open and not get_tree().paused, "closing WeaponBench unpauses cleanly")

	hub.queue_free()
	Sfx.stop_all()
	Music.stop(0.0)
	await frames(6)
