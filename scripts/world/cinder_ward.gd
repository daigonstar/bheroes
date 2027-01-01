@tool
class_name CinderWardLevel
extends Node2D
## The script on every stage's root node. It was written for Cinder Ward (a
## 5-minute run from the noodle shop to the Beacon relay) and Ward-7 uses it too
## (scripts/world/ward7.gd extends it). Everything about the stage's shape is placed by hand in the scene
## (docs/dev/stage-editing.md):
##   Level/            SolidBlock nodes, the ground and platforms
##   Stage/            camera bounds, art zones, zone names and music, checkpoints
##   Decor/            any 2D sprites you drop in
## Places off the main route are SideDistrict scenes put inside the stage and
## reached through doors (docs/dev/side-quests.md).
## Saving the scene writes the stage's layout.json (Stage Tools
## plugin), which the Blender script builds the 3D set from, so collision and
## the 3D set line up once the set is rebuilt. 40 game pixels = 1 metre.

const CAMERA_DISTANCE := 12.0
const RIM := Color(0.54, 0.82, 1.0, 0.82)
const PLATFORM_2D := preload("res://scripts/world/platform_2d.gd")
## Horizontal / vertical jitter applied to enemies on returning visits to a cleared ward.
const RETURN_JITTER_X := 110.0
const RETURN_JITTER_Y := 24.0
const RETURN_HERO_CLEARANCE := 160.0

## Optional fixed seed for returning-visit enemy randomisation (used by tests; < 0 randomises each visit).
static var return_enemy_seed := -1

## Show the level blocks while playing (F1 toggles them too).
@export var show_collision := false
## Where saving this scene writes the layout for the Blender build.
@export_file("*.json") var layout_path := "res://levels/cinder_ward/layout.json"
## The Blender script that builds this stage's 3D set from layout_path.
@export_file("*.py") var blender_script := "res://tools/blender/build_cinder_ward.py"
@export var px_per_metre := 40.0

@export_group("Mission clear")
## Headline on the panel at the end of the stage.
@export var clear_title := "RELAY HACKED"
## What the panel calls this stage's boss.
@export var boss_label := "Archon Escort"
## How the panel says the boss was dealt with.
@export var boss_result := "down"
## Gear the boss drops, counted in "Gear found". 0 if it drops nothing.
@export var boss_drops := 1
## Where the relay sends the party once the stage is clear (the bunker by default).
@export_file("*.tscn") var next_stage := SafehouseTravel.HUB_SCENE
## The destination's name on the clear panel.
@export var next_stage_name := "the bunker"
@export_group("")

## The stage as layout.json describes it, read from the scene's nodes.
var layout: Dictionary
var spawn := Vector2.ZERO
## Last solid floor position the hero stood on, used by rooftop PitZone nodes.
var last_safe_floor := Vector2.ZERO
var mission_cleared := false
var elapsed := 0.0
var enemies_total := 0
var enemies_beaten := 0
var items_total := 0
var items_found := 0
var lore_total := 0
var _lore_ids: Array[StringName] = []
var _inside_building := false
## The side area the hero is in, or null on the main route.
var side_area: SideArea
## Where a fallen hero comes back while in a side area.
var _side_spawn := Vector2.ZERO
var _default_bounds: Dictionary = {}

## The stage's checkpoints, left to right.
var _checkpoints: Array[StageCheckpoint] = []
## The last checkpoint passed on the main route, and the door or checkpoint a
## fallen hero comes back to in a side area. Saves remember these by node path.
var _checkpoint: Node2D
var _side_checkpoint: Node2D
var _zones: Array = []
var _zone_index := -1
var _toast_time := 0.0
## Seconds since the clear panel came up, so a mashed button can't skip it.
var _clear_age := 0.0
var _blocks: Array[SolidBlock] = []
var _ambient_target := Color.WHITE
## The music the zone the hero is in asks for (the boss fight plays over it).
var zone_music: StringName = &""

@onready var hero: HeroController = $Hero
@onready var camera: GameCamera = $Camera
@onready var camera_3d: Camera3D = $Set3D/Camera3D
@onready var level_root: Node2D = $Level
@onready var rain: CPUParticles2D = $Rain/Particles
@onready var zone_title: Label = $UI/ZoneTitle
@onready var zone_sub: Label = $UI/ZoneSub
@onready var area_banner: Control = $UI/AreaBanner
@onready var clear_panel: Control = $UI/ClearPanel
@onready var clear_label: Label = $UI/ClearPanel/Text
@onready var ambient: CanvasModulate = $Ambient
## What's been explored, for the map (Tab / Select) and the minimap.
var atlas: WardAtlas
## The boss fight: the StageBoss placed directly under the stage's root.
@onready var boss: StageBoss = _find_boss()


