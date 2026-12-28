class_name Enemy
extends Node3D
## Arena enemy shared by all kinds, including minibosses and modified mobs.
## Supports object pooling: after the death squash the node is hidden and
## returned to GameMain, then respawned for the same `kind`.

static var _ring_mesh_cache := {}
static var _marker_mat_cache := {}
static var _overlay_mat_cache := {}
static var _blob_shadow_mesh: QuadMesh
static var _blob_shadow_mat: StandardMaterial3D

var main
var kind := "slime"
var data: Dictionary = {}
var enemy_id := 0
var base_max_hp := 20.0
var base_damage := 5.0
var move_speed := 2.0
var xp_value := 5
var radius := 0.55
var contact_padding := 0.42
var attack_interval := 0.8
var fx_color := Color.WHITE

# Modifiers and scaling.
var modifier := ""
var carries_chest := false
var is_elite := false
var is_boss := false
var is_boss_copy := false
var boss_copy_index := 0
var boss_phase := 0
var fall_speed := 0.0
var hp_mult := 1.0
var damage_mult := 1.0
var xp_mult := 1.0
var scale_mult := 1.0
var hp := 20.0
var hp_ratio := 1.0
var slow_timer := 0.0
var slow_factor := 1.0
# Damage over time debuffs (from passive items).
var poison_stacks := 0
var poison_time := 0.0
var burn_time := 0.0
var burn_dps := 0.0
var shock_time := 0.0
var shock_dps := 0.0
var dot_accum := 0.0
var stun_timer := 0.0

var alive := true
var spawn_time := 0.0
var spawn_duration := 0.26
var attack_cd := 0.0
var flash_timer := 0.0

# Movement specials.
var dash_timer := 0.0
var dash_cd := 1.5
var charge_timer := 0.0
var charge_cd := 3.0
var electric_cd := 2.0
var fire_trail_timer := 0.2
var wall_side := 1.0
var wall_timer := 0.0
var ice_vel := Vector3.ZERO
var shield_charges := 0
var throw_cd := 0.0
var summon_cd := 0.0
var telegraph_timer := 0.0
var telegraph_kind := ""
var _telegraph_mat: StandardMaterial3D

# Visuals.
var model: Node3D
var anim_player: AnimationPlayer
var mesh_instances: Array[MeshInstance3D] = []
var shield_parts: Array = []
var flash_material: StandardMaterial3D
var _elite_overlay: StandardMaterial3D
var _modifier_nodes: Array[Node3D] = []
var _ring_node: MeshInstance3D
var _crown_node: Node3D
var _crown_base_y := 1.3
var _blob_shadow: MeshInstance3D
var _model_base_scale := 1.0
var _body_size_variation := 1.0
var bob_phase := 0.0
var _time := 0.0
var last_damage_time := 0.0
var _tp_rng := RandomNumberGenerator.new()


func setup(p_main, p_kind: String, p_id: int, p_scale: float, shared_flash: StandardMaterial3D, p_modifier: String = "", p_carries_chest: bool = false) -> void:
	main = p_main
	kind = p_kind
	data = GameConfig.ENEMIES[kind]
	flash_material = shared_flash
	_build_model()
	_begin(p_id, p_scale, p_modifier, p_carries_chest)


## Reuses an existing pooled node of the same kind.
func respawn(p_main, p_id: int, p_scale: float, p_modifier: String, shared_flash: StandardMaterial3D, p_carries_chest: bool = false) -> void:
	main = p_main
	flash_material = shared_flash
	_begin(p_id, p_scale, p_modifier, p_carries_chest)


