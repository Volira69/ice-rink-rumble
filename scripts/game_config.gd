class_name GameConfig
extends RefCounted
## Central balance table and pure formulas for "Ice Rink Rumble".

# --- Arena and player -------------------------------------------------------
# Arena bounds are static: Arena.configure(level) updates them per level.
static var ARENA_HALF := 300.0
static var PLAYER_BOUND := 299.0
static var ENEMY_BOUND := 299.0
const PLAYER_HP := 100.0
const PLAYER_SPEED := 5.0
const BASE_PICKUP_RADIUS := 3.4
const HURT_INVULNERABILITY := 0.5
const SHIELD_REGEN_DELAY := 2.0     # shield starts to restore after 2 s without damage
const SHIELD_REGEN_DURATION := 3.0  # full shield refill time after that delay
const ICE_ACCEL := 10.0             # acceleration on frozen ice
const ICE_FRICTION := 2.4           # slow glide decay on ice (m/s^2)
const BASE_CRIT_CHANCE := 0.05
const CRIT_MULTIPLIER := 2.0

# --- Sprint, dodge roll, stamina, level-up heal ------------------------------
const RUN_MULTIPLIER := 1.6
const MAX_STAMINA := 100.0
const STAMINA_REGEN := 25.0
const RUN_STAMINA_COST := 20.0
const ROLL_STAMINA_COST := 35.0
const ROLL_SPEED := 12.0
const GRAVITY := 14.0        # downward acceleration when falling off a ledge
const FALL_MAX_SPEED := 11.0 # terminal falling speed
const JUMP_SPEED := 6.6      # m/s upward for a ground jump
const AIR_JUMP_FACTOR := 0.92  # air jumps are a bit weaker
const JUMP_ITEM_ID := "spring_flippers"
const JUMP_ITEM_WEIGHT_DECAY := 0.28  # every next air-jump item is that much rarer
const ENEMY_SPEED_PHASE1_STEP_TIME := 30.0  # +1 m/s after 30 s of the level
const ENEMY_SPEED_PHASE2_STEP_TIME := 20.0  # phase 2: +1 m/s every 20 s
const ENEMY_SPEED_CAP := 13.0                # top speed of any enemy
const ROLL_DURATION := 0.25
const ROLL_COOLDOWN := 0.45
const ROLL_IFRAMES := 0.18
const LEVELUP_HEAL := 20.0

# --- Damage over time (poison, burn, lightning) and microwave ---------------
const DOT_POISON_STACK_DPS := 1.0      # one poison stack deals this much per second
const POISON_HIT_TIME := 3.0       # poison falls off if it is not renewed
const POISON_HIT_MAX_STACKS := 10
const BURN_HIT_TIME := 3.0
const SHOCK_HIT_TIME := 3.0
const MICROWAVE_EXCHANGES := 3     # trades per run before the microwave breaks
const MICROWAVE_RADIUS := 2.8

# --- Loot jars (small jugs with a little gold or XP) ------------------------
const JAR_COUNT := 40              # jugs scattered over every level
const JAR_COIN_MIN := 3
const JAR_COIN_MAX := 8
const JAR_XP_MIN := 5
const JAR_XP_MAX := 12
const JAR_USE_RADIUS := 2.2
const JAR_COLLIDER_RADIUS := 0.32

# --- Spawn ring around the hero (arena is 600x600 now) ----------------------
static var SPAWN_RING_PHASE1 := Vector2(30.0, 48.0)
static var SPAWN_RING_PHASE2 := Vector2(34.0, 56.0)
static var SPAWN_LOWLAND_LIMIT := 205.0

# --- Fish Launcher ----------------------------------------------------------
const WEAPON_NAME := "Рыбомёт"
const WEAPON_DAMAGE := 10.0
const WEAPON_SHOTS_PER_SECOND := 2.0
const WEAPON_RANGE := 8.0
const PROJECTILE_SPEED := 14.0

# --- XP / levels ------------------------------------------------------------
const XP_BASE := 100.0
const XP_EXPONENT := 1.3
const COMBO_WINDOW := 3.2
const COMBO_XP_BONUS_STEP := 0.02
const COMBO_XP_BONUS_CAP := 50
const DPS_WINDOW := 5.0

# --- Waves / phases ---------------------------------------------------------
const PHASE1_DURATION := 240.0
# Phase-1 mini-boss every minute and a random event every two minutes.
const PHASE1_MINIBOSS_INTERVAL := 60.0
const PHASE1_MINIBOSS_FIRST := 60.0
const EVENT_INTERVAL := 120.0
const EVENT_FIRST := 120.0
const SPAWN_INTERVAL := 3.0
const SPAWN_INTERVAL_PHASE2 := 3.6  # 20% slower spawning in phase 2
const SPAWN_COUNT_PHASE1 := 25  # base +10 from start
# Double wave surge in phase 1: when the level timer reaches 30 s left.
const SURGE_TRIGGER_TIME := 30.0
const SURGE_DURATION := 15.0
const SURGE_WAVE_MULT := 2
# --- Altar: marked pack of strong mobs; kill them all for an item -----------
const ALTAR_PACK_SIZE := 5
const ALTAR_PACK_KINDS := ["golem", "golem", "golem", "golem", "golem"]
const ALTAR_PACK_MODIFIER := "altar"
const ALTAR_PACK_HP_MULT := 3.5
const ALTAR_PACK_DAMAGE_MULT := 1.5
const ALTAR_PACK_XP_MULT := 4.0
const ALTAR_CHANNEL_TIME := 1.5
const ALTAR_ZONE_RADIUS := 4.5
const ALTAR_COLLIDER_RADIUS := 1.15
const ALTAR_SPAWN_DELAY := 0.5
const ALTAR_SPAWN_DIST_MIN := 7.5
const ALTAR_SPAWN_DIST_MAX := 9.0
const ALTAR_RESPAWN_DELAY_MIN := 35.0
const ALTAR_RESPAWN_DELAY_MAX := 55.0
const SPAWN_COUNT_PHASE2 := 50
const PHASE2_START_SCALE := 0.5
const PHASE2_GROWTH_PER_SECOND := 0.01
const MAX_ACTIVE_ENEMIES := 200
const START_ENEMY_CAP := 60          # first minute: never more than 60 enemies at once (x3 of the old 20)
const START_ENEMY_CAP_TIME := 60.0
const START_SPAWN_INTERVAL_MULT := 0.5  # first minute: waves arrive twice as often
const LEVEL1_ENEMY_CAP := 100
# Global multipliers for every enemy (all levels, including mini-bosses and the boss).
const ENEMY_HP_MULT := 2.0
const ENEMY_DAMAGE_MULT := 2.0

# --- Weather events ---------------------------------------------------------
const WEATHER_CALM_FIRST := 26.0
const WEATHER_CALM_BETWEEN := 24.0
const WEATHER_BLIZZARD_DURATION := 20.0
const WEATHER_CLEAR_FROST_DURATION := 18.0
const WEATHER_BLIZZARD_HERO_SPEED := 1.10
const WEATHER_BLIZZARD_ENEMY_SPEED := 0.80
const WEATHER_CLEAR_ENEMY_SPEED := 1.15
const WEATHER_CLEAR_XP_MULT := 1.15
const WEATHER_BLIZZARD_FOG_MULT := 2.4
const WEATHER_BLIZZARD_SNOW_MULT := 2.8

# --- Cursed snowmen ---------------------------------------------------------
const CURSED_SNOWMAN_COUNT := 12
const CURSED_CURSE_TIME := 60.0
const CURSED_DAMAGE_MULT := 0.80

# --- Ice Coloss boss phases -------------------------------------------------
const COLOSS_PHASE2_HP := 0.5
const COLOSS_PHASE3_HP := 0.2
const COLOSS_SHARD_COUNT := 4
const COLOSS_SHARD_RING := 3.8
const AVALANCHE_INTERVAL := 1.9
const AVALANCHE_WARNING := 1.0
const AVALANCHE_RADIUS := 2.6
const AVALANCHE_COUNT := 3
const AVALANCHE_DAMAGE_MULT := 0.55
const MIN_ACTIVE_ENEMIES_PHASE2 := 150
const PHASE2_REFILL_INTERVAL := 1.0
const PHASE2_REFILL_COUNT := 6
const PHASE2_ELITE_INTERVAL := 30.0
const PHASE2_BOSS_INTERVAL := 20.0
const PHASE2_BOSS_FIRST_TIME := 1.0     # first miniboss right at the start of phase 2
const PHASE2_BOSS_SECOND_TIME := 40.0   # second miniboss at the 40th second
const SUMMONER_INTERVAL := 4.5          # summoner modifier: spawns small mobs
const SUMMONER_COUNT := 2
const PORTAL_DELAY := 1.25

# --- Levels and the final boss ----------------------------------------------
# Interactables on the doubled 600 m map (boss lair keeps its own fixed set).
const FREE_CHEST_COUNT := 2
const ALTAR_COUNT := 2
const MERCHANT_COUNT := 2
const MICROWAVE_COUNT := 2
const TOWER_MIN := 12
const TOWER_MAX := 20
const LEVEL_COUNT := 4
const BOSS_KIND := "ice_coloss"
const LEVEL_TITLES := ["Заснеженный каток", "Лунная лощина", "Ледяные шпили", "Логово колосса"]
const LEVEL_DESCS := [
	"Дневной лёд: знакомый каток в окружении сосен.",
	"Сумерки: сиреневая луна, холодный свет и густые сосновые рощи.",
	"Сияние: бирюзовое небо и заросли светящихся ледяных шпилей.",
	"Ледяная арена 100×100: ты и Ледяной колосс. Один на один.",
]
const FINAL_WAVE_MAX_ENEMIES := 200
const FINAL_WAVE_SCALE_MULT := 3.0
const FINAL_WAVE_FISH_MULT := 3.0
const FINAL_WAVE_SPAWN_COUNT := 18
const FINAL_WAVE_DEATH_FISH_KEEP := 0.5

# --- Modified enemies -------------------------------------------------------
const MODIFIER_CHANCE_PHASE1 := 0.24
const MODIFIER_CHANCE_PHASE2 := 0.34
const ELITE_HP_MULT := 3.0
const ELITE_DAMAGE_MULT := 2.0
const ELITE_XP_MULT := 5.0
const FIRE_TRAIL_INTERVAL := 0.55
const FIRE_TRAIL_LIFE := 3.2
const FIRE_TRAIL_RADIUS := 0.72
const FIRE_TRAIL_DAMAGE := 4.0
const ICE_TOUCH_TIME := 1.8
const ICE_TOUCH_FACTOR := 0.62
const POISON_DPS := 2.0
const POISON_TIME := 4.0
const ELECTRIC_RANGE := 6.2
const ELECTRIC_COOLDOWN := 2.8
const ELECTRIC_CHAIN_RADIUS := 5.0
const ELECTRIC_CHAIN_DAMAGE_MULT := 0.25

# --- Chests / progression ---------------------------------------------------
const CHEST_PICKUP_RADIUS := 1.15
const CHEST_INITIAL_COUNT := 4
const CHEST_RESPAWN_INTERVAL := 28.0
const CHEST_RESPAWN_INTERVAL_PHASE2 := 22.0
const MAX_CHESTS := 6
# Blue mob: 0.5% chance on every normal spawn, gives x4 experience.
const BLUE_MOB_CHANCE := 0.005
# Hidden chest carrier: looks like a normal mob, drops a chest on death.
const CHEST_CARRIER_CHANCE := 0.01
# Sliding down a slope (Ctrl): free of stamina, uses the terrain slope.
const SLIDE_MIN_SLOPE := 0.08      # rise / run; ramps are ~0.29
const SLIDE_MAX_SPEED := 9.5       # m/s at full slide
const SLIDE_ACCEL := 9.0           # m/s^2 base (scaled by steepness)
const SLIDE_DECAY := 7.0           # m/s^2 slow-down on flat ground
# Passive HP regeneration: 10 HP per minute by default.
const BASE_REGEN_PER_MIN := 10.0
const BASE_REGEN := BASE_REGEN_PER_MIN / 60.0
# Totems of onslaught: interactables that raise the enemy spawn rate by
# +1 enemy per second each. Limited amount on every level.
const SWARM_TOTEMS_PER_LEVEL := 6
const SWARM_TOTEM_ENEMIES_PER_SEC := 1.0
const CHEST_ELITE_DROP_CHANCE := 0.32
const CHEST_WEAPON_DROP_CHANCE := 0.45
const RARE_CHEST_CHANCE := 0.24
const RARE_CHEST_ELITE_CHANCE := 0.35
const RARE_CHEST_BOSS_CHANCE := 0.6
const RARE_CHEST_BONUS_CHANCE := 0.4
const RARE_CHEST_RARITIES := ["rare", "epic", "legendary"]

# --- Coins (run-only currency, never saved between runs) --------------------
const COIN_CHEST_BASE_COST := 15
const COIN_CHEST_COST_STEP := 10
const COIN_CHEST_MAX_COST := 150
const COIN_SELLER_RADIUS := 2.9
const COIN_MERCHANT_OFFERS := 3
const COIN_DROP_BY_KIND := {
	"slime": 1, "bat": 1, "golem": 3,
	"snow_shaman": 2, "slime_divider": 2, "ice_golem": 4, "shield_bearer": 3,
	"polar_bear": 8, "walrus_king": 12, "ice_shaman": 10, "crab_king": 14, "snow_queen": 12, "ice_coloss": 25,
}
const COIN_PRICE_BY_RARITY := {
	"common": 20, "uncommon": 35, "rare": 55, "epic": 85, "legendary": 130,
}