func _ready() -> void:
	# Screen-space layers (HUD, rain) would sit over the level in the editor,
	# so they're hidden there and shown in game.
	for layer: CanvasLayer in [$UI, $Rain]:
		layer.visible = not Engine.is_editor_hint()
	if Engine.is_editor_hint():
		return
	# Attack effects put their 3D lights here (see scripts/fx/attack_fx.gd).
	$Set3D.add_to_group(&"set_3d")
	var notices := QuestNotices.new()
	add_child(notices)
	if Party.enter_mission(_mission_id()):
		notices.pair_changed()
	if get_tree().get_first_node_in_group(StoryCaption.GROUP) == null:
		$UI.add_child(StoryCaption.new())
	add_child(SafehouseTravel.new())  # once cleared, offers the way back to the hub
	layout = StageLayout.collect(self, px_per_metre)
	_find_solids()
	_setup_camera()
	for node in $Stage/Checkpoints.get_children():
		if node is StageCheckpoint:
			_checkpoints.append(node)
	_checkpoints.sort_custom(func(a: StageCheckpoint, b: StageCheckpoint) -> bool: return a.trigger_x() < b.trigger_x())
	_zones = layout.get("zones", [])
	spawn = hero.global_position
	last_safe_floor = spawn
	hero.died.connect(_on_hero_died)
	camera.target = hero
	camera.snap_to_target()
	_setup_rain()
	_build_art_zones()
	_build_platforms_2d()
	_set_rim(hero)
	for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
		_set_rim(enemy)
		if area_at(enemy.global_position):
			continue  # a side area's fights are optional: they don't count here
		enemies_total += 1
		enemy.defeated.connect(func(_e: Node) -> void: enemies_beaten += 1)
	for pickup in get_tree().get_nodes_in_group(&"cinder_item"):
		items_total += 1
	for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
		if enemy.drop_item != &"":
			items_total += 1
	Party.item_received.connect(func(_item: EquipmentData) -> void: items_found += 1)
	$Relay.body_entered.connect(_on_relay_entered)
	_setup_boss()
	_setup_ambushes()
	_setup_doors()
	_setup_lore()
	_setup_districts()
	if boss:
		items_total += boss_drops
	atlas = WardAtlas.new(self, _mission_id())
	add_child(atlas)
	add_child(WardMap.new(atlas, get_node_or_null(^"UI/EquipMenu")))
	clear_panel.visible = false
	clear_panel.draw.connect(func() -> void: UiKit.nine(clear_panel, "ui_menu", "menu_frame", Rect2(Vector2.ZERO, clear_panel.size), 16))
	zone_title.modulate.a = 0.0
	zone_sub.modulate.a = 0.0
	area_banner.modulate.a = 0.0
	add_to_group(Saves.PLACE_GROUP)
	var place := Saves.take_place(_mission_id())
	if not place.is_empty():
		_resume(place)
	if Party.cleared_missions.has(_mission_id()):
		_randomize_return_enemies()
		_announce_hero_quest(place)
	_sync_3d_camera()


## Gives story-based direction on arrival when the player brings a hero back to
## a cleared ward after hearing their bunker conversation, before the quest starts.
func _announce_hero_quest(place: Dictionary) -> void:
	if _inside_building or str(place.get("checkpoint", "")) != "" or str(place.get("arrive", "")) != "":
		return
	var ward := _mission_id()
	if ward == &"":
		return
	for hero_id: StringName in Party.pair:
		var quest := Party.known_hero_quest(hero_id, ward)
		if quest == null or Party.quests_active.has(quest.id):
			continue
		var lines := quest.arrive_halfway if place.get("halfway") == true else quest.arrive_start
		if lines.is_empty():
			continue
		_queue_arrival_chat(lines)
		return


func _queue_arrival_chat(lines: PackedStringArray) -> void:
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		return
	StoryCaption.chat(get_tree(), lines)


