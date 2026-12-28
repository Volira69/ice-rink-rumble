extends Node
## Autoload "Achievements": 50 threshold achievements with persistent counters
## stored in save.json through Meta. Each achievement pays 30 shop coins once.

signal achievement_unlocked(id: String)

const REWARD_COINS := 30
const SAVE_DELAY := 1.2

# Counters that keep the best value instead of the latest one.
const BEST_COUNTERS := [
	"survival_best_sec", "level_best", "xp_run_best", "damage_run_best",
	"distance_run_best_m", "weapons_owned_best", "max_balance",
]
# Boolean flags stored as 0 / 1.
const BOOL_COUNTERS := [
	"weapon_maxed", "legendary_from_chest", "no_damage_60",
	"survived_on_edge", "phase2_reached", "boss2_defeated",
]

const DEFS := [
	# --- Убийства (10)
	{"id": "first_blood", "category": "Убийства", "title": "Первая кровь", "desc": "Победи 1 врага за всё время", "counter": "kills_total", "target": 1.0},
	{"id": "hundred_kills", "category": "Убийства", "title": "Сотня", "desc": "Победи 100 врагов за всё время", "counter": "kills_total", "target": 100.0},
	{"id": "thousand_kills", "category": "Убийства", "title": "Тысяча", "desc": "Победи 1000 врагов за всё время", "counter": "kills_total", "target": 1000.0},
	{"id": "meatgrinder", "category": "Убийства", "title": "Мясорубка", "desc": "Победи 5000 врагов за всё время", "counter": "kills_total", "target": 5000.0},
	{"id": "snow_storm", "category": "Убийства", "title": "Снежный шторм", "desc": "Победи 10000 врагов за всё время", "counter": "kills_total", "target": 10000.0},
	{"id": "arena_legend", "category": "Убийства", "title": "Легенда арены", "desc": "Победи 25000 врагов за всё время", "counter": "kills_total", "target": 25000.0},
	{"id": "executioner", "category": "Убийства", "title": "Палач", "desc": "Победи 50000 врагов за всё время", "counter": "kills_total", "target": 50000.0},
	{"id": "destroyer", "category": "Убийства", "title": "Истребитель", "desc": "Победи 100000 врагов за всё время", "counter": "kills_total", "target": 100000.0},
	{"id": "elite_hunter", "category": "Убийства", "title": "Охотник на элиту", "desc": "Победи 1 элитного врага", "counter": "elite_kills_total", "target": 1.0},
	{"id": "elite_storm", "category": "Убийства", "title": "Гроза элиты", "desc": "Победи 25 элитных врагов", "counter": "elite_kills_total", "target": 25.0},
	# --- Боссы и фазы (6)
	{"id": "first_miniboss", "category": "Боссы и фазы", "title": "Первый мини-босс", "desc": "Победи 1 мини-босса", "counter": "miniboss_kills_total", "target": 1.0},
	{"id": "miniboss_veteran", "category": "Боссы и фазы", "title": "Ветеран", "desc": "Победи 10 мини-боссов", "counter": "miniboss_kills_total", "target": 10.0},
	{"id": "first_boss", "category": "Боссы и фазы", "title": "Первый босс", "desc": "Победи 1 главного босса", "counter": "boss_kills_total", "target": 1.0},
	{"id": "king_of_hill", "category": "Боссы и фазы", "title": "Царь горы", "desc": "Победи 5 главных боссов", "counter": "boss_kills_total", "target": 5.0},
	{"id": "new_chapter", "category": "Боссы и фазы", "title": "Новая глава", "desc": "Дойди до второй фазы забега", "counter": "phase2_reached", "target": 1.0},
	{"id": "conqueror", "category": "Боссы и фазы", "title": "Покоритель", "desc": "Победи финального босса", "counter": "boss2_defeated", "target": 1.0},
	# --- Выживание (8)
	{"id": "warmup", "category": "Выживание", "title": "Разминка", "desc": "Проживи 60 секунд за один забег", "counter": "survival_best_sec", "target": 60.0},
	{"id": "confident", "category": "Выживание", "title": "Уверенно", "desc": "Проживи 3 минуты за один забег", "counter": "survival_best_sec", "target": 180.0},
	{"id": "five_minutes", "category": "Выживание", "title": "Пять минут", "desc": "Проживи 5 минут за один забег", "counter": "survival_best_sec", "target": 300.0},
	{"id": "tempered", "category": "Выживание", "title": "Закалённый", "desc": "Проживи 10 минут за один забег", "counter": "survival_best_sec", "target": 600.0},
	{"id": "arena_veteran", "category": "Выживание", "title": "Ветеран арены", "desc": "Проживи 15 минут за один забег", "counter": "survival_best_sec", "target": 900.0},
	{"id": "immortal", "category": "Выживание", "title": "Бессмертный", "desc": "Проживи 20 минут за один забег", "counter": "survival_best_sec", "target": 1200.0},
	{"id": "clean_hands", "category": "Выживание", "title": "Чистые руки", "desc": "60 секунд подряд без урона в одном забеге", "counter": "no_damage_60", "target": 1.0},
	{"id": "on_edge", "category": "Выживание", "title": "На грани", "desc": "Получи урон, останься с HP не выше 10% и выживи", "counter": "survived_on_edge", "target": 1.0},
	# --- Уровень и арсенал (6)
	{"id": "level_5", "category": "Уровень и арсенал", "title": "Пятый уровень", "desc": "Достигни 5 уровня за один забег", "counter": "level_best", "target": 5.0},
	{"id": "level_10", "category": "Уровень и арсенал", "title": "Десятый уровень", "desc": "Достигни 10 уровня за один забег", "counter": "level_best", "target": 10.0},
	{"id": "level_20", "category": "Уровень и арсенал", "title": "Двадцатый уровень", "desc": "Достигни 20 уровня за один забег", "counter": "level_best", "target": 20.0},
	{"id": "level_30", "category": "Уровень и арсенал", "title": "Тридцатый уровень", "desc": "Достигни 30 уровня за один забег", "counter": "level_best", "target": 30.0},
	{"id": "weapon_master", "category": "Уровень и арсенал", "title": "Мастер оружия", "desc": "Доведи любое оружие до максимального уровня", "counter": "weapon_maxed", "target": 1.0},
	{"id": "full_arsenal", "category": "Уровень и арсенал", "title": "Полный арсенал", "desc": "Собери в одном забеге 4 оружия", "counter": "weapons_owned_best", "target": 4.0},
	# --- Сундуки (6)
	{"id": "first_chest", "category": "Сундуки", "title": "Первый сундук", "desc": "Открой 1 сундук за всё время", "counter": "chests_total", "target": 1.0},
	{"id": "treasure_hunter", "category": "Сундуки", "title": "Кладоискатель", "desc": "Открой 10 сундуков за всё время", "counter": "chests_total", "target": 10.0},
	{"id": "chest_baron", "category": "Сундуки", "title": "Сундучный барон", "desc": "Открой 50 сундуков за всё время", "counter": "chests_total", "target": 50.0},
	{"id": "gold_glitter", "category": "Сундуки", "title": "Блеск золота", "desc": "Открой 1 редкий сундук", "counter": "rare_chests_total", "target": 1.0},
	{"id": "gold_mine", "category": "Сундуки", "title": "Золотая жила", "desc": "Открой 10 редких сундуков", "counter": "rare_chests_total", "target": 10.0},
	{"id": "jackpot", "category": "Сундуки", "title": "Джекпот", "desc": "Получи легендарный предмет из сундука", "counter": "legendary_from_chest", "target": 1.0},
	# --- Движение (5)
	{"id": "roll_1", "category": "Движение", "title": "Кувырок", "desc": "Сделай 1 перекат", "counter": "rolls_total", "target": 1.0},
	{"id": "dodger", "category": "Движение", "title": "Уклонист", "desc": "Сделай 100 перекатов", "counter": "rolls_total", "target": 100.0},
	{"id": "elusive", "category": "Движение", "title": "Неуловимый", "desc": "Уклонись от удара во время переката 10 раз", "counter": "dodge_rolls_total", "target": 10.0},
	{"id": "runner", "category": "Движение", "title": "Бегун", "desc": "Пробеги 1000 м за один забег", "counter": "distance_run_best_m", "target": 1000.0},
	{"id": "marathoner", "category": "Движение", "title": "Марафонец", "desc": "Пробеги 10000 м за всё время", "counter": "distance_total_m", "target": 10000.0},
	# --- Магазин и прогресс (4)
	{"id": "first_purchase", "category": "Магазин и прогресс", "title": "Первая покупка", "desc": "Соверши 1 покупку", "counter": "purchases_total", "target": 1.0},
	{"id": "regular_customer", "category": "Магазин и прогресс", "title": "Постоянный клиент", "desc": "Соверши 10 покупок", "counter": "purchases_total", "target": 10.0},
	{"id": "rich", "category": "Магазин и прогресс", "title": "Богач", "desc": "Накопи 1000 монет", "counter": "max_balance", "target": 1000.0},
	{"id": "collector", "category": "Магазин и прогресс", "title": "Коллекционер", "desc": "Соверши 50 покупок", "counter": "purchases_total", "target": 50.0},
	# --- Опыт, урон, оружие (5)
	{"id": "first_crystals", "category": "Опыт, урон и оружие", "title": "Первые кристаллы", "desc": "Собери 100 кристаллов опыта", "counter": "xp_orbs_total", "target": 100.0},
	{"id": "xp_thirst", "category": "Опыт, урон и оружие", "title": "Жажда опыта", "desc": "Собери 5000 кристаллов опыта", "counter": "xp_orbs_total", "target": 5000.0},
	{"id": "experienced", "category": "Опыт, урон и оружие", "title": "Опытный", "desc": "Набери 10000 опыта за один забег", "counter": "xp_run_best", "target": 10000.0},
	{"id": "damage_dealer", "category": "Опыт, урон и оружие", "title": "Разрушитель", "desc": "Нанеси 100000 урона за один забег", "counter": "damage_run_best", "target": 100000.0},
	{"id": "fish_day", "category": "Опыт, урон и оружие", "title": "Рыбный день", "desc": "Победи 50 врагов рыбомётом за всё время", "counter": "fish_kills_50", "target": 50.0},
]

