class_name WardAtlas
extends Node
## What the crew knows about the ward they're in. Every stage adds one. It reads
## the places, floors and doors straight from the stage's nodes, remembers what
## has been on screen, and tells the map (scripts/ui/ward_map.gd) and the
## minimap (scripts/ui/minimap.gd) what to draw. See docs/dev/ward-map.md.
##
## Side areas are stacked far below the stage, so the map gives each its own
## spot: lined up with the door that leads there, above or below the main route.

const GROUP := &"ward_atlas"
## Anything in this group shows as a padlock once it's been on screen, until its
## map_open() says true.
const LOCKED_GROUP := &"map_locked"
const MAIN := "main"
## Room between places on the map, and for a name over each one.
const GAP := Vector2(160, 80)
const NAME_ROOM := 320.0

enum Mark { DOOR, DOOR_NEW, DOOR_SHUT, EXIT, EXIT_SHUT, QUEST, QUEST_READY, FIND, RELAY, LOCKED, HERO_QUEST }

var places: Array[WardPlace] = []
var main: WardPlace
## The place the hero is in.
var here: WardPlace

var _stage: CinderWardLevel
var _mission: StringName
## Every door: {node, place, to: WardPlace or null, dest: the door it leads to}.
var _doors: Array[Dictionary] = []
## Doors the hero has stood at, by path. Only these are on the map.
var _known: Dictionary[String, bool] = {}
var _finds: Array[Node2D] = []
var _dirty := false
## Cached target resolution for the current (quest_id, started, mark) key.
var _hero_target_key := ""
var _hero_target_pos := Vector2.ZERO
var _hero_target_found := false


func _init(stage: CinderWardLevel, mission: StringName) -> void:
	_stage = stage
	_mission = mission


func _ready() -> void:
	add_to_group(GROUP)
	_find_places()
	_find_solids()
	_find_doors()
	_lay_out()
	for node in _stage.find_children("*", "Node2D", true, false):
		if node is KeepsakePickup or node is ItemPickup or node is LorePickup:
			_finds.append(node)
	_load()
	here = main


func _process(_delta: float) -> void:
	here = place_at(_stage.hero.global_position)
	if StoryScene.showing:
		return  # a cutscene's camera goes to places nobody has walked to yet
	if here.look(_view()):
		_dirty = true


func _exit_tree() -> void:
	store()


func _view() -> Rect2:
	var screen := _stage.get_viewport_rect().size
	return Rect2(_stage.camera.get_screen_center_position() - screen / 2.0, screen)


## The place a point of the stage is in.
func place_at(point: Vector2) -> WardPlace:
	for place in places:
		if place != main and place.rect.has_point(point):
			return place
	return main


func place(key: String) -> WardPlace:
	for p in places:
		if p.key == key:
			return p
	return null


## How many places have been found.
func found() -> int:
	return places.filter(func(p: WardPlace) -> bool: return p.visited()).size()


func hero_at() -> Vector2:
	return here.to_map(_stage.hero.global_position)


func hero_world_pos() -> Vector2:
	return _stage.hero.global_position if is_instance_valid(_stage) and is_instance_valid(_stage.hero) else Vector2.ZERO


func mission_id() -> StringName:
	return _mission


## Live wayfinding target for the active or waiting character quest in this ward,
## or {} when none applies. Routes through the door graph when the objective
## sits in another area of the ward.
func hero_quest_target() -> Dictionary:
	if _mission == &"" or here == null or not is_instance_valid(_stage):
		return {}
	var entry := HeroQuestTracker.entry_for(_mission)
	if entry.is_empty():
		return {}
	var quest: QuestData = entry.quest
	var started: bool = entry.started
	var target_pos := _resolve_hero_quest_pos(quest, started)
	if not _hero_target_found:
		return {}
	var target_place := place_at(target_pos)
	var via_door: BuildingDoor = null
	var door_label := ""
	var next_pos := target_pos
	if target_place != here:
		via_door = _next_door_to(here, target_place)
		if via_door == null:
			return {}
		next_pos = via_door.global_position
		door_label = via_door.label
		if door_label == "":
			var next_place := _door_dest_place(via_door)
			door_label = next_place.title if next_place else ""
	return {
		"quest": quest,
		"hero_name": entry.hero_name,
		"accent": entry.accent,
		"started": started,
		"target_place": target_place,
		"target_pos": target_pos,
		"next_place": here,
		"next_pos": next_pos,
		"map_pos": here.to_map(next_pos),
		"via_door": via_door,
		"door_label": door_label,
	}