## Where a save made right now puts the player back (see Saves). Once the
## mission is cleared, that's the bunker.
func save_place() -> Dictionary:
	atlas.store()
	if mission_cleared or _mission_id() == &"":
		return {"place": Saves.HUB}
	var out := {"place": _mission_id(), "elapsed": int(elapsed), "boss_beaten": boss != null and boss.phase == 3}
	if _checkpoint:
		out["checkpoint"] = str(get_path_to(_checkpoint))
	if side_area and _side_checkpoint:
		out["side"] = str(get_path_to(_side_checkpoint))
	if out["boss_beaten"]:
		# What the boss dropped, if it's still lying there.
		var drops := []
		for item: ItemPickup in get_tree().get_nodes_in_group(ItemPickup.DROPPED):
			if item.global_position.x > boss.arena_left and item.global_position.x < boss.arena_right:
				drops.append({"item": item.item_id, "x": int(item.global_position.x), "y": int(item.global_position.y)})
		out["drops"] = drops
	return out


## Put the hero back where a save left them. Anything that's gone since (a
## renamed checkpoint) is skipped, which leaves them at the start of the stage.
func _resume(place: Dictionary) -> void:
	elapsed = float(place.get("elapsed", 0))
	if boss and place.get("boss_beaten") == true:
		boss.mark_beaten()
		for drop: Dictionary in place.get("drops", []):
			var item := ItemPickup.new()
			item.item_id = StringName(drop["item"])
			item.position = Vector2(drop["x"], drop["y"])
			item.add_to_group(ItemPickup.DROPPED)
			add_child(item)
	var at := get_node_or_null(str(place.get("checkpoint", ""))) as Node2D
	if at == null and place.get("halfway") == true:
		at = midpoint_checkpoint()
	if at:
		hero.global_position = at.global_position
		_update_progress()  # the light, rain and music here
	var door := get_node_or_null(str(place.get("arrive", ""))) as Node2D  # came from another ward
	if door and area_at(door.global_position) == null:
		hero.global_position = door.global_position
		_update_progress()
	var side := door if door else get_node_or_null(str(place.get("side", ""))) as Node2D
	if side and area_at(side.global_position):
		hero.global_position = side.global_position
		_inside_building = true
		_enter_area(area_at(side.global_position), side.global_position)
		_set_side_checkpoint(side)
	last_safe_floor = hero.global_position
	camera.snap_to_target()
	# Talk they've walked past already doesn't all start again at once.
	for node in find_children("*", "Node2D", true, false):
		if node is StoryBeat and node.reached_from(hero.global_position):
			node.done = true


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not mission_cleared:
		elapsed += delta
	else:
		_clear_age += delta
	if hero.is_on_floor() and hero.state == HeroController.State.MOVE and (not _inside_building or side_area) and not _riding_platform():
		last_safe_floor = hero.global_position
	_sync_3d_camera()
	_update_progress()
	if _toast_time > 0.0:
		_toast_time = 3.2 if StoryScene.showing else _toast_time - delta  # it comes up after a cutscene
		var a := clampf(minf(_toast_time, 3.2 - _toast_time) * 2.0, 0.0, 1.0)
		zone_title.modulate.a = a
		zone_sub.modulate.a = a
		area_banner.modulate.a = a
	rain.global_position = camera.get_screen_center_position() + Vector2(-60, -200)
	ambient.color = ambient.color.lerp(_ambient_target, minf(1.0, delta * 2.5))


## No area name after all, when a scene takes over just as the hero gets there.
## Call it every frame for as long as it should stay away.
func hide_area_title() -> void:
	_toast_time = 0.0
	for part: Control in [zone_title, zone_sub, area_banner]:
		part.modulate.a = 0.0


func _find_boss() -> StageBoss:
	for child in get_children():
		if child is StageBoss:
			return child
	return null


## Standing on something that moves: not a place to put a fallen hero back.
func _riding_platform() -> bool:
	for i in hero.get_slide_collision_count():
		if hero.get_slide_collision(i).get_collider() is AnimatableBody2D:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if mission_cleared and _can_go_on() and _clear_age > 0.8 and event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		Saves.visit(next_stage)
		get_tree().change_scene_to_file(next_stage)
	elif _again(event) or (event.is_action_pressed(&"reset_room") and OS.is_debug_build() and not ButtonMap.in_use(event)):
		# Run the stage again. The party keeps everything; before the end it's only for testing.
		Engine.time_scale = 1.0
		Party.restore_hp()
		get_tree().reload_current_scene()
	elif event.is_action_pressed(&"debug_hitboxes"):
		Combat.debug_draw = not Combat.debug_draw
		set_collision_visible(Combat.debug_draw)


