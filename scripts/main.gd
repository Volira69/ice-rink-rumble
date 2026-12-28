class_name GameMain
extends Node3D
## Entry point and game loop for "Ice Rink Rumble".
## Owns the arena, camera, timers, waves, spatial hash, XP, chests, hazards,
## portals, extra weapons and meta-progression hooks. Combat uses lightweight
## distance checks from SpatialHash instead of physics bodies.

enum State { MENU, PLAYING, LEVEL_UP, PAUSED, GAME_OVER, CHEST_CHOICE, MERCHANT }

static var start_immediately := false

const CAMERA_LOOK_HEIGHT := 1.2
const MENU_CAMERA_RADIUS := 10.6
const MENU_CAMERA_HEIGHT := 4.1
# Spatial hash cell size. For the 150x150 arena: at most 38x38 cells, queries of
# 6-8 m touch at most 5x5 cells, and the rebuild is still a single O(n) pass.
const HASH_CELL := 4.0
const MUSIC_VOLUME_DB := -8.0
const MUSIC_FADE_TIME := 4.0  # long crossfade: music changes very subtly
const MAX_FIRE_HAZARDS := 70
## Cosmetic FX budget: at 5+ minutes the arena has 90-190 enemies and dozens of
## hits per frame. Without caps the burst particles and damage labels explode
## into hundreds of nodes and tank the frame rate; extras are skipped instead.
const MAX_FX_CHILDREN := 110
const FX_BURSTS_PER_FRAME := 8
const MAX_DAMAGE_NUMBERS := 44
const MAX_POOLED_FISH := 64
const MAX_POOLED_PER_KIND := 64
const FOOTPRINT_MAX := 36
const FOOTPRINT_LIFE := 4.5
const FOOTPRINT_INTERVAL := 0.24

const DMG_WHITE := Color("#ffffff")
const DMG_CRIT := Color("#ffe45c")
const DMG_PLAYER := Color("#ff596e")

const SFX_NAMES := [
	"shoot", "hit", "enemy_die", "xp", "hurt", "level_up", "phase_two", "game_over",
	"ui_click", "ui_confirm", "spawn", "chest", "item", "weapon_get", "ice_breath",
	"penguin_cry", "ice_net", "snowball", "snowball_hit", "beak_sword", "bomb_throw",
	"bomb", "zap", "boss_die", "portal", "boss", "buy", "deny",
	"roll", "run_step", "heal", "hit_melee", "fish_catch",
	"altar_activate",
]

var state: int = State.MENU
var phase: int = 1
var phase1_time_remaining: float = GameConfig.PHASE1_DURATION
var surge_triggered := false
var surge_timer := 0.0
var phase2_elapsed: float = 0.0
var total_phase2_elapsed: float = 0.0
var enemy_scale: float = 1.0
var spawn_timer: float = 0.0
var kills: int = 0
var pending_level_ups: int = 0
var chest_choice_options: Array = []
var chest_choice_rare := false
var chest_choice_free := false
var coins: int = 0
var _coin_popup_pending := 0
var _xp_popup_pending := 0
var _coin_popup_timer := 0.0
var _xp_popup_timer := 0.0
var _coin_popup_total := 0
var _xp_popup_total := 0
var _xp_popup_label: Label3D = null
var _coin_popup_label: Label3D = null
var merchants: Array = []
var merchant_root: Node3D
var merchant_open = null
var microwaves: Array = []
var microwave_root: Node3D
var microwave_open = null
var microwave_offer := ""
var microwave_exchanges_left := 0
var microwave_broken := false
var jars: Array = []
var jar_root: Node3D
var combo_count: int = 0
var combo_timer: float = 0.0
var enemy_speed_bonus := 0.0
var level: int = 1
var run_time: float = 0.0
var level_portal: LevelPortal = null
var exit_portal: LevelPortal = null
var final_wave_active := false
var boss_defeated := false
var boss_enemy = null
var _boss_spawned_at_step := {}
var final_wave_kills: int = 0
var _phase2_refill_timer := 0.0
var _portal_arm_timer := 0.0
var _portal_need_exit := false
var _exit_arm_timer := 0.0
var _exit_need_exit := false

var enemies: Array = []
var projectiles: Array = []
var xp_orbs: Array = []
var chests: Array = []
var hazards: Array = []
var active_portals: Array = []
var spatial_hash: SpatialHash
var _next_enemy_id: int = 1
var _next_chest_id: int = 1
var _rng := RandomNumberGenerator.new()
var _death_bomb_chain := 0

var player: Player
var hud: GameHud
var weapons: WeaponSystem
var camera_rig: CameraRig
var camera: Camera3D
var world_env: WorldEnvironment
var key_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var arena: Arena
var towers: Array = []
var altars: Array = []
var altar_pack: Array = []
var altar_respawn_timer := 0.0
var altar_respawn_timers: Array = []
var _altar_pack_altar = null
var altar_spawn_timer := 0.0
var altar_spawn_pos := Vector3.ZERO
var altar_spawn_count := 0

# Weather events, cursed snowmen and Ice Coloss boss phases.
var weather_kind := ""
var weather_timer := 0.0
var weather_calm_timer := 0.0
var _weather_index := 0
var weather_enemy_mult := 1.0
var _fog_base_density := 0.0085
var _fog_base_color := Color("#9bb6d4")
var _snow_base_amount := 155
var _backdrop_root: Node3D
var _moon_root: Node3D
var _moon_time := 0.0
var _moon_base := Vector3.ZERO
var cursed_snowmen: Array = []
var boss_shards: Array = []
var coloss_phase := 0
var avalanche_active := false
var avalanche_timer := 0.0
var avalanche_warnings: Array = []
var totems: Array = []
var bonus_spawn_rate := 0.0
var _bonus_spawn_accum := 0.0
var snowfall: CPUParticles3D
var fx_root: Node3D
var hazard_root: Node3D
var portal_root: Node3D
var chest_root: Node3D
var audio_root: Node

var _flash_material: StandardMaterial3D
var _fx_mesh_cache: Dictionary = {}
var _soft_dot_cache: GradientTexture2D
var _fx_add_mat_cache: Dictionary = {}
var _fx_ring_mesh_cache: Dictionary = {}
var _cone_mesh_cache: Dictionary = {}
var _lightning_mesh: CylinderMesh
var _hazard_disc_mesh: CylinderMesh
var _hazard_flame_mesh: CylinderMesh
var _hazard_disc_mat: StandardMaterial3D
var _hazard_flame_mat: StandardMaterial3D
var _damage_font: Font
var _damage_numbers: Array = []
var _damage_label_pool: Array = []
var _fx_burst_frame := -1
var _fx_burst_budget := 0
var _menu_cam_time := 0.0
var _cam_shake_time := 0.0
var _cam_shake_strength := 0.0
var _gameover_shown := false
var _end_stats: Dictionary = {}
var _scale_apply_timer := 0.0

# Spawn timers.
var _chest_spawn_timer := 0.0
var _phase2_elite_timer := 0.0
var _phase2_boss_timer := 0.0
var _boss_index := 0
var phase1_boss_timer := 0.0
var event_timer := 0.0
var _event_index := 0

# Run counters.
var _run_slimes := 0
var _run_chests := 0
var _run_damage := 0.0
var _run_xp := 0
var _last_survival_check := 0
var _edge_pending := false
var _pending_chest_ach: Array = []

# Penguin comments (short phrases shown occasionally).
var _penguin_comment_cooldown := 0.0
var _penguin_comment_pool: Array = ["Не сдавайся!", "Это было близко!", "Рыба — это сила!", "Ещё один сундук!", "Держись!", "Снег не помеха!", "Вперёд, пингвин!", "Ты справишься!", "Отличный удар!", "Не останавливайся!", "Холодно? Мне нет!", "Пингвины не сдаются!", "Беги быстрее!", "Враги боятся тебя!", "Рыбомёт — огонь!", "Мороз тебе не страшен!", "Ты герой!", "Так держать!", "Удача на твоей стороне!", "Победа близко!"]
var _penguin_comment_used: Array = []
var _kill_streak_count := 0
var _kill_streak_timer := 0.0
var _low_hp_commented := false

# Golden fish state.
var golden_fish: Node3D = null
var golden_fish_timer := 0.0
var golden_fish_spawn_timer := 60.0
var golden_fish_caught := false
var aurora_node: Node3D = null
var _magnet_timer := 0.0
var snow_whirlwinds: Array = []
var _snow_whirlwind_timer := 15.0

# DPS meter and combo.
var _combat_clock := 0.0
var _dps_events: Array = []
var _dps_sum := 0.0

# Pools.
var _fish_pool: Array = []
var _enemy_pool: Dictionary = {}

# Footprints.
var _footprints: Array = []
var _footprint_timer := 0.0
var _game_speed := 1
var _speed_override := 1
var r_hold_timer := 0.0
var _reload_pending := false
var _window_focused := true
var _mouse_capture_disabled := false
var _footprint_side := 1

# Sound throttles.
var _xp_sfx_cooldown := 0.0
var _hit_sfx_cooldown := 0.0
var _die_sfx_cooldown := 0.0
var _zap_sfx_cooldown := 0.0

var _sfx_streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor := 0
var _music_player: AudioStreamPlayer
var _music_tense_player: AudioStreamPlayer
var _music_tween: Tween
var _music_duck_tween: Tween
var _music_tense_on := false
var _shot_mode := false
var _shot_gameplay := false
var _shot_pause := false
var _shot_opened := false
var _shot_hero := ""
var _shot_timer := 0.0
var _music_current_track := ""

# Start-of-run portal intro: portal opens, the hero walks out, then the timer
# and enemy waves begin.
const INTRO_OPEN_TIME := 0.5
const INTRO_WALK_TIME := 1.3
const INTRO_SETTLE_TIME := 0.3
const INTRO_TOTAL_TIME := INTRO_OPEN_TIME + INTRO_WALK_TIME + INTRO_SETTLE_TIME
const INTRO_PORTAL_Z := -0.55
var _intro_active := false
var _intro_time := 0.0
var _intro_portal: LevelPortal = null
var _intro_emerge_started := false
var _intro_emerge_done := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Helper/test windows can switch mouse capture off completely, so they never
	# lock the user's cursor inside a background window.
	_mouse_capture_disabled = OS.get_environment("IRR_NO_MOUSE_CAPTURE") == "1" or OS.get_cmdline_user_args().has("--no-mouse-capture") or OS.get_cmdline_args().has("--no-mouse-capture")
	_ensure_input_actions()
	_rng.randomize()
	spatial_hash = SpatialHash.new(HASH_CELL)
	_damage_font = load("res://assets/fonts/RussoOne-Regular.ttf")
	_build_environment()
	_apply_level_look()
	_build_arena()
	_build_towers()
	_build_fx_roots()
	_build_player()
	_build_weapons()
	_build_camera()
	_build_snowfall()
	_build_audio()
	_build_footprints()

	hud = GameHud.new()
	hud.name = "HudLayer"
	hud.main = self
	add_child(hud)
	hud.start_requested.connect(_on_start_requested)
	hud.upgrade_chosen.connect(_on_upgrade_chosen)
	hud.resume_requested.connect(_on_resume_requested)
	hud.restart_requested.connect(_on_restart_requested)
	hud.menu_requested.connect(_on_menu_requested)
	hud.pause_requested.connect(_on_pause_requested)
	hud.chest_choice_chosen.connect(_on_chest_choice_chosen)
	hud.merchant_purchase_requested.connect(_on_merchant_purchase)
	hud.merchant_closed.connect(_on_merchant_closed)
	hud.microwave_exchange_requested.connect(_on_microwave_exchange)
	hud.ui_sound.connect(_on_ui_sound)
	hud.settings_changed.connect(_on_setting_changed)
	var ach_node = get_node_or_null("/root/Achievements")
	if ach_node != null and not ach_node.achievement_unlocked.is_connected(_on_achievement_unlocked):
		ach_node.achievement_unlocked.connect(_on_achievement_unlocked)

	_flash_material = StandardMaterial3D.new()
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color(1.0, 1.0, 1.0, 0.45)
	_apply_settings()
	_enter_menu_state()
	var args := OS.get_cmdline_user_args()
	if start_immediately or args.has("--autostart"):
		start_immediately = false
		start_game.call_deferred()

	for a in args:
		if String(a).begins_with("--speed="):
			_speed_override = clampi(int(String(a).substr(8)), 1, 5)
	_game_speed = _speed_override
	Engine.time_scale = float(_game_speed)
	if args.has("--shot"):
		_shot_mode = true
		_shot_timer = 3.0
	for a in args:
		if String(a).begins_with("--shot-at="):
			_shot_mode = true
			_shot_gameplay = true
			_shot_timer = float(String(a).substr(10))
	_shot_pause = args.has("--shot-pause")
	for a in args:
		if String(a).begins_with("--shot-hero="):
			_shot_hero = String(a).substr(12)


# ===========================================================================
# World construction
# ===========================================================================

func _ensure_input_actions() -> void:
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("move_up", [KEY_W, KEY_UP])
	_add_key_action("move_down", [KEY_S, KEY_DOWN])
	_add_key_action("run", [KEY_SHIFT])
	_add_key_action("roll", [KEY_F])
	_add_key_action("jump", [KEY_SPACE])
	_add_key_action("slide", [KEY_CTRL])
	_add_key_action("interact", [KEY_E])
	_add_key_action("toggle_hud", [KEY_F10])


func _add_key_action(action_name: String, keys: Array) -> void:
	if InputMap.has_action(action_name):
		InputMap.erase_action(action_name)
	InputMap.add_action(action_name, 0.2)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action_name, ev)


func _build_environment() -> void:
	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env := Environment.new()

	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#0c1b36")
	sky_material.sky_horizon_color = Color("#35557e")
	sky_material.sky_curve = 0.14
	sky_material.ground_bottom_color = Color("#14263d")
	sky_material.ground_horizon_color = Color("#3f628a")
	# No sun disc in the sky: the map has one moon instead.
	sky_material.sun_angle_max = 0.0
	sky_material.sun_curve = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky

	env.background_energy_multiplier = 0.75
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.52
	env.ambient_light_sky_contribution = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.9

	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_strength = 0.9
	env.glow_bloom = 0.025
	env.glow_hdr_threshold = 1.35
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	env.fog_enabled = true
	env.fog_light_color = Color("#9bb6d4")
	env.fog_light_energy = 0.58
	env.fog_density = 0.0085
	env.fog_sky_affect = 0.16
	env.fog_aerial_perspective = 0.35
	env.fog_sun_scatter = 0.0

	env.adjustment_enabled = true
	env.adjustment_saturation = 1.14
	env.adjustment_contrast = 1.05

	world_env.environment = env
	add_child(world_env)

	key_light = DirectionalLight3D.new()
	key_light.name = "KeyLight"
	key_light.rotation_degrees = Vector3(-52.0, -34.0, 0.0)
	key_light.light_color = Color("#dbeaff")
	key_light.light_energy = 1.16
	key_light.shadow_enabled = true
	# One shadow map that stops at 48 m: 4 cascades over 70 m cost too much
	# with 200+ animated enemies in phase 2.
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key_light.directional_shadow_max_distance = 48.0
	key_light.directional_shadow_fade_start = 0.9
	key_light.shadow_blur = 1.8
	key_light.shadow_opacity = 0.9
	add_child(key_light)

	fill_light = DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.rotation_degrees = Vector3(-34.0, 138.0, 0.0)
	fill_light.light_color = Color("#7cc2ff")
	fill_light.light_energy = 0.20
	fill_light.shadow_enabled = false
	add_child(fill_light)


func _build_arena() -> void:
	# The arena is generated in code (scripts/arena.gd) so the visual relief and
	# the movement height field always match. Arena.configure sets the size,
	# theme and bounds of the current level.
	Arena.configure(level)
	if arena != null and is_instance_valid(arena):
		arena.queue_free()
	if portal_root != null:
		for child in portal_root.get_children():
			child.queue_free()
	arena = Arena.new()
	arena.name = "FrozenArena"
	add_child(arena)
	_build_backdrop()


## Dense winter forest behind the arena walls, the snow apron around it and
## the single moon that glides slowly across the top of the map.
func _build_backdrop() -> void:
	if _backdrop_root != null and is_instance_valid(_backdrop_root):
		_backdrop_root.queue_free()
	_backdrop_root = Node3D.new()
	_backdrop_root.name = "WinterBackdrop"
	add_child(_backdrop_root)
	var half := Arena.half
	var rng := RandomNumberGenerator.new()
	rng.seed = 99173 + level * 37

	# Snow apron around the arena (four strips, so the sunken basins and hills
	# inside the walls stay visible instead of being covered by one big plane).
	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color("#cbdced")
	snow_mat.roughness = 0.92
	var apron_gap := half + 3.2
	var apron_outer := half + 480.0
	var apron_width := apron_outer - apron_gap
	for side in [-1.0, 1.0]:
		var east_west_plane := PlaneMesh.new()
		east_west_plane.size = Vector2(apron_width, apron_outer * 2.0)
		var ew_ground := MeshInstance3D.new()
		ew_ground.mesh = east_west_plane
		ew_ground.material_override = snow_mat
		ew_ground.position = Vector3(side * (apron_gap + apron_width * 0.5), -0.4, 0.0)
		ew_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(ew_ground)
		var north_south_plane := PlaneMesh.new()
		north_south_plane.size = Vector2(apron_gap * 2.0, apron_width)
		var ns_ground := MeshInstance3D.new()
		ns_ground.mesh = north_south_plane
		ns_ground.material_override = snow_mat
		ns_ground.position = Vector3(0.0, -0.4, side * (apron_gap + apron_width * 0.5))
		ns_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(ns_ground)

	# Soft snow hills far behind the forest for depth.
	var hill_mat := StandardMaterial3D.new()
	hill_mat.albedo_color = Color("#b8cfe6")
	hill_mat.roughness = 0.95
	var hill_mesh := SphereMesh.new()
	hill_mesh.radius = 1.0
	hill_mesh.height = 2.0
	hill_mesh.radial_segments = 14
	hill_mesh.rings = 7
	var hill_trs: Array = []
	var hill_count := 52 if half > 60.0 else 28
	for i in hill_count:
		var a := TAU * float(i) / float(hill_count) + rng.randf_range(-0.08, 0.08)
		var rr := half + rng.randf_range(45.0, 105.0)
		var hw := rng.randf_range(24.0, 52.0)
		var hh := rng.randf_range(5.0, 13.0)
		hill_trs.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(hw, hh, hw * 0.8)), Vector3(cos(a) * rr, hh * 0.1 - 0.4, sin(a) * rr)))
	_add_backdrop_multimesh(hill_mesh, hill_mat, hill_trs)

	# Dense ring of tall snow-covered pines behind the walls.
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color("#3b2c27")
	trunk_mat.roughness = 0.9
	var pine_mat := StandardMaterial3D.new()
	pine_mat.albedo_color = Color("#123e4c")
	pine_mat.roughness = 0.85
	var snow_pine_mat := StandardMaterial3D.new()
	snow_pine_mat.albedo_color = Color("#e6f2fc")
	snow_pine_mat.roughness = 0.86
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 8
	trunk_mesh.rings = 1
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.0
	cone_mesh.bottom_radius = 1.0
	cone_mesh.height = 1.0
	cone_mesh.radial_segments = 10
	cone_mesh.rings = 2
	var trunk_trs: Array = []
	var pine_trs: Array = []
	var snow_trs: Array = []
	var tree_count := 1280 if half > 60.0 else 560
	var start := half + 6.0
	var outer := half + 98.0
	for i in tree_count:
		var side := rng.randi_range(0, 3)
		var along := rng.randf_range(-outer, outer)
		var off := start + (outer - start) * pow(rng.randf(), 1.55)
		var tx := 0.0
		var tz := 0.0
		match side:
			0: tx = -off; tz = along
			1: tx = off; tz = along
			2: tx = along; tz = -off
			_: tx = along; tz = off
		# Never inside the playable square.
		if absf(tx) < half + 4.0 and absf(tz) < half + 4.0:
			continue
		var H := rng.randf_range(11.0, 21.0)
		var rot := rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, rot)
		var ty := -0.35 + rng.randf_range(0.0, 1.4)
		trunk_trs.append(Transform3D(basis.scaled(Vector3(H * 0.075, H * 0.34, H * 0.075)), Vector3(tx, ty + H * 0.16, tz)))
		var tier_y := [0.23, 0.45, 0.64, 0.80]
		var tier_rad := [0.29, 0.235, 0.18, 0.12]
		var tier_h := [0.34, 0.29, 0.25, 0.22]
		for k in 4:
			var rad: float = H * float(tier_rad[k])
			var hh: float = H * float(tier_h[k])
			pine_trs.append(Transform3D(Basis(Vector3.UP, rot + float(k) * 0.55).scaled(Vector3(rad, hh, rad)), Vector3(tx, ty + H * float(tier_y[k]), tz)))
			if k >= 2:
				var sr: float = rad * 0.62
				var sh: float = hh * 0.58
				snow_trs.append(Transform3D(Basis(Vector3.UP, rot + float(k) * 0.55).scaled(Vector3(sr, sh, sr)), Vector3(tx, ty + H * (float(tier_y[k]) + 0.055), tz)))
	_add_backdrop_multimesh(trunk_mesh, trunk_mat, trunk_trs)
	_add_backdrop_multimesh(cone_mesh, pine_mat, pine_trs)
	_add_backdrop_multimesh(cone_mesh, snow_pine_mat, snow_trs)

	# One glowing moon high above the top edge of the map, drifting slowly.
	_moon_root = Node3D.new()
	_moon_root.name = "Moon"
	_backdrop_root.add_child(_moon_root)
	_moon_base = Vector3(0.0, 62.0, -(half + 38.0))
	_moon_root.position = _moon_base
	var moon_mat := StandardMaterial3D.new()
	moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	moon_mat.albedo_color = Color("#f4f9ff")
	moon_mat.emission_enabled = true
	moon_mat.emission = Color("#dcecff")
	moon_mat.emission_energy_multiplier = 1.2
	moon_mat.disable_fog = true
	moon_mat.no_depth_test = true
	moon_mat.render_priority = 2
	var moon_mesh := SphereMesh.new()
	moon_mesh.radius = 8.5
	moon_mesh.height = 17.0
	moon_mesh.radial_segments = 32
	moon_mesh.rings = 16
	var moon := MeshInstance3D.new()
	moon.name = "MoonDisc"
	moon.mesh = moon_mesh
	moon.material_override = moon_mat
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moon_root.add_child(moon)
	# Soft halo billboard around the moon.
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_mat.billboard_keep_scale = true
	halo_mat.albedo_color = Color(0.62, 0.78, 1.0, 0.55)
	halo_mat.albedo_texture = _make_soft_dot_texture()
	halo_mat.disable_fog = true
	halo_mat.no_depth_test = true
	halo_mat.render_priority = 1
	var halo_quad := QuadMesh.new()
	halo_quad.size = Vector2(54.0, 54.0)
	halo_quad.material = halo_mat
	var halo := MeshInstance3D.new()
	halo.mesh = halo_quad
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moon_root.add_child(halo)
	# Craters on the camera-facing side of the moon.
	var crater_mat := StandardMaterial3D.new()
	crater_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	crater_mat.albedo_color = Color("#c8d8ee")
	crater_mat.emission_enabled = true
	crater_mat.emission = Color("#b9cbe6")
	crater_mat.emission_energy_multiplier = 0.6
	crater_mat.disable_fog = true
	crater_mat.no_depth_test = true
	crater_mat.render_priority = 3
	for c in [[-2.4, 1.8, 2.2], [2.1, 2.6, 1.6], [2.9, -1.4, 2.0], [-1.6, -2.9, 1.7], [0.2, 0.4, 2.6], [-4.0, -0.6, 1.2], [4.4, 0.8, 1.0]]:
		var cx: float = float(c[0])
		var cy: float = float(c[1])
		var cr: float = float(c[2])
		var cz: float = sqrt(maxf(0.0, 8.5 * 8.5 - cx * cx - cy * cy)) - 0.25
		var cm := SphereMesh.new()
		cm.radius = cr
		cm.height = cr * 2.0
		cm.radial_segments = 14
		cm.rings = 7
		var crater := MeshInstance3D.new()
		crater.mesh = cm
		crater.material_override = crater_mat
		crater.position = Vector3(cx, cy, cz)
		crater.scale = Vector3(1.0, 1.0, 0.22)
		crater.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_moon_root.add_child(crater)


func _add_backdrop_multimesh(mesh: Mesh, mat: Material, transforms: Array) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_backdrop_root.add_child(node)


func _update_moon(delta: float) -> void:
	# Moon is static decor in the sky: do not move it, do not follow camera.
	pass


## Lighting, sky and fog per level: 1 day snow, 2 lilac twilight, 3 teal aurora,
## 4 dark storm over the boss lair.
func _apply_level_look() -> void:
	if world_env == null or key_light == null or fill_light == null:
		return
	var env: Environment = world_env.environment
	if env == null or env.sky == null:
		return
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	var looks := {
		1: {"top": "#0c1b36", "hor": "#35557e", "gbot": "#14263d", "ghor": "#3f628a",
			"key": "#dbeaff", "key_e": 1.16, "fill": "#7aa7e8", "fill_e": 0.32,
			"fog": "#9bb6d4", "fog_d": 0.0085, "amb": 0.52, "expo": 0.9, "bg_e": 0.75},
		2: {"top": "#161a40", "hor": "#5966aa", "gbot": "#1e2448", "ghor": "#6874bc",
			"key": "#d9dcff", "key_e": 1.05, "fill": "#8f9cff", "fill_e": 0.34,
			"fog": "#95a0dd", "fog_d": 0.0095, "amb": 0.5, "expo": 0.9, "bg_e": 0.75},
		3: {"top": "#0a2e3c", "hor": "#4aa9a0", "gbot": "#123b42", "ghor": "#5cbcae",
			"key": "#d8fff4", "key_e": 1.08, "fill": "#5fffd0", "fill_e": 0.34,
			"fog": "#7fc6bd", "fog_d": 0.009, "amb": 0.5, "expo": 0.88, "bg_e": 0.78},
		4: {"top": "#080d1e", "hor": "#343e63", "gbot": "#101528", "ghor": "#43476e",
			"key": "#d4deff", "key_e": 1.02, "fill": "#ff9a6c", "fill_e": 0.26,
			"fog": "#4c5176", "fog_d": 0.011, "amb": 0.46, "expo": 0.92, "bg_e": 0.8},
	}
	var look: Dictionary = looks[clampi(level, 1, GameConfig.LEVEL_COUNT)]
	if sky_mat != null:
		sky_mat.sky_top_color = Color(look["top"])
		sky_mat.sky_horizon_color = Color(look["hor"])
		sky_mat.ground_bottom_color = Color(look["gbot"])
		sky_mat.ground_horizon_color = Color(look["ghor"])
	key_light.light_color = Color(look["key"])
	key_light.light_energy = float(look["key_e"])
	fill_light.light_color = Color(look["fill"])
	fill_light.light_energy = float(look["fill_e"])
	_fog_base_color = Color(look["fog"])
	_fog_base_density = float(look["fog_d"])
	env.fog_light_color = _fog_base_color
	env.fog_density = _fog_base_density
	env.ambient_light_energy = float(look["amb"])
	env.background_energy_multiplier = float(look["bg_e"])
	env.tonemap_exposure = float(look["expo"])


## Random interactable spot on the flat lowland: at least `min_dist` and at most
## `max_dist` metres from every other tower, totem, altar, merchant and
## microwave (chests only need a small gap).
func _spot_free_for_interact(x: float, z: float, clear_pad: float, min_dist: float, max_dist: float) -> bool:
	if absf(x) > Arena.low - 4.0 or absf(z) > Arena.low - 4.0:
		return false
	if absf(Arena.height_at(x, z)) > 0.01:
		return false
	# Keep the whole footprint clear of hills, ramps and basin rims.
	var pad := clear_pad + 1.0
	for i in 4:
		var a := TAU * float(i) / 4.0
		if absf(Arena.height_at(x + cos(a) * pad, z + sin(a) * pad)) > 0.02:
			return false
	if Arena.hit_obstacle(x, z, clear_pad):
		return false
	var p := Vector2(x, z)
	var pts: Array = []
	for t in towers:
		if t != null and is_instance_valid(t):
			pts.append(Vector2(t.global_position.x, t.global_position.z))
	for t in totems:
		if t != null and is_instance_valid(t):
			pts.append(Vector2(t.global_position.x, t.global_position.z))
	for a in altars:
		if a != null and is_instance_valid(a):
			pts.append(Vector2(a.global_position.x, a.global_position.z))
	for m in merchants:
		if m != null and is_instance_valid(m):
			pts.append(Vector2(m.global_position.x, m.global_position.z))
	for m in microwaves:
		if m != null and is_instance_valid(m):
			pts.append(Vector2(m.global_position.x, m.global_position.z))
	for other in pts:
		var d: float = p.distance_to(other)
		if d < min_dist or d > max_dist:
			return false
	for c in chests:
		if c != null and is_instance_valid(c) and p.distance_to(Vector2(c.global_position.x, c.global_position.z)) < 4.0:
			return false
	return true


func _find_interact_spot(clear_pad: float, min_dist: float = 10.0, max_dist: float = 10000.0, avoid_player: float = 0.0, origin_min: float = 0.0) -> Vector2:
	for _attempt in 1200:
		var angle := _rng.randf_range(0.0, TAU)
		var dist := _rng.randf_range(0.0, Arena.low * 0.82)
		var x := cos(angle) * dist
		var z := sin(angle) * dist
		if origin_min > 0.0 and Vector2(x, z).length() < origin_min:
			continue
		if avoid_player > 0.0 and player != null:
			if Vector2(x - player.global_position.x, z - player.global_position.z).length() < avoid_player:
				continue
		if _spot_free_for_interact(x, z, clear_pad, min_dist, max_dist):
			return Vector2(x, z)
	# Fallback: scan the lowland grid for any clear spot.
	var grid_step := 5.0
	var lim := int(Arena.low / grid_step) - 1
	for ix in range(-lim, lim + 1):
		for iz in range(-lim, lim + 1):
			var gx := float(ix) * grid_step + grid_step * 0.5
			var gz := float(iz) * grid_step + grid_step * 0.5
			if origin_min > 0.0 and Vector2(gx, gz).length() < origin_min:
				continue
			if _spot_free_for_interact(gx, gz, clear_pad, min_dist, max_dist):
				return Vector2(gx, gz)
	return Vector2(35.0, 35.0)


## 12..20 beacon (item) towers on the lowland, each in a random spot.
func _build_towers() -> void:
	for old_tower in towers:
		if old_tower != null and is_instance_valid(old_tower):
			old_tower.queue_free()
	towers.clear()
	var count := _rng.randi_range(GameConfig.TOWER_MIN, GameConfig.TOWER_MAX)
	for _i in count:
		var spot := _find_interact_spot(2.7, 11.0, 10000.0, 0.0, 28.0)
		var tower := WardTower.new()
		tower.name = "WardTower"
		tower.position = Vector3(spot.x, Arena.height_at(spot.x, spot.y), spot.y)
		add_child(tower)
		tower.setup(self)
		tower.scale = Vector3(0.6667, 0.6667, 0.6667)
		towers.append(tower)
		Arena.colliders.append(Vector3(spot.x, spot.y, WardTower.TOWER_COLLIDER_RADIUS * 0.6667))
	Arena._rebuild_collider_grid()


func _find_tower_spot(anchor: Vector2) -> Vector2:
	var best := anchor
	var best_d := INF
	for ix in range(-5, 6):
		for iz in range(-5, 6):
			var x := anchor.x + float(ix) * 2.5
			var z := anchor.y + float(iz) * 2.5
			if absf(x) > Arena.low - 4.0 or absf(z) > Arena.low - 4.0:
				continue
			if x * x + z * z < 24.0 * 24.0:
				continue
			if absf(Arena.height_at(x, z)) > 0.01:
				continue
			if Arena.hit_obstacle(x, z, 2.6):
				continue
			var d := Vector2(x - anchor.x, z - anchor.y).length()
			if d < best_d:
				best_d = d
				best = Vector2(x, z)
	return best


