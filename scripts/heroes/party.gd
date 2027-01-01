extends Node
## The crew the player can switch between, and who is leading. Autoloaded as
## Party. Renji leads by default; the player can pick any unlocked hero as
## their main. Each hero keeps their own HP while benched.

signal lead_changed(hero: HeroData)
signal hp_changed(hero_id: StringName, hp: int, max_hp: int)
signal equipment_changed
signal item_received(item: EquipmentData)
signal consumables_changed
signal supply_found(item: ConsumableData)
## Crafting materials were picked up (see add_material).
## Touched a healing item with no room left for it.
signal supply_full(item: ConsumableData)
signal material_found(material: MaterialData, amount: int)
signal weapon_upgraded(hero_id: StringName, slot: StringName, tier: int)
signal weapon_part_found(part: WeaponPartData)
signal consumable_used(item: ConsumableData, hero_id: StringName)
signal hero_fell(hero: HeroData, replacement: HeroData)
signal xp_changed(hero_id: StringName)
signal leveled_up(hero_id: StringName, level: int)
signal lore_discovered(entry: LoreData)
## A mark was left (see mark()): something was found, reached, lit or beaten.
signal marked(id: StringName)
signal quest_started(quest: QuestData)
signal quest_advanced(quest: QuestData)
signal quest_finished(quest: QuestData)
signal mission_finished(id: StringName)
## Someone can be played from now on.
signal hero_joined(hero: HeroData)
## Different heroes are out on the mission (see pair).
signal pair_changed

## Levelling: each hero has a level, fed from a shared pool. The lead gets
## full XP, benched heroes BENCH_XP_SHARE of it. The cap rises each season.
## Volt introduces herself by her number, and the player picks one of these in
## the bunker (scenes/hub/safehouse.tscn, Scenes/NamingNine).
const VOLT_NUMBER := "Nine"
const VOLT_NAMES := {&"volt": "Volt", &"kyu": "Kyu", &"rai": "Rai", &"hikari": "Hikari"}
const LEVEL_CAP := 40
const BENCH_XP_SHARE := 0.75
## Each level costs this much XP times the level you're leaving: 200, 400, 600...
const XP_PER_LEVEL := 200
## A kill pays its written XP in a ward made for this level (MissionData.hero_level),
## and more in later wards: one made for level 8 pays double.
const KILL_XP_LEVEL := 4.0
## Heroes above the ward's level get this much less from its kills and ward side
## quests for each level they're ahead, so clearing side areas or replaying a
## ward doesn't run away with the levels...
const AHEAD_XP_LOSS := 0.75
## ...but never less than this share.
const AHEAD_XP_LEAST := 0.1
var levels := {}
var xp := {}

## Every hero the game knows about, in switch order.
const ROSTER_PATHS := [
	"res://data/heroes/renji.tres",
	"res://data/heroes/sakura.tres",
	"res://data/heroes/kuro.tres",
	"res://data/heroes/volt.tres",
]

var roster: Array[HeroData] = []
## Renji starts alone. The others come in through the story: see join().
const STARTING_HEROES: Array[StringName] = [&"renji"]
## What a hero brings along when they join.
const JOINING_ITEMS := {&"sakura": &"kurogane_blade", &"kuro": &"ash_veil_ninjato", &"volt": &"valkyrie_gauntlet"}
## The whole crew: everyone who has joined. Only the pair is out in the ward.
var unlocked: Array[StringName] = STARTING_HEROES.duplicate()

## Who goes on a mission (docs/dev/party.md): two heroes, picked at the city map.
## The first time through a story mission, STORY_LEAD has to be the first of them.
const PAIR_SIZE := 2
const STORY_LEAD: StringName = &"renji"
## The heroes out right now, the main one first. Switching goes between these.
var pair: Array[StringName] = [&"renji"]
## The first of the pair: who leads when a stage starts.
var main_hero: StringName = &"renji"
var lead: HeroData
var _hp := {}

## Equipment. Every item in data/items/ is known; owned is what's been found.
const ITEMS_DIR := "res://data/items"
## The slots every hero has besides their weapon. Each hero wears their own gear,
## but everything found goes into one inventory. There is one of each item, so
## putting it on somebody takes it off whoever had it.
const GEAR_SLOTS: Array[StringName] = [&"body", &"head", &"acc1", &"acc2"]
const STARTING_ITEMS: Array[StringName] = [&"ember_katana"]
## Gear found since the game was started that nobody has looked at in the menu,
## oldest first. The menu marks it NEW and opens on it.
var fresh: Array[StringName] = []
var items := {}
var owned: Array[StringName] = []
## Weapon id by hero: {&"renji": &"stormfang"}.
var weapons := {}
## The rest by hero, then slot: {&"renji": {&"head": &"runner_visor"}}.
var gear := {}

## Consumables (healing items) are shared by the crew. Every file in
## data/consumables/ is known; supplies is how many of each you carry.
const CONSUMABLES_DIR := "res://data/consumables"
const STARTING_SUPPLIES := {&"ember_tonic": 2}
var consumables := {}
var supplies := {}
## Which consumable the quick-use button uses.
var quick_item: StringName = &""
## Money for the hub shop, earned from enemies.
var credits := 0

## Hot noodle specials sold at Subaru's: one active for the next mission.
const MEALS := {
	&"charred_miso": {"name": "Charred Miso Bowl", "price": 40, "max_hp": 15, "note": "Next run: +15 Max HP"},
	&"pepper_broth": {"name": "Pepper Broth", "price": 50, "attack": 3, "note": "Next run: +3 ATK"},
	&"iron_tonkotsu": {"name": "Iron Tonkotsu", "price": 50, "defense": 3, "note": "Next run: +3 DEF"},
}
const MEAL_ORDER: Array[StringName] = [&"charred_miso", &"pepper_broth", &"iron_tonkotsu"]
## Active noodle special for the next mission, or empty.
var meal_buff: StringName = &""
## True after soaking in the washroom tub; lasts until the next mission ends.
var soaked := false

## Crafting materials, shared by the crew. Every file in data/materials/ is
## known; salvage is how many of each you have.
const MATERIALS_DIR := "res://data/materials"
## Given once for each mission finished.
const BOSS_CORE := &"boss_core"
var materials := {}
var salvage := {}

## Weapon Upgrade Bench: craftable part tiers (Hilt, Blade, Core) per hero, plus
## non-craftable build-defining parts (Charm, Guard/Vambrace) found in story
## wards and Time Fractures.
const WEAPON_PARTS_DIR := "res://data/weapon_parts"
var weapon_parts := {}
## Craftable part tiers by hero: {&"renji": {&"blade": 2, &"hilt": 1}}.
var weapon_upgrades := {}
## Found Charms and Guards (unique, never craftable).
var owned_weapon_parts: Array[StringName] = []
## Fitted Charms and Guards by hero: {&"renji": {&"charm": &"ember_tassel"}}.
var equipped_weapon_parts := {}

## Ward lore entries loaded from data/lore/. lore_found stores ids discovered.
const LORE_DIR := "res://data/lore"
var lore_items := {}
var lore_found: Array[StringName] = []