## R or Y runs the stage again, but only from the clear panel.
func _again(event: InputEvent) -> bool:
	return mission_cleared and _clear_age > 0.8 and event.is_action_pressed(&"menu_extra")


func set_collision_visible(on: bool) -> void:
	for block in _blocks:
		block.visible = on
		block.modulate = Color(1, 1, 1, 0.45)


func _find_solids() -> void:
	for block in level_root.get_children():
		if block is SolidBlock:
			block.visible = show_collision
			_blocks.append(block)
	for district: SideDistrict in get_tree().get_nodes_in_group(&"side_district"):
		for block in district.parts(^"Level"):
			if block is SolidBlock:
				block.visible = show_collision
				_blocks.append(block)


## Zones listed under art_zones in the layout are detailed 3D (from the
## Blender build); Street2D lights the heroes with
## the set's lamps.
func _build_art_zones() -> void:
	var ward := $Set3D/Ward as Ps1Set
	for z in layout.get("art_zones", []):
		var street := Street2D.new()
		street.name = "Street2D"
		street.x_start = float(z["x0"])
		street.x_end = float(z["x1"])
		street.style = String(z.get("style", "street"))
		street.ground = float(z.get("ground", 0.0))
		street.wet_road = bool(z.get("wet_road", true))
		street.lamps = ward.lamps if ward else []
		add_child(street)
		move_child(street, level_root.get_index())


## Lights the heroes in the rooms you can walk into.
func _build_platforms_2d() -> void:
	var plat: Node2D = PLATFORM_2D.new()
	plat.name = "Platform2D"
	for spec in [
		["NoodleIntFloor", "NoodleIntCeil", Color.html("ffb468")],
		["TicketIntFloor", "TicketIntCeil", Color.html("7fe8ff")],
		["Apt3BIntFloor", "Apt3BIntCeil", Color.html("ffbe78")],
	]:
		var fl := level_root.get_node_or_null(NodePath(spec[0])) as SolidBlock
		var cl := level_root.get_node_or_null(NodePath(spec[1])) as SolidBlock
		if fl and cl:
			var top_y := cl.global_position.y + cl.size.y
			var bot_y := fl.global_position.y
			plat.rooms.append({
				"rect": Rect2(fl.global_position.x, top_y, fl.size.x, bot_y - top_y),
				"light": spec[2],
			})
	add_child(plat)
	move_child(plat, level_root.get_index() + 1)


## Hands the boss its arena from Stage/BossArena. Cinder Ward's van ends up as
## the VanWreck block, whose collider stays off until then.
func _setup_boss() -> void:
	if boss == null:
		return
	var arena: Dictionary = layout.get("boss_arena", {})
	boss.arena_left = float(arena.get("left", boss.arena_left))
	boss.arena_right = float(arena.get("right", boss.arena_right))
	boss.trigger_x = float(arena.get("trigger_x", boss.trigger_x))
	boss.floor_y = float(arena.get("floor", boss.floor_y))
	var wreck := level_root.get_node_or_null(^"VanWreck") as CollisionObject2D
	if wreck and boss is ArchonEscort:
		(boss as ArchonEscort).wreck_center_x = wreck.position.x + (wreck as SolidBlock).size.x / 2.0
	boss.setup(hero, camera, $Set3D, wreck)
	boss.started.connect(func() -> void:
		for t in get_tree().get_nodes_in_group(&"boss_trooper"):
			_set_rim(t))
	boss.phase_changed.connect(func(_p: int) -> void:
		for e in get_tree().get_nodes_in_group(&"enemy"):
			_set_rim(e))
	# Boss music while the fight is on; the zone's music again after.
	var boss_music := StringName(arena.get("music", ""))
	if boss_music != &"":
		boss.music_cue.connect(func(from: float) -> void:
			if from < 0.0:
				Music.stop(1.0)  # a breath of silence before the song
			else:
				Music.play_from(boss_music, from, 0.25))
	boss.beaten.connect(func() -> void:
		Music.play(zone_music, 2.0))
	boss.fight_reset.connect(func() -> void:
		if not mission_cleared:
			Music.play(zone_music, 1.5))


