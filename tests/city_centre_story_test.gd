extends Node
## Headless test of what happens in the City Centre: Chiyo's quest from the
## crossing to bed twelve, the other side quests, the arcade and Ward Zero
## fights, Director Shirane, the broadcast and the end of the mission.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/city_centre_story_test.tscn

var failures: Array[String] = []
var level: CityCentreLevel
var hero: HeroController
var input := ScriptedInput.new()


func _ready() -> void:
	StoryScene.openings = false
	Party.join(&"sakura")
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func keep_safe() -> void:
	Party.restore_hp()
	hero.hp = Party.get_hp(hero.hero.id)
	hero._invulnerable = 5.0


## Wait until cond() is true, keeping the hero alive. False after `limit` frames.
func until(cond: Callable, limit: int) -> bool:
	for i in limit:
		keep_safe()
		await get_tree().physics_frame
		if cond.call():
			return true
	return false


func hit(damage: int, breaks := false) -> HitInfo:
	var h := HitInfo.new()
	h.damage = damage
	h.facing = 1
	h.knockback = Vector2(80, -40)
	h.hitstun = 0.3
	h.breaks_aegis = breaks
	h.source = hero
	return h


func stand_at(at: Vector2) -> void:
	hero.global_position = at
	hero.velocity = Vector2.ZERO
	await frames(10)


func area(id: String) -> SideDistrict:
	return level.get_node("Areas/" + id)


func use(where: Node, what: String) -> void:
	StoryCaption.hush(get_tree())
	where.get_node("Stage/Quests/" + what).use()


func _run() -> void:
	Party.reset()
	level = load("res://scenes/levels/city_centre.tscn").instantiate()
	add_child(level)
	hero = level.hero
	hero.input = input
	await frames(10)
	print("City Centre story test")
	check(level.get_node("People").get_child_count() >= 5, "there are people on the crossing")
	check(get_tree().get_nodes_in_group(Crowd.GROUP).size() >= 1, "and a crowd")
	await _chiyo()
	await _side_quests()
	await _fights()
	await _broadcast()
	level.free()
	await _second_visit()
	await _saved_halfway()
	await _cannot_miss_her()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	Music.stop(0.0)
	await frames(5)
	get_tree().quit(1 if failures.size() else 0)


func _chiyo() -> void:
	print("Walk Me to the Door")
	var walk: ChiyoWalk = level.get_node("Stage/Quests/Chiyo")
	var ticket: BenchTicket = level.get_node("Stage/Quests/BenchTicket")
	var memory: ChiyoMemory = level.get_node("Stage/Quests/ChiyoMemory")
	var service: BuildingDoor = level.get_node("Stage/Doors/ServiceDoor")
	var recovery := area("Recovery")
	var bed: ChiyoGoodbye = recovery.get_node("Stage/Quests/Bed12")
	var card: QuestGiver = recovery.get_node("Stage/Quests/NameCard")
	var cord: KeepsakePickup = area("Backstreets").get_node("Stage/Keepsakes/Cord")
	check(not memory.usable() and not ticket.usable() and not bed.usable(), "nothing on the bench or in bed twelve before she's been met")
	check(not card.usable(), "...and no name card")
	var meeting: ChiyoMeeting = level.get_node("Stage/Story/ChiyoMeets")
	check(not walk.usable() and walk.npc.sprite.visible, "she's at the crossing, with nothing to press")
	# The meeting and the walk are one cutscene, played to the end here.
	hero.global_position = Vector2(1640, 0)
	check(await until(func() -> bool: return meeting.playing, 2400), "she knows Sakura as the crew arrives, and a cutscene starts")
	var lines := {}
	var there := await until(func() -> bool:
		if StoryCaption.talking(get_tree()):
			StoryCaption.next(get_tree())
		if Party.quests_active.has(&"centre_walk_me"):
			lines["quest"] = true
		if not walk.npc.sprite.visible:
			lines["stage"] = true
		return memory.playing, 9000)
	check(there and lines.size() == 2, "Sakura walks her to the bench, her quest starts, and the memory follows")
	check(not meeting.skipped and hero.global_position.y > -4.0 and absf(hero.global_position.x - walk.bench_x) < 160.0, "...with the hero beside the bench")
	check(walk.at_bench() and not cord.visible or Party.has_mark(&"centre_chiyo_bench"), "...and Chiyo sitting on it")
	await until(func() -> bool:
		if StoryCaption.talking(get_tree()):
			StoryCaption.next(get_tree())
		return not memory.playing, 9000)
	check(Party.has_mark(&"centre_chiyo_bench") and hero.input == input and not memory.usable(), "the memory plays once and gives the hero back")
	ticket.use()
	check(not Party.has_mark(&"centre_chiyo_called") and walk.at_bench(), "without the cord she stays on the bench")
	await stand_at(cord.global_position + Vector2(-60, 0))
	check(cord.visible, "the pawnshop has the cord")
	await stand_at(cord.global_position)
	await frames(20)
	check(Party.has_mark(&"centre_mem_cord"), "...and it can be taken")
	check(not walk.at_bench(), "she's called in while you're away")
	await stand_at(Vector2(4600, 0))
	check(ticket.usable(), "her ticket is on the bench")
	ticket.use()
	check(Party.has_mark(&"centre_chiyo_called"), "...and can be picked up")
	check(bed.usable() and not card.usable(), "bed twelve can be found, before the name card")
	await bed.play(true)
	check(Party.has_mark(&"centre_chiyo_gone") and not bed.usable(), "the goodbye happens, once")
	check(card.usable(), "her name card is there")
	card.use()
	check(Party.quests_done.has(&"centre_walk_me") and Party.owned.has(&"plum_cord"), "the quest ends and Sakura keeps the cord")
	check(not service.travel(hero), "the service lift is bolted from the plaza")
	check((recovery.get_node("Stage/Doors/ServiceLift") as BuildingDoor).travel(hero), "it opens from Recovery")
	await frames(20)
	check(level.side_area == null and absf(hero.global_position.x - 5070.0) < 30.0, "...and comes out on the plaza")
	check(service.travel(hero), "from then on it works both ways")
	await frames(10)


