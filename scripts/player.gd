class_name Player
extends Node3D
## Humanised penguin hero. Moves manually on the flat arena and fires the Fish
## Launcher automatically at the nearest enemy within range.

signal stats_changed
signal hp_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal level_up(new_level: int)
signal died

const MUZZLE_LOCAL := Vector3(0.31, 1.0, 1.22)
const FLASH_MATERIAL_ALPHA := 0.6

# Sprint / dodge roll (see GameConfig for the balance values).
var run_multiplier := GameConfig.RUN_MULTIPLIER
var max_stamina := GameConfig.MAX_STAMINA
var stamina := GameConfig.MAX_STAMINA
var stamina_regen := GameConfig.STAMINA_REGEN
var run_stamina_cost := GameConfig.RUN_STAMINA_COST
var roll_stamina_cost := GameConfig.ROLL_STAMINA_COST
var roll_speed := GameConfig.ROLL_SPEED
var roll_duration := GameConfig.ROLL_DURATION
var roll_cooldown := GameConfig.ROLL_COOLDOWN
var roll_iframes := GameConfig.ROLL_IFRAMES
var levelup_heal := GameConfig.LEVELUP_HEAL
var is_running := false
var is_sliding := false
var slide_speed := 0.0
var slide_dir := Vector3.ZERO
var is_rolling := false
var roll_timer := 0.0
var roll_cd_timer := 0.0
var iframe_timer := 0.0
var roll_dir := Vector3.ZERO
var _step_sfx_timer := 0.0

# Procedural movement / melee animation and achievement trackers.
var run_distance_m := 0.0
var _distance_pending := 0.0
var _anim_move_blend := 0.0
var _step_phase := 0.0
var _current_speed := 0.0
var is_gliding := false
var glide_speed := 0.0
var glide_dir := Vector3.ZERO
var glide_timer := 0.0
var glide_duration := 0.4
var glide_decay := 0.0
var _glide_fx_timer := 0.0
var _glide_lean := 0.0
var _was_running := false
var hit_stop_timer := 0.0
var melee_anim_timer := 0.0
var melee_anim_total := 0.0
var melee_anim_windup := 0.08
var melee_anim_active := 0.10
var melee_anim_recovery := 0.12
var melee_anim_kind := ""
var melee_anim_dir := Vector3.ZERO
var _melee_flipper := 0.0
var _iframe_mat: StandardMaterial3D
var _iframe_dodge_counted := false
var _no_damage_flag_sent := false
var leg_l: Node3D
var leg_r: Node3D
var flipper_l: Node3D
var flipper_r: Node3D

var main
var max_hp := GameConfig.PLAYER_HP
var hp := GameConfig.PLAYER_HP
var fall_speed := 0.0
var move_speed := GameConfig.PLAYER_SPEED
var damage_mult := 1.0
var fish_damage_mult := 1.0
var xp_mult := 1.0
var weather_speed_mult := 1.0
var weather_xp_mult := 1.0
var curse_timer := 0.0
var attack_speed_mult := 1.0
var extra_projectiles := 0
var pierce := 0
var pickup_radius := GameConfig.BASE_PICKUP_RADIUS
var crit_chance := GameConfig.BASE_CRIT_CHANCE
var crit_mult_bonus := 0.0
var pierce_chance := 0.0
var armor := 0.0
var regen := GameConfig.BASE_REGEN
var coin_gain_mult := 1.0
var dodge_chance := 0.0
var kill_heal := 0.0
var ability_rate := 0.0
var ability_damage := 0.0
var slow_on_hit := 0.0
var stamina_regen_mult := 1.0
var thorns := 0.0
var elite_damage := 0.0
var death_bomb := 0.0
var revive_charges := 0
var heal_bonus := 0.0
var regen_mult := 1.0
var lifesteal := 0.0
var thorns_freeze := 0.0
var bounce_enemy := 0
var bounce_wall := 0
var shield := 0.0
var shield_max := 0.0
var shield_base := 0.0
var shield_mult := 1.0
var shield_regen := 0.0
var extra_jumps := 0
var air_jumps_left := 0
var poison_on_hit := 0
var burn_dps := 0.0
var shock_dps := 0.0
var dot_damage_bonus := 0.0
var poison_damage_bonus := 0.0
var dot_overload := 0.0
var rockets := 0
var luck := 0.0
var weapon_range_mult := 1.0
var projectile_speed_mult := 1.0
var equipment_id := ""
var equipment_level := 0
var hero_base_weapon := "fish_launcher"
var hero_model_id := ""

# Status effects from modified enemies.
var slow_timer := 0.0
var slow_factor := GameConfig.ICE_TOUCH_FACTOR
var poison_time := 0.0
var poison_dps := 0.0
var poison_tick := 0.0

var level := 1
var xp := 0
var kills := 0
var is_dead := false

var upgrade_counts := {}
var item_counts := {}
var fire_cooldown := 0.0
var invuln_timer := 0.0
var action_lock := 0.0
var current_anim := ""
var base_speed_anim := 1.0
var model: Node3D
var body_radius := 0.45
var anim_player: AnimationPlayer
var flash_overlay_until := 0.0
var mesh_instances: Array[MeshInstance3D] = []
var flash_material: StandardMaterial3D
var hero_ring: MeshInstance3D
var _move_dir := Vector3.ZERO
var intro_move_dir := Vector3.ZERO
var ice_vel := Vector3.ZERO
var no_damage_time := 0.0
var _time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_model()


func _current_hero_id() -> String:
	var meta = get_node_or_null("/root/Meta")
	if meta != null and meta.has_method("get_selected_hero"):
		return String(meta.get_selected_hero())
	return "penguin"


## Swaps the visible body model for the selected hero. The same factory is
## used by the 3D preview in the Heroes menu.
func _set_hero_model(hero_id: String) -> void:
	if model != null and is_instance_valid(model):
		model.queue_free()
	model = null
	anim_player = null
	current_anim = ""
	mesh_instances.clear()
	leg_l = null
	leg_r = null
	flipper_l = null
	flipper_r = null
	hero_model_id = hero_id
	model = HeroModelFactory.build(hero_id)
	add_child(model)
	leg_l = model.find_child("LegL", true, false) as Node3D
	leg_r = model.find_child("LegR", true, false) as Node3D
	flipper_l = model.find_child("FlipperL", true, false) as Node3D
	flipper_r = model.find_child("FlipperR", true, false) as Node3D
	anim_player = _find_animation_player(model)
	if anim_player:
		for anim_name in ["idle", "run", "attack", "hit", "death"]:
			var resolved := _resolve_animation(anim_name)
			if resolved != "":
				var anim := anim_player.get_animation(resolved)
				if anim:
					anim.loop_mode = Animation.LOOP_LINEAR if anim_name in ["idle", "run"] else Animation.LOOP_NONE
	_collect_meshes(model)
	# Touch range depends on the hero model: half of its smallest horizontal
	# side (the body width without long flippers or a beak).
	var widest := 0.0
	for mi in mesh_instances:
		if mi == null or not is_instance_valid(mi):
			continue
		var aabb: AABB = mi.get_aabb()
		widest = maxf(widest, minf(aabb.size.x, aabb.size.z) * 0.5)
	if widest > 0.0:
		body_radius = clampf(widest, 0.25, 1.2)
	_play_loop("idle")


func _build_model() -> void:
	flash_material = StandardMaterial3D.new()
	flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_material.albedo_color = Color(1.0, 0.86, 0.82, FLASH_MATERIAL_ALPHA)
	_iframe_mat = StandardMaterial3D.new()
	_iframe_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_iframe_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_iframe_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_iframe_mat.albedo_color = Color(0.35, 0.78, 1.0, 0.32)
	_build_hero_ring()
	_set_hero_model(_current_hero_id())