## Side quests and collectables (docs/dev/side-quests.md). What exists is loaded
## from data/quests/ and data/collectables/; how far the party is, is these three
## lists of names, so a save file only has to store them.
const QUESTS_DIR := "res://data/quests"
const COLLECTABLES_DIR := "res://data/collectables"
## Extra max HP for every hero from each Ember Core.
const CORE_HP := 10
var quests := {}
var collectables := {}
## Every mark left so far: things found, places reached, lamps lit, groups beaten.
var keepsakes: Array[StringName] = []
## Boss fights begun but not won: {fight: [part, the boss's share of health]}.
## StageBoss keeps it.
var boss_progress := {}
## The healing items somebody walked into each of those fights with: {fight: {item: how many}}.
var boss_bags := {}
var quests_active: Array[StringName] = []
var quests_done: Array[StringName] = []

## Ids of the missions finished so far, for the city map in the hub.
var cleared_missions: Array[StringName] = []
## Ids of the missions the story has reached, cleared or not. Kept so that a ward
## never shuts again, even if an update adds a chapter before it (see ward_open).
var opened_missions: Array[StringName] = []
## What's been seen of each ward's map, by mission id. WardAtlas fills it in.
var explored: Dictionary = {}

## What the player called Volt in the bunker: a key of VOLT_NAMES, or empty while
## she's still just Nine. See with_names().
var volt_name: StringName = &""

## Ids from a save that this version of the game doesn't know, by list. They
## wait here and go back into the next save, so nothing a player had is lost.
var _unknown := {}
var _volt_word: RegEx


func _ready() -> void:
	for path in ROSTER_PATHS:
		var hero := load(path) as HeroData
		if hero:
			roster.append(hero)
	for file in ResourceLoader.list_directory(ITEMS_DIR):
		var item := load(ITEMS_DIR.path_join(file)) as EquipmentData
		if item:
			items[item.id] = item
	for file in ResourceLoader.list_directory(CONSUMABLES_DIR):
		var cons := load(CONSUMABLES_DIR.path_join(file)) as ConsumableData
		if cons:
			consumables[cons.id] = cons
	for file in ResourceLoader.list_directory(MATERIALS_DIR):
		var stuff := load(MATERIALS_DIR.path_join(file)) as MaterialData
		if stuff:
			materials[stuff.id] = stuff
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(WEAPON_PARTS_DIR)):
		for file in ResourceLoader.list_directory(WEAPON_PARTS_DIR):
			var part := load(WEAPON_PARTS_DIR.path_join(file)) as WeaponPartData
			if part:
				weapon_parts[part.id] = part
	for file in ResourceLoader.list_directory(LORE_DIR):
		var entry := load(LORE_DIR.path_join(file)) as LoreData
		if entry:
			lore_items[entry.id] = entry
	for file in ResourceLoader.list_directory(QUESTS_DIR):
		var quest := load(QUESTS_DIR.path_join(file)) as QuestData
		if quest:
			quests[quest.id] = quest
	for file in ResourceLoader.list_directory(COLLECTABLES_DIR):
		var thing := load(COLLECTABLES_DIR.path_join(file)) as CollectableData
		if thing:
			collectables[thing.id] = thing
	reset()
	if OS.is_debug_build():
		apply_playtest_file()


## One-shot debug override written by Creator Studio's Play Tester. Deletes the
## file immediately after reading so normal runs and real saves stay untouched.
func apply_playtest_file(path := "user://creator_studio_playtest.json") -> bool:
	if not FileAccess.file_exists(path):
		return false
	var raw := FileAccess.get_file_as_string(path)
	DirAccess.remove_absolute(path)
	var data: Variant = JSON.parse_string(raw)
	if not (data is Dictionary):
		return false
	var d: Dictionary = data
	var next_unlocked: Array[StringName] = []
	for h in d.get("unlocked", ["renji"]):
		var hid := StringName(h)
		if hid != &"" and not next_unlocked.has(hid):
			next_unlocked.append(hid)
	if next_unlocked.is_empty():
		next_unlocked.append(STORY_LEAD)
	unlocked = next_unlocked
	var next_pair: Array[StringName] = []
	for h in d.get("pair", []):
		var hid := StringName(h)
		if unlocked.has(hid) and not next_pair.has(hid):
			next_pair.append(hid)
	if not next_pair.is_empty():
		main_hero = next_pair[0]
	else:
		main_hero = unlocked[0]
	reset()
	if not next_pair.is_empty():
		set_pair(next_pair)
	var lvl := clampi(int(d.get("level", 1)), 1, LEVEL_CAP)
	for hero in roster:
		levels[hero.id] = lvl
	credits = maxi(0, int(d.get("credits", 0)))
	for m in d.get("cleared_missions", []):
		var mid := StringName(m)
		if not cleared_missions.has(mid):
			cleared_missions.append(mid)
		if not opened_missions.has(mid):
			opened_missions.append(mid)
	for q in d.get("quests_done", []):
		var qid := StringName(q)
		if not quests_done.has(qid):
			quests_done.append(qid)
	for q in d.get("quests_active", []):
		var qid := StringName(q)
		if not quests_active.has(qid) and not quests_done.has(qid):
			quests_active.append(qid)
	for mk in d.get("marks", []):
		mark(StringName(mk))
	restore_hp()
	return true


## A brand new game: starting heroes only, Renji in the lead.
func start_over() -> void:
	unlocked = STARTING_HEROES.duplicate()
	main_hero = STORY_LEAD
	reset()


## Back to a fresh party with the chosen main in the lead and starting gear.
func reset() -> void:
	owned.clear()
	fresh.clear()
	weapons.clear()
	gear.clear()
	for hero in roster:
		levels[hero.id] = 1
		xp[hero.id] = 0
	for item_id in STARTING_ITEMS:
		give(item_id, false)
	supplies = STARTING_SUPPLIES.duplicate()
	credits = 0
	meal_buff = &""
	soaked = false
	salvage.clear()
	weapon_upgrades.clear()
	owned_weapon_parts.clear()
	equipped_weapon_parts.clear()
	lore_found.clear()
	keepsakes.clear()
	boss_progress.clear()
	boss_bags.clear()
	quests_active.clear()
	quests_done.clear()
	cleared_missions.clear()
	opened_missions.clear()
	explored.clear()
	name_volt(&"")
	_unknown.clear()
	for hero_id in unlocked:
		_bring_along(hero_id)
	quick_item = &"ember_tonic"
	restore_hp()
	pair = _pair_with(main_hero)
	lead = get_hero(main_hero)
	if lead == null and not roster.is_empty():
		lead = roster[0]
	lead_changed.emit(lead)


## A hero joins the crew for good, as strong as the strongest of them. If there's
## a place free in the pair (Renji was alone) they can be switched to at once;
## if not, they can be picked at the city map. Leaves the mark "<id>_joined".
## False if they were in it already.
func join(hero_id: StringName) -> bool:
	var hero := get_hero(hero_id)
	if hero == null or unlocked.has(hero_id):
		return false
	unlocked.append(hero_id)
	_catch_up(hero_id)
	if pair.size() < PAIR_SIZE:
		pair.append(hero_id)
		pair_changed.emit()
	_bring_along(hero_id)
	_hp[hero_id] = max_hp_of(hero_id)
	hp_changed.emit(hero_id, _hp[hero_id], _hp[hero_id])
	hero_joined.emit(hero)
	mark(StringName(hero_id + "_joined"))
	return true


## Nobody joins weaker than the crew already is.
func _catch_up(hero_id: StringName) -> void:
	for other in unlocked:
		levels[hero_id] = maxi(get_level(hero_id), get_level(other))


# --- Who goes on a mission (docs/dev/party.md) ---------------------------