## Difficulty percent from all totems taken this run, relative to the base
## phase-1 spawn rate (15 enemies per 3 s = 5 per second).
func swarm_difficulty_percent() -> int:
	var base: float = maxf(0.1, float(GameConfig.SPAWN_COUNT_PHASE1) / GameConfig.SPAWN_INTERVAL)
	return int(round(bonus_spawn_rate / base * 100.0))


## Limited number of onslaught totems scattered over the level. There are
## none in the boss lair: only the boss lives there.
func _build_totems() -> void:
	for old_totem in totems:
		if old_totem != null and is_instance_valid(old_totem):
			old_totem.queue_free()
	totems.clear()
	if level >= GameConfig.LEVEL_COUNT:
		return
	var count: int = GameConfig.SWARM_TOTEMS_PER_LEVEL
	for _i in count:
		var spot := _find_interact_spot(2.4, 11.0, 10000.0, 0.0, 28.0)
		var totem := SwarmTotem.new()
		totem.name = "SwarmTotem"
		totem.position = Vector3(spot.x, Arena.height_at(spot.x, spot.y), spot.y)
		add_child(totem)
		totem.setup(self)
		totem.scale = Vector3(0.6667, 0.6667, 0.6667)
		totems.append(totem)


func _find_totem_spot(anchor: Vector2) -> Vector2:
	var best := anchor
	var best_d := INF
	for _pass in 2:
		for ix in range(-5, 6):
			for iz in range(-5, 6):
				var x := anchor.x + float(ix) * 2.5
				var z := anchor.y + float(iz) * 2.5
				if absf(x) > Arena.low - 5.0 or absf(z) > Arena.low - 5.0:
					continue
				if x * x + z * z < 13.0 * 13.0:
					continue
				if absf(Arena.height_at(x, z)) > 0.01:
					continue
				if Arena.hit_obstacle(x, z, 2.4):
					continue
				var blocked := false
				for t in towers:
					if t != null and is_instance_valid(t) and Vector2(x - t.global_position.x, z - t.global_position.z).length() < 6.0:
						blocked = true
						break
				if blocked:
					continue
				var d := Vector2(x - anchor.x, z - anchor.y).length()
				if d < best_d:
					best_d = d
					best = Vector2(x, z)
		if best_d < INF:
			break
		# Second pass: try the spot opposite from the centre.
		anchor = -anchor * 0.6
	return best


## E on a totem: applied at once, no window. Shows the difficulty percent.
func _interact_totem(totem) -> void:
	if state != State.PLAYING or totem == null or not is_instance_valid(totem) or player == null:
		return
	if not totem.use():
		return
	bonus_spawn_rate += float(GameConfig.SWARM_TOTEM_ENEMIES_PER_SEC)
	var pct := swarm_difficulty_percent()
	var tpos: Vector3 = totem.global_position
	_spawn_burst(tpos + Vector3(0.0, 2.9, 0.0), Color("#ff7a5c"), 22, 4.8, 0.18, 0.5)
	spawn_ring_fx(tpos + Vector3(0.0, 0.09, 0.0), 2.8, Color("#ff6a55"), 0.5, 0.16)
	_spawn_damage_number(player.global_position + Vector3(0.0, 2.55, 0.0), "СЛОЖНОСТЬ +%d%%" % pct, Color("#ff8a6b"), 40, true)
	add_camera_shake(0.16, 0.22)
	play_sfx("level_up", -3.0, 0.85)
	if hud != null:
		hud.set_interact_prompt("")
		hud.show_toast("УСЛОЖНЕНИЕ +%d%%" % pct, "Тотем натиска", "Врагов приходит на %d в секунду больше. Всего сложность +%d%%." % [int(round(bonus_spawn_rate)), pct], Color("#ff8a6b"), 2.8)


## Extra spawns from totems: every second of play adds bonus_spawn_rate enemies.
func _update_bonus_spawns(delta: float) -> void:
	if bonus_spawn_rate <= 0.0 or level >= GameConfig.LEVEL_COUNT:
		_bonus_spawn_accum = 0.0
		return
	_bonus_spawn_accum += bonus_spawn_rate * delta
	while _bonus_spawn_accum >= 1.0:
		_bonus_spawn_accum -= 1.0
		if enemies.size() < _active_enemy_cap():
			_spawn_wave(1)


## Called by a beacon tower when the hero stood in its zone for 5 seconds.
## The tower gives one random chest-style reward and stays used until the run ends.
func on_tower_blessing(tower) -> void:
	if player == null or player.is_dead:
		return
	var tpos: Vector3 = tower.global_position if tower != null and is_instance_valid(tower) else player.global_position
	_spawn_burst(tpos + Vector3(0.0, 4.9, 0.0), Color("#ffe08a"), 26, 5.2, 0.2, 0.6)
	_spawn_burst(tpos + Vector3(0.0, 1.0, 0.0), Color("#9fe6ff"), 16, 3.4, 0.18, 0.5)
	_spawn_burst(player.global_position + Vector3(0.0, 0.9, 0.0), Color("#ffe08a"), 16, 3.0, 0.18, 0.5)
	spawn_ring_fx(player.global_position, 2.4, Color("#ffd166"), 0.5, 0.14)
	add_camera_shake(0.18, 0.2)
	play_sfx("heal", -2.0, 1.0)
	var options := _roll_chest_options(false)
	if options.is_empty():
		# Nothing left to offer: the tower gives a warm snack instead.
		player.heal(15.0)
		hud.show_toast("БАШНЯ-МАЯК", "Снежный гостинец", "+15 HP", Color("#ffd166"), 2.4)
		play_sfx("item", -3.0, 0.9)
		return
	var choice: Dictionary = options[_rng.randi_range(0, options.size() - 1)]
	_grant_chest_reward(choice, false, "БАШНЯ-МАЯК")


# ===========================================================================
# Altar: a violet altar that summons a marked pack of strong mobs
# ===========================================================================

func _find_altar_spot() -> Vector2:
	return _find_interact_spot(2.8, 11.0, 10000.0, 12.0, 22.0)


func _altar_spot_blocked(x: float, z: float) -> bool:
	for t in towers:
		if t != null and is_instance_valid(t) and Vector2(x - t.global_position.x, z - t.global_position.z).length() < 8.0:
			return true
	for t in totems:
		if t != null and is_instance_valid(t) and Vector2(x - t.global_position.x, z - t.global_position.z).length() < 7.0:
			return true
	for a in altars:
		if a != null and is_instance_valid(a) and Vector2(x - a.global_position.x, z - a.global_position.z).length() < 12.0:
			return true
	for m in merchants:
		if m != null and is_instance_valid(m) and Vector2(x - m.global_position.x, z - m.global_position.z).length() < 7.0:
			return true
	for mw in microwaves:
		if mw != null and is_instance_valid(mw) and Vector2(x - mw.global_position.x, z - mw.global_position.z).length() < 7.0:
			return true
	return false


func _spawn_altars_initial() -> void:
	for _i in GameConfig.ALTAR_COUNT:
		if altars.size() >= GameConfig.ALTAR_COUNT:
			break
		_spawn_altar()


func _spawn_altar() -> void:
	if level >= GameConfig.LEVEL_COUNT or player == null:
		return
	if altars.size() >= GameConfig.ALTAR_COUNT:
		return
	var spot := _find_altar_spot()
	var altar := FrostAltar.new()
	altar.name = "FrostAltar"
	altar.position = Vector3(spot.x, Arena.height_at(spot.x, spot.y), spot.y)
	add_child(altar)
	altar.setup(self)
	altars.append(altar)
	Arena.colliders.append(Vector3(spot.x, spot.y, GameConfig.ALTAR_COLLIDER_RADIUS))
	Arena._rebuild_collider_grid()


func _remove_altar_collider(pos: Vector3) -> void:
	for i in range(Arena.colliders.size() - 1, -1, -1):
		var c: Vector3 = Arena.colliders[i]
		if absf(c.x - pos.x) < 0.01 and absf(c.y - pos.z) < 0.01 and absf(c.z - GameConfig.ALTAR_COLLIDER_RADIUS) < 0.01:
			Arena.colliders.remove_at(i)
			break
	Arena._rebuild_collider_grid()


func _remove_altar(altar) -> void:
	if altar == null or not is_instance_valid(altar):
		return
	_remove_altar_collider(altar.global_position)
	altars.erase(altar)
	altar.queue_free()


func _reset_altars() -> void:
	for a in altars:
		if a != null and is_instance_valid(a):
			_remove_altar_collider(a.global_position)
			a.queue_free()
	altars.clear()
	altar_pack.clear()
	altar_respawn_timer = 0.0
	altar_respawn_timers.clear()
	_altar_pack_altar = null
	altar_spawn_timer = 0.0
	altar_spawn_pos = Vector3.ZERO
	altar_spawn_count = 0


func _update_altar(delta: float) -> void:
	if altar_spawn_timer > 0.0:
		altar_spawn_timer -= delta
		if altar_spawn_timer <= 0.0:
			altar_spawn_timer = 0.0
			_spawn_altar_pack()
	if level >= GameConfig.LEVEL_COUNT or player == null or player.is_dead:
		return
	# Each cleared altar gets its own respawn timer, so two altars can cycle
	# independently while only one pack is active at a time.
	for i in range(altar_respawn_timers.size() - 1, -1, -1):
		var t: float = float(altar_respawn_timers[i]) - delta
		if t <= 0.0:
			altar_respawn_timers.remove_at(i)
			if altars.size() < GameConfig.ALTAR_COUNT:
				_spawn_altar()
		else:
			altar_respawn_timers[i] = t
	# Keep ALTAR_COUNT altars on the map (counting pending respawns).
	if altars.size() + altar_respawn_timers.size() < GameConfig.ALTAR_COUNT:
		_spawn_altar()


func altar_pack_alive() -> int:
	if altar_spawn_timer > 0.0:
		return altar_spawn_count
	var n := 0
	for e in altar_pack:
		if e != null and is_instance_valid(e) and e.alive:
			n += 1
	return n


## Called by the altar when the hero stood in its circle for ALTAR_CHANNEL_TIME.
## Returns true when the summon started. The pack appears after a short delay,
## further from the altar, so the hero has time to run away.
func on_altar_activated(altar) -> bool:
	if state != State.PLAYING or player == null or player.is_dead:
		return false
	if altar == null or not is_instance_valid(altar):
		return false
	if _altar_pack_altar != null and is_instance_valid(_altar_pack_altar):
		return false
	if not altar_pack.is_empty() or altar_spawn_timer > 0.0 or altar_spawn_count > 0:
		return false
	_altar_pack_altar = altar
	var apos: Vector3 = altar.global_position
	altar_pack.clear()
	altar_spawn_pos = apos
	altar_spawn_count = GameConfig.ALTAR_PACK_SIZE
	altar_spawn_timer = GameConfig.ALTAR_SPAWN_DELAY
	spawn_ring_fx(apos + Vector3(0.0, 0.12, 0.0), GameConfig.ALTAR_ZONE_RADIUS, Color("#d06bff"), 0.5, 0.16)
	spawn_ring_fx(apos + Vector3(0.0, 0.12, 0.0), GameConfig.ALTAR_SPAWN_DIST_MAX + 0.8, Color("#ff8ad1"), 0.5, 0.1)
	play_sfx("boss", -6.0, 1.3)
	if hud != null:
		hud.show_toast("АЛТАРЬ ПРОБУДИЛСЯ", "Избранники алтаря: %d" % altar_spawn_count, "Они появятся через полсекунды. Отбеги от круга!", Color("#d06bff"), 3.2)
	return true


func _spawn_altar_pack() -> void:
	altar_spawn_timer = 0.0
	if state != State.PLAYING or player == null or player.is_dead or altar_spawn_count <= 0:
		altar_spawn_count = 0
		altar_spawn_timer = 0.0
		var failed_altar = _altar_pack_altar
		_altar_pack_altar = null
		if failed_altar != null and is_instance_valid(failed_altar):
			failed_altar.set("_state", "idle")
		return
	var apos: Vector3 = altar_spawn_pos
	var kinds: Array = GameConfig.ALTAR_PACK_KINDS
	var count: int = altar_spawn_count
	altar_spawn_count = 0
	altar_pack.clear()
	for i in count:
		var ang := TAU * float(i) / float(count) + _rng.randf_range(-0.25, 0.25)
		var dist := _rng.randf_range(GameConfig.ALTAR_SPAWN_DIST_MIN, GameConfig.ALTAR_SPAWN_DIST_MAX)
		var px := clampf(apos.x + cos(ang) * dist, -GameConfig.ENEMY_BOUND + 1.0, GameConfig.ENEMY_BOUND - 1.0)
		var pz := clampf(apos.z + sin(ang) * dist, -GameConfig.ENEMY_BOUND + 1.0, GameConfig.ENEMY_BOUND - 1.0)
		var spot := Arena.move_step(Vector3(px, Arena.height_at(px, pz), pz), Vector3.ZERO, 0.9)
		spot.y = Arena.height_at(spot.x, spot.z)
		var kind: String = String(kinds[i % kinds.size()])
		var spawned = _spawn_enemy(kind, spot, GameConfig.ALTAR_PACK_MODIFIER, false, true)
		if spawned != null:
			altar_pack.append(spawned)
			_spawn_burst(spawned.global_position + Vector3(0.0, 0.9, 0.0), Color("#d06bff"), 12, 3.6, 0.16, 0.45)
	if altar_pack.is_empty():
		# Nothing could spawn (e.g. the level changed): let the altar reset.
		altar_spawn_timer = 0.0
		var owner_altar = _altar_pack_altar
		_altar_pack_altar = null
		for a in altars:
			if a != null and is_instance_valid(a):
				a.set("_state", "idle")
		return
	_spawn_burst(apos + Vector3(0.0, 2.0, 0.0), Color("#ff8ad1"), 24, 4.8, 0.2, 0.55)
	# Sinister sound instead of red flash and camera shake
	play_sfx("altar_activate", -6.0, 0.9)


func _update_altar_pack() -> void:
	var write := 0
	for i in altar_pack.size():
		var e = altar_pack[i]
		if e != null and is_instance_valid(e) and e.alive:
			altar_pack[write] = e
			write += 1
	altar_pack.resize(write)
	if write == 0:
		_on_altar_pack_cleared()


func _on_altar_pack_cleared() -> void:
	if player == null or player.is_dead or state != State.PLAYING:
		return
	if altar_spawn_timer > 0.0 or altar_spawn_count > 0:
		return
	var altar = _altar_pack_altar
	_altar_pack_altar = null
	if altar == null or not is_instance_valid(altar):
		return
	var pos: Vector3 = altar.global_position
	_spawn_burst(pos + Vector3(0.0, 1.6, 0.0), Color("#ff8ad1"), 26, 5.2, 0.2, 0.6)
	spawn_ring_fx(pos + Vector3(0.0, 0.12, 0.0), 3.2, Color("#d06bff"), 0.55, 0.16)
	_spawn_burst(player.global_position + Vector3(0.0, 0.9, 0.0), Color("#d9a6ff"), 16, 3.0, 0.18, 0.5)
	add_camera_shake(0.18, 0.2)
	play_sfx("heal", -2.0, 0.9)
	_remove_altar(altar)
	altar_respawn_timers.append(_rng.randf_range(GameConfig.ALTAR_RESPAWN_DELAY_MIN, GameConfig.ALTAR_RESPAWN_DELAY_MAX))
	altar_respawn_timer = float(altar_respawn_timers.back())
	var options := _roll_chest_options(false)
	if options.is_empty():
		player.heal(15.0)
		if hud != null:
			hud.show_toast("АЛТАРЬ", "Пачка повержена", "+15 HP. Новый алтарь появится позже в другом месте.", Color("#d06bff"), 3.2)
		play_sfx("item", -3.0, 0.9)
		return
	var choice: Dictionary = options[_rng.randi_range(0, options.size() - 1)]
	_grant_chest_reward(choice, false, "АЛТАРЬ")

























































## Enemy killed: instant death effects (ice golem shards, slime split).
func _on_enemy_death_specials(enemy) -> void:
	if enemy == null:
		return
	var edef: Dictionary = GameConfig.ENEMIES.get(String(enemy.kind), {})
	if edef.is_empty():
		return
	var pos: Vector3 = enemy.global_position
	if edef.has("death_explode_radius"):
		# Ice golem: shatters into ice shards that hurt the hero standing close.
		var radius: float = float(edef["death_explode_radius"])
		var dmg: float = float(edef["death_explode_damage"]) * float(enemy.scale_mult) * float(enemy.damage_mult) * GameConfig.ENEMY_DAMAGE_MULT
		var ground := Vector3(pos.x, Arena.height_at(pos.x, pos.z) + 0.12, pos.z)
		spawn_ring_fx(ground, radius, Color("#9fe8ff"), 0.36, 0.16)
		spawn_ring_fx(ground, radius * 0.6, Color("#e6fbff"), 0.28, 0.1)
		spawn_burst(pos + Vector3(0.0, 0.7, 0.0), Color("#c7f4ff"), 22, 5.4, 0.18, 0.42)
		add_camera_shake(0.12, 0.14)
		play_sfx("snowball_hit", -2.0, _rng.randf_range(0.9, 1.05))
		if player != null and not player.is_dead:
			var body_r: float = float(player.body_radius)
			if Vector2(pos.x - player.global_position.x, pos.z - player.global_position.z).length() <= radius + body_r:
				damage_player(dmg, null)
	if edef.has("split_into"):
		# Slime divider: splits into a couple of small slimes.
		var into: String = String(edef["split_into"])
		var cnt: int = int(edef.get("split_count", 2))
		for i in cnt:
			var ang: float = TAU * float(i) / float(maxi(1, cnt)) + _rng.randf_range(-0.3, 0.3)
			var sx: float = clampf(pos.x + cos(ang) * 1.1, -Arena.half + 1.0, Arena.half - 1.0)
			var sz: float = clampf(pos.z + sin(ang) * 1.1, -Arena.half + 1.0, Arena.half - 1.0)
			var sy: float = Arena.height_at(sx, sz)
			var child = _spawn_enemy(into, Vector3(sx, sy, sz), "", false, true)
			if child != null:
				spawn_burst(Vector3(sx, sy + 0.5, sz), Color("#6dffb0"), 8, 2.6, 0.14, 0.34)


## Summoner modifier: calls a couple of small mobs around the enemy.
func on_summoner_trigger(enemy) -> void:
	if enemy == null or not is_instance_valid(enemy) or not enemy.alive:
		return
	for i in GameConfig.SUMMONER_COUNT:
		if enemies.size() >= _active_enemy_cap():
			break
		var ang: float = _rng.randf_range(0.0, TAU)
		var sx: float = clampf(enemy.global_position.x + cos(ang) * 1.4, -Arena.half + 1.0, Arena.half - 1.0)
		var sz: float = clampf(enemy.global_position.z + sin(ang) * 1.4, -Arena.half + 1.0, Arena.half - 1.0)
		var sy: float = Arena.height_at(sx, sz)
		var skind: String = "bat" if i % 2 == 1 else "slime"
		_spawn_enemy(skind, Vector3(sx, sy, sz), "", false, true)
	var gx: float = enemy.global_position.x
	var gz: float = enemy.global_position.z
	spawn_ring_fx(Vector3(gx, Arena.height_at(gx, gz) + 0.12, gz), 1.9, Color("#6be0a8"), 0.3, 0.1)
	spawn_burst(enemy.global_position + Vector3(0.0, 0.7, 0.0), Color("#6be0a8"), 10, 2.8, 0.14, 0.36)


## Shield bearer: the first hit was blocked.
func on_enemy_blocked(enemy) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	var pos: Vector3 = enemy.global_position + Vector3(0.0, 1.5, 0.0)
	_spawn_damage_number(pos, "БЛОК", Color("#bfe9ff"), 36, true)
	spawn_burst(enemy.global_position + Vector3(0.0, 0.8, 0.0), Color("#bfe9ff"), 8, 2.6, 0.14, 0.34)
	play_sfx("deny", -6.0, 1.3)


## Enemy snowball (snow shaman, ice shaman, snow queen).
func spawn_enemy_snowball(start: Vector3, end: Vector3, damage: float, radius: float, slow_factor: float, slow_time: float) -> void:
	var ball := SnowballProjectile.new()
	ball.name = "EnemySnowball"
	add_child(ball)
	ball.setup(self, start, end, damage, radius, slow_factor, slow_time)
	ball.hostile = true


## Hostile snowball lands: hurts and slows the hero when close enough.
func on_hostile_snowball_landed(pos: Vector3, damage: float, radius: float, slow_factor: float, slow_time: float) -> void:
	var ground := Vector3(pos.x, Arena.height_at(pos.x, pos.z), pos.z)
	spawn_ring_fx(ground, radius, Color("#8fdcff"), 0.3, 0.12)
	spawn_burst(ground + Vector3(0.0, 0.4, 0.0), Color("#e8f8ff"), 10, 3.4, 0.16, 0.36)
	play_sfx("snowball_hit", -4.0, _rng.randf_range(0.9, 1.05))
	if player != null and not player.is_dead:
		var body_r: float = float(player.body_radius)
		var d: float = Vector2(player.global_position.x - ground.x, player.global_position.z - ground.z).length()
		if d <= radius + body_r:
			var landed: bool = damage_player(damage, null)
			if landed and slow_factor < 1.0:
				apply_slow_to_player(slow_time, slow_factor)


func _build_fx_roots() -> void:
	fx_root = Node3D.new()
	fx_root.name = "TransientFx"
	add_child(fx_root)
	hazard_root = Node3D.new()
	hazard_root.name = "FireHazards"
	add_child(hazard_root)
	portal_root = Node3D.new()
	portal_root.name = "Portals"
	add_child(portal_root)
	chest_root = Node3D.new()
	chest_root.name = "Chests"
	add_child(chest_root)
	merchant_root = Node3D.new()
	merchant_root.name = "Merchants"
	add_child(merchant_root)
	microwave_root = Node3D.new()
	microwave_root.name = "Microwaves"
	add_child(microwave_root)
	jar_root = Node3D.new()
	jar_root.name = "LootJars"
	add_child(jar_root)


func _build_player() -> void:
	player = Player.new()
	player.name = "Penguin"
	player.main = self
	add_child(player)
	player.stats_changed.connect(_on_player_stats_changed)
	player.died.connect(_on_player_died)


func _build_weapons() -> void:
	weapons = WeaponSystem.new()
	weapons.name = "Weapons"
	weapons.setup(self, player)
	add_child(weapons)


func _build_camera() -> void:
	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.look_height = CAMERA_LOOK_HEIGHT
	camera = camera_rig.camera
	camera_rig.setup(player, 55.0, 900.0)
	camera = camera_rig.camera


func _build_snowfall() -> void:
	snowfall = CPUParticles3D.new()
	snowfall.name = "Snowfall"
	snowfall.amount = 155
	snowfall.lifetime = 5.0
	snowfall.preprocess = 5.0
	snowfall.local_coords = false
	snowfall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snowfall.emission_box_extents = Vector3(14.0, 0.45, 7.2)
	snowfall.direction = Vector3(0.22, -1.0, 0.06)
	snowfall.spread = 9.0
	snowfall.gravity = Vector3(0.16, -0.3, 0.04)
	snowfall.initial_velocity_min = 2.6
	snowfall.initial_velocity_max = 4.1
	snowfall.scale_amount_min = 0.55
	snowfall.scale_amount_max = 1.25
	snowfall.color = Color(1.0, 1.0, 1.0, 0.86)

	var quad := QuadMesh.new()
	quad.size = Vector2(0.075, 0.075)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.9)
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _make_soft_dot_texture()
	quad.material = mat
	snowfall.mesh = quad
	snowfall.position = Vector3(0.0, 7.6, -0.8)
	add_child(snowfall)


func _make_soft_dot_texture() -> GradientTexture2D:
	if _soft_dot_cache != null:
		return _soft_dot_cache
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 24
	tex.height = 24
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_soft_dot_cache = tex
	return tex


func _build_footprints() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 0.5
	mesh.radial_segments = 10
	mesh.rings = 4
	for i in FOOTPRINT_MAX:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.11, 0.25, 0.42, 0.0)
		node.material_override = mat
		node.visible = false
		add_child(node)
		_footprints.append({"node": node, "mat": mat, "age": 0.0, "life": FOOTPRINT_LIFE, "active": false})


# ===========================================================================
# Audio and settings
# ===========================================================================

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _load_loop_stream(file_name: String) -> AudioStream:
	var path := "res://assets/audio/%s.wav" % file_name
	if not ResourceLoader.exists(path):
		return null
	var stream = load(path)
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(round(stream.get_length() * float(stream.mix_rate)))
	return stream


func _build_audio() -> void:
	audio_root = Node.new()
	audio_root.name = "Audio"
	audio_root.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(audio_root)
	_ensure_bus("Music")
	_ensure_bus("SFX")

	for sfx_name in SFX_NAMES:
		var path := "res://assets/audio/%s.wav" % sfx_name
		if ResourceLoader.exists(path):
			_sfx_streams[sfx_name] = load(path)

	for i in 20:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		audio_root.add_child(p)
		_sfx_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicCalm"
	_music_player.bus = "Music"
	_music_player.volume_db = MUSIC_VOLUME_DB
	audio_root.add_child(_music_player)
	_music_player.stream = _load_loop_stream("music")
	_music_current_track = "music"
	if _music_player.stream != null:
		_music_player.play()

	_music_tense_player = AudioStreamPlayer.new()
	_music_tense_player.name = "MusicTense"
	_music_tense_player.bus = "Music"
	_music_tense_player.volume_db = -50.0
	audio_root.add_child(_music_tense_player)
	_music_tense_player.stream = _load_loop_stream("music_phase2")
	_music_tense_on = false


## Music theme of the current map: each level has its own track, and the final
## wave after the boss has an extra one. The menu keeps the old calm theme.
func _music_track_for(want_level: int, want_final: bool) -> String:
	if want_level >= GameConfig.LEVEL_COUNT:
		return "music_phase2" if want_final else "music_level4"
	return ["music_level1", "music_level2", "music_level3"][clampi(want_level - 1, 0, 2)]


## Crossfades to a track over several seconds, so a music change is barely
## noticeable. When the same track is already playing, only its pitch slides
## to the new value (phase 2 plays the level theme 3% faster).
func _set_music(track: String, pitch: float = 1.0, fade_time: float = MUSIC_FADE_TIME) -> void:
	if _music_player == null or _music_tense_player == null:
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if _music_player.playing and _music_current_track == track:
		if not is_equal_approx(_music_player.pitch_scale, pitch):
			_music_tween = audio_root.create_tween()
			_music_tween.tween_property(_music_player, "pitch_scale", pitch, maxf(0.5, fade_time))
		return
	# Start the new track on the idle player and crossfade the two.
	var old := _music_player
	var fresh := _music_tense_player
	_music_player = fresh
	_music_tense_player = old
	var stream := _load_loop_stream(track)
	fresh.stream = stream
	fresh.pitch_scale = pitch
	fresh.volume_db = -50.0
	_music_current_track = track
	_music_tense_on = pitch > 1.001
	if stream == null:
		return
	fresh.play()
	_music_tween = audio_root.create_tween()
	_music_tween.tween_property(fresh, "volume_db", MUSIC_VOLUME_DB, fade_time)
	_music_tween.parallel().tween_property(old, "volume_db", -50.0, fade_time)
	_music_tween.tween_callback(old.stop)


func _set_music_phase(for_phase: int, instant: bool = false) -> void:
	if _music_player == null or _music_tense_player == null:
		return
	var track := "music"
	if state != State.MENU:
		track = _music_track_for(level, final_wave_active)
	# Phase 2 keeps the level theme playing and only speeds it up a hair.
	var pitch := 1.03 if for_phase >= 2 and level < GameConfig.LEVEL_COUNT else 1.0
	if instant:
		if _music_tween != null and _music_tween.is_valid():
			_music_tween.kill()
		_music_tense_player.stop()
		_music_player.stop()
		_music_player.stream = _load_loop_stream(track)
		_music_player.pitch_scale = pitch
		_music_player.volume_db = MUSIC_VOLUME_DB
		_music_current_track = track
		_music_tense_on = pitch > 1.001
		if _music_player.stream != null:
			_music_player.play()
		return
	_set_music(track, pitch, MUSIC_FADE_TIME)


func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _sfx_streams.has(sfx_name) or _sfx_players.is_empty():
		return
	var p: AudioStreamPlayer = null
	for i in _sfx_players.size():
		var candidate := _sfx_players[(_sfx_cursor + i) % _sfx_players.size()]
		if not candidate.playing:
			p = candidate
			_sfx_cursor = (_sfx_cursor + i + 1) % _sfx_players.size()
			break
	if p == null:
		p = _sfx_players[_sfx_cursor]
		_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	p.stream = _sfx_streams[sfx_name]
	p.volume_db = volume_db
	p.pitch_scale = clampf(pitch, 0.4, 2.5)
	p.play()


func _on_ui_sound(kind: String) -> void:
	match kind:
		"ui_click":
			play_sfx("ui_click", -5.0, 1.0)
		"ui_confirm":
			play_sfx("ui_confirm", -3.0, 1.0)
		"buy":
			play_sfx("buy", -2.0, 1.0)
		"deny":
			play_sfx("deny", -4.0, 1.0)
		_:
			if _sfx_streams.has(kind):
				play_sfx(kind, -3.0, 1.0)


func _apply_bus_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var v := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, v <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))


func _apply_settings() -> void:
	var s: Dictionary = {"master": 0.85, "music": 0.65, "sfx": 0.85, "quality": "high"}
	var meta = get_node_or_null("/root/Meta")
	if meta != null:
		s = meta.settings
	_apply_bus_volume("Master", float(s.get("master", 0.85)))
	_apply_bus_volume("Music", float(s.get("music", 0.65)))
	_apply_bus_volume("SFX", float(s.get("sfx", 0.85)))
	_apply_quality(String(s.get("quality", "high")))
	if camera_rig != null:
		camera_rig.free_look = String(s.get("camera_mode", "free")) == "free"


func _apply_quality(quality: String) -> void:
	if world_env == null or key_light == null or snowfall == null:
		return
	var env := world_env.environment
	match quality:
		"low":
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
			key_light.shadow_enabled = false
			env.glow_enabled = false
			_snow_base_amount = 75
			snowfall.amount = 75
		"medium":
			get_viewport().msaa_3d = Viewport.MSAA_2X
			key_light.shadow_enabled = true
			env.glow_enabled = true
			_snow_base_amount = 115
			snowfall.amount = 115
		_:
			get_viewport().msaa_3d = Viewport.MSAA_4X
			key_light.shadow_enabled = true
			env.glow_enabled = true
			_snow_base_amount = 155
			snowfall.amount = 155


func _on_setting_changed(key: String, value: Variant) -> void:
	var meta = get_node_or_null("/root/Meta")
	if meta != null:
		meta.set_setting(key, value)
	_apply_settings()
	play_sfx("ui_click", -7.0, 1.05)


func _exit_tree() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if _music_duck_tween != null and _music_duck_tween.is_valid():
		_music_duck_tween.kill()
	for music_player in [_music_player, _music_tense_player]:
		if music_player != null:
			music_player.stop()
			music_player.stream = null
	for p in _sfx_players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_sfx_streams.clear()
	# Clear cached resources so they are released.
	_soft_dot_cache = null
	_fx_mesh_cache.clear()
	_fx_add_mat_cache.clear()
	_fx_ring_mesh_cache.clear()
	_cone_mesh_cache.clear()
	# Stop all running tweens.
	for tw in [_music_tween, _music_duck_tween]:
		if tw != null and tw.is_valid():
			tw.kill()


# ===========================================================================
# State transitions
# ===========================================================================

func is_gameplay_running() -> bool:
	return state == State.PLAYING and not _intro_active


func is_intro_playing() -> bool:
	return state == State.PLAYING and _intro_active


func can_pause() -> bool:
	return state == State.PLAYING