# --- Enemy types ------------------------------------------------------------
const ENEMY_SLIME := "slime"
const ENEMY_BAT := "bat"
const ENEMY_GOLEM := "golem"
const ENEMY_POLAR_BEAR := "polar_bear"
const ENEMY_WALRUS_KING := "walrus_king"
const ENEMY_ICE_COLOSS := "ice_coloss"
const ENEMY_ICE_SHARD := "ice_shard"
const ENEMY_SNOW_SHAMAN := "snow_shaman"
const ENEMY_SLIME_DIVIDER := "slime_divider"
const ENEMY_ICE_GOLEM := "ice_golem"
const ENEMY_SHIELD_BEARER := "shield_bearer"
const ENEMY_ICE_SHAMAN := "ice_shaman"
const ENEMY_CRAB_KING := "crab_king"
const ENEMY_SNOW_QUEEN := "snow_queen"

const ENEMIES := {
	"slime": {
		"title": "Слизень",
		"hp": 20.0,
		"damage": 5.0,
		"speed": 2.0,
		"xp": 5,
		"radius": 0.55,
		"contact_padding": 0.42,
		"attack_interval": 0.8,
		"scene": "",
		"animation": "idle",
		"anim_speed": 1.0,
		"model_scale": 0.8,
		"marker_y": 1.12,
		"knockback_resist": 1.0,
		"fx_color": Color("#7dff8e"),
	},
	"bat": {
		"title": "Фиолетовая мышь-вампир",
		"hp": 15.0,
		"damage": 8.0,
		"speed": 4.0,
		"xp": 8,
		"radius": 0.5,
		"contact_padding": 0.42,
		"attack_interval": 0.7,
		"scene": "",
		"animation": "fly",
		"anim_speed": 1.25,
		"model_scale": 0.92,
		"marker_y": 1.82,
		"knockback_resist": 0.8,
		"fx_color": Color("#d98aff"),
	},
	"golem": {
		"title": "Каменный голем",
		"hp": 80.0,
		"damage": 15.0,
		"speed": 1.5,
		"xp": 20,
		"radius": 0.9,
		"contact_padding": 0.55,
		"attack_interval": 1.2,
		"scene": "",
		"animation": "walk",
		"anim_speed": 1.0,
		"model_scale": 0.9,
		"marker_y": 2.55,
		"knockback_resist": 0.35,
		"fx_color": Color("#b9c6d8"),
		"telegraph": true,
	},
	"polar_bear": {
		"title": "Полярный медведь",
		"boss": true,
		"hp": 520.0,
		"damage": 22.0,
		"speed": 2.25,
		"xp": 150,
		"radius": 1.1,
		"contact_padding": 0.7,
		"attack_interval": 1.0,
		"scene": "res://assets/models/polar_bear.glb",
		"animation": "walk",
		"anim_speed": 1.15,
		"model_scale": 1.0,
		"marker_y": 2.55,
		"knockback_resist": 0.15,
		"fx_color": Color("#d8f2ff"),
		"telegraph": true,
	},
	"walrus_king": {
		"title": "Король Моржей",
		"boss": true,
		"hp": 820.0,
		"damage": 28.0,
		"speed": 1.55,
		"xp": 260,
		"radius": 1.25,
		"contact_padding": 0.8,
		"attack_interval": 1.3,
		"scene": "res://assets/models/walrus_king.glb",
		"animation": "walk",
		"anim_speed": 0.9,
		"model_scale": 1.0,
		"marker_y": 2.95,
		"knockback_resist": 0.1,
		"fx_color": Color("#ffd37a"),
		"telegraph": true,
	},
	"ice_coloss": {
		"title": "Ледяной колосс",
		"boss": true,
		"hp": 24000.0,
		"damage": 126.0,
		"speed": 1.9,
		"xp": 600,
		"radius": 2.3,
		"contact_padding": 1.25,
		"attack_interval": 1.5,
		"scene": "",
		"animation": "walk",
		"anim_speed": 0.85,
		"model_scale": 2.35,
		"marker_y": 6.5,
		"knockback_resist": 0.02,
		"fx_color": Color("#9fe8ff"),
		"telegraph": true,
	},
	# Ice Coloss phase-2 summons: small crystal minions.
	"ice_shard": {
		"title": "Ледяной осколок",
		"hp": 900.0,
		"damage": 42.0,
		"speed": 3.4,
		"xp": 40,
		"radius": 0.62,
		"contact_padding": 0.45,
		"attack_interval": 1.0,
		"scene": "",
		"model_scale": 1.0,
		"marker_y": 1.85,
		"knockback_resist": 0.35,
		"fx_color": Color("#9fe8ff"),
		"telegraph": true,
	},
	# --- New regular enemies (procedural models, no .glb) --------------------
	"snow_shaman": {
		"title": "Снежный шаман",
		"hp": 46.0,
		"damage": 9.0,
		"speed": 2.3,
		"xp": 14,
		"radius": 0.62,
		"contact_padding": 0.45,
		"attack_interval": 0.9,
		"scene": "",
		"model_scale": 1.0,
		"marker_y": 2.3,
		"knockback_resist": 0.9,
		"fx_color": Color("#8fd8ff"),
		"ranged": true, "throw_range": 10.0, "throw_cd": 2.6, "throw_count": 1,
		"snowball_radius": 1.15, "snowball_slow": 1.0,
	},
	"slime_divider": {
		"title": "Слизень-делитель",
		"hp": 75.0,
		"damage": 11.0,
		"speed": 1.7,
		"xp": 16,
		"radius": 0.8,
		"contact_padding": 0.5,
		"attack_interval": 0.9,
		"scene": "",
		"model_scale": 1.0,
		"marker_y": 1.55,
		"knockback_resist": 0.7,
		"fx_color": Color("#6dffb0"),
		"split_into": "slime", "split_count": 2,
	},
	"ice_golem": {
		"title": "Ледяной голем",
		"hp": 95.0,
		"damage": 16.0,
		"speed": 1.6,
		"xp": 24,
		"radius": 0.92,
		"contact_padding": 0.55,
		"attack_interval": 1.2,
		"scene": "",
		"model_scale": 1.0,
		"marker_y": 2.35,
		"knockback_resist": 0.35,
		"fx_color": Color("#9fe8ff"),
		"telegraph": true,
		"death_explode_radius": 2.6, "death_explode_damage": 18.0,
	},
	"shield_bearer": {
		"title": "Щитоносец",
		"hp": 55.0,
		"damage": 12.0,
		"speed": 1.9,
		"xp": 18,
		"radius": 0.7,
		"contact_padding": 0.5,
		"attack_interval": 1.0,
		"scene": "",
		"model_scale": 1.0,
		"marker_y": 2.1,
		"knockback_resist": 0.6,
		"fx_color": Color("#bfe9ff"),
		"shield_charges": 1,
	},
	# --- New mini-bosses ------------------------------------------------------
	"ice_shaman": {
		"title": "Ледяной шаман",
		"boss": true,
		"hp": 680.0,
		"damage": 26.0,
		"speed": 1.7,
		"xp": 240,
		"radius": 1.15,
		"contact_padding": 0.7,
		"attack_interval": 1.1,
		"scene": "",
		"model_scale": 1.0,
		"marker_y": 3.3,
		"knockback_resist": 0.15,
		"fx_color": Color("#7fe3ff"),
		"ranged": true, "throw_range": 11.0, "throw_cd": 2.3, "throw_count": 3,
		"snowball_radius": 1.45, "snowball_slow": 0.7,
	},
	"crab_king": {
		"title": "Король-краб",
		"boss": true,
		"hp": 900.0,
		"damage": 30.0,
		"speed": 1.8,
		"xp": 300,
		"radius": 1.35,
		"contact_padding": 0.8,
		"attack_interval": 1.2,
		"scene": "",
		"model_scale": 1.0,
		"marker_y": 2.2,
		"knockback_resist": 0.1,
		"fx_color": Color("#ff9a6b"),
		"telegraph": true,
	},
	"snow_queen": {
		"title": "Снежная королева",
		"boss": true,
		"hp": 760.0,
		"damage": 25.0,
		"speed": 1.5,
		"xp": 280,
		"radius": 1.1,
		"contact_padding": 0.7,
		"attack_interval": 1.2,
		"scene": "",
		"model_scale": 1.0,
		"marker_y": 3.9,
		"knockback_resist": 0.12,
		"fx_color": Color("#dff3ff"),
		"ranged": true, "throw_range": 11.0, "throw_cd": 2.8, "throw_count": 5,
		"snowball_radius": 1.55, "snowball_slow": 0.6,
	},
}

const SPAWN_WEIGHTS_PHASE1 := {"slime": 0.56, "bat": 0.24, "golem": 0.03, "snow_shaman": 0.09, "slime_divider": 0.05, "shield_bearer": 0.03}
const SPAWN_WEIGHTS_PHASE2 := {"slime": 0.42, "bat": 0.26, "golem": 0.10, "snow_shaman": 0.10, "slime_divider": 0.07, "shield_bearer": 0.05}
const MINIBOSS_ORDER := ["polar_bear", "walrus_king", "ice_shaman", "crab_king", "snow_queen"]

# --- Modifiers --------------------------------------------------------------
const MODIFIERS := {
	"fire": {
		"title": "Огненный", "color": Color("#ff8a3d"), "xp_mult": 2.0, "weight": 26.0,
		"rarity": "common", "effect": "Оставляет огненный след",
	},
	"ice": {
		"title": "Ледяной", "color": Color("#7fe3ff"), "xp_mult": 2.0, "weight": 24.0,
		"rarity": "common", "effect": "Замедляет при касании",
	},
	"electric": {
		"title": "Электрический", "color": Color("#ffe45c"), "xp_mult": 3.0, "weight": 18.0,
		"rarity": "rare", "effect": "Цепная молния",
	},
	"poison": {
		"title": "Ядовитый", "color": Color("#8dff6b"), "xp_mult": 3.0, "weight": 18.0,
		"rarity": "rare", "effect": "Урон по времени",
	},
	"elite": {
		"title": "Элита", "color": Color("#ffd166"), "xp_mult": 5.0, "weight": 14.0,
		"rarity": "legendary", "effect": "×3 HP, ×2 урон, светящийся контур",
	},
	# Rare golden mob: same stats as a normal one, but it pays x4 coins.
	"golden": {
		"title": "Золотой", "color": Color("#ffd54a"), "xp_mult": 2.5, "weight": 5.0,
		"rarity": "legendary", "effect": "×4 монеты с врага",
	},
	# Altar pack member: strong mob with a violet ring and a crown. It only
	# comes from the altar (weight 0, never rolled randomly).
	"altar": {
		"title": "Избранник алтаря", "color": Color("#d06bff"), "xp_mult": 4.0, "weight": 0.0,
		"rarity": "epic", "effect": "Сильный моб из пачки алтаря",
	},
	# Rare blue mob: rolled by its own 0.5% chance, never from this table
	# (weight 0). It looks blue and gives x4 experience.
	"blue": {
		"title": "Синий", "color": Color("#49a8ff"), "xp_mult": 4.0, "weight": 0.0,
		"rarity": "epic", "effect": "×4 опыта",
	},
	# Summoner: keeps calling small mobs around itself.
	"summoner": {
		"title": "Призыватель", "color": Color("#6be0a8"), "xp_mult": 3.0, "weight": 12.0,
		"rarity": "rare", "effect": "Призывает мелких мобов",
	},
}

# --- Rarities ---------------------------------------------------------------
# tier drives the Lucky Paw bonus for level-up rolls, item_weight drives chests.
const RARITIES := {
	"common": {"title": "ОБЫЧНОЕ", "color": Color("#dbe9f7"), "tier": 0.0, "roll_weight": 16.0, "item_weight": 42.0},
	"uncommon": {"title": "НЕОБЫЧНОЕ", "color": Color("#5fe08a"), "tier": 1.0, "roll_weight": 12.0, "item_weight": 28.0},
	"rare": {"title": "РЕДКОЕ", "color": Color("#63b8ff"), "tier": 2.0, "roll_weight": 10.0, "item_weight": 18.0},
	"epic": {"title": "ЭПИЧЕСКОЕ", "color": Color("#c79bff"), "tier": 3.0, "roll_weight": 8.0, "item_weight": 9.0},
	"legendary": {"title": "ЛЕГЕНДАРНОЕ", "color": Color("#ffad4a"), "tier": 4.0, "roll_weight": 7.0, "item_weight": 3.0},
}