func _resolve_hero_quest_pos(quest: QuestData, started: bool) -> Vector2:
	var need_mark: StringName = &""
	if started and not Party.quest_ready(quest.id):
		var step := Party.current_step(quest)
		if step:
			for m: StringName in step.needs:
				if not Party.has_mark(m):
					need_mark = m
					break
	var key := "%s|%d|%s" % [String(quest.id), 1 if started else 0, String(need_mark)]
	if key == _hero_target_key and _hero_target_found:
		return _hero_target_pos
	_hero_target_key = key
	_hero_target_found = false
	if need_mark == &"":
		for giver: QuestGiver in get_tree().get_nodes_in_group(&"quest_giver"):
			if giver.quest_id == quest.id:
				_hero_target_pos = giver.global_position
				_hero_target_found = true
				return _hero_target_pos
		return Vector2.ZERO
	var found := _find_mark_pos(need_mark)
	if found.size() == 1:
		_hero_target_pos = found[0]
		_hero_target_found = true
		return _hero_target_pos
	return Vector2.ZERO


func _find_mark_pos(mark: StringName) -> Array[Vector2]:
	var mark_str := String(mark)
	var fallback: Array[Vector2] = []
	for node in _stage.find_children("*", "Node2D", true, false):
		if node is StageBoss:
			var boss := node as StageBoss
			var boss_mark: Variant = boss.get(&"mark_id")
			if boss_mark is StringName and boss_mark == mark:
				return [Vector2(boss.trigger_x, boss.floor_y)]
		elif node is StoryScene:
			var scene := node as StoryScene
			if scene.mark_id == mark or _lines_set_mark(scene.lines, mark_str):
				return [scene.global_position]
		elif fallback.is_empty():
			var prop: Variant = node.get(&"mark_id")
			if prop is StringName and prop == mark:
				fallback.append((node as Node2D).global_position)
	return fallback


static func _lines_set_mark(lines: PackedStringArray, mark_str: String) -> bool:
	for line: String in lines:
		if not "@mark" in line:
			continue
		var parts := line.strip_edges().split(" ", false)
		for i in parts.size() - 1:
			if parts[i] == "@mark" and parts[i + 1] == mark_str:
				return true
	return false


func _next_door_to(from: WardPlace, goal: WardPlace) -> BuildingDoor:
	var visited := {from: true}
	var queue: Array[Array] = [[from, null]]
	while not queue.is_empty():
		var item: Array = queue.pop_front()
		var cur: WardPlace = item[0]
		var first_door: BuildingDoor = item[1]
		for d in _doors:
			if d.place != cur or d.to == null or d.to == cur or not (d.node is BuildingDoor):
				continue
			if visited.has(d.to):
				continue
			var first: BuildingDoor = first_door if first_door != null else (d.node as BuildingDoor)
			if d.to == goal:
				return first
			visited[d.to] = true
			queue.append([d.to, first])
	return null


func _door_dest_place(door: BuildingDoor) -> WardPlace:
	for d in _doors:
		if d.node == door:
			return d.to
	return null


func ward_title() -> String:
	for file in ResourceLoader.list_directory(WorldMap.WARDS_DIR):
		var ward := load(WorldMap.WARDS_DIR.path_join(file)) as WardData
		if ward and ward.mission == _mission:
			return ward.title
	return Saves.title_of(_mission) if _mission != &"" else String(_stage.name)


## The named stretches of the main route that have been seen: {text, at}.
func zone_names() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var zones: Array = _stage.layout.get("zones", [])
	for i in zones.size():
		if String(zones[i].get("name", "")) == "":
			continue
		var from := float(zones[i]["x"])
		var to := float(zones[i + 1]["x"]) if i + 1 < zones.size() else main.rect.end.x
		var top := INF
		for cell in main.seen:
			var box := main.cell_rect(cell)
			if box.get_center().x >= from and box.get_center().x < to:
				top = minf(top, box.position.y)
		if top < INF:
			out.append({"text": zones[i]["name"], "at": main.to_map(Vector2(maxf(from, main.rect.position.x), top))})
	return out


## Ways between two places that have both been seen: [from, to] on the map.
func links() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var drawn := {}
	for d in _doors:
		if d.to == null or d.to == d.place or not d.to.visited() or not _known.has(_path(d.node)) or drawn.has(d.dest):
			continue
		drawn[d.node] = true
		out.append(PackedVector2Array([d.place.to_map(d.node.global_position), d.to.to_map(d.dest.global_position)]))
	return out