func _side_quests() -> void:
	print("The other side quests")
	var plan := {
		&"centre_seen_them": [area("Backstreets"), "Rei", [[level, "PosterCrossing"], [area("SilverArcade"), "PosterArcade"], [area("SkylineGardens"), "PosterGardens"], [area("LastPlatform"), "PosterStation"]]],
		&"centre_unlicensed": [level, "Juno", [[level, "PowerRoofs"], [area("Backstreets"), "PowerLanes"], [area("SilverArcade"), "PowerArcade"]]],
		&"centre_receipts": [area("SkylineGardens"), "Arisugawa", [[area("SkylineGardens"), "PageGarden"], [level, "PageRoof"], [level, "PageZero"]]],
		&"centre_other_side": [area("LastPlatform"), "Haruto", [[area("LastPlatform"), "KnockLow"], [area("LastPlatform"), "KnockHigh"], [area("LastPlatform"), "KnockTrain"]]],
	}
	for id: StringName in plan:
		var p: Array = plan[id]
		use(p[0], p[1])
		check(Party.quests_active.has(id), "%s starts" % id)
		use(p[0], p[1])
		check(not Party.quests_done.has(id), "...and can't be handed in early")
		for part: Array in p[2]:
			use(part[0], part[1])
		use(p[0], p[1])
		check(Party.quests_done.has(id), "...and can be finished")

	# Joss: with and without the letters from the drains.
	var joss: QuestGiver = area("Recovery").get_node("Stage/Quests/Joss")
	joss.use()
	for v in ["Valve1", "Valve2", "Valve3"]:
		use(area("Recovery"), v)
	Party.mark(&"centre_mem_kin")
	Party.start_quest(&"bottle_post")
	Party.finish_quest(&"bottle_post")
	StoryCaption.hush(get_tree())
	joss.use()
	check(Party.quests_done.has(&"centre_returns_none"), "Joss Arlen can be woken")

	# The arcade: the game first, then its panel.
	var arcade := area("SilverArcade")
	use(arcade, "Miki")
	var game: AmbushArena = arcade.get_node("Stage/Ambushes/GameAmbush")
	await _ambush(game, "Outer Ward Defence")
	check(Party.has_mark(&"centre_arcade_clear"), "...which counts for Miki's quest")
	use(arcade, "Panel")
	use(arcade, "Miki")
	check(Party.quests_done.has(&"centre_continue") and Party.owned.has(&"arcade_visor"), "Miki's quest can be finished")
	await _hidden_places()
	var quests := Party.quest_count(&"city_centre")
	check(quests == Vector2i(11, 12), "every side quest but Volt's own can be finished (%d of %d)" % [quests.x, quests.y])