func _enter_menu_state() -> void:
	state = State.MENU
	_game_speed = 1
	Engine.time_scale = 1.0
	phase = 1
	phase1_time_remaining = GameConfig.PHASE1_DURATION
	surge_triggered = false
	surge_timer = 0.0
	phase2_elapsed = 0.0
	total_phase2_elapsed = 0.0
	enemy_scale = 1.0
	_intro_active = false
	_intro_portal = null
	player.global_position = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.visible = true
	player.scale = Vector3.ONE
	player.intro_move_dir = Vector3.ZERO
	_set_music_phase(1, true)
	hud.set_interact_prompt("")
	hud.show_menu()
	_menu_cam_time = 0.35
	camera_rig.menu_mode = true
	camera_rig.is_rotating = false
	camera_rig.global_position = Vector3.ZERO
	_place_menu_camera(0.0)


func _on_start_requested() -> void:
	if state != State.MENU:
		return
	start_game()


func start_game() -> void:
	if state != State.MENU:
		return
	_clear_entities()
	_intro_active = false
	_intro_time = 0.0
	_intro_portal = null
	_intro_emerge_started = false
	_intro_emerge_done = false
	pending_level_ups = 0
	kills = 0
	phase = 1
	phase1_time_remaining = GameConfig.PHASE1_DURATION
	surge_triggered = false
	surge_timer = 0.0
	phase2_elapsed = 0.0
	total_phase2_elapsed = 0.0
	enemy_scale = 1.0
	spawn_timer = 0.0
	_next_enemy_id = 1
	_next_chest_id = 1
	_gameover_shown = false
	_cam_shake_time = 0.0
	_xp_sfx_cooldown = 0.0
	_hit_sfx_cooldown = 0.0
	_die_sfx_cooldown = 0.0
	_zap_sfx_cooldown = 0.0
	_combat_clock = 0.0
	_dps_events.clear()
	_dps_sum = 0.0
	combo_count = 0
	combo_timer = 0.0
	_run_slimes = 0
	_run_chests = 0
	_run_damage = 0.0
	_run_xp = 0
	_last_survival_check = 0
	_edge_pending = false
	_penguin_comment_cooldown = 0.0
	_penguin_comment_used.clear()
	_kill_streak_count = 0
	_kill_streak_timer = 0.0
	_low_hp_commented = false
	_end_stats = {}
	chest_choice_options = []
	chest_choice_rare = false
	chest_choice_free = false
	coins = 0
	_coin_popup_pending = 0
	_xp_popup_pending = 0
	_coin_popup_timer = 0.0
	_xp_popup_timer = 0.0
	_coin_popup_total = 0
	_xp_popup_total = 0
	if _xp_popup_label != null and is_instance_valid(_xp_popup_label):
		_xp_popup_label.queue_free()
	_xp_popup_label = null
	if _coin_popup_label != null and is_instance_valid(_coin_popup_label):
		_coin_popup_label.queue_free()
	_coin_popup_label = null
	merchant_open = null
	_pending_chest_ach.clear()
	_chest_spawn_timer = GameConfig.CHEST_RESPAWN_INTERVAL
	_phase2_elite_timer = GameConfig.PHASE2_ELITE_INTERVAL
	_phase2_boss_timer = GameConfig.PHASE2_BOSS_FIRST_TIME
	_boss_index = 0
	phase1_boss_timer = GameConfig.PHASE1_MINIBOSS_FIRST
	event_timer = GameConfig.EVENT_FIRST
	_event_index = 0
	_footprint_timer = 0.0
	_footprint_side = 1
	bonus_spawn_rate = 0.0
	_bonus_spawn_accum = 0.0
	level = 1
	run_time = 0.0
	level_portal = null
	exit_portal = null
	final_wave_active = false
	boss_defeated = false
	boss_enemy = null
	final_wave_kills = 0
	_phase2_refill_timer = 0.0
	_scale_apply_timer = 0.0
	_portal_arm_timer = 0.0
	_portal_need_exit = false
	_exit_arm_timer = 0.0
	_exit_need_exit = false
	_apply_level_look()
	_reset_weather()
	_game_speed = _speed_override
	Engine.time_scale = float(_game_speed)

	player.reset_for_new_run()
	weapons.reset_for_new_run()
	var ach_start = get_node_or_null("/root/Achievements")
	if ach_start != null:
		ach_start.check("weapons_owned_best", float(_current_weapons_owned()))
	_reset_footprints()
	golden_fish = null
	golden_fish_spawn_timer = _rng.randf_range(50.0, 70.0)
	if aurora_node != null and is_instance_valid(aurora_node):
		aurora_node.queue_free()
	aurora_node = null
	for t in towers:
		if t != null and is_instance_valid(t):
			t.reset_state()
	hud.reset_run()
	state = State.PLAYING
	get_tree().paused = false
	_set_music_phase(1, true)
	hud.show_game_hud()
	hud.set_phase_two(false)
	_snap_gameplay_camera()
	play_sfx("ui_confirm", -1.0, 1.0)
	_begin_intro()


func _begin_intro() -> void:
	_intro_active = true
	_intro_time = 0.0
	_intro_emerge_started = false
	_intro_emerge_done = false
	_intro_portal = null
	if portal_root != null:
		var portal := LevelPortal.new()
		portal.name = "StartPortal"
		portal.setup(0)
		portal.position = Vector3(0.0, Arena.height_at(0.0, INTRO_PORTAL_Z), INTRO_PORTAL_Z)
		portal.set_intro_visual(0.0, 0.0)
		portal_root.add_child(portal)
		_intro_portal = portal
	if player != null:
		player.global_position = Vector3(0.0, Arena.height_at(0.0, 0.0) + 0.02, -0.15)
		player.rotation = Vector3.ZERO
		player.fall_speed = 0.0
		player.intro_move_dir = Vector3.ZERO
		player.visible = false
		player.scale = Vector3(0.05, 0.05, 0.05)
		player.invuln_timer = 0.0
	_snap_gameplay_camera()
	if camera_rig != null:
		# A little closer and a little lower for the portal exit; the camera
		# eases back to the normal gameplay view when the intro ends.
		camera_rig.distance = 15.0
		camera_rig.target_distance = 15.0
		camera_rig.pitch_deg = 50.0
		camera_rig.target_pitch_deg = 50.0
		camera_rig.snap()
	play_sfx("portal", -7.0, 1.2)


func _update_intro(delta: float) -> void:
	_intro_time += delta
	var t := _intro_time
	var open := 1.0
	var flash := 0.0
	var close_start := INTRO_OPEN_TIME + INTRO_WALK_TIME + INTRO_SETTLE_TIME * 0.5
	if t < INTRO_OPEN_TIME:
		open = t / INTRO_OPEN_TIME
		flash = 0.20 * open
	elif t > close_start:
		open = 1.0 - clampf((t - close_start) / maxf(INTRO_TOTAL_TIME - close_start, 0.01), 0.0, 1.0)
	if _intro_portal != null and is_instance_valid(_intro_portal):
		if t >= INTRO_OPEN_TIME and not _intro_emerge_done:
			flash = maxf(flash, clampf(1.0 - (t - INTRO_OPEN_TIME) / 0.3, 0.0, 1.0))
		_intro_portal.set_intro_visual(open, flash)
	if player == null:
		_finish_intro()
		return
	var emerge_t := t - INTRO_OPEN_TIME
	if emerge_t < 0.0:
		return
	if not _intro_emerge_started:
		_intro_emerge_started = true
		player.visible = true
		player.scale = Vector3(0.05, 0.05, 0.05)
		player.intro_move_dir = Vector3(0.0, 0.0, 1.0)
		var base_y: float = Arena.height_at(0.0, INTRO_PORTAL_Z)
		var portal_pos := Vector3(0.0, base_y, INTRO_PORTAL_Z)
		spawn_ring_fx(portal_pos, 2.3, Color("#9fe8ff"), 0.5, 0.14)
		spawn_burst(portal_pos + Vector3(0.0, 1.1, 0.0), Color("#eaf9ff"), 18, 3.0, 0.34, 0.45)
		play_sfx("portal", -2.5, 1.35)
	# Quick pop out of the portal plane during the first part of the walk.
	var sp := clampf(emerge_t / 0.42, 0.0, 1.0)
	var s := 0.05 + 0.95 * (1.0 - pow(1.0 - sp, 3.0))
	if sp < 1.0:
		s *= 1.0 + 0.10 * sin(sp * PI)
	player.scale = Vector3(s, s, s)
	if emerge_t >= INTRO_WALK_TIME and not _intro_emerge_done:
		_intro_emerge_done = true
		player.intro_move_dir = Vector3.ZERO
		spawn_ring_fx(player.global_position + Vector3(0.0, 0.05, 0.0), 1.35, Color("#c9efff"), 0.32, 0.10)
		spawn_burst(player.global_position + Vector3(0.0, 0.35, 0.0), Color("#f4fbff"), 8, 1.8, 0.24, 0.32)
		play_sfx("portal", -8.0, 0.85)
	if t >= INTRO_TOTAL_TIME:
		_finish_intro()


func _finish_intro() -> void:
	_intro_active = false
	if _intro_portal != null and is_instance_valid(_intro_portal):
		_intro_portal.queue_free()
	_intro_portal = null
	if player != null:
		player.visible = true
		player.scale = Vector3.ONE
		player.intro_move_dir = Vector3.ZERO
		player.invuln_timer = 1.5
	if camera_rig != null:
		camera_rig.target_distance = CameraRig.DIST_DEFAULT
		camera_rig.target_pitch_deg = CameraRig.PITCH_DEFAULT
	_spawn_initial_chests()
	_build_totems()
	_spawn_altars_initial()
	_spawn_cursed_snowmen()
	_spawn_merchants()
	microwave_open = null
	microwave_broken = false
	microwave_exchanges_left = GameConfig.MICROWAVE_EXCHANGES
	microwave_offer = _roll_microwave_offer()
	_spawn_microwaves()
	_spawn_jars()
	spawn_timer = 0.0
	_spawn_wave(mini(GameConfig.SPAWN_COUNT_PHASE1, 6))


func _on_pause_requested() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	Engine.time_scale = 1.0
	get_tree().paused = true
	hud.show_pause()
	_duck_music(true)
	play_sfx("ui_click", -4.0, 1.0)


func _on_resume_requested() -> void:
	if state != State.PAUSED:
		return
	state = State.PLAYING
	hud.hide_pause()
	get_tree().paused = false
	Engine.time_scale = float(_game_speed)
	_duck_music(false)
	play_sfx("ui_click", -4.0, 1.05)


func _on_restart_requested() -> void:
	_request_scene_reload(true)


## Restarts the run or returns to the main menu: unpauses first, hides the
## overlays and reloads the scene on the next idle frame. The guard prevents a
## double click from reloading the scene twice.
func _request_scene_reload(immediate: bool) -> void:
	if _reload_pending:
		return
	_reload_pending = true
	GameMain.start_immediately = immediate
	r_hold_timer = 0.0
	Engine.time_scale = 1.0
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if hud != null:
		hud.hide_pause()
		hud.hide_game_over()
		if hud.has_method("hide_merchant"):
			hud.hide_merchant()
		hud.set_interact_prompt("")
	get_tree().call_deferred("reload_current_scene")


func _abandon_run() -> void:
	# Leaving an unfinished run for the main menu: the run is abandoned, its
	# fish and coins are lost and it cannot be resumed - a new run starts over.
	if state != State.GAME_OVER:
		coins = 0
		_end_stats = {}


func _on_menu_requested() -> void:
	_abandon_run()
	_request_scene_reload(false)


func _reset_footprints() -> void:
	for fp in _footprints:
		fp["active"] = false
		fp["age"] = 0.0
		var node: MeshInstance3D = fp["node"]
		if node != null and is_instance_valid(node):
			node.visible = false
		var mat: StandardMaterial3D = fp["mat"]
		if mat != null:
			mat.albedo_color = Color(0.11, 0.25, 0.42, 0.0)


func _clear_entities() -> void:
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	for p in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	projectiles.clear()
	for f in _fish_pool:
		if is_instance_valid(f):
			f.queue_free()
	_fish_pool.clear()
	for kind in _enemy_pool:
		for e in _enemy_pool[kind]:
			if is_instance_valid(e):
				e.queue_free()
	_enemy_pool.clear()
	for o in xp_orbs:
		if is_instance_valid(o):
			o.queue_free()
	xp_orbs.clear()
	chests.clear()
	merchants.clear()
	merchant_open = null
	microwaves.clear()
	microwave_open = null
	_clear_jars()
	_reset_altars()
	_reset_cursed_snowmen()
	_clear_avalanche()
	boss_shards.clear()
	coloss_phase = 0
	avalanche_active = false
	hazards.clear()
	active_portals.clear()
	_damage_numbers.clear()
	if fx_root:
		for child in fx_root.get_children():
			child.queue_free()
	if hazard_root:
		for child in hazard_root.get_children():
			child.queue_free()
	if portal_root:
		for child in portal_root.get_children():
			child.queue_free()
	if chest_root:
		for child in chest_root.get_children():
			child.queue_free()
	if merchant_root:
		for child in merchant_root.get_children():
			child.queue_free()
	if microwave_root:
		for child in microwave_root.get_children():
			child.queue_free()
	if spatial_hash != null:
		spatial_hash.clear()


# ===========================================================================
# Main loop
# ===========================================================================

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key_event := event as InputEventKey
	var code: int = key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
	# Speed keys work only during an active run: not in pause, menus, choice screens or game over.
	if state != State.PLAYING or get_tree().paused:
		return
	# Do not treat 1/2/3 as game speed while a card/merchant/chest or menu choice uses them.
	if hud != null:
		if hud.has_method("_any_meta_overlay_visible") and bool(hud.call("_any_meta_overlay_visible")):
			return
		for overlay_name in ["merchant_overlay", "chest_overlay", "levelup_overlay"]:
			var ov = hud.get(overlay_name)
			if ov != null and ov.visible:
				return
	var new_speed := 0
	match code:
		KEY_1, KEY_KP_1:
			new_speed = 1
		KEY_2, KEY_KP_2:
			new_speed = 2
		KEY_3, KEY_KP_3:
			new_speed = 3
		KEY_4, KEY_KP_4:
			new_speed = 4
		KEY_5, KEY_KP_5:
			new_speed = 5
	if new_speed > 0:
		_game_speed = new_speed
		Engine.time_scale = float(new_speed)
		if hud != null:
			hud.show_toast("СКОРОСТЬ ИГРЫ", "x%d" % new_speed, "", Color("#7fd8ff"), 1.5)


func _physics_process(delta: float) -> void:
	_sync_mouse_mode()
	if state != State.PLAYING:
		return
	if _intro_active:
		_update_intro(delta)
		return

	_combat_clock += delta
	run_time += delta
	var sec_mark := int(run_time)
	if sec_mark > _last_survival_check:
		_last_survival_check = sec_mark
		var ach_time = get_node_or_null("/root/Achievements")
		if ach_time != null:
			ach_time.check("survival_best_sec", run_time)
	if _edge_pending and player != null:
		if player.is_dead:
			_edge_pending = false
		elif player.hp > player.max_hp * 0.1:
			_edge_pending = false
			var ach_edge = get_node_or_null("/root/Achievements")
			if ach_edge != null:
				ach_edge.check("survived_on_edge", 1.0)
	_update_enemy_speed_bonus()
	_update_weather(delta)
	_xp_sfx_cooldown = maxf(0.0, _xp_sfx_cooldown - delta)
	_hit_sfx_cooldown = maxf(0.0, _hit_sfx_cooldown - delta)
	_die_sfx_cooldown = maxf(0.0, _die_sfx_cooldown - delta)
	_zap_sfx_cooldown = maxf(0.0, _zap_sfx_cooldown - delta)
	_update_penguin_comments(delta)
	_update_golden_fish(delta)
	_update_boss_hp_spawns()
	_update_snow_whirlwinds(delta)
	_update_low_hp_vignette()
	_magnet_timer = maxf(0.0, _magnet_timer - delta)
	if aurora_node != null and is_instance_valid(aurora_node):
		_set_aurora_time(run_time)

	# Despawn regular enemies older than 30 s (no reward).
	var despawn_write := 0
	for i in enemies.size():
		var e = enemies[i]
		if e != null and is_instance_valid(e) and e.alive:
			var is_boss := bool(e.is_boss)
			if not is_boss and float(e.spawn_time) >= 30.0:
				e.alive = false
				if is_instance_valid(e):
					e.queue_free()
				continue
			enemies[despawn_write] = e
			despawn_write += 1
	if despawn_write != enemies.size():
		enemies.resize(despawn_write)
	_prune_enemies()
	spatial_hash.rebuild(enemies)
	_update_portals(delta)
	if state != State.PLAYING:
		return
	_update_level_portals(delta)
	if state != State.PLAYING:
		return
	_update_interactables()
	if state != State.PLAYING:
		return
	_update_hazards(delta)
	if state != State.PLAYING:
		return
	_update_xp_orbs(delta)
	if state != State.PLAYING:
		return
	_update_footprints(delta)
	_update_chest_spawner(delta)
	_update_damage_numbers(delta)
	_update_pickup_popups(delta)
	if state != State.PLAYING:
		return

	if phase == 1:
		if level >= GameConfig.LEVEL_COUNT:
			# Boss lair: only the boss is here, no timer and no waves.
			pass
		else:
			phase1_time_remaining -= delta
			if surge_timer > 0.0:
				surge_timer = maxf(0.0, surge_timer - delta)
			if phase1_time_remaining <= 0.0:
				phase1_time_remaining = 0.0
				surge_timer = 0.0
				_enter_phase_two()
				return
			# At 30 s left on the level timer a doubled wave attacks for 15 s.
			if not surge_triggered and phase1_time_remaining <= GameConfig.SURGE_TRIGGER_TIME:
				surge_triggered = true
				surge_timer = GameConfig.SURGE_DURATION
				_spawn_wave(GameConfig.SPAWN_COUNT_PHASE1 * GameConfig.SURGE_WAVE_MULT)
				if hud != null:
					hud.show_toast("НАПЛЫВ!", "Волна мобов ×2 на 15 секунд", "Врагов вдвое больше — держись!", Color("#ff8a6b"), 3.2)
					hud.flash_red(0.45, 0.7)
				play_sfx("boss", -4.0, 1.3)
			# Mini-boss every minute of phase 1.
			phase1_boss_timer -= delta
			if phase1_boss_timer <= 0.0:
				phase1_boss_timer += GameConfig.PHASE1_MINIBOSS_INTERVAL
				_spawn_phase1_miniboss()
			spawn_timer += delta
			# First minute of the run: waves arrive twice as often.
			var phase1_interval: float = GameConfig.SPAWN_INTERVAL
			if run_time < GameConfig.START_ENEMY_CAP_TIME:
				phase1_interval *= GameConfig.START_SPAWN_INTERVAL_MULT
			if spawn_timer >= phase1_interval:
				spawn_timer -= phase1_interval
				var wave_count: int = GameConfig.SPAWN_COUNT_PHASE1 * (GameConfig.SURGE_WAVE_MULT if surge_timer > 0.0 else 1)
				_spawn_wave(wave_count)
	else:
		phase2_elapsed += delta
		# Enemy power grows slowly: recalculating it once per second is enough
		# and avoids walking every enemy's HP each physics frame.
		_scale_apply_timer -= delta
		if _scale_apply_timer <= 0.0:
			_scale_apply_timer = 1.0
			enemy_scale = GameConfig.final_wave_scale(phase2_elapsed) if final_wave_active else GameConfig.enemy_scale(phase2_elapsed)
			_apply_scale_to_enemies(enemy_scale)
		spawn_timer += delta
		if final_wave_active:
			# Final wave: at most 30 enemies, each 3x stronger.
			if spawn_timer >= GameConfig.SPAWN_INTERVAL_PHASE2:
				spawn_timer -= GameConfig.SPAWN_INTERVAL_PHASE2
				_spawn_wave(GameConfig.FINAL_WAVE_SPAWN_COUNT)
		else:
			if spawn_timer >= GameConfig.SPAWN_INTERVAL_PHASE2:
				spawn_timer -= GameConfig.SPAWN_INTERVAL_PHASE2
				_spawn_wave(GameConfig.SPAWN_COUNT_PHASE2)
			# Quiet refill: below 150 alive, trickle a few back up to 200.
			_phase2_refill_timer -= delta
			if _phase2_refill_timer <= 0.0:
				_phase2_refill_timer = GameConfig.PHASE2_REFILL_INTERVAL
				if enemies.size() < GameConfig.MIN_ACTIVE_ENEMIES_PHASE2:
					var refill_weights: Dictionary = GameConfig.SPAWN_WEIGHTS_PHASE2
					for _i in GameConfig.PHASE2_REFILL_COUNT:
						if enemies.size() >= _active_enemy_cap():
							break
						var refill_kind := GameConfig.weighted_enemy_kind(refill_weights, _rng.randf())
						_spawn_enemy(refill_kind, null, _roll_modifier())
			# Phase-2 special spawns: elites every 30 s, minibosses every 60 s.
			_phase2_elite_timer -= delta
			if _phase2_elite_timer <= 0.0:
				_phase2_elite_timer += GameConfig.PHASE2_ELITE_INTERVAL
				var weights: Dictionary = GameConfig.SPAWN_WEIGHTS_PHASE2
				var elite_kind := GameConfig.weighted_enemy_kind(weights, _rng.randf())
				_queue_portal(elite_kind, _random_spawn_position(), "elite", false)
			_phase2_boss_timer -= delta
			if _phase2_boss_timer <= 0.0:
				# Minibosses: at 1 s of phase 2, then at 40 s, then every 20 s.
				if _boss_index == 0:
					_phase2_boss_timer = GameConfig.PHASE2_BOSS_SECOND_TIME - GameConfig.PHASE2_BOSS_FIRST_TIME
				elif _boss_index == 1:
					_phase2_boss_timer = GameConfig.PHASE2_BOSS_INTERVAL
				else:
					_phase2_boss_timer += GameConfig.PHASE2_BOSS_INTERVAL
				var boss_kind: String = GameConfig.MINIBOSS_ORDER[_boss_index % GameConfig.MINIBOSS_ORDER.size()]
				_boss_index += 1
				_queue_portal(boss_kind, _boss_portal_position(), "", true)
				var boss_title := String(GameConfig.ENEMIES[boss_kind]["title"])
				hud.show_toast("МИНИ-БОСС", boss_title, "Появляется из портала — берегись!", Color("#ff9a3c"), 3.0)
				play_sfx("boss", -1.0, 1.0)
	_update_phase_events(delta)
	_update_altar(delta)
	_update_bonus_spawns(delta)
	_update_avalanche(delta)


func _process(delta: float) -> void:
	if _shot_mode:
		_shot_timer -= delta
		if not _shot_gameplay and not _shot_opened and _shot_timer <= 2.0:
			_shot_opened = true
			if _shot_pause:
				# Do not pause the tree: the shot timer lives in this node.
				state = State.PAUSED
				if hud != null:
					hud.show_pause()
			elif hud != null:
				hud._open_heroes()
				if _shot_hero != "":
					hud._on_hero_preview(_shot_hero)
		if _shot_timer <= 0.0 and _shot_timer > -99.0:
			_shot_timer = -99.0
			var img := get_viewport().get_texture().get_image()
			img.save_png("C:/tmp/shot_game.png")
			print("SHOT: C:/tmp/shot_game.png")
			get_tree().quit()
	_sync_mouse_mode()
	_update_moon(delta)
	if state == State.MENU:
		_menu_cam_time += delta
		_place_menu_camera(delta)
		snowfall.position = Vector3(0.0, 7.6, -0.8)
		return

	if player == null:
		return
	# R key held for 5 seconds: restart the game. The physical key works on
	# any keyboard layout (for example Russian, where R types "К").
	if state == State.PLAYING and not get_tree().paused and (Input.is_physical_key_pressed(KEY_R) or Input.is_key_pressed(KEY_R)):
		r_hold_timer += delta
		if r_hold_timer >= 5.0:
			_request_scene_reload(true)
	else:
		r_hold_timer = 0.0
	# Camera follow, rotation, zoom and shake are handled by CameraRig.
	snowfall.position = Vector3(player.global_position.x, 7.6 + player.global_position.y, player.global_position.z - 0.8)
	_update_weather_visuals(delta)


func _place_menu_camera(_delta: float) -> void:
	var angle := 0.58 + sin(_menu_cam_time * 0.20) * 0.22
	var height := MENU_CAMERA_HEIGHT + sin(_menu_cam_time * 0.31) * 0.16
	camera.global_position = Vector3(sin(angle) * MENU_CAMERA_RADIUS, height, cos(angle) * MENU_CAMERA_RADIUS)
	camera.look_at(Vector3(-1.25, 0.95, 0.35), Vector3.UP)


func _sync_mouse_mode() -> void:
	# Endless 360 mouse look: the cursor is captured while the hero is in play,
	# and freed as soon as a menu, pause or choice screen is shown. The cursor is
	# never captured while the window is not focused (alt-tab, background or
	# helper windows), otherwise the mouse gets trapped in a window that does not
	# accept input.
	var active: bool = not _mouse_capture_disabled and state == State.PLAYING and not get_tree().paused and _window_focused and DisplayServer.window_is_focused()
	var want: Input.MouseMode = Input.MOUSE_MODE_CAPTURED if active else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Engine.time_scale = 1.0
	elif what == NOTIFICATION_UNPAUSED:
		Engine.time_scale = float(_game_speed) if state == State.PLAYING else 1.0
		_sync_mouse_mode()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_window_focused = true
		_sync_mouse_mode()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_window_focused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if state == State.PLAYING:
			var meta = get_node_or_null("/root/Meta")
			if meta != null and bool(meta.settings.get("autopause", true)):
				_on_pause_requested()


## Ducks/restores music volume on pause (30% while paused).
func _duck_music(duck: bool) -> void:
	if _music_player == null:
		return
	if _music_duck_tween != null and _music_duck_tween.is_valid():
		_music_duck_tween.kill()
	var target_db: float = MUSIC_VOLUME_DB - 10.5 if duck else MUSIC_VOLUME_DB
	_music_duck_tween = audio_root.create_tween()
	_music_duck_tween.tween_property(_music_player, "volume_db", target_db, 0.15)


func _snap_gameplay_camera() -> void:
	camera_rig.menu_mode = false
	camera_rig.reset()
	camera_rig.snap()


func add_camera_shake(strength: float, time: float = 0.22) -> void:
	if camera_rig != null:
		camera_rig.add_shake(strength, time)


func ground_height(x: float, z: float) -> float:
	return Arena.ground_at(x, z)


func camera_yaw() -> float:
	return camera_rig.yaw if camera_rig != null else 0.0


