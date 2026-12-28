class_name WeaponSystem
extends Node
## Extra weapons. All of them are passive: they fire automatically on their
## own cooldowns, using the spatial hash for targeting and area checks.

const ROCKET_DAMAGE := 5.0
const ROCKET_COOLDOWN := 3.0
const ROCKET_SPEED := 17.0
const ROCKET_LIFETIME := 3.0
const ROCKET_TURN := 10.0
const MAX_WEAPON_LEVEL := 5
const MELEE_BEHAVIORS := ["beak_sword", "ice_breath", "ice_net", "penguin_cry"]
const MELEE_WINDUP := 0.08
const MELEE_ACTIVE := 0.10
const MELEE_RECOVERY := 0.12
const MELEE_FX_POOL_SIZE := 12

var main
var player
var owned: Array[String] = []
var base_owned := false
var cooldowns: Dictionary = {}
var levels: Dictionary = {}
var rocket_cd := 0.0
var _rockets: Array = []
var _rocket_mat: StandardMaterial3D
var _orbitals: Array = []
var _shots: Array = []
var _delayed: Array = []
var _snowmen: Array = []
var _aura_cd := 0.0
var _orbit_time := 0.0
var _orbital_hits: Dictionary = {}
var _fx_mats: Dictionary = {}
var _mesh_cache: Dictionary = {}
var _melee_pending: Array = []
var _melee_fx_pool: Array = []
var _melee_mesh_cache: Dictionary = {}
var _melee_sfx_cd := 0.0


func setup(p_main, p_player) -> void:
	main = p_main
	player = p_player
	process_mode = Node.PROCESS_MODE_PAUSABLE


func reset_for_new_run() -> void:
	owned.clear()
	cooldowns.clear()
	levels.clear()
	base_owned = false
	rocket_cd = 0.0
	_melee_sfx_cd = 0.0
	_orbit_time = 0.0
	_orbital_hits.clear()
	for r in _rockets:
		var node = r.get("node")
		if node != null and is_instance_valid(node):
			node.queue_free()
	_rockets.clear()
	_clear_effects()
	# Hero base weapon is always active. Extra weapons (hero abilities first,
	# then generic enabled weapons) fill only the available weapon slots.
	var meta = get_node_or_null("/root/Meta")
	var hero_id := "penguin"
	if meta != null and meta.has_method("get_selected_hero"):
		hero_id = String(meta.get_selected_hero())
	var hero: Dictionary = GameConfig.HEROES.get(hero_id, {})
	var base_wid := String(hero.get("base_weapon", "fish_launcher"))
	if base_wid != "fish_launcher" and GameConfig.weapon_def(base_wid).size() > 0:
		if meta == null or meta.is_weapon_enabled(base_wid):
			owned.append(base_wid)
			cooldowns[base_wid] = 0.5
			levels[base_wid] = 0
			base_owned = true
	var capacity: int = GameConfig.EXTRA_WEAPON_SLOTS
	var hero_kit: Array = GameConfig.hero_weapon_ids(hero_id)
	var candidates: Array = []
	for raw_ability in hero.get("abilities", []):
		var aid := String(raw_ability)
		if GameConfig.EXTRA_WEAPONS.has(aid) and not candidates.has(aid):
			candidates.append(aid)
	for raw_id in GameConfig.EXTRA_WEAPON_ORDER:
		var wid := String(raw_id)
		if not GameConfig.EXTRA_WEAPONS.has(wid) or candidates.has(wid) or wid == base_wid:
			continue
		var owner := GameConfig.weapon_owner(wid)
		if owner != "" and owner != hero_id:
			continue
		if owner != "" and not hero_kit.has(wid):
			continue
		candidates.append(wid)
	var added := 0
	for wid in candidates:
		if added >= capacity:
			break
		if meta != null and not meta.is_weapon_enabled(wid):
			continue
		owned.append(wid)
		cooldowns[wid] = 0.6
		levels[wid] = 0
		added += 1


func add_weapon(id: String) -> bool:
	if not GameConfig.EXTRA_WEAPONS.has(id) or owned.has(id):
		return false
	if free_slots() <= 0:
		return false
	owned.append(id)
	cooldowns[id] = 0.5
	if main != null:
		main.on_extra_weapon_added(id)
	return true


## Level-up upgrade of an owned extra weapon: +25% damage and +15% recharge
## speed per level, only for that weapon.
func upgrade_weapon(id: String) -> void:
	if not owned.has(id):
		return
	var lvl := int(levels.get(id, 0))
	if lvl >= MAX_WEAPON_LEVEL:
		return
	levels[id] = lvl + 1
	if lvl + 1 >= MAX_WEAPON_LEVEL:
		var ach = get_node_or_null("/root/Achievements")
		if ach != null:
			ach.check("weapon_maxed", 1.0)


func weapon_level(id: String) -> int:
	return int(levels.get(id, 0))


func free_slots() -> int:
	var capacity: int = GameConfig.EXTRA_WEAPON_SLOTS
	var extra: int = owned.size() - (1 if base_owned else 0)
	return maxi(0, capacity - extra)


func available_unowned_weapons() -> Array:
	if free_slots() <= 0:
		return []
	var result: Array = []
	var meta = get_node_or_null("/root/Meta")
	var hero_id := "penguin"
	if meta != null and meta.has_method("get_selected_hero"):
		hero_id = String(meta.get_selected_hero())
	for id in GameConfig.EXTRA_WEAPON_ORDER:
		if owned.has(id):
			continue
		var owner := GameConfig.weapon_owner(id)
		if owner != "" and owner != hero_id:
			continue
		if meta != null and not meta.is_weapon_unlocked(id):
			continue
		result.append(id)
	return result


func get_owned_titles() -> Array:
	var titles: Array = []
	for id in owned:
		var def: Dictionary = GameConfig.weapon_def(id)
		if not def.is_empty():
			titles.append(String(def["title"]))
	return titles


func _cooldown_for(id: String) -> float:
	var def: Dictionary = GameConfig.weapon_def(id)
	var rate: float = maxf(0.35, float(player.attack_speed_mult)) * (1.0 + 0.15 * float(levels.get(id, 0))) * (1.0 + float(player.ability_rate))
	return float(def["cooldown"]) / rate