var _meta: Node
var _dirty := false
var _save_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_meta = get_node_or_null("/root/Meta")
	if _meta != null:
		for def in DEFS:
			var cname := String(def["counter"])
			if not _meta.achievement_counters.has(cname):
				_meta.achievement_counters[cname] = 0.0


func _process(delta: float) -> void:
	if _save_timer > 0.0:
		_save_timer -= delta
		if _save_timer <= 0.0 and _dirty:
			flush()


func defs() -> Array:
	return DEFS


func def(id: String) -> Dictionary:
	for d in DEFS:
		if String(d["id"]) == id:
			return d
	return {}


func total_count() -> int:
	return DEFS.size()


func is_bool(counter_name: String) -> bool:
	return BOOL_COUNTERS.has(counter_name)


func is_best(counter_name: String) -> bool:
	return BEST_COUNTERS.has(counter_name)


func get_counter(counter_name: String) -> float:
	if _meta == null:
		_meta = get_node_or_null("/root/Meta")
	if _meta == null:
		return 0.0
	return float(_meta.achievement_counters.get(counter_name, 0.0))


func is_unlocked(id: String) -> bool:
	if _meta == null:
		_meta = get_node_or_null("/root/Meta")
	if _meta == null:
		return false
	return bool(_meta.achievements_unlocked.get(id, false))