func randf_range(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func roll_chance(probability: float) -> bool:
	return _rng.randf() < clampf(probability, 0.0, 1.0)


# ===========================================================================
# Phases, spawning, scaling, portals
# ===========================================================================

## Enemy speed bonus. Level phase 1: +1 m/s after 30 s on the level and +1
## more at the end of the first wave (phase 2 starts with it). Phase 2 has its
## own speed: +1 m/s every 20 s, up to 13 m/s total. Resets on a new level.
func _update_enemy_speed_bonus() -> void:
	if phase == 1:
		var elapsed: float = GameConfig.PHASE1_DURATION - phase1_time_remaining
		enemy_speed_bonus = 1.0 + (1.0 if elapsed >= GameConfig.ENEMY_SPEED_PHASE1_STEP_TIME else 0.0)
	else:
		enemy_speed_bonus = 1.0 + floorf(phase2_elapsed / GameConfig.ENEMY_SPEED_PHASE2_STEP_TIME)


func _enter_phase_two() -> void:
	phase = 2
	var ach_p2 = get_node_or_null("/root/Achievements")
	if ach_p2 != null:
		ach_p2.check("phase2_reached", 1.0)
	surge_timer = 0.0
	phase2_elapsed = 0.0
	enemy_scale = GameConfig.PHASE2_START_SCALE
	_scale_apply_timer = 0.0
	spawn_timer = 0.0
	_phase2_elite_timer = GameConfig.PHASE2_ELITE_INTERVAL
	_phase2_boss_timer = GameConfig.PHASE2_BOSS_FIRST_TIME
	_boss_index = 0
	phase1_boss_timer = GameConfig.PHASE1_MINIBOSS_FIRST
	for e in enemies:
		if is_instance_valid(e) and e.alive:
			e.set_scale_mult(enemy_scale)

	hud.set_phase_two(true)
	hud.flash_red(0.74, 0.95)
	add_camera_shake(0.42, 0.48)
	_set_music_phase(2)
	play_sfx("phase_two", 0.0, 1.0)
	_spawn_aurora()
	_spawn_wave(GameConfig.SPAWN_COUNT_PHASE2)
	if level < GameConfig.LEVEL_COUNT:
		_spawn_level_portal(level)


# ===========================================================================
# Level flow: portals, boss lair, final wave, victory
# ===========================================================================

func _active_enemy_cap() -> int:
	var cap: int = GameConfig.MAX_ACTIVE_ENEMIES
	if final_wave_active:
		cap = GameConfig.FINAL_WAVE_MAX_ENEMIES
	elif level == 1:
		cap = mini(cap, GameConfig.LEVEL1_ENEMY_CAP)
	# First 30 s of the run: never more than 50 enemies at once.
	if run_time < GameConfig.START_ENEMY_CAP_TIME:
		cap = mini(cap, GameConfig.START_ENEMY_CAP)
	# 3rd minute: reduce cap by 10.
	if run_time >= 180.0:
		cap = maxi(0, cap - 10)
	return cap


# ===========================================================================
# Weather events: Blizzard and Clear Frost
# ===========================================================================

## Phase-1 mini-boss: comes from a portal at a fair distance, cycling through
## the five mini-boss types.
func _spawn_phase1_miniboss() -> void:
	if player == null or level >= GameConfig.LEVEL_COUNT:
		return
	var order: Array = GameConfig.MINIBOSS_ORDER
	var boss_kind := String(order[_boss_index % order.size()])
	_boss_index += 1
	_queue_portal(boss_kind, _boss_portal_position(), "", true)
	var boss_title := String(GameConfig.ENEMIES[boss_kind]["title"])
	if hud != null:
		hud.show_toast("МИНИ-БОСС", boss_title, "Появляется из портала — берегись!", Color("#ff9a3c"), 3.0)
	play_sfx("boss", -1.0, 1.0)


## Every two minutes a random arena event starts.
func _update_phase_events(delta: float) -> void:
	if level >= GameConfig.LEVEL_COUNT or player == null or player.is_dead:
		return
	event_timer -= delta
	if event_timer > 0.0:
		return
	event_timer += GameConfig.EVENT_INTERVAL
	_trigger_random_event()


func _trigger_random_event() -> void:
	var events: Array = ["chest_rain", "ice_barrage", "golden_rush", "blizzard", "horde"]
	var ev := String(events[_rng.randi_range(0, events.size() - 1)])
	_event_index += 1
	var accent := Color("#ffd166")
	var title := "СОБЫТИЕ"
	var sub := ""
	var desc := ""
	match ev:
		"chest_rain":
			accent = Color("#ffd166")
			title = "СУНДУКИ С НЕБА"
			sub = "3 сундука рядом с героем"
			desc = "Открывай: среди них может быть редкий."
			for _i in 3:
				var cpos := _chest_spawn_position()
				var rare := _rng.randf() < GameConfig.RARE_CHEST_CHANCE
				var c = _spawn_chest(cpos, rare, true)
				if c != null:
					_spawn_burst(cpos + Vector3(0.0, 0.5, 0.0), Color("#fff0a8") if rare else Color("#ffd166"), 16, 3.0, 0.18, 0.5)
			play_sfx("item", -2.0, 1.1)
		"ice_barrage":
			accent = Color("#9fe8ff")
			title = "ЛЕДЯНОЙ ОБСТРЕЛ"
			sub = "Сосульки падают вокруг героя"
			desc = "Не стой в красных кругах — уходи из них."
			for _i in 6:
				var ang := _rng.randf_range(0.0, TAU)
				var dist := 0.0 if _i == 0 else _rng.randf_range(5.0, 16.0)
				var px := clampf(player.global_position.x + cos(ang) * dist, -Arena.half + 4.0, Arena.half - 4.0)
				var pz := clampf(player.global_position.z + sin(ang) * dist, -Arena.half + 4.0, Arena.half - 4.0)
				_spawn_avalanche_warning(Vector3(px, Arena.height_at(px, pz), pz))
			add_camera_shake(0.18, 0.25)
			play_sfx("boss", -4.0, 1.25)
		"golden_rush":
			accent = Color("#ffd54a")
			title = "ЗОЛОТАЯ ЛИХОРАДКА"
			sub = "10 золотых врагов"
			desc = "С них падает в 4 раза больше монет."
			var weights: Dictionary = GameConfig.SPAWN_WEIGHTS_PHASE1 if phase == 1 else GameConfig.SPAWN_WEIGHTS_PHASE2
			for _i in 10:
				var kind := GameConfig.weighted_enemy_kind(weights, _rng.randf())
				_spawn_enemy(kind, null, "golden")
			play_sfx("coin", -2.0, 1.1)
		"blizzard":
			accent = Color("#bfe9ff")
			title = "ВНЕЗАПНАЯ МЕТЕЛЬ"
			sub = "Метель на 20 секунд"
			desc = "Герой быстрее на 10%, враги медленнее на 20%."
			_set_weather("blizzard")
			return
		"horde":
			accent = Color("#ff8a6b")
			title = "НАШЕСТВИЕ"
			sub = "Двойная волна врагов"
			desc = "Врагов пришло вдвое больше обычного."
			_spawn_wave(GameConfig.SPAWN_COUNT_PHASE1 * 2)
			play_sfx("boss", -4.0, 1.3)
	if hud != null:
		hud.show_toast(title, sub, desc, accent, 3.2)


func _reset_weather() -> void:
	weather_kind = ""
	weather_timer = 0.0
	weather_calm_timer = GameConfig.WEATHER_CALM_FIRST
	_weather_index = 0
	weather_enemy_mult = 1.0
	if player != null:
		player.weather_speed_mult = 1.0
		player.weather_xp_mult = 1.0
	_reset_weather_visuals()


func _reset_weather_visuals() -> void:
	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		env.fog_density = _fog_base_density
		env.fog_light_color = _fog_base_color
	if snowfall != null:
		snowfall.amount = _snow_base_amount


func _set_weather(kind: String) -> void:
	weather_kind = kind
	if player != null:
		player.weather_speed_mult = 1.0
		player.weather_xp_mult = 1.0
	if kind == "blizzard":
		weather_timer = GameConfig.WEATHER_BLIZZARD_DURATION
		weather_enemy_mult = GameConfig.WEATHER_BLIZZARD_ENEMY_SPEED
		if player != null:
			player.weather_speed_mult = GameConfig.WEATHER_BLIZZARD_HERO_SPEED
		play_sfx("boss", -6.0, 1.45)
		if hud != null:
			hud.show_toast("МЕТЕЛЬ", "20 секунд", "Видимость падает, но герой быстрее на 10%, а враги медленнее на 20%.", Color("#9fe8ff"), 3.2)
	elif kind == "clear_frost":
		weather_timer = GameConfig.WEATHER_CLEAR_FROST_DURATION
		weather_enemy_mult = GameConfig.WEATHER_CLEAR_ENEMY_SPEED
		if player != null:
			player.weather_xp_mult = GameConfig.WEATHER_CLEAR_XP_MULT
		play_sfx("level_up", -8.0, 1.2)
		if hud != null:
			hud.show_toast("ЯСНЫЙ МОРОЗ", "%d секунд" % int(GameConfig.WEATHER_CLEAR_FROST_DURATION), "Враги быстрее на 15%, но опыт +15%.", Color("#ffe08a"), 3.0)
	else:
		weather_enemy_mult = 1.0


func _end_weather() -> void:
	weather_kind = ""
	weather_timer = 0.0
	weather_enemy_mult = 1.0
	weather_calm_timer = GameConfig.WEATHER_CALM_BETWEEN
	if player != null:
		player.weather_speed_mult = 1.0
		player.weather_xp_mult = 1.0


func enemy_weather_speed_mult() -> float:
	return weather_enemy_mult


func _update_weather(delta: float) -> void:
	if weather_kind == "":
		weather_calm_timer -= delta
		if weather_calm_timer <= 0.0:
			_set_weather("blizzard" if _weather_index % 2 == 0 else "clear_frost")
			_weather_index += 1
	else:
		weather_timer -= delta
		if weather_timer <= 0.0:
			_end_weather()


func _update_weather_visuals(delta: float) -> void:
	if world_env == null or snowfall == null or world_env.environment == null:
		return
	var env: Environment = world_env.environment
	var blizzard := weather_kind == "blizzard"
	var target_density: float = _fog_base_density * (GameConfig.WEATHER_BLIZZARD_FOG_MULT if blizzard else 1.0)
	var target_color: Color = _fog_base_color.lerp(Color("#e9f2fb"), 0.7) if blizzard else _fog_base_color
	var k: float = 1.0 - exp(-2.2 * delta)
	env.fog_density = lerpf(env.fog_density, target_density, k)
	env.fog_light_color = env.fog_light_color.lerp(target_color, k)
	var target_amount: int = int(round(float(_snow_base_amount) * (GameConfig.WEATHER_BLIZZARD_SNOW_MULT if blizzard else 1.0)))
	if snowfall.amount != target_amount:
		snowfall.amount = target_amount


# ===========================================================================
# Cursed snowmen: risk and reward
# ===========================================================================

func _reset_cursed_snowmen() -> void:
	for s in cursed_snowmen:
		if s != null and is_instance_valid(s):
			s.queue_free()
	cursed_snowmen.clear()


func _spawn_cursed_snowmen() -> void:
	_reset_cursed_snowmen()
	if level >= GameConfig.LEVEL_COUNT or player == null:
		return
	var placed: Array = []
	for _i in GameConfig.CURSED_SNOWMAN_COUNT:
		for _attempt in 120:
			var angle := _rng.randf_range(0.0, TAU)
			var dist := _rng.randf_range(14.0, Arena.low * 0.8)
			var x := cos(angle) * dist
			var z := sin(angle) * dist
			if absf(x) > Arena.low - 6.0 or absf(z) > Arena.low - 6.0:
				continue
			if absf(Arena.height_at(x, z)) > 0.01 or Arena.hit_obstacle(x, z, 1.8):
				continue
			if _altar_spot_blocked(x, z):
				continue
			var pdx: float = player.global_position.x - x
			var pdz: float = player.global_position.z - z
			if pdx * pdx + pdz * pdz < 9.0 * 9.0:
				continue
			var too_close := false
			for other in placed:
				if Vector2(float(other.x) - x, float(other.y) - z).length() < 8.0:
					too_close = true
					break
			if too_close:
				continue
			placed.append(Vector2(x, z))
			var snowman := CursedSnowman.new()
			snowman.name = "CursedSnowman"
			snowman.position = Vector3(x, Arena.height_at(x, z), z)
			add_child(snowman)
			snowman.setup(self)
			cursed_snowmen.append(snowman)
			break


func _roll_cursed_item() -> String:
	var meta = get_node_or_null("/root/Meta")
	var pool: Array = []
	if meta != null:
		pool = meta.enabled_item_ids()
	else:
		pool = GameConfig.default_unlocked_items()
	var top: Array = []
	for id in pool:
		var def: Dictionary = GameConfig.PASSIVE_ITEMS.get(String(id), {})
		var rarity := String(def.get("rarity", "common"))
		if rarity == "epic" or rarity == "legendary":
			top.append(String(id))
	var allowed: Array = ["epic", "legendary"]
	var source: Array = top
	if source.is_empty():
		source = pool
		allowed = []
	if source.is_empty():
		return ""
	var counts: Dictionary = player.item_counts if player != null else {}
	var picked: String = GameConfig.pick_weighted_item(source, _rng.randf(), allowed, counts)
	if picked == "":
		picked = String(source[0])
	return picked


func on_cursed_snowman_touched(snowman) -> void:
	if state != State.PLAYING or player == null or player.is_dead:
		return
	if snowman == null or not is_instance_valid(snowman):
		return
	var pos: Vector3 = snowman.global_position
	cursed_snowmen.erase(snowman)
	snowman.queue_free()
	_spawn_burst(pos + Vector3(0.0, 0.8, 0.0), Color("#f4f8ff"), 24, 4.8, 0.2, 0.55)
	_spawn_burst(pos + Vector3(0.0, 0.9, 0.0), Color("#c93cff"), 16, 3.8, 0.18, 0.5)
	spawn_ring_fx(pos + Vector3(0.0, 0.12, 0.0), 3.2, Color("#c93cff"), 0.5, 0.16)
	add_camera_shake(0.22, 0.28)
	play_sfx("boss", -6.0, 1.4)
	player.apply_curse(GameConfig.CURSED_CURSE_TIME)
	var item_id := _roll_cursed_item()
	if item_id == "":
		if hud != null:
			hud.show_toast("ПРОКЛЯТЫЙ СНЕГОВИК", "Проклятие: −20% урона на 60 с", "Награды нет: включи эпические или легендарные предметы в магазине.", Color("#c93cff"), 3.4)
		return
	var def: Dictionary = GameConfig.find_item(item_id)
	var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "epic")))
	player.apply_passive(item_id)
	if hud != null and not def.is_empty():
		hud.add_item_to_tray(item_id, String(def.get("icon", "damage")), def.get("accent", rarity["color"]), rarity["color"])
		hud.show_toast("ПРОКЛЯТЫЙ СНЕГОВИК", String(def.get("title", "")), "%s  •  Проклятие: −20%% урона на 60 с" % String(def.get("desc", "")), rarity["color"], 3.8)
	play_sfx("item", -2.0, 1.0)


# ===========================================================================
# Ice Coloss boss phases: shards at 50% HP, avalanche at 20% HP
# ===========================================================================

func on_coloss_phase(boss, phase_num: int) -> void:
	if state != State.PLAYING or level < GameConfig.LEVEL_COUNT:
		return
	if boss == null or not is_instance_valid(boss):
		return
	coloss_phase = maxi(coloss_phase, phase_num)
	if phase_num == 1:
		_spawn_boss_shards(boss)
		_spawn_boss_copies(boss)
		add_camera_shake(0.3, 0.35)
		play_sfx("boss", -2.0, 1.15)
		if hud != null:
			hud.show_toast("КОЛОСС: ФАЗА 2", "Ледяные осколки", "Колосс призвал 4 осколка. Убей их или уклоняйся.", Color("#7fd8ff"), 3.6)
	elif phase_num == 2:
		avalanche_active = true
		avalanche_timer = 1.0
		add_camera_shake(0.5, 0.6)
		play_sfx("boss", 0.0, 0.85)
		if hud != null:
			hud.show_toast("КОЛОСС: ФАЗА 3", "ОБВАЛ!", "По арене бьют ледяные кольца. Уклоняйся и не стой в кругах!", Color("#ff8a4c"), 4.0)


func _spawn_boss_shards(boss) -> void:
	var bpos: Vector3 = boss.global_position
	for i in GameConfig.COLOSS_SHARD_COUNT:
		var ang: float = TAU * float(i) / float(GameConfig.COLOSS_SHARD_COUNT) + _rng.randf_range(-0.2, 0.2)
		var px: float = clampf(bpos.x + cos(ang) * GameConfig.COLOSS_SHARD_RING, -Arena.bound + 1.0, Arena.bound - 1.0)
		var pz: float = clampf(bpos.z + sin(ang) * GameConfig.COLOSS_SHARD_RING, -Arena.bound + 1.0, Arena.bound - 1.0)
		var py: float = Arena.height_at(px, pz)
		var shard = _spawn_enemy(GameConfig.ENEMY_ICE_SHARD, Vector3(px, py, pz), "", false, true)
		if shard != null:
			boss_shards.append(shard)
			_spawn_burst(Vector3(px, py + 0.8, pz), Color("#bfe9ff"), 16, 3.6, 0.18, 0.5)
			spawn_ring_fx(Vector3(px, py + 0.1, pz), 1.6, Color("#9fe8ff"), 0.4, 0.14)


func _spawn_boss_copies(boss) -> void:
	var bpos: Vector3 = boss.global_position
	var copy_hp: float = boss._max_hp_now() * 0.3
	for i in 3:
		var ang: float = TAU * float(i) / 3.0 + _rng.randf_range(-0.3, 0.3)
		var rad: float = _rng.randf_range(10.0, 18.0)
		var px: float = clampf(bpos.x + cos(ang) * rad, -Arena.bound + 2.0, Arena.bound - 2.0)
		var pz: float = clampf(bpos.z + sin(ang) * rad, -Arena.bound + 2.0, Arena.bound - 2.0)
		var py: float = Arena.height_at(px, pz)
		var copy = _spawn_enemy(GameConfig.BOSS_KIND, Vector3(px, py, pz), "", false)
		if copy != null:
			copy.is_boss = false
			copy.is_boss_copy = true
			copy.boss_copy_index = i
			copy.base_max_hp = copy_hp
			copy.hp = copy_hp
			copy.hp_ratio = 1.0
			copy._model_base_scale = 0.7
			if copy.model != null:
				copy.model.scale = Vector3.ONE * 0.7
			_spawn_burst(Vector3(px, py + 0.8, pz), Color("#ff8a3c"), 20, 4.0, 0.2, 0.5)
			spawn_ring_fx(Vector3(px, py + 0.1, pz), 2.0, Color("#ff8a3c"), 0.5, 0.16)
			if hud != null:
				hud.show_toast("КОПИЯ КОЛОССА", "Копия %d" % (i + 1), "Уникальная атака!", Color("#ff8a3c"), 2.5)


func _clear_avalanche() -> void:
	for w in avalanche_warnings:
		var node = w.get("node")
		if node != null and is_instance_valid(node):
			node.queue_free()
	avalanche_warnings.clear()
	avalanche_timer = 0.0


func _spawn_avalanche_warning(pos: Vector3) -> void:
	var radius: float = GameConfig.AVALANCHE_RADIUS
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.04
	cm.radial_segments = 28
	cm.rings = 1
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(1.0, 0.55, 0.35, 0.16)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(0.0, 0.09, 0.0)
	mi.scale = Vector3(radius, 1.0, radius)
	add_child(mi)
	avalanche_warnings.append({"node": mi, "mat": mat, "pos": pos, "radius": radius, "timer": GameConfig.AVALANCHE_WARNING})


func _update_avalanche(delta: float) -> void:
	if avalanche_active and state == State.PLAYING and boss_enemy != null and is_instance_valid(boss_enemy) and boss_enemy.alive:
		avalanche_timer -= delta
		if avalanche_timer <= 0.0:
			avalanche_timer = GameConfig.AVALANCHE_INTERVAL
			for i in GameConfig.AVALANCHE_COUNT:
				var ppos: Vector3 = player.global_position
				var ang := _rng.randf_range(0.0, TAU)
				var dist := 0.0 if i == 0 else _rng.randf_range(4.0, 13.0)
				var px := clampf(ppos.x + cos(ang) * dist, -Arena.half + 4.0, Arena.half - 4.0)
				var pz := clampf(ppos.z + sin(ang) * dist, -Arena.half + 4.0, Arena.half - 4.0)
				_spawn_avalanche_warning(Vector3(px, Arena.height_at(px, pz), pz))
	if avalanche_warnings.is_empty():
		return
	for i in range(avalanche_warnings.size() - 1, -1, -1):
		var w: Dictionary = avalanche_warnings[i]
		w["timer"] = float(w["timer"]) - delta
		var node = w["node"]
		if node == null or not is_instance_valid(node):
			avalanche_warnings.remove_at(i)
			continue
		var frac: float = clampf(1.0 - float(w["timer"]) / maxf(0.01, GameConfig.AVALANCHE_WARNING), 0.0, 1.0)
		var mat = w["mat"]
		if mat != null:
			mat.albedo_color = Color(1.0, 0.5 + 0.3 * frac, 0.35, 0.16 + 0.34 * frac)
		node.scale = Vector3(float(w["radius"]), 1.0, float(w["radius"])) * (1.0 + 0.03 * sin(float(w["timer"]) * 26.0))
		if float(w["timer"]) > 0.0:
			continue
		var apos: Vector3 = w["pos"]
		var rr: float = float(w["radius"])
		spawn_ring_fx(apos + Vector3(0.0, 0.12, 0.0), rr * 1.15, Color("#ffb28a"), 0.36, 0.18)
		_spawn_burst(apos + Vector3(0.0, 0.4, 0.0), Color("#dff3ff"), 18, 4.6, 0.2, 0.5)
		_spawn_burst(apos + Vector3(0.0, 0.5, 0.0), Color("#9fe8ff"), 12, 3.6, 0.18, 0.45)
		add_camera_shake(0.16, 0.18)
		play_sfx("snowball_hit", -5.0, _rng.randf_range(0.85, 1.05))
		if player != null and not player.is_dead and state == State.PLAYING:
			var dx: float = player.global_position.x - apos.x
			var dz: float = player.global_position.z - apos.z
			var reach: float = rr + 0.25
			if dx * dx + dz * dz <= reach * reach and absf(player.global_position.y - apos.y) < 1.6:
				var dmg: float = float(GameConfig.ENEMIES[GameConfig.BOSS_KIND]["damage"]) * GameConfig.AVALANCHE_DAMAGE_MULT * GameConfig.ENEMY_DAMAGE_MULT
				damage_player(dmg, null)
		node.queue_free()
		avalanche_warnings.remove_at(i)
		if state != State.PLAYING:
			return


func _spawn_level_portal(kind: int) -> void:
	if portal_root == null:
		return
	if level_portal != null and is_instance_valid(level_portal):
		level_portal.queue_free()
	level_portal = LevelPortal.new()
	level_portal.name = "LevelPortal"
	level_portal.position = Vector3(0.0, Arena.height_at(0.0, 0.0), 0.0)
	portal_root.add_child(level_portal)
	level_portal.setup(kind)
	_portal_arm_timer = 1.2
	_portal_need_exit = _player_in_portal_zone(level_portal.position, 3.5)
	_spawn_burst(Vector3(0.0, 1.0, 0.0), level_portal.accent, 26, 5.0, 0.2, 0.6)
	play_sfx("portal", -1.0, 0.9)
	var next_title: String = GameConfig.LEVEL_TITLES[clampi(kind, 1, GameConfig.LEVEL_COUNT - 1)]
	if hud != null:
		hud.show_toast("ПЕРЕХОД", "Портал открыт: уровень %d" % (kind + 1), "%s. Нажми E у портала в центре карты." % next_title, level_portal.accent, 4.0)


func _player_in_portal_zone(pos: Vector3, radius: float) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var dx := player.global_position.x - pos.x
	var dz := player.global_position.z - pos.z
	return dx * dx + dz * dz <= radius * radius


func _update_level_portals(_delta: float) -> void:
	# Portals are entered with the E key (see _update_interactables); standing
	# in a portal does nothing.
	pass


func _go_to_next_level() -> void:
	if state != State.PLAYING:
		return
	if level >= GameConfig.LEVEL_COUNT:
		return
	_start_level(level + 1)


func _start_level(new_level: int) -> void:
	level = new_level
	Engine.time_scale = float(_game_speed)
	# Uncollected XP from the old level is vacuumed into the hero.
	var vacuum_xp := 0
	for o in xp_orbs:
		if is_instance_valid(o):
			vacuum_xp += int(o.value)
	_clear_entities()
	for t in towers:
		if t != null and is_instance_valid(t):
			t.queue_free()
	towers.clear()
	level_portal = null
	exit_portal = null
	boss_enemy = null
	boss_defeated = false
	final_wave_active = false
	final_wave_kills = 0
	_portal_arm_timer = 0.0
	_portal_need_exit = false
	_exit_arm_timer = 0.0
	_exit_need_exit = false
	# Accumulate phase 2 time from the previous level.
	total_phase2_elapsed += phase2_elapsed
	phase = 1
	phase1_time_remaining = GameConfig.PHASE1_DURATION
	surge_triggered = false
	surge_timer = 0.0
	phase2_elapsed = 0.0
	enemy_scale = 1.0
	spawn_timer = 0.0
	_scale_apply_timer = 0.0
	_phase2_refill_timer = 0.0
	_next_enemy_id = 1
	_next_chest_id = 1
	_chest_spawn_timer = GameConfig.CHEST_RESPAWN_INTERVAL
	_phase2_elite_timer = GameConfig.PHASE2_ELITE_INTERVAL
	_phase2_boss_timer = GameConfig.PHASE2_BOSS_FIRST_TIME
	_boss_index = 0
	phase1_boss_timer = GameConfig.PHASE1_MINIBOSS_FIRST
	event_timer = GameConfig.EVENT_FIRST
	_event_index = 0
	_combat_clock = 0.0
	_dps_events.clear()
	_dps_sum = 0.0
	combo_count = 0
	combo_timer = 0.0
	_footprint_timer = 0.0
	_footprint_side = 1
	_reset_footprints()
	_apply_level_look()
	_reset_weather()
	_build_arena()
	if level < GameConfig.LEVEL_COUNT:
		_build_towers()
	_build_totems()
	_spawn_altars_initial()
	_spawn_cursed_snowmen()
	if player != null:
		player.global_position = Vector3(0.0, Arena.height_at(0.0, 0.0), 0.0)
		player.rotation = Vector3.ZERO
		player.slow_timer = 0.0
		player.poison_time = 0.0
		player.stamina = player.max_stamina
		player.is_rolling = false
		player.is_gliding = false
		player.glide_speed = 0.0
		player.hit_stop_timer = 0.0
		player.melee_anim_timer = 0.0
		player.invuln_timer = 2.0
	_snap_gameplay_camera()
	hud.set_phase_two(false)
	# Very slow crossfade into the new level theme.
	_set_music_phase(1, false)
	play_sfx("portal", -1.0, 1.0)
	if level >= GameConfig.LEVEL_COUNT:
		_begin_boss_fight()
	else:
		_spawn_initial_chests()
		_spawn_wave(GameConfig.SPAWN_COUNT_PHASE1)
		spawn_timer = 0.0
		hud.show_toast("УРОВЕНЬ %d" % level, GameConfig.LEVEL_TITLES[level - 1], GameConfig.LEVEL_DESCS[level - 1], Color("#7fd8ff"), 4.2)
		# No merchant on the boss level (level == LEVEL_COUNT).
		_spawn_merchants()
		# New level: the microwaves offer a different item.
		var prev_offer := microwave_offer
		microwave_offer = _roll_microwave_offer()
		if microwave_offer == prev_offer:
			microwave_offer = _roll_microwave_offer()
		microwave_broken = false
		microwave_exchanges_left = GameConfig.MICROWAVE_EXCHANGES
		_spawn_microwaves()
	_spawn_jars()
	if vacuum_xp > 0:
		_award_vacuum_xp(vacuum_xp)


## Gives the hero all XP left on the previous level when the portal is used.
func _award_vacuum_xp(amount: int) -> void:
	if player == null or player.is_dead or amount <= 0:
		return
	_xp_popup_pending += maxi(1, int(round(float(amount) * player.xp_mult * player.weather_xp_mult)))
	var gained: int = player.add_xp(amount)
	_run_xp += amount
	var ach_vac = get_node_or_null("/root/Achievements")
	if ach_vac != null:
		ach_vac.check("xp_run_best", float(_run_xp))
		if gained > 0:
			ach_vac.check("level_best", float(player.level))
	play_sfx("xp", -3.0, 1.0)
	_spawn_burst(player.global_position + Vector3(0.0, 0.9, 0.0), Color("#b8efff"), 14, 3.0, 0.16, 0.4)
	spawn_ring_fx(player.global_position, 1.8, Color("#8fe6ff"), 0.45, 0.12)
	if gained > 0:
		pending_level_ups += gained
		_on_level_up_heal(gained)
		_open_level_up()


func _begin_boss_fight() -> void:
	final_wave_active = false
	boss_defeated = false
	enemy_scale = 1.0
	coloss_phase = 0
	boss_shards.clear()
	_boss_spawned_at_step.clear()
	avalanche_active = false
	_clear_avalanche()
	boss_enemy = _spawn_enemy(GameConfig.BOSS_KIND, Vector3(0.0, Arena.height_at(0.0, -28.0), -28.0), "", true)
	add_camera_shake(0.45, 0.55)
	play_sfx("boss", 0.0, 0.9)
	hud.flash_red(0.5, 0.8)
	if hud != null:
		hud.show_toast("ЛОГОВО КОЛОССА", "Ледяной колосс", "Один на один. Убей босса, и откроется путь к победе.", Color("#ff8a3d"), 4.4)


func _on_boss_defeated() -> void:
	boss_defeated = true
	boss_enemy = null
	var ach_boss = get_node_or_null("/root/Achievements")
	if ach_boss != null:
		ach_boss.check("boss2_defeated", 1.0)
		ach_boss.check("phase2_reached", 1.0)
	avalanche_active = false
	_clear_avalanche()
	final_wave_active = true
	# Accumulate phase 2 time from boss fight.
	total_phase2_elapsed += phase2_elapsed
	phase2_elapsed = 0.0
	phase = 2
	phase2_elapsed = 0.0
	enemy_scale = GameConfig.final_wave_scale(0.0)
	spawn_timer = 0.0
	_scale_apply_timer = 0.0
	_phase2_refill_timer = 0.0
	_chest_spawn_timer = GameConfig.CHEST_RESPAWN_INTERVAL
	if portal_root != null:
		exit_portal = LevelPortal.new()
		exit_portal.name = "ExitPortal"
		exit_portal.position = Vector3(0.0, Arena.height_at(0.0, 0.0), 0.0)
		portal_root.add_child(exit_portal)
		exit_portal.setup(4)
	_exit_arm_timer = 1.2
	_exit_need_exit = _player_in_portal_zone(Vector3(0.0, 0.0, 0.0), 3.8)
	_spawn_burst(Vector3(0.0, 1.0, 0.0), Color("#ffd166"), 30, 6.0, 0.22, 0.7)
	add_camera_shake(0.6, 0.7)
	hud.set_phase_two(true)
	hud.flash_red(0.6, 0.9)
	_set_music_phase(2)
	_spawn_aurora()
	if hud != null:
		hud.show_toast("КОЛОСС ПОВЕРЖЕН", "Финальная волна!", "Враги в 3 раза сильнее и дают x3 рыбок. Уходи в золотой портал или держись до конца. Смерть в волне = победа, но −50% рыбок.", Color("#ffd166"), 6.0)
	_spawn_wave(GameConfig.FINAL_WAVE_SPAWN_COUNT)


func _apply_scale_to_enemies(new_scale: float) -> void:
	for e in enemies:
		if is_instance_valid(e) and e.alive:
			e.set_scale_mult(new_scale)


func _roll_modifier() -> String:
	# Rare blue mob: its own 0.5% roll, independent of the modifier table.
	if _rng.randf() < GameConfig.BLUE_MOB_CHANCE:
		return "blue"
	if _rng.randf() < GameConfig.modifier_chance(phase):
		return GameConfig.roll_modifier(_rng.randf())
	return ""


func _spawn_wave(count: int) -> void:
	if player == null:
		return
	var weights: Dictionary = GameConfig.SPAWN_WEIGHTS_PHASE1 if phase == 1 else GameConfig.SPAWN_WEIGHTS_PHASE2
	for _i in count:
		if enemies.size() >= _active_enemy_cap():
			break
		var kind := GameConfig.weighted_enemy_kind(weights, _rng.randf())
		_spawn_enemy(kind, null, _roll_modifier())


## Spawns enemies on a ring around the hero, preferring flat lowland. On the
## 600x600 arena the ring stays near the camera view instead of spanning the map.
func _random_spawn_position() -> Vector3:
	if player == null:
		return Vector3(20.0, 0.0, 0.0)
	var ring: Vector2 = GameConfig.SPAWN_RING_PHASE1 if phase == 1 else GameConfig.SPAWN_RING_PHASE2
	if phase == 1 and run_time < GameConfig.START_ENEMY_CAP_TIME:
		# First minute: enemies come from twice as close.
		ring *= 0.5
	var best := Vector3(20.0, 0.0, 0.0)
	var best_score := -1.0
	var ppos: Vector3 = player.global_position
	for _attempt in 10:
		var angle := _rng.randf_range(0.0, TAU)
		var dist := _rng.randf_range(ring.x, ring.y)
		var x := clampf(ppos.x + cos(angle) * dist, -GameConfig.ENEMY_BOUND + 1.0, GameConfig.ENEMY_BOUND - 1.0)
		var z := clampf(ppos.z + sin(angle) * dist, -GameConfig.ENEMY_BOUND + 1.0, GameConfig.ENEMY_BOUND - 1.0)
		var h := Arena.height_at(x, z)
		var d := Vector2(x - ppos.x, z - ppos.z).length()
		# Strongly prefer flat lowland (hills and sunken basins are penalized).
		var score := d + (40.0 if absf(h) > 0.01 else 0.0) + (8.0 if d < ring.x * 0.8 else 0.0)
		if score > best_score:
			best_score = score
			best = Vector3(x, h, z)
		if absf(h) <= 0.01 and d >= ring.x * 0.8:
			return Vector3(x, h, z)
	return best


func _boss_portal_position() -> Vector3:
	var best := _random_spawn_position()
	if player == null:
		return best
	for _attempt in 10:
		var angle := _rng.randf_range(0.0, TAU)
		var dist := _rng.randf_range(8.5, 11.0)
		var x := clampf(player.global_position.x + cos(angle) * dist, -GameConfig.ENEMY_BOUND + 2.0, GameConfig.ENEMY_BOUND - 2.0)
		var z := clampf(player.global_position.z + sin(angle) * dist, -GameConfig.ENEMY_BOUND + 2.0, GameConfig.ENEMY_BOUND - 2.0)
		var h := Arena.height_at(x, z)
		if absf(h) <= 0.01 and Vector2(x - player.global_position.x, z - player.global_position.z).length() >= 7.0:
			return Vector3(x, h, z)
	return best


func _queue_portal(kind: String, pos: Vector3, modifier: String, boss: bool) -> void:
	if portal_root == null:
		return
	var portal := SpawnPortal.new()
	portal.name = "Portal_%s" % kind
	portal.position = Vector3(pos.x, Arena.height_at(pos.x, pos.z), pos.z)
	portal_root.add_child(portal)
	portal.setup(boss, modifier)
	active_portals.append({
		"node": portal, "pos": Vector3(pos.x, Arena.height_at(pos.x, pos.z), pos.z), "kind": kind, "modifier": modifier,
		"boss": boss, "timer": GameConfig.PORTAL_DELAY, "total": GameConfig.PORTAL_DELAY,
	})
	play_sfx("portal", -3.0, 0.86 if boss else 1.06)


func _update_portals(delta: float) -> void:
	if active_portals.is_empty():
		return
	for i in range(active_portals.size() - 1, -1, -1):
		var portal: Dictionary = active_portals[i]
		portal["timer"] = float(portal["timer"]) - delta
		if float(portal["timer"]) > 0.0:
			continue
		active_portals.remove_at(i)
		var node = portal.get("node")
		if node != null and is_instance_valid(node):
			node.queue_free()
		var pos: Vector3 = portal["pos"]
		var boss := bool(portal.get("boss", false))
		var spawned = _spawn_enemy(String(portal["kind"]), pos, String(portal["modifier"]), boss)
		if spawned != null:
			var color := Color("#ff9a3c") if boss else Color("#d98aff")
			_spawn_burst(pos + Vector3(0.0, 0.8, 0.0), color, 18 if boss else 10, 4.6 if boss else 3.4, 0.2 if boss else 0.16, 0.45)
			play_sfx("spawn", -3.0, 0.8 if boss else 1.05)