## Side areas are their own scenes, dropped far below the stage. Their 3D and
## their people have to move down with them.
func _setup_districts() -> void:
	for district: SideDistrict in get_tree().get_nodes_in_group(&"side_district"):
		var set_3d := district.get_node(^"Set3D") as Node3D
		set_3d.position = Vector3(district.global_position.x, -district.global_position.y, 0.0) / px_per_metre
		for person in district.parts(^"People"):
			if person is HubNpc:
				person.build(set_3d)


func _setup_ambushes() -> void:
	var found: Array[Node] = []
	var ambushes := get_node_or_null(^"Stage/Ambushes")
	if ambushes:
		found.append_array(ambushes.get_children())
	for district: SideDistrict in get_tree().get_nodes_in_group(&"side_district"):
		found.append_array(district.parts(^"Stage/Ambushes"))
	for node in found:
		if node is AmbushArena:
			(node as AmbushArena).setup(hero, camera)


func _setup_doors() -> void:
	for node in get_tree().get_nodes_in_group(&"cinder_door"):
		var door := node as BuildingDoor
		if door:
			door.entered.connect(_on_door_entered)


func _setup_lore() -> void:
	for node in get_tree().get_nodes_in_group(&"cinder_lore"):
		var pickup := node as LorePickup
		if pickup:
			lore_total += 1
			_lore_ids.append(pickup.lore_id)
			pickup.examined.connect(_on_lore_examined)


func _on_door_entered(_from_door: BuildingDoor, dest: BuildingDoor) -> void:
	_enter_area(area_at(dest.global_position), dest.global_position)
	if side_area:
		_set_side_checkpoint(dest)
	_inside_building = dest.inside_building or side_area != null
	if side_area:
		pass  # _enter_area has set the camera, light and rain
	elif _inside_building:
		rain.emitting = false
		_ambient_target = Color.html("7a7692")
		_toast_time = 0.0
		zone_title.modulate.a = 0.0
		zone_sub.modulate.a = 0.0
		area_banner.modulate.a = 0.0
		if dest.interior_bounds.size != Vector2.ZERO:
			var r := dest.interior_bounds
			camera.limit_left = int(r.position.x)
			camera.limit_right = int(r.end.x)
			camera.limit_top = int(r.position.y)
			camera.limit_bottom = int(r.end.y)
	else:
		_restore_camera_bounds()
		_zone_index = -1  # refresh rain/ambient for exterior zone
		_update_progress()
	last_safe_floor = dest.global_position
	camera.snap_to_target()
	_sync_3d_camera()


## The side area a point is in, or null.
func area_at(point: Vector2) -> SideArea:
	for area: SideArea in get_tree().get_nodes_in_group(&"side_area"):
		if area.rect().has_point(point):
			return area
	return null


## Walk into a side area (or out of one, with null): camera box, name, light,
## rain, music, and which 3D set is showing.
func _enter_area(area: SideArea, at := Vector2.ZERO) -> void:
	if area:
		_side_spawn = at
	if area == side_area:
		return
	var left := side_area
	side_area = area
	StoryCaption.hush(get_tree())  # nobody finishes a sentence about the place they left
	var here := area.district() if area else null
	for district: SideDistrict in get_tree().get_nodes_in_group(&"side_district"):
		district.set_shown(district == here)
	($Set3D/Ward as Node3D).visible = here == null
	if area == null:
		if left.music != &"" and zone_music != &"":
			Music.play(zone_music, 1.0)
		return
	var r := area.rect()
	camera.limit_left = int(r.position.x)
	camera.limit_right = int(r.end.x)
	camera.limit_top = int(r.position.y)
	camera.limit_bottom = int(r.end.y)
	rain.emitting = area.rain
	_ambient_target = area.ambient
	if area.music != &"" and Music.has_track(area.music):  # no track yet: the street's plays on
		Music.play(area.music, 1.0)
	if area.title != "":
		zone_title.text = area.title
		zone_sub.text = area.subtitle
		_toast_time = 3.2


## Go straight to a light level, without the usual slow change (MemoryScene).
func hold_light(color: Color) -> void:
	_ambient_target = color
	ambient.color = color


