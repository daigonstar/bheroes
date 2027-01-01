@tool
extends TabContainer
## Main-screen Studio workspace hosting all six Creator Studio sub-tabs.

const QuestsLoreTab := preload("res://addons/creator_studio/quests_lore_tab.gd")
const ItemsHeroesTab := preload("res://addons/creator_studio/items_heroes_tab.gd")
const AudioTab := preload("res://addons/creator_studio/audio_tab.gd")
const PlaytestTab := preload("res://addons/creator_studio/playtest_tab.gd")
const HealthCheckTab := preload("res://addons/creator_studio/health_check_tab.gd")
const AreaWizardTab := preload("res://addons/creator_studio/area_wizard_tab.gd")

var _tabs: Array[Control] = []


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_add_tab("Quests & Lore", QuestsLoreTab.new())
	_add_tab("Items & Heroes", ItemsHeroesTab.new())
	_add_tab("Audio", AudioTab.new())
	_add_tab("Play Tester", PlaytestTab.new())
	_add_tab("Health Check", HealthCheckTab.new())
	_add_tab("New Area Wizard", AreaWizardTab.new())
	tab_changed.connect(_on_tab_changed)


func refresh_current() -> void:
	_on_tab_changed(current_tab)


func _add_tab(title: String, tab: Control) -> void:
	tab.name = title
	add_child(tab)
	_tabs.append(tab)


func _on_tab_changed(idx: int) -> void:
	if idx >= 0 and idx < _tabs.size() and _tabs[idx].has_method(&"refresh"):
		_tabs[idx].call(&"refresh")
