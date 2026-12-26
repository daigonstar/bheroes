class_name BossCues
extends Node
## What happens around a boss while the hero fights it: Lantern's hint about the
## weak point if it hasn't been found yet, what to do about a boss that has read
## the player, the words over the health bar, and the
## other hero of the pair jumping in when the boss reels. StageBoss and AmbushBoss
## each have one. Call watch() when the boss starts to fight.

## Seconds of fighting without finding the weak point before the hint.
const HINT_AFTER := 14.0
## The partner's hit: this many times (PARTNER_BASE + their attack).
const PARTNER_HIT := 2.0
const PARTNER_BASE := 24
## Over the bar when the boss answers a habit, and what Lantern says the first time.
const READ_WORDS := {
	BossRead.MASHING: "TOO PREDICTABLE", BossRead.GUARDING: "THAT WON'T HOLD", BossRead.JUMPING: "COME DOWN",
}
const READ_HELP := {
	BossRead.MASHING: "LANTERN: It's reading you. A few hits, then stop, and parry what comes back.",
	BossRead.GUARDING: "LANTERN: Don't hide behind that guard. When it flashes red, roll.",
	BossRead.JUMPING: "LANTERN: It's waiting for you to jump. Stay low for a bit.",
}
const SHEET := "res://assets/heroes/%s/anims.json"

var bar: BossBar
var hero: HeroController
## Said once each try, if the weak point hasn't been found.
var hint := PackedStringArray()
## Off for a fight that belongs to one hero.
var partner_helps := true
var boss: BossBody
var partner: CrewCameo

var _clock := 0.0
var _hinted := false
var _helped := {}


func watch(who: BossBody) -> void:
	boss = who
	_clock = 0.0
	_hinted = false
	if who.poise_broken.is_connected(_on_broken):
		return
	who.poise_broken.connect(_on_broken)
	who.exposed.connect(_on_exposed)
	who.read_habit.connect(_on_read)


func stop() -> void:
	boss = null
	if is_instance_valid(partner):
		partner.queue_free()


func _physics_process(delta: float) -> void:
	if _hinted or hint.is_empty() or not is_instance_valid(boss) or boss.frozen or boss.state == Enemy.State.DEAD or StoryScene.showing:
		return
	_clock += delta
	if _clock >= HINT_AFTER:
		_hinted = true
		StoryCaption.say(get_tree(), StoryCaption.for_crew(hint))


func _on_exposed() -> void:
	_hinted = true  # found without help
	if bar and boss.weak_words != "":
		bar.say(boss.weak_words)


func _on_read(habit: StringName) -> void:
	if bar:
		bar.say(READ_WORDS[habit])
	if not _helped.has(habit) and not hint.is_empty() and not StoryScene.showing:
		_helped[habit] = true
		StoryCaption.say(get_tree(), StoryCaption.for_crew(PackedStringArray([READ_HELP[habit]])))


func _on_broken() -> void:
	if bar:
		bar.say("STAGGERED! USE YOUR SUPER" if hero and hero.ember >= HeroController.EMBER_MAX else "STAGGERED!")
	if partner_helps:
		_partner_jumps_in()


## Who else is out on this mission and still standing. Null when nobody is.
func partner_data() -> HeroData:
	if hero == null or hero.fights_alone:
		return null
	for h: HeroData in Party.available():
		if h != hero.hero:
			return h
	return null


func _partner_jumps_in() -> void:
	var who := partner_data()
	if who == null or StoryScene.showing or is_instance_valid(partner):
		return
	var target := boss
	var side := 1 if hero.global_position.x < target.global_position.x else -1
	partner = CrewCameo.drop_in(target.get_parent(), SHEET % who.id, target.position + Vector2(side * 42.0, 0), -side)
	partner.position.y += 60.0  # already most of the way down
	while is_instance_valid(partner) and not partner.has_landed():
		await get_tree().physics_frame
	if not is_instance_valid(partner):
		return
	partner.play(&"heavy")
	Sfx.play_at(&"swing_heavy", partner.global_position)
	await get_tree().create_timer(0.16, false).timeout
	if is_instance_valid(partner) and is_instance_valid(target) and target.state != Enemy.State.DEAD and not target.frozen:
		var hit := HitInfo.new()
		hit.damage = roundi((PARTNER_BASE + Party.stats_for(who.id).attack) * PARTNER_HIT)
		hit.facing = -side
		hit.knockback = Vector2(-side * 60.0, 0)
		hit.launches = true
		hit.source = partner
		hit.note = who.display_name.to_upper()
		target.take_hit(hit)
		AttackFx.impact(target.get_parent(), target.global_position + Vector2(side * 10, -40), Color(1, 1, 1), 36.0, -side)
		GameFeel.hitstop(0.08)
		GameFeel.shake(3.0, 0.2)
	await get_tree().create_timer(0.45, false).timeout
	if is_instance_valid(partner):
		partner.leave()


## The next chorus after this point in the song (or the last one again), so that
## it comes in `lead` seconds from now. -1 when the song's choruses aren't known.
static func next_chorus(choruses: PackedFloat32Array, now: float, lead: float) -> float:
	if choruses.is_empty():
		return -1.0
	for at in choruses:
		if at - lead > now:
			return at - lead
	return maxf(choruses[choruses.size() - 1] - lead, 0.0)
