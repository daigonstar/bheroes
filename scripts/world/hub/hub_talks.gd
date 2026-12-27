@tool
class_name HubTalks
extends Resource
## Everything one person (or thing) in the hub says as the story goes on. Give
## it to a station's Talks box. Order matters: later in the list wins.

@export var talks: Array[HubTalk] = []

var _turn := 0


func reached() -> Array[HubTalk]:
	return talks.filter(func(t: HubTalk) -> bool: return t.happened())


## The newest point with something not said yet, or null. Older news that was
## missed is dropped: nobody repeats last month's.
func news(who: StringName) -> HubTalk:
	var all := reached()
	all.reverse()
	for t in all:
		if not t.first.is_empty() and not Party.has_mark(heard_mark(who, t)):
			return t
	return null


## Remembers that this news, and anything older, has been said.
func hear(who: StringName, news_said: HubTalk) -> void:
	for t in reached():
		if not t.first.is_empty():
			Party.mark(heard_mark(who, t))
		if t == news_said:
			return


## What they say when there's no news. Cycles through `lines` and `more` so
## nobody repeats the same remark every time. Empty: the station's own Lines.
func usual() -> PackedStringArray:
	var pool: Array[PackedStringArray] = []
	var all := reached()
	all.reverse()
	for t in all:
		var base := StoryCaption.so_far(t.lines)
		if not base.is_empty():
			pool.append(base)
		for extra in t.more:
			var now := StoryCaption.so_far(extra)
			if not now.is_empty():
				pool.append(now)
		if not t.lines.is_empty() and not pool.is_empty():
			break
	if pool.is_empty():
		return PackedStringArray()
	var pick := pool[_turn % pool.size()]
	_turn += 1
	return pick


static func heard_mark(who: StringName, t: HubTalk) -> StringName:
	return StringName("hub_%s_%s" % [String(who).to_snake_case(), t.id if t.id != &"" else t.after])
