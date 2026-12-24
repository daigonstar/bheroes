class_name HeroGateData
extends Resource
## A way in that only one hero's field move opens: Sakura's Wave, or something
## a hero who hasn't joined yet can do. Files live in data/gates/. A HeroDoor
## (or a LaserGrid) with the same Gate Id puts it in the world. See
## docs/dev/hero-secrets.md.

const DIR := "res://data/gates"

@export var id: StringName = &""
## The id of the mission it's in (data/missions/), e.g. &"cinder_ward".
@export var ward: StringName = &""
@export var title := ""
@export var place := ""
## What the player sees in the way, for the pause menu. Don't say who opens it.
@export_multiline var hint := ""
## The field move that opens it: one of the names in HeroData.field_moves.
@export var needs: StringName = &"sakura_wave"

static var _all: Array[HeroGateData] = []


static func all() -> Array[HeroGateData]:
	if _all.is_empty():
		for file in ResourceLoader.list_directory(DIR):
			var gate := load(DIR.path_join(file)) as HeroGateData
			if gate:
				_all.append(gate)
	return _all


static func find(gate_id: StringName) -> HeroGateData:
	for gate in all():
		if gate.id == gate_id:
			return gate
	return null


## The marks a gate leaves: once the player has met it, and once it's open.
static func seen_mark(gate_id: StringName) -> StringName:
	return StringName("gate_%s_seen" % gate_id)


static func open_mark(gate_id: StringName) -> StringName:
	return StringName("gate_%s_open" % gate_id)


## The same, but only if they're out on this mission.
static func opener_here(move: StringName) -> HeroData:
	var hero := opener(move)
	return hero if hero and Party.in_pair(hero.id) else null


## The hero in the crew right now who has this move, or null.
static func opener(move: StringName) -> HeroData:
	for hero in Party.roster:
		if Party.unlocked.has(hero.id) and hero.field_moves.has(move):
			return hero
	return null


## Whether any hero in the game so far has this move. What lies behind a gate
## isn't counted in a ward's totals until somebody could get to it.
static func possible(move: StringName) -> bool:
	return move == &"" or Party.roster.any(func(h: HeroData) -> bool: return h.field_moves.has(move))