func in_pair(hero_id: StringName) -> bool:
	return pair.has(hero_id)


## Whether this mission's story still has to happen, so its lead is fixed.
func story_locked(mission_id: StringName) -> bool:
	return MissionData.find(mission_id) != null and not cleared_missions.has(mission_id)


## Everyone who can go on this mission. Somebody who turns up in the middle of
## its story (MissionData.arrivals) can't also set out from the bunker, unless
## they've joined and been out in it already.
func can_bring(mission_id: StringName) -> Array[StringName]:
	var mission := MissionData.find(mission_id)
	var out: Array[StringName] = []
	for hero in roster:
		if unlocked.has(hero.id) and (in_pair(hero.id) or not story_locked(mission_id) or not mission.arrivals.has(hero.id)):
			out.append(hero.id)
	return out


## Whether these heroes, main one first, may go on this mission.
func can_go(mission_id: StringName, heroes: Array[StringName]) -> bool:
	var allowed := can_bring(mission_id)
	if heroes.is_empty() or heroes.size() > PAIR_SIZE or not heroes.all(allowed.has):
		return false
	if heroes.size() == 2 and heroes[0] == heroes[1]:
		return false
	return heroes[0] == STORY_LEAD or not story_locked(mission_id)


## The pair as close to the present one as this mission allows.
func pair_for(mission_id: StringName) -> Array[StringName]:
	if pair.size() == mini(PAIR_SIZE, can_bring(mission_id).size()) and can_go(mission_id, pair):
		return pair.duplicate()
	var out: Array[StringName] = []
	if story_locked(mission_id):
		out.append(STORY_LEAD)
	for hero_id: StringName in pair + can_bring(mission_id):
		if out.size() < PAIR_SIZE and not out.has(hero_id) and can_bring(mission_id).has(hero_id):
			out.append(hero_id)
	return out


## Send these heroes out, the first of them leading. Whoever wasn't out before
## has been resting, so they come at full health.
func set_pair(heroes: Array[StringName]) -> void:
	if heroes.is_empty() or not heroes.all(unlocked.has):
		return
	for hero_id in heroes:
		if not pair.has(hero_id) or get_hp(hero_id) <= 0:
			set_hp(hero_id, max_hp_of(hero_id))
	pair = heroes.duplicate()
	main_hero = pair[0]
	lead = get_hero(main_hero)
	pair_changed.emit()
	lead_changed.emit(lead)


## Called by every stage as it opens. Coming in from another ward skips the city
## map, so this is where the story gets its lead back. True if the pair changed.
func enter_mission(mission_id: StringName) -> bool:
	var heroes := pair_for(mission_id)
	if heroes == pair:
		return false
	set_pair(heroes)
	return true