func unlocked_count() -> int:
	var n := 0
	for d in DEFS:
		if is_unlocked(String(d["id"])):
			n += 1
	return n


## Sets or raises a counter, unlocks all achievements that reached their target
## and pays the reward once. Returns ids of newly unlocked achievements.
func check(counter_name: String, value: float) -> Array:
	if _meta == null:
		_meta = get_node_or_null("/root/Meta")
	if _meta == null:
		return []
	var old := float(_meta.achievement_counters.get(counter_name, 0.0))
	var next := value
	if is_bool(counter_name):
		next = 1.0 if value > 0.0 else 0.0
	elif is_best(counter_name):
		next = maxf(old, value)
	if is_equal_approx(old, next):
		return []
	_meta.achievement_counters[counter_name] = next
	_mark_dirty()
	var unlocked: Array = []
	for d in DEFS:
		if String(d["counter"]) != counter_name:
			continue
		var id := String(d["id"])
		if is_unlocked(id):
			continue
		if next >= float(d["target"]):
			_meta.achievements_unlocked[id] = true
			_meta.fish += REWARD_COINS
			unlocked.append(id)
	if not unlocked.is_empty():
		_meta.save()
		_dirty = false
		_save_timer = 0.0
		if _meta.has_signal("changed"):
			_meta.changed.emit()
		for id in unlocked:
			achievement_unlocked.emit(String(id))
	return unlocked


## Adds delta to an accumulating counter.
func add(counter_name: String, delta: float) -> Array:
	if delta == 0.0:
		return []
	var cur := get_counter(counter_name)
	if is_best(counter_name):
		return check(counter_name, maxf(cur, cur + delta))
	return check(counter_name, cur + delta)


func _mark_dirty() -> void:
	_dirty = true
	_save_timer = SAVE_DELAY


func flush() -> void:
	if _meta == null:
		_meta = get_node_or_null("/root/Meta")
	if _meta != null:
		_meta.save()
	_dirty = false
	_save_timer = 0.0


func get_progress(id: String) -> float:
	var d := def(id)
	if d.is_empty():
		return 0.0
	var cur := get_counter(String(d["counter"]))
	return clampf(cur / maxf(1.0, float(d["target"])), 0.0, 1.0)


func get_progress_text(id: String) -> String:
	var d := def(id)
	if d.is_empty():
		return ""
	var cname := String(d["counter"])
	var target := float(d["target"])
	var cur := minf(get_counter(cname), target)
	if cname == "survival_best_sec":
		return "%s / %s" % [GameConfig.format_timer(cur), GameConfig.format_timer(target)]
	if is_bool(cname):
		return "1 / 1" if cur >= 1.0 else "0 / 1"
	return "%d / %d" % [int(cur), int(target)]