func _build_hero_ring() -> void:
	# A bright gold ring keeps the hero easy to find in a dense swarm.
	var torus := TorusMesh.new()
	torus.inner_radius = 0.80
	torus.outer_radius = 0.94
	torus.rings = 32
	torus.ring_segments = 8
	hero_ring = MeshInstance3D.new()
	hero_ring.name = "HeroRing"
	hero_ring.mesh = torus
	hero_ring.position = Vector3(0.0, 0.045, 0.0)
	hero_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ffd166")
	mat.roughness = 0.25
	mat.metallic = 0.2
	mat.emission_enabled = true
	mat.emission = Color("#ffb238")
	mat.emission_energy_multiplier = 1.35
	hero_ring.material_override = mat
	add_child(hero_ring)


func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null


func _resolve_animation(logical_name: String) -> String:
	if anim_player == null:
		return ""
	if anim_player.has_animation(logical_name):
		return logical_name
	for lib_name in anim_player.get_animation_library_list():
		var lib := anim_player.get_animation_library(lib_name)
		for candidate in lib.get_animation_list():
			if String(candidate).to_lower().ends_with(logical_name) or String(candidate).to_lower().begins_with(logical_name):
				return lib_name + "/" + candidate if lib_name != "" else candidate
	# fall back to scanning every animation
	for candidate in anim_player.get_animation_list():
		if String(candidate).to_lower().contains(logical_name):
			return candidate
	return ""


func _collect_meshes(root: Node) -> void:
	if root is MeshInstance3D:
		mesh_instances.append(root)
	for child in root.get_children():
		_collect_meshes(child)


func reset_for_new_run() -> void:
	var hp_bonus := 0.0
	var dmg_bonus := 0.0
	var speed_bonus := 0.0
	var start_effects: Dictionary = {}
	var hero_base := "fish_launcher"
	var hero_id := "penguin"
	var meta = get_node_or_null("/root/Meta")
	if meta != null:
		var bonuses: Dictionary = meta.get_start_bonuses()
		hp_bonus = float(bonuses.get("hp", 0.0))
		dmg_bonus = float(bonuses.get("damage_mult", 0.0))
		speed_bonus = float(bonuses.get("move_speed_mult", 0.0))
		start_effects = bonuses.get("effects", {})
		if meta.has_method("get_selected_hero"):
			hero_id = String(meta.get_selected_hero())
			var hero: Dictionary = GameConfig.HEROES.get(hero_id, {})
			hero_base = String(hero.get("base_weapon", "fish_launcher"))
	hero_base_weapon = hero_base
	max_hp = GameConfig.PLAYER_HP + hp_bonus
	hp = max_hp
	move_speed = GameConfig.PLAYER_SPEED * (1.0 + speed_bonus)
	damage_mult = 1.0 + dmg_bonus
	fish_damage_mult = 1.0
	xp_mult = 1.0
	weather_speed_mult = 1.0
	weather_xp_mult = 1.0
	curse_timer = 0.0
	attack_speed_mult = 1.0
	extra_projectiles = 0
	pierce = 0
	pickup_radius = GameConfig.BASE_PICKUP_RADIUS
	crit_chance = GameConfig.BASE_CRIT_CHANCE
	crit_mult_bonus = 0.0
	pierce_chance = 0.0
	armor = 0.0
	regen = GameConfig.BASE_REGEN
	regen_mult = 1.0
	lifesteal = 0.0
	thorns_freeze = 0.0
	bounce_enemy = 0
	bounce_wall = 0
	shield = 0.0
	shield_max = 0.0
	shield_base = 0.0
	shield_mult = 1.0
	shield_regen = 0.0
	extra_jumps = 0
	air_jumps_left = 0
	luck = 0.0
	roll_stamina_cost = GameConfig.ROLL_STAMINA_COST
	roll_cooldown = GameConfig.ROLL_COOLDOWN
	roll_iframes = GameConfig.ROLL_IFRAMES
	levelup_heal = GameConfig.LEVELUP_HEAL
	revive_charges = 0
	heal_bonus = 0.0
	coin_gain_mult = 1.0
	dodge_chance = 0.0
	kill_heal = 0.0
	ability_rate = 0.0
	ability_damage = 0.0
	slow_on_hit = 0.0
	stamina_regen_mult = 1.0
	thorns = 0.0
	elite_damage = 0.0
	death_bomb = 0.0
	weapon_range_mult = 1.0
	projectile_speed_mult = 1.0
	equipment_id = ""
	equipment_level = 0
	slow_timer = 0.0
	slow_factor = GameConfig.ICE_TOUCH_FACTOR
	fall_speed = 0.0
	poison_time = 0.0
	poison_dps = 0.0
	poison_tick = 0.0
	level = 1
	xp = 0
	kills = 0
	is_dead = false
	stamina = max_stamina
	is_running = false
	is_rolling = false
	is_sliding = false
	slide_speed = 0.0
	slide_dir = Vector3.ZERO
	roll_timer = 0.0
	roll_cd_timer = 0.0
	iframe_timer = 0.0
	roll_dir = Vector3.ZERO
	_step_sfx_timer = 0.0
	run_distance_m = 0.0
	_distance_pending = 0.0
	_anim_move_blend = 0.0
	_step_phase = 0.0
	_current_speed = 0.0
	is_gliding = false
	glide_speed = 0.0
	glide_dir = Vector3.ZERO
	glide_timer = 0.0
	glide_decay = 0.0
	_glide_fx_timer = 0.0
	_glide_lean = 0.0
	_was_running = false
	hit_stop_timer = 0.0
	melee_anim_timer = 0.0
	melee_anim_kind = ""
	melee_anim_dir = Vector3.ZERO
	_melee_flipper = 0.0
	_iframe_dodge_counted = false
	_no_damage_flag_sent = false
	ice_vel = Vector3.ZERO
	no_damage_time = 0.0
	upgrade_counts.clear()
	item_counts.clear()
	poison_on_hit = 0
	burn_dps = 0.0
	shock_dps = 0.0
	dot_damage_bonus = 0.0
	poison_damage_bonus = 0.0
	dot_overload = 0.0
	rockets = 0
	fire_cooldown = 0.0
	invuln_timer = 0.0
	action_lock = 0.0
	for effect in start_effects:
		_apply_effect(String(effect), float(start_effects[effect]))
	global_position = Vector3.ZERO
	rotation = Vector3.ZERO
	visible = true
	scale = Vector3.ONE
	intro_move_dir = Vector3.ZERO
	if hero_model_id != hero_id:
		_set_hero_model(hero_id)
	if model:
		model.position = Vector3.ZERO
		model.rotation = Vector3.ZERO
		model.scale = Vector3.ONE
	for pivot in [leg_l, leg_r, flipper_l, flipper_r]:
		if pivot != null and is_instance_valid(pivot):
			pivot.rotation = Vector3.ZERO
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if hero_ring:
		hero_ring.visible = true
	if anim_player:
		anim_player.speed_scale = 1.0
		_play_loop("idle")
	stamina_changed.emit(stamina, max_stamina)
	hp_changed.emit(hp, max_hp)
	stats_changed.emit()