## This hero and one more, for a fresh party.
func _pair_with(hero_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = [hero_id]
	for hero in roster:
		if out.size() < PAIR_SIZE and unlocked.has(hero.id) and not out.has(hero.id):
			out.append(hero.id)
	return out


## A side mission of a hero's own (QuestData.hero) that is waiting in this ward:
## they have to come back to it, once its story is done. Null if there's none.
func hero_quest(hero_id: StringName, ward: StringName) -> QuestData:
	for quest: QuestData in quests.values():
		if quest.hero == hero_id and quest.ward == ward and not quests_done.has(quest.id) and cleared_missions.has(ward):
			return quest
	return null


## A hero's side mission in this ward that they have mentioned in the bunker
## (or that is already active / has no known_mark), and isn't finished yet.
func known_hero_quest(hero_id: StringName, ward: StringName) -> QuestData:
	var quest := hero_quest(hero_id, ward)
	if quest and (quest.known_mark == &"" or has_mark(quest.known_mark) or quests_active.has(quest.id)):
		return quest
	return null


## Any hero side mission waiting in this cleared ward that the crew has talked
## about in the bunker (or already started) and hasn't finished yet.
func ward_hero_quest(ward: StringName) -> QuestData:
	for quest: QuestData in quests.values():
		if quest.hero != &"" and quest.ward == ward and not quests_done.has(quest.id) \
				and cleared_missions.has(ward) and unlocked.has(quest.hero) \
				and (quest.known_mark == &"" or has_mark(quest.known_mark) or quests_active.has(quest.id)):
			return quest
	return null


## Whether whoever gives this quest will talk about it: always, unless it
## belongs to one hero. Then that hero has to be here, in a ward they've
## finished. Once started, anybody can carry it on.
func quest_offered(quest_id: StringName) -> bool:
	var quest := get_quest(quest_id)
	if quest == null or quest.hero == &"" or quests_active.has(quest_id) or quests_done.has(quest_id):
		return true
	return in_pair(quest.hero) and cleared_missions.has(quest.ward)


## Their own weapon, and the mark the story knows them by.
func _bring_along(hero_id: StringName) -> void:
	if JOINING_ITEMS.has(hero_id):
		give(JOINING_ITEMS[hero_id], false)
	var joined := StringName(hero_id + "_joined")
	if not STARTING_HEROES.has(hero_id) and not keepsakes.has(joined):
		keepsakes.append(joined)


## Called when a stage is finished; finds the mission by its scene.
func clear_mission(scene_path: String) -> void:
	for m in MissionData.all():
		if m.scene == scene_path and not cleared_missions.has(m.id):
			cleared_missions.append(m.id)
			reach(m.id)
			add_material(BOSS_CORE)
			mission_finished.emit(m.id)
			for quest_id in quests_active:
				var quest := get_quest(quest_id)
				if quest and quest.steps[-1].needs.has(m.id) and quest_ready(quest_id):
					quest_advanced.emit(quest)
	clear_hub_buffs()


## Clears temporary bunker buffs (noodle special and bath soak).
func clear_hub_buffs() -> void:
	if meal_buff == &"" and not soaked:
		return
	meal_buff = &""
	soaked = false
	for hero in roster:
		set_hp(hero.id, get_hp(hero.id))
	equipment_changed.emit()


## Whether the crew can go to this mission's ward yet, by the city map or by a
## door from another ward. Wards open in story order: one opens when the mission
## before it (the next lower Order) is cleared, and then stays open for good. If
## several share that Order, all of them have to be cleared.
func ward_open(mission_id: StringName) -> bool:
	return Settings.all_wards_open or _story_reached(mission_id)


func _story_reached(mission_id: StringName) -> bool:
	if cleared_missions.has(mission_id) or opened_missions.has(mission_id):
		return true
	var missions := MissionData.all()
	for m in missions:
		if m.id == mission_id:
			var earlier := missions.filter(func(other: MissionData) -> bool: return other.order < m.order)
			return earlier.all(func(other: MissionData) -> bool: return other.order < earlier[-1].order or cleared_missions.has(other.id))
	return false


## The story has got this far: this mission and every one before it are open, and
## so is whatever that leads to.
func reach(mission_id: StringName) -> void:
	var missions := MissionData.all()
	for m in missions:
		if m.id == mission_id:
			for other in missions:
				if not opened_missions.has(other.id) and (other.order <= m.order or _story_reached(other.id)):
					opened_missions.append(other.id)


## For a save from before wards opened in order, when the map led everywhere:
## whatever ward they've been to stays open.
func _reach_from_old_save() -> void:
	for id: StringName in cleared_missions.duplicate():
		reach(id)
	for thing: CollectableData in collectables.values():
		if keepsakes.has(thing.id):
			reach(thing.ward)
	for quest: QuestData in quests.values():
		if quests_active.has(quest.id) or quests_done.has(quest.id):
			reach(quest.ward)


# --- Volt's name ---------------------------------------------------------

## Gives Volt the name the player picked. Anything not in VOLT_NAMES: Nine again.
func name_volt(id: StringName) -> void:
	volt_name = id if VOLT_NAMES.has(id) else &""
	var hero := get_hero(&"volt")
	if hero:
		hero.display_name = volt_called()


func volt_called() -> String:
	return VOLT_NAMES.get(volt_name, VOLT_NUMBER)


## Text as the player should read it. Write "Volt" (or VOLT) in every line, quest
## and sign; whatever shows it passes it through here, and it comes out as the
## name she has by now.
func with_names(text: String) -> String:
	if _volt_word == null:
		_volt_word = RegEx.create_from_string("\\b(Volt|VOLT)\\b")
	if volt_name == &"volt" or not text.containsn("volt"):
		return text
	var out := ""
	var at := 0
	for found in _volt_word.search_all(text):
		var called := volt_called()
		out += text.substr(at, found.get_start() - at) + (called.to_upper() if found.get_string() == "VOLT" else called)
		at = found.get_end()
	return out + text.substr(at)


# --- Saving (docs/dev/saving.md) ----------------------------------------

## Everything about the party that a save keeps. A new variable that should
## last goes here and in load_state(); tests/save_test fails until it's decided.
## Health isn't kept: loading puts everyone back on their feet.
func save_state() -> Dictionary:
	return {
		"main_hero": main_hero,
		"pair": pair.duplicate(),
		"lead": lead.id if lead else main_hero,
		"unlocked": unlocked.duplicate(),
		"levels": levels.duplicate(),
		"xp": xp.duplicate(),
		"owned": owned + _set_aside("owned"),
		"weapons": weapons.duplicate(),
		"gear": gear.duplicate(true),
		"supplies": supplies.duplicate(),
		"quick_item": quick_item,
		"credits": credits,
		"meal_buff": meal_buff,
		"soaked": soaked,
		"salvage": salvage.duplicate(),
		"weapon_upgrades": weapon_upgrades.duplicate(true),
		"owned_weapon_parts": owned_weapon_parts + _set_aside("owned_weapon_parts"),
		"equipped_weapon_parts": equipped_weapon_parts.duplicate(true),
		"lore_found": lore_found + _set_aside("lore_found"),
		"keepsakes": keepsakes.duplicate(),
		"boss_progress": boss_progress.duplicate(true),
		"boss_bags": boss_bags.duplicate(true),
		"quests_active": quests_active + _set_aside("quests_active"),
		"quests_done": quests_done + _set_aside("quests_done"),
		"cleared_missions": cleared_missions.duplicate(),
		"opened_missions": opened_missions.duplicate(),
		"explored": explored.duplicate(true),
		"volt_name": volt_name,
	}


## The other way round. Anything missing (an older save) keeps its starting
## value, so call sites never have to ask which version made the save.
func load_state(data: Dictionary) -> void:
	start_over()
	for id in _ids(data, "unlocked"):
		if not unlocked.has(id):
			unlocked.append(id)
	_load_numbers(data, "levels", levels)
	_load_numbers(data, "xp", xp)
	for id in _known(data, "owned", items):
		if not owned.has(id):  # the starting gear is there already
			owned.append(id)
	lore_found = _known(data, "lore_found", lore_items)
	keepsakes = _ids(data, "keepsakes")
	if data.get("boss_progress") is Dictionary:
		for fight: String in data["boss_progress"]:
			var at: Variant = data["boss_progress"][fight]
			if at is Array and at.size() == 2:
				boss_progress[fight] = [_whole(at[0], 0), clampf(float(at[1]), 0.05, 1.0)]
	if data.get("boss_bags") is Dictionary:
		for fight: String in data["boss_bags"]:
			boss_bags[fight] = {}
			_load_numbers(data["boss_bags"], fight, boss_bags[fight])
	quests_active = _known(data, "quests_active", quests)
	quests_done = _known(data, "quests_done", quests)
	cleared_missions = _ids(data, "cleared_missions")
	opened_missions = _ids(data, "opened_missions")
	if not data.has("opened_missions"):
		_reach_from_old_save()
	if data.get("explored") is Dictionary:
		explored = data["explored"].duplicate(true)
	# Saves from before people joined during the story.
	if cleared_missions.has(&"cinder_ward") and not unlocked.has(&"sakura"):
		unlocked.append(&"sakura")
		_catch_up(&"sakura")
	# Saves from before Kuro and Volt could be played.
	for hero_id: StringName in [&"kuro", &"volt"]:
		if not unlocked.has(hero_id) and (cleared_missions.has(&"ward7") or keepsakes.has(StringName(hero_id + "_joined"))):
			unlocked.append(hero_id)
			_catch_up(hero_id)
	# Saves from before she could be named: she stays Volt.
	name_volt(StringName(str(data.get("volt_name", "volt" if unlocked.has(&"volt") else ""))))
	for hero_id in unlocked:
		_bring_along(hero_id)
	if data.get("supplies") is Dictionary:
		supplies.clear()
		_load_numbers(data, "supplies", supplies)
	credits = _whole(data.get("credits"), credits)
	var saved_meal := StringName(str(data.get("meal_buff", "")))
	meal_buff = saved_meal if MEALS.has(saved_meal) else &""
	soaked = bool(data.get("soaked", false))
	_load_numbers(data, "salvage", salvage)
	if not data.has("salvage") and not cleared_missions.is_empty():  # from before there were materials
		salvage[BOSS_CORE] = cleared_missions.size()
	var saved_upgrades: Variant = data.get("weapon_upgrades")
	if saved_upgrades is Dictionary:
		for hero_id: String in saved_upgrades:
			if saved_upgrades[hero_id] is Dictionary:
				var hid := StringName(hero_id)
				weapon_upgrades[hid] = {}
				for slot_name: String in saved_upgrades[hero_id]:
					var sk := StringName(slot_name)
					if WeaponUpgrades.is_craftable(sk):
						weapon_upgrades[hid][sk] = clampi(_whole(saved_upgrades[hero_id][slot_name], 0), 0, WeaponUpgrades.MAX_TIER)
	for id in _known(data, "owned_weapon_parts", weapon_parts):
		if not owned_weapon_parts.has(id):
			owned_weapon_parts.append(id)
	var saved_parts: Variant = data.get("equipped_weapon_parts")
	if saved_parts is Dictionary:
		for hero_id: String in saved_parts:
			if saved_parts[hero_id] is Dictionary:
				for slot_name: String in saved_parts[hero_id]:
					equip_weapon_part(StringName(hero_id), StringName(slot_name), StringName(str(saved_parts[hero_id][slot_name])))
	quick_item = StringName(str(data.get("quick_item", quick_item)))
	var worn: Variant = data.get("weapons")
	if worn is Dictionary:
		for hero_id: String in worn:
			equip(StringName(hero_id), &"weapon", StringName(str(worn[hero_id])))
	worn = data.get("gear")
	if worn is Dictionary:
		for hero_id: String in worn:
			if worn[hero_id] is Dictionary:
				for slot_key: String in worn[hero_id]:
					equip(StringName(hero_id), StringName(slot_key), StringName(str(worn[hero_id][slot_key])))
	set_main(StringName(str(data.get("main_hero", main_hero))))
	var out := _ids(data, "pair").filter(unlocked.has)
	if not out.is_empty() and out.size() <= PAIR_SIZE:
		pair = out
		main_hero = pair[0]
	restore_hp()
	var leader := get_hero(StringName(str(data.get("lead", main_hero))))
	lead = leader if leader and in_pair(leader.id) else get_hero(main_hero)
	pair_changed.emit()
	lead_changed.emit(lead)
	equipment_changed.emit()
	consumables_changed.emit()


func _set_aside(list: String) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_unknown.get(list, []))
	return out


