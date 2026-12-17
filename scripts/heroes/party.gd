extends Node
## The crew the player can switch between, and who is leading. Autoloaded as
## Party. Renji leads by default; the player can pick any unlocked hero as
## their main. Each hero keeps their own HP while benched.

signal lead_changed(hero: HeroData)
signal hp_changed(hero_id: StringName, hp: int, max_hp: int)
signal equipment_changed
signal item_received(item: EquipmentData)

## Every hero the game knows about, in switch order.
const ROSTER_PATHS := [
	"res://data/heroes/renji.tres",
	"res://data/heroes/sakura.tres",
]

var roster: Array[HeroData] = []
var unlocked: Array[StringName] = [&"renji", &"sakura"]
var main_hero: StringName = &"renji"
var lead: HeroData
var _hp := {}

## Equipment. Every item in data/items/ is known; owned is what's been found.
const ITEMS_DIR := "res://data/items"
## Slots shared by the whole crew. Weapons are per hero.
const SHARED_SLOTS: Array[StringName] = [&"body", &"head", &"acc1", &"acc2"]
const STARTING_ITEMS: Array[StringName] = [&"ember_katana"]
var items := {}
var owned: Array[StringName] = []
var weapons := {}
var gear := {}


func _ready() -> void:
	for path in ROSTER_PATHS:
		var hero := load(path) as HeroData
		if hero:
			roster.append(hero)
	for file in ResourceLoader.list_directory(ITEMS_DIR):
		var item := load(ITEMS_DIR.path_join(file)) as EquipmentData
		if item:
			items[item.id] = item
	reset()


## Back to a fresh party with the chosen main in the lead and starting gear.
func reset() -> void:
	owned.clear()
	weapons.clear()
	gear.clear()
	for item_id in STARTING_ITEMS:
		give(item_id, false)
	restore_hp()
	lead = get_hero(main_hero)
	if lead == null and not roster.is_empty():
		lead = roster[0]
	lead_changed.emit(lead)


func get_hero(hero_id: StringName) -> HeroData:
	for hero in roster:
		if hero.id == hero_id:
			return hero
	return null


func available() -> Array[HeroData]:
	return roster.filter(func(h: HeroData) -> bool: return unlocked.has(h.id) and _hp.get(h.id, 0) > 0)


## Make the next available hero the lead. Returns false if nobody else can.
func cycle_lead() -> bool:
	var heroes := available()
	if heroes.size() < 2:
		return false
	var i := heroes.find(lead)
	lead = heroes[(i + 1) % heroes.size()]
	lead_changed.emit(lead)
	return true


func set_main(hero_id: StringName) -> void:
	if get_hero(hero_id) and unlocked.has(hero_id):
		main_hero = hero_id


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
		item_received.emit(item)
	equipment_changed.emit()
	return true


## Slot keys: &"weapon" (for hero_id), or one of SHARED_SLOTS.
func equipped(hero_id: StringName, slot_key: StringName) -> EquipmentData:
	if slot_key == &"weapon":
		return get_item(weapons.get(hero_id, &""))
	return get_item(gear.get(slot_key, &""))


## Items that could go in this slot for this hero.
func options_for(hero_id: StringName, slot_key: StringName) -> Array[EquipmentData]:
	var result: Array[EquipmentData] = []
	for item_id in owned:
		var item := get_item(item_id)
		if _fits(item, hero_id, slot_key):
			result.append(item)
	return result


## Equip an owned item, or pass &"" to empty a shared slot.
func equip(hero_id: StringName, slot_key: StringName, item_id: StringName) -> bool:
	if item_id == &"":
		if slot_key == &"weapon":
			return false
		gear.erase(slot_key)
	else:
		var item := get_item(item_id)
		if not owned.has(item_id) or not _fits(item, hero_id, slot_key):
			return false
		if slot_key == &"weapon":
			weapons[hero_id] = item_id
		else:
			# An accessory can only be worn once.
			for other in SHARED_SLOTS:
				if gear.get(other) == item_id:
					gear.erase(other)
			gear[slot_key] = item_id
	for hero in roster:
		_hp[hero.id] = mini(_hp.get(hero.id, 0), max_hp_of(hero.id))
	equipment_changed.emit()
	return true


func stats_for(hero_id: StringName) -> EquipStats:
	var stats := EquipStats.new()
	stats.add(get_item(weapons.get(hero_id, &"")))
	for slot_key in SHARED_SLOTS:
		stats.add(get_item(gear.get(slot_key, &"")))
	return stats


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