# ---------------------------------------------------------------------------
# Frame update
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_time += delta
	if hero_ring and hero_ring.visible:
		var ring_scale := 1.0 + 0.045 * sin(_time * 4.2)
		hero_ring.scale = Vector3(ring_scale, 1.0, ring_scale)
	if is_dead or main == null:
		return
	if main.has_method("is_intro_playing") and main.is_intro_playing():
		_update_intro(delta)
		return
	if not main.is_gameplay_running():
		if not is_dead:
			_play_loop("idle")
		return

	invuln_timer = maxf(0.0, invuln_timer - delta)
	no_damage_time += delta
	if no_damage_time >= 60.0 and not _no_damage_flag_sent:
		_no_damage_flag_sent = true
		var ach_clean = get_node_or_null("/root/Achievements")
		if ach_clean != null:
			ach_clean.check("no_damage_60", 1.0)
	curse_timer = maxf(0.0, curse_timer - delta)
	fire_cooldown = maxf(fire_cooldown - delta, -0.01)
	action_lock = maxf(0.0, action_lock - delta)
	if hit_stop_timer > 0.0:
		# Hit-stop freezes only the hero, not the run timer or enemy cooldowns.
		hit_stop_timer = maxf(0.0, hit_stop_timer - delta)
		_update_flash()
		_update_iframe_overlay()
		_update_animation(delta * 0.05)
		return
	_update_flash()
	_update_iframe_overlay()

	# Slow from ice enemies.
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - delta)
		if slow_timer <= 0.0:
			slow_factor = GameConfig.ICE_TOUCH_FACTOR

	# Poison damage over time. It ignores armor and invulnerability frames.
	if poison_time > 0.0:
		poison_time = maxf(0.0, poison_time - delta)
		poison_tick -= delta
		if poison_tick <= 0.0:
			poison_tick = 0.5
			main.damage_player_dot(poison_dps * 0.5)
			if is_dead:
				return
		if poison_time <= 0.0:
			poison_dps = 0.0
			poison_tick = 0.0

	# Regeneration from Fish Fat.
	if regen > 0.0 and hp < max_hp and hp > 0.0:
		hp = minf(max_hp, hp + regen * regen_mult * delta)

	# The shield restores itself after 2 s without any damage taken.
	if shield_max > 0.0 and shield < shield_max and no_damage_time >= GameConfig.SHIELD_REGEN_DELAY:
		var s_rate: float = shield_max / GameConfig.SHIELD_REGEN_DURATION + shield_regen * 0.35
		shield = minf(shield_max, shield + s_rate * delta)

	# Timers for the dodge roll and its invulnerability window.
	roll_cd_timer = maxf(0.0, roll_cd_timer - delta)
	iframe_timer = maxf(0.0, iframe_timer - delta)

	# Input relative to the camera: screen up = away from the camera.
	_handle_input(delta)
	_handle_movement(delta)
	_update_falling(delta)
	_keep_inside_arena()
	_handle_stamina(delta)

	# Auto-aim at the nearest enemy in range.
	var target: Node3D = main.get_nearest_enemy(global_position, GameConfig.WEAPON_RANGE)
	var face_dir := _move_dir
	if target != null:
		face_dir = target.global_position - global_position
		face_dir.y = 0.0
	if face_dir.length() > 0.05:
		var desired_yaw := atan2(face_dir.x, face_dir.z)
		rotation.y = lerp_angle(rotation.y, desired_yaw, 1.0 - exp(-14.0 * delta))

	if target != null and fire_cooldown <= 0.0 and hero_base_weapon == "fish_launcher":
		_fire_at_targets()
		fire_cooldown = 1.0 / (GameConfig.WEAPON_SHOTS_PER_SECOND * attack_speed_mult)

	_update_animation(delta)


## Scripted portal-exit walk: main starts the intro, the hero only follows
## intro_move_dir and plays the normal walk animation.
func _update_intro(delta: float) -> void:
	_move_dir = intro_move_dir
	if intro_move_dir.length_squared() > 0.01:
		_current_speed = minf(move_speed * 0.48, 2.45)
		_move_with_terrain(intro_move_dir.normalized() * _current_speed * delta, delta)
	else:
		_current_speed = 0.0
	fall_speed = 0.0
	_update_animation(delta)


# ---------------------------------------------------------------------------
# Sprint, dodge roll, stamina
# ---------------------------------------------------------------------------