func _physics_process(delta: float) -> void:
	if main == null or player == null or not main.is_gameplay_running() or player.is_dead:
		return
	_melee_sfx_cd = maxf(0.0, _melee_sfx_cd - delta)
	_update_melee(delta)
	_update_melee_fx(delta)
	_update_rockets(delta)
	_update_orbitals(delta)
	_update_shots(delta)
	_update_delayed(delta)
	_update_snowmen(delta)
	_update_aura(delta)
	if player.rockets > 0:
		rocket_cd = maxf(0.0, rocket_cd - delta)
		if rocket_cd <= 0.0:
			if _fire_rocket_volley():
				var rocket_rate: float = maxf(0.35, float(player.attack_speed_mult)) * (1.0 + float(player.ability_rate))
				rocket_cd = ROCKET_COOLDOWN / rocket_rate
			else:
				rocket_cd = 0.2
	for id in owned:
		var _def_check: Dictionary = GameConfig.weapon_def(id)
		if String(_def_check.get("behavior", id)) == "frost_aura":
			continue
		var left := float(cooldowns.get(id, 0.0)) - delta
		if left > 0.0:
			cooldowns[id] = left
			continue
		if _try_trigger(id):
			cooldowns[id] = _cooldown_for(id)
		else:
			# No target right now: retry soon without hammering the hash every frame.
			cooldowns[id] = 0.15


func _rocket_material() -> StandardMaterial3D:
	if _rocket_mat == null:
		_rocket_mat = StandardMaterial3D.new()
		_rocket_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_rocket_mat.albedo_color = Color("#9fe8ff")
	return _rocket_mat


func _fire_rocket_volley() -> bool:
	if main == null or player == null:
		return false
	var targets: Array = main.get_enemies_in_range(player.global_position, 16.0, false)
	if targets.is_empty():
		return false
	var origin: Vector3 = player.global_position + Vector3(0.0, 1.0, 0.0)
	var count: int = maxi(1, player.rockets)
	for i in count:
		var mi := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.08
		cone.height = 0.34
		cone.radial_segments = 8
		cone.rings = 1
		mi.mesh = cone
		mi.material_override = _rocket_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.add_child(mi)
		var ang: float = TAU * float(i) / float(count) + randf_range(-0.3, 0.3)
		var start: Vector3 = origin + Vector3(cos(ang), randf_range(-0.1, 0.35), sin(ang)) * 0.55
		mi.global_position = start
		var target = targets[i % targets.size()]
		var dir: Vector3 = (target.global_position + Vector3(0.0, 0.7, 0.0) - start).normalized()
		_rockets.append({"node": mi, "pos": start, "dir": dir, "target": target, "life": ROCKET_LIFETIME, "trail": 0.0})
	return true


func _free_rocket(index: int) -> void:
	var r: Dictionary = _rockets[index]
	var node = r.get("node")
	if node != null and is_instance_valid(node):
		node.queue_free()
	_rockets.remove_at(index)


func _update_rockets(delta: float) -> void:
	if _rockets.is_empty():
		return
	var i := _rockets.size() - 1
	while i >= 0:
		var r: Dictionary = _rockets[i]
		r["life"] = float(r["life"]) - delta
		var node = r["node"]
		if node == null or not is_instance_valid(node) or float(r["life"]) <= 0.0:
			_free_rocket(i)
			i -= 1
			continue
		var pos: Vector3 = r["pos"]
		var target = r["target"]
		if target == null or not is_instance_valid(target) or not target.alive:
			target = main.get_nearest_enemy(pos, 14.0)
			r["target"] = target
		var dir: Vector3 = r["dir"]
		var hit := false
		if target != null and is_instance_valid(target):
			var to: Vector3 = target.global_position + Vector3(0.0, 0.7, 0.0) - pos
			var dist := to.length()
			if dist <= 0.85:
				hit = true
			elif dist > 0.001:
				dir = dir.slerp(to / dist, clampf(ROCKET_TURN * delta, 0.0, 1.0)).normalized()
		else:
			dir = dir.rotated(Vector3.UP, delta * 1.2)
		pos += dir * ROCKET_SPEED * delta
		r["pos"] = pos
		r["dir"] = dir
		node.global_position = pos
		if dir.length_squared() > 0.0001:
			node.look_at(pos + dir, Vector3.UP)
			node.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
		r["trail"] = float(r["trail"]) - delta
		if float(r["trail"]) <= 0.0:
			r["trail"] = 0.05
			main.spawn_burst(pos, Color("#9fe8ff"), 1, 0.3, 0.16, 0.16)
		if hit and target != null and is_instance_valid(target):
			var dmg: float = ROCKET_DAMAGE * float(player.total_damage_mult()) * (1.0 + float(player.ability_damage))
			main.deal_weapon_hit(target, dmg, dir, true, 0.0)
			main.spawn_burst(pos, Color("#c7f4ff"), 6, 2.4, 0.14, 0.3)
			_free_rocket(i)
			i -= 1
			continue
		_rockets[i] = r
		i -= 1