func _begin(p_id: int, p_scale: float, p_modifier: String, p_carries_chest: bool = false) -> void:
	enemy_id = p_id
	carries_chest = false if bool(data.get("boss", false)) else p_carries_chest
	fall_speed = 0.0
	scale_mult = p_scale
	base_max_hp = float(data["hp"])
	base_damage = float(data["damage"]) * GameConfig.ENEMY_DAMAGE_MULT
	move_speed = float(data["speed"])
	radius = float(data["radius"])
	contact_padding = float(data["contact_padding"])
	attack_interval = float(data["attack_interval"])
	fx_color = data["fx_color"]
	is_boss = bool(data.get("boss", false))
	boss_phase = 0
	modifier = "" if is_boss else p_modifier
	hp_mult = 1.0
	damage_mult = 1.0
	xp_mult = 1.0
	is_elite = false
	if is_boss:
		is_elite = true
	elif modifier != "":
		var mod: Dictionary = GameConfig.MODIFIERS.get(modifier, {})
		xp_mult = float(mod.get("xp_mult", 2.0))
		if modifier == "elite":
			is_elite = true
			hp_mult = GameConfig.ELITE_HP_MULT
			damage_mult = GameConfig.ELITE_DAMAGE_MULT
			xp_mult = GameConfig.ELITE_XP_MULT
		elif modifier == "altar":
			# Altar pack member: strong and clearly marked (counts as an elite).
			is_elite = true
			hp_mult = GameConfig.ALTAR_PACK_HP_MULT
			damage_mult = GameConfig.ALTAR_PACK_DAMAGE_MULT
			xp_mult = GameConfig.ALTAR_PACK_XP_MULT
	# Levels 2 and 3: enemies are 3x stronger.
	if main != null and main.level >= 2 and main.level <= 3:
		hp_mult *= 3.0
		damage_mult *= 3.0
	# Global difficulty: every enemy has twice the HP and deals twice the damage.
	hp_mult *= GameConfig.ENEMY_HP_MULT
	xp_value = int(round(float(data["xp"]) * xp_mult))
	hp_ratio = 1.0
	hp = _max_hp_now()

	alive = true
	spawn_time = 0.0
	attack_cd = fmod(float(p_id) * 0.19, 0.4)
	dash_timer = 0.0
	dash_cd = 0.8 + fmod(float(p_id) * 0.37, 1.5)
	charge_timer = 0.0
	charge_cd = 2.4 + fmod(float(p_id) * 0.31, 1.6)
	electric_cd = 1.4 + fmod(float(p_id) * 0.43, 1.2)
	fire_trail_timer = 0.15
	slow_timer = 0.0
	slow_factor = 1.0
	_reset_dots()
	flash_timer = 0.0
	wall_side = 1.0 if p_id % 2 == 0 else -1.0
	wall_timer = 0.0
	ice_vel = Vector3.ZERO
	_time = 0.0
	bob_phase = float(p_id) * 1.618
	shield_charges = int(data.get("shield_charges", 0))
	_update_shield_visual()
	throw_cd = 0.5 + fmod(float(p_id) * 0.31, 1.0)
	summon_cd = 1.0 + fmod(float(p_id) * 0.27, 1.0)
	telegraph_timer = 0.0
	telegraph_kind = ""
	if _telegraph_mat == null:
		# Attack windup highlight (bright additive orange overlay).
		_telegraph_mat = StandardMaterial3D.new()
		_telegraph_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_telegraph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_telegraph_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_telegraph_mat.albedo_color = Color(1.0, 0.62, 0.2, 0.55)

	_clear_modifier_visuals()
	if is_boss:
		var boss_tint := Color(0.0, 0.0, 0.0, 0.0)
		if kind == GameConfig.ENEMY_ICE_COLOSS:
			boss_tint = Color(fx_color.r, fx_color.g, fx_color.b, 0.3)
		_elite_overlay = _get_overlay_material(true, boss_tint)
	elif modifier == "altar":
		# Violet glow on the body marks an altar pack member.
		_elite_overlay = _get_overlay_material(false, Color(0.82, 0.32, 1.0, 0.55))
	elif is_elite:
		_elite_overlay = _get_overlay_material(false)
	elif modifier == "golden":
		# Golden mob: warm golden glow on the body.
		_elite_overlay = _get_overlay_material(false, Color(1.0, 0.78, 0.20, 0.5))
	elif modifier == "blue":
		# Blue mob: cold blue glow on the body.
		_elite_overlay = _get_overlay_material(false, Color(0.20, 0.55, 1.0, 0.55))
	else:
		_elite_overlay = null
	scale = Vector3(0.02, 0.02, 0.02)
	rotation = Vector3.ZERO
	# Golems and slimes come in different sizes: a small, medium or big body.
	_body_size_variation = 1.0
	if kind == GameConfig.ENEMY_GOLEM or kind == GameConfig.ENEMY_ICE_GOLEM:
		_body_size_variation = 0.80 + 0.13 * float((p_id * 3 + 1) % 4)
	elif kind == GameConfig.ENEMY_SLIME or kind == GameConfig.ENEMY_SLIME_DIVIDER:
		_body_size_variation = 0.9 + 0.08 * float((p_id * 5 + 2) % 4)
	if model != null:
		model.scale = _model_base_scale * Vector3.ONE * _body_size_variation
	visible = true
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_physics_process(true)
	if model:
		model.rotation = Vector3.ZERO
		model.position = Vector3.ZERO
	_build_modifier_visuals()
	_apply_overlay()
	_play_spawn_animation()


func _max_hp_now() -> float:
	return maxf(0.001, base_max_hp * scale_mult * hp_mult)


func _build_model() -> void:
	var scene_path := String(data.get("scene", ""))
	if scene_path == "":
		# Procedural model for enemy kinds without a .glb asset.
		model = EnemyModelFactory.build(kind)
		add_child(model)
		_model_base_scale = float(data.get("model_scale", 1.0))
		model.scale = Vector3.ONE * _model_base_scale
		anim_player = null
		mesh_instances.clear()
		_collect_meshes(model)
		_collect_shield_parts()
		var p_boss := bool(data.get("boss", false))
		for mi in mesh_instances:
			if mi != null:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if p_boss else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not p_boss:
			_add_blob_shadow()
		return
	model = load(scene_path).instantiate()
	add_child(model)
	var model_scale := float(data.get("model_scale", 1.0))
	_model_base_scale = model_scale
	model.scale = Vector3.ONE * model_scale
	anim_player = _find_animation_player(model)
	mesh_instances.clear()
	_collect_meshes(model)
	_collect_shield_parts()
	# Regular mobs skip the real shadow pass (too costly with 200+ enemies);
	# a flat blob shadow grounds them instead. Bosses keep real shadows.
	var boss := bool(data.get("boss", false))
	for mi in mesh_instances:
		if mi != null:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if boss else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not boss:
		_add_blob_shadow()


func _collect_shield_parts() -> void:
	shield_parts.clear()
	if model == null:
		return
	for child in model.get_children():
		if child is MeshInstance3D and bool(child.get_meta("shield_part", false)):
			shield_parts.append(child)


func _update_shield_visual() -> void:
	for part in shield_parts:
		if part != null and is_instance_valid(part):
			part.visible = shield_charges > 0


static func _get_blob_shadow_mesh() -> QuadMesh:
	if _blob_shadow_mesh == null:
		_blob_shadow_mesh = QuadMesh.new()
		_blob_shadow_mesh.size = Vector2(1.0, 1.0)
	return _blob_shadow_mesh