# --- Upgrades ---------------------------------------------------------------
const UPGRADES := [
	{
		"id": "damage", "title": "Острый плавник", "rarity": "common",
		"desc": "+10% к урону всего оружия", "icon": "damage", "accent": Color("#ff9165"),
	},
	{
		"id": "attack_speed", "title": "Быстрый заброс", "rarity": "common",
		"desc": "+15% к скорости атаки всего оружия", "icon": "attack_speed", "accent": Color("#ffd25e"),
	},
	{
		"id": "max_hp", "title": "Тёплый шарф", "rarity": "common",
		"desc": "+20 к максимальному здоровью и лечение на 20 HP", "icon": "max_hp", "accent": Color("#ff6b8b"),
	},
	{
		"id": "move_speed", "title": "Скользкий лёд", "rarity": "uncommon",
		"desc": "+10% к скорости передвижения", "icon": "move_speed", "accent": Color("#7de3ff"),
	},
	{
		"id": "projectiles", "title": "Стайный залп", "rarity": "epic",
		"desc": "+1 снаряд в каждом залпе Рыбомёта", "icon": "projectiles", "accent": Color("#67e8f9"),
	},
	{
		"id": "pierce", "title": "Острый лёд", "rarity": "rare",
		"desc": "Снаряды Рыбомёта пробивают +1 врага", "icon": "pierce", "accent": Color("#b09aff"),
	},
	{
		"id": "pickup", "title": "Рыбий магнит", "rarity": "common",
		"desc": "+30% к радиусу подбора опыта", "icon": "pickup", "accent": Color("#86efac"),
	},
]

# --- Passive items (chest rewards, permanent for the run) -------------------
const DEATH_BOMB_RADIUS := 2.4

const ITEM_ORDER := [
	"warm_gloves", "scarf", "fish_stock", "ice_crystal", "snow_shield", "magnet",
	"skates", "sharp_beak", "fish_fat", "lucky_paw", "golden_fish",
	"fish_scale", "felt_boots", "fish_soup", "bell", "whetstone", "hot_tea",
	"wind_coat", "ice_pick", "fox_fur", "glass_lens", "lucky_button",
	"iron_feather", "frost_salt", "hunter_charm", "warm_heart", "polar_star",
	"double_hook", "giant_heart", "royal_feather",
	"warm_spring", "vampire_fang", "thorn_ice", "mirror_scale", "bouncy_ice",
	"ice_shield", "shield_ward", "great_aegis",
	"spring_flippers",
	"ice_rockets", "venom_fang", "toxic_slime", "ember_heart", "static_charge", "rot_mold",
]

# "cost" > 0 means the item is locked until bought in the meta shop.
# Every item has its own unique effect: no two items boost the same stat.
const PASSIVE_ITEMS := {
	"warm_gloves": {
		"title": "Тёплые перчатки", "icon": "damage", "accent": Color("#ff9165"), "rarity": "common",
		"effect": "damage", "value": 0.1, "desc": "+10% к урону всего оружия",
	},
	"scarf": {
		"title": "Шарф", "icon": "move_speed", "accent": Color("#ff7f9f"), "rarity": "uncommon",
		"effect": "move_speed", "value": 0.15, "desc": "+15% к скорости передвижения",
	},
	"fish_stock": {
		"title": "Запас рыбы", "icon": "max_hp", "accent": Color("#59e58a"), "rarity": "common",
		"effect": "max_hp", "value": 20.0, "desc": "+20 к максимальному HP",
	},
	"ice_crystal": {
		"title": "Ледяной кристалл", "icon": "damage", "accent": Color("#c79bff"), "rarity": "epic",
		"effect": "crit", "value": 0.1, "desc": "+10% к шансу крита (×2 урон)",
	},
	"snow_shield": {
		"title": "Снежный щит", "icon": "max_hp", "accent": Color("#7fdcff"), "rarity": "rare",
		"effect": "armor", "value": 5.0, "desc": "+5 брони", "cost": 90,
	},
	"magnet": {
		"title": "Магнит", "icon": "pickup", "accent": Color("#86efac"), "rarity": "common",
		"effect": "pickup", "value": 0.25, "desc": "+25% к радиусу подбора",
	},
	"skates": {
		"title": "Ледяные коньки", "icon": "attack_speed", "accent": Color("#7de3ff"), "rarity": "common",
		"effect": "attack_speed", "value": 0.1, "desc": "+10% к скорости атаки",
	},
	"sharp_beak": {
		"title": "Острый клюв", "icon": "pierce", "accent": Color("#ffcf6a"), "rarity": "rare",
		"effect": "crit_damage", "value": 0.3, "desc": "+30% к урону критических ударов любого оружия",
	},
	"fish_fat": {
		"title": "Рыбный жир", "icon": "max_hp", "accent": Color("#ffb25c"), "rarity": "uncommon",
		"effect": "regen", "value": 1.0, "desc": "+1 HP/сек регенерации",
	},
	"lucky_paw": {
		"title": "Счастливая лапа", "icon": "projectiles", "accent": Color("#ffd166"), "rarity": "epic",
		"effect": "luck", "value": 0.15, "desc": "+15% к шансу редкого улучшения", "cost": 150,
	},
	"golden_fish": {
		"title": "Золотая рыбка", "icon": "damage", "accent": Color("#ffad4a"), "rarity": "legendary",
		"effect": "coin_gain", "value": 0.3, "desc": "+30% монет с каждого врага", "cost": 260,
	},
	# --- Locked by default: unlock each one separately in the shop -------------
	"fish_scale": {
		"title": "Рыбья чешуя", "icon": "max_hp", "accent": Color("#8fd3ff"), "rarity": "common",
		"effect": "dodge", "value": 0.08, "desc": "Уклонение: 8% шанс не получить урон", "cost": 70,
	},
	"felt_boots": {
		"title": "Валенки", "icon": "move_speed", "accent": Color("#9be7c4"), "rarity": "common",
		"effect": "roll_cooldown", "value": 0.2, "desc": "Перекат восстанавливается на 20% быстрее", "cost": 65,
	},
	"fish_soup": {
		"title": "Уха", "icon": "max_hp", "accent": Color("#ffb37a"), "rarity": "common",
		"effect": "kill_heal", "value": 0.5, "desc": "+0.5 HP за каждое убийство врага", "cost": 65,
	},
	"bell": {
		"title": "Колокольчик", "icon": "pickup", "accent": Color("#a8e6ff"), "rarity": "common",
		"effect": "ability_rate", "value": 0.2, "desc": "+20% к скорости перезарядки способностей", "cost": 60,
	},
	"whetstone": {
		"title": "Точильный камень", "icon": "damage", "accent": Color("#ffa07a"), "rarity": "common",
		"effect": "ability_damage", "value": 0.2, "desc": "+20% к урону способностей", "cost": 80,
	},
	"hot_tea": {
		"title": "Горячий чай", "icon": "attack_speed", "accent": Color("#ffcf6a"), "rarity": "common",
		"effect": "max_stamina", "value": 20.0, "desc": "+20 к запасу выносливости", "cost": 70,
	},
	"wind_coat": {
		"title": "Ветровка", "icon": "move_speed", "accent": Color("#7de3ff"), "rarity": "uncommon",
		"effect": "roll_stamina", "value": 0.25, "desc": "Перекат тратит на 25% меньше выносливости", "cost": 115,
	},
	"ice_pick": {
		"title": "Ледоруб", "icon": "pierce", "accent": Color("#9ad8ff"), "rarity": "uncommon",
		"effect": "slow_hit", "value": 0.3, "desc": "Удары любого оружия замедляют врагов на 30% (1.5 с)", "cost": 120,
	},
	"fox_fur": {
		"title": "Лисий мех", "icon": "max_hp", "accent": Color("#ff9d6b"), "rarity": "uncommon",
		"effect": "stamina_regen", "value": 0.3, "desc": "+30% к восстановлению выносливости", "cost": 125,
	},
	"glass_lens": {
		"title": "Стеклянная лупа", "icon": "pickup", "accent": Color("#9be7ff"), "rarity": "uncommon",
		"effect": "xp_gain", "value": 0.15, "desc": "+15% к получаемому опыту", "cost": 110,
	},
	"lucky_button": {
		"title": "Счастливая пуговка", "icon": "luck", "accent": Color("#ffe08a"), "rarity": "uncommon",
		"effect": "roll_iframes", "value": 0.08, "desc": "+0.08 с неуязвимости при перекате", "cost": 105,
	},
	"iron_feather": {
		"title": "Железное перо", "icon": "pierce", "accent": Color("#b09aff"), "rarity": "rare",
		"effect": "pierce", "value": 1.0, "desc": "+1 пробивание любым оружием", "cost": 165,
	},
	"frost_salt": {
		"title": "Морозная соль", "icon": "attack_speed", "accent": Color("#8be8ff"), "rarity": "rare",
		"effect": "thorns", "value": 8.0, "desc": "Шипы: враг, ударивший героя, получает 8 урона", "cost": 170,
	},
	"hunter_charm": {
		"title": "Охотничий амулет", "icon": "damage", "accent": Color("#ffab7a"), "rarity": "rare",
		"effect": "elite_damage", "value": 0.25, "desc": "+25% урона по элитным врагам, мини-боссам и боссам", "cost": 175,
	},
	"warm_heart": {
		"title": "Тёплое сердце", "icon": "max_hp", "accent": Color("#ff7f9f"), "rarity": "rare",
		"effect": "levelup_heal", "value": 15.0, "desc": "+15 HP к лечению при повышении уровня", "cost": 160,
	},
	"polar_star": {
		"title": "Полярная звезда", "icon": "luck", "accent": Color("#ffe9a8"), "rarity": "rare",
		"effect": "death_bomb", "value": 10.0, "desc": "Взрыв при убийстве врага: 10 урона врагам в радиусе 2.4 м", "cost": 185,
	},
	"double_hook": {
		"title": "Двойной крючок", "icon": "projectiles", "accent": Color("#67e8f9"), "rarity": "epic",
		"effect": "damage", "value": 0.2, "desc": "+20% к урону всего оружия", "cost": 250,
	},
	"giant_heart": {
		"title": "Сердце великана", "icon": "max_hp", "accent": Color("#ff8a8a"), "rarity": "epic",
		"effect": "revive", "value": 1.0, "desc": "Второй шанс: раз за забег при смертельном ударе герой возвращается с 50% HP", "cost": 230,
	},
	"royal_feather": {
		"title": "Перо императорского пингвина", "icon": "fish", "accent": Color("#ffcf5c"), "rarity": "legendary",
		"effect": "heal_bonus", "value": 0.4, "desc": "+40% ко всему лечению", "cost": 360,
	},
	# --- HP regeneration, lifesteal, frost thorns and ricochets ----------------
	"warm_spring": {
		"title": "Тёплый источник", "icon": "max_hp", "accent": Color("#8dffb0"), "rarity": "uncommon",
		"effect": "regen_mult", "value": 0.5, "desc": "+50% к регенерации HP",
	},
	"vampire_fang": {
		"title": "Клык вампира", "icon": "damage", "accent": Color("#ff6b8b"), "rarity": "rare",
		"effect": "lifesteal", "value": 0.06, "desc": "Похищение HP: 6% нанесённого урона возвращается в здоровье",
	},
	"thorn_ice": {
		"title": "Колючий лёд", "icon": "pierce", "accent": Color("#9fe8ff"), "rarity": "rare",
		"effect": "thorns_freeze", "value": 6.0, "desc": "Шипы-мороз: коснувшийся героя враг получает 6 урона и замедляется на 2 с",
	},
	"mirror_scale": {
		"title": "Зеркальная чешуйка", "icon": "projectiles", "accent": Color("#8fd3ff"), "rarity": "epic",
		"effect": "armor", "value": 8.0, "desc": "+8 брони",
	},
	"bouncy_ice": {
		"title": "Упругий лёд", "icon": "ice_net", "accent": Color("#7de3ff"), "rarity": "epic",
		"effect": "crit", "value": 0.1, "desc": "+10% к шансу критического удара любого оружия",
	},
	# --- Shield: absorbs damage before HP, shown next to the HP bar ----------
	"ice_shield": {
		"title": "Ледяной щит", "icon": "max_hp", "accent": Color("#7fdcff"), "rarity": "rare",
		"effect": "shield", "value": 15.0, "desc": "+15 к щиту (щит поглощает урон раньше здоровья)",
	},
	"shield_ward": {
		"title": "Морозный оберег", "icon": "ice_net", "accent": Color("#9fe8ff"), "rarity": "epic",
		"effect": "shield_regen", "value": 2.0, "value2": 6.0, "desc": "Регенерация щита +2 в секунду, +6 к щиту",
	},
	"great_aegis": {
		"title": "Великий панцирь", "icon": "max_hp", "accent": Color("#8fd3ff"), "rarity": "epic",
		"effect": "shield_mult", "value": 0.25, "value2": 10.0, "desc": "+10 к щиту и +25% к общему количеству щита",
	},
	# --- Air jumps: no limit, but every next one is rarer --------------------
	"spring_flippers": {
		"title": "Пружинные ласты", "icon": "move_speed", "accent": Color("#8dffb0"), "rarity": "common",
		"effect": "extra_jumps", "value": 1.0, "desc": "+1 прыжок в воздухе (без лимита; каждый следующий всё реже)",
	},
	# --- Damage over time and homing rockets ---------------------------------
	"venom_fang": {
		"title": "Ядовитый клык", "icon": "ice_net", "accent": Color("#7dff6a"), "rarity": "rare",
		"effect": "poison_hit", "value": 1.0, "desc": "Удары оружия отравляют: 1 урон/с за стак, до 10 стаков, 3 с. Без нового яда яд спадает",
	},
	"toxic_slime": {
		"title": "Токсичная слизь", "icon": "fish", "accent": Color("#a8e05f"), "rarity": "epic",
		"effect": "poison_damage", "value": 0.25, "desc": "+25% к урону ядом",
	},
	"ember_heart": {
		"title": "Тлеющий уголёк", "icon": "bomb", "accent": Color("#ff9a3d"), "rarity": "rare",
		"effect": "burn_hit", "value": 4.0, "desc": "Удары поджигают врага: 4 урона/с в течение 3 с (новое попадание обновляет горение)",
	},
	"static_charge": {
		"title": "Заряженная льдинка", "icon": "attack_speed", "accent": Color("#ffe066"), "rarity": "rare",
		"effect": "shock_hit", "value": 5.0, "desc": "Удары бьют молнией: 5 урона/с в течение 3 с (новое попадание обновляет удар)",
	},
	"rot_mold": {
		"title": "Проклятая плесень", "icon": "luck", "accent": Color("#b388ff"), "rarity": "epic",
		"effect": "dot_overload", "value": 0.2, "desc": "Если на враге больше 3 дебафов, весь урон ядом, горением и молнией +20%",
	},
	"ice_rockets": {
		"title": "Ледяные ракеты", "icon": "projectiles", "accent": Color("#9fe8ff"), "rarity": "uncommon",
		"effect": "rockets", "value": 0.5, "desc": "Запускает 5 самонаводящихся ракет: 5 урона каждая, перезарядка 3 с. Копия даёт +1 ракету",
	},
}