func _hidden_places() -> void:
	print("The hidden half of the ward")
	var station := area("Interchange")
	var market := area("NightMarket")
	var stairs: BuildingDoor = area("LastPlatform").get_node("Stage/Doors/LowerStairs")
	check(not stairs.locked(), "Haruto's key opens the stairs under the station")
	Party.quests_done.erase(&"centre_other_side")
	check(stairs.locked() and not stairs.travel(hero), "...and without it they're locked")
	Party.quests_done.append(&"centre_other_side")
	var back_way: BuildingDoor = market.get_node("Stage/Doors/FarEnd")
	check(not back_way.travel(hero), "the market's far door is bolted")
	check((station.get_node("Stage/Doors/MarketStairs") as BuildingDoor).travel(hero) and back_way.travel(hero), "...until it's opened from the station")
	await frames(20)
	check(not Party.has_mark(&"centre_interchange"), "the Interchange isn't found by its back door alone")
	await stand_at(station.to_global(Vector2(330, 0)))
	check(Party.has_mark(&"centre_interchange"), "walking into the hall finds it")

	# Nozomi and Gran only come once the train runs.
	var nozomi: QuestGiver = station.get_node("Stage/Quests/Nozomi")
	check(not nozomi.present() and not station.get_node("People/Nozomi").sprite.visible, "nobody is waiting by Line 3 yet")
	var bun: QuestSwitch = market.get_node("Stage/Quests/Bun")
	bun.use()
	check(not bun.used(), "nobody has asked for a bun yet")
	Party.mark(&"line3_power")
	await frames(5)
	check(nozomi.present() and nozomi.visible and station.get_node("People/Nozomi").sprite.visible, "Nozomi is there once Line 3 has power")
	use(station, "Nozomi")
	bun.use()
	use(area("SkylineGardens"), "GiftFlower")
	use(area("SilverArcade"), "GiftLight")
	use(station, "Nozomi")
	check(Party.quests_done.has(&"centre_who_knocks") and Party.owned.has(&"knocking_stone"), "Who Knocks can be finished")

	use(area("HiddenRooms"), "Kit")
	for part: Array in [[area("HighPlatform"), "Mast"], [market, "Relay"], [area("BuriedRiver"), "Aerial"]]:
		use(part[0], part[1])
	use(area("HiddenRooms"), "Kit")
	check(Party.quests_done.has(&"centre_dead_air"), "Dead Air can be finished")

	use(market, "BunStall")
	for e in ["Fee1", "Fee2", "Fee3"]:
		(market.get_node("Enemies/" + e) as Enemy).take_hit(hit(9999, true))
	await frames(5)
	use(market, "BunStall")
	check(Party.quests_done.has(&"centre_night_prices"), "the three collectors can be beaten for the bun stall")

	use(station, "StampDesk")
	for id: StringName in [&"centre_stamp", &"cinder_stamp", &"ward7_stamp"]:
		Party.mark(id)
	use(station, "StampDesk")
	check(not Party.quests_done.has(&"centre_all_wards"), "three stamps aren't enough")
	Party.mark(&"dock19_stamp")
	use(station, "StampDesk")
	check(Party.quests_done.has(&"centre_all_wards"), "four stamps finish the book")

	# Shopping: a price, a purchase, one of each.
	var stall: MarketStall = market.get_node("Stage/Stalls/CloakStall")
	Party.credits = 100
	stall.use()
	stall.use()
	check(not Party.owned.has(&"blackout_cloak") and Party.credits == 100, "the cloak can't be had for less than its price")
	Party.credits = 1000
	stall.use()
	check(Party.owned.has(&"blackout_cloak") and Party.credits == 1000 - stall.price and not stall.usable(), "it can be bought, once")
	var spike: MarketStall = market.get_node("Stage/Stalls/SpikeStall")
	check(not spike.open(), "the spike isn't for sale before the clinic falls")
	var tonic: MarketStall = market.get_node("Stage/Stalls/TonicStall")
	var had := Party.count_of(&"ember_tonic")
	tonic.use()
	tonic.use()
	check(Party.count_of(&"ember_tonic") == had + 1, "a tonic can be bought")
	hero.hp = 5
	Party.set_hp(&"renji", 5)
	use(station, "Bench")
	check(Party.get_hp(&"renji") == Party.max_hp_of(&"renji") and hero.hp == Party.max_hp_of(&"renji"), "sitting on the bench brings everyone back to full")
	use(station, "Map")
	check(StoryCaption.talking(get_tree()), "the line map says what's running")
	StoryCaption.hush(get_tree())