func _spawn_enemy(kind: String, override_position = null, forced_modifier: String = "", force_boss: bool = false, ignore_cap: bool = false):
	if not force_boss and not ignore_cap and enemies.size() >= _active_enemy_cap():
		return null
	if not GameConfig.ENEMIES.has(kind):
		return null
	var pos: Vector3 = override_position if override_position != null else _random_spawn_position()
	var pool: Array = _enemy_pool.get(kind, [])
	var enemy = null
	while not pool.is_empty():
		var candidate = pool.pop_back()
		if candidate != null and is_instance_valid(candidate):
			enemy = candidate
			break
	pos.y = Arena.height_at(pos.x, pos.z)
	# Hidden chest carrier: a normal-looking mob that drops a chest on death.
	var carries := false
	if forced_modifier == "" and not force_boss and _rng.randf() < GameConfig.CHEST_CARRIER_CHANCE:
		carries = true
	if enemy != null:
		enemy.position = Vector3(pos.x, pos.y, pos.z)
		enemy.respawn(self, _next_enemy_id, enemy_scale, forced_modifier, _flash_material, carries)
	else:
		enemy = Enemy.new()
		enemy.position = Vector3(pos.x, pos.y, pos.z)
		add_child(enemy)
		enemy.setup(self, kind, _next_enemy_id, enemy_scale, _flash_material, forced_modifier, carries)
	enemy.name = "Enemy_%s_%d" % [kind, _next_enemy_id]
	_next_enemy_id += 1
	enemies.append(enemy)
	return enemy


func release_enemy(enemy) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	enemy.deactivate_for_pool()
	var pool: Array = _enemy_pool.get(enemy.kind, [])
	if pool.size() < MAX_POOLED_PER_KIND:
		pool.append(enemy)
		_enemy_pool[enemy.kind] = pool
	else:
		enemy.queue_free()


func _update_penguin_comments(delta: float) -> void:
	_penguin_comment_cooldown = maxf(0.0, _penguin_comment_cooldown - delta)
	if _kill_streak_timer > 0.0:
		_kill_streak_timer = maxf(0.0, _kill_streak_timer - delta)
		if _kill_streak_timer <= 0.0:
			_kill_streak_count = 0
	# Low HP comment (once per run).
	if not _low_hp_commented and player != null and not player.is_dead:
		if player.hp <= player.max_hp * 0.3:
			_low_hp_commented = true
			_try_penguin_comment()


func _try_penguin_comment() -> void:
	if _penguin_comment_cooldown > 0.0:
		return
	if _penguin_comment_pool.is_empty():
		return
	# Pick an unused phrase.
	var idx := 0
	if _penguin_comment_used.size() >= _penguin_comment_pool.size():
		_penguin_comment_used.clear()
	for i in _penguin_comment_pool.size():
		if not _penguin_comment_used.has(i):
			idx = i
			break
	_penguin_comment_used.append(idx)
	var text := String(_penguin_comment_pool[idx])
	if hud != null and hud.has_method("show_penguin_comment"):
		hud.show_penguin_comment(text)
	_penguin_comment_cooldown = _rng.randf_range(20.0, 25.0)


func _update_golden_fish(delta: float) -> void:
	if state != State.PLAYING:
		return
	if golden_fish == null:
		golden_fish_spawn_timer -= delta
		if golden_fish_spawn_timer > 0.0:
			return
		golden_fish_spawn_timer = _rng.randf_range(60.0, 90.0)
		_spawn_golden_fish()
		return
	# Move fish along a wandering path.
	if not is_instance_valid(golden_fish):
		golden_fish = null
		return
	var t: float = golden_fish.get_meta("life", 0.0) - delta
	golden_fish.set_meta("life", t)
	if t <= 0.0:
		golden_fish.queue_free()
		golden_fish = null
		return
	# Attraction by fish_launcher if player has it.
	var target: Vector3 = golden_fish.get_meta("target", golden_fish.global_position)
	var gf_pos: Vector3 = golden_fish.global_position
	var attracted := false
	if player != null and player.hero_base_weapon == "fish_launcher":
		var pd: Vector3 = player.global_position - gf_pos
		pd.y = 0
		if pd.length() < 12.0:
			target = player.global_position
			attracted = true
	# Wandering otherwise.
	if not attracted:
		var wander: Vector3 = golden_fish.get_meta("wander_dir", Vector3.FORWARD)
		if _rng.randf() < 0.02:
			wander = Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized()
			golden_fish.set_meta("wander_dir", wander)
		target = gf_pos + wander * 4.0
	var dir: Vector3 = (target - gf_pos)
	dir.y = 0
	if dir.length() > 0.1:
		dir = dir.normalized()
		golden_fish.global_position += dir * 3.5 * delta
		# keep on ground
		var h := arena.height_at(golden_fish.global_position.x, golden_fish.global_position.z)
		golden_fish.global_position.y = h + 0.6
	# catch on touch
	if player != null:
		var d: Vector3 = player.global_position - golden_fish.global_position
		d.y = 0
		if d.length() < 1.5:
			_catch_golden_fish()


func _spawn_golden_fish() -> void:
	var node := Node3D.new()
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ffd166")
	mat.emission_enabled = true
	mat.emission = Color("#ffaa00")
	mat.emission_energy_multiplier = 2.5
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	# random lowland point
	var ang := _rng.randf() * TAU
	var rad := _rng.randf_range(8.0, 22.0)
	var x := cos(ang) * rad
	var z := sin(ang) * rad
	var h := arena.height_at(x, z)
	node.position = Vector3(x, h + 0.6, z)
	node.set_meta("life", 22.0)
	node.set_meta("wander_dir", Vector3.FORWARD)
	add_child(node)
	golden_fish = node


func _catch_golden_fish() -> void:
	if golden_fish == null:
		return
	if is_instance_valid(golden_fish):
		golden_fish.queue_free()
	golden_fish = null
	var meta = get_node_or_null("/root/Meta")
	if meta != null:
		meta.fish += 50
		if meta.has_method("save"):
			meta.save()
	if hud != null:
		hud.ui_sound.emit("fish_catch")
	if hud != null and hud.has_method("show_toast"):
		hud.show_toast("ЗОЛОТАЯ РЫБКА", "Поймана!", "+50 рыбок, +200 XP", Color("#ffd166"), 3.0)
	# xp burst
	if player != null:
		player.add_xp(200)


func _spawn_aurora() -> void:
	if aurora_node != null and is_instance_valid(aurora_node):
		return
	var node := Node3D.new()
	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80.0, 40.0)
	plane.mesh = pm
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float t = 0.0;
void fragment() {
	vec2 uv = UV;
	float wave = sin(uv.x * 6.0 + t * 0.8) * 0.5 + 0.5;
	float wave2 = sin(uv.x * 11.0 - t * 1.3) * 0.5 + 0.5;
	float band = smoothstep(0.3, 0.7, wave * 0.6 + wave2 * 0.4);
	float fade = smoothstep(0.0, 0.2, uv.y) * (1.0 - smoothstep(0.7, 1.0, uv.y));
	vec3 col = mix(vec3(0.2, 0.8, 0.6), vec3(0.5, 0.3, 0.9), wave2);
	ALBEDO = col * band * fade;
	ALPHA = band * fade * 0.7;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	plane.material_override = mat
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(plane)
	plane.position = Vector3(0.0, 38.0, -20.0)
	plane.rotation.x = deg_to_rad(-15.0)
	add_child(node)
	aurora_node = node
	# animate t
	_set_aurora_time(0.0)


func _set_aurora_time(t: float) -> void:
	if aurora_node == null or not is_instance_valid(aurora_node):
		return
	var plane := aurora_node.get_child(0) as MeshInstance3D
	if plane == null:
		return
	var mat := plane.material_override as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("t", t)


func _forge_magnet(pos: Vector3) -> void:
	# Pull all xp orbs toward player for 5 s.
	_magnet_timer = 5.0
	_spawn_burst(pos + Vector3(0, 0.7, 0), Color("#66ccff"), 12, 4.0, 0.14, 0.4)

func _forge_lightning(pos: Vector3) -> void:
	# Zap up to 5 nearest enemies.
	var sorted := enemies.duplicate()
	sorted.sort_custom(func(a, b): return a.global_position.distance_to(pos) < b.global_position.distance_to(pos))
	var n := 0
	for e in sorted:
		if n >= 5:
			break
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		e.take_damage(9999.0, Vector3.ZERO, 0.0, true)
		_spawn_burst(e.global_position + Vector3(0, 0.7, 0), Color("#ffe08a"), 8, 3.0, 0.12, 0.3)
		n += 1
	_spawn_burst(pos + Vector3(0, 0.7, 0), Color("#ffe08a"), 16, 5.0, 0.18, 0.5)

func _forge_bomb(pos: Vector3) -> void:
	# Explode: damage enemies within 6 m.
	for e in enemies:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		if e.global_position.distance_to(pos) <= 6.0:
			e.take_damage(200.0, Vector3.ZERO, 0.0, true)
	_spawn_burst(pos + Vector3(0, 0.7, 0), Color("#ff6a3c"), 28, 7.0, 0.22, 0.6)
	add_camera_shake(0.3, 0.35)


func _update_boss_hp_spawns() -> void:
	if boss_enemy == null or not is_instance_valid(boss_enemy) or not boss_enemy.alive:
		return
	var ratio: float = boss_enemy.hp / maxf(1.0, boss_enemy._max_hp_now())
	var step: int = int(floor(ratio * 10.0))
	# Spawn 10 enemies when crossing each 10% threshold (9,8,...,1).
	for s in range(9, 0, -1):
		if step < s and not _boss_spawned_at_step.has(s):
			_boss_spawned_at_step[s] = true
			for _i in 10:
				var ang := _rng.randf() * TAU
				var rad := _rng.randf_range(8.0, 16.0)
				var p := Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
				var e = _spawn_enemy("slime", p, "", false)
				if e != null:
					e.set_scale_mult(enemy_scale)


func _update_snow_whirlwinds(delta: float) -> void:
	if state != State.PLAYING or phase < 2:
		return
	_snow_whirlwind_timer -= delta
	if _snow_whirlwind_timer <= 0.0:
		_snow_whirlwind_timer = _rng.randf_range(12.0, 20.0)
		_spawn_snow_whirlwind()
	# update existing
	var i := snow_whirlwinds.size() - 1
	while i >= 0:
		var w = snow_whirlwinds[i]
		if w == null or not is_instance_valid(w):
			snow_whirlwinds.remove_at(i)
			i -= 1
			continue
		var life: float = w.get_meta("life", 0.0) - delta
		w.set_meta("life", life)
		if life <= 0.0:
			w.queue_free()
			snow_whirlwinds.remove_at(i)
			i -= 1
			continue
		# move
		var dir: Vector3 = w.get_meta("dir", Vector3.FORWARD)
		w.global_position += dir * 2.5 * delta
		w.rotation.y += delta * 6.0
		var h := arena.height_at(w.global_position.x, w.global_position.z)
		w.global_position.y = h + 0.5
		i -= 1


func _spawn_snow_whirlwind() -> void:
	var node := Node3D.new()
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.6
	cm.bottom_radius = 1.2
	cm.height = 3.0
	cm.radial_segments = 6
	cm.rings = 1
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.92, 1.0, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.7, 0.85, 1.0)
	mat.emission_energy_multiplier = 0.6
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	var ang := _rng.randf() * TAU
	var rad := _rng.randf_range(10.0, 20.0)
	var x := cos(ang) * rad
	var z := sin(ang) * rad
	var h := arena.height_at(x, z)
	node.set_meta("life", 8.0)
	node.set_meta("dir", Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized())
	add_child(node)
	node.global_position = Vector3(x, h + 0.5, z)
	snow_whirlwinds.append(node)


func _update_low_hp_vignette() -> void:
	if hud == null or not is_instance_valid(hud):
		return
	if not hud.has_method("set_vignette"):
		return
	var intensity := 0.0
	var frost := 0.0
	if player != null and not player.is_dead:
		var ratio: float = player.hp / maxf(1.0, player.max_hp)
		if ratio < 0.35:
			intensity = (0.35 - ratio) / 0.35
			frost = 1.0 - clampf(ratio / 0.2, 0.0, 1.0)
	hud.set_vignette(intensity, frost)


func _prune_enemies() -> void:
	var write := 0
	for i in enemies.size():
		var e = enemies[i]
		if e != null and is_instance_valid(e) and e.alive:
			enemies[write] = e
			write += 1
	if write != enemies.size():
		enemies.resize(write)


## Soft push away from overlapping neighbours, read straight from the spatial
## hash cells around the enemy. This runs for every enemy every physics tick,
## so it avoids helper calls, array copies and reflection checks.
func get_separation(enemy) -> Vector3:
	if spatial_hash == null:
		return Vector3.ZERO
	var p: Vector3 = enemy.global_position
	var er: float = enemy.radius
	var cell_size: float = spatial_hash.cell_size
	var cx := int(floor(p.x / cell_size))
	var cz := int(floor(p.z / cell_size))
	var grid: Dictionary = spatial_hash.grid
	var push_x := 0.0
	var push_z := 0.0
	for gx in range(cx - 1, cx + 2):
		for gz in range(cz - 1, cz + 2):
			var cell = grid.get(Vector2i(gx, gz))
			if cell == null:
				continue
			for other in cell:
				if other == enemy:
					continue
				var op: Vector3 = other.global_position
				var ox: float = p.x - op.x
				var oz: float = p.z - op.z
				var min_dist: float = (er + float(other.radius)) * 0.82
				var d2 := ox * ox + oz * oz
				if d2 < min_dist * min_dist and d2 > 0.0001:
					var d := sqrt(d2)
					var weight := 1.0 - d / min_dist
					push_x += (ox / d) * weight
					push_z += (oz / d) * weight
	if push_x * push_x + push_z * push_z > 1.0:
		var inv := 1.0 / sqrt(push_x * push_x + push_z * push_z)
		push_x *= inv
		push_z *= inv
	return Vector3(push_x, 0.0, push_z)


# ===========================================================================
# Queries used by player, fish, weapons and the minimap
# ===========================================================================

func get_nearest_enemy(origin: Vector3, max_range: float) -> Node3D:
	if spatial_hash == null:
		return null
	return spatial_hash.get_nearest(origin, max_range)


## Live enemies within `max_range` of `origin`. Pass `sorted = false` when the
## caller only iterates the list (AoE, auras, pierce): sorting is the expensive
## part and most weapons never use the order.
func get_enemies_in_range(origin: Vector3, max_range: float, sorted: bool = true) -> Array:
	if spatial_hash == null:
		return []
	var result: Array = []
	var max_d2 := max_range * max_range
	for e in spatial_hash.get_in_radius(origin, max_range):
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		if e.spawn_time < e.spawn_duration * 0.5:
			continue
		var dx: float = e.global_position.x - origin.x
		var dz: float = e.global_position.z - origin.z
		if dx * dx + dz * dz <= max_d2:
			result.append(e)
	if sorted and result.size() > 1:
		result.sort_custom(func(a, b):
			var adx: float = a.global_position.x - origin.x
			var adz: float = a.global_position.z - origin.z
			var bdx: float = b.global_position.x - origin.x
			var bdz: float = b.global_position.z - origin.z
			return adx * adx + adz * adz < bdx * bdx + bdz * bdz)
	return result


func get_enemies_in_cone(origin: Vector3, dir: Vector3, radius: float, angle_deg: float) -> Array:
	if spatial_hash == null:
		return []
	var result: Array = []
	for e in spatial_hash.get_in_cone(origin, dir, radius, angle_deg):
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		if e.spawn_time < e.spawn_duration * 0.5:
			continue
		result.append(e)
	if result.size() > 1:
		result.sort_custom(func(a, b):
			var adx: float = a.global_position.x - origin.x
			var adz: float = a.global_position.z - origin.z
			var bdx: float = b.global_position.x - origin.x
			var bdz: float = b.global_position.z - origin.z
			return adx * adx + adz * adz < bdx * bdx + bdz * bdz)
	return result


# ===========================================================================
# Combat callbacks
# ===========================================================================

func spawn_fish(origin: Vector3, direction: Vector3, damage: float, pierce: int, shot_index: int, target = null, pierce_chance: float = 0.0, bounce_enemy: int = 0, bounce_wall: int = 0) -> void:
	var fish = null
	while not _fish_pool.is_empty():
		var candidate = _fish_pool.pop_back()
		if candidate != null and is_instance_valid(candidate):
			fish = candidate
			break
	if fish == null:
		fish = FishProjectile.new()
		add_child(fish)
	fish.name = "Fish_%d" % Time.get_ticks_msec()
	if player != null:
		fish.speed_mult = player.projectile_speed_mult
		fish.range_mult = player.weapon_range_mult
	fish.setup(self, origin, direction, damage, pierce, shot_index, target, pierce_chance, bounce_enemy, bounce_wall)
	projectiles.append(fish)


func on_fish_finished(fish) -> void:
	projectiles.erase(fish)
	if fish == null or not is_instance_valid(fish):
		return
	fish.deactivate()
	if _fish_pool.size() < MAX_POOLED_FISH:
		_fish_pool.append(fish)
	else:
		fish.queue_free()


func on_weapon_fired() -> void:
	play_sfx("shoot", -3.0, _rng.randf_range(0.94, 1.08))


func on_muzzle_fx(origin: Vector3) -> void:
	_spawn_burst(origin, Color("#b8efff"), 4, 2.2, 0.12, 0.2)


func on_fish_hit(pos: Vector3, enemy, killed: bool) -> void:
	if killed:
		var ach_fish = get_node_or_null("/root/Achievements")
		if ach_fish != null:
			ach_fish.add("fish_kills_50", 1.0)
		return
	if _hit_sfx_cooldown <= 0.0:
		_hit_sfx_cooldown = 0.035
		play_sfx("hit", -4.0, _rng.randf_range(0.92, 1.12))
	_spawn_burst(Vector3(pos.x, pos.y - 0.25, pos.z), Color("#b8efff"), 4, 2.2, 0.12, 0.25)


## Applies one weapon hit with crit roll, tracking, damage number and knockback.
func deal_weapon_hit(enemy, amount: float, hit_dir: Vector3 = Vector3.ZERO, allow_crit: bool = true, knockback: float = 0.0) -> Dictionary:
	if enemy == null or not is_instance_valid(enemy) or not enemy.alive:
		return {"killed": false, "damage": 0.0, "crit": false}
	var dmg := amount
	if player != null and player.elite_damage > 0.0 and (bool(enemy.is_elite) or bool(enemy.is_boss) or enemy.kind == GameConfig.BOSS_KIND):
		dmg *= 1.0 + player.elite_damage
	var crit := false
	if allow_crit and player != null and roll_chance(player.crit_chance):
		dmg *= GameConfig.CRIT_MULTIPLIER + (player.crit_mult_bonus if player != null else 0.0)
		crit = true
	var killed: bool = enemy.take_damage(dmg, hit_dir, knockback)
	if player != null and player.slow_on_hit > 0.0 and enemy.alive:
		enemy.apply_slow(clampf(1.0 - player.slow_on_hit, 0.25, 1.0), 1.5)
	if player != null and enemy.alive:
		# Passive DoT items: poison, burn and lightning hit through weapon hits.
		if player.poison_on_hit > 0:
			enemy.apply_poison_hit(GameConfig.POISON_HIT_TIME)
		if player.burn_dps > 0.0:
			enemy.apply_burn_hit(player.burn_dps, GameConfig.BURN_HIT_TIME)
		if player.shock_dps > 0.0:
			enemy.apply_shock_hit(player.shock_dps, GameConfig.SHOCK_HIT_TIME)
	add_dps(dmg)
	_track_run_damage(dmg)
	# Vampire Fang: a share of the dealt damage returns as health.
	if player != null and player.lifesteal > 0.0 and not player.is_dead and dmg > 0.0:
		player.heal(dmg * player.lifesteal)
	var hp_y: float = enemy.global_position.y + 1.0 + float(enemy.radius) * 0.72
	var label_pos := Vector3(enemy.global_position.x + _rng.randf_range(-0.22, 0.22), hp_y, enemy.global_position.z + _rng.randf_range(-0.08, 0.08))
	var text := "%d" % int(round(dmg))
	if crit:
		text += "!"
	_spawn_damage_number(label_pos, text, DMG_CRIT if crit else DMG_WHITE, 56 if crit else 42, crit)
	return {"killed": killed, "damage": dmg, "crit": crit}


## Damage per second of one enemy DoT after the hero's DoT bonuses.
## With more than 3 debuffs on the enemy the "rot_mold" item adds its bonus.
func get_dot_dps(enemy, raw: float) -> float:
	var mult := 1.0
	if player != null:
		mult += float(player.dot_damage_bonus)
		if player.dot_overload > 0.0 and enemy != null and is_instance_valid(enemy) and enemy.debuff_count() > 3:
			mult += float(player.dot_overload)
	return raw * mult


## Ticks poison, burn or lightning damage on an enemy.
func damage_enemy_dot(enemy, amount: float, color: Color) -> void:
	if amount <= 0.0 or enemy == null or not is_instance_valid(enemy) or not enemy.alive:
		return
	if player == null or player.is_dead:
		return
	var dmg := amount
	if player.elite_damage > 0.0 and (bool(enemy.is_elite) or bool(enemy.is_boss) or enemy.kind == GameConfig.BOSS_KIND):
		dmg *= 1.0 + player.elite_damage
	enemy.take_damage(dmg, Vector3.ZERO, 0.0, true)
	add_dps(dmg)
	_track_run_damage(dmg)
	# DoT ticks fire for every debuffed enemy: show only a fraction when the
	# screen is already busy with numbers so the HUD stays readable and cheap.
	var active_numbers := _damage_numbers.size()
	if active_numbers >= 26 and not (active_numbers < 32 and _rng.randf() < 0.25):
		return
	var hp_y: float = enemy.global_position.y + 1.0 + float(enemy.radius) * 0.72
	_spawn_damage_number(Vector3(enemy.global_position.x + _rng.randf_range(-0.2, 0.2), hp_y, enemy.global_position.z + _rng.randf_range(-0.08, 0.08)), "%d" % maxi(1, int(round(dmg))), color, 34)


func add_dps(amount: float) -> void:
	if amount <= 0.0:
		return
	_dps_events.append([_combat_clock, amount])
	_dps_sum += amount


func _track_run_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	_run_damage += amount
	var ach = get_node_or_null("/root/Achievements")
	if ach != null:
		ach.check("damage_run_best", _run_damage)


func _prune_dps() -> void:
	while not _dps_events.is_empty() and _combat_clock - float(_dps_events[0][0]) > GameConfig.DPS_WINDOW:
		_dps_sum -= float(_dps_events[0][1])
		_dps_events.pop_front()
	if _dps_events.is_empty():
		_dps_sum = 0.0


func get_current_dps() -> float:
	_prune_dps()
	if _combat_clock <= 0.0:
		return 0.0
	var window := clampf(_combat_clock, 1.0, GameConfig.DPS_WINDOW)
	return _dps_sum / window


func get_combo_bonus_percent() -> int:
	var steps := clampi(combo_count - 1, 0, GameConfig.COMBO_XP_BONUS_CAP)
	return int(round(float(steps) * GameConfig.COMBO_XP_BONUS_STEP * 100.0))


func _update_combo(delta: float) -> void:
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo_timer = 0.0
			combo_count = 0


func on_enemy_killed(enemy) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	var final_before: bool = final_wave_active
	kills += 1
	# Kill streak tracking for penguin comments.
	if _kill_streak_timer <= 0.0:
		_kill_streak_count = 0
	_kill_streak_count += 1
	_kill_streak_timer = 3.0
	if _kill_streak_count >= 15:
		_kill_streak_count = 0
		_kill_streak_timer = 0.0
		_try_penguin_comment()
	var ach_kill = get_node_or_null("/root/Achievements")
	if ach_kill != null:
		ach_kill.add("kills_total", 1.0)
		if bool(enemy.is_boss):
			if String(enemy.kind) == GameConfig.BOSS_KIND:
				ach_kill.add("boss_kills_total", 1.0)
				_try_penguin_comment()
			else:
				ach_kill.add("miniboss_kills_total", 1.0)
				_try_penguin_comment()
		elif bool(enemy.is_elite):
			ach_kill.add("elite_kills_total", 1.0)
	if not altar_pack.is_empty():
		altar_pack.erase(enemy)
		_update_altar_pack()
	if level >= GameConfig.LEVEL_COUNT and enemy.kind == GameConfig.BOSS_KIND:
		_on_boss_defeated()
	elif final_wave_active:
		# Kills in the final wave pay triple fish (handled in calc_fish_reward).
		final_wave_kills += 1
	if enemy.kind == GameConfig.ENEMY_SLIME:
		_run_slimes += 1
	var xp_award := maxi(1, int(round(float(enemy.xp_value))))

	var pos: Vector3 = enemy.global_position
	_spawn_xp_orb(pos, xp_award)
	# 0.1% chance to drop a magnet / lightning / bomb.
	if _rng.randf() < 0.001:
		var roll := _rng.randi() % 3
		if roll == 0:
			# magnet: pull all xp orbs
			_forge_magnet(pos)
		elif roll == 1:
			# lightning: zap 5 nearest enemies
			_forge_lightning(pos)
		else:
			# bomb: explode
			_forge_bomb(pos)
	# Coins are credited at once: stronger enemies give more.
	var coin_amount: int = GameConfig.coin_drop(String(enemy.kind), String(enemy.modifier), bool(enemy.is_elite), bool(enemy.is_boss), final_before)
	if player != null and player.coin_gain_mult > 1.0:
		coin_amount = maxi(1, int(round(float(coin_amount) * player.coin_gain_mult)))
	add_coins(coin_amount, pos)
	if player != null and not player.is_dead:
		if player.kill_heal > 0.0:
			player.heal(player.kill_heal)
		if player.death_bomb > 0.0:
			_trigger_death_bomb(pos)
	var big: bool = enemy.kind == GameConfig.ENEMY_GOLEM or enemy.is_boss
	var burst_color: Color = enemy.fx_color
	var burst_count := 16 if big else 8
	if enemy.is_boss:
		burst_count = 34
	elif enemy.is_elite:
		burst_count = 22
	elif enemy.modifier != "":
		burst_count = 14
	_spawn_burst(pos + Vector3(0.0, 0.75, 0.0), burst_color, burst_count, 5.2 if enemy.is_boss else (4.0 if big else 3.2), 0.22 if enemy.is_boss else (0.16 if big else 0.12), 0.6 if enemy.is_boss else (0.42 if big else 0.32))
	if enemy.modifier != "":
		var info: Dictionary = GameConfig.MODIFIERS.get(enemy.modifier, {})
		_spawn_burst(pos + Vector3(0.0, 0.7, 0.0), info.get("color", Color.WHITE), 7, 3.4, 0.13, 0.36)

	if enemy.is_boss:
		if enemy.kind != GameConfig.BOSS_KIND:
			# Mob-dropped chest: opens by stepping on it.
			_spawn_chest(pos, roll_chance(GameConfig.RARE_CHEST_BOSS_CHANCE), true, false, true)
		add_camera_shake(0.34, 0.34)
		play_sfx("boss_die", 0.0, 0.95)
		if enemy.kind == GameConfig.BOSS_KIND:
			add_camera_shake(0.55, 0.65)
	elif enemy.modifier == "elite" and roll_chance(GameConfig.CHEST_ELITE_DROP_CHANCE):
		_spawn_chest(pos, roll_chance(GameConfig.RARE_CHEST_ELITE_CHANCE), false, false, true)
	elif bool(enemy.carries_chest):
		# Hidden chest carrier always drops a free ice chest (even over the limit).
		_spawn_chest(pos, false, true, true, true)

	if _die_sfx_cooldown <= 0.0 and not enemy.is_boss:
		_die_sfx_cooldown = 0.04
		play_sfx("enemy_die", -2.0 if not big else 0.0, _rng.randf_range(0.88, 1.16) * (0.72 if big else 1.0))
	_on_enemy_death_specials(enemy)


func _trigger_death_bomb(pos: Vector3) -> void:
	if _death_bomb_chain >= 3 or player == null:
		return
	_death_bomb_chain += 1
	var radius: float = GameConfig.DEATH_BOMB_RADIUS
	spawn_ring_fx(pos + Vector3(0.0, 0.25, 0.0), radius, Color("#ffe08a"), 0.34, 0.14)
	_spawn_burst(pos + Vector3(0.0, 0.6, 0.0), Color("#ffd166"), 10, 3.4, 0.16, 0.34)
	for e in get_enemies_in_range(pos, radius, false):
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		deal_weapon_hit(e, player.death_bomb, Vector3.ZERO, false, 0.25)
	_death_bomb_chain -= 1


## Returns true when the hit landed and reduced HP.
func damage_player(amount: float, source = null) -> bool:
	if state != State.PLAYING or player == null or player.is_dead:
		return false
	if player.dodge_chance > 0.0 and roll_chance(player.dodge_chance):
		_spawn_damage_number(player.global_position + Vector3(0.0, 2.15, 0.0), "УКЛОНЕНИЕ", Color("#8be8ff"), 34, true)
		return false
	if player.iframe_timer > 0.0 and player.note_iframe_dodge():
		var ach_dodge = get_node_or_null("/root/Achievements")
		if ach_dodge != null:
			ach_dodge.add("dodge_rolls_total", 1.0)
	var actual: float = player.get_mitigated_damage(amount)
	if actual <= 0.0:
		return false
	var revives_before: int = player.revive_charges
	if player.take_damage(actual, source != null):
		_spawn_damage_number(player.global_position + Vector3(0.0, 2.15, 0.0), "-%d" % maxi(1, int(round(actual))), DMG_PLAYER, 42, true)
		add_camera_shake(0.22, 0.22)
		play_sfx("hurt", -1.0, _rng.randf_range(0.94, 1.04))
		if hud != null:
			hud.trigger_damage_flash()
		_spawn_feathers(player.global_position + Vector3(0.0, 0.95, 0.0))
		if revives_before > 0 and player.revive_charges < revives_before:
			_spawn_damage_number(player.global_position + Vector3(0.0, 2.7, 0.0), "ВТОРОЙ ШАНС!", Color("#ffd166"), 46, true)
			spawn_ring_fx(player.global_position + Vector3(0.0, 0.4, 0.0), 3.0, Color("#ffd166"), 0.5, 0.18)
			play_sfx("level_up", -2.0, 1.1)
		if not player.is_dead and player.hp > 0.0 and player.hp <= player.max_hp * 0.1:
			_edge_pending = true
		if not player.is_dead and player.thorns > 0.0 and source is Node and is_instance_valid(source) and bool(source.alive):
			deal_weapon_hit(source, player.thorns, Vector3.ZERO, false, 0.0)
		if not player.is_dead and player.thorns_freeze > 0.0 and source is Node and is_instance_valid(source) and bool(source.alive):
			deal_weapon_hit(source, player.thorns_freeze, Vector3.ZERO, false, 0.0)
			if bool(source.alive):
				source.apply_slow(0.5, 2.0)
			_spawn_burst(source.global_position + Vector3(0.0, 0.8, 0.0), Color("#9fe8ff"), 8, 2.8, 0.13, 0.3)
		# Defer the frost shockwave so every enemy touching the hero this frame
		# lands its hit before the swarm is pushed back.
		if state == State.PLAYING:
			call_deferred("_frost_push_around_player")
		return true
	return false


## Damage over time from poison: bypasses i-frames, armor and frost push.
func damage_player_dot(amount: float) -> void:
	if state != State.PLAYING or player == null or player.is_dead or amount <= 0.0:
		return
	player.take_dot_damage(amount)
	_spawn_damage_number(player.global_position + Vector3(_rng.randf_range(-0.3, 0.3), 1.9, 0.0), "-%d" % maxi(1, int(round(amount))), Color("#9dff7c"), 32, true)
	if hud != null:
		hud.vignette_flash = maxf(hud.vignette_flash, 0.28)


func apply_slow_to_player(time: float, factor: float) -> void:
	if player == null or player.is_dead:
		return
	player.apply_slow(factor, time)
	_spawn_burst(player.global_position + Vector3(0.0, 0.9, 0.0), Color("#9feaff"), 6, 2.0, 0.13, 0.32)


func apply_poison_to_player(dps: float, time: float) -> void:
	if player == null or player.is_dead:
		return
	player.apply_poison(dps, time)
	_spawn_burst(player.global_position + Vector3(0.0, 0.9, 0.0), Color("#8dff6b"), 6, 2.0, 0.13, 0.32)