func _handle_input(_delta: float) -> void:
	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir := Vector3(input_vec.x, 0.0, input_vec.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	if main != null and main.camera_rig != null:
		dir = dir.rotated(Vector3.UP, main.camera_rig.yaw)
	_move_dir = dir
	var moving := _move_dir.length() > 0.05
	if Input.is_action_just_pressed("roll"):
		try_roll()
	if Input.is_action_just_pressed("jump"):
		try_jump()
	# Slide down a slope with Ctrl: downhill direction, no stamina cost.
	if is_sliding:
		is_gliding = false
		glide_speed = 0.0
	var slope: Array = _terrain_slope()
	var downhill: Vector3 = slope[0]
	var steep: float = float(slope[1])
	var grounded: bool = global_position.y <= Arena.height_at(global_position.x, global_position.z) + 0.15
	var hold_slide: bool = Input.is_action_pressed("slide")
	if not is_sliding:
		if hold_slide and not is_rolling and not is_dead and grounded and steep >= GameConfig.SLIDE_MIN_SLOPE and downhill.length() > 0.05:
			is_sliding = true
			slide_dir = downhill
			slide_speed = maxf(slide_speed, move_speed * weather_speed_mult * 0.9)
	else:
		if not hold_slide or is_rolling or not grounded:
			_end_slide()
		else:
			var sd := downhill if steep >= GameConfig.SLIDE_MIN_SLOPE else slide_dir
			if moving:
				sd = sd + _move_dir.normalized() * 0.3
			if sd.length() > 0.05:
				slide_dir = sd.normalized()
			if steep >= GameConfig.SLIDE_MIN_SLOPE:
				slide_speed = minf(GameConfig.SLIDE_MAX_SPEED, slide_speed + GameConfig.SLIDE_ACCEL * (0.5 + steep * 2.2) * _delta)
			else:
				slide_speed = maxf(0.0, slide_speed - GameConfig.SLIDE_DECAY * _delta)
				if slide_speed < move_speed * weather_speed_mult * 0.6:
					_end_slide()
	is_running = Input.is_action_pressed("run") and moving and not is_rolling and not is_sliding and stamina > 0.0 and not is_dead
	_was_running = is_running


func _start_glide(dir: Vector3, speed: float) -> void:
	if dir.length_squared() < 0.0001 or speed <= 0.5:
		return
	is_gliding = true
	glide_dir = dir.normalized()
	glide_speed = speed
	glide_duration = clampf(glide_duration, 0.3, 0.5)
	glide_decay = speed / glide_duration
	glide_timer = glide_duration
	_glide_fx_timer = 0.0
	_glide_lean = 0.0


## Terrain slope under the hero: [downhill_dir (XZ), steepness = rise/run].
func _terrain_slope() -> Array:
	var x := global_position.x
	var z := global_position.z
	var e := 0.6
	var gx := (Arena.height_at(x + e, z) - Arena.height_at(x - e, z)) / (2.0 * e)
	var gz := (Arena.height_at(x, z + e) - Arena.height_at(x, z - e)) / (2.0 * e)
	var steep := Vector2(gx, gz).length()
	if steep < 0.001:
		return [Vector3.ZERO, 0.0]
	return [Vector3(-gx / steep, 0.0, -gz / steep), steep]


func _end_slide() -> void:
	is_sliding = false
	slide_speed = 0.0
	_current_speed = 0.0


func _handle_movement(delta: float) -> void:
	if is_rolling:
		roll_timer -= delta
		_current_speed = roll_speed
		_move_with_terrain(roll_dir * roll_speed * delta, delta)
		_glide_fx_timer -= delta
		if _glide_fx_timer <= 0.0 and main != null:
			_glide_fx_timer = 0.05
			main.spawn_burst(global_position + Vector3(0.0, 0.2, 0.0) - roll_dir * 0.3, Color("#eaf6ff"), 2, 1.3, 0.12, 0.24)
		if roll_timer <= 0.0:
			is_rolling = false
			roll_timer = 0.0
			# Shake-off puff at the end of the roll, then a short braking slide.
			if main != null:
				main.spawn_burst(global_position + Vector3(0.0, 0.25, 0.0), Color("#f4fbff"), 8, 2.2, 0.14, 0.3)
				main.spawn_ring_fx(global_position + Vector3(0.0, 0.05, 0.0), 1.2, Color("#c9efff"), 0.28, 0.08)
			_start_glide(roll_dir, roll_speed * 0.82)
		return
	if is_sliding:
		# Glue to the snow so the hero never hops off the slope while sliding,
		# but never snap down a cliff: sliding off an edge ends the slide and
		# lets the hero fall normally.
		var slide_ground := Arena.height_at(global_position.x, global_position.z)
		global_position.y = slide_ground
		fall_speed = 0.0
		var step := slide_dir * slide_speed * delta
		var before := global_position
		_move_with_terrain(step, delta)
		var ground_after := Arena.height_at(global_position.x, global_position.z)
		if ground_after < slide_ground - 0.75:
			_end_slide()
			fall_speed = 0.0
			global_position.y = slide_ground
			return
		global_position.y = ground_after
		fall_speed = 0.0
		var moved_d := Vector2(global_position.x - before.x, global_position.z - before.z).length()
		if moved_d < step.length() * 0.35:
			# Climbed into a wall or cliff: lose the slide.
			_end_slide()
		else:
			_current_speed = slide_speed
			_step_sfx_timer -= delta
			if _step_sfx_timer <= 0.0 and main != null:
				_step_sfx_timer = 0.16
				main.play_sfx("run_step", -10.0, randf_range(0.82, 0.95))
				main.spawn_burst(global_position + Vector3(0.0, 0.2, 0.0) - slide_dir * 0.35, Color("#eaf6ff"), 3, 1.6, 0.12, 0.26)
		return
	if is_gliding:
		glide_timer = maxf(0.0, glide_timer - delta)
		glide_speed = maxf(0.0, glide_speed - glide_decay * delta)
		if glide_timer <= 0.0 or glide_speed <= 0.3:
			is_gliding = false
			glide_speed = 0.0
		else:
			if _move_dir.length() > 0.05:
				var md := _move_dir.normalized()
				if md.dot(glide_dir) < -0.35:
					is_gliding = false
					glide_speed = 0.0
				else:
					var prev_dir := glide_dir
					glide_dir = glide_dir.slerp(md, clampf(6.0 * delta, 0.0, 1.0)).normalized()
					var turn: float = prev_dir.cross(glide_dir).y
					_glide_lean = lerpf(_glide_lean, clampf(turn * 8.0, -0.4, 0.4), 1.0 - exp(-8.0 * delta))
			else:
				_glide_lean = lerpf(_glide_lean, 0.0, 1.0 - exp(-6.0 * delta))
			if is_gliding:
				_current_speed = glide_speed
				_move_with_terrain(glide_dir * glide_speed * delta, delta)
				_glide_fx_timer -= delta
				if _glide_fx_timer <= 0.0 and main != null:
					_glide_fx_timer = 0.055
					main.spawn_burst(global_position + Vector3(0.0, 0.12, 0.0) - glide_dir * 0.35, Color("#eaf6ff"), 2, 1.2, 0.12, 0.22)
				return
	var speed_now := move_speed * (slow_factor if slow_timer > 0.0 else 1.0) * weather_speed_mult
	if is_running:
		speed_now *= run_multiplier
	var ground_y: float = Arena.height_at(global_position.x, global_position.z)
	var on_ice: bool = Arena.is_ice(global_position.x, global_position.z) and global_position.y <= ground_y + 0.15
	if on_ice:
		# Frozen ice: low grip, the hero keeps gliding after the keys are released.
		if _move_dir.length() > 0.05:
			ice_vel = ice_vel.move_toward(_move_dir * speed_now, GameConfig.ICE_ACCEL * delta)
		else:
			ice_vel = ice_vel.move_toward(Vector3.ZERO, GameConfig.ICE_FRICTION * delta)
		if ice_vel.length() > 0.08:
			_current_speed = ice_vel.length()
			_move_with_terrain(ice_vel * delta, delta)
			_step_sfx_timer -= delta
			if _step_sfx_timer <= 0.0 and main != null and ice_vel.length() > 1.0:
				_step_sfx_timer = 0.28
				main.play_sfx("run_step", -16.0, randf_range(1.1, 1.3))
		else:
			_current_speed = 0.0
		return
	ice_vel = Vector3.ZERO
	if _move_dir.length() > 0.05:
		_current_speed = speed_now
		_move_with_terrain(_move_dir * speed_now * delta, delta)
	else:
		_current_speed = 0.0


## Moves on XZ with terrain stepping (cliffs block, ramps are walkable) and
## Moves on XZ: cliffs block, ramps are walkable. Height is handled by
## _update_falling() every frame.
func _move_with_terrain(step: Vector3, _delta: float) -> void:
	# Airborne hero or hero standing on top of a snowdrift ignores the low
	# side colliders of the drifts.
	var old_x := global_position.x
	var old_z := global_position.z
	var base_gy: float = Arena.base_height_at(global_position.x, global_position.z)
	var skip_low: bool = global_position.y > base_gy + 0.05
	var moved := Arena.move_step(global_position, step, 0.58, skip_low)
	moved.x = clampf(moved.x, -GameConfig.PLAYER_BOUND, GameConfig.PLAYER_BOUND)
	moved.z = clampf(moved.z, -GameConfig.PLAYER_BOUND, GameConfig.PLAYER_BOUND)
	global_position = Vector3(moved.x, global_position.y, moved.z)
	# Snap to terrain height on ramps to prevent falling through walls, but only
	# while walking on the ground. An airborne hero (jumping or falling) keeps
	# its vertical speed and must not be glued back to the surface mid-jump.
	var ground_here := Arena.height_at(global_position.x, global_position.z)
	if absf(fall_speed) < 0.01 and global_position.y <= ground_here + 0.15:
		global_position.y = ground_here + 0.02
	var dx: float = moved.x - old_x
	var dz: float = moved.z - old_z
	var moved_d: float = sqrt(dx * dx + dz * dz)
	if moved_d > 0.0001:
		run_distance_m += moved_d
		_distance_pending += moved_d
		if _distance_pending >= 0.5:
			var ach_dist = get_node_or_null("/root/Achievements")
			if ach_dist != null:
				ach_dist.add("distance_total_m", _distance_pending)
				ach_dist.check("distance_run_best_m", run_distance_m)
			_distance_pending = 0.0


## Vertical physics: the hero speeds up while falling under gravity and lands
## softly instead of dropping to the ground instantly. Walking up a ramp still
## snaps to the ground height right away.
func _update_falling(delta: float) -> void:
	var ground_y := Arena.height_at(global_position.x, global_position.z)
	var y := global_position.y
	# Small skin offset so hero sits on top of terrain/textures, not inside them.
	var skin := 0.02
	if y <= ground_y + skin and fall_speed >= 0.0:
		fall_speed = 0.0
		air_jumps_left = extra_jumps
		if not is_equal_approx(y, ground_y + skin):
			global_position.y = ground_y + skin
		return
	# Negative fall_speed means rising: gravity slows the hero and pulls him back.
	fall_speed = minf(fall_speed + GameConfig.GRAVITY * delta, GameConfig.FALL_MAX_SPEED)
	y = y - fall_speed * delta
	if y <= ground_y + 0.02:
		var impact := fall_speed
		y = ground_y + 0.02
		fall_speed = 0.0
		air_jumps_left = extra_jumps
		if impact > 3.5 and main != null:
			main.spawn_burst(global_position + Vector3(0.0, 0.1, 0.0), Color("#eaf6ff"), 6, 2.2, 0.13, 0.3)
	global_position.y = y


## Jump: one jump from the ground, plus one air jump per extra_jumps item.
func try_jump() -> bool:
	if is_dead or is_rolling or is_sliding:
		return false
	var ground_y := Arena.height_at(global_position.x, global_position.z)
	var airborne: bool = global_position.y > ground_y + 0.02 or fall_speed < 0.0
	if not airborne:
		fall_speed = -GameConfig.JUMP_SPEED
	elif air_jumps_left > 0:
		air_jumps_left -= 1
		fall_speed = -GameConfig.JUMP_SPEED * GameConfig.AIR_JUMP_FACTOR
	else:
		return false
	if main != null:
		main.play_sfx("run_step", -8.0, 1.35)
		main.spawn_burst(global_position + Vector3(0.0, 0.1, 0.0), Color("#eaf6ff"), 6, 2.2, 0.14, 0.3)
	return true


## Safety net: if the hero is outside the arena (XZ beyond the playable bound),
## teleport him back onto the map.
func _keep_inside_arena() -> void:
	var limit: float = Arena.bound
	if absf(global_position.x) <= limit + 0.05 and absf(global_position.z) <= limit + 0.05:
		return
	global_position.x = clampf(global_position.x, -limit + 0.5, limit - 0.5)
	global_position.z = clampf(global_position.z, -limit + 0.5, limit - 0.5)
	global_position.y = Arena.height_at(global_position.x, global_position.z)
	fall_speed = 0.0
	air_jumps_left = extra_jumps
	if main != null:
		main.spawn_ring_fx(global_position + Vector3(0.0, 0.3, 0.0), 2.2, Color("#8fe6ff"), 0.45, 0.14)
		main.spawn_burst(global_position + Vector3(0.0, 0.9, 0.0), Color("#dff4ff"), 14, 3.0, 0.16, 0.4)
		main.play_sfx("portal", -6.0, 1.3)


func _handle_stamina(delta: float) -> void:
	var before := stamina
	if is_running:
		stamina = maxf(0.0, stamina - run_stamina_cost * delta)
		if stamina <= 0.0:
			is_running = false
	elif not is_rolling:
		stamina = minf(max_stamina, stamina + stamina_regen * stamina_regen_mult * delta)
	if not is_equal_approx(before, stamina):
		stamina_changed.emit(stamina, max_stamina)


## Dodge roll: a short dash with invulnerability frames. Costs stamina and has
## a short cooldown.
func try_roll() -> bool:
	if is_dead or is_rolling or roll_cd_timer > 0.0 or stamina < roll_stamina_cost:
		return false
	stamina -= roll_stamina_cost
	is_rolling = true
	is_running = false
	is_gliding = false
	glide_speed = 0.0
	_iframe_dodge_counted = false
	roll_timer = roll_duration
	iframe_timer = roll_iframes
	roll_cd_timer = roll_cooldown
	if _move_dir.length() > 0.1:
		roll_dir = _move_dir.normalized()
	else:
		roll_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	stamina_changed.emit(stamina, max_stamina)
	if main != null:
		main.on_player_roll(roll_dir)
	return true


func _update_animation(delta: float) -> void:
	if model == null or not is_instance_valid(model):
		return
	var procedural: bool = anim_player == null
	if not procedural and action_lock > 0.0:
		return
	if melee_anim_timer > 0.0:
		melee_anim_timer = maxf(0.0, melee_anim_timer - delta)

	# Animation clips for rigged / glb heroes; procedural heroes use the
	# sine and lerp pose below instead.
	if is_rolling:
		_play_loop("run")
		if anim_player:
			anim_player.speed_scale = 1.9
	elif is_sliding or is_gliding:
		_play_loop("run")
		if anim_player:
			anim_player.speed_scale = 0.55
	elif _move_dir.length() > 0.1:
		_play_loop("run")
		if anim_player:
			anim_player.speed_scale = 1.35 if is_running else 1.0
	else:
		_play_loop("idle")
		if anim_player:
			anim_player.speed_scale = 1.0

	# --- Movement blend (0.18 s between idle and run) -----------------------
	var moving: bool = _move_dir.length() > 0.1 and not is_rolling and not is_gliding and not is_sliding
	_anim_move_blend = move_toward(_anim_move_blend, 1.0 if moving else 0.0, delta / 0.18)
	var step_rate: float = clampf(_current_speed * 1.20, 5.0, 12.0)
	var prev_phase := _step_phase
	if moving and _anim_move_blend > 0.12 and _current_speed > 0.4:
		_step_phase += delta * step_rate
	else:
		_step_phase = lerpf(_step_phase, roundf(_step_phase), 1.0 - exp(-8.0 * delta))
	# Foot contact happens at every half step: play the snow crunch and puff
	# exactly in time with the forward leg.
	if int(floor(_step_phase - 0.5)) != int(floor(prev_phase - 0.5)) and _anim_move_blend > 0.35 and main != null:
		var gy: float = Arena.height_at(global_position.x, global_position.z)
		var on_ice_now: bool = Arena.is_ice(global_position.x, global_position.z) and global_position.y <= gy + 0.15
		if not on_ice_now:
			main.play_sfx("run_step", -11.0 if is_running else -15.0, randf_range(0.9, 1.12))
			main.spawn_burst(global_position + Vector3(0.0, 0.08, 0.0) - Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * 0.12, Color("#eaf6ff"), 3, 1.4, 0.11, 0.22)

	# --- Limb targets -------------------------------------------------------
	var leg_l_x := 0.0
	var leg_r_x := 0.0
	var leg_l_z := 0.0
	var leg_r_z := 0.0
	var flip_l_x := 0.0
	var flip_r_x := 0.0
	var lean_x := 0.0
	var lean_z := 0.0
	var twist_y := 0.0
	var bob_y := 0.0
	var lunge_z := 0.0
	var scale_y := 1.0
	var scale_xz := 1.0
	var roll_mode := false
	var roll_angle := 0.0
	var melee_flipper := 0.0

	if is_rolling:
		roll_mode = true
		var p: float = clampf(1.0 - roll_timer / maxf(roll_duration, 0.01), 0.0, 1.0)
		roll_angle = -TAU * p
		# Pivot the roll around the body centre so the hero never sinks
		# into the ground on ramps and terraces.
		var center_h := 0.86
		bob_y = center_h * (1.0 - cos(roll_angle)) - 0.08 * sin(p * PI)
		# Keep the model above ground so it never clips into the terrain.
		bob_y = maxf(0.15, bob_y)
		scale_y = 0.84
		scale_xz = 1.06
		leg_l_x = 0.55
		leg_r_x = 0.55
		flip_l_x = 0.85
		flip_r_x = 0.85
	elif is_sliding or is_gliding:
		lean_x = -0.26
		lean_z = _glide_lean
		leg_l_z = -0.30
		leg_r_z = 0.30
		leg_l_x = 0.08
		leg_r_x = -0.08
		flip_l_x = 0.18
		flip_r_x = 0.18
	else:
		# Run cycle: legs +-35 deg, opposite flippers +-30 deg, 8-12 deg lean.
		var swing: float = sin(_step_phase * PI) * deg_to_rad(35.0) * _anim_move_blend
		leg_l_x = -swing
		leg_r_x = swing
		flip_l_x = swing * (30.0 / 35.0) * _anim_move_blend
		flip_r_x = -swing * (30.0 / 35.0) * _anim_move_blend
		lean_x = 0.16 * _anim_move_blend
		bob_y = absf(sin(_step_phase * PI)) * 0.05 * _anim_move_blend
		# Idle: soft breathing and relaxed flippers.
		var idle_k: float = 1.0 - _anim_move_blend
		bob_y += sin(_time * 2.2) * 0.012 * idle_k
		scale_y = 1.0 + sin(_time * 2.2) * 0.012 * idle_k
		flip_l_x += sin(_time * 1.7) * 0.035 * idle_k
		flip_r_x += sin(_time * 1.7 + 0.5) * 0.035 * idle_k

		# Melee swing: windup, active lunge, recovery.
		if melee_anim_timer > 0.0:
			var total: float = maxf(melee_anim_total, 0.01)
			var elapsed: float = total - melee_anim_timer
			var w_end: float = melee_anim_windup
			var a_end: float = melee_anim_windup + melee_anim_active
			if elapsed < w_end:
				var p: float = elapsed / maxf(melee_anim_windup, 0.001)
				twist_y = -0.38 * p
				lean_x += -0.10 * p
				melee_flipper = -1.35 * p
			elif elapsed < a_end:
				var p: float = clampf((elapsed - w_end) / maxf(melee_anim_active, 0.001), 0.0, 1.0)
				var sw: float = sin(p * PI)
				twist_y = lerpf(-0.38, 0.45, p)
				lean_x += 0.18 * p + 0.08 * sw
				lunge_z = 0.22 * sw
				melee_flipper = lerpf(-1.35, 0.95, p)
			else:
				var p: float = clampf((elapsed - a_end) / maxf(melee_anim_recovery, 0.001), 0.0, 1.0)
				var inv: float = 1.0 - p
				twist_y = 0.45 * inv
				lean_x += 0.18 * inv
				melee_flipper = 0.95 * inv
			flip_r_x += melee_flipper
			if melee_anim_kind != "beak_sword":
				flip_l_x += melee_flipper * 0.55
	_melee_flipper = melee_flipper

	# --- Apply root pose ----------------------------------------------------
	var root_k: float = 1.0 - exp(-14.0 * delta)
	if roll_mode:
		model.rotation.x = roll_angle
		model.rotation.y = 0.0
		model.rotation.z = 0.0
		model.position = Vector3(0.0, bob_y, 0.0)
		model.scale = Vector3(scale_xz, scale_y, scale_xz)
	else:
		model.rotation.x = lerpf(model.rotation.x, lean_x, root_k)
		model.rotation.y = lerp_angle(model.rotation.y, twist_y, 1.0 - exp(-20.0 * delta))
		model.rotation.z = lerpf(model.rotation.z, lean_z, root_k)
		model.position.x = lerpf(model.position.x, 0.0, root_k)
		model.position.y = lerpf(model.position.y, bob_y, 1.0 - exp(-16.0 * delta))
		model.position.z = lerpf(model.position.z, lunge_z, 1.0 - exp(-22.0 * delta))
		model.scale = model.scale.lerp(Vector3(1.0, scale_y, 1.0), 1.0 - exp(-16.0 * delta))

	# --- Apply limb pivots (penguin hero model) -----------------------------
	var pivot_k: float = 1.0 - exp(-18.0 * delta)
	if procedural:
		if leg_l != null and is_instance_valid(leg_l):
			leg_l.rotation.x = lerpf(leg_l.rotation.x, leg_l_x, pivot_k)
			leg_l.rotation.z = lerpf(leg_l.rotation.z, leg_l_z, pivot_k)
		if leg_r != null and is_instance_valid(leg_r):
			leg_r.rotation.x = lerpf(leg_r.rotation.x, leg_r_x, pivot_k)
			leg_r.rotation.z = lerpf(leg_r.rotation.z, leg_r_z, pivot_k)
		if flipper_l != null and is_instance_valid(flipper_l):
			flipper_l.rotation.x = lerpf(flipper_l.rotation.x, flip_l_x, pivot_k)
		if flipper_r != null and is_instance_valid(flipper_r):
			flipper_r.rotation.x = lerpf(flipper_r.rotation.x, flip_r_x, pivot_k)


func _play_loop(logical_name: String) -> void:
	if anim_player == null:
		return
	if current_anim == logical_name and anim_player.is_playing():
		return
	var resolved := _resolve_animation(logical_name)
	if resolved == "":
		return
	current_anim = logical_name
	anim_player.play(resolved, 0.12, 1.0)


func _play_action(logical_name: String, speed: float, lock_time: float) -> void:
	if anim_player == null:
		return
	var resolved := _resolve_animation(logical_name)
	if resolved == "":
		return
	current_anim = logical_name
	anim_player.play(resolved, 0.04, speed)
	action_lock = lock_time


func is_moving() -> bool:
	return not is_dead and _move_dir.length() > 0.1


# ---------------------------------------------------------------------------
# Fish Launcher
# ---------------------------------------------------------------------------

func trigger_hit_stop(duration: float) -> void:
	hit_stop_timer = maxf(hit_stop_timer, clampf(duration, 0.03, 0.05))


## True once per roll: an enemy hit was fully avoided by the roll i-frames.
func note_iframe_dodge() -> bool:
	if iframe_timer <= 0.0 or _iframe_dodge_counted:
		return false
	_iframe_dodge_counted = true
	return true


func play_melee_swing(dir: Vector3, kind: String = "beak_sword", windup: float = 0.08, active: float = 0.10, recovery: float = 0.12) -> void:
	melee_anim_kind = kind
	melee_anim_dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	melee_anim_windup = clampf(windup, 0.06, 0.1)
	melee_anim_active = clampf(active, 0.08, 0.12)
	melee_anim_recovery = clampf(recovery, 0.1, 0.15)
	melee_anim_total = melee_anim_windup + melee_anim_active + melee_anim_recovery
	melee_anim_timer = melee_anim_total
	_melee_flipper = 0.0
	if kind == "beak_sword" and dir.length_squared() > 0.0001:
		# Slight turn of the hero toward the sword swing.
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 0.45)


