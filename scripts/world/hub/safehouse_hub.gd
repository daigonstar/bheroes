class_name SafehouseHub
extends Node2D
## The crew's bunker under Cinder-Ward, with Subaru's noodle shop in it: the
## first hub. Rest, buy supplies, pick a ward on the city
## map, talk to people. Laid out by
## hand in the scene like Cinder Ward (docs/dev/hub.md):
##   Level/     SolidBlock nodes: floors, loft, stairs
##   Stage/     camera bounds, zone names and music
##   Stations/  HubStation nodes: things to use
##   People/    HubNpc nodes
##   Secrets/   SecretCover nodes
##   Props/     HubProp nodes: small 2D things standing in the rooms
##   Decor/     your own 2D sprites
## Saving the scene writes levels/hub_safehouse/layout.json, which
## tools/blender/build_hub.py builds the 3D rooms from. 40 pixels = 1 metre.

const CAMERA_DISTANCE := 12.0
const RIM := Color(1.0, 0.8, 0.58, 0.55)
## Tracks the jukebox can play, unlocked as each ward or boss is cleared.
const JUKEBOX_TRACKS: Array[Dictionary] = [
	{"id": &"hub", "title": "Bunker (Default)", "after": &""},
	{"id": &"title_theme", "title": "Beacon Heroes", "after": &""},
	{"id": &"cinder_street", "title": "Cinder-Ward Streets", "after": &"cinder_ward"},
	{"id": &"cinder_dojo", "title": "Old Dojo", "after": &"cinder_ward"},
	{"id": &"boss_escort", "title": "Embers of Cinder Ward", "after": &"cinder_ward"},
	{"id": &"boss_dredger", "title": "Wake the Drowned", "after": &"dredger_beaten"},
	{"id": &"boss_shepherd", "title": "Twenty-Six on the Stair", "after": &"gate_shepherd"},
	{"id": &"ward7_street", "title": "Ward-7 Backways", "after": &"ward7"},
	{"id": &"boss_relay_captain", "title": "Blossoms in the Ash", "after": &"ward7"},
	{"id": &"boss_tailor", "title": "Thirty-Two", "after": &"tw_tailor"},
	{"id": &"boss_suzu", "title": "Two Winters", "after": &"tw_tailor"},
	{"id": &"boss_tam", "title": "Once More, From the Bow", "after": &"tw_done"},
	{"id": &"metro_concourse", "title": "Flooded Concourse", "after": &"flooded_metro"},
	{"id": &"boss_glass_choir", "title": "Keep the Shell", "after": &"flooded_metro"},
	{"id": &"dock19_quay", "title": "Dock 19 Quay", "after": &"dock19"},
	{"id": &"boss_ignis", "title": "Old Fire, Same Scars", "after": &"dock19"},
	{"id": &"centre_night_market", "title": "Night Market", "after": &"city_centre"},
	{"id": &"centre_chiyo", "title": "Chiyo's Theme", "after": &"city_centre"},
	{"id": &"boss_clinic_director", "title": "Do No Harm", "after": &"city_centre"},
	{"id": &"boss_ten", "title": "Good Morning, Ten", "after": &"gn_ten"},
]

@export_file("*.json") var layout_path := "res://levels/hub_safehouse/layout.json"
@export_file("*.py") var blender_script := "res://tools/blender/build_hub.py"
@export var px_per_metre := 40.0
## Waypoints for the internal switchback stairwell connecting ground floor (Operations)
## and 1st floor (Living Quarters), so NPCs can transition smoothly between floors.
@export var stairs_bottom := Vector2(1120.0, 0.0)
@export var stairs_mid := Vector2(960.0, -96.0)
@export var stairs_top := Vector2(1120.0, -192.0)

var layout: Dictionary
## The station the hero can use right now, or null.
var station: HubStation
## Track picked on the jukebox, or empty for the bunker's own music.
var jukebox_track: StringName = &""

var _zones: Array = []
var _zone_index := -1
var _toast := 0.0
var _ambient_target := Color.WHITE
var _busy := false
var _speaker: HubNpc
## The seat Renji is on, or null.
var seat: HubStation
## Renji while he's sitting: in among the furniture, like everybody else.
var sitter: HubNpc
## A bowl bought from Subaru, to be eaten at the bar.
var _hungry := false
## At home the player is always Renji. This is who was leading outside.
var _led_before: HeroData
var _blocks: Array[SolidBlock] = []