## Everything to mark: {kind: Mark, at, place, color, text}.
func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in _doors:
		if not _known.has(_path(d.node)):
			continue
		if d.node is WardDoor:
			var way := d.node as WardDoor
			out.append(_mark(Mark.EXIT if way.open() else Mark.EXIT_SHUT, way, d.place, way.accent, way.sign))
			continue
		var door := d.node as BuildingDoor
		var kind := Mark.DOOR
		if door.bolted() or door.locked():
			kind = Mark.DOOR_SHUT
		elif d.to and not d.to.visited():
			kind = Mark.DOOR_NEW
		out.append(_mark(kind, door, d.place, door.accent))
	for node: Node2D in _finds:
		if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.visible:
			continue
		if node is LorePickup and Party.lore_found.has((node as LorePickup).lore_id):
			continue
		_add_if_seen(out, Mark.FIND, node, Color(0.55, 0.95, 1.0))
	for giver: QuestGiver in get_tree().get_nodes_in_group(&"quest_giver"):
		if Party.get_quest(giver.quest_id) == null or Party.quests_done.has(giver.quest_id) or not giver.present() or not giver.usable():
			continue
		var ready_now := Party.quests_active.has(giver.quest_id) and Party.quest_ready(giver.quest_id)
		_add_if_seen(out, Mark.QUEST_READY if ready_now else Mark.QUEST, giver, QuestLog.GOLD)
	for node in get_tree().get_nodes_in_group(LOCKED_GROUP):
		if node is Node2D and not (node.has_method(&"map_open") and node.call(&"map_open")):
			_add_if_seen(out, Mark.LOCKED, node, Color(0.8, 0.7, 1.0))
	_add_if_seen(out, Mark.RELAY, _stage.get_node(^"Relay") as Node2D, Color(1.0, 0.6, 0.26))
	var hq := hero_quest_target()
	if not hq.is_empty():
		var hq_label: String = hq.door_label if hq.via_door != null else hq.hero_name
		out.append({"kind": Mark.HERO_QUEST, "at": hq.map_pos, "place": hq.next_place, "color": hq.accent, "text": hq_label})
		if hq.via_door != null and (hq.target_place as WardPlace).visited():
			out.append({"kind": Mark.HERO_QUEST, "at": (hq.target_place as WardPlace).to_map(hq.target_pos), "place": hq.target_place, "color": hq.accent, "text": hq.hero_name})
	return out


func _add_if_seen(out: Array[Dictionary], kind: Mark, node: Node2D, color: Color) -> void:
	var where := place_at(node.global_position)
	if where.has_seen(node.global_position + Vector2(0, -8)):  # not the cell under the floor
		out.append(_mark(kind, node, where, color))


func _mark(kind: Mark, node: Node2D, where: WardPlace, color: Color, text := "") -> Dictionary:
	return {"kind": kind, "at": where.to_map(node.global_position), "place": where, "color": color, "text": text}


# ------------------------------------------------------------ reading the stage

func _add_place(key: String, title: String, rect: Rect2, anchor: Vector2) -> WardPlace:
	var p := WardPlace.new()
	p.key = key
	p.title = title
	p.rect = rect
	p.anchor = anchor
	p.at = rect.position
	places.append(p)
	return p


func _find_places() -> void:
	var b: Dictionary = _stage.layout["bounds"]
	var from := Vector2(b["left"], b["top"])
	main = _add_place(MAIN, "", Rect2(from, Vector2(b["right"], b["bottom"]) - from), Vector2.ZERO)
	for area: SideArea in get_tree().get_nodes_in_group(&"side_area"):
		if not area.on_map:
			continue
		_add_place(_path(area), area.title, area.rect(), area.global_position)
	# Rooms inside the main route's buildings have their own camera box.
	for door: BuildingDoor in get_tree().get_nodes_in_group(&"cinder_door"):
		var room := door.interior_bounds
		if not room.has_area() or places.any(func(p: WardPlace) -> bool: return p.rect == room):
			continue
		var outside := door.target_door()
		_add_place(_path(door), outside.label if outside else door.label, room, room.position)