func _ambush(arena: AmbushArena, what: String) -> void:
	check(arena._has_living_enemies(), "%s has enemies" % what)
	await stand_at(arena.global_position + Vector2(20, 0))
	check(not arena.is_locked(), "%s waits" % what)
	await stand_at(arena.global_position + Vector2(arena.trigger_offset + 10.0, 0))
	check(arena.is_locked(), "%s locks" % what)
	for e in arena._enemies:
		if is_instance_valid(e):
			e.take_hit(hit(9999, true))
	check(await until(arena.is_cleared, 300), "%s opens again once it's beaten" % what)


func _fights() -> void:
	print("Ward Zero")
	level.get_node("Stage/Story").free()
	level._leave_area() if level.has_method(&"_leave_area") else null
	await _ambush(level.get_node("Stage/Ambushes/ZeroAmbush"), "the ambush in Ward Zero")
	for e in level.get_node("Enemies").get_children():
		e.free()
	var fight: ClinicDirectorFight = level.boss
	fight.introduced = true  # the entrance has its own test (boss_entrances_test)
	await stand_at(Vector2(10300, 0))
	check(fight.phase == 0, "Director Shirane waits")
	hero.global_position = Vector2(fight.trigger_x + 20.0, 0)
	await frames(4)
	var boss := fight.director
	check(fight.phase == 1 and is_instance_valid(boss) and fight.whole_lines() == 3, "the fight starts with three lines up")
	var full := boss.hp
	boss.take_hit(hit(30, true))
	boss.take_hit(hit(200))
	check(boss.aegis_up() and boss.hp == full, "while they feed her, nothing gets through")
	var moves := {}
	await until(func() -> bool:
		if boss.current_move:
			moves[boss.current_move.id] = true
		return moves.size() >= 4, 2400)
	check(moves.size() >= 4, "she mixes her moves (%s)" % ", ".join(moves.keys()))
	check(boss.global_position.x > fight.arena_left - 20.0 and boss.global_position.x < fight.arena_right + 20.0, "she stays in the arena")
	fight.couplings[0].take_hit(hit(1))
	fight.couplings[1].take_hit(hit(1))
	check(boss.fed, "two lines cut isn't enough")
	fight.couplings[2].take_hit(hit(1))
	check(not boss.fed and not boss.aegis_up() and boss.state == Enemy.State.STAGGER, "all three cut leaves her open")
	boss.take_hit(hit(20))
	check(boss.hp < full, "...and she can be hurt")
	check(await until(func() -> bool: return fight.whole_lines() == 3, 1200), "the lines are hooked up again")
	check(boss.fed and boss.aegis_up(), "...and she is safe behind them")

	# The party falls: all of it starts over.
	for h in Party.roster:
		Party.set_hp(h.id, 0)
	hero._enter(HeroController.State.DEAD)
	hero.died.emit()
	await frames(120)
	check(fight.phase == 0 and fight.couplings.is_empty() and not fight.bar.visible, "falling resets the fight")
	check(hero.global_position.x < fight.trigger_x, "the hero is back before the arena")
	keep_safe()
	hero.global_position = Vector2(fight.trigger_x + 20.0, 0)
	await frames(4)
	boss = fight.director
	check(fight.phase == 1, "the fight starts again")
	boss.hp = int(boss.max_hp * 0.5)
	check(await until(func() -> bool: return fight.phase == 2, 900), "at half health she hooks herself to the line")
	check(fight._orderlies.size() == 2 and fight.whole_lines() == 3, "two orderlies come in and the lines go back up")
	check(await until(func() -> bool: return not get_tree().get_nodes_in_group(&"strike_line").is_empty(), 400), "violet threads show where the ceiling will strike")
	for c in fight.couplings:
		c.take_hit(hit(1))
	boss.take_hit(hit(9999, true))
	check(fight.phase == 3, "beating her ends the fight")
	check(await until(func() -> bool: return fight._walls.is_empty() and not fight.bar.visible, 600), "the arena opens")
	check(is_instance_valid(boss) and boss.visible, "she is beaten, not killed")