@onready var hero: HeroController = $Hero
@onready var camera: GameCamera = $Camera
@onready var camera_3d: Camera3D = $Set3D/Camera3D
@onready var panel: HubPanel = $UI/HubPanel
@onready var world_map: WorldMap = $UI/WorldMap
@onready var weapon_bench: WeaponBench = $UI/WeaponBench
@onready var equip_menu: Control = $UI/EquipMenu
@onready var zone_title: Label = $UI/ZoneTitle
@onready var zone_sub: Label = $UI/ZoneSub
@onready var ambient: CanvasModulate = $Ambient
@onready var fade: ColorRect = $Fade/Black


func _ready() -> void:
	$Set3D.add_to_group(&"set_3d")
	_led_before = Party.lead
	Party.lead_with(&"renji")
	add_to_group(Saves.PLACE_GROUP)
	Saves.take_place(Saves.HUB)
	layout = StageLayout.collect(self, px_per_metre)
	_zones = _collect_zones()
	for block in $Level.get_children():
		if block is SolidBlock:
			block.visible = false
			_blocks.append(block)
	_setup_camera()
	_setup_lights()
	_setup_rain()
	for s: HubStation in $Stations.get_children():
		s.catch_up()
	($IgnisVisits as HubVisit).decide()
	for npc: HubNpc in $People.get_children():
		npc.build($Set3D)
	for prop: HubProp in $Props.get_children():
		prop.build($Set3D)
	var hub_sheet := SpriteSheet.load_sheet("res://assets/npcs/renji_hub/anims.json")
	if hub_sheet:
		# Without these two he can't grab a ledge, and misses the way into the crawlspace.
		hub_sheet.fill_from(SpriteSheet.load_sheet("res://assets/heroes/renji/anims.json"), [&"ledge_grab", &"climb_up"])
		hub_sheet.apply_to(hero.sprite)
	if hero.sprite.material is ShaderMaterial:
		(hero.sprite.material as ShaderMaterial).set_shader_parameter(&"rim_color", RIM)
	hero.sprite.process_mode = Node.PROCESS_MODE_ALWAYS  # he moves while a talk box pauses the game
	panel.page_turned.connect(_on_page_turned)
	panel.closed.connect(_on_panel_closed)
	world_map.closed.connect(_on_panel_closed)
	weapon_bench.closed.connect(_on_panel_closed)
	world_map.ward_chosen.connect(_on_ward_chosen)
	if equip_menu.has_signal(&"opened"):
		equip_menu.opened.connect(_learn.bind("hub_crew"))
	zone_title.modulate.a = 0.0
	zone_sub.modulate.a = 0.0
	_update_zone()
	ambient.color = _ambient_target
	fade.modulate.a = 1.0
	create_tween().tween_property(fade, ^"modulate:a", 0.0, 0.5)


## Out of the door: whoever was leading leads again.
func _exit_tree() -> void:
	if _led_before:
		Party.lead_with(_led_before.id)


func _process(delta: float) -> void:
	_sync_3d_camera()
	_update_zone()
	ambient.color = ambient.color.lerp(_ambient_target, minf(1.0, delta * 3.0))
	var watching := in_scene()
	if not watching:
		_toast = maxf(_toast - delta, 0.0)
	var a := 0.0 if watching else clampf(minf(_toast, 3.2 - _toast) * 2.0, 0.0, 1.0)
	zone_title.modulate.a = a
	zone_sub.modulate.a = a
	var at := hero.global_position / px_per_metre
	for door: HubDoor in $Set3D/Doors.get_children():
		door.update(Vector2(at.x, -at.y), delta)
	for cover: SecretCover in $Secrets.get_children():
		cover.update(hero.global_position + Vector2(0, -20), delta)
		for s: HubStation in $Stations.get_children():
			if cover.hides(s.global_position + Vector2(0, -20)):
				s.modulate.a = 1.0 - cover.modulate.a  # no lights giving the secret away
	_find_station()
	if seat and not _busy and not get_tree().paused and _wants_up():
		stand_up()
	if station and not panel.is_open and not weapon_bench.is_open and Input.is_action_just_pressed(&"move_up"):
		use(station)
	elif Input.is_action_just_pressed(&"map") and not _busy and not get_tree().paused:
		open_map()  # the same button as the ward map in a stage


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_hitboxes"):
		Combat.debug_draw = not Combat.debug_draw
		for block in _blocks:
			block.visible = Combat.debug_draw
			block.modulate.a = 0.45