# --- Extra weapons (fire automatically on cooldown) -------------------------
const EXTRA_WEAPON_ORDER := ["ice_breath", "penguin_cry", "ice_net", "snowball", "beak_sword", "penguin_bomb", "penguin_flock", "frost_aura", "fire_staff", "ice_staff", "shock_staff", "lightning_staff", "flock_staff", "bone_throw", "dagger_fan", "boomerang", "summon_staff", "sticky_snowball",
	"bear_roar", "bear_maul", "bear_blizzard",
	"walrus_slide", "walrus_call", "walrus_ice",
	"seal_splash", "seal_fish", "seal_pool",
	"leopard_pounce", "leopard_pack", "leopard_fangs",
	"owl_gale", "owl_dive", "owl_flock",
	"hare_hop", "hare_nuts", "hare_ears",
	"fox_sparks", "fox_cinder", "fox_heat",
	"beluga_sonar", "beluga_jet", "beluga_chorus",
	"narwhal_spiral", "narwhal_swirl", "narwhal_whirlpool",
	"yeti_avalanche", "yeti_ally", "yeti_frost"]
# Extra weapons slots per run (on top of the starting Rybomyot).
const EXTRA_WEAPON_SLOTS := 3

const EXTRA_WEAPONS := {
	"ice_breath": {
		"title": "Ледяное дыхание", "icon": "attack_speed", "accent": Color("#7fe3ff"), "rarity": "uncommon",
		"desc": "Конус холода: ранит и замедляет врагов",
		"cooldown": 2.4, "damage": 16.0, "range": 4.8, "angle": 62.0, "slow": 0.55, "slow_time": 1.8, "cost": 70,
	},
	"penguin_cry": {
		"title": "Пингвиний крик", "icon": "damage", "accent": Color("#ffd166"), "rarity": "rare",
		"desc": "Волна вокруг героя: ранит и отталкивает врагов",
		"cooldown": 5.0, "damage": 22.0, "radius": 3.9, "knockback": 2.3, "cost": 130,
	},
	"ice_net": {
		"title": "Ледяная сеть", "icon": "ice_net", "accent": Color("#8fdcff"), "rarity": "rare",
		"desc": "Зона холода вокруг героя: сильно замедляет и ранит",
		"cooldown": 4.4, "damage": 10.0, "radius": 3.4, "slow": 0.45, "slow_time": 1.6, "cost": 110,
	},
	"snowball": {
		"title": "Снежкомёт", "icon": "projectiles", "accent": Color("#bfe9ff"), "rarity": "uncommon",
		"desc": "Снежки по дуге: взрыв по площади и лёгкое замедление",
		"cooldown": 1.7, "damage": 14.0, "range": 8.5, "explosion_radius": 1.7, "slow": 0.65, "slow_time": 1.2, "cost": 80,
	},
	"beak_sword": {
		"title": "Клюв-меч", "icon": "beak_sword", "accent": Color("#ffb25c"), "rarity": "epic",
		"desc": "Ближний бой: широкий конусный удар клювом",
		"cooldown": 1.1, "damage": 22.0, "range": 2.8, "angle": 100.0, "knockback": 0.55, "cost": 120,
	},
	"penguin_bomb": {
		"title": "Пингвинья бомба", "icon": "bomb", "accent": Color("#ff8a3d"), "rarity": "epic",
		"desc": "Бросает яйцо-бомбу: мощный взрыв по площади",
		"cooldown": 5.5, "damage": 52.0, "radius": 3.3, "throw_range": 6.5, "fuse": 1.0, "cost": 180,
	},
	"penguin_flock": {
		"title": "Пингвинья стая", "icon": "fish", "accent": Color("#9fe8ff"), "rarity": "rare",
		"desc": "3 орбитальные рыбки вокруг героя на 6 с: ранят врагов при касании",
		"cooldown": 8.0, "damage": 9.0, "count": 3, "radius": 2.2, "duration": 6.0, "cost": 150,
	},
	"frost_aura": {
		"title": "Морозная аура", "icon": "ice_net", "accent": Color("#8fe6ff"), "rarity": "epic",
		"desc": "Постоянная аура 3,0 м: враги внутри замедляются на 30% и получают урон каждые 0,5 с (быстрее при скорости атаки)",
		"cooldown": 0.5, "damage": 4.5, "radius": 3.0, "slow": 0.30, "cost": 170,
	},
	"fire_staff": {
		"title": "Огненный посох", "icon": "bomb", "accent": Color("#ff8a3d"), "rarity": "rare",
		"desc": "Огненный шар падает в скопление врагов (до 9 м): взрыв 2,4 м и поджог 4 в секунду на 3 с",
		"cooldown": 3.4, "damage": 26.0, "range": 9.0, "radius": 2.4, "burn_dps": 4.0, "burn_time": 3.0, "cost": 140,
	},
	"ice_staff": {
		"title": "Ледяной посох", "icon": "pierce", "accent": Color("#7fe3ff"), "rarity": "rare",
		"desc": "Ледяное копьё летит в самого жирного врага, пробивает всех на линии и замедляет на 2 с",
		"cooldown": 2.6, "damage": 20.0, "range": 11.0, "width": 0.8, "slow": 0.5, "slow_time": 2.0, "cost": 130,
	},
	"shock_staff": {
		"title": "Электрический посох", "icon": "attack_speed", "accent": Color("#ffe066"), "rarity": "rare",
		"desc": "Цепная молния по 3 врагам рядом (радиус 6 м), урон −30% с каждым прыжком",
		"cooldown": 2.2, "damage": 16.0, "range": 7.0, "chain_range": 6.0, "jumps": 2, "decay": 0.7, "cost": 140,
	},
	"lightning_staff": {
		"title": "Посох молний", "icon": "damage", "accent": Color("#fff3a0"), "rarity": "epic",
		"desc": "Молния бьёт в случайную точку в радиусе 8 м: узкий столб 1,2 м, высокий урон, оглушение 0,5 с",
		"cooldown": 4.2, "damage": 55.0, "range": 8.0, "radius": 1.2, "stun": 0.5, "delay": 0.35, "cost": 210,
	},
	"flock_staff": {
		"title": "Посох стаи", "icon": "fish", "accent": Color("#c7f4ff"), "rarity": "rare",
		"desc": "3 ледяных воробья кружат вокруг героя 4 с (орбита 2,4 м) и ранят при касании",
		"cooldown": 6.0, "damage": 9.0, "count": 3, "radius": 2.4, "duration": 4.0, "cost": 160,
	},
	"bone_throw": {
		"title": "Бросок кости", "icon": "projectiles", "accent": Color("#e9e2cf"), "rarity": "uncommon",
		"desc": "Кость летит в ближайшего врага и отскакивает ещё к 2 врагам (урон −25% за отскок)",
		"cooldown": 1.6, "damage": 18.0, "range": 8.5, "bounces": 2, "bounce_range": 6.0, "decay": 0.75, "cost": 90,
	},
	"dagger_fan": {
		"title": "Бросок кинжала", "icon": "pierce", "accent": Color("#cbd5e1"), "rarity": "uncommon",
		"desc": "Веер из 3 кинжалов в сторону ближайшего врага: летят по прямой и пробивают по 1 врагу",
		"cooldown": 1.5, "damage": 14.0, "count": 3, "spread": 20.0, "range": 9.0, "speed": 20.0, "pierce": 1, "cost": 100,
	},
	"boomerang": {
		"title": "Бросок бумеранга", "icon": "projectiles", "accent": Color("#ffb86b"), "rarity": "rare",
		"desc": "Бумеранг летит вперёд на 7 м и возвращается, раня всех на пути дважды",
		"cooldown": 2.4, "damage": 16.0, "range": 7.0, "speed": 16.0, "hit_radius": 1.0, "cost": 140,
	},
	"summon_staff": {
		"title": "Посох призыва", "icon": "max_hp", "accent": Color("#f4f8ff"), "rarity": "epic",
		"desc": "Призывает 2 снеговиков на 8 с: они сами атакуют ближайших врагов",
		"cooldown": 11.0, "damage": 12.0, "count": 2, "duration": 8.0, "attack_cd": 1.2, "range": 9.0, "cost": 200,
	},
	"sticky_snowball": {
		"title": "Бросок снежка-липучки", "icon": "ice_net", "accent": Color("#e6f6ff"), "rarity": "uncommon",
		"desc": "Снежок-липучка прилипает к врагу и взрывается через 1 с, задевая соседей (радиус 2,4 м)",
		"cooldown": 2.8, "damage": 20.0, "range": 8.0, "fuse": 1.0, "radius": 2.4, "speed": 18.0, "cost": 110,
	},
	"bear_roar": {
		"title": "Рёв медведя", "icon": "damage", "accent": Color("#ffd166"), "rarity": "rare",
		"desc": "Волна вокруг героя: ранит и отталкивает всех врагов рядом",
		"behavior": "penguin_cry", "cooldown": 5.5, "damage": 24.0, "radius": 4.6, "knockback": 2.6, "cost": 110,
	},
	"bear_maul": {
		"title": "Снежный ком лапой", "icon": "ice_net", "accent": Color("#e6f6ff"), "rarity": "rare",
		"desc": "Снежок-липучка прилипает к врагу и взрывается по площади",
		"behavior": "sticky_snowball", "cooldown": 3.0, "damage": 22.0, "range": 8.0, "fuse": 1.0, "radius": 2.8, "speed": 18.0, "cost": 130,
	},
	"bear_blizzard": {
		"title": "Морозная шкура", "icon": "ice_net", "accent": Color("#8fe6ff"), "rarity": "epic",
		"desc": "Аура 3,2 м: враги внутри замедляются на 30% и получают урон каждые 0,5 с",
		"behavior": "frost_aura", "cooldown": 0.5, "damage": 6.0, "radius": 3.2, "slow": 0.30, "cost": 170,
	},
	"walrus_slide": {
		"title": "Кувырок моржа", "icon": "projectiles", "accent": Color("#ffb86b"), "rarity": "rare",
		"desc": "Бумеранг летит вперёд на 8 м и возвращается, раня врагов дважды",
		"behavior": "boomerang", "cooldown": 2.6, "damage": 22.0, "range": 8.0, "speed": 16.0, "hit_radius": 1.1, "cost": 120,
	},
	"walrus_call": {
		"title": "Зов моржа", "icon": "attack_speed", "accent": Color("#ffe066"), "rarity": "rare",
		"desc": "Цепная молния по 4 врагам рядом, урон −30% с каждым прыжком",
		"behavior": "shock_staff", "cooldown": 2.4, "damage": 20.0, "range": 7.0, "chain_range": 6.0, "jumps": 3, "decay": 0.7, "cost": 140,
	},
	"walrus_ice": {
		"title": "Ледяное кольцо", "icon": "ice_net", "accent": Color("#8fdcff"), "rarity": "rare",
		"desc": "Зона холода 4 м: замедляет и ранит всех внутри",
		"behavior": "ice_net", "cooldown": 4.8, "damage": 10.0, "radius": 4.0, "slow": 0.40, "slow_time": 1.6, "cost": 110,
	},
	"seal_splash": {
		"title": "Всплеск тюленя", "icon": "ice_net", "accent": Color("#7fe3ff"), "rarity": "uncommon",
		"desc": "Зона холода 3,8 м: замедляет и ранит врагов",
		"behavior": "ice_net", "cooldown": 4.2, "damage": 10.0, "radius": 3.8, "slow": 0.45, "slow_time": 1.6, "cost": 100,
	},
	"seal_fish": {
		"title": "Рыбный бросок", "icon": "projectiles", "accent": Color("#e9e2cf"), "rarity": "rare",
		"desc": "Рыба летит в ближайшего врага и отскакивает ещё к 3 врагам",
		"behavior": "bone_throw", "cooldown": 1.8, "damage": 20.0, "range": 8.5, "bounces": 3, "bounce_range": 6.0, "decay": 0.75, "cost": 130,
	},
	"seal_pool": {
		"title": "Скользкая лужа", "icon": "ice_net", "accent": Color("#e6f6ff"), "rarity": "rare",
		"desc": "Снежок-липучка взрывается через 1 с, задевая соседей (радиус 2,6 м)",
		"behavior": "sticky_snowball", "cooldown": 3.0, "damage": 24.0, "range": 8.0, "fuse": 1.0, "radius": 2.6, "speed": 18.0, "cost": 120,
	},
	"leopard_pounce": {
		"title": "Бросок барса", "icon": "beak_sword", "accent": Color("#ffb25c"), "rarity": "rare",
		"desc": "Широкий удар когтями перед героем",
		"behavior": "beak_sword", "cooldown": 1.2, "damage": 28.0, "range": 3.0, "angle": 90.0, "knockback": 0.5, "cost": 120,
	},
	"leopard_pack": {
		"title": "Стая барсов", "icon": "fish", "accent": Color("#c7f4ff"), "rarity": "rare",
		"desc": "4 ледяных барса кружат вокруг героя 4 с и ранят при касании",
		"behavior": "flock_staff", "cooldown": 6.5, "damage": 10.0, "count": 4, "radius": 2.6, "duration": 4.0, "cost": 150,
	},
	"leopard_fangs": {
		"title": "Веер клыков", "icon": "pierce", "accent": Color("#cbd5e1"), "rarity": "rare",
		"desc": "Веер из 4 клыков летит в сторону врага и пробивает по 1 врагу",
		"behavior": "dagger_fan", "cooldown": 1.6, "damage": 16.0, "count": 4, "spread": 30.0, "range": 9.0, "speed": 20.0, "pierce": 1, "cost": 130,
	},
	"owl_gale": {
		"title": "Крик совы", "icon": "damage", "accent": Color("#ffd166"), "rarity": "uncommon",
		"desc": "Волна вокруг героя: ранит и отталкивает врагов",
		"behavior": "penguin_cry", "cooldown": 5.4, "damage": 20.0, "radius": 4.2, "knockback": 2.3, "cost": 110,
	},
	"owl_dive": {
		"title": "Удар с неба", "icon": "damage", "accent": Color("#fff3a0"), "rarity": "epic",
		"desc": "Молния бьёт в случайную точку рядом: узкий столб 1,4 м, высокий урон, оглушение",
		"behavior": "lightning_staff", "cooldown": 4.4, "damage": 50.0, "range": 8.0, "radius": 1.4, "stun": 0.5, "delay": 0.35, "cost": 190,
	},
	"owl_flock": {
		"title": "Ночная стая", "icon": "fish", "accent": Color("#c7f4ff"), "rarity": "rare",
		"desc": "5 ледяных сов кружат вокруг героя 4 с и ранят при касании",
		"behavior": "flock_staff", "cooldown": 6.2, "damage": 9.0, "count": 5, "radius": 2.6, "duration": 4.0, "cost": 160,
	},
	"hare_hop": {
		"title": "Прыжок-хлопок", "icon": "damage", "accent": Color("#ffd166"), "rarity": "uncommon",
		"desc": "Волна вокруг героя: ранит и отталкивает врагов рядом",
		"behavior": "penguin_cry", "cooldown": 4.0, "damage": 16.0, "radius": 3.4, "knockback": 2.0, "cost": 90,
	},
	"hare_nuts": {
		"title": "Ледяные орешки", "icon": "pierce", "accent": Color("#cbd5e1"), "rarity": "rare",
		"desc": "Веер из 5 ледяных орешков летит в сторону врага и пробивает по 1 врагу",
		"behavior": "dagger_fan", "cooldown": 1.7, "damage": 12.0, "count": 5, "spread": 44.0, "range": 9.0, "speed": 20.0, "pierce": 1, "cost": 120,
	},
	"hare_ears": {
		"title": "Морозные уши", "icon": "ice_net", "accent": Color("#8fe6ff"), "rarity": "epic",
		"desc": "Аура 2,6 м: враги внутри замедляются на 25% и получают урон каждые 0,5 с",
		"behavior": "frost_aura", "cooldown": 0.5, "damage": 4.0, "radius": 2.6, "slow": 0.25, "cost": 150,
	},
	"fox_sparks": {
		"title": "Огненные искры", "icon": "fish", "accent": Color("#ffb86b"), "rarity": "rare",
		"desc": "3 искры кружат вокруг героя 6 с и ранят врагов при касании",
		"behavior": "penguin_flock", "cooldown": 7.0, "damage": 8.0, "count": 3, "radius": 2.3, "duration": 6.0, "cost": 140,
	},
	"fox_cinder": {
		"title": "Тлеющий бумеранг", "icon": "projectiles", "accent": Color("#ffb86b"), "rarity": "rare",
		"desc": "Огненный бумеранг летит вперёд на 7,5 м и возвращается, раня дважды",
		"behavior": "boomerang", "cooldown": 2.2, "damage": 18.0, "range": 7.5, "speed": 16.0, "hit_radius": 1.0, "cost": 130,
	},
	"fox_heat": {
		"title": "Жар песка", "icon": "ice_net", "accent": Color("#ff9a6b"), "rarity": "epic",
		"desc": "Аура 2,8 м: враги внутри замедляются на 25% и получают урон каждые 0,5 с",
		"behavior": "frost_aura", "cooldown": 0.5, "damage": 5.0, "radius": 2.8, "slow": 0.25, "cost": 160,
	},
	"beluga_sonar": {
		"title": "Эхолокация", "icon": "attack_speed", "accent": Color("#ffe066"), "rarity": "rare",
		"desc": "Цепная молния по 4 врагам рядом (радиус 6,5 м)",
		"behavior": "shock_staff", "cooldown": 2.2, "damage": 18.0, "range": 7.5, "chain_range": 6.5, "jumps": 3, "decay": 0.7, "cost": 140,
	},
	"beluga_jet": {
		"title": "Водяное копьё", "icon": "pierce", "accent": Color("#7fe3ff"), "rarity": "rare",
		"desc": "Копьё летит в самого жирного врага, пробивает всех на линии и замедляет",
		"behavior": "ice_staff", "cooldown": 2.6, "damage": 24.0, "range": 12.0, "width": 1.0, "slow": 0.55, "slow_time": 2.0, "cost": 130,
	},
	"beluga_chorus": {
		"title": "Хор белух", "icon": "fish", "accent": Color("#c7f4ff"), "rarity": "rare",
		"desc": "4 ледяные белухи кружат вокруг героя 4 с и ранят при касании",
		"behavior": "flock_staff", "cooldown": 6.0, "damage": 10.0, "count": 4, "radius": 2.8, "duration": 4.0, "cost": 150,
	},
	"narwhal_spiral": {
		"title": "Спираль клыков", "icon": "pierce", "accent": Color("#cbd5e1"), "rarity": "rare",
		"desc": "3 клыка веером летят в сторону врага и пробивают по 2 врага",
		"behavior": "dagger_fan", "cooldown": 1.4, "damage": 18.0, "count": 3, "spread": 24.0, "range": 9.5, "speed": 22.0, "pierce": 2, "cost": 130,
	},
	"narwhal_swirl": {
		"title": "Водоворот", "icon": "fish", "accent": Color("#9fe8ff"), "rarity": "rare",
		"desc": "4 ледяных рыбки кружат вокруг героя 6 с и ранят при касании",
		"behavior": "penguin_flock", "cooldown": 8.0, "damage": 10.0, "count": 4, "radius": 2.5, "duration": 6.0, "cost": 160,
	},
	"narwhal_whirlpool": {
		"title": "Ледяная воронка", "icon": "ice_net", "accent": Color("#8fdcff"), "rarity": "rare",
		"desc": "Зона холода 4,2 м: замедляет и ранит врагов",
		"behavior": "ice_net", "cooldown": 5.0, "damage": 10.0, "radius": 4.2, "slow": 0.40, "slow_time": 1.6, "cost": 120,
	},
	"yeti_avalanche": {
		"title": "Лавинный молот", "icon": "damage", "accent": Color("#fff3a0"), "rarity": "epic",
		"desc": "Молния бьёт в случайную точку рядом: столб 1,6 м, огромный урон, оглушение",
		"behavior": "lightning_staff", "cooldown": 4.6, "damage": 60.0, "range": 8.0, "radius": 1.6, "stun": 0.5, "delay": 0.4, "cost": 200,
	},
	"yeti_ally": {
		"title": "Снежные друзья", "icon": "max_hp", "accent": Color("#f4f8ff"), "rarity": "epic",
		"desc": "Призывает 2 снеговиков на 9 с: они сами атакуют ближайших врагов",
		"behavior": "summon_staff", "cooldown": 11.0, "damage": 14.0, "count": 2, "duration": 9.0, "attack_cd": 1.2, "range": 9.0, "cost": 180,
	},
	"yeti_frost": {
		"title": "Дыхание стужи", "icon": "ice_net", "accent": Color("#8fe6ff"), "rarity": "epic",
		"desc": "Аура 3,4 м: враги внутри замедляются на 35% и получают урон каждые 0,5 с",
		"behavior": "frost_aura", "cooldown": 0.5, "damage": 6.0, "radius": 3.4, "slow": 0.35, "cost": 170,
	},

}