## Electric enemies discharge a chain lightning bolt: caster -> up to two
## nearby enemies -> the player. Chain hops hurt allies for a fraction of the
## damage; the player takes the main hit (if not in i-frames).
func electric_chain(caster, damage: float) -> void:
	if caster == null or not is_instance_valid(caster) or player == null or player.is_dead:
		return
	var chain: Array = []
	for e in get_enemies_in_range(caster.global_position, GameConfig.ELECTRIC_CHAIN_RADIUS):
		if e == caster:
			continue
		chain.append(e)
		if chain.size() >= 2:
			break
	var prev: Vector3 = caster.global_position + Vector3(0.0, 1.05, 0.0)
	var arcs := 0
	for e in chain:
		var hit_pos: Vector3 = e.global_position + Vector3(0.0, 0.95 + e.radius * 0.3, 0.0)
		spawn_lightning_arc(prev, hit_pos, Color("#ffe45c"), 0.18)
		arcs += 1
		deal_weapon_hit(e, damage * GameConfig.ELECTRIC_CHAIN_DAMAGE_MULT, Vector3.ZERO, false, 0.0)
		prev = hit_pos
	var player_pos: Vector3 = player.global_position + Vector3(0.0, 1.0, 0.0)
	spawn_lightning_arc(prev, player_pos, Color("#fff3a0"), 0.2)
	if _zap_sfx_cooldown <= 0.0:
		_zap_sfx_cooldown = 0.09
		play_sfx("zap", -4.0, _rng.randf_range(0.92, 1.1))
	if state == State.PLAYING:
		damage_player(damage, caster)


## A short icy shockwave on taking damage. It pushes the closest enemies back
## so the hero can escape a swarm instead of being stun-locked by contact hits.
func _frost_push_around_player() -> void:
	if player == null or spatial_hash == null:
		return
	var push_radius := 3.1
	var center: Vector3 = player.global_position
	for e in spatial_hash.get_in_radius(center, push_radius):
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		var dx: float = e.global_position.x - center.x
		var dz: float = e.global_position.z - center.z
		var d := sqrt(dx * dx + dz * dz)
		if d < push_radius and d > 0.01:
			var weight := 1.0 - d / push_radius
			var resist := 0.15 if e.is_boss else (0.35 if e.kind == GameConfig.ENEMY_GOLEM else 1.0)
			var force := (0.55 + weight * 1.15) * resist
			e.global_position.x = clampf(e.global_position.x + dx / d * force, -GameConfig.ENEMY_BOUND, GameConfig.ENEMY_BOUND)
			e.global_position.z = clampf(e.global_position.z + dz / d * force, -GameConfig.ENEMY_BOUND, GameConfig.ENEMY_BOUND)
	_spawn_burst(center + Vector3(0.0, 0.9, 0.0), Color("#aeeeff"), 18, 5.2, 0.18, 0.36)


func _spawn_feathers(pos: Vector3) -> void:
	_spawn_burst(pos, Color("#f7fcff"), 5, 4.4, 0.18, 0.55)
	_spawn_burst(pos, Color("#22314f"), 5, 4.0, 0.17, 0.55)


func _on_player_stats_changed() -> void:
	pass


## Small snow burst and whoosh when the hero starts a dodge roll.
func on_player_roll(dir: Vector3) -> void:
	if player == null:
		return
	var ach_roll = get_node_or_null("/root/Achievements")
	if ach_roll != null:
		ach_roll.add("rolls_total", 1.0)
	if camera_rig != null and camera_rig.has_method("on_roll"):
		camera_rig.on_roll(dir)
	_spawn_burst(player.global_position + Vector3(0.0, 0.25, 0.0) - dir * 0.35, Color("#f2fbff"), 10, 2.4, 0.15, 0.34)
	_spawn_burst(player.global_position + Vector3(0.0, 0.35, 0.0) - dir * 0.2, Color("#bfe9ff"), 5, 1.6, 0.12, 0.28)
	play_sfx("roll", -4.0, _rng.randf_range(0.95, 1.08))


func _finalize_run_achievements(survived: bool) -> void:
	var ach = get_node_or_null("/root/Achievements")
	if ach == null:
		return
	ach.check("survival_best_sec", run_time)
	if player != null:
		ach.check("level_best", float(player.level))
		ach.check("distance_run_best_m", player.run_distance_m)
	ach.check("xp_run_best", float(_run_xp))
	ach.check("damage_run_best", _run_damage)
	ach.check("weapons_owned_best", float(_current_weapons_owned()))
	if survived and _edge_pending:
		ach.check("survived_on_edge", 1.0)
	_edge_pending = false
	if ach.has_method("flush"):
		ach.flush()


func _current_weapons_owned() -> int:
	return 1 + (weapons.owned.size() if weapons != null else 0)


func _on_achievement_unlocked(id: String) -> void:
	var ach = get_node_or_null("/root/Achievements")
	if ach == null:
		return
	var d: Dictionary = ach.def(id)
	if d.is_empty():
		return
	if hud != null and hud.has_method("queue_achievement_toast"):
		hud.queue_achievement_toast(String(d.get("title", id)), int(d.get("reward", 30)))
	play_sfx("level_up", -4.0, 1.15)


func _on_player_died() -> void:
	if state == State.GAME_OVER:
		return
	state = State.GAME_OVER
	Engine.time_scale = 1.0
	get_tree().paused = true
	# Dying in the final wave is still a victory, but half of the fish is lost.
	var died_in_final: bool = final_wave_active
	play_sfx("level_up" if died_in_final else "game_over", 0.0, 1.0)
	_run_slimes = _run_slimes
	_finalize_run_achievements(false)
	var stats := get_run_stats()
	stats["victory"] = died_in_final
	if died_in_final:
		stats["victory_reason"] = "died_in_final_wave"
		stats["fish_penalty"] = GameConfig.FINAL_WAVE_DEATH_FISH_KEEP
	else:
		stats["victory_reason"] = ""
		stats["fish_penalty"] = 0.0
	var meta = get_node_or_null("/root/Meta")
	if meta != null:
		var result: Dictionary = meta.finish_run(stats)
		stats.merge(result, true)
	_end_stats = stats
	_show_game_over_after_delay()


## Left through the golden exit portal after the boss: clean victory.
func _on_victory() -> void:
	if state != State.PLAYING:
		return
	state = State.GAME_OVER
	Engine.time_scale = 1.0
	get_tree().paused = true
	play_sfx("level_up", 0.0, 1.0)
	_run_slimes = _run_slimes
	_finalize_run_achievements(true)
	var stats := get_run_stats()
	stats["victory"] = true
	stats["victory_reason"] = "escaped"
	stats["fish_penalty"] = 0.0
	var meta = get_node_or_null("/root/Meta")
	if meta != null:
		var result: Dictionary = meta.finish_run(stats)
		stats.merge(result, true)
	_end_stats = stats
	_show_game_over_after_delay()


func _show_game_over_after_delay() -> void:
	await get_tree().create_timer(0.95, true).timeout
	if state != State.GAME_OVER or _gameover_shown:
		return
	_gameover_shown = true
	hud.show_game_over(_end_stats if not _end_stats.is_empty() else get_run_stats())


func get_run_stats() -> Dictionary:
	var stats := {
		"survival_time": run_time,
		"level": player.level if player != null else 1,
		"map_level": level,
		"kills": kills,
		"coins": coins,
		"final_wave_kills": final_wave_kills,
		"phase2_time": (total_phase2_elapsed + phase2_elapsed) if phase >= 2 else total_phase2_elapsed,
		"enemy_scale": enemy_scale,
		"slimes_killed": _run_slimes,
		"chests_opened": _run_chests,
		"weapons_owned": 1 + (weapons.owned.size() if weapons != null else 0),
	}
	stats["fish_earned"] = GameConfig.calc_fish_reward(stats)
	return stats


# ===========================================================================
# Extra weapons helpers
# ===========================================================================

func on_extra_weapon_added(id: String) -> void:
	var def: Dictionary = GameConfig.EXTRA_WEAPONS.get(id, {})
	if def.is_empty():
		return
	var ach_w = get_node_or_null("/root/Achievements")
	if ach_w != null:
		ach_w.check("weapons_owned_best", float(_current_weapons_owned()))
	var accent: Color = def.get("accent", Color("#ffd166"))
	_spawn_burst(player.global_position + Vector3(0.0, 1.0, 0.0), accent, 18, 4.6, 0.18, 0.5)
	if hud != null:
		hud.show_toast("НОВОЕ ОРУЖИЕ", String(def["title"]), String(def["desc"]), accent, 3.0)
		hud.refresh_weapon_badge()
	play_sfx("weapon_get", -1.0, 1.0)


func spawn_cone_fx(origin: Vector3, dir: Vector3, radius: float, angle_deg: float, color: Color, duration: float) -> void:
	if fx_root == null:
		return
	var key := "%.2f_%.1f" % [radius, angle_deg]
	if not _cone_mesh_cache.has(key):
		var steps := 14
		var verts := PackedVector3Array()
		var indices := PackedInt32Array()
		verts.append(Vector3.ZERO)
		var half := deg_to_rad(angle_deg * 0.5)
		for i in steps + 1:
			var a := -half + (2.0 * half) * float(i) / float(steps)
			verts.append(Vector3(sin(a) * radius, 0.0, cos(a) * radius))
		for i in steps:
			indices.append(0)
			indices.append(i + 2)
			indices.append(i + 1)
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_cone_mesh_cache[key] = mesh
	var instance := MeshInstance3D.new()
	instance.mesh = _cone_mesh_cache[key]
	instance.material_override = _get_fx_additive_material(color, 0.42)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = Vector3(origin.x, origin.y + 0.13, origin.z)
	instance.rotation.y = atan2(dir.x, dir.z)
	instance.scale = Vector3(0.35, 1.0, 0.35)
	fx_root.add_child(instance)
	var tw := instance.create_tween()
	tw.tween_property(instance, "scale", Vector3.ONE, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(instance.queue_free)


func spawn_ring_fx(origin: Vector3, radius: float, color: Color, duration: float, thickness: float = 0.15) -> void:
	if fx_root == null or fx_root.get_child_count() >= MAX_FX_CHILDREN + 10:
		return
	var key := "%.2f_%.2f" % [radius, thickness]
	if not _fx_ring_mesh_cache.has(key):
		var torus := TorusMesh.new()
		torus.inner_radius = maxf(0.05, radius - thickness)
		torus.outer_radius = radius
		torus.rings = 32
		torus.ring_segments = 6
		_fx_ring_mesh_cache[key] = torus
	var ring := MeshInstance3D.new()
	ring.mesh = _fx_ring_mesh_cache[key]
	ring.material_override = _get_fx_additive_material(color, 0.85)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(origin.x, origin.y + 0.09, origin.z)
	ring.scale = Vector3(0.15, 1.0, 0.15)
	fx_root.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3.ONE, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ring.queue_free)


func spawn_lightning_arc(from: Vector3, to: Vector3, color: Color, duration: float = 0.18) -> void:
	if fx_root == null:
		return
	if _lightning_mesh == null:
		_lightning_mesh = CylinderMesh.new()
		_lightning_mesh.top_radius = 0.028
		_lightning_mesh.bottom_radius = 0.045
		_lightning_mesh.height = 1.0
		_lightning_mesh.radial_segments = 5
		_lightning_mesh.rings = 1
	var material := _get_fx_additive_material(color, 0.95)
	var arc := Node3D.new()
	var points: Array = [from]
	var mid1 := from.lerp(to, 0.36) + Vector3(_rng.randf_range(-0.45, 0.45), _rng.randf_range(0.1, 0.45), _rng.randf_range(-0.45, 0.45))
	var mid2 := from.lerp(to, 0.68) + Vector3(_rng.randf_range(-0.45, 0.45), _rng.randf_range(-0.2, 0.35), _rng.randf_range(-0.45, 0.45))
	points.append(mid1)
	points.append(mid2)
	points.append(to)
	for i in 3:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var dir := b - a
		var length := dir.length()
		if length < 0.05:
			continue
		var seg := MeshInstance3D.new()
		seg.mesh = _lightning_mesh
		seg.material_override = material
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var q := Quaternion(Vector3.UP, dir / length)
		seg.transform = Transform3D(Basis(q) * Basis.from_scale(Vector3(1.0, length, 1.0)), (a + b) * 0.5)
		arc.add_child(seg)
	fx_root.add_child(arc)
	var timer := get_tree().create_timer(duration, true)
	timer.timeout.connect(_free_node_by_id.bind(arc.get_instance_id()))


## Frees a temporary FX node safely even if the scene was cleared first.
func _free_node_by_id(id: int) -> void:
	var node = instance_from_id(id)
	if node != null and is_instance_valid(node) and node is Node:
		node.queue_free()


func spawn_burst(pos: Vector3, color: Color, count: int = 8, speed: float = 3.0, life: float = 0.14, size: float = 0.3) -> void:
	_spawn_burst(pos, color, count, speed, life, size)


func spawn_snowball(start: Vector3, end: Vector3, damage: float, radius: float, slow: float, slow_time: float) -> void:
	var ball := SnowballProjectile.new()
	ball.name = "Snowball"
	add_child(ball)
	ball.setup(self, start, end, damage, radius, slow, slow_time)


func on_snowball_landed(pos: Vector3, damage: float, radius: float, slow: float, slow_time: float) -> void:
	var ground := Vector3(pos.x, Arena.height_at(pos.x, pos.z), pos.z)
	var targets: Array = get_enemies_in_range(ground, radius, false)
	for enemy in targets:
		var push_dir := Vector3(enemy.global_position.x - ground.x, 0.0, enemy.global_position.z - ground.z)
		push_dir = push_dir.normalized() if push_dir.length_squared() > 0.0001 else Vector3.FORWARD
		deal_weapon_hit(enemy, damage, push_dir, true, 0.35)
		if enemy.alive:
			enemy.apply_slow(slow, slow_time)
	spawn_ring_fx(ground, radius, Color("#bfeaff"), 0.3, 0.12)
	_spawn_burst(ground + Vector3(0.0, 0.4, 0.0), Color("#e8f8ff"), 12, 3.8, 0.16, 0.36)
	_spawn_burst(ground + Vector3(0.0, 0.3, 0.0), Color("#8fd8ff"), 7, 2.8, 0.13, 0.3)
	play_sfx("snowball_hit", -3.0, _rng.randf_range(0.95, 1.08))
	add_camera_shake(0.07, 0.12)


func spawn_egg_bomb(start: Vector3, end: Vector3, damage: float, radius: float, fuse: float, _throw_range: float = 6.5) -> void:
	var bomb := EggBomb.new()
	bomb.name = "EggBomb"
	add_child(bomb)
	bomb.setup(self, start, end, damage, radius, fuse)


func explode_bomb(pos: Vector3, damage: float, radius: float) -> void:
	var ground := Vector3(pos.x, Arena.height_at(pos.x, pos.z), pos.z)
	var targets: Array = get_enemies_in_range(ground, radius, false)
	for enemy in targets:
		var push_dir := Vector3(enemy.global_position.x - ground.x, 0.0, enemy.global_position.z - ground.z)
		push_dir = push_dir.normalized() if push_dir.length_squared() > 0.0001 else Vector3.FORWARD
		deal_weapon_hit(enemy, damage, push_dir, true, 1.6)
	spawn_ring_fx(ground, radius, Color("#ff9a3d"), 0.42, 0.2)
	spawn_ring_fx(ground, radius * 0.62, Color("#ffe27a"), 0.32, 0.12)
	_spawn_burst(ground + Vector3(0.0, 0.5, 0.0), Color("#ff8a3d"), 22, 7.0, 0.22, 0.5)
	_spawn_burst(ground + Vector3(0.0, 0.5, 0.0), Color("#ffe27a"), 12, 5.0, 0.16, 0.38)
	_spawn_burst(ground + Vector3(0.0, 0.9, 0.0), Color("#5b6573"), 12, 3.0, 0.24, 0.65)
	add_camera_shake(0.3, 0.3)
	play_sfx("bomb", 0.0, _rng.randf_range(0.94, 1.06))


# ===========================================================================
# Fire hazards
# ===========================================================================

func _get_fx_additive_material(color: Color, alpha: float) -> StandardMaterial3D:
	var key := "%s_%.2f" % [color.to_html(false), alpha]
	if not _fx_add_mat_cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(color.r, color.g, color.b, alpha)
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.2
		_fx_add_mat_cache[key] = mat
	return _fx_add_mat_cache[key]


func _ensure_hazard_assets() -> void:
	if _hazard_disc_mesh != null:
		return
	_hazard_disc_mesh = CylinderMesh.new()
	_hazard_disc_mesh.top_radius = 1.0
	_hazard_disc_mesh.bottom_radius = 1.0
	_hazard_disc_mesh.height = 0.06
	_hazard_disc_mesh.radial_segments = 18
	_hazard_disc_mesh.rings = 1

	_hazard_flame_mesh = CylinderMesh.new()
	_hazard_flame_mesh.top_radius = 0.0
	_hazard_flame_mesh.bottom_radius = 0.19
	_hazard_flame_mesh.height = 0.5
	_hazard_flame_mesh.radial_segments = 6
	_hazard_flame_mesh.rings = 1

	_hazard_disc_mat = StandardMaterial3D.new()
	_hazard_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hazard_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hazard_disc_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_hazard_disc_mat.albedo_color = Color(1.0, 0.36, 0.10, 0.62)
	_hazard_disc_mat.emission_enabled = true
	_hazard_disc_mat.emission = Color("#ff5a1f")
	_hazard_disc_mat.emission_energy_multiplier = 1.5

	_hazard_flame_mat = StandardMaterial3D.new()
	_hazard_flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hazard_flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hazard_flame_mat.albedo_color = Color(1.0, 0.68, 0.22, 0.82)
	_hazard_flame_mat.emission_enabled = true
	_hazard_flame_mat.emission = Color("#ff9a2e")
	_hazard_flame_mat.emission_energy_multiplier = 1.7


func spawn_fire_hazard(pos: Vector3, damage: float) -> void:
	if hazards.size() >= MAX_FIRE_HAZARDS or hazard_root == null:
		return
	_ensure_hazard_assets()
	var radius := GameConfig.FIRE_TRAIL_RADIUS
	var node := Node3D.new()
	node.name = "FireTrail"
	node.position = Vector3(pos.x + _rng.randf_range(-0.12, 0.12), Arena.height_at(pos.x, pos.z), pos.z + _rng.randf_range(-0.12, 0.12))
	hazard_root.add_child(node)

	var disc := MeshInstance3D.new()
	disc.mesh = _hazard_disc_mesh
	disc.material_override = _hazard_disc_mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position = Vector3(0.0, 0.04, 0.0)
	disc.scale = Vector3(radius * 1.14, 1.0, radius * 1.14)
	node.add_child(disc)

	var flames: Array = []
	for j in 3:
		var a := TAU * float(j) / 3.0 + _rng.randf_range(0.0, 0.8)
		var flame := MeshInstance3D.new()
		flame.mesh = _hazard_flame_mesh
		flame.material_override = _hazard_flame_mat
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position = Vector3(cos(a) * radius * 0.5, 0.22, sin(a) * radius * 0.5)
		flame.scale = Vector3.ONE * (0.8 + 0.22 * float(j))
		node.add_child(flame)
		flames.append(flame)

	hazards.append({
		"node": node, "radius": radius, "age": 0.0, "life": GameConfig.FIRE_TRAIL_LIFE,
		"tick": 0.12, "damage": damage, "flames": flames,
	})


func _update_hazards(delta: float) -> void:
	if hazards.is_empty():
		return
	for i in range(hazards.size() - 1, -1, -1):
		var h: Dictionary = hazards[i]
		var node = h.get("node")
		if node == null or not is_instance_valid(node):
			hazards.remove_at(i)
			continue
		var age := float(h["age"]) + delta
		h["age"] = age
		var life := float(h["life"])
		var grow := clampf(age / 0.22, 0.0, 1.0)
		var fade := clampf((life - age) / 0.55, 0.0, 1.0)
		node.scale = Vector3.ONE * (0.55 + 0.45 * grow) * (0.7 + 0.3 * fade)
		var flames: Array = h["flames"]
		for j in flames.size():
			var flame = flames[j]
			if flame != null and is_instance_valid(flame):
				flame.scale = Vector3(1.0, 0.8 + 0.4 * sin(age * 13.0 + float(j) * 2.1), 1.0) * (0.85 + 0.18 * float(j))
				flame.rotation.y += delta * 2.6
		h["tick"] = float(h["tick"]) - delta
		if float(h["tick"]) <= 0.0 and player != null and not player.is_dead:
			h["tick"] = 0.25
			var dx: float = player.global_position.x - node.global_position.x
			var dz: float = player.global_position.z - node.global_position.z
			var reach := float(h["radius"]) + 0.28
			if dx * dx + dz * dz <= reach * reach and absf(player.global_position.y - node.global_position.y) < 1.2:
				damage_player(float(h["damage"]), null)
				if state != State.PLAYING:
					return
		if age >= life:
			node.queue_free()
			hazards.remove_at(i)


# ===========================================================================
# Run coins, E-key interaction, merchant shop
# ===========================================================================

## Coins exist only in the current run and are never saved. Kills add coins
## straight to the hero; no pickups drop on the floor.
func add_coins(amount: int, _world_pos: Vector3 = Vector3.INF) -> void:
	if amount <= 0:
		return
	coins += amount
	# The "+$N" popup is shown next to the hero (see _update_pickup_popups).
	_coin_popup_pending += amount
	var ach_balance = get_node_or_null("/root/Achievements")
	if ach_balance != null:
		var meta_b = get_node_or_null("/root/Meta")
		var best_balance: float = float(coins)
		if meta_b != null:
			best_balance = maxf(best_balance, float(meta_b.fish))
		ach_balance.check("max_balance", best_balance)


## Shows the E hint for the nearest chest or merchant and handles the E key.
func _update_interactables() -> void:
	if player == null or player.is_dead or hud == null:
		return
	var best_kind := ""
	var best_obj = null
	var best_dist := 1.0e9
	var ppos: Vector3 = player.global_position
	var auto_chest = null
	for c in chests:
		if c == null or not is_instance_valid(c) or bool(c.opened):
			continue
		var d := Vector2(c.global_position.x - ppos.x, c.global_position.z - ppos.z).length()
		if bool(c.get("auto_open")):
			# Chests dropped by mobs open by simply stepping on them.
			if d <= GameConfig.CHEST_PICKUP_RADIUS + 0.5:
				auto_chest = c
			continue
		if d <= GameConfig.CHEST_PICKUP_RADIUS + 2.0 and d < best_dist:
			best_dist = d
			best_kind = "chest"
			best_obj = c
	if auto_chest != null:
		hud.set_interact_prompt("")
		auto_chest.open()
		return
	for t in totems:
		if t == null or not is_instance_valid(t) or t.is_used():
			continue
		var dt := Vector2(t.global_position.x - ppos.x, t.global_position.z - ppos.z).length()
		if dt <= SwarmTotem.USE_RADIUS and dt < best_dist:
			best_dist = dt
			best_kind = "totem"
			best_obj = t
	for j in jars:
		if j == null or not is_instance_valid(j) or bool(j.get("used")):
			continue
		var dj := Vector2(j.global_position.x - ppos.x, j.global_position.z - ppos.z).length()
		if dj <= GameConfig.JAR_USE_RADIUS and dj < best_dist and absf(j.global_position.y - ppos.y) <= 1.8:
			best_dist = dj
			best_kind = "jar"
			best_obj = j
	for mw in microwaves:
		if mw == null or not is_instance_valid(mw) or mw.is_broken():
			continue
		var dw := Vector2(mw.global_position.x - ppos.x, mw.global_position.z - ppos.z).length()
		if dw <= GameConfig.MICROWAVE_RADIUS and dw < best_dist:
			best_dist = dw
			best_kind = "microwave"
			best_obj = mw
	for m in merchants:
		if m == null or not is_instance_valid(m):
			continue
		var dm := Vector2(m.global_position.x - ppos.x, m.global_position.z - ppos.z).length()
		if dm <= GameConfig.COIN_SELLER_RADIUS and dm < best_dist:
			best_dist = dm
			best_kind = "merchant"
			best_obj = m
	# Portals: walk up to them and press E to use them.
	if level_portal != null and is_instance_valid(level_portal):
		var dp := Vector2(level_portal.position.x - ppos.x, level_portal.position.z - ppos.z).length()
		if dp <= 3.2 and dp < best_dist:
			best_dist = dp
			best_kind = "level_portal"
			best_obj = level_portal
	if exit_portal != null and is_instance_valid(exit_portal):
		var de := Vector2(exit_portal.position.x - ppos.x, exit_portal.position.z - ppos.z).length()
		if de <= 3.2 and de < best_dist:
			best_dist = de
			best_kind = "exit_portal"
			best_obj = exit_portal
	if best_obj == null:
		hud.set_interact_prompt("")
		return
	if best_kind == "level_portal":
		var next_lv: int = clampi(level + 1, 1, GameConfig.LEVEL_COUNT)
		hud.set_interact_prompt("E — войти в портал: уровень %d" % next_lv, true)
		if Input.is_action_just_pressed("interact"):
			_go_to_next_level()
	elif best_kind == "exit_portal":
		hud.set_interact_prompt("E — уйти в золотой портал и завершить забег", true)
		if Input.is_action_just_pressed("interact"):
			_on_victory()
	elif best_kind == "chest":
		if bool(best_obj.get("free")):
			hud.set_interact_prompt("E — открыть ледяной сундук  •  бесплатно", true)
		else:
			var cost := GameConfig.coin_chest_cost(_run_chests)
			if coins >= cost:
				hud.set_interact_prompt("E — открыть сундук  •  %d монет" % cost, true)
			else:
				hud.set_interact_prompt("Сундук: нужно %d монет (есть %d)" % [cost, coins], false)
		if Input.is_action_just_pressed("interact"):
			_interact_chest(best_obj)
	elif best_kind == "totem":
		hud.set_interact_prompt("E — тотем натиска  •  врагов +1 в секунду", true)
		if Input.is_action_just_pressed("interact"):
			_interact_totem(best_obj)
	elif best_kind == "jar":
		hud.set_interact_prompt("E — разбить кувшин  •  внутри золото или опыт", true)
		if Input.is_action_just_pressed("interact"):
			_interact_jar(best_obj)
	elif best_kind == "microwave":
		var mw_offer := String(best_obj.offer_id) if best_obj != null and is_instance_valid(best_obj) else microwave_offer
		var mw_left := int(best_obj.exchanges_left) if best_obj != null and is_instance_valid(best_obj) else microwave_exchanges_left
		var mw_title: String = String(GameConfig.PASSIVE_ITEMS.get(mw_offer, {}).get("title", "?"))
		hud.set_interact_prompt("E — микроволновка: обменять предмет на «%s»  •  обменов: %d" % [mw_title, mw_left], true)
		if Input.is_action_just_pressed("interact"):
			_open_microwave(best_obj)
	else:
		hud.set_interact_prompt("E — лавка торговца  •  предметы за монеты", true)
		if Input.is_action_just_pressed("interact"):
			_open_merchant(best_obj)


## Small clay jug: press E to break it and get a little gold or a little XP.
func _interact_jar(jar) -> void:
	if state != State.PLAYING or jar == null or not is_instance_valid(jar) or player == null or player.is_dead:
		return
	var jpos: Vector3 = jar.global_position
	if not jar.use():
		return
	jars.erase(jar)
	_remove_jar_collider(jpos)
	if hud != null:
		hud.set_interact_prompt("")
	if _rng.randf() < 0.5:
		var amount: int = _rng.randi_range(GameConfig.JAR_COIN_MIN, GameConfig.JAR_COIN_MAX)
		add_coins(amount, jpos)
		_spawn_burst(jpos + Vector3(0.0, 0.35, 0.0), Color("#ffd166"), 16, 3.4, 0.18, 0.48)
		spawn_ring_fx(jpos + Vector3(0.0, 0.06, 0.0), 0.95, Color("#ffd166"), 0.35, 0.12)
		_spawn_damage_number(jpos + Vector3(0.0, 0.95, 0.0), "+%d монет" % amount, Color("#ffd166"), 34, true)
		play_sfx("coin", -3.0, 1.05)
	else:
		var xp_amount: int = _rng.randi_range(GameConfig.JAR_XP_MIN, GameConfig.JAR_XP_MAX)
		_spawn_burst(jpos + Vector3(0.0, 0.35, 0.0), Color("#8fe6ff"), 16, 3.4, 0.18, 0.48)
		spawn_ring_fx(jpos + Vector3(0.0, 0.06, 0.0), 0.95, Color("#8fe6ff"), 0.35, 0.12)
		_spawn_damage_number(jpos + Vector3(0.0, 0.95, 0.0), "+%d опыта" % xp_amount, Color("#8fe6ff"), 34, true)
		play_sfx("xp", -4.0, 1.05)
		_grant_jar_xp(xp_amount)


func _grant_jar_xp(amount: int) -> void:
	if player == null or player.is_dead or amount <= 0:
		return
	_xp_popup_pending += maxi(1, int(round(float(amount) * player.xp_mult * player.weather_xp_mult)))
	var gained: int = player.add_xp(amount)
	_run_xp += amount
	var ach_xp = get_node_or_null("/root/Achievements")
	if ach_xp != null:
		ach_xp.check("xp_run_best", float(_run_xp))
		if gained > 0:
			ach_xp.check("level_best", float(player.level))
	if gained > 0:
		pending_level_ups += gained
		_on_level_up_heal(gained)
		_open_level_up()


func _remove_jar_collider(pos: Vector3) -> void:
	for i in range(Arena.colliders.size() - 1, -1, -1):
		var c: Vector3 = Arena.colliders[i]
		if absf(c.x - pos.x) < 0.01 and absf(c.y - pos.z) < 0.01 and absf(c.z - GameConfig.JAR_COLLIDER_RADIUS) < 0.01:
			Arena.colliders.remove_at(i)
			break
	Arena._rebuild_collider_grid()


func _clear_jars() -> void:
	jars.clear()
	if jar_root != null:
		for child in jar_root.get_children():
			if is_instance_valid(child):
				child.queue_free()


## True when (x, z) is a flat spot clear of cliffs, ice, walls, other
## interactables and the other jugs.
func _jar_spot_ok(x: float, z: float, min_spacing: float) -> bool:
	var lim: float = Arena.half - 3.2
	if absf(x) > lim or absf(z) > lim:
		return false
	if Arena.theme_id >= 4:
		# Boss lair: keep the central pool and the boss spawn point clear.
		if Vector2(x, z).length() < 12.5:
			return false
		if Vector2(x, z + 28.0).length() < 4.2:
			return false
	else:
		# Keep the central rink and portal clear, and never stand on ice.
		if Vector2(x, z).length() < 7.5:
			return false
		if Arena.is_ice(x, z):
			return false
	var h: float = Arena.height_at(x, z)
	for i in 8:
		var a := TAU * float(i) / 8.0
		if absf(Arena.height_at(x + cos(a) * 0.85, z + sin(a) * 0.85) - h) > 0.05:
			return false
	if Arena.hit_obstacle(x, z, 0.95):
		return false
	for arr in [towers, totems, altars, merchants, microwaves, chests]:
		for o in arr:
			if o == null or not is_instance_valid(o):
				continue
			var op: Vector3 = o.global_position
			var dx := x - op.x
			var dz := z - op.z
			if dx * dx + dz * dz < 2.6 * 2.6:
				return false
	for j in jars:
		if j == null or not is_instance_valid(j):
			continue
		var jp: Vector3 = j.global_position
		var jdx := x - jp.x
		var jdz := z - jp.z
		if jdx * jdx + jdz * jdz < min_spacing * min_spacing:
			return false
	for portal in [level_portal, exit_portal]:
		if portal != null and is_instance_valid(portal):
			var pp: Vector3 = portal.position
			if Vector2(x - pp.x, z - pp.z).length() < 5.0:
				return false
	if player != null and is_instance_valid(player):
		if Vector2(x - player.global_position.x, z - player.global_position.z).length() < 3.0:
			return false
	return true