## Checkpoints inside a side area work like the main route's: the last one
## walked past is where a fallen hero comes back.
func _update_side_spawn() -> void:
	var district := side_area.district()
	if district == null or not hero.is_on_floor():
		return
	for node in district.parts(^"Stage/Checkpoints"):
		var cp := node as StageCheckpoint
		if cp and side_area.rect().has_point(cp.global_position) \
				and absf(hero.global_position.x - cp.global_position.x) < 60.0 \
				and absf(hero.global_position.y - cp.global_position.y) < 80.0:
			_set_side_checkpoint(cp)


func _set_side_checkpoint(at: Node2D) -> void:
	_side_spawn = at.global_position
	if at != _side_checkpoint:
		_side_checkpoint = at


func _on_lore_examined(entry: LoreData) -> void:
	zone_title.text = entry.title
	zone_sub.text = "%s  —  added to Ward Lore (Pause)" % entry.category
	_toast_time = 3.2


func _restore_camera_bounds() -> void:
	var b := _default_bounds
	camera.limit_left = int(b.get("left", 0))
	camera.limit_right = int(b.get("right", 6400))
	camera.limit_top = int(b.get("top", -700))
	camera.limit_bottom = int(b.get("bottom", 260))


func _set_rim(node: Node) -> void:
	var spr := node.get("sprite") as CanvasItem
	if spr and spr.material is ShaderMaterial:
		(spr.material as ShaderMaterial).set_shader_parameter(&"rim_color", RIM)


func _setup_camera() -> void:
	_default_bounds = layout.get("bounds", {})
	_restore_camera_bounds()
	var half_height := get_viewport_rect().size.y * 0.5 / px_per_metre
	camera_3d.fov = rad_to_deg(2.0 * atan(half_height / CAMERA_DISTANCE))


## The 3D camera looks straight down -Z from CAMERA_DISTANCE metres, with a
## field of view chosen so the z = 0 plane maps 1:1 onto the 2D screen.
func _sync_3d_camera() -> void:
	var c := camera.get_screen_center_position()
	camera_3d.position = Vector3(c.x / px_per_metre, -c.y / px_per_metre, CAMERA_DISTANCE)


func _update_progress() -> void:
	if side_area:
		_update_side_spawn()
	if _inside_building:
		return
	var x := hero.global_position.x
	var passed: StageCheckpoint = null
	for cp in _checkpoints:
		if x >= cp.trigger_x():
			passed = cp
	if passed:
		spawn = passed.global_position
		if passed != _checkpoint:
			_checkpoint = passed
	var zi := -1
	for i in _zones.size():
		if x >= float(_zones[i]["x"]):
			zi = i
	if zi != _zone_index and zi >= 0:
		_zone_index = zi
		var z: Dictionary = _zones[zi]
		rain.emitting = z.get("rain", true)
		_ambient_target = Color.html(z.get("ambient", "ffffff"))
		# A zone with no music keeps whatever the zones before it chose.
		for i in zi + 1:
			if String(_zones[i].get("music", "")) != "":
				zone_music = StringName(_zones[i]["music"])
		if (boss == null or boss.phase not in [1, 2]) and not StoryScene.showing:
			Music.play(zone_music)
		if String(z.get("name", "")) != "":
			zone_title.text = z["name"]
			zone_sub.text = z.get("sub", "")
			_toast_time = 3.2


func _setup_rain() -> void:
	var img := Image.create(1, 7, false, Image.FORMAT_RGBA8)
	for y in 7:
		img.set_pixel(0, y, Color(0.75, 0.82, 1.0, 0.15 + 0.08 * y))
	rain.texture = ImageTexture.create_from_image(img)


func _on_hero_died() -> void:
	await get_tree().create_timer(1.5).timeout
	if side_area:
		hero.respawn(_side_spawn)
		camera.snap_to_target()
		_play_music_here()
		return
	if _inside_building:  # the checkpoint is outside
		_inside_building = false
		_restore_camera_bounds()
		_zone_index = -1
	hero.respawn(spawn)
	camera.snap_to_target()
	_update_progress()  # the checkpoint can be in an earlier zone
	_play_music_here()


## The music of the place the hero is standing in. The way to a boss goes quiet
## (BossOmen's HUSH), and so do some scenes: after a fall it has to come back.
func _play_music_here() -> void:
	if side_area and side_area.music != &"" and Music.has_track(side_area.music):
		Music.play(side_area.music)
	elif zone_music != &"":
		Music.play(zone_music)