## A list of ids from a save, each once.
func _ids(data: Dictionary, list: String) -> Array[StringName]:
	var out: Array[StringName] = []
	var from: Variant = data.get(list)
	if from is Array:
		for id: Variant in from:
			if id is String and not out.has(StringName(id)):
				out.append(StringName(id))
	return out


## The same, but ids that aren't in the game any more are set aside.
func _known(data: Dictionary, list: String, things: Dictionary) -> Array[StringName]:
	var out := _ids(data, list)
	_unknown[list] = out.filter(func(id: StringName) -> bool: return not things.has(id))
	return out.filter(func(id: StringName) -> bool: return things.has(id))


## JSON has no whole numbers, so 3 comes back as 3.0.
func _whole(value: Variant, otherwise: int) -> int:
	return maxi(int(value), 0) if value is float or value is int else otherwise


func _load_numbers(data: Dictionary, list: String, into: Dictionary) -> void:
	var from: Variant = data.get(list)
	if from is Dictionary:
		for id: String in from:
			into[StringName(id)] = _whole(from[id], into.get(StringName(id), 0))


func get_hero(hero_id: StringName) -> HeroData:
	for hero in roster:
		if hero.id == hero_id:
			return hero
	return null


## The heroes out on the mission who are still standing.
func available() -> Array[HeroData]:
	return roster.filter(func(h: HeroData) -> bool: return pair.has(h.id) and _hp.get(h.id, 0) > 0)


## Make the next available hero the lead. Returns false if nobody else can.
func cycle_lead() -> bool:
	var heroes := available()
	if heroes.size() < 2:
		return false
	var i := heroes.find(lead)
	lead = heroes[(i + 1) % heroes.size()]
	lead_changed.emit(lead)
	return true


## Puts one particular hero in front, for places that need them. True if it did.
func lead_with(hero_id: StringName) -> bool:
	var hero := get_hero(hero_id)
	if hero == null or not unlocked.has(hero_id) or lead == hero:
		return false
	lead = hero
	lead_changed.emit(lead)
	return true


## Called when the lead hero's HP hits 0. If another hero is still standing,
## they take the lead and this returns true; if not, false (the party is down
## and it's time for the checkpoint).
func fall_back() -> bool:
	var fallen := lead
	var heroes := available()
	if heroes.is_empty():
		return false
	var i := roster.find(fallen)
	# Next living hero in switch order after the one who fell.
	for step in range(1, roster.size() + 1):
		var next := roster[(i + step) % roster.size()]
		if heroes.has(next):
			lead = next
			hero_fell.emit(fallen, next)
			lead_changed.emit(lead)
			return true
	return false


## True if any hero besides the lead is alive and can take over.
func has_other_living() -> bool:
	for hero in available():
		if hero != lead:
			return true
	return false


## Makes a hero the main one, with whoever fits beside them.
func set_main(hero_id: StringName) -> void:
	if get_hero(hero_id) and unlocked.has(hero_id):
		main_hero = hero_id
		if in_pair(hero_id):
			pair.erase(hero_id)
			pair.push_front(hero_id)
		else:
			pair = _pair_with(hero_id)
		pair_changed.emit()


## Everyone back to full health.
func restore_hp() -> void:
	for hero in roster:
		_hp[hero.id] = max_hp_of(hero.id)
		hp_changed.emit(hero.id, _hp[hero.id], max_hp_of(hero.id))


func get_hp(hero_id: StringName) -> int:
	return _hp.get(hero_id, 0)


func set_hp(hero_id: StringName, value: int) -> void:
	var hero := get_hero(hero_id)
	if hero == null:
		return
	_hp[hero_id] = clampi(value, 0, max_hp_of(hero_id))
	hp_changed.emit(hero_id, _hp[hero_id], max_hp_of(hero_id))


func max_hp_of(hero_id: StringName) -> int:
	var hero := get_hero(hero_id)
	return (hero.max_hp + stats_for(hero_id).max_hp) if hero else 0


# --- Consumables --------------------------------------------------------

func get_consumable(item_id: StringName) -> ConsumableData:
	return consumables.get(item_id)


func count_of(item_id: StringName) -> int:
	return supplies.get(item_id, 0)


## Add some of an item, up to its stack limit. Returns how many were taken.
func add_supply(item_id: StringName, amount := 1) -> int:
	var cons := get_consumable(item_id)
	if cons == null:
		return 0
	var taken := clampi(amount, 0, cons.max_stack - count_of(item_id))
	if taken > 0:
		supplies[item_id] = count_of(item_id) + taken
		consumables_changed.emit()
	return taken


## Buy one from the hub shop. False if you can't afford it or the stack is full.
func buy(item_id: StringName) -> bool:
	var cons := get_consumable(item_id)
	if cons == null or credits < cons.price or count_of(item_id) >= cons.max_stack:
		return false
	credits -= cons.price
	add_supply(item_id)
	return true


## Order a hot noodle special at Subaru's. Replaces any active bowl.
func buy_meal(meal_id: StringName) -> bool:
	if not MEALS.has(meal_id) or meal_buff == meal_id:
		return false
	var price: int = MEALS[meal_id]["price"]
	if credits < price:
		return false
	credits -= price
	meal_buff = meal_id
	restore_hp()
	equipment_changed.emit()
	consumables_changed.emit()
	return true


## Buy a piece of gear from Subaru's shop. False if locked, owned or too dear.
func buy_equipment(item_id: StringName) -> bool:
	var item := get_item(item_id)
	if item == null or item.shop_price <= 0 or not happened(item.shop_after) or owned.has(item_id) or credits < item.shop_price:
		return false
	credits -= item.shop_price
	give(item_id)
	consumables_changed.emit()
	return true


## Gear stocked at Subaru's by this point in the story, cheapest first.
func shop_gear() -> Array[EquipmentData]:
	var out: Array[EquipmentData] = []
	for item: EquipmentData in items.values():
		if item.shop_price > 0 and happened(item.shop_after):
			out.append(item)
	out.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool:
		return a.shop_price < b.shop_price if a.shop_price != b.shop_price else String(a.id) < String(b.id))
	return out


## A hot soak in the washroom tub: heals everyone and adds a light morale buff.
func soak() -> void:
	soaked = true
	restore_hp()
	equipment_changed.emit()


func add_credits(amount: int) -> void:
	credits += maxi(amount, 0)
	consumables_changed.emit()


## Items you carry at least one of, in a stable order.
func carried() -> Array[StringName]:
	var result: Array[StringName] = []
	for id in consumables:
		if count_of(id) > 0:
			result.append(id)
	result.sort()
	return result


## Move the quick-use slot to the next item you carry.
func cycle_quick_item() -> void:
	var list := carried()
	if list.is_empty():
		return
	var i := list.find(quick_item)
	quick_item = list[(i + 1) % list.size()]
	consumables_changed.emit()