func _add_jar(x: float, z: float) -> void:
	var jar := LootJar.new()
	jar.name = "LootJar_%d" % (jars.size() + 1)
	jar.position = Vector3(x, Arena.height_at(x, z), z)
	jar_root.add_child(jar)
	jar.setup(self)
	jars.append(jar)
	Arena.colliders.append(Vector3(x, z, GameConfig.JAR_COLLIDER_RADIUS))


## A random candidate point for one zone of the map. `group` selects a corner,
## a side, a hill, a basin or a quadrant so that every part gets its own jugs.
func _jar_zone_spot(zone: String, group: int) -> Vector2:
	var lim: float = Arena.half - 3.2
	var ts: float = Arena.terrace_start
	match zone:
		"corner":
			var sx := -1.0 if group < 2 else 1.0
			var sz := -1.0 if group % 2 == 0 else 1.0
			if Arena.theme_id >= 4:
				return Vector2(sx * _rng.randf_range(45.05, lim - 0.2), sz * _rng.randf_range(45.05, lim - 0.2))
			return Vector2(sx * _rng.randf_range(ts + 4.0, lim), sz * _rng.randf_range(ts + 4.0, lim))
		"terrace":
			var side := -1.0 if group % 2 == 0 else 1.0
			var along_lim: float = ts - (4.5 if Arena.theme_id >= 4 else 6.0)
			var outer: float = _rng.randf_range(ts + (1.8 if Arena.theme_id >= 4 else 4.0), lim)
			var along: float = _rng.randf_range(-along_lim, along_lim)
			if group < 2:
				return Vector2(side * outer, along)
			return Vector2(along, side * outer)
		"hill":
			if group < 0 or group >= Arena.hills.size():
				return Vector2(99999.0, 99999.0)
			var f: Dictionary = Arena.hills[group]
			var hx: float = float(f["hx"])
			var hz: float = float(f["hz"])
			return Vector2(float(f["x"]) + _rng.randf_range(-hx + 1.7, hx - 1.7), float(f["z"]) + _rng.randf_range(-hz + 1.7, hz - 1.7))
		"basin":
			if group < 0 or group >= Arena.basins.size():
				return Vector2(99999.0, 99999.0)
			var b: Dictionary = Arena.basins[group]
			var a := _rng.randf_range(0.0, TAU)
			var r := _rng.randf_range(25.0, 31.0)
			return Vector2(float(b["x"]) + cos(a) * r, float(b["z"]) + sin(a) * r)
		"lowland":
			var sx := -1.0 if group < 2 else 1.0
			var sz := -1.0 if group % 2 == 0 else 1.0
			if Arena.theme_id >= 4:
				return Vector2(sx * _rng.randf_range(5.0, Arena.low - 2.0), sz * _rng.randf_range(5.0, Arena.low - 2.0))
			return Vector2(sx * _rng.randf_range(9.0, Arena.low - 6.0), sz * _rng.randf_range(9.0, Arena.low - 6.0))
	return Vector2(99999.0, 99999.0)


## Places up to `quota` jugs in one zone, spread evenly over the `groups`
## (corners, sides, hills, basins or quadrants).
func _spawn_jar_zone(zone: String, quota: int, min_spacing: float, max_per_group: int, groups: int) -> int:
	if quota <= 0 or groups <= 0:
		return 0
	var placed := 0
	var group_placed: Array = []
	for g in groups:
		group_placed.append(0)
	var attempts := 0
	while placed < quota and attempts < 9000:
		attempts += 1
		var min_c := 999999
		for c in group_placed:
			if int(c) < min_c:
				min_c = int(c)
		if max_per_group > 0 and min_c >= max_per_group:
			break
		var open: Array = []
		for g in range(groups):
			if int(group_placed[g]) == min_c:
				open.append(g)
		var g: int = int(open[_rng.randi_range(0, open.size() - 1)])
		var spot := _jar_zone_spot(zone, g)
		if spot.x > 9000.0:
			continue
		if zone == "lowland" and Arena.height_at(spot.x, spot.y) > 0.6:
			continue
		if not _jar_spot_ok(spot.x, spot.y, min_spacing):
			continue
		_add_jar(spot.x, spot.y)
		group_placed[g] = int(group_placed[g]) + 1
		placed += 1
	return placed


## Scatters JAR_COUNT small jugs over the whole level: every hill, basin, side
## terrace and corner plateau gets its own, and the lowland is filled evenly
## across all four quadrants.
func _spawn_jars() -> void:
	if jar_root == null:
		return
	_clear_jars()
	var target: int = GameConfig.JAR_COUNT
	var boss: bool = Arena.theme_id >= 4
	var min_spacing: float = 4.2 if boss else 7.0
	var lim: float = Arena.half - 4.0
	if boss:
		_spawn_jar_zone("corner", 4, min_spacing, 1, 4)
		_spawn_jar_zone("terrace", 12, min_spacing, 3, 4)
		_spawn_jar_zone("lowland", target - jars.size(), min_spacing, 0, 4)
	else:
		_spawn_jar_zone("hill", 12, min_spacing, 1, maxi(1, Arena.hills.size()))
		_spawn_jar_zone("corner", 4, min_spacing, 1, 4)
		_spawn_jar_zone("terrace", 8, min_spacing, 2, 4)
		_spawn_jar_zone("basin", 4, min_spacing, 1, 4)
		_spawn_jar_zone("lowland", target - jars.size(), min_spacing, 0, 4)
	# Safety net: if a zone was too crowded, fill the rest anywhere on the map.
	var attempts := 0
	while jars.size() < target and attempts < 6000:
		attempts += 1
		var x := _rng.randf_range(-lim, lim)
		var z := _rng.randf_range(-lim, lim)
		if not _jar_spot_ok(x, z, min_spacing):
			continue
		_add_jar(x, z)
	if jars.size() < target:
		# Deterministic grid fallback over the whole map if random luck ran out.
		var step: float = 2.0 if boss else 4.0
		var cells := int(lim / step)
		for relax in [1.0, 0.65, 0.0]:
			var spacing: float = min_spacing * float(relax)
			var gi := -cells
			while gi <= cells and jars.size() < target:
				var gj := -cells
				while gj <= cells and jars.size() < target:
					var gx := float(gi) * step + step * 0.37
					var gz := float(gj) * step + step * 0.23
					if _jar_spot_ok(gx, gz, spacing):
						_add_jar(gx, gz)
					gj += 1
				gi += 1
			if jars.size() >= target:
				break
	Arena._rebuild_collider_grid()


func _interact_chest(chest) -> void:
	if state != State.PLAYING or chest == null or not is_instance_valid(chest) or bool(chest.opened):
		return
	var is_free: bool = bool(chest.get("free"))
	if not is_free:
		var cost := GameConfig.coin_chest_cost(_run_chests)
		if coins < cost:
			play_sfx("deny", -3.0, 1.0)
			if hud != null:
				hud.show_toast("СУНДУК ЗАКРЫТ", "Не хватает монет", "Нужно %d, у тебя %d. Монеты капают сразу с каждого врага." % [cost, coins], Color("#ff8a8a"), 2.2)
			return
		coins -= cost
	if hud != null:
		hud.set_interact_prompt("")
	chest.open()


func _spawn_merchants() -> void:
	for _i in GameConfig.MERCHANT_COUNT:
		if merchants.size() >= GameConfig.MERCHANT_COUNT:
			break
		_spawn_merchant()


func _spawn_merchant() -> void:
	if merchant_root == null:
		return
	if merchants.size() >= GameConfig.MERCHANT_COUNT:
		return
	var pos := _merchant_spawn_position()
	var merchant := Merchant.new()
	merchant.name = "Merchant"
	merchant_root.add_child(merchant)
	merchant.position = Vector3(pos.x, Arena.height_at(pos.x, pos.z), pos.z)
	merchant.setup(self, _roll_merchant_offers())
	merchants.append(merchant)


func _merchant_spawn_position() -> Vector3:
	var spot := _find_interact_spot(1.8, 11.0, 10000.0, 5.0, 18.0)
	return Vector3(spot.x, 0.0, spot.y)


## Three different unlocked passive items; the price depends on rarity.
func _roll_merchant_offers() -> Array:
	var meta = get_node_or_null("/root/Meta")
	var pool: Array = []
	if meta != null:
		pool = meta.enabled_item_ids()
	else:
		pool = GameConfig.default_unlocked_items()
	var offers: Array = []
	var picked: Array = []
	for _i in GameConfig.COIN_MERCHANT_OFFERS:
		var remaining: Array = []
		for id in pool:
			if not picked.has(String(id)):
				remaining.append(String(id))
		if remaining.is_empty():
			break
		var counts: Dictionary = player.item_counts if player != null else {}
		var id := GameConfig.pick_weighted_item(remaining, _rng.randf(), [], counts)
		if id == "":
			break
		picked.append(id)
		offers.append({"type": "item", "id": id, "price": GameConfig.coin_item_price(id), "sold": false})
	return offers


func _open_merchant(merchant) -> void:
	if state != State.PLAYING or merchant == null or not is_instance_valid(merchant) or player == null:
		return
	merchant_open = merchant
	state = State.MERCHANT
	get_tree().paused = true
	if hud != null:
		hud.set_interact_prompt("")
		_refresh_merchant_previews(merchant.offers)
		hud.show_merchant(merchant.offers, coins, player.item_counts)
	play_sfx("ui_confirm", -4.0, 1.05)


func _on_merchant_purchase(index: int) -> void:
	if state != State.MERCHANT or merchant_open == null or not is_instance_valid(merchant_open) or player == null:
		return
	var offers: Array = merchant_open.offers
	if index < 0 or index >= offers.size():
		return
	var offer: Dictionary = offers[index]
	if bool(offer.get("sold", false)):
		play_sfx("deny", -4.0, 1.0)
		return
	var price := int(offer.get("price", 0))
	if coins < price:
		play_sfx("deny", -4.0, 1.0)
		if hud != null:
			hud.set_merchant_status("Не хватает монет: нужно %d, есть %d" % [price, coins], false)
		return
	coins -= price
	offer["sold"] = true
	var item_id := String(offer["id"])
	var def: Dictionary = GameConfig.find_item(item_id)
	var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
	player.apply_passive(item_id)
	var ach_buy = get_node_or_null("/root/Achievements")
	if ach_buy != null:
		ach_buy.add("purchases_total", 1.0)
		var meta_buy = get_node_or_null("/root/Meta")
		var balance_now: float = float(coins)
		if meta_buy != null:
			balance_now = maxf(balance_now, float(meta_buy.fish))
		ach_buy.check("max_balance", balance_now)
	if hud != null:
		hud.add_item_to_tray(item_id, String(def.get("icon", "damage")), def.get("accent", rarity["color"]), rarity["color"])
		_refresh_merchant_previews(offers)
		hud.show_merchant_offers(offers, coins, player.item_counts)
		hud.set_merchant_status("Куплено: %s" % String(def.get("title", "")), true)
	play_sfx("item", -2.0, 1.0)


func _on_merchant_closed() -> void:
	if state != State.MERCHANT:
		return
	if microwave_open != null:
		_close_microwave()
		return
	state = State.PLAYING
	merchant_open = null
	get_tree().paused = false
	if hud != null:
		hud.hide_merchant()
	play_sfx("ui_click", -4.0, 1.05)


## Random passive item the microwave gives away in this run.
func _roll_microwave_offer() -> String:
	var meta = get_node_or_null("/root/Meta")
	var pool: Array = []
	if meta != null:
		pool = meta.enabled_item_ids()
	if pool.is_empty():
		pool = GameConfig.default_unlocked_items()
	if pool.is_empty():
		return ""
	return String(GameConfig.pick_weighted_item(pool, _rng.randf(), [], {}))


func _spawn_microwaves() -> void:
	for _i in GameConfig.MICROWAVE_COUNT:
		if microwaves.size() >= GameConfig.MICROWAVE_COUNT:
			break
		_spawn_microwave()


func _spawn_microwave() -> void:
	if microwave_root == null or microwave_offer == "" or player == null:
		return
	if microwaves.size() >= GameConfig.MICROWAVE_COUNT:
		return
	# Each microwave spawns in its own random spot, not tied to the merchant.
	var spot := _find_interact_spot(2.0, 11.0, 10000.0, 5.0, 16.0)
	var mx: float = spot.x
	var mz: float = spot.y
	var mw := Microwave.new()
	mw.name = "Microwave"
	microwave_root.add_child(mw)
	mw.position = Vector3(mx, Arena.height_at(mx, mz), mz)
	mw.setup(self, microwave_offer, GameConfig.MICROWAVE_EXCHANGES)
	microwaves.append(mw)


func _all_microwaves_broken() -> bool:
	if microwaves.is_empty():
		return microwave_broken
	for mw in microwaves:
		if mw != null and is_instance_valid(mw) and not bool(mw.broken):
			return false
	return true


## Passive items of the hero, in the shop order.
func microwave_item_list() -> Array:
	var list: Array = []
	if player == null:
		return list
	for id in GameConfig.ITEM_ORDER:
		if int(player.item_counts.get(id, 0)) > 0:
			list.append(String(id))
	return list


func _open_microwave(mw) -> void:
	if state != State.PLAYING or mw == null or not is_instance_valid(mw) or player == null:
		return
	if bool(mw.broken) or int(mw.exchanges_left) <= 0:
		return
	var offer := String(mw.offer_id)
	if offer == "":
		return
	microwave_offer = offer
	microwave_exchanges_left = int(mw.exchanges_left)
	microwave_open = mw
	state = State.MERCHANT
	get_tree().paused = true
	if hud != null:
		hud.set_interact_prompt("")
		hud.show_microwave(offer, microwave_item_list(), player.item_counts, int(mw.exchanges_left))
	play_sfx("ui_confirm", -4.0, 1.05)


func _on_microwave_exchange(index: int) -> void:
	if state != State.MERCHANT or microwave_open == null or not is_instance_valid(microwave_open) or player == null:
		return
	var mw = microwave_open
	var offer := String(mw.offer_id)
	if offer == "" or bool(mw.broken) or int(mw.exchanges_left) <= 0:
		return
	var list := microwave_item_list()
	if index < 0 or index >= list.size():
		return
	var given := String(list[index])
	# Cannot trade an item for itself (the offer must differ).
	if given == offer:
		return
	var given_def: Dictionary = GameConfig.find_item(given)
	if not player.remove_passive(given):
		return
	if hud != null:
		hud.remove_item_from_tray(given)
	mw.exchanges_left = maxi(0, int(mw.exchanges_left) - 1)
	microwave_exchanges_left = int(mw.exchanges_left)
	_grant_chest_reward({"id": offer}, false, "МИКРОВОЛОЧКА")
	mw.set_state(offer, int(mw.exchanges_left))
	if int(mw.exchanges_left) <= 0:
		_break_microwave(mw)
		_close_microwave(true)
		if hud != null:
			hud.show_toast("МИКРОВОЛОЧКА", "Сломалась", "Обмены закончились. Эта микроволновка больше не работает.", Color("#ff8a3d"), 2.8)
		return
	if hud != null:
		var got_title: String = String(GameConfig.PASSIVE_ITEMS.get(offer, {}).get("title", ""))
		hud.show_microwave(offer, microwave_item_list(), player.item_counts, int(mw.exchanges_left))
		hud.set_merchant_status("Отдано: %s  →  получено: %s" % [String(given_def.get("title", "")), got_title], true)


func _break_microwave(mw = null) -> void:
	if mw != null and is_instance_valid(mw):
		mw.set_broken(true)
		mw.exchanges_left = 0
	else:
		for other in microwaves:
			if other != null and is_instance_valid(other):
				other.set_broken(true)
				other.exchanges_left = 0
	microwave_broken = _all_microwaves_broken()


func _close_microwave(from_inside: bool = false) -> void:
	if state != State.MERCHANT:
		return
	state = State.PLAYING
	microwave_open = null
	get_tree().paused = false
	if hud != null:
		hud.hide_merchant()
	if not from_inside:
		play_sfx("ui_click", -4.0, 1.05)


# ===========================================================================
# Stat sheet helpers and "was -> will be" previews for upgrade cards
# ===========================================================================

## True while the game shows a paused screen (pause, chest, level-up, shop).
func is_paused_screen() -> bool:
	return state == State.PAUSED or state == State.LEVEL_UP or state == State.CHEST_CHOICE or state == State.MERCHANT


func _stat_value(key: String) -> float:
	if player == null:
		return 0.0
	match key:
		"max_hp":
			return player.max_hp
		"regen":
			return player.regen * player.regen_mult
		"armor":
			return player.armor
		"move_speed":
			return player.move_speed
		"max_stamina":
			return player.max_stamina
		"roll_cost":
			return player.roll_stamina_cost
		"roll_cooldown":
			return player.roll_cooldown
		"levelup_heal":
			return player.levelup_heal
		"luck":
			return player.luck
		"pickup":
			return player.pickup_radius
		"xp_mult":
			return player.xp_mult
		"crit":
			return player.crit_chance
		"pierce_chance":
			return player.pierce_chance
		"damage":
			return player.get_current_damage()
		"attack_speed":
			return player.get_current_fire_rate()
		"projectiles":
			return float(1 + player.extra_projectiles)
		"pierce":
			return float(player.pierce)
		"range":
			return GameConfig.WEAPON_RANGE * player.weapon_range_mult
		"projectile_speed":
			return GameConfig.PROJECTILE_SPEED * player.projectile_speed_mult
		"coin_mult":
			return player.coin_gain_mult
		"dodge":
			return player.dodge_chance
		"kill_heal":
			return player.kill_heal
		"ability_rate":
			return 1.0 + player.ability_rate
		"ability_damage":
			return 1.0 + player.ability_damage
		"slow_power":
			return player.slow_on_hit
		"stamina_regen":
			return player.stamina_regen_mult
		"roll_iframes":
			return player.roll_iframes
		"thorns":
			return player.thorns
		"elite_damage":
			return player.elite_damage
		"death_bomb":
			return player.death_bomb
		"revive":
			return float(player.revive_charges)
		"heal_bonus":
			return player.heal_bonus
		"lifesteal":
			return player.lifesteal
		"thorns_freeze":
			return player.thorns_freeze
		"bounce_enemy":
			return float(player.bounce_enemy)
		"bounce_wall":
			return float(player.bounce_wall)
		"shield":
			return player.shield_max
		"shield_regen":
			return player.shield_regen
		"shield_base":
			return player.shield_base
		"extra_jumps":
			return float(player.extra_jumps)
	return 0.0


func _stat_label(key: String) -> String:
	match key:
		"max_hp":
			return "Макс. HP"
		"regen":
			return "Реген ХП"
		"armor":
			return "Броня"
		"move_speed":
			return "Скорость передвижения"
		"max_stamina":
			return "Выносливость"
		"roll_cost":
			return "Цена переката"
		"roll_cooldown":
			return "Откат переката"
		"levelup_heal":
			return "Лечение за уровень"
		"luck":
			return "Удача"
		"pickup":
			return "Радиус подбора"
		"xp_mult":
			return "Увеличение опыта"
		"crit":
			return "Шанс крита"
		"pierce_chance":
			return "Шанс пробития"
		"damage":
			return "Урон Рыбомёта"
		"attack_speed":
			return "Скорость атаки"
		"projectiles":
			return "Количество снарядов"
		"pierce":
			return "Пробитие"
		"range":
			return "Дальность"
		"projectile_speed":
			return "Скорость снаряда"
		"coin_mult":
			return "Монеты с врагов"
		"dodge":
			return "Уклонение"
		"kill_heal":
			return "Лечение за убийство"
		"ability_rate":
			return "Скорость способностей"
		"ability_damage":
			return "Урон способностей"
		"slow_power":
			return "Замедление ударов"
		"stamina_regen":
			return "Восстановление выносливости"
		"roll_iframes":
			return "Неуязвимость переката"
		"thorns":
			return "Шипы"
		"elite_damage":
			return "Урон по элитам"
		"death_bomb":
			return "Взрыв при убийстве"
		"revive":
			return "Второй шанс"
		"heal_bonus":
			return "Бонус к лечению"
		"lifesteal":
			return "Похищение HP"
		"thorns_freeze":
			return "Шипы-мороз"
		"bounce_enemy":
			return "Рикошет от врагов"
		"bounce_wall":
			return "Рикошет от стен"
		"shield":
			return "Щит"
		"shield_regen":
			return "Регенерация щита"
		"extra_jumps":
			return "Прыжки в воздухе"
	return key


func _stat_format(key: String, value: float) -> String:
	match key:
		"max_hp", "armor", "max_stamina", "roll_cost":
			return "%d" % int(round(value))
		"regen":
			return "%.2f HP/с" % value
		"move_speed":
			return "%.2f м/с" % value
		"roll_cooldown":
			return "%.2f с" % value
		"levelup_heal":
			return "%d HP" % int(round(value))
		"luck", "crit", "pierce_chance":
			return "%d%%" % int(round(value * 100.0))
		"pickup", "range":
			return "%.1f м" % value
		"xp_mult":
			return "×%.2f" % value
		"damage":
			return "%.1f" % value
		"attack_speed":
			return "%.2f выстр/с" % value
		"projectiles", "pierce":
			return "%d" % int(round(value))
		"projectile_speed":
			return "%.1f м/с" % value
		"coin_mult", "ability_rate", "ability_damage", "stamina_regen":
			return "×%.2f" % value
		"dodge", "slow_power", "elite_damage", "heal_bonus":
			return "%d%%" % int(round(value * 100.0))
		"kill_heal":
			return "%.1f HP" % value
		"roll_iframes":
			return "%.2f с" % value
		"thorns", "revive":
			return "%d" % int(round(value))
		"death_bomb":
			return "%d урона" % int(round(value))
		"lifesteal":
			return "%d%%" % int(round(value * 100.0))
		"thorns_freeze":
			return "%d урона" % int(round(value))
		"bounce_enemy", "bounce_wall":
			return "%d" % int(round(value))
		"shield":
			return "%d" % int(round(value))
		"shield_regen":
			return "%.1f /с" % value
		"extra_jumps":
			return "%d" % int(round(value))
	return str(value)


func _delta_row(key: String, new_value: float, label_override: String = "") -> Dictionary:
	var label := label_override if label_override != "" else _stat_label(key)
	return {"label": label, "old": _stat_format(key, _stat_value(key)), "new": _stat_format(key, new_value)}


## Preview rows "was -> will be" for one stat effect (same keys as player._apply_effect).
func _preview_effect(effect: String, value: float, value2: float = 0.0) -> Array:
	var rows: Array = []
	match effect:
		"damage", "fish_damage":
			rows.append(_delta_row("damage", _stat_value("damage") * (1.0 + value)))
		"attack_speed":
			rows.append(_delta_row("attack_speed", _stat_value("attack_speed") * (1.0 + value)))
		"projectiles":
			rows.append(_delta_row("projectiles", _stat_value("projectiles") + float(int(round(value)))))
		"pierce":
			rows.append(_delta_row("pierce", _stat_value("pierce") + float(int(round(value)))))
		"range":
			rows.append(_delta_row("range", _stat_value("range") * (1.0 + value)))
			rows.append(_delta_row("projectile_speed", _stat_value("projectile_speed") * (1.0 + value)))
		"crit":
			rows.append(_delta_row("crit", _stat_value("crit") + value))
		"max_hp":
			rows.append(_delta_row("max_hp", _stat_value("max_hp") + value))
		"armor":
			rows.append(_delta_row("armor", _stat_value("armor") + value))
		"move_speed":
			rows.append(_delta_row("move_speed", _stat_value("move_speed") * (1.0 + value)))
		"max_stamina":
			rows.append(_delta_row("max_stamina", _stat_value("max_stamina") + value))
		"regen":
			rows.append(_delta_row("regen", _stat_value("regen") + value * (player.regen_mult if player != null else 1.0)))
		"regen_mult":
			rows.append(_delta_row("regen", _stat_value("regen") * (1.0 + value)))
		"lifesteal":
			rows.append(_delta_row("lifesteal", _stat_value("lifesteal") + value))
		"thorns_freeze":
			rows.append(_delta_row("thorns_freeze", _stat_value("thorns_freeze") + value))
		"bounce_enemy":
			rows.append(_delta_row("bounce_enemy", _stat_value("bounce_enemy") + float(int(round(value)))))
		"bounce_wall":
			rows.append(_delta_row("bounce_wall", _stat_value("bounce_wall") + float(int(round(value)))))
		"shield":
			rows.append(_delta_row("shield", _stat_value("shield") + value * (player.shield_mult if player != null else 1.0)))
		"shield_regen":
			rows.append(_delta_row("shield_regen", _stat_value("shield_regen") + value))
			rows.append(_delta_row("shield", _stat_value("shield") + value2 * (player.shield_mult if player != null else 1.0)))
		"shield_mult":
			var new_shield_max: float = (_stat_value("shield_base") + value2) * ((player.shield_mult if player != null else 1.0) + value)
			rows.append(_delta_row("shield", new_shield_max))
		"extra_jumps":
			rows.append(_delta_row("extra_jumps", _stat_value("extra_jumps") + float(int(round(value)))))
		"luck":
			rows.append(_delta_row("luck", _stat_value("luck") + value))
		"pickup":
			rows.append(_delta_row("pickup", _stat_value("pickup") * (1.0 + value)))
		"xp_gain":
			rows.append(_delta_row("xp_mult", _stat_value("xp_mult") * (1.0 + value)))
		"pierce_chance":
			rows.append(_delta_row("pierce_chance", minf(1.0, _stat_value("pierce_chance") + value)))
		"roll_stamina":
			rows.append(_delta_row("roll_cost", maxf(4.0, _stat_value("roll_cost") * (1.0 - value))))
		"roll_cooldown":
			rows.append(_delta_row("roll_cooldown", maxf(0.15, _stat_value("roll_cooldown") * (1.0 - value))))
		"levelup_heal":
			rows.append(_delta_row("levelup_heal", _stat_value("levelup_heal") + value))
		"coin_gain":
			rows.append(_delta_row("coin_mult", _stat_value("coin_mult") * (1.0 + value)))
		"dodge":
			rows.append(_delta_row("dodge", minf(0.5, _stat_value("dodge") + value)))
		"kill_heal":
			rows.append(_delta_row("kill_heal", _stat_value("kill_heal") + value))
		"ability_rate":
			rows.append(_delta_row("ability_rate", _stat_value("ability_rate") + value))
		"ability_damage":
			rows.append(_delta_row("ability_damage", _stat_value("ability_damage") + value))
		"slow_hit":
			rows.append(_delta_row("slow_power", maxf(_stat_value("slow_power"), value)))
		"stamina_regen":
			rows.append(_delta_row("stamina_regen", _stat_value("stamina_regen") * (1.0 + value)))
		"roll_iframes":
			rows.append(_delta_row("roll_iframes", _stat_value("roll_iframes") + value))
		"thorns":
			rows.append(_delta_row("thorns", _stat_value("thorns") + value))
		"elite_damage":
			rows.append(_delta_row("elite_damage", _stat_value("elite_damage") + value))
		"death_bomb":
			rows.append(_delta_row("death_bomb", _stat_value("death_bomb") + value))
		"revive":
			rows.append(_delta_row("revive", _stat_value("revive") + float(int(round(value)))))
		"heal_bonus":
			rows.append(_delta_row("heal_bonus", _stat_value("heal_bonus") + value))
		"giant_heart":
			rows.append(_delta_row("max_hp", _stat_value("max_hp") + value))
			rows.append(_delta_row("armor", _stat_value("armor") + value2))
		"royal_feather":
			rows.append(_delta_row("damage", _stat_value("damage") * 1.15))
			rows.append(_delta_row("attack_speed", _stat_value("attack_speed") * 1.10))
			rows.append(_delta_row("max_hp", _stat_value("max_hp") + value))
		"golden_fish":
			rows.append(_delta_row("damage", _stat_value("damage") * 1.25))
			rows.append(_delta_row("attack_speed", _stat_value("attack_speed") * 1.10))
	return rows


func _preview_effects_dict(effects: Dictionary) -> Array:
	var rows: Array = []
	for effect in effects:
		rows.append_array(_preview_effect(String(effect), float(effects[effect])))
	return rows


func _preview_weapon_card(_wid: String, wdef: Dictionary, lvl: int) -> Array:
	var title := String(wdef.get("title", ""))
	var dmg_mult: float = player.total_damage_mult() if player != null else 1.0
	var rate: float = player.attack_speed_mult if player != null else 1.0
	var dmg_old := float(wdef.get("damage", 0.0)) * dmg_mult * (1.0 + 0.25 * float(lvl))
	var dmg_new := float(wdef.get("damage", 0.0)) * dmg_mult * (1.0 + 0.25 * float(lvl + 1))
	var cd_old := float(wdef.get("cooldown", 1.0)) / maxf(0.35, rate * (1.0 + 0.15 * float(lvl)))
	var cd_new := float(wdef.get("cooldown", 1.0)) / maxf(0.35, rate * (1.0 + 0.15 * float(lvl + 1)))
	return [
		{"label": "Урон «%s»" % title, "old": "%.1f" % dmg_old, "new": "%.1f" % dmg_new},
		{"label": "Перезарядка «%s»" % title, "old": "%.2f с" % cd_old, "new": "%.2f с" % cd_new},
	]


func _refresh_merchant_previews(offers: Array) -> void:
	for offer in offers:
		if bool(offer.get("sold", false)):
			offer["deltas"] = []
			continue
		var def: Dictionary = GameConfig.find_item(String(offer.get("id", "")))
		offer["deltas"] = _preview_effect(String(def.get("effect", "")), float(def.get("value", 0.0)), float(def.get("value2", 0.0)))


# ===========================================================================
# Chests, passive items, extra weapons
# ===========================================================================

func _spawn_initial_chests() -> void:
	var count: int = GameConfig.CHEST_INITIAL_COUNT
	for i in count:
		var x := 0.0
		var z := 0.0
		for _attempt in 14:
			var angle := TAU * float(i) / float(maxi(1, count)) + _rng.randf_range(-0.35, 0.35)
			var dist := _rng.randf_range(9.0, 16.0)
			x = clampf(cos(angle) * dist, -55.0, 55.0)
			z = clampf(sin(angle) * dist, -55.0, 55.0)
			if absf(Arena.height_at(x, z)) > 0.01:
				continue
			if not Arena.hit_obstacle(x, z, 1.3):
				break
		_spawn_chest(Vector3(x, Arena.height_at(x, z), z), _rng.randf() < GameConfig.RARE_CHEST_CHANCE)
	# Free ice chests per level: they open without coins.
	for _i in GameConfig.FREE_CHEST_COUNT:
		_spawn_chest(_chest_spawn_position(), false, true, true)


func _chest_spawn_position() -> Vector3:
	var ppos: Vector3 = player.global_position if player != null else Vector3.ZERO
	for _attempt in 24:
		var angle := _rng.randf_range(0.0, TAU)
		var dist := _rng.randf_range(6.0, 14.0)
		var x := clampf(ppos.x + cos(angle) * dist, -GameConfig.PLAYER_BOUND + 1.0, GameConfig.PLAYER_BOUND - 1.0)
		var z := clampf(ppos.z + sin(angle) * dist, -GameConfig.PLAYER_BOUND + 1.0, GameConfig.PLAYER_BOUND - 1.0)
		var h := Arena.height_at(x, z)
		if absf(h) > 0.01:
			continue
		if Arena.hit_obstacle(x, z, 1.3):
			continue
		if Vector2(x - ppos.x, z - ppos.z).length() < 3.8:
			continue
		var near_chest := false
		for c in chests:
			if c != null and is_instance_valid(c) and Vector2(x - c.global_position.x, z - c.global_position.z).length() < 3.0:
				near_chest = true
				break
		if not near_chest:
			return Vector3(x, h, z)
	# Fallback: scan a small grid around the start area for a free flat spot.
	var fallback := Vector3(10.0, 0.0, 0.0)
	var best_d := -1.0
	for ix in range(-10, 11):
		for iz in range(-10, 11):
			var fx := float(ix) * 4.0 + 2.0
			var fz := float(iz) * 4.0 + 2.0
			var fh := Arena.height_at(fx, fz)
			if absf(fh) > 0.01 or Arena.hit_obstacle(fx, fz, 1.4):
				continue
			var fd := Vector2(fx - ppos.x, fz - ppos.z).length()
			if fd < 4.0:
				continue
			var near_fallback := false
			for c in chests:
				if c != null and is_instance_valid(c) and Vector2(fx - c.global_position.x, fz - c.global_position.z).length() < 3.2:
					near_fallback = true
					break
			if near_fallback:
				continue
			if fd > best_d:
				best_d = fd
				fallback = Vector3(fx, fh, fz)
	return fallback