func _on_relay_entered(body: Node) -> void:
	if mission_cleared or body != hero:
		return
	mission_cleared = true
	Party.clear_mission(scene_file_path)
	Saves.request()
	StoryCaption.hush(get_tree())  # the panel comes up where people talk
	hero.play_action(&"victory")
	var hud := get_node_or_null(^"UI/HUD")
	if hud and hud.has_method(&"show_banner"):
		hud.call(&"show_banner", "ward_clear", 2.4)
	Music.play(&"mission_clear", 0.5)
	var secs := int(elapsed)
	var lore_found := _lore_ids.filter(func(id: StringName) -> bool: return Party.lore_found.has(id)).size()
	var lines := PackedStringArray([clear_title, "Mission clear", "", "Time  %d:%02d" % [secs / 60, secs % 60]])
	if boss:
		lines.append("%s  %s" % [boss_label, boss_result if boss.phase == 3 else "evaded"])
	lines.append("Enemies beaten  %d / %d" % [enemies_beaten, enemies_total])
	lines.append("Gear found  %d / %d" % [mini(items_found, items_total), items_total])
	lines.append("Lore found  %d / %d" % [lore_found, lore_total])
	var ward := _mission_id()
	var quests := Party.quest_count(ward)
	if quests.y > 0:
		lines.append("Side quests  %d / %d" % [quests.x, quests.y])
	var things := Party.collectable_count(ward)
	if things.y > 0:
		lines.append("Collectables  %d / %d" % [things.x, things.y])
	# The WARD CLEAR banner pops up above the panel, so the panel sits below it.
	clear_panel.offset_top += 40.0
	clear_panel.offset_bottom += 40.0
	if quests.y + things.y > 0:  # two more lines need a taller panel
		clear_panel.offset_top -= 14.0
		clear_panel.offset_bottom += 10.0
	lines.append("")
	if _can_go_on():
		var verb := "back to" if next_stage == SafehouseTravel.HUB_SCENE else "on to"
		lines.append("Enter / A  %s %s" % [verb, next_stage_name])
	lines.append("R / Y  run it again")
	clear_label.text = "\n".join(lines)
	# Under the line across the top of the painted frame, and off its bottom edge.
	clear_label.add_theme_constant_override(&"line_spacing", 2)
	clear_label.offset_top = 15.0
	clear_label.offset_bottom = -9.0
	clear_panel.visible = true


## Whether the stage that follows is there yet: chapters are added one by one.
func _can_go_on() -> bool:
	return next_stage != "" and ResourceLoader.exists(next_stage)


## Whether the pause menu offers the way back to the bunker: once this ward's
## chapter is done, or while testing with every ward open.
func can_leave() -> bool:
	return Settings.all_wards_open or Party.cleared_missions.has(_mission_id())


## The main-route checkpoint closest to the horizontal middle of this ward.
func midpoint_checkpoint() -> StageCheckpoint:
	if _checkpoints.is_empty():
		return null
	var left := float(_default_bounds.get("left", 0.0))
	var right := float(_default_bounds.get("right", 6400.0))
	var mid_x := (left + right) * 0.5
	var best: StageCheckpoint = _checkpoints[0]
	var best_dist := absf(best.global_position.x - mid_x)
	for cp in _checkpoints:
		var d := absf(cp.global_position.x - mid_x)
		if d < best_dist:
			best = cp
			best_dist = d
	return best