static func _get_blob_shadow_mat() -> StandardMaterial3D:
	if _blob_shadow_mat == null:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		grad.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.width = 64
		tex.height = 64
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.04, 0.11, 0.24, 0.4)
		mat.albedo_texture = tex
		mat.disable_receive_shadows = true
		_blob_shadow_mat = mat
	return _blob_shadow_mat


func _add_blob_shadow() -> void:
	_blob_shadow = MeshInstance3D.new()
	_blob_shadow.name = "BlobShadow"
	_blob_shadow.mesh = _get_blob_shadow_mesh()
	_blob_shadow.material_override = _get_blob_shadow_mat()
	_blob_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blob_shadow.rotation.x = -PI * 0.5
	var s := float(data.get("radius", 0.55)) * 2.5
	_blob_shadow.scale = Vector3(s, s, s)
	_blob_shadow.position = Vector3(0.0, 0.04, 0.0)
	add_child(_blob_shadow)


func _play_spawn_animation() -> void:
	if anim_player == null:
		return
	var anim_name := String(data["animation"])
	var resolved := _resolve_animation(anim_name)
	if resolved == "":
		return
	var anim := anim_player.get_animation(resolved)
	if anim:
		anim.loop_mode = Animation.LOOP_LINEAR
	# Manual advancing lets _physics_process throttle the clip update rate.
	anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim_player.play(resolved, 0.0, float(data.get("anim_speed", 1.0)))
	if anim:
		anim_player.seek(fmod(bob_phase, 0.9) * anim.length, true)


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
	for candidate in anim_player.get_animation_list():
		if String(candidate).to_lower().contains(logical_name):
			return candidate
	return ""


func _collect_meshes(root: Node) -> void:
	if root is MeshInstance3D:
		mesh_instances.append(root)
	for child in root.get_children():
		_collect_meshes(child)


# ---------------------------------------------------------------------------
# Modifier visuals
# ---------------------------------------------------------------------------

static func _get_ring_mesh(inner_radius: float, thickness: float) -> TorusMesh:
	var key := "%.2f_%.2f" % [inner_radius, thickness]
	if not _ring_mesh_cache.has(key):
		var torus := TorusMesh.new()
		torus.inner_radius = inner_radius
		torus.outer_radius = inner_radius + thickness
		torus.rings = 28
		torus.ring_segments = 6
		_ring_mesh_cache[key] = torus
	return _ring_mesh_cache[key]


static func _get_marker_material(color: Color) -> StandardMaterial3D:
	var key := color.to_html(false)
	if not _marker_mat_cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.roughness = 0.25
		mat.metallic = 0.35
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.7
		_marker_mat_cache[key] = mat
	return _marker_mat_cache[key]


static func _get_overlay_material(boss: bool, tint_color: Color = Color(0.0, 0.0, 0.0, 0.0)) -> StandardMaterial3D:
	var tinted: bool = tint_color.a > 0.0
	var key := "boss" if boss else "elite"
	if tinted:
		key = ("boss_%s" if boss else "tint_%s") % tint_color.to_html(false)
	if not _overlay_mat_cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if tinted:
			# Coloured boss aura (the Ice Colossus glows icy blue).
			mat.albedo_color = Color(tint_color.r, tint_color.g, tint_color.b, tint_color.a)
		elif boss:
			mat.albedo_color = Color(1.0, 0.52, 0.18, 0.27)
		else:
			mat.albedo_color = Color(1.0, 0.80, 0.36, 0.23)
		_overlay_mat_cache[key] = mat
	return _overlay_mat_cache[key]