## Nothing else is going on: no talk box, map, cutscene or way out.
func is_free() -> bool:
	return not _busy and not panel.is_open and not world_map.is_open and not weapon_bench.is_open and not in_scene()


## A cutscene is on.
func in_scene() -> bool:
	return $Scenes.get_children().any(func(s: HubScene) -> bool: return s.playing)


## Waypoint path from `from` to `to`, routing through the stairwell whenever
## the two points are on different floors.
func route_between(from: Vector2, to: Vector2) -> Array[Vector2]:
	if is_equal_approx(from.y, to.y):
		return [to]
	var way: Array[Vector2] = [stairs_bottom, stairs_mid, stairs_top]
	# Part of the way up already? Then only what's left of the stairs.
	if to.y < from.y:
		way = way.filter(func(p: Vector2) -> bool: return p.y < from.y or is_equal_approx(from.y, stairs_bottom.y))
	else:
		way = way.filter(func(p: Vector2) -> bool: return p.y > from.y or is_equal_approx(from.y, stairs_top.y))
		way.reverse()
	way.append(to)
	return way


## The nearest station the hero is standing in, if they're free to use it.
func _find_station() -> void:
	var best: HubStation = null
	var stairwell := get_node_or_null(^"Stairwell") as HubStairwell
	var on_stairs := stairwell != null and stairwell.climbing
	if not on_stairs and hero.state == HeroController.State.MOVE and hero.is_on_floor() and is_free():
		for s: HubStation in $Stations.get_children():
			if s != seat and s.usable() and (s.overlaps_body(hero) or _beside(s)) and (best == null or \
					s.global_position.distance_squared_to(hero.global_position) < best.global_position.distance_squared_to(hero.global_position)):
				best = s
	station = best
	for s: HubStation in $Stations.get_children():
		s.active = s == best


## Sitting down, he can talk to whoever is on the next seat.
func _beside(s: HubStation) -> bool:
	return seat != null and s.speaker != ^"" and s.global_position.distance_to(seat.global_position) < 50.0


# ------------------------------------------------------------------ stations

func use(s: HubStation) -> void:
	_learn("hub_talk")
	hero.velocity.x = 0.0
	_speaker = s.get_node_or_null(s.speaker) as HubNpc
	if _speaker:
		_speaker.talk(true, hero.global_position.x)
		if seat == null and absf(_speaker.global_position.x - hero.global_position.x) > 6.0:
			hero.facing = -1 if _speaker.global_position.x < hero.global_position.x else 1
			hero.sprite.flip_h = hero.facing < 0
		if _speaker.sheet_id == &"stray_cat" and hero.has_anim(&"pet_cat"):
			var dir := -1 if _speaker.global_position.x < hero.global_position.x else 1
			hero.facing = dir
			hero.global_position.x = _speaker.global_position.x - dir * 18.0
			hero.play_action(&"pet_cat")
	elif seat == null:
		_handle(s)
	match s.action:
		HubStation.Action.SIT:
			sit_down(s)
		HubStation.Action.TALK:
			_talk_at(s)
		HubStation.Action.SHOP:
			_say_then(s.words(), open_shop)
		HubStation.Action.MAP:
			_say_then(s.words(), open_map)
		HubStation.Action.REST:
			rest()
		HubStation.Action.TRAVEL:
			travel(s.scene)
		HubStation.Action.SAVE:
			save_game()
		HubStation.Action.JUKEBOX:
			open_jukebox()
		HubStation.Action.SOAK:
			_say_then(s.words(), soak)
		HubStation.Action.BOARD:
			open_board()
		HubStation.Action.COURIER:
			open_courier(s)
		HubStation.Action.BENCH:
			open_bench()


## Renji reaches for the thing he's using, or turns to look at it.
func _handle(s: HubStation) -> void:
	var anim := s.hero_anim
	if anim == &"":
		match s.action:
			HubStation.Action.JUKEBOX, HubStation.Action.SAVE, HubStation.Action.MAP:
				anim = &"interact"
			HubStation.Action.BOARD, HubStation.Action.TALK:
				anim = &"back"
	if hero.has_anim(anim):
		hero.sprite.speed_scale = 1.0
		hero.sprite.play(anim)