func _flatten(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _forward_dir() -> Vector3:
	var yaw: float = player.rotation.y
	return Vector3(sin(yaw), 0.0, cos(yaw))


func _aim_at(target) -> Vector3:
	var dir := _flatten(target.global_position - player.global_position)
	if dir.length_squared() < 0.0001:
		return _forward_dir()
	return dir.normalized()


func _try_trigger(id: String) -> bool:
	var def: Dictionary = GameConfig.weapon_def(id)
	var behavior := String(def.get("behavior", id))
	if not _try_trigger_weapon(id):
		return false
	# Melee weapons apply the Iron feather pierce hit in their active frame.
	if MELEE_BEHAVIORS.has(behavior):
		return true
	# Iron feather: pierce lets any weapon reach extra enemies.
	var extra: int = player.pierce
	if extra > 0:
		var def2: Dictionary = GameConfig.weapon_def(id)
		var base_damage: float = float(def2["damage"]) * player.total_damage_mult() * (1.0 + 0.25 * float(levels.get(id, 0))) * (1.0 + player.ability_damage)
		for e in main.get_enemies_in_range(player.global_position, GameConfig.WEAPON_RANGE + 1.5, false):
			if extra <= 0:
				break
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			main.deal_weapon_hit(e, base_damage * 0.6, _aim_at(e), true, 0.0)
			extra -= 1
	return true


func _try_trigger_weapon(id: String) -> bool:
	var def: Dictionary = GameConfig.weapon_def(id)
	if def.is_empty():
		return false
	var base_damage: float = float(def["damage"]) * player.total_damage_mult() * (1.0 + 0.25 * float(levels.get(id, 0))) * (1.0 + player.ability_damage)
	var origin: Vector3 = player.global_position
	var kind := String(def.get("behavior", id))
	if MELEE_BEHAVIORS.has(kind):
		return _start_melee(id, kind, def, base_damage)
	match kind:

		"snowball":
			var reach: float = float(def["range"])
			var target = main.get_nearest_enemy(origin, reach)
			if target == null:
				return false
			var dir := _aim_at(target)
			var start: Vector3 = origin + dir * 0.65 + Vector3(0.0, 1.05, 0.0)
			var land: Vector3 = Vector3(target.global_position.x, Arena.height_at(target.global_position.x, target.global_position.z) + 0.35, target.global_position.z)
			main.spawn_snowball(start, land, base_damage, float(def["explosion_radius"]), float(def["slow"]), float(def["slow_time"]))
			main.play_sfx("snowball", -3.0, main.randf_range(0.95, 1.08))
			return true

		"penguin_bomb":
			var reach: float = float(def["throw_range"])
			var target = main.get_nearest_enemy(origin, reach)
			if target == null:
				return false
			var dir := _aim_at(target)
			var start: Vector3 = origin + dir * 0.45 + Vector3(0.0, 1.15, 0.0)
			var land: Vector3 = Vector3(target.global_position.x, Arena.height_at(target.global_position.x, target.global_position.z) + 0.1, target.global_position.z)
			main.spawn_egg_bomb(start, land, base_damage, float(def["radius"]), float(def["fuse"]), float(def["throw_range"]))
			main.play_sfx("bomb_throw", -3.0, main.randf_range(0.95, 1.06))
			return true
		"penguin_flock":
			if main.get_nearest_enemy(origin, 10.0) == null:
				return false
			_spawn_orbitals(id, int(def["count"]), float(def["radius"]), float(def["duration"]), 0.45, "fish")
			main.spawn_ring_fx(origin, float(def["radius"]), Color("#9fe8ff"), 0.4, 0.1)
			return true
		"flock_staff":
			if main.get_nearest_enemy(origin, 10.0) == null:
				return false
			_spawn_orbitals(id, int(def["count"]), float(def["radius"]), float(def["duration"]), 0.4, "sparrow")
			main.spawn_ring_fx(origin, float(def["radius"]), Color("#dff3ff"), 0.4, 0.1)
			return true
		"fire_staff":
			var f_target = _densest_enemy(origin, float(def["range"]), float(def["radius"]))
			if f_target == null:
				return false
			var fx: float = f_target.global_position.x
			var fz: float = f_target.global_position.z
			var to := Vector3(fx, Arena.height_at(fx, fz) + 0.2, fz)
			var from := to + Vector3(0.0, 8.0, 0.0)
			var fnode := _make_mesh(_cached_sphere("fireball", 0.38), Color("#ff8a3d"), from)
			_delayed.append({"type": "fireball", "node": fnode, "from": from, "to": to, "t": 0.0, "dur": 0.45, "damage": base_damage, "radius": float(def["radius"]), "burn_dps": float(def["burn_dps"]), "burn_time": float(def["burn_time"])})
			return true
		"ice_staff":
			var i_target = _fattest_enemy(origin, float(def["range"]))
			if i_target == null:
				return false
			var idir := _aim_at(i_target)
			var ireach: float = float(def["range"])
			var iwidth: float = float(def["width"])
			var ihit: Array = []
			for e in main.get_enemies_in_range(origin + idir * (ireach * 0.5), ireach * 0.5 + 1.5, false):
				if e == null or not is_instance_valid(e) or not e.alive:
					continue
				var rel := _flatten(e.global_position - origin)
				var along: float = rel.dot(idir)
				if along < 0.0 or along > ireach:
					continue
				var perp: float = (rel - idir * along).length()
				if perp > iwidth + float(e.radius) * 0.5:
					continue
				ihit.append(e)
			if ihit.is_empty():
				return false
			for e in ihit:
				main.deal_weapon_hit(e, base_damage, idir, true, 0.1)
				if e.alive:
					e.apply_slow(1.0 - float(def["slow"]), float(def["slow_time"]))
			var step := 0.8
			var tdist := 0.6
			while tdist < ireach:
				main.spawn_burst(origin + idir * tdist + Vector3(0.0, 0.9, 0.0), Color("#bff1ff"), 2, 1.0, 0.14, 0.26)
				tdist += step
			main.spawn_burst(i_target.global_position + Vector3(0.0, 0.9, 0.0), Color("#e6fbff"), 10, 3.0, 0.16, 0.4)
			main.play_sfx("ice_net", -4.0, main.randf_range(0.95, 1.05))
			return true
		"shock_staff":
			var s_first = main.get_nearest_enemy(origin, float(def["range"]))
			if s_first == null:
				return false
			var chain: Array = [s_first]
			var cur = s_first
			for _j in int(def["jumps"]):
				var nxt = null
				var best_d: float = float(def["chain_range"])
				for e in main.get_enemies_in_range(cur.global_position, float(def["chain_range"]), false):
					if e == null or not is_instance_valid(e) or not e.alive or chain.has(e):
						continue
					var cd: float = Vector2(e.global_position.x - cur.global_position.x, e.global_position.z - cur.global_position.z).length()
					if cd <= best_d:
						best_d = cd
						nxt = e
				if nxt == null:
					break
				chain.append(nxt)
				cur = nxt
			var sdmg: float = base_damage
			var prev: Vector3 = origin + Vector3(0.0, 1.1, 0.0)
			for e in chain:
				var hp: Vector3 = e.global_position + Vector3(0.0, 0.8, 0.0)
				main.spawn_lightning_arc(prev, hp, Color("#ffe45c"), 0.16)
				main.deal_weapon_hit(e, sdmg, _flatten(e.global_position - origin), true, 0.0)
				prev = hp
				sdmg *= float(def["decay"])
			return true
		"lightning_staff":
			var lang: float = main.randf_range(0.0, TAU)
			var ldist: float = main.randf_range(2.0, float(def["range"]))
			var tx: float = clampf(origin.x + cos(lang) * ldist, -Arena.half + 1.5, Arena.half - 1.5)
			var tz: float = clampf(origin.z + sin(lang) * ldist, -Arena.half + 1.5, Arena.half - 1.5)
			var lp := Vector3(tx, Arena.height_at(tx, tz), tz)
			_delayed.append({"type": "lightning", "node": null, "pos": lp, "t": 0.0, "dur": float(def["delay"]), "damage": base_damage, "radius": float(def["radius"]), "stun": float(def["stun"])})
			main.spawn_ring_fx(lp + Vector3(0.0, 0.1, 0.0), float(def["radius"]), Color("#fff3a0"), float(def["delay"]), 0.08)
			return true
		"bone_throw":
			var b_first = main.get_nearest_enemy(origin, float(def["range"]))
			if b_first == null:
				return false
			var bdm: float = base_damage
			var bcur = b_first
			var bfrom: Vector3 = origin + Vector3(0.0, 1.1, 0.0)
			var bounces: int = int(def["bounces"])
			var bhit: Array = []
			for b in bounces + 1:
				bhit.append(bcur)
				var b_hp: Vector3 = bcur.global_position + Vector3(0.0, 0.8, 0.0)
				var b_segments := 4
				for s in b_segments:
					var bp: Vector3 = bfrom.lerp(b_hp, float(s) / float(b_segments))
					main.spawn_burst(bp, Color("#efe7d2"), 1, 0.4, 0.12, 0.22)
				main.deal_weapon_hit(bcur, bdm, _flatten(bcur.global_position - origin), true, 0.15)
				main.spawn_burst(b_hp, Color("#fff7e0"), 6, 2.4, 0.14, 0.3)
				bfrom = b_hp
				bdm *= float(def["decay"])
				if b >= bounces:
					break
				var b_nxt = null
				var b_best: float = float(def["bounce_range"])
				for e in main.get_enemies_in_range(bcur.global_position, float(def["bounce_range"]), false):
					if e == null or not is_instance_valid(e) or not e.alive or bhit.has(e):
						continue
					var bd: float = Vector2(e.global_position.x - bcur.global_position.x, e.global_position.z - bcur.global_position.z).length()
					if bd <= b_best:
						b_best = bd
						b_nxt = e
				if b_nxt == null:
					break
				bcur = b_nxt
			return true
		"dagger_fan":
			var d_first = main.get_nearest_enemy(origin, float(def["range"]) + 1.0)
			if d_first == null:
				return false
			var d_dir0 := _aim_at(d_first)
			var d_count: int = int(def["count"])
			var d_spread: float = deg_to_rad(float(def["spread"]))
			for i in d_count:
				var off: float = 0.0 if d_count <= 1 else d_spread * ((float(i) / float(d_count - 1)) - 0.5)
				var ddir: Vector3 = d_dir0.rotated(Vector3.UP, off)
				var dstart: Vector3 = origin + Vector3(0.0, 1.0, 0.0) + ddir * 0.5
				var dnode := _make_mesh(_cached_box("dagger", Vector3(0.09, 0.09, 0.62)), Color("#d7dee8"), dstart)
				dnode.look_at(dstart + ddir, Vector3.UP)
				_shots.append({"type": "dagger", "node": dnode, "pos": dstart, "dir": ddir, "speed": float(def["speed"]), "life": float(def["range"]) / float(def["speed"]), "damage": base_damage, "pierce": int(def["pierce"]), "hits": {}})
			return true
		"boomerang":
			if main.get_nearest_enemy(origin, 10.0) == null:
				return false
			var bm_first = main.get_nearest_enemy(origin, 10.0)
			var bm_dir := _aim_at(bm_first)
			var bm_start: Vector3 = origin + Vector3(0.0, 1.0, 0.0) + bm_dir * 0.4
			var bm_node := _make_mesh(_cached_box("boomerang", Vector3(0.75, 0.09, 0.16)), Color("#ffb86b"), bm_start)
			bm_node.look_at(bm_start + bm_dir, Vector3.UP)
			_shots.append({"type": "boomerang", "node": bm_node, "pos": bm_start, "dir": bm_dir, "speed": float(def["speed"]), "traveled": 0.0, "range": float(def["range"]), "phase": 0, "damage": base_damage, "hits": {}, "hit_radius": float(def["hit_radius"])})
			return true
		"summon_staff":
			if main.get_nearest_enemy(origin, 10.0) == null:
				return false
			var sn_count: int = int(def["count"])
			for i in sn_count:
				var off_x: float = 0.0 if sn_count <= 1 else -1.3 + 2.6 * float(i) / float(sn_count - 1)
				var sn := _build_snowman()
				var spos: Vector3 = player.global_position + Vector3(off_x, 0.0, 1.2)
				spos.y = Arena.height_at(spos.x, spos.z)
				main.add_child(sn)
				sn.global_position = spos
				_snowmen.append({"node": sn, "offset": Vector3(off_x, 0.0, 1.2), "life": float(def["duration"]), "attack_cd": 0.4 + 0.45 * float(i), "damage": base_damage, "range": float(def["range"]), "cd_max": float(def["attack_cd"])})
			main.spawn_burst(player.global_position + Vector3(0.0, 0.9, 0.0), Color("#f7fcff"), 12, 3.0, 0.16, 0.4)
			return true
		"sticky_snowball":
			var st_target = main.get_nearest_enemy(origin, float(def["range"]))
			if st_target == null:
				return false
			var st_start: Vector3 = origin + Vector3(0.0, 1.0, 0.0)
			var st_node := _make_mesh(_cached_sphere("sticky", 0.2), Color("#e6f6ff"), st_start)
			_shots.append({"type": "sticky", "node": st_node, "pos": st_start, "target": st_target, "fuse": float(def["fuse"]), "attached": false, "damage": base_damage, "radius": float(def["radius"]), "speed": float(def["speed"])})
			return true
	return false


# ===========================================================================
# Melee swings: windup -> active damage -> recovery, pooled arc / ring FX
# ===========================================================================

func _start_melee(id: String, kind: String, def: Dictionary, base_damage: float) -> bool:
	var origin: Vector3 = player.global_position
	var dir := _forward_dir()
	var targets: Array = []
	var reach := 0.0
	var angle := 360.0
	match kind:
		"beak_sword":
			reach = float(def["range"])
			angle = float(def["angle"])
			var first = main.get_nearest_enemy(origin, reach + 0.6)
			if first == null:
				return false
			dir = _aim_at(first)
			targets = main.get_enemies_in_cone(origin, dir, reach, angle)
			if targets.is_empty():
				return false
		"ice_breath":
			reach = float(def["range"])
			angle = float(def["angle"])
			var first_b = main.get_nearest_enemy(origin, reach + 1.5)
			if first_b == null:
				return false
			dir = _aim_at(first_b)
			targets = main.get_enemies_in_cone(origin, dir, reach, angle)
			if targets.is_empty():
				return false
		"ice_net":
			reach = float(def["radius"])
			targets = main.get_enemies_in_range(origin, reach, false)
			if targets.is_empty():
				return false
		"penguin_cry":
			reach = float(def["radius"])
			targets = main.get_enemies_in_range(origin, reach, false)
			if targets.is_empty():
				return false
		_:
			return false
	if player != null and player.has_method("play_melee_swing"):
		player.play_melee_swing(dir, kind, MELEE_WINDUP, MELEE_ACTIVE, MELEE_RECOVERY)
	_melee_pending.append({
		"id": id, "kind": kind, "def": def, "damage": base_damage,
		"targets": targets.duplicate(), "dir": dir, "reach": reach, "angle": angle,
		"t": 0.0, "resolved": false,
	})
	return true


func _update_melee(delta: float) -> void:
	if _melee_pending.is_empty():
		return
	var total: float = MELEE_WINDUP + MELEE_ACTIVE + MELEE_RECOVERY
	var i := _melee_pending.size() - 1
	while i >= 0:
		var m: Dictionary = _melee_pending[i]
		m["t"] = float(m["t"]) + delta
		if not bool(m["resolved"]) and float(m["t"]) >= MELEE_WINDUP:
			m["resolved"] = true
			_resolve_melee(m)
		if float(m["t"]) >= total:
			_melee_pending.remove_at(i)
		else:
			_melee_pending[i] = m
		i -= 1


func _resolve_melee(m: Dictionary) -> void:
	if main == null or player == null:
		return
	var kind := String(m["kind"])
	var def: Dictionary = m["def"]
	var origin: Vector3 = player.global_position
	var dir: Vector3 = m["dir"]
	if dir.length_squared() < 0.0001:
		dir = _forward_dir()
	var reach: float = float(m["reach"])
	var angle: float = float(m["angle"])
	var fx_origin := Vector3(origin.x, Arena.height_at(origin.x, origin.z) + 0.13, origin.z)
	# Swing visuals happen at the active hit frame, together with the damage.
	match kind:
		"beak_sword":
			_spawn_melee_fx("arc", fx_origin, dir, reach, angle, Color("#dff4ff"), 0.16)
			_spawn_melee_fx("arc", fx_origin, dir, reach * 0.92, 16.0, Color("#ffffff"), 0.13)
			main.play_sfx("beak_sword", -2.0, main.randf_range(0.94, 1.06))
			main.add_camera_shake(0.06, 0.12)
		"ice_breath":
			_spawn_melee_fx("arc", fx_origin, dir, reach, angle, Color("#b7f0ff"), 0.16)
			_spawn_melee_fx("ring", fx_origin, dir, reach, 360.0, Color("#7fd8ff"), 0.3)
			main.spawn_burst(origin + dir * (reach * 0.55) + Vector3(0.0, 0.5, 0.0), Color("#b8f0ff"), 10, 2.6, 0.15, 0.4)
			main.play_sfx("ice_breath", -2.0, main.randf_range(0.95, 1.06))
			main.add_camera_shake(0.05, 0.12)
		"ice_net":
			_spawn_melee_fx("ring", fx_origin, dir, reach, 360.0, Color("#8fe6ff"), 0.18)
			main.spawn_burst(origin + Vector3(0.0, 0.35, 0.0), Color("#c7f4ff"), 14, 2.2, 0.14, 0.5)
			main.spawn_burst(origin, Color("#7fd8ff"), 8, 2.0, 0.12, 0.5)
			main.play_sfx("ice_net", -2.0, main.randf_range(0.95, 1.05))
		"penguin_cry":
			_spawn_melee_fx("ring", fx_origin, dir, reach, 360.0, Color("#ffe08a"), 0.18)
			_spawn_melee_fx("ring", fx_origin, dir, reach, 360.0, Color("#7fd8ff"), 0.3)
			_spawn_melee_fx("ring", fx_origin, dir, reach * 0.62, 360.0, Color("#bfe9ff"), 0.15)
			main.play_sfx("penguin_cry", -1.0, main.randf_range(0.96, 1.05))
			main.add_camera_shake(0.14, 0.2)

	var targets: Array = m["targets"]
	var base_damage: float = float(m["damage"])
	var knock: float = maxf(0.2, float(def.get("knockback", 0.0)))
	if kind == "penguin_cry":
		knock = float(def.get("knockback", 2.6))
	var hit_count := 0
	var strong := false
	for enemy in targets:
		if enemy == null or not is_instance_valid(enemy) or not enemy.alive:
			continue
		var push_dir := dir
		if kind == "penguin_cry" or kind == "ice_net":
			push_dir = _flatten(enemy.global_position - origin)
			push_dir = push_dir.normalized() if push_dir.length_squared() > 0.0001 else _forward_dir()
		var result: Dictionary = main.deal_weapon_hit(enemy, base_damage, push_dir, true, knock)
		hit_count += 1
		if bool(result.get("killed", false)) or bool(result.get("crit", false)):
			strong = true
		if kind == "ice_breath" or kind == "ice_net":
			if enemy.alive:
				enemy.apply_slow(float(def["slow"]), float(def["slow_time"]))
		if enemy.has_method("flash_white"):
			enemy.flash_white(0.06)
		var hit_pos: Vector3 = enemy.global_position + Vector3(0.0, 0.75 + float(enemy.radius) * 0.3, 0.0)
		main.spawn_burst(hit_pos, Color("#eaf8ff"), 5, 2.6, 0.12, 0.3)
		main.spawn_burst(enemy.global_position + Vector3(0.0, 0.4, 0.0), Color("#bfefff"), 4, 2.2, 0.12, 0.26)
	if hit_count > 0 and _melee_sfx_cd <= 0.0:
		_melee_sfx_cd = 0.055
		main.play_sfx("hit_melee", -4.0, randf_range(0.94, 1.08))
	# Iron feather: extra pierce hits happen in the same active frame.
	var extra: int = player.pierce if player != null else 0
	if extra > 0:
		for e in main.get_enemies_in_range(origin, GameConfig.WEAPON_RANGE + 1.5, false):
			if extra <= 0:
				break
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			main.deal_weapon_hit(e, base_damage * 0.6, _aim_at(e), true, 0.0)
			extra -= 1
	if (strong or hit_count >= 2) and player != null and player.has_method("trigger_hit_stop"):
		player.trigger_hit_stop(0.04)


func _sector_mesh(mode: String, angle_deg: float) -> Mesh:
	var key := "%s_%d" % [mode, int(round(angle_deg))]
	if _melee_mesh_cache.has(key):
		return _melee_mesh_cache[key]
	var full_ring: bool = mode == "ring"
	var half: float = PI if full_ring else deg_to_rad(clampf(angle_deg, 10.0, 360.0) * 0.5)
	var inner: float = 0.68 if full_ring else 0.16
	var steps: int = 40 if full_ring else maxi(8, int(angle_deg / 6.0))
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in steps + 1:
		var a: float = -half + (2.0 * half) * float(i) / float(steps)
		verts.append(Vector3(sin(a) * inner, 0.0, cos(a) * inner))
		verts.append(Vector3(sin(a), 0.0, cos(a)))
	for i in steps:
		var b: int = i * 2
		indices.append(b)
		indices.append(b + 1)
		indices.append(b + 2)
		indices.append(b + 1)
		indices.append(b + 3)
		indices.append(b + 2)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_melee_mesh_cache[key] = mesh
	return mesh


func _melee_fx_slot() -> Dictionary:
	for entry in _melee_fx_pool:
		if not bool(entry["busy"]):
			return entry
	if _melee_fx_pool.size() < MELEE_FX_POOL_SIZE:
		var node := MeshInstance3D.new()
		node.name = "MeleeFxFx"
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		node.material_override = mat
		main.add_child(node)
		var entry := {"node": node, "mat": mat, "busy": false, "elapsed": 0.0, "dur": 0.15, "from": 0.4, "to": 1.0, "color": Color.WHITE, "alpha": 0.7}
		_melee_fx_pool.append(entry)
		return entry
	# All slots busy: take the oldest effect so the pool stays bounded.
	var oldest: Dictionary = _melee_fx_pool[0]
	var best := -1.0
	for entry in _melee_fx_pool:
		var prog: float = float(entry["elapsed"]) / maxf(0.01, float(entry["dur"]))
		if prog > best:
			best = prog
			oldest = entry
	return oldest


func _spawn_melee_fx(mode: String, origin: Vector3, dir: Vector3, reach: float, angle_deg: float, color: Color, duration: float) -> void:
	if main == null:
		return
	var entry: Dictionary = _melee_fx_slot()
	var node: MeshInstance3D = entry["node"]
	var mat: StandardMaterial3D = entry["mat"]
	node.mesh = _sector_mesh(mode, angle_deg)
	node.global_position = origin
	node.rotation = Vector3(0.0, 0.0 if mode == "ring" else atan2(dir.x, dir.z), 0.0)
	entry["busy"] = true
	entry["elapsed"] = 0.0
	entry["dur"] = maxf(0.08, duration)
	entry["from"] = (0.22 if mode == "ring" else 0.45) * reach
	entry["to"] = reach
	entry["color"] = color
	entry["alpha"] = 0.72 if mode == "ring" else 0.85
	node.scale = Vector3(float(entry["from"]), 1.0, float(entry["from"]))
	mat.albedo_color = Color(color.r, color.g, color.b, float(entry["alpha"]))
	node.visible = true


func _update_melee_fx(delta: float) -> void:
	for entry in _melee_fx_pool:
		if not bool(entry["busy"]):
			continue
		var node: MeshInstance3D = entry["node"]
		if node == null or not is_instance_valid(node):
			entry["busy"] = false
			continue
		var dur: float = maxf(0.01, float(entry["dur"]))
		entry["elapsed"] = float(entry["elapsed"]) + delta
		var t: float = clampf(float(entry["elapsed"]) / dur, 0.0, 1.0)
		if t >= 1.0:
			entry["busy"] = false
			node.visible = false
			continue
		var grow: float = 1.0 - (1.0 - t) * (1.0 - t)
		var s: float = lerpf(float(entry["from"]), float(entry["to"]), grow)
		node.scale = Vector3(s, 1.0, s)
		var mat: StandardMaterial3D = entry["mat"]
		var c: Color = entry["color"]
		var alpha: float = float(entry["alpha"]) * minf(1.0, t * 7.0) * (1.0 - t) * (1.0 - t)
		mat.albedo_color = Color(c.r, c.g, c.b, alpha)


# ===========================================================================
# New weapon effects: orbiters, shots, delayed strikes, snowmen, frost aura
# ===========================================================================

func _weapon_damage(id: String) -> float:
	var d: Dictionary = GameConfig.weapon_def(id)
	return float(d["damage"]) * float(player.total_damage_mult()) * (1.0 + 0.25 * float(levels.get(id, 0))) * (1.0 + float(player.ability_damage))


func _fx_mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _fx_mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = color
		_fx_mats[key] = m
	return _fx_mats[key]


func _cached_sphere(key: String, radius: float) -> SphereMesh:
	if not _mesh_cache.has(key):
		var s := SphereMesh.new()
		s.radius = radius
		s.height = radius * 2.0
		s.radial_segments = 10
		s.rings = 5
		_mesh_cache[key] = s
	return _mesh_cache[key]


func _cached_box(key: String, size: Vector3) -> BoxMesh:
	if not _mesh_cache.has(key):
		var b := BoxMesh.new()
		b.size = size
		_mesh_cache[key] = b
	return _mesh_cache[key]


func _cached_cone(key: String, radius: float, height: float) -> CylinderMesh:
	if not _mesh_cache.has(key):
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = radius
		c.height = height
		c.radial_segments = 10
		c.rings = 1
		_mesh_cache[key] = c
	return _mesh_cache[key]


func _make_mesh(mesh: Mesh, color: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _fx_mat(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(mi)
	mi.global_position = pos
	return mi


func _add_part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _fx_mat(color)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _free_node(node) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()


func _clear_effects() -> void:
	for o in _orbitals:
		_free_node(o.get("node"))
	_orbitals.clear()
	_orbital_hits.clear()
	for s in _shots:
		_free_node(s.get("node"))
	_shots.clear()
	for d in _delayed:
		_free_node(d.get("node"))
	_delayed.clear()
	for s in _snowmen:
		_free_node(s.get("node"))
	_snowmen.clear()
	_melee_pending.clear()
	for entry in _melee_fx_pool:
		entry["busy"] = false
		var pnode = entry.get("node")
		if pnode != null and is_instance_valid(pnode):
			pnode.visible = false
	_aura_cd = 0.0


func _spawn_orbitals(id: String, count: int, radius: float, duration: float, hit_cd: float, kind: String) -> void:
	var color := Color("#9fe8ff") if kind == "fish" else Color("#dff3ff")
	var mesh := _cached_sphere("orb_" + kind, 0.16)
	if not _orbital_hits.has(id):
		_orbital_hits[id] = {}
	for i in count:
		var node := _make_mesh(mesh, color, player.global_position + Vector3(radius, 0.95, 0.0))
		_orbitals.append({"id": id, "kind": kind, "node": node, "angle": TAU * float(i) / float(maxi(1, count)), "radius": radius, "life": duration, "hit_cd": hit_cd, "damage": _weapon_damage(id), "spin": 2.4})


func _update_orbitals(delta: float) -> void:
	if _orbitals.is_empty():
		_orbital_hits.clear()
		return
	_orbit_time += delta
	var i := _orbitals.size() - 1
	while i >= 0:
		var o: Dictionary = _orbitals[i]
		o["life"] = float(o["life"]) - delta
		var node = o["node"]
		if node == null or not is_instance_valid(node) or float(o["life"]) <= 0.0:
			_free_node(node)
			_orbitals.remove_at(i)
			i -= 1
			continue
		o["angle"] = float(o["angle"]) + float(o["spin"]) * delta
		var center: Vector3 = player.global_position
		var pos := Vector3(center.x + cos(float(o["angle"])) * float(o["radius"]), 0.0, center.z + sin(float(o["angle"])) * float(o["radius"]))
		pos.y = Arena.height_at(pos.x, pos.z) + 0.95
		node.global_position = pos
		# One shared cooldown per enemy for the whole cast, so several orbiting
		# bodies do not stack all their hits on the same target at once.
		var idhits: Dictionary = _orbital_hits.get(String(o["id"]), {})
		if idhits.is_empty():
			_orbital_hits[String(o["id"])] = idhits
		for e in main.get_enemies_in_range(pos, 0.85, false):
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			var eid: int = e.get_instance_id()
			if float(idhits.get(eid, -1.0)) > _orbit_time:
				continue
			idhits[eid] = _orbit_time + float(o["hit_cd"])
			main.deal_weapon_hit(e, float(o["damage"]), _flatten(e.global_position - pos), true, 0.1)
		i -= 1


func _densest_enemy(origin: Vector3, max_range: float, radius: float):
	var candidates: Array = main.get_enemies_in_range(origin, max_range, false)
	if candidates.is_empty():
		return null
	var best = null
	var best_count := -1
	for a in candidates:
		if a == null or not is_instance_valid(a) or not a.alive:
			continue
		var cnt := 0
		for b in candidates:
			if b == null or not is_instance_valid(b) or not b.alive:
				continue
			var dx: float = b.global_position.x - a.global_position.x
			var dz: float = b.global_position.z - a.global_position.z
			if dx * dx + dz * dz <= radius * radius:
				cnt += 1
		if cnt > best_count:
			best_count = cnt
			best = a
	return best


func _fattest_enemy(origin: Vector3, max_range: float):
	var best = null
	var best_hp := -1.0
	for e in main.get_enemies_in_range(origin, max_range, false):
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		if e.hp > best_hp:
			best_hp = e.hp
			best = e
	return best


func _update_shots(delta: float) -> void:
	if _shots.is_empty():
		return
	var i := _shots.size() - 1
	while i >= 0:
		if i >= _shots.size():
			i -= 1
			continue
		var r: Dictionary = _shots[i]
		var dead := false
		match String(r["type"]):
			"dagger":
				r["life"] = float(r["life"]) - delta
				var pos: Vector3 = r["pos"] + r["dir"] * float(r["speed"]) * delta
				r["pos"] = pos
				var node = r["node"]
				if node != null and is_instance_valid(node):
					node.global_position = pos
				if float(r["life"]) <= 0.0:
					dead = true
				else:
					var hits: Dictionary = r["hits"]
					for e in main.get_enemies_in_range(pos, 0.65, false):
						if e == null or not is_instance_valid(e) or not e.alive:
							continue
						var eid: int = e.get_instance_id()
						if hits.has(eid):
							continue
						hits[eid] = true
						main.deal_weapon_hit(e, float(r["damage"]), r["dir"], true, 0.15)
						main.spawn_burst(Vector3(pos.x, pos.y, pos.z), Color("#d7dee8"), 4, 2.0, 0.12, 0.24)
						r["pierce"] = int(r["pierce"]) - 1
						if int(r["pierce"]) < 0:
							dead = true
							break
			"boomerang":
				var bpos: Vector3 = r["pos"]
				if int(r["phase"]) == 0:
					var step_v: Vector3 = r["dir"] * float(r["speed"]) * delta
					bpos += step_v
					r["traveled"] = float(r["traveled"]) + step_v.length()
					if float(r["traveled"]) >= float(r["range"]):
						r["phase"] = 1
						(r["hits"] as Dictionary).clear()
				else:
					var home: Vector3 = player.global_position + Vector3(0.0, 1.0, 0.0)
					var to_home: Vector3 = home - bpos
					var dh := to_home.length()
					if dh <= 0.7:
						dead = true
					else:
						bpos += (to_home / dh) * float(r["speed"]) * delta
				r["pos"] = bpos
				var bnode = r["node"]
				if bnode != null and is_instance_valid(bnode):
					bnode.global_position = bpos
					bnode.rotate_object_local(Vector3.FORWARD, 12.0 * delta)
				if not dead:
					var bhits: Dictionary = r["hits"]
					for e in main.get_enemies_in_range(bpos, float(r["hit_radius"]), false):
						if e == null or not is_instance_valid(e) or not e.alive:
							continue
						var beid: int = e.get_instance_id()
						if bhits.has(beid):
							continue
						bhits[beid] = true
						main.deal_weapon_hit(e, float(r["damage"]), _flatten(e.global_position - bpos), true, 0.2)
			"sticky":
				var snode = r["node"]
				var spos: Vector3 = r["pos"]
				var starget = r["target"]
				if bool(r["attached"]):
					r["fuse"] = float(r["fuse"]) - delta
					if starget != null and is_instance_valid(starget) and starget.alive:
						spos = Vector3(starget.global_position.x, starget.global_position.y + 1.0 + float(starget.radius) * 0.6, starget.global_position.z)
					else:
						r["fuse"] = 0.0
					r["pos"] = spos
					if snode != null and is_instance_valid(snode):
						snode.global_position = spos
					if float(r["fuse"]) <= 0.0:
						dead = true
						var expl_pos := Vector3(spos.x, Arena.height_at(spos.x, spos.z) + 0.15, spos.z)
						main.spawn_ring_fx(expl_pos, float(r["radius"]), Color("#c7f4ff"), 0.38, 0.16)
						main.spawn_burst(expl_pos + Vector3(0.0, 0.4, 0.0), Color("#e6f6ff"), 14, 3.6, 0.16, 0.4)
						main.play_sfx("snowball", -4.0, main.randf_range(0.92, 1.06))
						for e in main.get_enemies_in_range(expl_pos, float(r["radius"]), false):
							if e == null or not is_instance_valid(e) or not e.alive:
								continue
							main.deal_weapon_hit(e, float(r["damage"]), _flatten(e.global_position - expl_pos), true, 0.35)
				else:
					if starget == null or not is_instance_valid(starget) or not starget.alive:
						starget = main.get_nearest_enemy(spos, 8.0)
						r["target"] = starget
					if starget == null or not is_instance_valid(starget):
						dead = true
					else:
						var aim: Vector3 = Vector3(starget.global_position.x, starget.global_position.y + 1.0 + float(starget.radius) * 0.6, starget.global_position.z)
						var to_t: Vector3 = aim - spos
						var dt_len := to_t.length()
						if dt_len <= 0.75:
							r["attached"] = true
						else:
							spos += (to_t / dt_len) * float(r["speed"]) * delta
							r["pos"] = spos
					if snode != null and is_instance_valid(snode):
						snode.global_position = spos
		if dead:
			_free_node(r.get("node"))
			_shots.remove_at(i)
		else:
			_shots[i] = r
		i -= 1


func _update_delayed(delta: float) -> void:
	if _delayed.is_empty():
		return
	var i := _delayed.size() - 1
	while i >= 0:
		if i >= _delayed.size():
			i -= 1
			continue
		var d: Dictionary = _delayed[i]
		d["t"] = float(d["t"]) + delta
		var done := float(d["t"]) >= float(d["dur"])
		match String(d["type"]):
			"fireball":
				var ft: float = clampf(float(d["t"]) / float(d["dur"]), 0.0, 1.0)
				var pos: Vector3 = (d["from"] as Vector3).lerp(d["to"], ft)
				var node = d["node"]
				if node != null and is_instance_valid(node):
					node.global_position = pos
				if done:
					_free_node(node)
					var to: Vector3 = d["to"]
					main.spawn_ring_fx(to, float(d["radius"]), Color("#ff8a3d"), 0.42, 0.18)
					main.spawn_burst(to + Vector3(0.0, 0.6, 0.0), Color("#ffb347"), 20, 5.0, 0.2, 0.5)
					main.add_camera_shake(0.14, 0.16)
					main.play_sfx("bomb_throw", -3.0, main.randf_range(0.9, 1.05))
					for e in main.get_enemies_in_range(to, float(d["radius"]), false):
						if e == null or not is_instance_valid(e) or not e.alive:
							continue
						main.deal_weapon_hit(e, float(d["damage"]), _flatten(e.global_position - to), true, 0.35)
						if e.alive:
							e.apply_burn_hit(float(d["burn_dps"]), float(d["burn_time"]))
			"lightning":
				if done:
					var lp: Vector3 = d["pos"]
					var lr: float = float(d["radius"])
					var cm := CylinderMesh.new()
					cm.top_radius = lr * 0.55
					cm.bottom_radius = lr
					cm.height = 8.0
					cm.radial_segments = 12
					cm.rings = 1
					var col := _make_mesh(cm, Color("#fff3a0"), lp + Vector3(0.0, 4.0, 0.0))
					_delayed.append({"type": "fx", "node": col, "t": 0.0, "dur": 0.16})
					main.spawn_ring_fx(lp + Vector3(0.0, 0.12, 0.0), lr * 1.6, Color("#fff3a0"), 0.34, 0.14)
					main.spawn_burst(lp + Vector3(0.0, 0.5, 0.0), Color("#fff3a0"), 22, 5.2, 0.2, 0.5)
					main.add_camera_shake(0.24, 0.24)
					for e in main.get_enemies_in_range(lp, lr, false):
						if e == null or not is_instance_valid(e) or not e.alive:
							continue
						main.deal_weapon_hit(e, float(d["damage"]), _flatten(e.global_position - lp), true, 0.25)
						if e.alive:
							e.apply_stun(float(d["stun"]))
			"fx":
				if done:
					_free_node(d.get("node"))
		if done:
			_delayed.remove_at(i)
		else:
			_delayed[i] = d
		i -= 1


func _build_snowman() -> Node3D:
	var root := Node3D.new()
	_add_part(root, _cached_sphere("snow_body", 0.42), Color("#f4f8fc"), Vector3(0.0, 0.42, 0.0))
	_add_part(root, _cached_sphere("snow_head", 0.3), Color("#f4f8fc"), Vector3(0.0, 1.02, 0.0))
	_add_part(root, _cached_cone("snow_nose", 0.07, 0.3), Color("#ff9a3d"), Vector3(0.0, 1.02, 0.38), Vector3(90.0, 0.0, 0.0))
	_add_part(root, _cached_sphere("snow_eye", 0.045), Color("#1a2333"), Vector3(-0.1, 1.12, 0.26))
	_add_part(root, _cached_sphere("snow_eye", 0.045), Color("#1a2333"), Vector3(0.1, 1.12, 0.26))
	return root


func _update_snowmen(delta: float) -> void:
	if _snowmen.is_empty():
		return
	var i := _snowmen.size() - 1
	while i >= 0:
		var s: Dictionary = _snowmen[i]
		s["life"] = float(s["life"]) - delta
		var node = s["node"]
		if node == null or not is_instance_valid(node) or float(s["life"]) <= 0.0:
			_free_node(node)
			_snowmen.remove_at(i)
			i -= 1
			continue
		var off: Vector3 = s["offset"]
		var desired: Vector3 = player.global_position + off
		desired.y = Arena.height_at(desired.x, desired.z)
		var cur: Vector3 = node.global_position
		var to_d: Vector3 = desired - cur
		if to_d.length() > 0.05:
			node.global_position = cur + to_d * clampf(6.0 * delta, 0.0, 1.0)
		s["attack_cd"] = float(s["attack_cd"]) - delta
		if float(s["attack_cd"]) <= 0.0:
			var target = main.get_nearest_enemy(node.global_position, float(s["range"]))
			if target != null and is_instance_valid(target) and target.alive:
				s["attack_cd"] = float(s["cd_max"])
				var sp: Vector3 = node.global_position + Vector3(0.0, 1.5, 0.0)
				var tp: Vector3 = Vector3(target.global_position.x, Arena.height_at(target.global_position.x, target.global_position.z) + 0.35, target.global_position.z)
				main.spawn_snowball(sp, tp, float(s["damage"]), 1.5, 0.55, 1.2)
				main.play_sfx("snowball", -5.0, main.randf_range(0.95, 1.1))
			else:
				s["attack_cd"] = 0.25
		_snowmen[i] = s
		i -= 1


func _update_aura(delta: float) -> void:
	# Collect all owned frost_aura abilities
	var aura_ids: Array = []
	var aura_level_bonus := 0.0
	for id in owned:
		var _def: Dictionary = GameConfig.weapon_def(id)
		if String(_def.get("behavior", id)) == "frost_aura":
			aura_ids.append(id)
			aura_level_bonus = maxf(aura_level_bonus, 0.15 * float(levels.get(id, 0)))
	if aura_ids.is_empty():
		return
	_aura_cd = maxf(0.0, _aura_cd - delta)
	if _aura_cd > 0.0:
		return
	if main == null or player == null:
		return
	var aura_rate: float = maxf(0.35, float(player.attack_speed_mult)) * (1.0 + float(player.ability_rate)) * (1.0 + aura_level_bonus)
	_aura_cd = maxf(0.2, 0.5 / aura_rate)
	for aid in aura_ids:
		var _def: Dictionary = GameConfig.weapon_def(aid)
		var radius: float = float(_def["radius"])
		var dmg: float = _weapon_damage(aid)
		var hit_any := false
		for e in main.get_enemies_in_range(player.global_position, radius, false):
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			hit_any = true
			main.deal_weapon_hit(e, dmg, _flatten(e.global_position - player.global_position), true, 0.0)
			if e.alive:
				e.apply_slow(1.0 - float(_def["slow"]), 0.65)
		# One ring per aura tick, not one per enemy inside it.
		if hit_any:
			main.spawn_ring_fx(player.global_position + Vector3(0.0, 0.12, 0.0), radius, Color("#9fe8ff"), 0.42, 0.07)