func _fire_at_targets() -> void:
	if main == null:
		return
	var shot_count := 1 + extra_projectiles
	var targets: Array = main.get_enemies_in_range(global_position, GameConfig.WEAPON_RANGE * weapon_range_mult)
	if targets.is_empty():
		return
	var origin: Vector3 = global_transform * MUZZLE_LOCAL
	var origin_aim := global_position + Vector3(0.0, 1.0, 0.0)
	var primary_dir: Vector3 = targets[0].global_position - origin_aim
	primary_dir.y = 0.0
	primary_dir = primary_dir.normalized()
	var damage: float = GameConfig.WEAPON_DAMAGE * total_damage_mult() * fish_damage_mult
	var side_offsets := [0.0, 0.07, -0.07, 0.14, -0.14, 0.21, -0.21, 0.28, -0.28, 0.35, -0.35]

	for i in shot_count:
		var aim_enemy = targets[i] if i < targets.size() else targets[0]
		var dir := primary_dir
		if aim_enemy != null:
			dir = aim_enemy.global_position - origin_aim
			dir.y = 0.0
			if dir.length() < 0.05:
				dir = primary_dir
			dir = dir.normalized()
		# More fish than targets: fan the extras slightly around the primary fish
		# while they all home in on a target.
		if i >= targets.size():
			var ang: float = side_offsets[(i - targets.size() + 1) % side_offsets.size()]
			dir = primary_dir.rotated(Vector3.UP, ang)
		main.spawn_fish(origin, dir, damage, pierce, i, aim_enemy, pierce_chance, bounce_enemy, bounce_wall)

	main.on_weapon_fired()
	main.on_muzzle_fx(origin)
	var anim_speed := clampf(0.8 + 0.25 * attack_speed_mult, 0.9, 2.2)
	_play_action("attack", anim_speed, 0.24)
	# Face the primary target smoothly so the body never snaps instantly.
	if targets.size() > 0:
		var to_t: Vector3 = targets[0].global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(to_t.x, to_t.z), 0.4)