## Whose line it is: they speak, and the other one listens.
func _on_page_turned(who: String) -> void:
	if _speaker == null or _speaker.sheet_id == &"stray_cat":
		return
	var mine := who.to_lower() == "renji"
	_speaker.listen(mine)
	if seat == null:
		hero.sprite.speed_scale = 1.0
		hero.sprite.play(&"talk_stand" if mine else &"idle")
	else:
		sitter.speak(mine)


# ------------------------------------------------------------------ sitting down

## Renji walks over to a seat and sits until a direction, jump or dodge is pressed.
func sit_down(s: HubStation) -> void:
	if _busy or seat:
		return
	_busy = true
	hero.velocity = Vector2.ZERO
	hero.set_physics_process(false)
	var to := s.global_position.x
	var from := hero.global_position.x
	if absf(to - from) > 2.0:
		hero.sprite.flip_h = to < from
		hero.sprite.play(&"run")
		SpriteSheet.keep_step(hero.sprite, 110.0)
		var t := create_tween()
		t.tween_property(hero, ^"global_position:x", to, absf(to - from) / 110.0)
		await t.finished
	seat = s
	hero.facing = -1 if s.seat_faces_left else 1
	sitter = HubNpc.new()
	sitter.sheet_id = &"renji_hub"
	sitter.depth = s.seat_depth
	sitter.lift = s.seat_lift
	sitter.flip = s.seat_faces_left
	sitter.anim = &"eat" if _hungry else &"listen_sit"
	sitter.routine = [] if _hungry else s.seat_routine
	sitter.position = Vector2(to, s.global_position.y)
	add_child(sitter)
	sitter.build($Set3D)
	hero.visible = false
	_hungry = false
	_busy = false


func stand_up() -> void:
	if seat == null:
		return
	sitter.sprite.queue_free()
	sitter.queue_free()
	sitter = null
	seat = null
	hero.visible = true
	hero.set_physics_process(true)


func _wants_up() -> bool:
	return absf(hero.input.move_axis()) > 0.5 or hero.input.is_held(&"jump") or hero.input.is_held(&"move_down")


## Where a save made in here puts the player back.
func save_place() -> Dictionary:
	return {"place": Saves.HUB}


## The terminal. The game saves by itself; this is for peace of mind.
func save_game() -> void:
	_learn("hub_save")
	_open_panel()
	if Saves.slot == 0:
		panel.talk(["No slot is open, so nothing was saved. Start from the title screen to play with saving."], Callable(), "Terminal")
	elif Saves.save_now():
		Sfx.play(&"pickup")
		panel.talk(["Progress saved in slot %d." % Saves.slot], Callable(), "Terminal")
	else:
		panel.talk(["Couldn't write the save. Check that the disk isn't full, then try again."], Callable(), "Terminal")


## Talk, then whatever comes with it: a gift, or something to read.
func _talk_at(s: HubStation) -> void:
	_open_panel()
	var lines := s.words()
	if s.gift_ready():
		lines = s.gift_lines
		Party.give(s.gift_item)
		Sfx.play(&"pickup")
	elif s.gift_item != &"" and Party.owned.has(s.gift_item):
		lines = s.done_lines
	var entry := Party.get_lore(s.lore_id)
	if entry == null:
		panel.talk(lines)
	elif lines.is_empty():
		_read(entry)
	else:
		panel.talk(lines, _read.bind(entry))


func _read(entry: LoreData) -> void:
	_learn("hub_lore")
	Party.discover_lore(entry.id)
	panel.talk(HubPanel.split_pages(entry.body), Callable(), entry.title)


## Records a bunker tutorial lesson if Stage/Lessons is present and active.
func _learn(what: String) -> void:
	var guide := get_node_or_null(^"Stage/Lessons") as LessonGuide
	if guide:
		guide.learn(what)


## The pause menu would open on the same Esc / Start press that closes the
## panel, so it sleeps until the panel is gone.
func _open_panel() -> void:
	equip_menu.process_mode = Node.PROCESS_MODE_DISABLED


func _on_panel_closed() -> void:
	equip_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	if _speaker:
		_speaker.talk(false)
		_speaker = null
	if _hungry and seat:
		_hungry = false
		sitter.new_routine([])
		sitter.anim = &"eat"
	elif _hungry and ($Stations/BarStool as HubStation).usable():
		sit_down($Stations/BarStool as HubStation)