## Shifts non-passive enemies a little on returning visits so repeat runs feel fresh,
## while keeping grounded foes on their supporting block, inside any ambush arena,
## clear of walls, and away from the hero's starting position.
func _randomize_return_enemies() -> void:
	var rng := RandomNumberGenerator.new()
	if return_enemy_seed >= 0:
		rng.seed = return_enemy_seed
	else:
		rng.randomize()

	var arenas: Array[AmbushArena] = []
	for node in find_children("*", "AmbushArena", true, false):
		if node is AmbushArena:
			arenas.append(node as AmbushArena)

	var hero_pos := hero.global_position
	var stage_left := float(_default_bounds.get("left", 0.0))
	var stage_right := float(_default_bounds.get("right", 6400.0))
	var stage_top := float(_default_bounds.get("top", -700.0))
	var stage_bottom := float(_default_bounds.get("bottom", 260.0))

	for node in get_tree().get_nodes_in_group(&"cinder_enemy"):
		if not (node is Enemy):
			continue
		var enemy := node as Enemy
		if enemy.passive:
			continue
		var orig := enemy.global_position
		var area := area_at(orig)
		var bound_left := area.rect().position.x + 24.0 if area else stage_left + 24.0
		var bound_right := area.rect().end.x - 24.0 if area else stage_right - 24.0
		var bound_top := area.rect().position.y + 32.0 if area else stage_top + 32.0
		var bound_bottom := area.rect().end.y - 32.0 if area else stage_bottom - 32.0

		var min_x := maxf(orig.x - RETURN_JITTER_X, bound_left)
		var max_x := minf(orig.x + RETURN_JITTER_X, bound_right)
		for arena in arenas:
			if arena._enemies.has(enemy):
				min_x = maxf(min_x, arena.global_position.x + 32.0)
				max_x = minf(max_x, arena.global_position.x + arena.width - 32.0)
				break

		if enemy.uses_gravity:
			var floor_block := _supporting_block(orig)
			if floor_block == null:
				continue
			min_x = maxf(min_x, floor_block.global_position.x + 24.0)
			max_x = minf(max_x, floor_block.global_position.x + floor_block.size.x - 24.0)
			var blocked := false
			for b in _blocks:
				if b.one_way or b == floor_block:
					continue
				if b.global_position.y >= orig.y - 4.0 or b.global_position.y + b.size.y <= orig.y - 52.0:
					continue
				var b_left := b.global_position.x
				var b_right := b_left + b.size.x
				if b_left <= orig.x and b_right >= orig.x:
					blocked = true
					break
				if b_left > orig.x:
					max_x = minf(max_x, b_left - 20.0)
				elif b_right < orig.x:
					min_x = maxf(min_x, b_right + 20.0)
			if blocked or max_x <= min_x + 4.0:
				continue
			var chosen_x := _pick_clear_x(rng, min_x, max_x, orig.y, hero_pos)
			if is_nan(chosen_x):
				continue
			enemy.relocate(Vector2(chosen_x, orig.y))
		else:
			var min_y := maxf(orig.y - RETURN_JITTER_Y, bound_top)
			var max_y := minf(orig.y + RETURN_JITTER_Y, bound_bottom)
			if max_x <= min_x + 4.0 or max_y <= min_y + 2.0:
				continue
			for _attempt in 6:
				var candidate := Vector2(rng.randf_range(min_x, max_x), rng.randf_range(min_y, max_y))
				if absf(candidate.y - hero_pos.y) < 120.0 and absf(candidate.x - hero_pos.x) < RETURN_HERO_CLEARANCE:
					continue
				if _overlaps_solid(candidate, 20.0):
					continue
				enemy.relocate(candidate)
				break


func _supporting_block(pos: Vector2) -> SolidBlock:
	var best: SolidBlock = null
	var best_dy := INF
	for b in _blocks:
		if pos.x < b.global_position.x - 4.0 or pos.x > b.global_position.x + b.size.x + 4.0:
			continue
		var top := b.global_position.y
		if top < pos.y - 8.0 or top > pos.y + 32.0:
			continue
		var dy := absf(top - pos.y)
		if dy < best_dy:
			best_dy = dy
			best = b
	return best


func _pick_clear_x(rng: RandomNumberGenerator, min_x: float, max_x: float, y: float, hero_pos: Vector2) -> float:
	if absf(y - hero_pos.y) >= 120.0:
		return rng.randf_range(min_x, max_x)
	var avoid_l := hero_pos.x - RETURN_HERO_CLEARANCE
	var avoid_r := hero_pos.x + RETURN_HERO_CLEARANCE
	if max_x <= avoid_l or min_x >= avoid_r:
		return rng.randf_range(min_x, max_x)
	var spans: Array[Vector2] = []
	if min_x < avoid_l - 4.0:
		spans.append(Vector2(min_x, avoid_l))
	if max_x > avoid_r + 4.0:
		spans.append(Vector2(avoid_r, max_x))
	if spans.is_empty():
		return NAN
	var span := spans[rng.randi_range(0, spans.size() - 1)]
	return rng.randf_range(span.x, span.y)


func _overlaps_solid(pos: Vector2, pad: float) -> bool:
	for b in _blocks:
		if b.one_way:
			continue
		if Rect2(b.global_position, b.size).grow(pad).has_point(pos):
			return true
	return false


## Which mission this stage is, by its scene. Quests and collectables name it as their ward.
func _mission_id() -> StringName:
	for m in MissionData.all():
		if m.scene == scene_file_path:
			return m.id
	return &""
