class_name Minimap
extends Control
## Top-right arena map, drawn in code (600 x 600 m maps, 100 x 100 m boss lair).
## Shows the relief (lowland, terraces, corner platforms, ramps, hills and
## sunken basins), the hero, enemies, dangerous nearby enemies, elites and
## minibosses, spawn portals and chests (rare chests are brighter with a ring).
## Enemies come from the spatial hash via get_all().

var main
var _time := 0.0
var _redraw_accum := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(176, 176)


func _process(delta: float) -> void:
	_time += delta
	_redraw_accum += delta
	if _redraw_accum >= 0.05:
		_redraw_accum = 0.0
		queue_redraw()


func _to_map(world_x: float, world_z: float, rect: Rect2) -> Vector2:
	var scale_x := rect.size.x / (Arena.half * 2.0)
	var scale_y := rect.size.y / (Arena.half * 2.0)
	return Vector2(rect.position.x + (world_x + Arena.half) * scale_x,
		rect.position.y + (world_z + Arena.half) * scale_y)


func _world_rect(x0: float, z0: float, x1: float, z1: float, rect: Rect2) -> Rect2:
	var a := _to_map(x0, z0, rect)
	var b := _to_map(x1, z1, rect)
	return Rect2(a, b - a)


func _draw() -> void:
	var w := size.x
	var h := size.y
	# The full-screen map is opaque so HUD widgets do not show through its margins.
	var bg := Color(0.02, 0.055, 0.12, 1.0 if w > 400.0 else 0.92)
	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), bg, true)
	if main == null or main.player == null or not is_instance_valid(main.player):
		return
	var player = main.player
	# Keep the map square on screen: the full-screen map must not stretch the arena.
	var pad := 8.0
	var map_side := minf(w, h)
	var rect := Rect2((w - map_side) * 0.5 + pad, (h - map_side) * 0.5 + pad, map_side - pad * 2.0, map_side - pad * 2.0)
	var scale_x := rect.size.x / (Arena.half * 2.0)

	# --- Relief layers -------------------------------------------------------
	var ts := Arena.terrace_start
	var eh := Arena.half
	var lw := Arena.low
	var sw := Arena.side_ramp_half_width
	var ramp_col := Color(0.55, 0.82, 0.98, 0.9)
	# Outer terrace ring (drawn across the whole arena, then lowland on top).
	draw_rect(rect, Color(0.16, 0.33, 0.52, 0.85), true)
	# Corner platforms.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var corner := _world_rect(sx * ts, sz * ts, sx * eh, sz * eh, rect)
			draw_rect(corner, Color(0.26, 0.42, 0.66, 0.95), true)
	# Central lowland.
	draw_rect(_world_rect(-lw, -lw, lw, lw, rect), Color(0.11, 0.27, 0.45, 0.78), true)
	# Sunken ice basins with a frozen lake at the bottom.
	for b in Arena.basins:
		var bc := _to_map(float(b.x), float(b.z), rect)
		var rim_px := float(b.rim) * scale_x
		var flat_px := float(b.flat) * scale_x
		draw_circle(bc, rim_px, Color(0.20, 0.38, 0.60, 0.95))
		draw_circle(bc, flat_px, Color(0.08, 0.24, 0.44, 0.98))
		draw_arc(bc, rim_px, 0.0, TAU, 24, Color(0.55, 0.82, 0.98, 0.55), 1.0, true)
		draw_arc(bc, flat_px, 0.0, TAU, 20, Color(0.72, 0.94, 1.0, 0.55), 1.0, true)
	# Interior hills and mesas: plateau plus ramps on all four sides.
	var hill_col := Color(0.20, 0.38, 0.60, 0.9)
	for f in Arena.hills:
		var hx := float(f.x)
		var hz := float(f.z)
		var fhx := float(f.hx)
		var fhz := float(f.hz)
		var framp := float(f.ramp)
		var flx := float(f.lane_x)
		var flz := float(f.lane_z)
		draw_rect(_world_rect(hx - fhx - framp, hz - flz, hx + fhx + framp, hz + flz, rect), ramp_col, true)
		draw_rect(_world_rect(hx - flx, hz - fhz - framp, hx + flx, hz + fhz + framp, rect), ramp_col, true)
		draw_rect(_world_rect(hx - fhx, hz - fhz, hx + fhx, hz + fhz, rect), hill_col, true)
	# Side ramps (from lowland edge up to the terraces) along every lane.
	for side in [-1.0, 1.0]:
		for off in Arena.side_ramp_offsets:
			var o := float(off)
			draw_rect(_world_rect(side * lw, o - sw, side * ts, o + sw, rect), ramp_col, true)
			draw_rect(_world_rect(o - sw, side * lw, o + sw, side * ts, rect), ramp_col, true)
	# Corner ramps (diagonal corridors).
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c0: float = Arena.low + 1.0
			var c1: float = Arena.terrace_start - 1.0
			draw_line(_to_map(sx * c0, sz * c0, rect), _to_map(sx * c1, sz * c1, rect), ramp_col, maxf(2.0, Arena.corner_ramp_half * 2.0 * scale_x), true)

	# Grid lines.
	var grid_step := 50.0 if Arena.half >= 200.0 else 25.0
	var g: float = -floor(Arena.half / grid_step) * grid_step
	while g <= Arena.half + 0.01:
		var a := _to_map(g, -Arena.half, rect)
		var b := _to_map(g, Arena.half, rect)
		draw_line(a, b, Color(0.7, 0.9, 1.0, 0.09), 1.0)
		var c := _to_map(-Arena.half, g, rect)
		var d := _to_map(Arena.half, g, rect)
		draw_line(c, d, Color(0.7, 0.9, 1.0, 0.09), 1.0)
		g += grid_step

	# Ice rink in the centre.
	var center := _to_map(0.0, 0.0, rect)
	draw_arc(center, 6.0 * scale_x, 0.0, TAU, 28, Color(0.72, 0.94, 1.0, 0.65), 1.4, true)
	draw_arc(center, 3.5 * scale_x, 0.0, TAU, 20, Color(0.92, 0.98, 1.0, 0.3), 1.0, true)
	# Arena border above the relief layers.
	draw_rect(rect, Color(0.50, 0.89, 1.0, 0.7), false, 1.5)

	var pulse := 0.5 + 0.5 * sin(_time * 6.0)
	var player_pos: Vector3 = player.global_position

	# Level transition portal and the golden exit portal.
	if main.level_portal != null and is_instance_valid(main.level_portal):
		var lp := _to_map(main.level_portal.position.x, main.level_portal.position.z, rect)
		var lcol: Color = main.level_portal.accent
		draw_arc(lp, 7.4 + pulse * 1.8, 0.0, TAU, 18, Color(lcol.r, lcol.g, lcol.b, 0.9), 2.2, true)
		draw_circle(lp, 3.0, lcol)
	if main.exit_portal != null and is_instance_valid(main.exit_portal):
		var xp := _to_map(main.exit_portal.position.x, main.exit_portal.position.z, rect)
		draw_arc(xp, 8.2 + pulse * 2.2, 0.0, TAU, 18, Color("#ffd166"), 2.4, true)
		draw_circle(xp, 3.4, Color("#fff3c4"))

	# Spawn portals (elites are violet, minibosses orange-red).
	for portal in main.active_portals:
		if portal == null or not portal.has("pos"):
			continue
		var pp: Vector3 = portal["pos"]
		var mp := _to_map(pp.x, pp.z, rect)
		var col := Color("#ff8a3d") if bool(portal.get("boss", false)) else Color("#d98aff")
		var r := 5.5 + 1.5 * pulse if bool(portal.get("boss", false)) else 4.2 + 1.0 * pulse
		draw_arc(mp, r, 0.0, TAU, 16, Color(col.r, col.g, col.b, 0.9), 1.8, true)
		draw_circle(mp, 2.0, col)

	# Chests: common are yellow squares, rare are bright gold with a ring.
	for chest in main.chests:
		if chest == null or not is_instance_valid(chest):
			continue
		if chest.get("opened") == true:
			continue
		var cp := _to_map(chest.global_position.x, chest.global_position.z, rect)
		var is_rare: bool = bool(chest.get("rare"))
		var half := 3.6 if is_rare else 2.6
		draw_rect(Rect2(cp.x - half, cp.y - half, half * 2.0, half * 2.0), Color("#ffe27a") if is_rare else Color("#ffd166"), true)
		if is_rare:
			draw_arc(cp, 5.6 + pulse * 1.4, 0.0, TAU, 14, Color(1.0, 0.86, 0.35, 0.75 + 0.25 * pulse), 1.5, true)
		else:
			draw_rect(Rect2(cp.x - 4.0, cp.y - 4.0, 8.0, 8.0), Color(1, 0.96, 0.72, 0.75), false, 1.2)

	# Beacon towers: cyan when ready, gold while the hero charges, dim gold when used.
	for tower in main.towers:
		if tower == null or not is_instance_valid(tower):
			continue
		var tp := _to_map(tower.global_position.x, tower.global_position.z, rect)
		var tbusy: bool = tower.is_used()
		var tcharging: bool = tower.is_channeling()
		var tcol := Color(0.86, 0.72, 0.36, 0.6) if tbusy else (Color("#ffd166") if tcharging else Color("#5fd0ff"))
		draw_circle(tp, 2.6, tcol)
		if not tbusy:
			draw_arc(tp, 5.2 + (pulse * 1.6 if tcharging else 0.0), 0.0, TAU, 16, Color(tcol.r, tcol.g, tcol.b, 0.85), 1.4, true)

	# Only enhanced enemies are on the minimap: bosses, elites and modified
	# mobs. Plain regular monsters are hidden.
	if main.spatial_hash != null:
		for enemy in main.spatial_hash.get_all():
			if enemy == null or not is_instance_valid(enemy) or not enemy.alive:
				continue
			var is_miniboss: bool = false
			for mk in GameConfig.MINIBOSS_ORDER:
				if String(enemy.kind) == mk:
					is_miniboss = true
					break
			if not (enemy.is_boss or is_miniboss):
				continue
			var ep := _to_map(enemy.global_position.x, enemy.global_position.z, rect)
			if enemy.is_boss or is_miniboss:
				draw_circle(ep, 4.6, Color("#ff9a3c"))
				draw_arc(ep, 6.8, 0.0, TAU, 16, Color(1.0, 0.92, 0.70, 0.95), 1.8, true)

	# Player: gold ring, white dot and a facing pointer.
	var pp2 := _to_map(player_pos.x, player_pos.z, rect)
	draw_arc(pp2, 6.0, 0.0, TAU, 20, Color("#ffd166"), 2.0, true)
	var yaw: float = player.rotation.y
	var facing := Vector2(sin(yaw), cos(yaw))
	draw_line(pp2, pp2 + facing * 9.5, Color("#ffe9a8"), 2.2, true)
	draw_circle(pp2, 3.6, Color("#8cffb0"))
	draw_circle(pp2, 1.8, Color("#ffffff"))