func _add_ring(inner_radius: float, thickness: float, color: Color) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	ring.name = "ModifierRing"
	ring.mesh = _get_ring_mesh(inner_radius, thickness)
	ring.material_override = _get_marker_material(color)
	ring.position = Vector3(0.0, 0.048, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	_modifier_nodes.append(ring)
	return ring


func _add_second_ring(inner_radius: float, thickness: float, color: Color) -> void:
	_add_ring(inner_radius, thickness, color)


func _add_crown(big: bool) -> void:
	var crown := Node3D.new()
	crown.name = "Crown"
	var s := 1.35 if big else 0.82
	var gold := _get_marker_material(Color("#ffd166"))

	var band := MeshInstance3D.new()
	var band_mesh := CylinderMesh.new()
	band_mesh.top_radius = 0.23
	band_mesh.bottom_radius = 0.29
	band_mesh.height = 0.18
	band_mesh.radial_segments = 10
	band_mesh.rings = 1
	band.mesh = band_mesh
	band.material_override = gold
	band.scale = Vector3.ONE * s
	crown.add_child(band)

	var spike_mesh := CylinderMesh.new()
	spike_mesh.top_radius = 0.0
	spike_mesh.bottom_radius = 0.07
	spike_mesh.height = 0.24
	spike_mesh.radial_segments = 4
	spike_mesh.rings = 1
	for i in 5:
		var a := TAU * float(i) / 5.0
		var spike := MeshInstance3D.new()
		spike.mesh = spike_mesh
		spike.material_override = gold
		spike.scale = Vector3.ONE * s
		spike.position = Vector3(cos(a) * 0.25 * s, 0.17 * s, sin(a) * 0.25 * s)
		spike.rotation.y = -a
		crown.add_child(spike)

	var gem := MeshInstance3D.new()
	var gem_mesh := SphereMesh.new()
	gem_mesh.radius = 0.065
	gem_mesh.height = 0.13
	gem_mesh.radial_segments = 8
	gem_mesh.rings = 4
	gem.mesh = gem_mesh
	gem.material_override = _get_marker_material(Color("#ff5c6c") if big else Color("#6fd6ff"))
	gem.position = Vector3(0.0, 0.02 * s, 0.29 * s)
	gem.scale = Vector3.ONE * s
	crown.add_child(gem)

	_crown_base_y = float(data.get("marker_y", 1.3)) + (0.08 if big else 0.0)
	crown.position = Vector3(0.0, _crown_base_y, 0.0)
	add_child(crown)
	_modifier_nodes.append(crown)
	_crown_node = crown


func _build_modifier_visuals() -> void:
	if is_boss:
		_ring_node = _add_ring(radius * 1.02, 0.16, Color("#ff8a3d"))
		_add_ring(radius * 0.72, 0.09, Color("#ffd166"))
		_add_crown(true)
		return
	if modifier == "":
		return
	var info: Dictionary = GameConfig.MODIFIERS.get(modifier, {})
	var color: Color = info.get("color", Color.WHITE)
	_ring_node = _add_ring(radius * 0.96, 0.10, color)
	if modifier == "elite" or modifier == "golden" or modifier == "altar":
		_add_crown(false)
	if modifier == "blue":
		_add_second_ring(radius * 0.68, 0.08, Color("#a8dcff"))
	elif modifier == "altar":
		_add_second_ring(radius * 0.68, 0.09, Color("#ff8ad1"))


func _clear_modifier_visuals() -> void:
	for node in _modifier_nodes:
		if node != null and is_instance_valid(node):
			if node.get_parent() == self:
				remove_child(node)
			node.queue_free()
	_modifier_nodes.clear()
	_ring_node = null
	_crown_node = null


func _reset_dots() -> void:
	poison_stacks = 0
	poison_time = 0.0
	burn_time = 0.0
	burn_dps = 0.0
	shock_time = 0.0
	shock_dps = 0.0
	dot_accum = 0.0
	stun_timer = 0.0


## Stun: the enemy stops moving for the given time (lightning staff).
func apply_stun(time: float) -> void:
	if not alive:
		return
	stun_timer = maxf(stun_timer, time)


## True when any damage over time effect is active on the enemy.
func has_dot() -> bool:
	return poison_time > 0.0 or burn_time > 0.0 or shock_time > 0.0


## Number of debuffs on the enemy: slow, poison, burn, shock.
func debuff_count() -> int:
	var n := 0
	if slow_timer > 0.0:
		n += 1
	if poison_time > 0.0 and poison_stacks > 0:
		n += 1
	if burn_time > 0.0:
		n += 1
	if shock_time > 0.0:
		n += 1
	return n


func apply_poison_hit(time: float = GameConfig.POISON_HIT_TIME) -> void:
	if not alive:
		return
	poison_stacks = mini(GameConfig.POISON_HIT_MAX_STACKS, poison_stacks + 1)
	poison_time = maxf(poison_time, time)


func apply_burn_hit(dps: float, time: float = GameConfig.BURN_HIT_TIME) -> void:
	if not alive or dps <= 0.0:
		return
	burn_dps = maxf(burn_dps if burn_time > 0.0 else 0.0, dps)
	burn_time = maxf(burn_time, time)


func apply_shock_hit(dps: float, time: float = GameConfig.SHOCK_HIT_TIME) -> void:
	if not alive or dps <= 0.0:
		return
	shock_dps = maxf(shock_dps if shock_time > 0.0 else 0.0, dps)
	shock_time = maxf(shock_time, time)


func _tick_dots(delta: float) -> void:
	if not has_dot():
		return
	var total := 0.0
	var color := Color("#7dff6a")
	if poison_time > 0.0:
		poison_time -= delta
		if poison_time <= 0.0:
			poison_time = 0.0
			poison_stacks = 0
		else:
			var poison_dmg := GameConfig.DOT_POISON_STACK_DPS * float(poison_stacks)
			# Boss (level 4) takes only 30% damage from poison.
			if is_boss and kind == GameConfig.BOSS_KIND:
				poison_dmg *= 0.3
			total += poison_dmg
	if burn_time > 0.0:
		burn_time -= delta
		if burn_time <= 0.0:
			burn_time = 0.0
		else:
			var burn_dmg := burn_dps
			# Boss (level 4) takes only 30% damage from fire.
			if is_boss and kind == GameConfig.BOSS_KIND:
				burn_dmg *= 0.3
			total += burn_dmg
			color = Color("#ff9a3d")
	if shock_time > 0.0:
		shock_time -= delta
		if shock_time <= 0.0:
			shock_time = 0.0
		else:
			var shock_dmg := shock_dps
			# Boss (level 4) takes only 30% damage from lightning.
			if is_boss and kind == GameConfig.BOSS_KIND:
				shock_dmg *= 0.3
			total += shock_dmg
			color = Color("#7fd8ff")
	if total <= 0.0:
		return
	dot_accum += main.get_dot_dps(self, total) * delta
	if dot_accum >= 1.0:
		var dmg := dot_accum
		dot_accum = 0.0
		main.damage_enemy_dot(self, dmg, color)


func apply_slow(factor: float, time: float) -> void:
	if not alive:
		return
	# Boss (level 4) ignores 50% of all slowing effects.
	if is_boss and kind == GameConfig.BOSS_KIND:
		factor = 1.0 - (1.0 - factor) * 0.5
	factor = clampf(factor, 0.2, 1.0)
	if slow_timer <= 0.0:
		slow_factor = factor
	else:
		slow_factor = minf(slow_factor, factor)
	slow_timer = maxf(slow_timer, time)


# ---------------------------------------------------------------------------
# Frame update
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not alive or main == null:
		return
	if not main.is_gameplay_running():
		return

	_tick_dots(delta)
	if not alive:
		return
	_time += delta
	spawn_time += delta
	# Minibosses teleport to the player if they take no damage for 5 s.
	if is_boss and kind != GameConfig.BOSS_KIND and alive and main != null and main.player != null:
		if _time - last_damage_time >= 5.0:
			var ppos: Vector3 = main.player.global_position
			var ang := randf() * TAU
			var dist := 10.0 + randf() * 10.0
			var new_pos := ppos + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
			new_pos.x = clampf(new_pos.x, -GameConfig.ENEMY_BOUND + radius, GameConfig.ENEMY_BOUND - radius)
			new_pos.z = clampf(new_pos.z, -GameConfig.ENEMY_BOUND + radius, GameConfig.ENEMY_BOUND - radius)
			new_pos.y = Arena.height_at(new_pos.x, new_pos.z)
			global_position = new_pos
			last_damage_time = _time
	attack_cd = maxf(0.0, attack_cd - delta)
	if flash_timer > 0.0:
		flash_timer -= delta
		if flash_timer <= 0.0:
			_apply_overlay()
	if _ring_node != null and is_instance_valid(_ring_node):
		var pulse := 1.0 + 0.055 * sin(_time * 5.0)
		_ring_node.scale = Vector3(pulse, 1.0, pulse)
	if _crown_node != null and is_instance_valid(_crown_node) and model != null:
		_crown_node.position.y = _crown_base_y + model.position.y

	# Pop-in scale (only while the spawn-in is still playing).
	if spawn_time < spawn_duration:
		var st := spawn_time / spawn_duration
		scale = Vector3.ONE * maxf(0.02, 1.0 - pow(1.0 - st, 3.0))
	elif scale != Vector3.ONE:
		scale = Vector3.ONE

	var player_node = main.player
	if player_node == null or player_node.is_dead:
		return
	var player_pos: Vector3 = player_node.global_position
	var to_player := player_pos - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	var dir := to_player / dist if dist > 0.001 else Vector3.ZERO
	var hero_r: float = 0.45
	if player_node.get("body_radius") != null:
		hero_r = float(player_node.body_radius)

	# Attack telegraph: windup with a bright overlay before the hit lands.
	if telegraph_timer > 0.0:
		telegraph_timer -= delta
		if telegraph_timer <= 0.0:
			telegraph_timer = 0.0
			var tk := telegraph_kind
			telegraph_kind = ""
			if tk == "melee":
				if alive and dist <= radius + contact_padding + hero_r + 0.35 and absf(global_position.y - player_pos.y) < 1.3:
					var t_landed: bool = main.damage_player(base_damage * scale_mult * damage_mult, self)
					if t_landed and alive:
						if modifier == "ice":
							main.apply_slow_to_player(GameConfig.ICE_TOUCH_TIME, GameConfig.ICE_TOUCH_FACTOR)
						elif modifier == "poison":
							main.apply_poison_to_player(GameConfig.POISON_DPS * scale_mult * GameConfig.ENEMY_DAMAGE_MULT, GameConfig.POISON_TIME)
					main.spawn_ring_fx(Vector3(global_position.x, Arena.height_at(global_position.x, global_position.z) + 0.12, global_position.z), radius + contact_padding, Color("#ffb347"), 0.28, 0.12)
					main.spawn_burst(global_position + Vector3(0.0, 0.6, 0.0), Color("#ffb347"), 8, 2.6, 0.14, 0.34)
			elif tk == "charge":
				charge_timer = 0.95 if kind == GameConfig.ENEMY_ICE_COLOSS else 0.6
			_apply_overlay()

	# Base speed + level/phase speed bonus (capped at 13 m/s).
	var speed := minf((move_speed + float(main.enemy_speed_bonus)) * float(main.enemy_weather_speed_mult()), GameConfig.ENEMY_SPEED_CAP)
	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - delta)
		speed = 0.0
	if slow_timer > 0.0:
		slow_timer -= delta
		if slow_timer <= 0.0:
			slow_factor = 1.0
		else:
			speed *= slow_factor

	# Bat special: periodic fast dashes toward the player.
	if kind == GameConfig.ENEMY_BAT:
		dash_cd -= delta
		if dash_timer > 0.0:
			dash_timer -= delta
			speed *= 1.6
			model.rotation.x = lerpf(model.rotation.x, 0.22, 1.0 - exp(-12.0 * delta))
		else:
			model.rotation.x = lerpf(model.rotation.x, 0.0, 1.0 - exp(-8.0 * delta))
			if dash_cd <= 0.0 and dist < 10.0 and dist > 1.2:
				dash_timer = 0.34
				dash_cd = 2.7 + fmod(float(enemy_id) * 0.23, 1.0)
				if anim_player:
					anim_player.speed_scale = 1.7
		if dash_timer <= 0.0 and anim_player:
			anim_player.speed_scale = float(data.get("anim_speed", 1.0))
	# Polar bear, crab king and the final boss: telegraphed periodic charge.
	elif kind == GameConfig.ENEMY_POLAR_BEAR or kind == GameConfig.ENEMY_ICE_COLOSS or kind == GameConfig.ENEMY_CRAB_KING:
		var coloss := kind == GameConfig.ENEMY_ICE_COLOSS
		# Ice Coloss boss phases: 50% HP - ice shards, 20% HP - avalanche rings.
		if coloss and is_boss and alive and boss_phase < 2:
			if boss_phase < 2 and hp_ratio <= GameConfig.COLOSS_PHASE3_HP:
				boss_phase = 2
				main.on_coloss_phase(self, 2)
			elif boss_phase < 1 and hp_ratio <= GameConfig.COLOSS_PHASE2_HP:
				boss_phase = 1
				main.on_coloss_phase(self, 1)
		charge_cd -= delta
		if charge_timer > 0.0:
			charge_timer -= delta
			speed *= 1.55 if coloss else 1.65
			model.rotation.x = lerpf(model.rotation.x, 0.16, 1.0 - exp(-10.0 * delta))
		else:
			model.rotation.x = lerpf(model.rotation.x, 0.0, 1.0 - exp(-8.0 * delta))
			if charge_cd <= 0.0 and telegraph_timer <= 0.0 and telegraph_kind == "":
				if coloss:
					if dist < 15.0 and dist > 3.4:
						charge_cd = 4.6
						telegraph_kind = "charge"
						telegraph_timer = 0.45
						_apply_overlay()
				elif dist < 10.0 and dist > 2.2:
					charge_cd = 4.2 + fmod(float(enemy_id) * 0.21, 0.9)
					telegraph_kind = "charge"
					telegraph_timer = 0.45
					_apply_overlay()

	var separation: Vector3 = main.get_separation(self)
	var steer := dir + separation * 0.95
	if steer.length_squared() > 0.0001:
		steer = steer.normalized()
	else:
		steer = dir

	# Terrain stepping: ramps are walkable. On frozen ice enemies slide like the
	# hero. Cliffs can be climbed: the enemy goes straight up at 50% speed.
	var ground_now := Arena.height_at(global_position.x, global_position.z)
	var desired_vel := steer * speed
	if Arena.is_ice(global_position.x, global_position.z) and global_position.y <= ground_now + 0.15:
		if speed > 0.05:
			ice_vel = ice_vel.move_toward(desired_vel, GameConfig.ICE_ACCEL * 1.2 * delta)
		else:
			ice_vel = ice_vel.move_toward(Vector3.ZERO, GameConfig.ICE_FRICTION * delta)
		desired_vel = ice_vel
	else:
		ice_vel = Vector3.ZERO
	var step := desired_vel * delta
	var before := global_position
	var body_r: float = radius + 0.05
	var skip_low_e: bool = before.y > Arena.base_height_at(before.x, before.z) + 0.05
	var moved := Arena.move_step(before, step, body_r, skip_low_e)
	var step_len := Vector2(step.x, step.z).length()
	var moved_len := Vector2(moved.x - before.x, moved.z - before.z).length()
	var climbing := false
	if step_len > 0.0001 and moved_len < step_len * 0.35:
		var probe_x: float = clampf(before.x + steer.x * (body_r + 0.3), -Arena.bound, Arena.bound)
		var probe_z: float = clampf(before.z + steer.z * (body_r + 0.3), -Arena.bound, Arena.bound)
		var wall_h := Arena.height_at(probe_x, probe_z)
		if wall_h > global_position.y + 0.05:
			# Climb the wall vertically at half speed.
			climbing = true
			global_position.y = minf(wall_h, global_position.y + speed * 0.5 * delta)
		else:
			wall_timer += delta
			if wall_timer > 4.0:
				wall_timer = 0.0
				wall_side = -wall_side
			var tangent := Vector3(-step.z, 0.0, step.x).normalized() * wall_side * step_len
			moved = Arena.move_step(moved, tangent, body_r, skip_low_e)
	else:
		wall_timer = 0.0
	# Gravity: falling off a ledge is smooth instead of an instant drop.
	var ground_y := Arena.height_at(moved.x, moved.z)
	var y := global_position.y
	if climbing:
		fall_speed = 0.0
	elif y <= ground_y + 0.001:
		y = ground_y
		fall_speed = 0.0
	else:
		fall_speed = minf(fall_speed + GameConfig.GRAVITY * delta, GameConfig.FALL_MAX_SPEED)
		y = maxf(ground_y, y - fall_speed * delta)
		if y <= ground_y + 0.001:
			fall_speed = 0.0
	global_position = Vector3(moved.x, y, moved.z)
	# Solid hero body: an enemy stops at the hero model edge and never walks
	# through it. When the hero steps into an enemy, it is pushed out smoothly.
	if alive and player_node != null and not player_node.is_dead and absf(global_position.y - player_pos.y) < 1.5:
		var sep_x: float = global_position.x - player_pos.x
		var sep_z: float = global_position.z - player_pos.z
		var min_sep: float = radius + hero_r + 0.08
		var sep_d: float = sqrt(sep_x * sep_x + sep_z * sep_z)
		if sep_d < min_sep:
			if sep_d < 0.001:
				sep_x = -dir.x
				sep_z = -dir.z
				if absf(sep_x) + absf(sep_z) < 0.001:
					sep_x = 1.0
				sep_d = sqrt(sep_x * sep_x + sep_z * sep_z)
			var nx: float = sep_x / sep_d
			var nz: float = sep_z / sep_d
			var target_x: float = clampf(player_pos.x + nx * min_sep, -GameConfig.ENEMY_BOUND + radius * 0.5, GameConfig.ENEMY_BOUND - radius * 0.5)
			var target_z: float = clampf(player_pos.z + nz * min_sep, -GameConfig.ENEMY_BOUND + radius * 0.5, GameConfig.ENEMY_BOUND - radius * 0.5)
			# Push out with terrain rules so the enemy is never shoved into a cliff or rock.
			var pushed := Arena.move_step(global_position, Vector3(target_x - global_position.x, 0.0, target_z - global_position.z), radius + 0.05, false)
			global_position.x = pushed.x
			global_position.z = pushed.z
			if not climbing:
				var sep_ground := Arena.height_at(global_position.x, global_position.z)
				if global_position.y < sep_ground:
					global_position.y = sep_ground

	# Face the player (bats wobble in flight).
	if dir.length_squared() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-9.0 * delta))

	# Lightweight procedural bounce layered on top of the baked loop.
	match kind:
		GameConfig.ENEMY_SLIME:
			model.position.y = absf(sin(_time * 7.5 + bob_phase)) * 0.10
		GameConfig.ENEMY_BAT:
			model.position.y = sin(_time * 5.0 + bob_phase) * 0.10 + 0.08
			model.rotation.z = sin(_time * 2.4 + bob_phase) * 0.06
			var wing_l: Node3D = model.get_node_or_null("WingL")
			if wing_l != null:
				wing_l.rotation.z = 0.22 + sin(_time * 16.0 + bob_phase) * 0.46
			var wing_r: Node3D = model.get_node_or_null("WingR")
			if wing_r != null:
				wing_r.rotation.z = -0.22 - sin(_time * 16.0 + bob_phase) * 0.46
		GameConfig.ENEMY_POLAR_BEAR:
			model.position.y = 0.035 * absf(sin(_time * 6.0 + bob_phase))
		GameConfig.ENEMY_ICE_COLOSS:
			model.position.y = 0.06 * absf(sin(_time * 3.6 + bob_phase))
		GameConfig.ENEMY_SLIME_DIVIDER:
			model.position.y = absf(sin(_time * 6.4 + bob_phase)) * 0.13
		GameConfig.ENEMY_ICE_GOLEM:
			model.position.y = 0.035 * absf(sin(_time * 5.2 + bob_phase))
			model.rotation.z = sin(_time * 5.2 + bob_phase) * 0.035
		GameConfig.ENEMY_GOLEM:
			model.position.y = 0.045 * absf(sin(_time * 4.6 + bob_phase))
			model.rotation.z = sin(_time * 4.6 + bob_phase) * 0.045
		GameConfig.ENEMY_SHIELD_BEARER:
			model.position.y = 0.035 * absf(sin(_time * 8.0 + bob_phase))
		GameConfig.ENEMY_SNOW_SHAMAN:
			model.position.y = 0.05 * sin(_time * 3.0 + bob_phase) + 0.03
		GameConfig.ENEMY_ICE_SHAMAN:
			model.position.y = 0.05 * absf(sin(_time * 3.2 + bob_phase))
		GameConfig.ENEMY_CRAB_KING:
			model.position.y = 0.05 * absf(sin(_time * 5.4 + bob_phase))
		GameConfig.ENEMY_SNOW_QUEEN:
			model.position.y = 0.07 * sin(_time * 2.2 + bob_phase) + 0.05
		_:
			model.position.y = 0.0

	# Skeletal clips are advanced by hand every 3rd physics tick (staggered by
	# enemy id). In a 200+ swarm this cuts animation cost about 3x while the
	# motion still reads smooth at 60 Hz.
	if anim_player != null and anim_player.active:
		if (Engine.get_physics_frames() + enemy_id) % 3 == 0:
			anim_player.advance(delta * 3.0)

	# Fire enemies leave burning ground behind them.
	if modifier == "fire" and spawn_time > 0.25:
		fire_trail_timer -= delta
		if fire_trail_timer <= 0.0:
			fire_trail_timer = GameConfig.FIRE_TRAIL_INTERVAL
			main.spawn_fire_hazard(global_position, GameConfig.FIRE_TRAIL_DAMAGE * scale_mult * GameConfig.ENEMY_DAMAGE_MULT)

	# Electric enemies call down a chain lightning bolt when the player is near.
	if modifier == "electric" and spawn_time > 0.6:
		electric_cd -= delta
		if electric_cd <= 0.0 and dist > 0.35 and dist <= GameConfig.ELECTRIC_RANGE:
			electric_cd = GameConfig.ELECTRIC_COOLDOWN + fmod(float(enemy_id) * 0.41, 1.1)
			main.electric_chain(self, base_damage * damage_mult * scale_mult * 0.65)
			if not main.is_gameplay_running():
				return

	# Ranged enemies (snow shaman, ice shaman, snow queen): keep walking at the
	# hero and lob snowballs; they never kite in circles at a distance.
	if bool(data.get("ranged", false)) and spawn_time > 0.5:
		throw_cd -= delta
		if throw_cd <= 0.0 and dist <= float(data.get("throw_range", 10.0)) and dist > 1.2:
			throw_cd = float(data.get("throw_cd", 2.6)) + fmod(float(enemy_id) * 0.37, 0.9)
			var t_count: int = maxi(1, int(data.get("throw_count", 1)))
			var sb_radius: float = float(data.get("snowball_radius", 1.15))
			var sb_slow: float = float(data.get("snowball_slow", 1.0))
			var cast_pos: Vector3 = global_position + Vector3(0.0, 1.7, 0.0) + dir * 0.7
			var perp := Vector3(dir.z, 0.0, -dir.x)
			for k in t_count:
				var lateral: float = 0.0 if t_count <= 1 else (float(k) - float(t_count - 1) * 0.5) * 1.7
				var land_p: Vector3 = player_pos + perp * lateral
				land_p.x += main.randf_range(-0.45, 0.45)
				land_p.z += main.randf_range(-0.45, 0.45)
				land_p.x = clampf(land_p.x, -Arena.half + 0.5, Arena.half - 0.5)
				land_p.z = clampf(land_p.z, -Arena.half + 0.5, Arena.half - 0.5)
				land_p.y = Arena.height_at(land_p.x, land_p.z) + 0.15
				main.spawn_enemy_snowball(cast_pos, land_p, base_damage * scale_mult * damage_mult, sb_radius, sb_slow, 1.2)
			main.spawn_burst(cast_pos, fx_color, 8, 2.6, 0.14, 0.34)
			if anim_player != null and anim_player.active:
				var atk_anim := _resolve_animation("attack")
				if atk_anim != "":
					anim_player.play(atk_anim)
					anim_player.seek(0.0, true)

	# Summoner modifier: from time to time calls small mobs around itself.
	if modifier == "summoner" and spawn_time > 0.8:
		summon_cd -= delta
		if summon_cd <= 0.0:
			summon_cd = GameConfig.SUMMONER_INTERVAL + fmod(float(enemy_id) * 0.29, 0.8)
			main.on_summoner_trigger(self)

	# Contact attack. A cliff between the enemy and the hero blocks contact.
	# The touch range includes the hero model radius (player.body_radius).
	if spawn_time > 0.18 and dist <= radius + contact_padding + hero_r and absf(global_position.y - player_pos.y) < 1.1:
		if attack_cd <= 0.0 and telegraph_timer <= 0.0 and telegraph_kind == "":
			if bool(data.get("telegraph", false)):
				# Windup first: the hero can step away or dash out.
				attack_cd = attack_interval + 0.5
				telegraph_kind = "melee"
				telegraph_timer = 0.5
				_apply_overlay()
			else:
				attack_cd = attack_interval
				var landed: bool = main.damage_player(base_damage * scale_mult * damage_mult, self)
				if landed and alive:
					if modifier == "ice":
						main.apply_slow_to_player(GameConfig.ICE_TOUCH_TIME, GameConfig.ICE_TOUCH_FACTOR)
					elif modifier == "poison":
						main.apply_poison_to_player(GameConfig.POISON_DPS * scale_mult, GameConfig.POISON_TIME)


