extends Node
## Autoload "Meta": persistent progression between runs.
## Stores fish currency, permanent upgrades, unlocked weapons/items,
## lifetime stats, achievements and settings in user://save.json.

signal changed

const SAVE_VERSION := 1
const DEFAULT_SETTINGS := {"master": 0.85, "music": 0.65, "sfx": 0.85, "quality": "high", "camera_mode": "free", "autopause": true, "show_item_choice": true}
const ACH_COUNTER_KEYS := [
	"kills_total", "elite_kills_total", "miniboss_kills_total", "boss_kills_total",
	"chests_total", "rare_chests_total", "rolls_total", "dodge_rolls_total",
	"distance_total_m", "xp_orbs_total", "purchases_total", "upgrades_bought_total",
	"survival_best_sec", "level_best", "xp_run_best", "damage_run_best",
	"distance_run_best_m", "weapons_owned_best", "max_balance",
	"weapon_maxed", "legendary_from_chest", "no_damage_60", "survived_on_edge",
	"phase2_reached", "boss2_defeated", "fish_kills_50",
]

var save_path := "user://save.json"

var fish: int = 0
var upgrades: Dictionary = {}
var unlocked_weapons: Array = []
var unlocked_items: Array = []
var disabled_weapons: Array = []
var disabled_items: Array = []
var selected_hero := "penguin"
var stats: Dictionary = {}
var achievements_unlocked: Dictionary = {}
var achievement_counters: Dictionary = {}
var settings: Dictionary = {}


func _ready() -> void:
	load_save()


func _default_state() -> Dictionary:
	var zero_upgrades := {}
	for id in GameConfig.META_UPGRADE_ORDER:
		zero_upgrades[id] = 0
	return {
		"version": SAVE_VERSION,
		"fish": 0,
		"upgrades": zero_upgrades,
		"selected_hero": "penguin",
		"unlocked_weapons": GameConfig.default_unlocked_weapons(),
		"unlocked_items": GameConfig.default_unlocked_items(),
		"disabled_weapons": [],
		"disabled_items": [],
		"stats": {
			"runs": 0,
			"total_kills": 0,
			"slimes_killed": 0,
			"chests_opened": 0,
			"best_time": 0.0,
			"best_level": 1,
			"best_kills": 0,
			"best_coins": 0,
			"total_fish": 0,
		},
		"achievements_unlocked": {},
		"achievement_counters": {},
		"settings": DEFAULT_SETTINGS.duplicate(true),
	}


func reset_all(save_now: bool = true) -> void:
	_apply_state(_default_state())
	if save_now:
		save()
	changed.emit()


func _apply_state(state: Dictionary) -> void:
	fish = int(state.get("fish", 0))
	var want_hero := String(state.get("selected_hero", "penguin"))
	selected_hero = want_hero if GameConfig.HEROES.has(want_hero) else "penguin"
	upgrades = {}
	var all_up: Dictionary = state.get("upgrades", {})
	for id in GameConfig.META_UPGRADE_ORDER:
		var def: Dictionary = GameConfig.META_UPGRADES[id]
		upgrades[id] = clampi(int(all_up.get(id, 0)), 0, int(def["max_level"]))
	unlocked_weapons = []
	for id in state.get("unlocked_weapons", []):
		if GameConfig.EXTRA_WEAPONS.has(String(id)) and not unlocked_weapons.has(String(id)):
			unlocked_weapons.append(String(id))
	for id in GameConfig.default_unlocked_weapons():
		if not unlocked_weapons.has(id):
			unlocked_weapons.append(id)
	unlocked_items = []
	for id in state.get("unlocked_items", []):
		if GameConfig.PASSIVE_ITEMS.has(String(id)) and not unlocked_items.has(String(id)):
			unlocked_items.append(String(id))
	for id in GameConfig.default_unlocked_items():
		if not unlocked_items.has(id):
			unlocked_items.append(id)
	disabled_weapons = []
	for id in state.get("disabled_weapons", []):
		if (GameConfig.EXTRA_WEAPONS.has(String(id)) or GameConfig.HERO_WEAPONS.has(String(id))) and not disabled_weapons.has(String(id)):
			disabled_weapons.append(String(id))
	disabled_items = []
	for id in state.get("disabled_items", []):
		if GameConfig.PASSIVE_ITEMS.has(String(id)) and not disabled_items.has(String(id)):
			disabled_items.append(String(id))
	var def_stats: Dictionary = _default_state()["stats"]
	stats = def_stats.duplicate(true)
	var src_stats: Dictionary = state.get("stats", {})
	for k in stats:
		if src_stats.has(k):
			stats[k] = float(src_stats[k]) if k == "best_time" else int(src_stats[k])
	achievements_unlocked = {}
	var src_ach: Variant = state.get("achievements_unlocked", {})
	if src_ach is Dictionary:
		for id in src_ach:
			if bool(src_ach[id]):
				achievements_unlocked[String(id)] = true
	achievement_counters = {}
	for cname in ACH_COUNTER_KEYS:
		achievement_counters[cname] = 0.0
	var src_cnt: Variant = state.get("achievement_counters", {})
	if src_cnt is Dictionary:
		for cname in src_cnt:
			if ACH_COUNTER_KEYS.has(String(cname)):
				achievement_counters[String(cname)] = float(src_cnt[cname])
	settings = DEFAULT_SETTINGS.duplicate(true)
	var src_settings: Variant = state.get("settings", {})
	if src_settings is Dictionary:
		for key in ["master", "music", "sfx"]:
			if src_settings.has(key):
				settings[key] = clampf(float(src_settings[key]), 0.0, 1.0)
		var q := String(src_settings.get("quality", "high"))
		settings["quality"] = q if q in ["low", "medium", "high"] else "high"
		var cm := String(src_settings.get("camera_mode", "free"))
		settings["camera_mode"] = cm if cm in ["free", "rmb"] else "free"
		settings["autopause"] = bool(src_settings.get("autopause", true))
		settings["show_item_choice"] = bool(src_settings.get("show_item_choice", true))


