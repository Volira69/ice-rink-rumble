class_name FishProjectile
extends Node3D
## Ice fish fired by the Fish Launcher. Moves in a straight line (with gentle
## homing on the first target) and checks XZ distance to enemies from the
## spatial hash. Instances are pooled by GameMain.

var main
var active := false
var direction := Vector3.FORWARD
var damage := 10.0
var pierce_left := 0
var bounce_enemy_left := 0
var bounce_wall_left := 0
var pierce_chance := 0.0
var speed := GameConfig.PROJECTILE_SPEED
var speed_mult := 1.0
var range_mult := 1.0
var turn_rate := 10.0
var life_left := 0.6
var radius := 0.34
var shot_index := 0
var target = null
var hit_ids := {}
var visual: Node3D
var _age := 0.0
var _dead := false


func _ready() -> void:
	if visual == null:
		visual = load("res://assets/models/fish.glb").instantiate()
		visual.scale = Vector3.ONE * 1.15
		add_child(visual)


func setup(p_main, spawn_position: Vector3, p_direction: Vector3, p_damage: float, p_pierce: int, p_index: int, p_target = null, p_pierce_chance: float = 0.0, p_bounce_enemy: int = 0, p_bounce_wall: int = 0) -> void:
	main = p_main
	global_position = spawn_position
	direction = p_direction.normalized()
	damage = p_damage
	pierce_left = p_pierce
	pierce_chance = p_pierce_chance
	bounce_enemy_left = p_bounce_enemy
	bounce_wall_left = p_bounce_wall
	shot_index = p_index
	target = p_target
	# Reset the base speed every activation because it carries a small variance.
	speed = GameConfig.PROJECTILE_SPEED * speed_mult * (1.0 + 0.035 * float(p_index % 3))
	life_left = GameConfig.WEAPON_RANGE * range_mult / maxf(0.01, GameConfig.PROJECTILE_SPEED * speed_mult) + 0.15
	hit_ids.clear()
	_age = 0.0
	_dead = false
	active = true
	rotation.y = atan2(direction.x, direction.z)
	visible = true
	set_physics_process(true)
	if visual:
		visual.rotation = Vector3.ZERO
	if not is_inside_tree():
		# add_child() runs _ready() synchronously, but guard for safety.
		call_deferred("_ensure_visual")


func _ensure_visual() -> void:
	if visual == null:
		visual = load("res://assets/models/fish.glb").instantiate()
		visual.scale = Vector3.ONE * 1.15
		add_child(visual)