# --- New hero weapons: base weapons (always with the selected hero) and
# unique passive abilities (unlocked in the shop like the penguin's).
# "behavior" reuses an existing weapon routine with these own stats.
const HERO_WEAPONS := {
	"bear_claw": {
		"title": "Медвежья лапа", "icon": "beak_sword", "accent": Color("#cfe6ff"), "rarity": "common",
		"desc": "Широкий удар лапой: ранит и отталкивает врагов перед героем",
		"behavior": "beak_sword", "cooldown": 1.0, "damage": 26.0, "range": 3.2, "angle": 110.0, "knockback": 0.7, "cost": 0, "base_weapon": true,
	},
	"walrus_tusks": {
		"title": "Моржовые клыки", "icon": "pierce", "accent": Color("#cfe6ff"), "rarity": "common",
		"desc": "Пара клыков веером: летят в сторону врага и пробивают по 1 врагу",
		"behavior": "dagger_fan", "cooldown": 1.3, "damage": 20.0, "count": 2, "spread": 24.0, "range": 9.0, "speed": 19.0, "pierce": 1, "cost": 0, "base_weapon": true,
	},
	"seal_ball": {
		"title": "Ледяной мяч", "icon": "projectiles", "accent": Color("#ffb86b"), "rarity": "common",
		"desc": "Мяч летит вперёд на 8,5 м и возвращается, раня всех на пути дважды",
		"behavior": "boomerang", "cooldown": 2.2, "damage": 20.0, "range": 8.5, "speed": 17.0, "hit_radius": 1.1, "cost": 0, "base_weapon": true,
	},
	"leopard_leap": {
		"title": "Прыжок барса", "icon": "attack_speed", "accent": Color("#ffe066"), "rarity": "common",
		"desc": "Цепная молния по 3 врагам рядом, урон −30% с каждым прыжком",
		"behavior": "shock_staff", "cooldown": 1.9, "damage": 18.0, "range": 7.5, "chain_range": 6.0, "jumps": 2, "decay": 0.7, "cost": 0, "base_weapon": true,
	},
	"owl_feathers": {
		"title": "Перья совы", "icon": "projectiles", "accent": Color("#e9e2cf"), "rarity": "common",
		"desc": "Перо летит в ближайшего врага и отскакивает ещё к 3 врагам",
		"behavior": "bone_throw", "cooldown": 1.7, "damage": 18.0, "range": 9.5, "bounces": 3, "bounce_range": 6.0, "decay": 0.75, "cost": 0, "base_weapon": true,
	},
	"hare_snow_volley": {
		"title": "Снежкомёт зайца", "icon": "projectiles", "accent": Color("#bfe9ff"), "rarity": "common",
		"desc": "Снежки по дуге: взрыв по площади и лёгкое замедление",
		"behavior": "snowball", "cooldown": 1.6, "damage": 16.0, "range": 8.5, "explosion_radius": 1.9, "slow": 0.65, "slow_time": 1.2, "cost": 0, "base_weapon": true,
	},
	"fox_flame_tail": {
		"title": "Огненный хвост", "icon": "bomb", "accent": Color("#ff8a3d"), "rarity": "common",
		"desc": "Огненный шар падает в скопление врагов: взрыв 2,3 м и поджог на 3 с",
		"behavior": "fire_staff", "cooldown": 3.2, "damage": 24.0, "range": 9.0, "radius": 2.3, "burn_dps": 5.0, "burn_time": 3.0, "cost": 0, "base_weapon": true,
	},
	"beluga_wave": {
		"title": "Волна белухи", "icon": "damage", "accent": Color("#ffd166"), "rarity": "common",
		"desc": "Широкая волна вокруг героя: ранит и отталкивает врагов",
		"behavior": "penguin_cry", "cooldown": 5.0, "damage": 20.0, "radius": 4.8, "knockback": 2.8, "cost": 0, "base_weapon": true,
	},
	"narwhal_horn": {
		"title": "Рог нарвала", "icon": "pierce", "accent": Color("#7fe3ff"), "rarity": "common",
		"desc": "Ледяное копьё летит в самого жирного врага, пробивает всех на линии и замедляет",
		"behavior": "ice_staff", "cooldown": 2.4, "damage": 26.0, "range": 13.0, "width": 0.9, "slow": 0.5, "slow_time": 2.0, "cost": 0, "base_weapon": true,
	},
	"yeti_fist": {
		"title": "Ледяной кулак", "icon": "beak_sword", "accent": Color("#ffb25c"), "rarity": "common",
		"desc": "Мощный удар кулаком по широкому конусу перед героем",
		"behavior": "beak_sword", "cooldown": 1.3, "damage": 30.0, "range": 3.4, "angle": 110.0, "knockback": 0.8, "cost": 0, "base_weapon": true,
	},
}