func _spawn_chest(pos: Vector3, rare: bool = false, ignore_limit: bool = false, free: bool = false, auto_open: bool = false):
	if chest_root == null:
		return null
	if not ignore_limit and chests.size() >= GameConfig.MAX_CHESTS:
		return null
	var chest := TreasureChest.new()
	chest.chest_id = _next_chest_id
	_next_chest_id += 1
	var kind_name := "free" if (free and not rare) else ("rare" if rare else "common")
	chest.name = "Chest_%s_%d" % [kind_name, chest.chest_id]
	chest.auto_open = auto_open
	chest_root.add_child(chest)
	chest.position = Vector3(pos.x, Arena.height_at(pos.x, pos.z), pos.z)
	chest.setup(self, chest.chest_id, rare, free)
	chests.append(chest)
	return chest


func _update_chest_spawner(delta: float) -> void:
	for i in range(chests.size() - 1, -1, -1):
		var c = chests[i]
		if c == null or not is_instance_valid(c):
			chests.remove_at(i)
	_chest_spawn_timer -= delta
	if _chest_spawn_timer <= 0.0:
		_chest_spawn_timer = GameConfig.CHEST_RESPAWN_INTERVAL_PHASE2 if phase >= 2 else GameConfig.CHEST_RESPAWN_INTERVAL
		if chests.size() < GameConfig.MAX_CHESTS:
			var rare := _rng.randf() < GameConfig.RARE_CHEST_CHANCE
			var chest = _spawn_chest(_chest_spawn_position(), rare)
			if chest != null:
				_spawn_burst(chest.global_position + Vector3(0.0, 0.5, 0.0), Color("#fff0a8") if rare else Color("#ffd166"), 14 if rare else 10, 2.6, 0.16, 0.45)


## Builds the 1..3 reward options shown when a chest opens. Passive items are
## drawn without duplicates; the first unowned unlocked weapon (if any) is
## always offered as one of the options. Rare chests offer rare+ items as long
## as the unlocked pool has them.
func _roll_chest_options(rare: bool) -> Array:
	var meta = get_node_or_null("/root/Meta")
	var item_pool: Array = []
	if meta != null:
		item_pool = meta.enabled_item_ids()
	else:
		item_pool = GameConfig.default_unlocked_items()
	var options: Array = []
	var picked: Array = []
	var allowed: Array = GameConfig.RARE_CHEST_RARITIES if rare else []
	for _i in 3:
		var remaining: Array = []
		for id in item_pool:
			if not picked.has(String(id)):
				remaining.append(String(id))
		if remaining.is_empty():
			break
		var counts: Dictionary = player.item_counts if player != null else {}
		var id := GameConfig.pick_weighted_item(remaining, _rng.randf(), allowed, counts)
		if id == "" and not allowed.is_empty():
			id = GameConfig.pick_weighted_item(remaining, _rng.randf(), [], counts)
		if id == "":
			break
		var idef: Dictionary = GameConfig.find_item(id)
		picked.append(id)
		options.append({
			"type": "item", "id": id, "rare": rare,
			"deltas": _preview_effect(String(idef.get("effect", "")), float(idef.get("value", 0.0)), float(idef.get("value2", 0.0))),
		})
	return options


func on_chest_opened(chest) -> void:
	chests.erase(chest)
	var is_free_chest := false
	var rare := false
	var is_auto_chest := false
	if chest != null and is_instance_valid(chest):
		is_free_chest = bool(chest.get("free"))
		rare = bool(chest.get("rare"))
		is_auto_chest = bool(chest.get("auto_open"))
	# Free and mob-dropped chests do not make the next paid chest more expensive.
	if not is_free_chest and not is_auto_chest:
		_run_chests += 1
	var pos: Vector3 = chest.global_position if chest != null and is_instance_valid(chest) else (player.global_position if player != null else Vector3.ZERO)
	var burst_col := Color("#8fe6ff") if is_free_chest else (Color("#fff0a8") if rare else Color("#ffd166"))
	_spawn_burst(pos + Vector3(0.0, 0.75, 0.0), burst_col, 26 if rare else 18, 4.6 if rare else 4.2, 0.2 if rare else 0.18, 0.55 if rare else 0.5)
	if rare:
		_spawn_burst(pos + Vector3(0.0, 0.9, 0.0), Color("#ffc24a"), 14, 3.4, 0.16, 0.5)
	elif is_free_chest:
		_spawn_burst(pos + Vector3(0.0, 0.9, 0.0), Color("#bff2ff"), 14, 3.4, 0.16, 0.5)
	play_sfx("chest", -2.0, 1.12 if rare else 1.0)
	_pending_chest_ach.clear()
	var ach_chest = get_node_or_null("/root/Achievements")
	if ach_chest != null:
		ach_chest.add("chests_total", 1.0)
		if rare:
			ach_chest.add("rare_chests_total", 1.0)
			_try_penguin_comment()
	var meta = get_node_or_null("/root/Meta")
	if meta != null:
		var unlocked_titles: Array = meta.on_chest_opened()
		if not unlocked_titles.is_empty():
			_pending_chest_ach = unlocked_titles
	var options := _roll_chest_options(rare)
	if options.is_empty():
		# Nothing left to offer: the hero rests with a snack instead.
		if player != null:
			player.heal(15.0)
		if hud != null:
			hud.show_toast("СУНДУК", "Снежный гостинец", "+15 HP", Color("#ffd166"), 2.4)
		play_sfx("item", -3.0, 0.9)
		_flush_pending_chest_achievements()
		return
	chest_choice_options = options
	chest_choice_rare = rare
	chest_choice_free = is_free_chest
	var show_choice := true
	if meta != null:
		show_choice = bool(meta.settings.get("show_item_choice", true))
	if not show_choice:
		# Auto-grant the rarest item without showing a pop-up.
		var best_opt := _pick_rarest_chest_option(options)
		var was_free := is_free_chest
		chest_choice_options = []
		chest_choice_rare = false
		chest_choice_free = false
		_grant_chest_reward(best_opt, rare, "ЛЕДЯНОЙ СУНДУК" if was_free else "")
		_flush_pending_chest_achievements()
		return
	state = State.CHEST_CHOICE
	get_tree().paused = true
	hud.show_chest_choices(options, rare, player.item_counts if player != null else {})
	play_sfx("ui_confirm", -4.0, 1.1)


func reroll_chest_choices() -> void:
	if state != State.CHEST_CHOICE:
		return
	var meta = get_node_or_null("/root/Meta")
	if meta == null or meta.fish < 5:
		if hud != null:
			hud.ui_sound.emit("deny")
		return
	meta.fish -= 5
	if meta.has_method("save"):
		meta.save()
	var options := _roll_chest_options(chest_choice_rare)
	if options.is_empty():
		if hud != null:
			hud.ui_sound.emit("deny")
		return
	chest_choice_options = options
	if hud != null:
		hud.show_chest_choices(options, chest_choice_rare, player.item_counts if player != null else {})
	if hud != null:
		hud.ui_sound.emit("ui_click")


## Called by the HUD when the player picks one of the chest reward cards.
func _on_chest_choice_chosen(index: int) -> void:
	if state != State.CHEST_CHOICE:
		return
	if index < 0 or index >= chest_choice_options.size():
		return
	var choice: Dictionary = chest_choice_options[index]
	var rare := chest_choice_rare
	var was_free := chest_choice_free
	state = State.PLAYING
	chest_choice_options = []
	chest_choice_rare = false
	chest_choice_free = false
	hud.hide_chest_choices()
	get_tree().paused = false
	_grant_chest_reward(choice, rare, "ЛЕДЯНОЙ СУНДУК" if was_free else "")


## Applies the picked reward, adds the rare-chest bonus and shows the toast.
func _grant_chest_reward(choice: Dictionary, rare: bool, title_override: String = "") -> void:
	var notes: Array = []
	var title_text := ""
	var name_text := ""
	var desc_text := ""
	var accent: Color = Color("#ffd166")
	var item_id := String(choice["id"])
	var def: Dictionary = GameConfig.find_item(item_id)
	player.apply_passive(item_id)
	var rarity: Dictionary = GameConfig.rarity_info(String(def.get("rarity", "common")))
	if String(def.get("rarity", "")) == "legendary":
		var ach_leg = get_node_or_null("/root/Achievements")
		if ach_leg != null:
			ach_leg.check("legendary_from_chest", 1.0)
	if hud != null and not def.is_empty():
		hud.add_item_to_tray(item_id, String(def.get("icon", "damage")), def.get("accent", rarity["color"]), rarity["color"])
	title_text = title_override if title_override != "" else ("РЕДКИЙ СУНДУК" if rare else "ПРЕДМЕТ ИЗ СУНДУКА")
	name_text = String(def.get("title", ""))
	desc_text = String(def.get("desc", ""))
	accent = rarity["color"]
	if rare and player != null:
		player.heal(20.0)
		notes.append("Бонус: +20 HP")
	for ach_title in _pending_chest_ach:
		notes.append("Достижение: %s" % String(ach_title))
	_pending_chest_ach.clear()
	if not notes.is_empty():
		desc_text += "  •  " + "  •  ".join(notes)
	if hud != null:
		hud.show_toast(title_text, name_text, desc_text, accent, 3.1 if rare else 2.9)
	play_sfx("item", -2.0, 1.0)


func _flush_pending_chest_achievements() -> void:
	if _pending_chest_ach.is_empty():
		return
	if hud != null:
		hud.show_toast("ДОСТИЖЕНИЕ", " • ".join(_pending_chest_ach), "Награда: рыбки начислены", Color("#ffd166"), 3.2)
		play_sfx("level_up", -4.0, 1.15)
	_pending_chest_ach.clear()


# ===========================================================================
# XP, levels and upgrades
# ===========================================================================

func _spawn_xp_orb(pos: Vector3, value: int) -> void:
	var orb := XpOrb.new()
	orb.name = "XpOrb"
	var ox := pos.x + _rng.randf_range(-0.18, 0.18)
	var oz := pos.z + _rng.randf_range(-0.18, 0.18)
	orb.position = Vector3(ox, Arena.height_at(ox, oz), oz)
	add_child(orb)
	orb.setup(self, orb.position, value)
	xp_orbs.append(orb)


func _update_xp_orbs(delta: float) -> void:
	if player == null or player.is_dead:
		return
	var i := xp_orbs.size() - 1
	while i >= 0:
		var orb = xp_orbs[i]
		if orb == null or not is_instance_valid(orb):
			xp_orbs.remove_at(i)
			i -= 1
			continue
		var to_player: Vector3 = player.global_position - orb.global_position
		to_player.y = 0.0
		var dist: float = to_player.length()
		if orb.magnetized or dist <= player.pickup_radius or _magnet_timer > 0.0:
			orb.magnetized = true
			orb.magnet_speed = minf(orb.magnet_speed + 42.0 * delta, 24.0)
			if dist > 0.001:
				orb.global_position += to_player / dist * orb.magnet_speed * delta
				orb.global_position.y = Arena.height_at(orb.global_position.x, orb.global_position.z)
				to_player = player.global_position - orb.global_position
				to_player.y = 0.0
				dist = to_player.length()
		if dist <= 0.58:
			var value: int = orb.value
			xp_orbs.remove_at(i)
			orb.queue_free()
			if not player.is_dead:
				_xp_popup_pending += maxi(1, int(round(float(value) * player.xp_mult * player.weather_xp_mult)))
			var gained: int = player.add_xp(value)
			_run_xp += value
			var ach_xp = get_node_or_null("/root/Achievements")
			if ach_xp != null:
				ach_xp.add("xp_orbs_total", 1.0)
				ach_xp.check("xp_run_best", float(_run_xp))
				if gained > 0:
					ach_xp.check("level_best", float(player.level))
			if _xp_sfx_cooldown <= 0.0:
				_xp_sfx_cooldown = 0.045
				play_sfx("xp", -5.0, _rng.randf_range(0.96, 1.12) * (0.85 if value >= 20 else 1.0))
			if gained > 0:
				pending_level_ups += gained
				_on_level_up_heal(gained)
				_open_level_up()
				return
		i -= 1


## Every new level restores health: green flash, particles, chime and a popup.
func _on_level_up_heal(gained: int) -> void:
	if player == null or player.is_dead:
		return
	var restored := 0.0
	for _i in gained:
		restored += player.on_level_up()
	if hud != null:
		hud.show_levelup_heal(int(round(restored + 0.001)))
		hud.flash_heal()
	var pos: Vector3 = player.global_position
	_spawn_burst(pos + Vector3(0.0, 0.9, 0.0), Color("#7dff9b"), 18, 3.4, 0.18, 0.55)
	_spawn_burst(pos + Vector3(0.0, 0.6, 0.0), Color("#d6ffe2"), 10, 2.2, 0.14, 0.45)
	spawn_ring_fx(pos, 1.6, Color("#7dff9b"), 0.45, 0.12)
	play_sfx("heal", -2.0, 1.0)


## Level-up cards: one card improves the weapon (Rybomyot stats or an owned
## extra weapon), one card offers a NEW extra weapon while a slot is free
## (otherwise it is a second upgrade card), and the third is the equipment
## slot: take a random equipment when the slot is empty, otherwise improve the
## one the hero already has. Rarity weights are nudged by Luck.
func _roll_upgrade_choices() -> Array:
	var luck: float = player.luck if player != null else 0.0
	var cards: Array = []
	var weapon_pool: Array = []
	for entry in GameConfig.WEAPON_UPGRADES:
		var d: Dictionary = entry.duplicate(true)
		d["kind"] = "weapon"
		d["subtitle"] = "УЛУЧШЕНИЕ ОРУЖИЯ  •  Взято: %d" % int(player.upgrade_counts.get(String(d["id"]), 0))
		d["deltas"] = _preview_effects_dict(d.get("effects", {}))
		weapon_pool.append(d)
	if weapons != null:
		for wid in weapons.owned:
			var wdef: Dictionary = GameConfig.weapon_def(wid)
			if wdef.is_empty():
				continue
			var lvl: int = weapons.weapon_level(wid)
			if lvl >= WeaponSystem.MAX_WEAPON_LEVEL:
				continue
			weapon_pool.append({
				"id": "weapon_up_%s" % wid, "kind": "weapon", "weapon_id": wid,
				"title": "Улучшение: %s" % String(wdef.get("title", wid)),
				"desc": "+25%% к урону и +15%% к скорости перезарядки «%s»" % String(wdef.get("title", wid)),
				"icon": String(wdef.get("icon", "damage")),
				"accent": wdef.get("accent", Color("#ffd166")),
				"rarity": String(wdef.get("rarity", "common")),
				"subtitle": "УЛУЧШЕНИЕ ОРУЖИЯ  •  УРОВЕНЬ %d → %d" % [lvl, lvl + 1],
				"deltas": _preview_weapon_card(wid, wdef, lvl),
			})
	# All bought weapons are always active: level-up only offers common
	# weapon upgrades of the arsenal, not hero-specific weapon cards.
	var upgrade_cards := 2
	var picked_ids: Array = []
	for _i in upgrade_cards:
		var remaining: Array = []
		for c in weapon_pool:
			if not picked_ids.has(String(c["id"])):
				remaining.append(c)
		if remaining.is_empty():
			break
		var chosen: Dictionary = _weighted_pick_upgrade(remaining, luck)
		picked_ids.append(String(chosen["id"]))
		cards.append(chosen)
	# Equipment card: improve the owned one or take a new random one.
	if player != null and player.equipment_id != "":
		var eq: Dictionary = GameConfig.find_equipment(player.equipment_id)
		if not eq.is_empty():
			var eq_lvl := player.equipment_level
			cards.append({
				"id": "equipment_up_%s" % player.equipment_id, "kind": "equipment_up",
				"equip_id": player.equipment_id,
				"title": "%s: улучшение" % String(eq["title"]),
				"desc": "Уровень %d → %d: %s" % [eq_lvl, eq_lvl + 1, String(eq["desc"])],
				"icon": String(eq.get("icon", "max_hp")),
				"accent": eq.get("accent", Color("#7fe3ff")),
				"rarity": String(eq.get("rarity", "rare")),
				"subtitle": "СНАРЯЖЕНИЕ  •  УРОВЕНЬ %d → %d" % [eq_lvl, eq_lvl + 1],
				"deltas": _preview_effects_dict(eq.get("stats", {})),
			})
	else:
		var eq_id := String(GameConfig.EQUIPMENT_ORDER[_rng.randi_range(0, GameConfig.EQUIPMENT_ORDER.size() - 1)])
		var eq: Dictionary = GameConfig.EQUIPMENT[eq_id]
		var eq_rarity: Dictionary = GameConfig.rarity_info(String(eq.get("rarity", "rare")))
		cards.append({
			"id": "equipment_take_%s" % eq_id, "kind": "equipment_take",
			"equip_id": eq_id,
			"title": String(eq["title"]),
			"desc": String(eq["desc"]),
			"icon": String(eq.get("icon", "max_hp")),
			"accent": eq.get("accent", Color("#7fe3ff")),
			"rarity": String(eq.get("rarity", "rare")),
			"subtitle": "НОВОЕ СНАРЯЖЕНИЕ  •  %s" % String(eq_rarity["title"]),
			"deltas": _preview_effects_dict(eq.get("stats", {})),
		})
	cards.shuffle()
	return cards


func _weighted_pick_upgrade(cards: Array, luck: float) -> Dictionary:
	var weights: Array = []
	var total := 0.0
	for c in cards:
		var rarity: Dictionary = GameConfig.rarity_info(String(c.get("rarity", "common")))
		var w := float(rarity["roll_weight"]) * (1.0 + luck * float(rarity["tier"]))
		weights.append(w)
		total += w
	var point := _rng.randf() * total
	for i in cards.size():
		if point < float(weights[i]):
			return cards[i]
		point -= float(weights[i])
	return cards[cards.size() - 1]


func _rarity_tier(rarity: String) -> float:
	var info: Dictionary = GameConfig.RARITIES.get(rarity, GameConfig.RARITIES["common"])
	return float(info.get("tier", 0.0))


func _pick_rarest_choice(choices: Array) -> Dictionary:
	var best: Dictionary = choices[0]
	var best_tier := _rarity_tier(String(best.get("rarity", "common")))
	for c in choices:
		var tier := _rarity_tier(String(c.get("rarity", "common")))
		if tier > best_tier:
			best_tier = tier
			best = c
	return best


func _pick_rarest_chest_option(options: Array) -> Dictionary:
	var best: Dictionary = options[0]
	var best_tier := 0.0
	var def: Dictionary = GameConfig.find_item(String(best.get("id", "")))
	best_tier = _rarity_tier(String(def.get("rarity", "common")))
	for o in options:
		var odef: Dictionary = GameConfig.find_item(String(o.get("id", "")))
		var tier := _rarity_tier(String(odef.get("rarity", "common")))
		if tier > best_tier:
			best_tier = tier
			best = o
	return best


func _open_level_up() -> void:
	if state != State.PLAYING or player == null or player.is_dead:
		return
	if pending_level_ups <= 0:
		return
	var meta = get_node_or_null("/root/Meta")
	var show_choice := true
	if meta != null:
		show_choice = bool(meta.settings.get("show_item_choice", true))
	if not show_choice:
		# Auto-select the rarest upgrade without showing a pop-up.
		var auto_choices := _roll_upgrade_choices()
		if auto_choices.is_empty():
			return
		var best := _pick_rarest_choice(auto_choices)
		_apply_level_upgrade(best)
		pending_level_ups = maxi(0, pending_level_ups - 1)
		play_sfx("level_up", -2.0, 1.0)
		if pending_level_ups > 0:
			_open_level_up()
		return
	state = State.LEVEL_UP
	get_tree().paused = true
	var display_level: int = player.level - pending_level_ups + 1
	hud.show_upgrade_choices(_roll_upgrade_choices(), display_level, player.upgrade_counts)
	play_sfx("level_up", -2.0, 1.0)


func _on_upgrade_chosen(index: int) -> void:
	if state != State.LEVEL_UP:
		return
	if index < 0 or index >= hud.upgrade_choices.size():
		return
	var upgrade: Dictionary = hud.upgrade_choices[index]
	_apply_level_upgrade(upgrade)
	pending_level_ups = maxi(0, pending_level_ups - 1)
	play_sfx("ui_confirm", -1.0, 1.05)
	if pending_level_ups > 0:
		var display_level: int = player.level - pending_level_ups + 1
		hud.show_upgrade_choices(_roll_upgrade_choices(), display_level, player.upgrade_counts)
	else:
		hud.hide_levelup()
		state = State.PLAYING
		get_tree().paused = false


## Applies one picked level-up card: weapon stat upgrade or equipment.
func _apply_level_upgrade(upgrade: Dictionary) -> void:
	var kind := String(upgrade.get("kind", "weapon"))
	var id := String(upgrade.get("id", ""))
	if kind == "equipment_take" or kind == "equipment_up":
		var eq_id := String(upgrade.get("equip_id", ""))
		if player.apply_equipment(eq_id):
			player.upgrade_counts[id] = int(player.upgrade_counts.get(id, 0)) + 1
			_show_equipment_gained(eq_id, kind == "equipment_take")
	elif kind == "weapon_new":
		var nwid := String(upgrade.get("weapon_id", ""))
		if weapons != null and weapons.add_weapon(nwid):
			player.upgrade_counts[id] = int(player.upgrade_counts.get(id, 0)) + 1
			var nwdef: Dictionary = GameConfig.find_weapon(nwid)
			var nw_accent: Color = nwdef.get("accent", Color("#ffd166"))
			if player != null:
				_spawn_burst(player.global_position + Vector3(0.0, 1.0, 0.0), nw_accent, 18, 4.4, 0.18, 0.5)
			if hud != null:
				hud.show_toast("НОВОЕ ОРУЖИЕ", String(nwdef.get("title", "")), String(nwdef.get("desc", "")), nw_accent, 3.0)
			play_sfx("weapon_get", -1.5, 1.05)
	else:
		var wid := String(upgrade.get("weapon_id", ""))
		if wid != "":
			if weapons != null:
				weapons.upgrade_weapon(wid)
			player.upgrade_counts[id] = int(player.upgrade_counts.get(id, 0)) + 1
		else:
			player.apply_weapon_upgrade(id)
		if hud != null:
			hud.show_toast("УЛУЧШЕНИЕ ОРУЖИЯ", String(upgrade.get("title", "")), String(upgrade.get("desc", "")), upgrade.get("accent", Color("#ffd166")), 2.6)
		play_sfx("item", -2.0, 1.0)


func _show_equipment_gained(eq_id: String, newly_taken: bool) -> void:
	var eq: Dictionary = GameConfig.find_equipment(eq_id)
	if eq.is_empty():
		return
	var accent: Color = eq.get("accent", Color("#7fe3ff"))
	if player != null:
		_spawn_burst(player.global_position + Vector3(0.0, 1.0, 0.0), accent, 18, 4.4, 0.18, 0.5)
	if hud != null:
		hud.show_toast("НОВОЕ СНАРЯЖЕНИЕ" if newly_taken else "СНАРЯЖЕНИЕ УЛУЧШЕНО", String(eq["title"]), "Ур. %d: %s" % [player.equipment_level, String(eq["desc"])], accent, 3.0)
	play_sfx("weapon_get" if newly_taken else "item", -1.5, 1.05)


# ===========================================================================
# Transient particles, footprints, damage numbers
# ===========================================================================

func _fx_mesh(size: float, color: Color) -> QuadMesh:
	var key := "quad_%.2f_%s" % [size, color.to_html(false)]
	if _fx_mesh_cache.has(key):
		return _fx_mesh_cache[key]
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(color.r, color.g, color.b, 1.0)
	mat.albedo_texture = _make_soft_dot_texture()
	quad.material = mat
	_fx_mesh_cache[key] = quad
	return quad


func _spawn_burst(pos: Vector3, color: Color, amount: int = 8, velocity: float = 3.2, size: float = 0.16, lifetime: float = 0.34) -> void:
	if fx_root == null:
		return
	var frame := Engine.get_physics_frames()
	if frame != _fx_burst_frame:
		_fx_burst_frame = frame
		_fx_burst_budget = FX_BURSTS_PER_FRAME
	if _fx_burst_budget <= 0 or fx_root.get_child_count() >= MAX_FX_CHILDREN:
		return
	_fx_burst_budget -= 1
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 1.0
	p.randomness = 0.55
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = velocity * 0.45
	p.initial_velocity_max = velocity
	p.gravity = Vector3(0.0, -9.5, 0.0)
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.25
	p.color = Color.WHITE
	p.mesh = _fx_mesh(size, color)
	p.position = pos
	p.emitting = true
	fx_root.add_child(p)
	p.finished.connect(p.queue_free)


func _update_footprints(delta: float) -> void:
	for fp in _footprints:
		if not bool(fp["active"]):
			continue
		var age := float(fp["age"]) + delta
		fp["age"] = age
		var life := float(fp["life"])
		var node: MeshInstance3D = fp["node"]
		var mat: StandardMaterial3D = fp["mat"]
		if age >= life:
			fp["active"] = false
			if node != null and is_instance_valid(node):
				node.visible = false
			if mat != null:
				mat.albedo_color = Color(0.11, 0.25, 0.42, 0.0)
		else:
			var fade := clampf((life - age) / 1.3, 0.0, 1.0)
			if mat != null:
				mat.albedo_color = Color(0.11, 0.25, 0.42, 0.52 * fade)
	if player == null or not player.is_moving():
		return
	_footprint_timer -= delta
	if _footprint_timer <= 0.0:
		_footprint_timer = FOOTPRINT_INTERVAL
		_spawn_footprint()


func _spawn_footprint() -> void:
	if _footprints.is_empty() or player == null:
		return
	# Only leave footprints on the ground (not while jumping/falling).
	var ground_y := Arena.height_at(player.global_position.x, player.global_position.z)
	if player.global_position.y > ground_y + 0.25:
		return
	var chosen: Dictionary = _footprints[0]
	for fp in _footprints:
		if not bool(fp["active"]):
			chosen = fp
			break
	var offset := Vector3(0.21 * float(_footprint_side), 0.0, -0.06).rotated(Vector3.UP, player.rotation.y)
	var node: MeshInstance3D = chosen["node"]
	var mat: StandardMaterial3D = chosen["mat"]
	_footprint_side *= -1
	if node == null or not is_instance_valid(node):
		return
	node.position = player.global_position + offset + Vector3(0.0, 0.046, 0.0)
	node.rotation.y = player.rotation.y
	node.scale = Vector3(0.24, 0.012, 0.44)
	node.visible = true
	if mat != null:
		mat.albedo_color = Color(0.11, 0.25, 0.42, 0.52)
	chosen["active"] = true
	chosen["age"] = 0.0


func _spawn_damage_number(world_pos: Vector3, text: String, color: Color, font_size: int = 42, force: bool = false) -> void:
	if fx_root == null or _damage_font == null:
		return
	if not force and _damage_numbers.size() >= MAX_DAMAGE_NUMBERS:
		return
	var lbl: Label3D
	if not _damage_label_pool.is_empty():
		lbl = _damage_label_pool.pop_back()
	else:
		lbl = Label3D.new()
		lbl.font = _damage_font
		lbl.pixel_size = 0.0105
		lbl.outline_size = 14
		lbl.outline_modulate = Color(0.02, 0.05, 0.11, 0.95)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.render_priority = 10
	lbl.text = text
	lbl.font_size = font_size
	lbl.modulate = color
	lbl.position = world_pos
	lbl.visible = true
	fx_root.add_child(lbl)
	var crit := font_size >= 50
	_damage_numbers.append({"node": lbl, "age": 0.0, "life": 0.72 if crit else 0.62, "vel": 2.25 if crit else 1.55})


## One accumulating number near the hero: "+N" for experience and "+$N" for
## coins. Gains join the same number at once; after 3 seconds without a new
## gain the number disappears and the next gain starts a new one.
func _make_pickup_label(color: Color) -> Label3D:
	var lbl := Label3D.new()
	if fx_root != null:
		fx_root.add_child(lbl)
	else:
		add_child(lbl)
	lbl.font = _damage_font
	lbl.font_size = 34
	lbl.pixel_size = 0.0105
	lbl.modulate = color
	lbl.outline_size = 14
	lbl.outline_modulate = Color(0.02, 0.05, 0.11, 0.95)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 11
	lbl.visible = false
	return lbl


func _update_pickup_popups(delta: float) -> void:
	if fx_root == null:
		return
	var can_show: bool = player != null and not player.is_dead and state in [State.PLAYING, State.LEVEL_UP, State.CHEST_CHOICE, State.MERCHANT]
	# --- experience ---
	if _xp_popup_pending > 0:
		if _xp_popup_label == null or not is_instance_valid(_xp_popup_label):
			_xp_popup_label = _make_pickup_label(Color("#5cc8ff"))
			_xp_popup_total = 0
		_xp_popup_total += _xp_popup_pending
		_xp_popup_pending = 0
		_xp_popup_timer = 0.0
		_xp_popup_label.text = "+%d" % _xp_popup_total
		_xp_popup_label.visible = can_show
	else:
		_xp_popup_timer += delta
		if _xp_popup_timer >= 3.0:
			if _xp_popup_label != null and is_instance_valid(_xp_popup_label):
				_xp_popup_label.queue_free()
			_xp_popup_label = null
			_xp_popup_label = null
			_xp_popup_total = 0
	if _xp_popup_label != null and is_instance_valid(_xp_popup_label):
		_xp_popup_label.visible = can_show and _xp_popup_total > 0
		if player != null:
			_xp_popup_label.position = player.global_position + Vector3(0.62, 1.82, 0.0)
	# --- coins ---
	if _coin_popup_pending > 0:
		if _coin_popup_label == null or not is_instance_valid(_coin_popup_label):
			_coin_popup_label = _make_pickup_label(Color("#ffd54a"))
			_coin_popup_total = 0
		_coin_popup_total += _coin_popup_pending
		_coin_popup_pending = 0
		_coin_popup_timer = 0.0
		_coin_popup_label.text = "+$%d" % _coin_popup_total
		_coin_popup_label.visible = can_show
	else:
		_coin_popup_timer += delta
		if _coin_popup_timer >= 3.0:
			if _coin_popup_label != null and is_instance_valid(_coin_popup_label):
				_coin_popup_label.queue_free()
			_coin_popup_label = null
			_coin_popup_label = null
			_coin_popup_total = 0
	if _coin_popup_label != null and is_instance_valid(_coin_popup_label):
		_coin_popup_label.visible = can_show and _coin_popup_total > 0
		if player != null:
			_coin_popup_label.position = player.global_position + Vector3(-0.62, 2.06, 0.0)


func _update_damage_numbers(delta: float) -> void:
	for i in range(_damage_numbers.size() - 1, -1, -1):
		var entry: Dictionary = _damage_numbers[i]
		var node = entry.get("node")
		if node == null or not is_instance_valid(node):
			_damage_numbers.remove_at(i)
			continue
		var age := float(entry["age"]) + delta
		entry["age"] = age
		var vel := float(entry["vel"])
		entry["vel"] = maxf(0.2, vel - 3.2 * delta)
		node.position.y += vel * delta
		var k := clampf(age / float(entry["life"]), 0.0, 1.0)
		var base: Color = node.modulate
		node.modulate = Color(base.r, base.g, base.b, 1.0 - k * k)
		if age >= float(entry["life"]):
			fx_root.remove_child(node)
			node.visible = false
			if _damage_label_pool.size() < MAX_DAMAGE_NUMBERS:
				_damage_label_pool.append(node)
			else:
				node.queue_free()
			_damage_numbers.remove_at(i)