func load_save() -> void:
	var state: Dictionary = _default_state()
	if FileAccess.file_exists(save_path):
		var f := FileAccess.open(save_path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				state = _merge_loaded(state, parsed)
	_apply_state(state)


func _merge_loaded(defaults: Dictionary, loaded: Dictionary) -> Dictionary:
	var merged := defaults.duplicate(true)
	if loaded.has("fish"):
		merged["fish"] = int(loaded["fish"])
	if loaded.get("upgrades") is Dictionary:
		merged["upgrades"] = loaded["upgrades"]
	if loaded.has("selected_hero") and GameConfig.HEROES.has(String(loaded["selected_hero"])):
		merged["selected_hero"] = String(loaded["selected_hero"])
	if loaded.get("unlocked_weapons") is Array:
		merged["unlocked_weapons"] = loaded["unlocked_weapons"]
	if loaded.get("unlocked_items") is Array:
		merged["unlocked_items"] = loaded["unlocked_items"]
	if loaded.get("disabled_weapons") is Array:
		merged["disabled_weapons"] = loaded["disabled_weapons"]
	if loaded.get("disabled_items") is Array:
		merged["disabled_items"] = loaded["disabled_items"]
	if loaded.get("stats") is Dictionary:
		var s: Dictionary = merged["stats"]
		for k in loaded["stats"]:
			s[k] = loaded["stats"][k]
	if loaded.get("achievements_unlocked") is Dictionary:
		merged["achievements_unlocked"] = loaded["achievements_unlocked"]
	if loaded.get("achievement_counters") is Dictionary:
		merged["achievement_counters"] = loaded["achievement_counters"]
	if loaded.get("settings") is Dictionary:
		var st: Dictionary = merged["settings"]
		for k in loaded["settings"]:
			st[k] = loaded["settings"][k]
	return merged


func save() -> void:
	var state := {
		"version": SAVE_VERSION,
		"fish": fish,
		"upgrades": upgrades,
		"selected_hero": selected_hero,
		"unlocked_weapons": unlocked_weapons,
		"unlocked_items": unlocked_items,
		"disabled_weapons": disabled_weapons,
		"disabled_items": disabled_items,
		"stats": stats,
		"achievements_unlocked": achievements_unlocked,
		"achievement_counters": achievement_counters,
		"settings": settings,
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(state, "\t"))
	f.close()


# --- Upgrades ---------------------------------------------------------------

func get_upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


func get_upgrade_max(id: String) -> int:
	return int(GameConfig.META_UPGRADES.get(id, {}).get("max_level", 5))


func upgrade_cost(id: String) -> int:
	return GameConfig.upgrade_cost(id, get_upgrade_level(id))


func can_buy_upgrade(id: String) -> bool:
	return GameConfig.META_UPGRADES.has(id) and get_upgrade_level(id) < get_upgrade_max(id) and fish >= upgrade_cost(id)


func buy_upgrade(id: String) -> bool:
	if not can_buy_upgrade(id):
		return false
	fish -= upgrade_cost(id)
	upgrades[id] = get_upgrade_level(id) + 1
	_note_purchase(true)
	save()
	changed.emit()
	return true


# --- Unlocks ----------------------------------------------------------------

func is_weapon_unlocked(id: String) -> bool:
	if id == "fish_launcher":
		return true
	# Base hero weapons are always available for their hero.
	if GameConfig.HERO_WEAPONS.has(id):
		return int(GameConfig.HERO_WEAPONS[id].get("cost", 0)) <= 0
	if not GameConfig.EXTRA_WEAPONS.has(id):
		return false
	if int(GameConfig.EXTRA_WEAPONS[id].get("cost", 0)) <= 0:
		return true
	return unlocked_weapons.has(id)


func weapon_cost(id: String) -> int:
	return int(GameConfig.EXTRA_WEAPONS.get(id, {}).get("cost", 0))


func can_unlock_weapon(id: String) -> bool:
	return GameConfig.EXTRA_WEAPONS.has(id) and not is_weapon_unlocked(id) and fish >= weapon_cost(id)


func unlock_weapon(id: String) -> bool:
	if not can_unlock_weapon(id):
		return false
	fish -= weapon_cost(id)
	if not unlocked_weapons.has(id):
		unlocked_weapons.append(id)
	_note_purchase(false)
	save()
	changed.emit()
	return true


## A bought weapon can be switched off in the shop; then it is not active.
func is_weapon_enabled(id: String) -> bool:
	return is_weapon_unlocked(id) and not disabled_weapons.has(id)


func set_weapon_enabled(id: String, enabled: bool) -> bool:
	if not is_weapon_unlocked(id):
		return false
	if enabled:
		disabled_weapons.erase(id)
	else:
		if not disabled_weapons.has(id):
			disabled_weapons.append(id)
	save()
	changed.emit()
	return true


func is_item_unlocked(id: String) -> bool:
	if not GameConfig.PASSIVE_ITEMS.has(id):
		return false
	if int(GameConfig.PASSIVE_ITEMS[id].get("cost", 0)) <= 0:
		return true
	return unlocked_items.has(id)


func item_cost(id: String) -> int:
	return int(GameConfig.PASSIVE_ITEMS.get(id, {}).get("cost", 0))


func can_unlock_item(id: String) -> bool:
	return GameConfig.PASSIVE_ITEMS.has(id) and not is_item_unlocked(id) and fish >= item_cost(id)


func unlock_item(id: String) -> bool:
	if not can_unlock_item(id):
		return false
	fish -= item_cost(id)
	if not unlocked_items.has(id):
		unlocked_items.append(id)
	_note_purchase(false)
	save()
	changed.emit()
	return true


func _note_purchase(is_upgrade: bool) -> void:
	var ach = get_node_or_null("/root/Achievements")
	if ach == null:
		return
	ach.add("purchases_total", 1)
	if is_upgrade:
		ach.add("upgrades_bought_total", 1)
	ach.check("max_balance", float(fish))


## Adds or sets a persistent achievement counter in save.json.
func add_achievement_counter(counter_name: String, delta: float) -> void:
	achievement_counters[counter_name] = float(achievement_counters.get(counter_name, 0.0)) + delta
	save()


func achievement_counter(counter_name: String) -> float:
	return float(achievement_counters.get(counter_name, 0.0))


## A bought passive item can be switched off; then it does not drop.
func is_item_enabled(id: String) -> bool:
	return is_item_unlocked(id) and not disabled_items.has(id)


func set_item_enabled(id: String, enabled: bool) -> bool:
	if not is_item_unlocked(id):
		return false
	if enabled:
		disabled_items.erase(id)
	else:
		if not disabled_items.has(id):
			disabled_items.append(id)
	save()
	changed.emit()
	return true


func unlocked_item_ids() -> Array:
	var result: Array = []
	for id in GameConfig.ITEM_ORDER:
		if is_item_unlocked(id):
			result.append(id)
	return result


## Unlocked and switched-on passive items: the loot pool of a run.
func enabled_item_ids() -> Array:
	var result: Array = []
	for id in GameConfig.ITEM_ORDER:
		if is_item_enabled(id):
			result.append(id)
	return result


# --- Hero -------------------------------------------------------------------

func get_selected_hero() -> String:
	var hid := selected_hero if GameConfig.HEROES.has(selected_hero) else "penguin"
	return hid


func select_hero(hero_id: String) -> bool:
	if not GameConfig.HEROES.has(hero_id):
		return false
	if selected_hero == hero_id:
		return false
	selected_hero = hero_id
	save()
	changed.emit()
	return true


# --- Starting bonuses -------------------------------------------------------

func get_start_bonuses() -> Dictionary:
	var bonuses := {
		"hp": 0.0,
		"damage_mult": 0.0,
		"move_speed_mult": 0.0,
		"fish_mult": 1.0,
		"effects": {},
	}
	var effects: Dictionary = bonuses["effects"]
	for id in GameConfig.META_UPGRADE_ORDER:
		var lvl := get_upgrade_level(id)
		if lvl <= 0:
			continue
		var def: Dictionary = GameConfig.META_UPGRADES[id]
		var value: float = float(def.get("value", 0.0)) * float(lvl)
		match String(def.get("effect", "")):
			"hp":
				bonuses["hp"] = float(bonuses["hp"]) + value
			"damage_mult":
				bonuses["damage_mult"] = float(bonuses["damage_mult"]) + value
			"move_speed_mult":
				bonuses["move_speed_mult"] = float(bonuses["move_speed_mult"]) + value
			"fish_mult":
				bonuses["fish_mult"] = float(bonuses["fish_mult"]) + value
			var eff:
				effects[eff] = float(effects.get(eff, 0.0)) + value
	return bonuses


# --- Stats and achievements -------------------------------------------------

func stat_value(stat_name: String) -> float:
	return float(stats.get(stat_name, 0.0))


func achievement_progress(def: Dictionary) -> float:
	return clampf(stat_value(String(def["stat"])) / maxf(1.0, float(def["target"])), 0.0, 1.0)


func is_achievement_unlocked(id: String) -> bool:
	return bool(achievements_unlocked.get(id, false))


## Old stat-based achievement list is retired: the 50 achievements live in
## scripts/achievements.gd and are checked through the Achievements autoload.
func _check_achievements() -> Array:
	return []


## Called by chests. Returns titles of any achievements unlocked by this chest.
func on_chest_opened() -> Array:
	stats["chests_opened"] = int(stats.get("chests_opened", 0)) + 1
	var unlocked_titles := _check_achievements()
	save()
	changed.emit()
	return unlocked_titles


## Finalises a run: adds stats, fish, updates records and achievements.
func finish_run(run_stats: Dictionary) -> Dictionary:
	var survival := float(run_stats.get("survival_time", 0.0))
	var kills := int(run_stats.get("kills", 0))
	var level := int(run_stats.get("level", 1))
	var slimes := int(run_stats.get("slimes_killed", 0))

	var prev_best := float(stats.get("best_time", 0.0))
	var new_record := survival > prev_best
	stats["runs"] = int(stats.get("runs", 0)) + 1
	stats["total_kills"] = int(stats.get("total_kills", 0)) + kills
	stats["slimes_killed"] = int(stats.get("slimes_killed", 0)) + slimes
	stats["best_time"] = maxf(prev_best, survival)
	stats["best_level"] = maxi(int(stats.get("best_level", 1)), level)
	stats["best_kills"] = maxi(int(stats.get("best_kills", 0)), kills)
	stats["best_coins"] = maxi(int(stats.get("best_coins", 0)), int(run_stats.get("coins", 0)))

	var fish_earned := GameConfig.calc_fish_reward(run_stats)
	var fish_mult := float(get_start_bonuses()["fish_mult"])
	# Dying in the final wave is a victory, but half of the fish is lost.
	var penalty := clampf(float(run_stats.get("fish_penalty", 0.0)), 0.0, 1.0)
	fish_earned = int(round(float(fish_earned) * fish_mult * (1.0 - penalty)))
	fish += fish_earned
	stats["total_fish"] = int(stats.get("total_fish", 0)) + fish_earned

	var ach = get_node_or_null("/root/Achievements")
	if ach != null:
		ach.check("max_balance", float(fish))
	var unlocked_titles := _check_achievements()
	save()
	changed.emit()
	return {
		"fish_earned": fish_earned,
		"fish_total": fish,
		"new_record": new_record,
		"best_time": float(stats.get("best_time", 0.0)),
		"achievements": unlocked_titles,
		"victory": bool(run_stats.get("victory", false)),
		"victory_reason": String(run_stats.get("victory_reason", "")),
		"fish_penalty": penalty,
	}


# --- Settings ---------------------------------------------------------------

func set_setting(key: String, value: Variant) -> void:
	if key in ["master", "music", "sfx"]:
		settings[key] = clampf(float(value), 0.0, 1.0)
	elif key == "quality":
		var q := String(value)
		settings["quality"] = q if q in ["low", "medium", "high"] else "high"
	elif key == "camera_mode":
		var cm := String(value)
		settings["camera_mode"] = cm if cm in ["free", "rmb"] else "free"
	elif key == "autopause" or key == "show_item_choice":
		settings[key] = bool(value)
	else:
		return
	save()
	changed.emit()