# --- Equipment (one slot per run; level-up cards take or improve it) --------
const EQUIPMENT_ORDER := ["ice_armor", "frost_boots", "hunter_cloak", "warm_amulet", "snow_compass"]

# "stats" keys use the same names as passive item effects in player.gd.
# Every extra level adds the same "stats" values again.
const EQUIPMENT := {
	"ice_armor": {
		"title": "Ледяная броня", "icon": "max_hp", "accent": Color("#8fd3ff"), "rarity": "rare",
		"desc": "+25 к максимальному HP и +3 брони",
		"stats": {"max_hp": 25.0, "armor": 3.0},
	},
	"frost_boots": {
		"title": "Морозные сапоги", "icon": "move_speed", "accent": Color("#7de3ff"), "rarity": "uncommon",
		"desc": "+10% к скорости передвижения и +15 к выносливости",
		"stats": {"move_speed": 0.10, "max_stamina": 15.0},
	},
	"hunter_cloak": {
		"title": "Плащ охотника", "icon": "luck", "accent": Color("#ffd166"), "rarity": "epic",
		"desc": "+8% к шансу крита и +12% к урону всего оружия",
		"stats": {"crit": 0.08, "damage": 0.12},
	},
	"warm_amulet": {
		"title": "Тёплый амулет", "icon": "attack_speed", "accent": Color("#59e58a"), "rarity": "rare",
		"desc": "+1 HP/сек регенерации и +15% к скорости атаки",
		"stats": {"regen": 1.0, "attack_speed": 0.15},
	},
	"snow_compass": {
		"title": "Снежный компас", "icon": "pickup", "accent": Color("#86efac"), "rarity": "uncommon",
		"desc": "+25% к радиусу подбора и +10% к получаемому опыту",
		"stats": {"pickup": 0.25, "xp_gain": 0.10},
	},
}

# --- Unique level-up upgrades for weapons ------------------------------------
# Base launcher cards are always available; every owned extra weapon also gets
# its own upgrade card (see main.gd _roll_upgrade_choices).
const WEAPON_UPGRADES := [
	{"id": "launcher_damage", "title": "Тяжёлая рыба", "desc": "+18% к урону Рыбомёта", "icon": "damage", "accent": Color("#ff9165"), "rarity": "common", "effects": {"fish_damage": 0.18}},
	{"id": "launcher_rate", "title": "Быстрый заброс", "desc": "+12% к скорости атаки всего оружия", "icon": "attack_speed", "accent": Color("#ffd25e"), "rarity": "common", "effects": {"attack_speed": 0.12}},
	{"id": "launcher_volley", "title": "Стайный залп", "desc": "+1 снаряд в каждом залпе Рыбомёта", "icon": "projectiles", "accent": Color("#67e8f9"), "rarity": "epic", "effects": {"projectiles": 1.0}},
	{"id": "launcher_pierce", "title": "Острый лёд", "desc": "Снаряды Рыбомёта пробивают +1 врага", "icon": "pierce", "accent": Color("#b09aff"), "rarity": "rare", "effects": {"pierce": 1.0}},
	{"id": "launcher_range", "title": "Дальний заброс", "desc": "+20% к дальности и скорости полёта рыбы", "icon": "projectiles", "accent": Color("#7de3ff"), "rarity": "rare", "effects": {"range": 0.20}},
	{"id": "launcher_crit", "title": "Холодный прицел", "desc": "+8% к шансу критического удара", "icon": "luck", "accent": Color("#ffe08a"), "rarity": "uncommon", "effects": {"crit": 0.08}},
]

# --- Heroes ------------------------------------------------------------------
## Every hero has one base weapon (always available) and a list of separate
## abilities. Each ability is unlocked on its own in the Heroes menu.
const HERO_ORDER := [
	"penguin", "polar_bear", "walrus", "seal", "snow_leopard", "owl",
	"hare", "arctic_fox", "beluga", "narwhal", "yeti",
]

const HEROES := {
	"penguin": {
		"title": "Пингвин",
		"role": "Ледяной боец",
		"desc": "Начинает с Рыбомётом: он сам стреляет по ближайшему врагу. Остальные способности покупаются за рыбки прямо в меню героев и всегда активны, пока выбран этот герой.",
		"accent": Color("#7fe3ff"),
		"base_weapon": "fish_launcher",
		"abilities": ["ice_breath", "penguin_cry", "ice_net", "snowball", "beak_sword", "penguin_bomb"],
	},
	"polar_bear": {
		"title": "Полярный медведь",
		"role": "Тяжёлый танк",
		"desc": "Бьёт медвежьей лапой вблизи и выдавливает врагов рёвом. Способности покупаются за рыбки прямо в меню героев.",
		"accent": Color("#cfe6ff"),
		"base_weapon": "bear_claw",
		"abilities": ["bear_roar", "bear_maul", "bear_blizzard"],
	},
	"walrus": {
		"title": "Морж",
		"role": "Пробивной боец",
		"desc": "Мечет моржовые клыки веером. Способности покупаются за рыбки прямо в меню героев.",
		"accent": Color("#ffb86b"),
		"base_weapon": "walrus_tusks",
		"abilities": ["walrus_slide", "walrus_call", "walrus_ice"],
	},
	"seal": {
		"title": "Тюлень",
		"role": "Ловкий задира",
		"desc": "Играет ледяным мячом-бумерангом, который возвращается и бьёт дважды.",
		"accent": Color("#8fdcff"),
		"base_weapon": "seal_ball",
		"abilities": ["seal_splash", "seal_fish", "seal_pool"],
	},
	"snow_leopard": {
		"title": "Снежный барс",
		"role": "Охотник-одиночка",
		"desc": "Прыжки с молнией по цепи врагов и мощный бросок когтями вблизи.",
		"accent": Color("#ffe066"),
		"base_weapon": "leopard_leap",
		"abilities": ["leopard_pounce", "leopard_pack", "leopard_fangs"],
	},
	"owl": {
		"title": "Полярная сова",
		"role": "Дальний охотник",
		"desc": "Мечет перья с отскоком и бьёт с неба молнией.",
		"accent": Color("#c7f4ff"),
		"base_weapon": "owl_feathers",
		"abilities": ["owl_gale", "owl_dive", "owl_flock"],
	},
	"hare": {
		"title": "Полярный заяц",
		"role": "Быстрый задира",
		"desc": "Закидывает врагов снежками по дуге и ловко отскакивает из толпы.",
		"accent": Color("#bfe9ff"),
		"base_weapon": "hare_snow_volley",
		"abilities": ["hare_hop", "hare_nuts", "hare_ears"],
	},
	"arctic_fox": {
		"title": "Песец",
		"role": "Огненный колдун",
		"desc": "Роняет огненные шары в скопления врагов и жжёт всё вокруг.",
		"accent": Color("#ff9a6b"),
		"base_weapon": "fox_flame_tail",
		"abilities": ["fox_sparks", "fox_cinder", "fox_heat"],
	},
	"beluga": {
		"title": "Белуха",
		"role": "Волновой боец",
		"desc": "Отталкивает врагов широкой волной и бьёт эхолокацией по цепи.",
		"accent": Color("#9fe8ff"),
		"base_weapon": "beluga_wave",
		"abilities": ["beluga_sonar", "beluga_jet", "beluga_chorus"],
	},
	"narwhal": {
		"title": "Нарвал",
		"role": "Копейщик",
		"desc": "Протыкает врагов ледяным рогом насквозь и замедляет их.",
		"accent": Color("#7fe3ff"),
		"base_weapon": "narwhal_horn",
		"abilities": ["narwhal_spiral", "narwhal_swirl", "narwhal_whirlpool"],
	},
	"yeti": {
		"title": "Йети",
		"role": "Ледяной силач",
		"desc": "Сокрушает врагов ледяным кулаком и призывает снежных друзей.",
		"accent": Color("#e6f6ff"),
		"base_weapon": "yeti_fist",
		"abilities": ["yeti_avalanche", "yeti_ally", "yeti_frost"],
	},
}

# --- Meta upgrades and achievements ----------------------------------------
const META_UPGRADES := {
	"health": {
		"title": "Крепкое здоровье", "desc": "+10 к стартовому HP за уровень",
		"icon": "max_hp", "rarity": "common", "effect": "hp", "value": 5.0,
		"max_level": 5, "base_cost": 45, "cost_step": 20, "accent": Color("#ff6b8b"),
	},
	"damage": {
		"title": "Острый плавник", "desc": "+5% к урону за уровень",
		"icon": "damage", "rarity": "common", "effect": "damage_mult", "value": 0.025,
		"max_level": 5, "base_cost": 55, "cost_step": 25, "accent": Color("#ff9165"),
	},
	"speed": {
		"title": "Быстрые ласты", "desc": "+3% к скорости передвижения за уровень",
		"icon": "move_speed", "rarity": "uncommon", "effect": "move_speed_mult", "value": 0.015,
		"max_level": 5, "base_cost": 45, "cost_step": 20, "accent": Color("#7de3ff"),
	},
	"luck": {
		"title": "Рыбацкая удача", "desc": "+5% к рыбкам за забег за уровень",
		"icon": "luck", "rarity": "rare", "effect": "fish_mult", "value": 0.025,
		"max_level": 5, "base_cost": 60, "cost_step": 25, "accent": Color("#ffd166"),
	},
	# --- 20 new level-able upgrades (5..15 levels each) ---------------------
	"attack_speed": {
		"title": "Скорострельный клюв", "desc": "+4% к скорости атаки всего оружия за уровень",
		"icon": "attack_speed", "rarity": "common", "effect": "attack_speed", "value": 0.02,
		"max_level": 10, "base_cost": 55, "cost_step": 28, "accent": Color("#ffd25e"),
	},
	"fish_damage": {
		"title": "Откормленная рыба", "desc": "+6% к урону всего оружия за уровень",
		"icon": "fish", "rarity": "common", "effect": "damage", "value": 0.03,
		"max_level": 12, "base_cost": 50, "cost_step": 24, "accent": Color("#ffb25c"),
	},
	"crit": {
		"title": "Меткий глаз", "desc": "+2% к шансу крита за уровень",
		"icon": "luck", "rarity": "uncommon", "effect": "crit", "value": 0.01,
		"max_level": 8, "base_cost": 70, "cost_step": 35, "accent": Color("#ffe08a"),
	},
	"armor": {
		"title": "Толстая шкура", "desc": "+1 брони за уровень (броня снижает каждый удар)",
		"icon": "max_hp", "rarity": "common", "effect": "armor", "value": 0.5,
		"max_level": 10, "base_cost": 55, "cost_step": 26, "accent": Color("#8fd3ff"),
	},
	"regen": {
		"title": "Тёплый жир", "desc": "+0.5 HP/сек регенерации за уровень",
		"icon": "max_hp", "rarity": "uncommon", "effect": "regen", "value": 0.25,
		"max_level": 8, "base_cost": 65, "cost_step": 30, "accent": Color("#59e58a"),
	},
	"pickup": {
		"title": "Широкий клюв", "desc": "+8% к радиусу подбора опыта за уровень",
		"icon": "pickup", "rarity": "common", "effect": "pickup", "value": 0.04,
		"max_level": 8, "base_cost": 45, "cost_step": 20, "accent": Color("#86efac"),
	},
	"xp_gain": {
		"title": "Любознательность", "desc": "+5% к получаемому опыту за уровень",
		"icon": "pickup", "rarity": "uncommon", "effect": "xp_gain", "value": 0.025,
		"max_level": 10, "base_cost": 65, "cost_step": 30, "accent": Color("#9be7ff"),
	},
	"coin_gain": {
		"title": "Жадная лапа", "desc": "+6% монет с врагов за уровень",
		"icon": "luck", "rarity": "uncommon", "effect": "coin_gain", "value": 0.03,
		"max_level": 8, "base_cost": 65, "cost_step": 30, "accent": Color("#ffad4a"),
	},
	"max_stamina": {
		"title": "Выносливые ноги", "desc": "+10 к запасу выносливости за уровень",
		"icon": "attack_speed", "rarity": "common", "effect": "max_stamina", "value": 5.0,
		"max_level": 8, "base_cost": 45, "cost_step": 20, "accent": Color("#ffcf6a"),
	},
	"stamina_regen": {
		"title": "Второе дыхание", "desc": "+8% к восстановлению выносливости за уровень",
		"icon": "move_speed", "rarity": "common", "effect": "stamina_regen", "value": 0.04,
		"max_level": 8, "base_cost": 50, "cost_step": 22, "accent": Color("#9be7c4"),
	},
	"roll_cooldown": {
		"title": "Ловкий перекат", "desc": "Перекат восстанавливается на 3% быстрее за уровень",
		"icon": "move_speed", "rarity": "uncommon", "effect": "roll_cooldown", "value": 0.015,
		"max_level": 6, "base_cost": 60, "cost_step": 30, "accent": Color("#7de3ff"),
	},
	"roll_iframes": {
		"title": "Неуловимость", "desc": "+0.015 с неуязвимости при перекате за уровень",
		"icon": "luck", "rarity": "rare", "effect": "roll_iframes", "value": 0.0075,
		"max_level": 6, "base_cost": 85, "cost_step": 40, "accent": Color("#ffe08a"),
	},
	"ability_rate": {
		"title": "Звонкий голос", "desc": "+5% к скорости перезарядки способностей за уровень",
		"icon": "pickup", "rarity": "uncommon", "effect": "ability_rate", "value": 0.025,
		"max_level": 10, "base_cost": 70, "cost_step": 32, "accent": Color("#a8e6ff"),
	},
	"ability_damage": {
		"title": "Сильный удар", "desc": "+5% к урону способностей за уровень",
		"icon": "damage", "rarity": "uncommon", "effect": "ability_damage", "value": 0.025,
		"max_level": 10, "base_cost": 70, "cost_step": 32, "accent": Color("#ffa07a"),
	},
	"lifesteal": {
		"title": "Кровавый клюв", "desc": "+1% похищения HP за уровень",
		"icon": "damage", "rarity": "rare", "effect": "lifesteal", "value": 0.005,
		"max_level": 6, "base_cost": 95, "cost_step": 45, "accent": Color("#ff6b8b"),
	},
	"heal_bonus": {
		"title": "Забота о себе", "desc": "+8% ко всему лечению за уровень",
		"icon": "max_hp", "rarity": "uncommon", "effect": "heal_bonus", "value": 0.04,
		"max_level": 6, "base_cost": 75, "cost_step": 35, "accent": Color("#59e58a"),
	},
	"shield": {
		"title": "Ледяная корка", "desc": "+4 к стартовому щиту за уровень",
		"icon": "max_hp", "rarity": "rare", "effect": "shield", "value": 2.0,
		"max_level": 10, "base_cost": 80, "cost_step": 36, "accent": Color("#7fdcff"),
	},
	"elite_damage": {
		"title": "Гроза великанов", "desc": "+5% урона по элитным врагам, мини-боссам и боссам за уровень",
		"icon": "damage", "rarity": "rare", "effect": "elite_damage", "value": 0.025,
		"max_level": 8, "base_cost": 85, "cost_step": 40, "accent": Color("#ffab7a"),
	},
	"dodge": {
		"title": "Скользкая спина", "desc": "+1.5% шанс уклониться от урона за уровень",
		"icon": "max_hp", "rarity": "epic", "effect": "dodge", "value": 0.0075,
		"max_level": 5, "base_cost": 120, "cost_step": 60, "accent": Color("#8fd3ff"),
	},
	"thorns": {
		"title": "Ледяные шипы", "desc": "+2 урона шипов за уровень (враг, ударивший героя, получает урон)",
		"icon": "pierce", "rarity": "uncommon", "effect": "thorns", "value": 1.0,
		"max_level": 8, "base_cost": 65, "cost_step": 30, "accent": Color("#9fe8ff"),
	},
}
const META_UPGRADE_ORDER := [
	"health", "damage", "speed", "luck",
	"attack_speed", "fish_damage", "crit", "armor", "regen", "pickup",
	"xp_gain", "coin_gain", "max_stamina", "stamina_regen", "roll_cooldown",
	"roll_iframes", "ability_rate", "ability_damage", "lifesteal", "heal_bonus",
	"shield", "elite_damage", "dodge", "thorns",
]