## Short bright hit flash used by melee impacts (does not replace elite aura).
func flash_white(duration: float = 0.06) -> void:
	if not alive:
		return
	flash_timer = maxf(flash_timer, duration)
	_apply_overlay()


func take_damage(amount: float, hit_dir: Vector3 = Vector3.ZERO, knockback: float = 0.0, ignore_shield: bool = false) -> bool:
	if not alive:
		return false
	if shield_charges > 0 and not ignore_shield:
		# Shield bearer: the first hit breaks and drops the shield.
		shield_charges -= 1
		_update_shield_visual()
		flash_timer = 0.07
		_apply_overlay()
		if main != null:
			main.on_enemy_blocked(self)
		return false
	hp -= amount
	last_damage_time = _time
	var max_hp_now := _max_hp_now()
	hp_ratio = clampf(hp / max_hp_now, 0.0, 1.0)
	flash_timer = 0.07
	_apply_overlay()
	if hp <= 0.0:
		alive = false
		set_physics_process(false)
		main.on_enemy_killed(self)
		_start_death_animation()
		return true
	# Small base push so hits read clearly; heavier enemies resist it.
	var push := knockback
	if push <= 0.0 and hit_dir.length_squared() > 0.01:
		match kind:
			GameConfig.ENEMY_SLIME:
				push = 0.16
			GameConfig.ENEMY_BAT:
				push = 0.10
			GameConfig.ENEMY_GOLEM:
				push = 0.05
			_:
				push = 0.0
	push *= float(data.get("knockback_resist", 1.0))
	if push > 0.0 and hit_dir.length_squared() > 0.01:
		global_position += hit_dir.normalized() * push
		global_position.x = clampf(global_position.x, -GameConfig.ENEMY_BOUND + radius * 0.5, GameConfig.ENEMY_BOUND - radius * 0.5)
		global_position.z = clampf(global_position.z, -GameConfig.ENEMY_BOUND + radius * 0.5, GameConfig.ENEMY_BOUND - radius * 0.5)
	return false


