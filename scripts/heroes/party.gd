extends Node
## The crew the player can switch between, and who is leading. Autoloaded as
## Party. Renji leads by default; the player can pick any unlocked hero as
## their main. Each hero keeps their own HP while benched.

signal lead_changed(hero: HeroData)
signal hp_changed(hero_id: StringName, hp: int, max_hp: int)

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


func _ready() -> void:
	for path in ROSTER_PATHS:
		var hero := load(path) as HeroData
		if hero:
			roster.append(hero)
	reset()


## Back to a fresh party with the chosen main in the lead.
func reset() -> void:
	_hp.clear()
	for hero in roster:
		_hp[hero.id] = hero.max_hp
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


func get_hp(hero_id: StringName) -> int:
	return _hp.get(hero_id, 0)


func set_hp(hero_id: StringName, value: int) -> void:
	var hero := get_hero(hero_id)
	if hero == null:
		return
	_hp[hero_id] = clampi(value, 0, hero.max_hp)
	hp_changed.emit(hero_id, _hp[hero_id], hero.max_hp)