const ACHIEVEMENTS := [
	{"id": "slime_1", "title": "Первый слизень", "desc": "Победи 25 слизней за всё время", "stat": "slimes_killed", "target": 25.0, "reward": 20, "accent": Color("#7dff8e")},
	{"id": "slime_2", "title": "Слизневая зачистка", "desc": "Победи 100 слизней за всё время", "stat": "slimes_killed", "target": 100.0, "reward": 35, "accent": Color("#7dff8e")},
	{"id": "slime_3", "title": "Липкая победа", "desc": "Победи 250 слизней за всё время", "stat": "slimes_killed", "target": 250.0, "reward": 50, "accent": Color("#7dff8e")},
	{"id": "slime_4", "title": "Слизневый патруль", "desc": "Победи 500 слизней за всё время", "stat": "slimes_killed", "target": 500.0, "reward": 70, "accent": Color("#7dff8e")},
	{"id": "slime_5", "title": "Слизневая гроза", "desc": "Победи 1000 слизней за всё время", "stat": "slimes_killed", "target": 1000.0, "reward": 100, "accent": Color("#7dff8e")},
	{"id": "slime_6", "title": "Гроза болот", "desc": "Победи 2500 слизней за всё время", "stat": "slimes_killed", "target": 2500.0, "reward": 140, "accent": Color("#7dff8e")},
	{"id": "slime_7", "title": "Слизневый кошмар", "desc": "Победи 5000 слизней за всё время", "stat": "slimes_killed", "target": 5000.0, "reward": 190, "accent": Color("#7dff8e")},
	{"id": "slime_8", "title": "Легенда слизней", "desc": "Победи 10000 слизней за всё время", "stat": "slimes_killed", "target": 10000.0, "reward": 260, "accent": Color("#7dff8e")},
	{"id": "slime_9", "title": "Укротитель слизней", "desc": "Победи 20000 слизней за всё время", "stat": "slimes_killed", "target": 20000.0, "reward": 340, "accent": Color("#7dff8e")},
	{"id": "slime_10", "title": "Абсолютный слизнеед", "desc": "Победи 50000 слизней за всё время", "stat": "slimes_killed", "target": 50000.0, "reward": 500, "accent": Color("#7dff8e")},
	{"id": "kill_1", "title": "Первая победа", "desc": "Победи 10 врагов за всё время", "stat": "total_kills", "target": 10.0, "reward": 15, "accent": Color("#ff9165")},
	{"id": "kill_2", "title": "Юный охотник", "desc": "Победи 50 врагов за всё время", "stat": "total_kills", "target": 50.0, "reward": 25, "accent": Color("#ff9165")},
	{"id": "kill_3", "title": "Боец катка", "desc": "Победи 150 врагов за всё время", "stat": "total_kills", "target": 150.0, "reward": 40, "accent": Color("#ff9165")},
	{"id": "kill_4", "title": "Гроза арены", "desc": "Победи 400 врагов за всё время", "stat": "total_kills", "target": 400.0, "reward": 60, "accent": Color("#ff9165")},
	{"id": "kill_5", "title": "Ветеран льда", "desc": "Победи 800 врагов за всё время", "stat": "total_kills", "target": 800.0, "reward": 85, "accent": Color("#ff9165")},
	{"id": "kill_6", "title": "Мастер метели", "desc": "Победи 1500 врагов за всё время", "stat": "total_kills", "target": 1500.0, "reward": 120, "accent": Color("#ff9165")},
	{"id": "kill_7", "title": "Хозяин катка", "desc": "Победи 3000 врагов за всё время", "stat": "total_kills", "target": 3000.0, "reward": 170, "accent": Color("#ff9165")},
	{"id": "kill_8", "title": "Ледяная легенда", "desc": "Победи 6000 врагов за всё время", "stat": "total_kills", "target": 6000.0, "reward": 230, "accent": Color("#ff9165")},
	{"id": "kill_9", "title": "Неудержимый", "desc": "Победи 10000 врагов за всё время", "stat": "total_kills", "target": 10000.0, "reward": 310, "accent": Color("#ff9165")},
	{"id": "kill_10", "title": "Истребитель", "desc": "Победи 20000 врагов за всё время", "stat": "total_kills", "target": 20000.0, "reward": 450, "accent": Color("#ff9165")},
	{"id": "chest_1", "title": "Первый сундук", "desc": "Открой 1 сундук за всё время", "stat": "chests_opened", "target": 1.0, "reward": 15, "accent": Color("#ffd166")},
	{"id": "chest_2", "title": "Любитель сокровищ", "desc": "Открой 3 сундука за всё время", "stat": "chests_opened", "target": 3.0, "reward": 25, "accent": Color("#ffd166")},
	{"id": "chest_3", "title": "Искатель наград", "desc": "Открой 5 сундуков за всё время", "stat": "chests_opened", "target": 5.0, "reward": 40, "accent": Color("#ffd166")},
	{"id": "chest_4", "title": "Кладоискатель", "desc": "Открой 10 сундуков за всё время", "stat": "chests_opened", "target": 10.0, "reward": 80, "accent": Color("#ffd166")},
	{"id": "chest_5", "title": "Сундучный эксперт", "desc": "Открой 25 сундуков за всё время", "stat": "chests_opened", "target": 25.0, "reward": 120, "accent": Color("#ffd166")},
	{"id": "chest_6", "title": "Хранитель добра", "desc": "Открой 50 сундуков за всё время", "stat": "chests_opened", "target": 50.0, "reward": 180, "accent": Color("#ffd166")},
	{"id": "chest_7", "title": "Легенда кладов", "desc": "Открой 100 сундуков за всё время", "stat": "chests_opened", "target": 100.0, "reward": 260, "accent": Color("#ffd166")},
	{"id": "chest_8", "title": "Император сундуков", "desc": "Открой 250 сундуков за всё время", "stat": "chests_opened", "target": 250.0, "reward": 400, "accent": Color("#ffd166")},
	{"id": "time_1", "title": "Первая минута", "desc": "Выживи 1 минуту за один забег", "stat": "best_time", "target": 60.0, "reward": 20, "accent": Color("#7de3ff")},
	{"id": "time_2", "title": "Две минуты", "desc": "Выживи 2 минуты за один забег", "stat": "best_time", "target": 120.0, "reward": 35, "accent": Color("#7de3ff")},
	{"id": "time_3", "title": "Три минуты", "desc": "Выживи 3 минуты за один забег", "stat": "best_time", "target": 180.0, "reward": 50, "accent": Color("#7de3ff")},
	{"id": "time_4", "title": "Пять минут", "desc": "Выживи 5 минут за один забег", "stat": "best_time", "target": 300.0, "reward": 80, "accent": Color("#7de3ff")},
	{"id": "time_5", "title": "Семь минут", "desc": "Выживи 7 минут за один забег", "stat": "best_time", "target": 420.0, "reward": 115, "accent": Color("#7de3ff")},
	{"id": "time_6", "title": "Зимний марафон", "desc": "Выживи 10 минут за один забег", "stat": "best_time", "target": 600.0, "reward": 150, "accent": Color("#7de3ff")},
	{"id": "time_7", "title": "Полчетверти часа", "desc": "Выживи 15 минут за один забег", "stat": "best_time", "target": 900.0, "reward": 220, "accent": Color("#7de3ff")},
	{"id": "time_8", "title": "Двадцать минут", "desc": "Выживи 20 минут за один забег", "stat": "best_time", "target": 1200.0, "reward": 320, "accent": Color("#7de3ff")},
	{"id": "lvl_1", "title": "Начинающий", "desc": "Достигни 5 уровня за один забег", "stat": "best_level", "target": 5.0, "reward": 20, "accent": Color("#c79bff")},
	{"id": "lvl_2", "title": "Крепкий боец", "desc": "Достигни 10 уровня за один забег", "stat": "best_level", "target": 10.0, "reward": 40, "accent": Color("#c79bff")},
	{"id": "lvl_3", "title": "Опытный герой", "desc": "Достигни 15 уровня за один забег", "stat": "best_level", "target": 15.0, "reward": 70, "accent": Color("#c79bff")},
	{"id": "lvl_4", "title": "Мастер уровня", "desc": "Достигни 20 уровня за один забег", "stat": "best_level", "target": 20.0, "reward": 110, "accent": Color("#c79bff")},
	{"id": "lvl_5", "title": "Высшая лига", "desc": "Достигни 30 уровня за один забег", "stat": "best_level", "target": 30.0, "reward": 170, "accent": Color("#c79bff")},
	{"id": "lvl_6", "title": "Предел силы", "desc": "Достигни 40 уровня за один забег", "stat": "best_level", "target": 40.0, "reward": 260, "accent": Color("#c79bff")},
	{"id": "run_1", "title": "Первый забег", "desc": "Заверши 1 забег", "stat": "runs", "target": 1.0, "reward": 15, "accent": Color("#ff8ab0")},
	{"id": "run_2", "title": "Разогрев", "desc": "Заверши 5 забегов", "stat": "runs", "target": 5.0, "reward": 30, "accent": Color("#ff8ab0")},
	{"id": "run_3", "title": "Постоянный гость", "desc": "Заверши 10 забегов", "stat": "runs", "target": 10.0, "reward": 55, "accent": Color("#ff8ab0")},
	{"id": "run_4", "title": "Ветеран катка", "desc": "Заверши 25 забегов", "stat": "runs", "target": 25.0, "reward": 100, "accent": Color("#ff8ab0")},
	{"id": "run_5", "title": "Преданный герой", "desc": "Заверши 50 забегов", "stat": "runs", "target": 50.0, "reward": 170, "accent": Color("#ff8ab0")},
	{"id": "run_6", "title": "Сотня забегов", "desc": "Заверши 100 забегов", "stat": "runs", "target": 100.0, "reward": 300, "accent": Color("#ff8ab0")},
	{"id": "bestkill_1", "title": "Удачный выход", "desc": "Победи 25 врагов за один забег", "stat": "best_kills", "target": 25.0, "reward": 20, "accent": Color("#ffad4a")},
	{"id": "bestkill_2", "title": "Бойня на льду", "desc": "Победи 50 врагов за один забег", "stat": "best_kills", "target": 50.0, "reward": 35, "accent": Color("#ffad4a")},
	{"id": "bestkill_3", "title": "Сотня за забег", "desc": "Победи 100 врагов за один забег", "stat": "best_kills", "target": 100.0, "reward": 55, "accent": Color("#ffad4a")},
	{"id": "bestkill_4", "title": "Двести за забег", "desc": "Победи 200 врагов за один забег", "stat": "best_kills", "target": 200.0, "reward": 85, "accent": Color("#ffad4a")},
	{"id": "bestkill_5", "title": "Триста пятьдесят", "desc": "Победи 350 врагов за один забег", "stat": "best_kills", "target": 350.0, "reward": 125, "accent": Color("#ffad4a")},
	{"id": "bestkill_6", "title": "Полтысячи", "desc": "Победи 500 врагов за один забег", "stat": "best_kills", "target": 500.0, "reward": 180, "accent": Color("#ffad4a")},
	{"id": "bestkill_7", "title": "Семьсот пятьдесят", "desc": "Победи 750 врагов за один забег", "stat": "best_kills", "target": 750.0, "reward": 250, "accent": Color("#ffad4a")},
	{"id": "bestkill_8", "title": "Тысяча за забег", "desc": "Победи 1000 врагов за один забег", "stat": "best_kills", "target": 1000.0, "reward": 380, "accent": Color("#ffad4a")},
	{"id": "fish_1", "title": "Первая сотня рыбок", "desc": "Заработай 100 рыбок за всё время", "stat": "total_fish", "target": 100.0, "reward": 25, "accent": Color("#5fe08a")},
	{"id": "fish_2", "title": "Рыбный капитал", "desc": "Заработай 500 рыбок за всё время", "stat": "total_fish", "target": 500.0, "reward": 45, "accent": Color("#5fe08a")},
	{"id": "fish_3", "title": "Богатый улов", "desc": "Заработай 1500 рыбок за всё время", "stat": "total_fish", "target": 1500.0, "reward": 70, "accent": Color("#5fe08a")},
	{"id": "fish_4", "title": "Рыбный магнат", "desc": "Заработай 5000 рыбок за всё время", "stat": "total_fish", "target": 5000.0, "reward": 110, "accent": Color("#5fe08a")},
	{"id": "fish_5", "title": "Хозяин рыбных запасов", "desc": "Заработай 15000 рыбок за всё время", "stat": "total_fish", "target": 15000.0, "reward": 170, "accent": Color("#5fe08a")},
	{"id": "fish_6", "title": "Империя рыбы", "desc": "Заработай 40000 рыбок за всё время", "stat": "total_fish", "target": 40000.0, "reward": 250, "accent": Color("#5fe08a")},
	{"id": "fish_7", "title": "Золотой улов", "desc": "Заработай 100000 рыбок за всё время", "stat": "total_fish", "target": 100000.0, "reward": 380, "accent": Color("#5fe08a")},
	{"id": "fish_8", "title": "Легенда рыбалки", "desc": "Заработай 250000 рыбок за всё время", "stat": "total_fish", "target": 250000.0, "reward": 550, "accent": Color("#5fe08a")},
	{"id": "coins_1", "title": "Первые монеты", "desc": "Собери 50 монет за один забег", "stat": "best_coins", "target": 50.0, "reward": 20, "accent": Color("#ffe066")},
	{"id": "coins_2", "title": "Кошелёк набит", "desc": "Собери 150 монет за один забег", "stat": "best_coins", "target": 150.0, "reward": 40, "accent": Color("#ffe066")},
	{"id": "coins_3", "title": "Звонкая казна", "desc": "Собери 400 монет за один забег", "stat": "best_coins", "target": 400.0, "reward": 70, "accent": Color("#ffe066")},
	{"id": "coins_4", "title": "Богатый забег", "desc": "Собери 800 монет за один забег", "stat": "best_coins", "target": 800.0, "reward": 110, "accent": Color("#ffe066")},
	{"id": "coins_5", "title": "Золотая жила", "desc": "Собери 1500 монет за один забег", "stat": "best_coins", "target": 1500.0, "reward": 170, "accent": Color("#ffe066")},
	{"id": "coins_6", "title": "Сокровищница", "desc": "Собери 3000 монет за один забег", "stat": "best_coins", "target": 3000.0, "reward": 260, "accent": Color("#ffe066")},
]