func _say_then(lines: PackedStringArray, then: Callable) -> void:
	_open_panel()
	if lines.is_empty():
		then.call()
	else:
		panel.talk(lines, then)


func open_shop() -> void:
	_learn("hub_shop")
	_open_panel()
	panel.pick("Noodles and sundries", _shop_rows, true, ["ITEMS", "NOODLES", "GEAR"])


func _shop_rows(tab := 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if tab == 0:
		var ids := Party.consumables.keys()
		ids.sort_custom(func(a: StringName, b: StringName) -> bool:
			return Party.get_consumable(a).price < Party.get_consumable(b).price)
		for id: StringName in ids:
			var item := Party.get_consumable(id)
			var full := Party.count_of(id) >= item.max_stack
			var poor := Party.credits < item.price
			out.append({"text": "%s  x%d" % [item.display_name, Party.count_of(id)], "note": item.effect_line(),
				"right": "FULL" if full else "%d cr" % item.price, "icon": id, "enabled": not full and not poor,
				"why": "You can't carry any more." if full else "Not enough credits. You have %d." % Party.credits,
				"action": buy.bind(id)})
	elif tab == 1:
		for meal_id: StringName in Party.MEAL_ORDER:
			var meal: Dictionary = Party.MEALS[meal_id]
			var price: int = meal["price"]
			var active := Party.meal_buff == meal_id
			var poor := Party.credits < price
			out.append({"text": meal["name"], "note": meal["note"],
				"right": "ACTIVE" if active else "%d cr" % price, "enabled": not active and not poor,
				"why": "Already had a bowl of that." if active else "Not enough credits. You have %d." % Party.credits,
				"action": buy_meal.bind(meal_id)})
	else:
		for gear: EquipmentData in Party.shop_gear():
			var have := Party.owned.has(gear.id)
			var poor := Party.credits < gear.shop_price
			out.append({"text": gear.display_name, "note": gear.stat_line(),
				"right": "OWNED" if have else "%d cr" % gear.shop_price, "enabled": not have and not poor,
				"why": "Already in your kit." if have else "Not enough credits. You have %d." % Party.credits,
				"action": buy_equipment.bind(gear.id)})
	return out


func buy_meal(id: StringName) -> void:
	if Party.buy_meal(id):
		($People/Subaru as HubNpc).act(&"serve")
		Sfx.play(&"heal")
		_hungry = true
		panel.notice("Hot bowl served. %d credits left." % Party.credits)


func buy_equipment(id: StringName) -> void:
	if Party.buy_equipment(id):
		($People/Subaru as HubNpc).act(&"serve")
		Sfx.play(&"pickup")
		panel.notice("Packed into your kit. %d credits left." % Party.credits)


func open_jukebox() -> void:
	_learn("hub_jukebox")
	_open_panel()
	panel.pick("Jukebox", _jukebox_rows, false)


func _jukebox_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var active := jukebox_track if jukebox_track != &"" else &"hub"
	for entry in JUKEBOX_TRACKS:
		var id: StringName = entry["id"]
		if not Party.happened(entry["after"]) or not Music.has_track(id):
			continue
		var playing := id == active
		out.append({"text": entry["title"], "note": "Now playing" if playing else "Press %s to play" % ("A" if GameFeel.using_pad else "Enter"),
			"right": "PLAYING" if playing else "", "enabled": true,
			"action": play_jukebox.bind(id, entry["title"])})
	return out


func play_jukebox(id: StringName, title: String) -> void:
	jukebox_track = &"" if id == &"hub" else id
	Music.play(id, 0.5)
	panel.notice("Playing: %s" % title)


# ------------------------------------------------------------------ courier board

func open_board() -> void:
	_learn("hub_board")
	_open_panel()
	panel.pick("Courier board", _board_rows, false, ["CONTRACTS", "READY TO TURN IN"])


func _board_rows(tab := 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if tab == 0:
		for q: QuestData in Party.board_quests():
			var done := Party.quests_done.has(q.id)
			var active := Party.quests_active.has(q.id)
			var ready := active and Party.quest_ready(q.id)
			var tag := "DONE" if done else ("READY" if ready else ("ACTIVE" if active else "NEW"))
			out.append({
				"text": q.title,
				"note": "Reward: %s" % q.reward_text(),
				"right": tag,
				"enabled": not done,
				"why": "Contract already completed and paid out.",
				"action": _inspect_contract.bind(q),
			})
	else:
		for q: QuestData in Party.ready_to_turn_in():
			out.append({
				"text": q.title,
				"note": "%s  ·  Reward: %s" % [q.place if q.place != "" else "Multi-ward", q.reward_text()],
				"right": "TURN IN",
				"action": _confirm_turn_in.bind(q, open_board),
			})
	return out


func _inspect_contract(q: QuestData) -> void:
	var body := "%s\nReward: %s" % [q.summary, q.reward_text()]
	if Party.quests_active.has(q.id):
		if Party.quest_ready(q.id):
			_confirm_turn_in(q, open_board)
		else:
			panel.talk(HubPanel.split_pages(body + " Track progress on the Quests page, then turn it in to the Courier."), open_board, q.title)
		return
	panel.confirm(q.title, body, "Yes — take this contract", "No — leave it on the board",
		func() -> void:
			Party.start_quest(q.id)
			Sfx.play(&"pickup")
			open_board()
			panel.notice("Pinned '%s'. Report to the Courier when done." % q.title),
		open_board)


func open_courier(s: HubStation) -> void:
	var ready := Party.ready_to_turn_in()
	if ready.is_empty():
		_talk_at(s)
		return
	_learn("hub_board")
	_open_panel()
	panel.pick("Courier — Turn in quests", func() -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for q: QuestData in Party.ready_to_turn_in():
			out.append({
				"text": q.title,
				"note": "Reward: %s" % q.reward_text(),
				"right": "READY",
				"action": _confirm_turn_in.bind(q, open_courier.bind(s)),
			})
		out.append({
			"text": "Just chat",
			"note": "Hear the latest from the streets.",
			"right": "",
			"action": _talk_at.bind(s),
		})
		return out, false)


func _confirm_turn_in(q: QuestData, on_back: Callable) -> void:
	var body := "%s\nReward: %s" % [q.summary, q.reward_text()]
	panel.confirm("Turn in: " + q.title, body, "Yes — turn it in", "No — keep it for now",
		func() -> void:
			if Party.finish_quest(q.id):
				Sfx.play(&"pickup")
				var payout := q.reward_text()
				panel.talk(["Courier: Right, so — '%s' is stamped, logged, and squared away! Here's your cut: %s." % [q.title, payout]],
					Callable(), "Courier")
			else:
				on_back.call(),
		on_back)


func buy(id: StringName) -> void:
	if Party.buy(id):
		($People/Subaru as HubNpc).act(&"serve")
		panel.notice("Sold. %d credits left." % Party.credits)


func open_map() -> void:
	_learn("hub_map")
	panel.visible = false  # if someone was talking first, the map takes over
	panel.is_open = false
	equip_menu.process_mode = Node.PROCESS_MODE_DISABLED
	world_map.open()


func open_bench() -> void:
	_learn("hub_bench")
	panel.visible = false
	panel.is_open = false
	_open_panel()
	weapon_bench.open()


func _on_ward_chosen(ward: WardData, heroes: Array[StringName]) -> void:
	travel(world_map.mission_of(ward).scene, heroes, world_map.start_halfway)


## Lights down, everyone healed, lights up. Resting also refreshes drop-in visits.
func rest() -> void:
	if _busy:
		return
	_learn("hub_rest")
	_busy = true
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	var t := create_tween()
	t.tween_property(fade, ^"modulate:a", 1.0, 0.5)
	t.tween_callback(func() -> void:
		Party.restore_hp()
		($IgnisVisits as HubVisit).reroll()
		Sfx.play(&"heal"))
	t.tween_interval(0.5)
	t.tween_property(fade, ^"modulate:a", 0.0, 0.6)
	t.tween_callback(func() -> void:
		hero.process_mode = Node.PROCESS_MODE_INHERIT
		_busy = false)


## A hot soak in the washroom tub: heals everyone and grants a light morale buff.
func soak() -> void:
	if _busy:
		return
	_learn("hub_soak")
	panel.visible = false
	panel.is_open = false
	get_tree().paused = false
	equip_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	_busy = true
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	var t := create_tween()
	t.tween_property(fade, ^"modulate:a", 1.0, 0.5)
	t.tween_callback(func() -> void:
		Party.soak()
		Sfx.play(&"heal"))
	t.tween_interval(0.5)
	t.tween_property(fade, ^"modulate:a", 0.0, 0.6)
	t.tween_callback(func() -> void:
		hero.process_mode = Node.PROCESS_MODE_INHERIT
		_busy = false)


## Out to a stage. `heroes` is who was picked at the map, the main one first;
## empty leaves the pair as it was. `halfway` drops the party at the ward's
## midpoint checkpoint on a returning visit.
func travel(scene: String, heroes: Array[StringName] = [], halfway := false) -> void:
	if _busy or scene == "":
		return
	_busy = true
	get_tree().paused = false
	panel.visible = false
	panel.is_open = false
	weapon_bench.visible = false
	weapon_bench.is_open = false
	world_map.hide_now()
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	var t := create_tween()
	t.tween_property(fade, ^"modulate:a", 1.0, 0.45)
	t.tween_callback(func() -> void:
		if not heroes.is_empty():  # in the dark: until now Renji is the one walking around
			_led_before = null
			Party.set_pair(heroes)
		Saves.visit(scene, halfway)
		get_tree().change_scene_to_file(scene))


# ------------------------------------------------------------------ the room

func _setup_camera() -> void:
	var b: Dictionary = layout["bounds"]
	camera.limit_left = int(b["left"])
	camera.limit_right = int(b["right"])
	camera.limit_top = int(b["top"])
	camera.limit_bottom = int(b["bottom"])
	camera.target = hero
	camera.snap_to_target()
	var half_height := get_viewport_rect().size.y * 0.5 / px_per_metre
	camera_3d.fov = rad_to_deg(2.0 * atan(half_height / CAMERA_DISTANCE))
	_sync_3d_camera()


## Same trick as Cinder Ward: the z = 0 plane lands exactly on the 2D screen.
func _sync_3d_camera() -> void:
	var c := camera.get_screen_center_position()
	camera_3d.position = Vector3(c.x / px_per_metre, -c.y / px_per_metre, CAMERA_DISTANCE)


## A 2D light for every lamp near the hero's plane, so sprites pick up the
## same colours as the walls.
func _setup_lights() -> void:
	var lights := HubLights.new()
	lights.x_end = float(layout["bounds"]["right"])
	lights.lamps = ($Set3D/Rooms as Ps1Set).lamps
	add_child(lights)
	move_child(lights, $Level.get_index())


## Rain falls down the shaft over the lift landing, nowhere else.
func _setup_rain() -> void:
	var img := Image.create(1, 7, false, Image.FORMAT_RGBA8)
	for y in 7:
		img.set_pixel(0, y, Color(0.75, 0.82, 1.0, 0.12 + 0.06 * y))
	($Rain as CPUParticles2D).texture = ImageTexture.create_from_image(img)


func _collect_zones() -> Array:
	var out: Array = []
	var parent := get_node_or_null(^"Stage/Zones")
	if parent == null:
		return layout.get("zones", [])
	for z in parent.get_children():
		if z is StageZone:
			out.append({
				"x": z.global_position.x,
				"y": z.global_position.y,
				"upper": z.global_position.y < -150.0,
				"name": z.title,
				"sub": z.subtitle,
				"rain": z.rain,
				"ambient": z.ambient.to_html(false),
				"music": String(z.music),
			})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x"]) < float(b["x"]))
	return out


func _update_zone() -> void:
	var on_upper := hero.global_position.y <= -120.0
	var index := -1
	for i in _zones.size():
		var z: Dictionary = _zones[i]
		if bool(z.get("upper", false)) != on_upper:
			continue
		if hero.global_position.x >= float(z["x"]):
			index = i
	if index < 0:
		for i in _zones.size():
			if not bool(_zones[i].get("upper", false)) and hero.global_position.x >= float(_zones[i]["x"]):
				index = i
	if index < 0 or index == _zone_index:
		return
	_zone_index = index
	var z: Dictionary = _zones[index]
	_ambient_target = Color.html(z["ambient"])
	if jukebox_track == &"":
		for i in _zones.size():
			if _zones[i]["music"] != "":
				Music.play(StringName(_zones[i]["music"]))
				break
	if z["name"] != "":
		zone_title.text = z["name"]
		zone_sub.text = z["sub"]
		_toast = 3.2