## Use one item. Healing goes to the lead; a revive goes to the first fallen
## hero. Returns false (and uses nothing) if it would do nothing.
func use_consumable(item_id: StringName = &"") -> bool:
	if item_id == &"":
		item_id = quick_item
	var cons := get_consumable(item_id)
	if cons == null or count_of(item_id) <= 0:
		return false
	var target := lead.id if lead else &""
	if cons.revives:
		target = &""
		for hero in roster:
			if in_pair(hero.id) and get_hp(hero.id) <= 0:
				target = hero.id
				break
		if target == &"":
			return false
	elif get_hp(target) >= max_hp_of(target):
		return false
	var amount := cons.heal_amount + roundi(max_hp_of(target) * cons.heal_fraction)
	set_hp(target, get_hp(target) + maxi(amount, 1))
	supplies[item_id] = count_of(item_id) - 1
	if supplies[item_id] <= 0:
		supplies.erase(item_id)
		if quick_item == item_id:
			var left := carried()
			quick_item = left[0] if not left.is_empty() else item_id
	consumable_used.emit(cons, target)
	consumables_changed.emit()
	return true


# --- Materials ----------------------------------------------------------

func get_material(material_id: StringName) -> MaterialData:
	return materials.get(material_id)


func material_count(material_id: StringName) -> int:
	return salvage.get(material_id, 0)


## Add some of a material. False if there's no such material.
func add_material(material_id: StringName, amount := 1) -> bool:
	var stuff := get_material(material_id)
	if stuff == null or amount <= 0:
		return false
	salvage[material_id] = material_count(material_id) + amount
	material_found.emit(stuff, amount)
	return true


# --- Weapon Upgrade Bench -----------------------------------------------

func get_weapon_part(part_id: StringName) -> WeaponPartData:
	return weapon_parts.get(part_id)


## Add a found Charm or Guard to the crew's pool. Non-craftable; unique.
func give_weapon_part(part_id: StringName) -> bool:
	var part := get_weapon_part(part_id)
	if part == null or owned_weapon_parts.has(part_id):
		return false
	owned_weapon_parts.append(part_id)
	weapon_part_found.emit(part)
	return true


## Current craft tier (0..WeaponUpgrades.MAX_TIER) of a hero's Hilt, Blade or Core.
func weapon_part_tier(hero_id: StringName, slot: StringName) -> int:
	if not WeaponUpgrades.is_craftable(slot):
		return 0
	var per_hero: Dictionary = weapon_upgrades.get(hero_id, {})
	return clampi(int(per_hero.get(slot, 0)), 0, WeaponUpgrades.MAX_TIER)


func can_upgrade_weapon_part(hero_id: StringName, slot: StringName) -> bool:
	if get_hero(hero_id) == null or not WeaponUpgrades.is_craftable(slot):
		return false
	var next_tier := weapon_part_tier(hero_id, slot) + 1
	if next_tier > WeaponUpgrades.MAX_TIER:
		return false
	var cost := WeaponUpgrades.cost_for(slot, next_tier)
	if cost.is_empty() or credits < int(cost.get("credits", 0)):
		return false
	var mats: Dictionary = cost.get("materials", {})
	for mat_id: StringName in mats:
		if material_count(mat_id) < int(mats[mat_id]):
			return false
	return true


## Upgrade a hero's craftable weapon part (Hilt, Blade or Core) by one tier.
## Refuses non-craftable slots (Charm, Guard) or unaffordable / maxed tiers.
func upgrade_weapon_part(hero_id: StringName, slot: StringName) -> bool:
	if not can_upgrade_weapon_part(hero_id, slot):
		return false
	var next_tier := weapon_part_tier(hero_id, slot) + 1
	var cost := WeaponUpgrades.cost_for(slot, next_tier)
	credits -= int(cost.get("credits", 0))
	var mats: Dictionary = cost.get("materials", {})
	for mat_id: StringName in mats:
		var left := material_count(mat_id) - int(mats[mat_id])
		if left <= 0:
			salvage.erase(mat_id)
		else:
			salvage[mat_id] = left
	if not weapon_upgrades.has(hero_id):
		weapon_upgrades[hero_id] = {}
	weapon_upgrades[hero_id][slot] = next_tier
	weapon_upgraded.emit(hero_id, slot, next_tier)
	equipment_changed.emit()
	consumables_changed.emit()
	return true


func equipped_weapon_part(hero_id: StringName, slot: StringName) -> WeaponPartData:
	if not WeaponUpgrades.is_findable(slot):
		return null
	var fitted: Dictionary = equipped_weapon_parts.get(hero_id, {})
	return get_weapon_part(fitted.get(slot, &""))


func weapon_part_wearer(part_id: StringName) -> HeroData:
	for hero in roster:
		var fitted: Dictionary = equipped_weapon_parts.get(hero.id, {})
		if fitted.values().has(part_id):
			return hero
	return null


## All owned Charms or Guards for a slot, Rare (Fracture) first, then by name.
func weapon_part_options(slot: StringName) -> Array[WeaponPartData]:
	var out: Array[WeaponPartData] = []
	if not WeaponUpgrades.is_findable(slot):
		return out
	for id: StringName in owned_weapon_parts:
		var part := get_weapon_part(id)
		if part and part.slot_key() == slot:
			out.append(part)
	out.sort_custom(func(a: WeaponPartData, b: WeaponPartData) -> bool:
		if a.rarity != b.rarity:
			return a.rarity > b.rarity
		return a.display_name < b.display_name)
	return out


## Fit a found Charm or Guard onto a hero's weapon, or pass &"" to clear it.
## Like gear, each found part is unique and moves off whoever held it before.
func equip_weapon_part(hero_id: StringName, slot: StringName, part_id: StringName) -> bool:
	if get_hero(hero_id) == null or not WeaponUpgrades.is_findable(slot):
		return false
	if part_id == &"":
		if equipped_weapon_parts.has(hero_id):
			(equipped_weapon_parts[hero_id] as Dictionary).erase(slot)
	else:
		var part := get_weapon_part(part_id)
		if part == null or not owned_weapon_parts.has(part_id) or part.slot_key() != slot:
			return false
		for fitted: Dictionary in equipped_weapon_parts.values():
			for other_slot: StringName in fitted.keys():
				if fitted[other_slot] == part_id:
					fitted.erase(other_slot)
		if not equipped_weapon_parts.has(hero_id):
			equipped_weapon_parts[hero_id] = {}
		equipped_weapon_parts[hero_id][slot] = part_id
	equipment_changed.emit()
	return true


func _apply_weapon_bench(hero_id: StringName, stats: EquipStats) -> void:
	for slot: StringName in WeaponUpgrades.CRAFTABLE_SLOTS:
		WeaponUpgrades.apply_craft_tier(stats, slot, weapon_part_tier(hero_id, slot))
	for slot: StringName in WeaponUpgrades.FINDABLE_SLOTS:
		stats.add_weapon_part(equipped_weapon_part(hero_id, slot))


# --- Equipment ----------------------------------------------------------

func get_item(item_id: StringName) -> EquipmentData:
	return items.get(item_id)


## Add an item to the inventory. A weapon or empty slot gets it equipped.
func give(item_id: StringName, announce := true) -> bool:
	var item := get_item(item_id)
	if item == null or owned.has(item_id):
		return false
	owned.append(item_id)
	if item.slot == EquipmentData.Slot.WEAPON and not weapons.has(item.hero_id):
		weapons[item.hero_id] = item_id
	if announce:
		fresh.append(item_id)
		item_received.emit(item)
	equipment_changed.emit()
	return true