func _broadcast() -> void:
	print("The broadcast")
	var send: CrossingBroadcast = level.get_node("Stage/Quests/Broadcast")
	check(send.usable(), "the footage can be sent")
	await send.play(true)
	check(Party.has_mark(CityCentreLevel.BROADCAST) and not send.usable(), "it goes out, once")
	check(get_tree().get_nodes_in_group(Crowd.GROUP).all(func(c: Crowd) -> bool: return c.mood == Crowd.Mood.WARY), "the crowd turns wary")
	check(level.mission_cleared and Party.cleared_missions.has(&"city_centre"), "which finishes the mission")
	check(level.find_children("*", "DemoEnd", false, false).size() == 1, "and thanks the player: see demo_end_test")
	get_tree().paused = false


## Coming back later: Chiyo is gone, and the city remembers the broadcast.
func _second_visit() -> void:
	print("Coming back")
	level = load("res://scenes/levels/city_centre.tscn").instantiate()
	add_child(level)
	hero = level.hero
	hero.input = input
	await stand_at(Vector2(1640, 0))
	var walk: ChiyoWalk = level.get_node("Stage/Quests/Chiyo")
	check(not walk.npc.sprite.visible, "Chiyo isn't there any more")
	check(not level.get_node("Stage/Quests/ChiyoMemory").usable() and not level.get_node("Stage/Quests/BenchTicket").usable(), "the bench is empty")
	check(get_tree().get_nodes_in_group(Crowd.GROUP).all(func(c: Crowd) -> bool: return c.mood == Crowd.Mood.WARY), "the crowd is still wary")
	level._on_relay_entered(hero)
	await frames(10)
	check(level.mission_cleared and "SHIRANE" in level.clear_label.text.to_upper(), "the relay shows how it went, and names her")
	level.free()


## Saving in the middle of Chiyo's quest and carrying on another day.
func _saved_halfway() -> void:
	print("Saved halfway through Chiyo's quest")
	for part: Array in [
			["at the bench", [&"centre_chiyo_walked", &"centre_chiyo_bench"], 4690.0],
			["at the bench, in an older save", [&"centre_chiyo_stop_3", &"centre_chiyo_bench"], 4690.0]]:
		Party.reset()
		Party.start_quest(&"centre_walk_me")
		for m: StringName in part[1]:
			Party.mark(m)
		var saved: Dictionary = JSON.parse_string(JSON.stringify(Party.save_state()))
		Party.reset()
		Party.load_state(saved)
		level = load("res://scenes/levels/city_centre.tscn").instantiate()
		add_child(level)
		hero = level.hero
		hero.input = input
		await frames(20)
		var walk: ChiyoWalk = level.get_node("Stage/Quests/Chiyo")
		check(Party.quests_active.has(&"centre_walk_me") and walk.npc.sprite.visible and absf(walk._x - part[2]) < 3.0, "%s: she is where you left her" % part[0])
		check(area("Backstreets").get_node("Stage/Keepsakes/Cord").visible == Party.has_mark(&"centre_chiyo_bench"), "...and the cord is only out once you've sat with her")
		level.free()


## Street, roofs or further along: whichever way the crew comes, they meet her.
## An older save from the middle of the walk gets the whole scene.
func _cannot_miss_her() -> void:
	print("Nobody can miss Chiyo")
	for at: Array in [["on the street", Vector2(1640, 0), &""], ["up on the footbridge", Vector2(3600, -262), &""],
			["further along", Vector2(3300, 0), &""], ["in an older save, on the way", Vector2(2600, 0), &"centre_chiyo_stop_1"]]:
		Party.reset()
		Party.mark(&"sakura_joined")
		if at[2] != &"":
			Party.start_quest(&"centre_walk_me")
			Party.mark(at[2])
		level = load("res://scenes/levels/city_centre.tscn").instantiate()
		add_child(level)
		hero = level.hero
		hero.input = input
		await frames(10)
		var meeting: ChiyoMeeting = level.get_node("Stage/Story/ChiyoMeets")
		var memory: ChiyoMemory = level.get_node("Stage/Quests/ChiyoMemory")
		var before := Party.has_mark(meeting.mark_id)
		hero.global_position = at[1]
		check(not before and await until(func() -> bool: return meeting.playing, 2400), "%s: the scene starts" % at[0])
		meeting.skipped = true
		check(await until(func() -> bool: return memory.playing, 600), "...skipping it leads to the memory")
		memory._skip = true
		await until(func() -> bool: return not memory.playing, 900)
		check(Party.quests_active.has(&"centre_walk_me") and Party.has_mark(&"centre_chiyo_bench") and hero.input == input and hero.is_on_floor(), "...the quest is on and the hero is free")
		level.free()