func set_scale_mult(new_scale: float) -> void:
	scale_mult = new_scale
	hp = maxf(0.001, hp_ratio * _max_hp_now())


func _apply_overlay() -> void:
	var overlay: Material = flash_material if flash_timer > 0.0 else _elite_overlay
	if telegraph_timer > 0.0 and _telegraph_mat != null:
		overlay = _telegraph_mat
	for mesh in mesh_instances:
		if mesh != null and is_instance_valid(mesh):
			mesh.material_overlay = overlay


func _start_death_animation() -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector3(1.25, 0.08, 1.25) * scale, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation:y", rotation.y + 0.5, 0.11)
	tw.chain().tween_callback(_finish_death)


func _finish_death() -> void:
	if main != null and is_instance_valid(main):
		main.release_enemy(self)
	else:
		queue_free()


## Prepares the node for the pool. It stays a child of GameMain, hidden.
func deactivate_for_pool() -> void:
	alive = false
	flash_timer = 0.0
	_clear_modifier_visuals()
	_elite_overlay = null
	for mesh in mesh_instances:
		if mesh != null and is_instance_valid(mesh):
			mesh.material_overlay = null
	set_physics_process(false)
	visible = false
	scale = Vector3.ONE
	if model:
		model.position = Vector3.ZERO
		model.rotation = Vector3.ZERO
	global_position = Vector3(0.0, -60.0, 0.0)
	_reset_dots()
	wall_timer = 0.0
	if anim_player:
		anim_player.stop()