## The newest piece of gear this hero could put on and hasn't looked at yet, or null.
func fresh_for(hero_id: StringName) -> EquipmentData:
	for i in range(fresh.size() - 1, -1, -1):
		var item := get_item(fresh[i])
		if item and (item.slot != EquipmentData.Slot.WEAPON or item.hero_id == hero_id):
			return item
	return null


## What a hero has in a slot: &"weapon" or one of GEAR_SLOTS. Null if it's empty.
func equipped(hero_id: StringName, slot_key: StringName) -> EquipmentData:
	if slot_key == &"weapon":
		return get_item(weapons.get(hero_id, &""))
	return get_item(_worn_by(hero_id).get(slot_key, &""))


## The hero who has this item on, or null if it's in the bag.
func wearer_of(item_id: StringName) -> HeroData:
	for hero in roster:
		if weapons.get(hero.id) == item_id or _worn_by(hero.id).values().has(item_id):
			return hero
	return null


func _worn_by(hero_id: StringName) -> Dictionary:
	return gear.get(hero_id, {})


## Items that could go in this slot for this hero.
func options_for(hero_id: StringName, slot_key: StringName) -> Array[EquipmentData]:
	var result: Array[EquipmentData] = []
	for item_id in owned:
		var item := get_item(item_id)
		if _fits(item, hero_id, slot_key):
			result.append(item)
	return result


## Equip an owned item, or pass &"" to empty a slot (a weapon can only be
## swapped). If someone else has the item on, they hand it over.
func equip(hero_id: StringName, slot_key: StringName, item_id: StringName) -> bool:
	if get_hero(hero_id) == null:
		return false
	if item_id == &"":
		if slot_key == &"weapon":
			return false
		_worn_by(hero_id).erase(slot_key)
	else:
		if not owned.has(item_id) or not _fits(get_item(item_id), hero_id, slot_key):
			return false
		if slot_key == &"weapon":
			weapons[hero_id] = item_id
		else:
			for worn: Dictionary in gear.values():
				for other: StringName in worn.keys():
					if worn[other] == item_id:
						worn.erase(other)
			if not gear.has(hero_id):
				gear[hero_id] = {}
			gear[hero_id][slot_key] = item_id
	fresh.erase(item_id)
	for hero in roster:
		_hp[hero.id] = mini(_hp.get(hero.id, 0), max_hp_of(hero.id))
	equipment_changed.emit()
	return true


## What a hero has gained for good, from levels and Ember Cores, before any gear.
func growth_for(hero_id: StringName) -> EquipStats:
	var stats := EquipStats.new()
	var hero := get_hero(hero_id)
	if hero:
		var gained := get_level(hero_id) - 1
		stats.attack += floori(gained * hero.attack_growth)
		stats.defense += floori(gained * hero.defense_growth)
		stats.max_hp += floori(gained * hero.hp_growth) + ember_cores() * CORE_HP
	return stats


func stats_for(hero_id: StringName) -> EquipStats:
	var stats := growth_for(hero_id)
	stats.add(equipped(hero_id, &"weapon"))
	_apply_weapon_bench(hero_id, stats)
	for slot_key in GEAR_SLOTS:
		stats.add(equipped(hero_id, slot_key))
	_apply_hub_buffs(stats)
	return stats


## What the hero's stats would be with this item (or nothing) in a slot.
func stats_with(hero_id: StringName, slot_key: StringName, item: EquipmentData) -> EquipStats:
	var stats := growth_for(hero_id)
	for key: StringName in [&"weapon"] + GEAR_SLOTS:
		var worn := equipped(hero_id, key)
		if key == slot_key:
			stats.add(item)
		elif worn != item:  # it can't be in two slots at once
			stats.add(worn)
	_apply_weapon_bench(hero_id, stats)
	_apply_hub_buffs(stats)
	return stats


func _apply_hub_buffs(stats: EquipStats) -> void:
	if MEALS.has(meal_buff):
		var m: Dictionary = MEALS[meal_buff]
		stats.attack += int(m.get("attack", 0))
		stats.defense += int(m.get("defense", 0))
		stats.max_hp += int(m.get("max_hp", 0))
	if soaked:
		stats.defense += 1
		stats.speed_mult *= 1.05


func _fits(item: EquipmentData, hero_id: StringName, slot_key: StringName) -> bool:
	if item == null:
		return false
	match slot_key:
		&"weapon":
			return item.slot == EquipmentData.Slot.WEAPON and item.hero_id == hero_id
		&"body":
			return item.slot == EquipmentData.Slot.BODY
		&"head":
			return item.slot == EquipmentData.Slot.HEAD
		&"acc1", &"acc2":
			return item.slot == EquipmentData.Slot.ACCESSORY
	return false


# --- Levelling ----------------------------------------------------------

func get_level(hero_id: StringName) -> int:
	return levels.get(hero_id, 1)


func get_xp(hero_id: StringName) -> int:
	return xp.get(hero_id, 0)


## XP needed to go from this level to the next.
static func xp_to_next(level: int) -> int:
	return XP_PER_LEVEL * level


## Award XP from a beaten enemy. ward_level is the hero_level of the mission it
## stood in; 0 (no mission) pays what's written.
func gain_kill_xp(amount: int, ward_level: int) -> void:
	if ward_level <= 0:
		gain_xp(amount)
	else:
		gain_xp(roundi(amount * ward_level / KILL_XP_LEVEL), ward_level)


## The share of a ward's kill XP a hero of this level still gets.
static func kill_xp_share(level: int, ward_level: int) -> float:
	return clampf(1.0 - AHEAD_XP_LOSS * (level - ward_level), AHEAD_XP_LEAST, 1.0)


## Award XP: full to the lead, a share to everyone on the bench. With a
## ward_level, heroes who are ahead of that ward get less (kill_xp_share).
func gain_xp(amount: int, ward_level := 0) -> void:
	if amount <= 0:
		return
	for hero in roster:
		if not unlocked.has(hero.id):
			continue
		var share := 1.0 if hero == lead else BENCH_XP_SHARE
		if ward_level > 0:
			share *= kill_xp_share(get_level(hero.id), ward_level)
		_add_xp(hero.id, maxi(int(amount * share), 1))


func _add_xp(hero_id: StringName, amount: int) -> void:
	if get_level(hero_id) >= LEVEL_CAP:
		return
	xp[hero_id] = get_xp(hero_id) + amount
	while get_level(hero_id) < LEVEL_CAP and xp[hero_id] >= xp_to_next(get_level(hero_id)):
		xp[hero_id] -= xp_to_next(get_level(hero_id))
		var old_max := max_hp_of(hero_id)
		levels[hero_id] = get_level(hero_id) + 1
		# The new max HP comes with the HP to fill it, but a fallen hero stays down.
		if get_hp(hero_id) > 0:
			_hp[hero_id] = get_hp(hero_id) + (max_hp_of(hero_id) - old_max)
		leveled_up.emit(hero_id, levels[hero_id])
		hp_changed.emit(hero_id, get_hp(hero_id), max_hp_of(hero_id))
		equipment_changed.emit()
	if get_level(hero_id) >= LEVEL_CAP:
		xp[hero_id] = 0
	xp_changed.emit(hero_id)


# --- Lore ---------------------------------------------------------------

func get_lore(lore_id: StringName) -> LoreData:
	return lore_items.get(lore_id)