func deactivate() -> void:
	active = false
	_dead = true
	target = null
	hit_ids.clear()
	visible = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if _dead or not active or main == null:
		return
	if not main.is_gameplay_running():
		return
	_age += delta
	life_left -= delta

	# Gentle auto-aim: curve toward the chosen prey unless it is already dead or hit.
	if target != null and (not is_instance_valid(target) or not target.alive or hit_ids.has(target.enemy_id)):
		target = null
	if target != null:
		var to_target: Vector3 = target.global_position - global_position
		to_target.y = 0.0
		if to_target.length_squared() > 0.001:
			var desired_dir := to_target.normalized()
			var angle_err := direction.signed_angle_to(desired_dir, Vector3.UP)
			var max_turn := minf(absf(angle_err), turn_rate * delta)
			if absf(angle_err) > 0.0001:
				direction = direction.rotated(Vector3.UP, signf(angle_err) * max_turn).normalized()
				rotation.y = atan2(direction.x, direction.z)

	global_position += direction * speed * delta
	# Fly one metre above the local ground so fish follow ramps and terraces.
	global_position.y = lerpf(global_position.y, Arena.height_at(global_position.x, global_position.z) + 1.0, 1.0 - exp(-6.0 * delta))
	# Ricochet off walls, cliffs and tall obstacles (not low snowdrifts).
	if bounce_wall_left > 0:
		var wall_normal: Vector3 = _wall_bounce_normal()
		if wall_normal != Vector3.ZERO:
			bounce_wall_left -= 1
			direction = (direction - 2.0 * direction.dot(wall_normal) * wall_normal).normalized()
			rotation.y = atan2(direction.x, direction.z)
			global_position += wall_normal * 0.3
			global_position.x = clampf(global_position.x, -GameConfig.ARENA_HALF + 0.15, GameConfig.ARENA_HALF - 0.15)
			global_position.z = clampf(global_position.z, -GameConfig.ARENA_HALF + 0.15, GameConfig.ARENA_HALF - 0.15)
			global_position.y = Arena.height_at(global_position.x, global_position.z) + 1.0
			life_left = maxf(life_left, 0.45)
			target = null
			main.spawn_burst(global_position, Color("#dff4ff"), 6, 2.4, 0.11, 0.22)
	# Wiggling fish tail: rock the visual child, keep travel direction intact.
	if visual:
		visual.rotation = Vector3(sin(_age * 24.0) * 0.10, sin(_age * 17.0) * 0.22, sin(_age * 20.0) * 0.28)

	# Spatial-hash query: a padded radius includes large enemies and bosses.
	var candidates: Array = main.spatial_hash.get_in_radius(global_position, radius + 2.0) if main.spatial_hash != null else main.enemies
	for enemy in candidates:
		if enemy == null or not is_instance_valid(enemy) or not enemy.alive:
			continue
		if hit_ids.has(enemy.enemy_id):
			continue
		var dx: float = enemy.global_position.x - global_position.x
		var dz: float = enemy.global_position.z - global_position.z
		var hit_dist: float = radius + enemy.radius
		if dx * dx + dz * dz <= hit_dist * hit_dist:
			hit_ids[enemy.enemy_id] = true
			var result: Dictionary = main.deal_weapon_hit(enemy, damage, direction, true, 0.0)
			main.on_fish_hit(global_position, enemy, bool(result.get("killed", false)))
			# After the first hit, fly straight so pierce can catch more prey.
			target = null
			pierce_left -= 1
			if pierce_left < 0:
				# Sharp Beak gives a chance to keep going without spending pierce.
				var keep: bool = pierce_chance > 0.0 and bool(main.roll_chance(pierce_chance))
				if not keep and bounce_enemy_left > 0:
					# Mirror Scale: ricochet from this enemy into another one.
					bounce_enemy_left -= 1
					_bounce_from_enemy(enemy)
					keep = true
				if not keep:
					_finish()
					return

	if life_left <= 0.0 or absf(global_position.x) > GameConfig.ARENA_HALF + 1.0 or absf(global_position.z) > GameConfig.ARENA_HALF + 1.0:
		_finish()


func _wall_bounce_normal() -> Vector3:
	var limit: float = GameConfig.ARENA_HALF - 0.3
	if global_position.x >= limit:
		return Vector3(-1.0, 0.0, 0.0)
	if global_position.x <= -limit:
		return Vector3(1.0, 0.0, 0.0)
	if global_position.z >= limit:
		return Vector3(0.0, 0.0, -1.0)
	if global_position.z <= -limit:
		return Vector3(0.0, 0.0, 1.0)
	# Cliff faces: a steep rise ahead, taller than a small snowdrift.
	var ahead: Vector3 = global_position + direction * 0.55
	var ground_here: float = Arena.height_at(global_position.x, global_position.z)
	if Arena.height_at(ahead.x, ahead.z) > ground_here + 1.0:
		return Vector3(-direction.x, 0.0, -direction.z).normalized()
	# Tall solid obstacles: trees, crystals, boulders, towers. Snowdrifts are ignored.
	return Arena.tall_obstacle_normal(global_position.x, global_position.z, radius)


func _bounce_from_enemy(from_enemy) -> void:
	var next_target = null
	var best := 9.0
	for e in main.get_enemies_in_range(global_position, 9.0, false):
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		if e == from_enemy or hit_ids.has(e.enemy_id):
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d < best:
			best = d
			next_target = e
	if next_target != null:
		var to_t: Vector3 = next_target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			direction = to_t.normalized()
		target = next_target
		pierce_left = 0
	else:
		# No other enemy nearby: ricochet off at an angle and keep flying.
		target = null
		var side := 1.0 if shot_index % 2 == 0 else -1.0
		direction = direction.rotated(Vector3.UP, main.randf_range(1.9, 2.5) * side).normalized()
	rotation.y = atan2(direction.x, direction.z)
	life_left = maxf(life_left, 0.4)
	main.spawn_burst(global_position, Color("#9fe8ff"), 6, 2.4, 0.11, 0.22)


func _finish() -> void:
	if _dead:
		return
	_dead = true
	if main != null:
		main.on_fish_finished(self)
	else:
		queue_free()