## XP needed to go from `level` to `level + 1`.
## Level 1 -> 2 costs 100 XP; the cost then grows as 100 * level^1.3.
static func xp_needed(level: int) -> int:
	return int(round(XP_BASE * pow(float(level), XP_EXPONENT) * 0.8))


## Phase-2 difficulty multiplier: 50% at the reset and +1% for every second.
static func enemy_scale(phase2_elapsed: float) -> float:
	var t := maxf(phase2_elapsed, 0.0)
	var scale := PHASE2_START_SCALE
	# 0-2 min: 1% per second (base growth)
	if t <= 120.0:
		return scale + PHASE2_GROWTH_PER_SECOND * t
	scale += PHASE2_GROWTH_PER_SECOND * 120.0
	# 2-3 min: 2% per second
	if t <= 180.0:
		return scale + 0.02 * (t - 120.0)
	scale += 0.02 * 60.0
	# 3-4 min: 8% per second
	if t <= 240.0:
		return scale + 0.08 * (t - 180.0)
	scale += 0.08 * 60.0
	# 4-5 min: 12% per second
	if t <= 300.0:
		return scale + 0.12 * (t - 240.0)
	scale += 0.12 * 60.0
	# 5-6 min: 16% per second
	if t <= 360.0:
		return scale + 0.16 * (t - 300.0)
	scale += 0.16 * 60.0
	# 6-12 min: 20% per second
	if t <= 720.0:
		return scale + 0.20 * (t - 360.0)
	scale += 0.20 * 360.0
	# 12+ min: 100% per second
	return scale + 1.0 * (t - 720.0)


## Final wave after the boss: three times stronger than normal mobs, +5%/s.
static func final_wave_scale(elapsed: float) -> float:
	return FINAL_WAVE_SCALE_MULT * (1.0 + 0.05 * maxf(elapsed, 0.0))


static func weighted_enemy_kind(weights: Dictionary, roll: float) -> String:
	var total := 0.0
	for kind in weights:
		total += float(weights[kind])
	var point := clampf(roll, 0.0, 0.999999) * total
	var acc := 0.0
	for kind in weights:
		acc += float(weights[kind])
		if point < acc:
			return kind
	return "slime"


static func modifier_chance(for_phase: int) -> float:
	return MODIFIER_CHANCE_PHASE2 if for_phase >= 2 else MODIFIER_CHANCE_PHASE1


static func roll_modifier(roll: float) -> String:
	var total := 0.0
	for id in MODIFIERS:
		total += float(MODIFIERS[id]["weight"])
	var point := clampf(roll, 0.0, 0.999999) * total
	var acc := 0.0
	for id in MODIFIERS:
		acc += float(MODIFIERS[id]["weight"])
		if point < acc:
			return id
	return "fire"


static func find_upgrade(id: String) -> Dictionary:
	for upgrade in UPGRADES:
		if upgrade["id"] == id:
			return upgrade
	return {}


static func find_item(id: String) -> Dictionary:
	return PASSIVE_ITEMS.get(id, {})


static func find_equipment(id: String) -> Dictionary:
	return EQUIPMENT.get(id, {})


static func find_weapon(id: String) -> Dictionary:
	if id == "fish_launcher":
		return {"title": WEAPON_NAME, "icon": "fish", "rarity": "common", "accent": Color("#ffd166"), "desc": "Автоприцел на ближайшего врага"}
	if EXTRA_WEAPONS.has(id):
		return EXTRA_WEAPONS[id]
	return HERO_WEAPONS.get(id, {})


static func weapon_def(id: String) -> Dictionary:
	if id == "fish_launcher":
		return find_weapon(id)
	if EXTRA_WEAPONS.has(id):
		return EXTRA_WEAPONS[id]
	return HERO_WEAPONS.get(id, {})


## Weapon ids that belong to the hero kit: base weapon + passive abilities.
static func hero_weapon_ids(hero_id: String) -> Array:
	var result: Array = []
	var hero: Dictionary = HEROES.get(hero_id, {})
	if hero.is_empty():
		return result
	result.append(String(hero.get("base_weapon", "")))
	for wid in hero.get("abilities", []):
		result.append(String(wid))
	return result


## Hero id owning this weapon, or "" for generic weapons available to all.
static func weapon_owner(wid: String) -> String:
	for hid in HERO_ORDER:
		var hero: Dictionary = HEROES[hid]
		if String(hero.get("base_weapon", "")) == wid:
			return String(hid)
		if hero.get("abilities", []).has(wid):
			return String(hid)
	return ""


static func rarity_info(rarity: String) -> Dictionary:
	return RARITIES.get(rarity, RARITIES["common"])


## Weight of one passive item in chest / merchant rolls. The air-jump item is
## common while the hero has no extra jump, then every next copy is rarer.
static func item_roll_weight(id: String, counts: Dictionary = {}) -> float:
	var def: Dictionary = PASSIVE_ITEMS.get(String(id), {})
	if def.is_empty():
		return 0.0
	var w := float(RARITIES[String(def.get("rarity", "common"))]["item_weight"])
	if String(id) == JUMP_ITEM_ID:
		var owned: int = int(counts.get(String(id), 0))
		if owned <= 0:
			w = float(RARITIES["common"]["item_weight"])
		else:
			w = float(RARITIES["common"]["item_weight"]) * pow(JUMP_ITEM_WEIGHT_DECAY, float(owned))
	return w


## Picks one item id from the pool weighted by the item rarity weight.
## Optional `allowed_rarities` limits the pool (used by rare chests).
## `counts` is the hero's owned item counts (for the decaying jump item weight).
static func pick_weighted_item(item_ids: Array, roll: float, allowed_rarities: Array = [], counts: Dictionary = {}) -> String:
	var filtered: Array = []
	for id in item_ids:
		var def: Dictionary = PASSIVE_ITEMS.get(String(id), {})
		if def.is_empty():
			continue
		if allowed_rarities.is_empty() or allowed_rarities.has(String(def.get("rarity", "common"))):
			filtered.append(String(id))
	if filtered.is_empty():
		return ""
	var total := 0.0
	for id in filtered:
		total += item_roll_weight(String(id), counts)
	var point := clampf(roll, 0.0, 0.999999) * total
	for id in filtered:
		var w := item_roll_weight(String(id), counts)
		if point < w:
			return id
		point -= w
	return String(filtered[filtered.size() - 1])


## Coins for one kill: stronger enemies pay more. Golden enemies pay x4,
## other modified enemies x2, elites x2 more, bosses x3 and final-wave
## enemies x2. All coin drops are cut to one third.
static func coin_drop(kind: String, modifier: String, is_elite: bool, is_boss: bool, final_wave: bool) -> int:
	var base := int(COIN_DROP_BY_KIND.get(kind, 1))
	var mult := 1.0
	if modifier == "golden":
		mult *= 4.0
	elif modifier != "":
		mult *= 2.0
	if is_elite:
		mult *= 2.0
	if is_boss:
		mult *= 3.0
	if final_wave:
		mult *= 2.0
	return maxi(1, int(round(float(base) * mult / 3.0)))


## Chest price in coins: every opened chest makes the next one more expensive.
static func coin_chest_cost(chests_opened: int) -> int:
	return mini(COIN_CHEST_MAX_COST, COIN_CHEST_BASE_COST + COIN_CHEST_COST_STEP * maxi(chests_opened, 0))


## Merchant price of a passive item: depends on its rarity.
static func coin_item_price(item_id: String) -> int:
	var def: Dictionary = PASSIVE_ITEMS.get(item_id, {})
	return int(COIN_PRICE_BY_RARITY.get(String(def.get("rarity", "common")), 20))


static func default_unlocked_weapons() -> Array:
	var result: Array = []
	for id in EXTRA_WEAPON_ORDER:
		if int(EXTRA_WEAPONS[id].get("cost", 0)) <= 0:
			result.append(id)
	return result


static func default_unlocked_items() -> Array:
	var result: Array = []
	for id in ITEM_ORDER:
		if int(PASSIVE_ITEMS[id].get("cost", 0)) <= 0:
			result.append(id)
	return result


static func upgrade_cost(id: String, current_level: int) -> int:
	if not META_UPGRADES.has(id):
		return 0
	var def: Dictionary = META_UPGRADES[id]
	return int(def["base_cost"]) + int(def["cost_step"]) * current_level


## Fish earned for one finished run.
static func calc_fish_reward(run_stats: Dictionary) -> int:
	var kills := int(run_stats.get("kills", 0))
	var survival := float(run_stats.get("survival_time", 0.0))
	var chests := int(run_stats.get("chests_opened", 0))
	var phase2_time := float(run_stats.get("phase2_time", 0.0))
	var final_kills := int(run_stats.get("final_wave_kills", 0))
	# 2 fish for every kill; final-wave kills pay double extra.
	var base := kills * 2 + final_kills * 2 + int(floor(survival / 2.0)) + chests * 10
	if phase2_time > 0.0:
		base += 25
	return base


static func format_timer(total_seconds: float) -> String:
	var s := maxi(0, int(floor(total_seconds + 0.0001)))
	var minutes := s / 60
	var seconds := s % 60
	return "%02dм %02dс" % [minutes, seconds]