func discover_lore(lore_id: StringName) -> bool:
	var entry := get_lore(lore_id)
	if entry == null:
		return false
	if lore_found.has(lore_id):
		return false
	lore_found.append(lore_id)
	lore_discovered.emit(entry)
	return true


func found_lore_entries() -> Array[LoreData]:
	var out: Array[LoreData] = []
	for id in lore_found:
		var entry := get_lore(id)
		if entry:
			out.append(entry)
	return out


# --- Side quests and collectables ---------------------------------------

func has_mark(id: StringName) -> bool:
	return keepsakes.has(id)


## Has the story got this far? Takes a mission's id (it's cleared), a mark or a
## finished quest. Empty: always.
func happened(id: StringName) -> bool:
	return id == &"" or cleared_missions.has(id) or has_mark(id) or quests_done.has(id)


## Remember that something happened: a thing was found, a place reached, a
## group beaten. Returns false if it already had.
func mark(id: StringName) -> bool:
	if id == &"" or keepsakes.has(id):
		return false
	var thing := get_collectable(id)
	if thing and thing.kind == CollectableData.Kind.EMBER_CORE:
		_raise_max_hp(func() -> void: keepsakes.append(id))
	else:
		keepsakes.append(id)
	marked.emit(id)
	for quest_id in quests_active:
		var quest := get_quest(quest_id)
		if quest and quest.steps.any(func(s: QuestStep) -> bool: return s.needs.has(id)):
			quest_advanced.emit(quest)
	return true


func get_quest(quest_id: StringName) -> QuestData:
	return quests.get(quest_id)


func get_collectable(id: StringName) -> CollectableData:
	return collectables.get(id)


func start_quest(quest_id: StringName) -> bool:
	var quest := get_quest(quest_id)
	if quest == null or quests_active.has(quest_id) or quests_done.has(quest_id):
		return false
	quests_active.append(quest_id)
	quest_started.emit(quest)
	return true


## Has this quest been taken on, finished or not?
func quest_taken(quest_id: StringName) -> bool:
	return quests_active.has(quest_id) or quests_done.has(quest_id)


## Can this job be done yet? Anything a Courier Board contract counts waits until
## somebody has asked for it: the contract has been taken, or a side quest that
## needs the same mark. Everything else, and what's done already, is always open.
func objective_open(id: StringName) -> bool:
	if id == &"" or has_mark(id):
		return true
	var on_the_board := false
	for quest: QuestData in quests.values():
		if quest.steps.any(func(s: QuestStep) -> bool: return s.needs.has(id)):
			if quest_taken(quest.id):
				return true
			on_the_board = on_the_board or quest.board
	return not on_the_board


## How many of a step's marks the party has: (done, needed).
func step_progress(step: QuestStep) -> Vector2i:
	return Vector2i(step.needs.filter(happened).size(), step.needs.size())


## The first step still to do, or null once they're all done.
func current_step(quest: QuestData) -> QuestStep:
	for step in quest.steps:
		var p := step_progress(step)
		if p.x < p.y:
			return step
	return null


## All steps done, so the giver can finish it.
func quest_ready(quest_id: StringName) -> bool:
	var quest := get_quest(quest_id)
	return quest != null and not quests_done.has(quest_id) and current_step(quest) == null


## Everything is done but the last step, which waits for the ward's relay. A
## Hollow can't wake while the Loom still holds the ward.
func only_relay_left(quest_id: StringName) -> bool:
	var quest := get_quest(quest_id)
	var step := current_step(quest) if quest else null
	return step != null and step == quest.steps[-1] and step.needs == [quest.ward]


## Finish a quest and hand over its reward. False if it isn't ready.
func finish_quest(quest_id: StringName) -> bool:
	if not quest_ready(quest_id):
		return false
	var quest := get_quest(quest_id)
	quests_active.erase(quest_id)
	quests_done.append(quest_id)
	quest_finished.emit(quest)
	if quest.reward_item != &"":
		give(quest.reward_item)
	add_credits(quest.reward_credits)
	var ward_level := 0
	if quest.ward != &"" and quest.hero == &"":
		var mission := MissionData.find(quest.ward)
		if mission:
			ward_level = mission.hero_level
	gain_xp(quest.reward_xp, ward_level)
	return true


## Contracts currently unlocked on the Courier Board (available, active, or done).
func board_quests() -> Array[QuestData]:
	var out: Array[QuestData] = []
	for q: QuestData in quests.values():
		if not q.board:
			continue
		if q.unlock_after.all(func(req: StringName) -> bool: return happened(req)):
			out.append(q)
	out.sort_custom(func(a: QuestData, b: QuestData) -> bool:
		var ra := 2 if quests_done.has(a.id) else (0 if quest_ready(a.id) else 1)
		var rb := 2 if quests_done.has(b.id) else (0 if quest_ready(b.id) else 1)
		return ra < rb if ra != rb else String(a.id) < String(b.id))
	return out


## Active quests (both Courier Board contracts and ward-picked side quests) ready to turn in.
func ready_to_turn_in() -> Array[QuestData]:
	var out: Array[QuestData] = []
	for id: StringName in quests_active:
		var q := get_quest(id)
		if q and quest_ready(id):
			out.append(q)
	return out


## Quests of a ward: (finished, all of them).
func quest_count(ward: StringName) -> Vector2i:
	var all := quests.values().filter(func(q: QuestData) -> bool: return q.ward == ward)
	return Vector2i(all.filter(func(q: QuestData) -> bool: return quests_done.has(q.id)).size(), all.size())


## Collectables of a ward: (found, all of them). For the city map and the
## mission clear panel. Quest memories aren't counted: the quests are.
func collectable_count(ward: StringName) -> Vector2i:
	var all := collectables.values().filter(func(c: CollectableData) -> bool:
		return c.ward == ward and c.kind != CollectableData.Kind.MEMORY and _counts(c))
	return Vector2i(all.filter(func(c: CollectableData) -> bool: return keepsakes.has(c.id)).size(), all.size())


## One set of keepsakes in a ward, such as the dojo's name tags: (found, all).
func set_count(set_name: String, ward: StringName) -> Vector2i:
	var all := collectables.values().filter(func(c: CollectableData) -> bool:
		return c.set_name == set_name and c.ward == ward and c.kind != CollectableData.Kind.MEMORY and _counts(c))
	return Vector2i(all.filter(func(c: CollectableData) -> bool: return keepsakes.has(c.id)).size(), all.size())


## Whether a collectable is in the totals: not while only a hero who isn't in
## the game yet could reach it.
func _counts(c: CollectableData) -> bool:
	return keepsakes.has(c.id) or HeroGateData.possible(c.behind)


func ember_cores() -> int:
	return keepsakes.filter(func(id: StringName) -> bool:
		var c := get_collectable(id)
		return c != null and c.kind == CollectableData.Kind.EMBER_CORE).size()


## Runs change, then gives everyone standing the HP that fills the new room.
func _raise_max_hp(change: Callable) -> void:
	var before := {}
	for hero in roster:
		before[hero.id] = max_hp_of(hero.id)
	change.call()
	for hero in roster:
		if get_hp(hero.id) > 0:
			_hp[hero.id] = get_hp(hero.id) + max_hp_of(hero.id) - before[hero.id]
		hp_changed.emit(hero.id, get_hp(hero.id), max_hp_of(hero.id))
	equipment_changed.emit()