# ---------------------------------------------------------------------------
# Damage, healing, XP and upgrades
# ---------------------------------------------------------------------------

func get_mitigated_damage(raw: float) -> float:
	if raw <= 0.0:
		return 0.0
	if armor <= 0.0:
		return raw
	return maxf(raw - armor, raw * 0.15)


func take_damage(amount: float, contact: bool = false) -> bool:
	if is_dead or iframe_timer > 0.0 or amount <= 0.0:
		return false
	# A direct enemy touch ignores hurt i-frames, so a whole crowd hits at once.
	if invuln_timer > 0.0 and not contact:
		return false
	no_damage_time = 0.0
	_no_damage_flag_sent = false
	# The shield takes the hit before HP.
	if shield > 0.0:
		var absorbed: float = minf(shield, amount)
		shield -= absorbed
		amount -= absorbed
		if shield <= 0.0:
			shield = 0.0
		if amount <= 0.0:
			if not contact:
				invuln_timer = GameConfig.HURT_INVULNERABILITY
			_trigger_flash(0.07)
			_play_action("hit", 1.15, 0.15)
			stats_changed.emit()
			return true
	hp = maxf(0.0, hp - amount)
	if not contact:
		invuln_timer = GameConfig.HURT_INVULNERABILITY
	_trigger_flash(0.11)
	_play_action("hit", 1.25, 0.2)
	hp_changed.emit(hp, max_hp)
	stats_changed.emit()
	if hp <= 0.0:
		if revive_charges > 0:
			revive_charges -= 1
			hp = max_hp * 0.5
			invuln_timer = 2.5
			_trigger_flash(0.35)
			hp_changed.emit(hp, max_hp)
			stats_changed.emit()
		else:
			_die()
	return true