func _find_solids() -> void:
	var levels: Array[Node] = [_stage.get_node(^"Level")]
	for district: SideDistrict in get_tree().get_nodes_in_group(&"side_district"):
		levels.append(district.get_node(^"Level"))
	for level in levels:
		for node in level.get_children():
			var block := node as SolidBlock
			if block == null or block.live:
				continue
			var boxes: Array[Rect2] = [Rect2(block.global_position, block.size)]
			if block is StairBlock:
				boxes = (block as StairBlock).slices()
			for box in boxes:
				for p in places:
					if p.rect.intersects(box):
						(p.ledges if block.one_way else p.solids).append(box)


func _find_doors() -> void:
	var nodes := get_tree().get_nodes_in_group(&"cinder_door") + get_tree().get_nodes_in_group(&"ward_door")
	for node: Area2D in nodes:
		var dest: BuildingDoor = (node as BuildingDoor).target_door() if node is BuildingDoor else null
		_doors.append({"node": node, "place": place_at(node.global_position), "dest": dest,
			"to": place_at(dest.global_position) if dest else null})
		node.body_entered.connect(func(body: Node) -> void:
			if body == _stage.hero and node.visible:
				_known[_path(node)] = true
				_dirty = true)


func _path(node: Node) -> String:
	return str(_stage.get_path_to(node))


## Gives each place its spot on the map, working outwards from the main route.
func _lay_out() -> void:
	# The open sky over the rooftops would only push things apart.
	var top := main.rect.end.y
	for box: Rect2 in main.solids + main.ledges:
		var indoors := places.any(func(p: WardPlace) -> bool: return p != main and p.rect.intersects(box))
		if box.size.x > box.size.y and not indoors:
			top = minf(top, box.position.y)
	top = maxf(top - 240.0, main.rect.position.y)
	var taken: Array[Rect2] = [Rect2(main.rect.position.x, top, main.rect.size.x, main.rect.end.y - top)]
	var above := {main: false}
	var queue: Array[WardPlace] = [main]
	while not queue.is_empty():
		var from: WardPlace = queue.pop_front()
		for d in _doors:
			if d.place != from or d.to == null or above.has(d.to):
				continue
			var to: WardPlace = d.to
			var up: bool = _goes_up(d) if from == main else above[from]
			above[to] = up
			queue.append(to)
			var spot: Vector2 = from.to_map(d.node.global_position) - (d.dest.global_position - to.rect.position)
			_settle(to, spot.x, up, taken)
	for p in places:  # nothing leads there: at the end, below
		if not above.has(p):
			_settle(p, main.rect.position.x, false, taken)


## Whether a door off the main route leads to somewhere higher: it's up on the
## roofs, or it comes in near the bottom of somewhere tall.
func _goes_up(d: Dictionary) -> bool:
	var to: WardPlace = d.to
	var depth: float = (d.dest.global_position.y - to.rect.position.y) / to.rect.size.y
	return main.rect.encloses(to.rect) or d.node.global_position.y < -400.0 or (to.rect.size.y > 1000.0 and depth > 0.5)


func _settle(p: WardPlace, x: float, up: bool, taken: Array[Rect2]) -> void:
	var y := taken[0].position.y - NAME_ROOM - p.rect.size.y if up else taken[0].end.y + NAME_ROOM
	var spot := Vector2(x, y).snappedf(40.0)
	while taken.any(func(t: Rect2) -> bool: return t.intersects(_with_room(Rect2(spot, p.rect.size)))):
		spot.y += -40.0 if up else 40.0
	p.at = spot
	taken.append(Rect2(spot, p.rect.size))


func _with_room(box: Rect2) -> Rect2:
	return box.grow_individual(GAP.x, NAME_ROOM - 1.0, GAP.x, NAME_ROOM - 1.0)


# --------------------------------------------------------------------- keeping

func _load() -> void:
	var kept: Variant = Party.explored.get(String(_mission))
	if not kept is Dictionary:
		return
	var seen: Variant = kept.get("seen")
	if seen is Dictionary:
		for p in places:
			p.unpack(str(seen.get(p.key, "")))
	var doors: Variant = kept.get("doors")
	if doors is Array:
		for path: Variant in doors:
			_known[str(path)] = true


## Hands what's been explored to Party, which the save keeps. The stage calls it
## just before each save, and it happens on the way out.
func store() -> void:
	if not _dirty or _mission == &"":
		return
	_dirty = false
	var seen := {}
	for p in places:
		if p.visited():
			seen[p.key] = p.pack()
	Party.explored[String(_mission)] = {"seen": seen, "doors": _known.keys()}