## Damage over time (poison): ignores armor and invulnerability frames.
func take_dot_damage(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	no_damage_time = 0.0
	hp = maxf(0.0, hp - amount)
	flash_overlay_until = maxf(flash_overlay_until, 0.04)
	hp_changed.emit(hp, max_hp)
	stats_changed.emit()
	if hp <= 0.0:
		_die()


func apply_slow(factor: float, time: float) -> void:
	if is_dead:
		return
	if slow_timer <= 0.0:
		slow_factor = clampf(factor, 0.25, 1.0)
	else:
		slow_factor = minf(slow_factor, clampf(factor, 0.25, 1.0))
	slow_timer = maxf(slow_timer, time)


func apply_poison(dps: float, time: float) -> void:
	if is_dead:
		return
	if poison_time <= 0.0:
		poison_dps = dps
		poison_tick = 0.5
	else:
		poison_dps = maxf(poison_dps, dps)
	poison_time = maxf(poison_time, time)


func _refresh_shield(refill: bool = false) -> void:
	shield_max = maxf(0.0, shield_base * shield_mult)
	if refill:
		shield = shield_max
	elif shield > shield_max:
		shield = shield_max


func heal(amount: float) -> float:
	if is_dead:
		return 0.0
	amount *= 1.0 + heal_bonus
	var before := hp
	hp = minf(max_hp, hp + amount)
	hp_changed.emit(hp, max_hp)
	stats_changed.emit()
	return hp - before


## Called on every new level: restores health and fires the green heal FX.
## Returns the amount actually restored.
func on_level_up() -> float:
	if is_dead:
		return 0.0
	var restored := heal(levelup_heal)
	level_up.emit(level)
	return restored


func add_xp(amount: int) -> int:
	if is_dead:
		return 0
	xp += int(round(float(amount) * xp_mult * weather_xp_mult))
	var gained := 0
	while xp >= GameConfig.xp_needed(level):
		xp -= GameConfig.xp_needed(level)
		level += 1
		gained += 1
	stats_changed.emit()
	return gained


func apply_upgrade(id: String) -> void:
	upgrade_counts[id] = int(upgrade_counts.get(id, 0)) + 1
	match id:
		"damage":
			damage_mult *= 1.10
		"attack_speed":
			attack_speed_mult *= 1.15
		"max_hp":
			max_hp += 20.0
			hp = minf(max_hp, hp + 20.0)
			hp_changed.emit(hp, max_hp)
		"move_speed":
			move_speed *= 1.10
		"projectiles":
			extra_projectiles += 1
		"pierce":
			pierce += 1
		"pickup":
			pickup_radius *= 1.30
	stats_changed.emit()


## Passive item from a chest. Bonuses last for the whole run and stack.
## Damage multiplier including the cursed-snowman debuff (-20% damage).
func total_damage_mult() -> float:
	return damage_mult * (GameConfig.CURSED_DAMAGE_MULT if curse_timer > 0.0 else 1.0)


func apply_curse(time: float) -> void:
	curse_timer = maxf(curse_timer, time)


func apply_passive(item_id: String) -> void:
	var def: Dictionary = GameConfig.find_item(item_id)
	if def.is_empty():
		return
	item_counts[item_id] = int(item_counts.get(item_id, 0)) + 1
	_apply_effect(String(def.get("effect", "")), float(def.get("value", 0.0)), float(def.get("value2", 0.0)))
	stats_changed.emit()


## Unique weapon upgrade from a level-up card (see GameConfig.WEAPON_UPGRADES).
func apply_weapon_upgrade(upgrade_id: String) -> bool:
	var def: Dictionary = {}
	for entry in GameConfig.WEAPON_UPGRADES:
		if String(entry["id"]) == upgrade_id:
			def = entry
			break
	if def.is_empty():
		return false
	upgrade_counts[upgrade_id] = int(upgrade_counts.get(upgrade_id, 0)) + 1
	var effects: Dictionary = def.get("effects", {})
	for effect in effects:
		_apply_effect(String(effect), float(effects[effect]))
	stats_changed.emit()
	return true


## Equipment from a level-up card. The hero has one slot: the first call takes
## the item, every next call with the same id improves it by one level.
func apply_equipment(id: String) -> bool:
	var def: Dictionary = GameConfig.find_equipment(id)
	if def.is_empty():
		return false
	if equipment_id != "" and equipment_id != id:
		return false
	equipment_id = id
	equipment_level += 1
	var stats: Dictionary = def.get("stats", {})
	for effect in stats:
		_apply_effect(String(effect), float(stats[effect]))
	stats_changed.emit()
	return true


## Shared stat handler for passive items, equipment and weapon upgrades.
func _apply_effect(effect: String, value: float, value2: float = 0.0) -> void:
	match effect:
		"fish_damage":
			fish_damage_mult *= 1.0 + value
		"damage":
			damage_mult *= 1.0 + value
		"max_stamina":
			max_stamina += value
			stamina = minf(max_stamina, stamina + value)
			stamina_changed.emit(stamina, max_stamina)
		"roll_stamina":
			roll_stamina_cost = maxf(4.0, roll_stamina_cost * (1.0 - value))
		"roll_cooldown":
			roll_cooldown = maxf(0.15, roll_cooldown * (1.0 - value))
		"xp_gain":
			xp_mult *= 1.0 + value
		"pierce":
			pierce += int(round(value))
		"projectiles":
			extra_projectiles += int(round(value))
		"levelup_heal":
			levelup_heal += value
		"giant_heart":
			max_hp += value
			hp = minf(max_hp, hp + value)
			armor += value2
			hp_changed.emit(hp, max_hp)
		"royal_feather":
			damage_mult *= 1.15
			attack_speed_mult *= 1.10
			max_hp += value
			hp = minf(max_hp, hp + value)
			hp_changed.emit(hp, max_hp)
		"move_speed":
			move_speed *= 1.0 + value
		"max_hp":
			max_hp += value
			hp = minf(max_hp, hp + value)
			hp_changed.emit(hp, max_hp)
		"crit":
			crit_chance += value
		"crit_damage":
			crit_mult_bonus += value
		"armor":
			armor += value
		"pickup":
			pickup_radius *= 1.0 + value
		"attack_speed":
			attack_speed_mult *= 1.0 + value
		"pierce_chance":
			pierce_chance = minf(1.0, pierce_chance + value)
		"regen":
			regen += value
		"luck":
			luck += value
		"range":
			weapon_range_mult *= 1.0 + value
			projectile_speed_mult *= 1.0 + value
		"golden_fish":
			damage_mult *= 1.25
			attack_speed_mult *= 1.10
		"coin_gain":
			coin_gain_mult *= 1.0 + value
		"dodge":
			dodge_chance = minf(0.5, dodge_chance + value)
		"kill_heal":
			kill_heal += value
		"ability_rate":
			ability_rate += value
		"ability_damage":
			ability_damage += value
		"slow_hit":
			slow_on_hit = maxf(slow_on_hit, value)
		"stamina_regen":
			stamina_regen_mult *= 1.0 + value
		"roll_iframes":
			roll_iframes += value
		"thorns":
			thorns += value
		"elite_damage":
			elite_damage += value
		"death_bomb":
			death_bomb += value
		"revive":
			revive_charges += int(round(value))
		"heal_bonus":
			heal_bonus += value
		"regen_mult":
			regen_mult *= 1.0 + value
		"lifesteal":
			lifesteal += value
		"thorns_freeze":
			thorns_freeze += value
		"bounce_enemy":
			bounce_enemy += int(round(value))
		"bounce_wall":
			bounce_wall += int(round(value))
		"shield":
			shield_base += value
			_refresh_shield(true)
		"shield_regen":
			shield_regen += value
			shield_base += value2
			_refresh_shield(true)
		"shield_mult":
			shield_mult += value
			shield_base += value2
			_refresh_shield(true)
		"extra_jumps":
			extra_jumps += int(round(value))
			air_jumps_left = extra_jumps
		"poison_hit":
			poison_on_hit += int(round(value))
		"dot_damage":
			dot_damage_bonus += value
		"poison_damage":
			poison_damage_bonus += value
		"burn_hit":
			burn_dps += value
		"shock_hit":
			shock_dps += value
		"dot_overload":
			dot_overload += value
		"rockets":
			if rockets <= 0:
				rockets = 5
			else:
				rockets += int(round(value))


## Reverses one passive item effect (used by the microwave exchange).
func _remove_effect(effect: String, value: float, value2: float = 0.0) -> void:
	match effect:
		"fish_damage":
			fish_damage_mult /= maxf(0.01, 1.0 + value)
		"damage":
			damage_mult /= maxf(0.01, 1.0 + value)
		"max_stamina":
			max_stamina -= value
			stamina = minf(max_stamina, stamina)
			stamina_changed.emit(stamina, max_stamina)
		"roll_stamina":
			roll_stamina_cost = maxf(4.0, roll_stamina_cost / maxf(0.05, 1.0 - value))
		"roll_cooldown":
			roll_cooldown = roll_cooldown / maxf(0.05, 1.0 - value)
		"xp_gain":
			xp_mult /= maxf(0.01, 1.0 + value)
		"pierce":
			pierce = maxi(0, pierce - int(round(value)))
		"projectiles":
			extra_projectiles = maxi(0, extra_projectiles - int(round(value)))
		"levelup_heal":
			levelup_heal -= value
		"giant_heart":
			max_hp -= value
			armor -= value2
			_hp_clamp()
		"royal_feather":
			damage_mult /= 1.15
			attack_speed_mult /= 1.10
			max_hp -= value
			_hp_clamp()
		"move_speed":
			move_speed /= maxf(0.01, 1.0 + value)
		"max_hp":
			max_hp -= value
			_hp_clamp()
		"crit":
			crit_chance -= value
		"crit_damage":
			crit_mult_bonus = maxf(0.0, crit_mult_bonus - value)
		"armor":
			armor -= value
		"pickup":
			pickup_radius /= maxf(0.01, 1.0 + value)
		"attack_speed":
			attack_speed_mult /= maxf(0.01, 1.0 + value)
		"pierce_chance":
			pierce_chance = maxf(0.0, pierce_chance - value)
		"regen":
			regen -= value
		"luck":
			luck -= value
		"range":
			weapon_range_mult /= maxf(0.01, 1.0 + value)
			projectile_speed_mult /= maxf(0.01, 1.0 + value)
		"golden_fish":
			damage_mult /= 1.25
			attack_speed_mult /= 1.10
		"coin_gain":
			coin_gain_mult /= maxf(0.01, 1.0 + value)
		"dodge":
			dodge_chance = maxf(0.0, dodge_chance - value)
		"kill_heal":
			kill_heal -= value
		"ability_rate":
			ability_rate -= value
		"ability_damage":
			ability_damage -= value
		"slow_hit":
			slow_on_hit = 0.0
			for id in item_counts:
				var d: Dictionary = GameConfig.PASSIVE_ITEMS.get(id, {})
				if String(d.get("effect", "")) == "slow_hit":
					slow_on_hit = maxf(slow_on_hit, float(d.get("value", 0.0)))
		"stamina_regen":
			stamina_regen_mult /= maxf(0.01, 1.0 + value)
		"roll_iframes":
			roll_iframes -= value
		"thorns":
			thorns -= value
		"elite_damage":
			elite_damage -= value
		"death_bomb":
			death_bomb -= value
		"revive":
			revive_charges = maxi(0, revive_charges - int(round(value)))
		"heal_bonus":
			heal_bonus -= value
		"regen_mult":
			regen_mult /= maxf(0.01, 1.0 + value)
		"lifesteal":
			lifesteal -= value
		"thorns_freeze":
			thorns_freeze -= value
		"bounce_enemy":
			bounce_enemy = maxi(0, bounce_enemy - int(round(value)))
		"bounce_wall":
			bounce_wall = maxi(0, bounce_wall - int(round(value)))
		"shield":
			shield_base -= value
			_refresh_shield()
		"shield_regen":
			shield_regen -= value
			shield_base -= value2
			_refresh_shield()
		"shield_mult":
			shield_mult -= value
			shield_base -= value2
			_refresh_shield()
		"extra_jumps":
			extra_jumps = maxi(0, extra_jumps - int(round(value)))
			air_jumps_left = mini(air_jumps_left, extra_jumps)
		"poison_hit":
			poison_on_hit = maxi(0, poison_on_hit - int(round(value)))
		"dot_damage":
			dot_damage_bonus -= value
		"poison_damage":
			poison_damage_bonus -= value
		"burn_hit":
			burn_dps -= value
		"shock_hit":
			shock_dps -= value
		"dot_overload":
			dot_overload -= value
		"rockets":
			if rockets <= 5:
				rockets = 0
			else:
				rockets -= int(round(value))


func _hp_clamp() -> void:
	max_hp = maxf(1.0, max_hp)
	hp = minf(hp, max_hp)
	hp_changed.emit(hp, max_hp)


## Removes one copy of a passive item and reverses its effect.
func remove_passive(item_id: String) -> bool:
	if int(item_counts.get(item_id, 0)) <= 0:
		return false
	var def: Dictionary = GameConfig.find_item(item_id)
	if def.is_empty():
		return false
	item_counts[item_id] = int(item_counts[item_id]) - 1
	if int(item_counts[item_id]) <= 0:
		item_counts.erase(item_id)
	_remove_effect(String(def.get("effect", "")), float(def.get("value", 0.0)), float(def.get("value2", 0.0)))
	stats_changed.emit()
	return true


func get_current_damage() -> float:
	return GameConfig.WEAPON_DAMAGE * total_damage_mult() * fish_damage_mult


func get_current_fire_rate() -> float:
	return GameConfig.WEAPON_SHOTS_PER_SECOND * attack_speed_mult


func _trigger_flash(duration: float) -> void:
	flash_overlay_until = duration
	_update_iframe_overlay()


func _update_flash() -> void:
	if flash_overlay_until <= 0.0:
		return
	flash_overlay_until -= get_physics_process_delta_time()
	if flash_overlay_until <= 0.0:
		flash_overlay_until = 0.0
		_update_iframe_overlay()


## While roll i-frames are active the hero flickers with a soft icy-blue
## outline instead of disappearing.
func _update_iframe_overlay() -> void:
	var overlay: Material = null
	if flash_overlay_until > 0.0:
		overlay = flash_material
	elif (iframe_timer > 0.0 or is_rolling) and _iframe_mat != null:
		var pulse: float = 0.5 + 0.5 * sin(_time * 34.0)
		_iframe_mat.albedo_color = Color(0.35, 0.78, 1.0, 0.24 + 0.22 * pulse)
		overlay = _iframe_mat
	for mesh in mesh_instances:
		if is_instance_valid(mesh):
			mesh.material_overlay = overlay


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	hp = 0.0
	action_lock = 999.0
	# Keep processing while the tree is paused so the death clip plays out.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if hero_ring:
		hero_ring.visible = false
	_play_action("death", 1.0, 999.0)
	stats_changed.emit()
	died.emit()
