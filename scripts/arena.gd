class_name Arena
extends Node3D
## 600 x 600 m frozen arena with several tiers of relief.
##
## Layout (all heights are exact and shared with movement code):
##  - central lowland  : a 410 x 410 m square around the origin at y = 0
##  - inner hills      : 4 small hills, 4 edge hills and 4 corner mesas, each
##                       with ramps on all four sides (up to 7 m high)
##  - ice basins       : 4 sunken frozen hollows, 2.4 m deep, with gentle walls
##  - side ramps       : 9 ramps per edge, 20 m wide, rising 0 -> 6 m
##  - edge terraces    : 6 m high ring along the perimeter (245..300 m)
##  - corner ramps     : 4 diagonal ramps rise 0 -> 10 m
##  - corner platforms : 10 m high plateaus in the four corners
## Cliffs between the tiers are too steep to climb: use the ramps.
## Boss lair: 100 x 100 m with a flat centre, 3 m terraces, ramps on every
## edge and 5 m corner platforms.

# Per-level layout (set by configure(level)). Defaults = level 1 arena.
static var half := 300.0
static var bound := 299.0
static var low := 205.0            # lowland half-size
static var terrace_start := 245.0  # where the 6 m / 10 m flats begin
static var terrace_h := 6.0
static var corner_h := 10.0
static var ramp_run := 40.0        # low -> terrace_start
static var side_ramp_half_width := 10.0
static var corner_ramp_half := 9.0
static var flat := false           # kept for compatibility; boss arena also has relief now
static var theme_id := 1
static var seed_value := 20261226
const MAX_STEP := 0.70        # max height gain per single movement step
# Side ramps sit at several points along each arena edge, not only in the middle.
static var side_ramp_offsets: Array = [-180.0, -135.0, -90.0, -45.0, 0.0, 45.0, 90.0, 135.0, 180.0]
## Interior hills and mesas: {x, z, hx, hz, h, ramp, lane_x, lane_z}.
static var hills: Array = []
## Sunken ice basins: {x, z, flat, rim, depth}.
static var basins: Array = []
## Simple list of hill centres (kept for helpers and tools that need only centres).
static var interior_hills: Array = []


## Prepares the layout and palette for a level (1..3 normal maps, 4 boss map).
static func configure(level: int) -> void:
	theme_id = clampi(level, 1, 4)
	if theme_id >= 4:
		# Boss lair: 100 x 100 m, flat centre, terraces with ramps along the edges.
		half = 50.0
		bound = 49.0
		low = 36.0
		terrace_start = 44.0
		terrace_h = 3.0
		corner_h = 5.0
		ramp_run = 8.0
		side_ramp_half_width = 4.0
		corner_ramp_half = 4.0
		side_ramp_offsets = [-30.0, -11.0, 11.0, 30.0]
		flat = false
		hills = []
		basins = []
		seed_value = 404
	else:
		# Twice the old 300 x 300 m arena: 600 x 600 m.
		half = 300.0
		bound = 299.0
		low = 205.0
		terrace_start = 245.0
		terrace_h = 6.0
		corner_h = 10.0
		ramp_run = 40.0
		side_ramp_half_width = 10.0
		corner_ramp_half = 9.0
		side_ramp_offsets = [-180.0, -135.0, -90.0, -45.0, 0.0, 45.0, 90.0, 135.0, 180.0]
		flat = false
		hills = []
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				# Small hills near the start and large mesas toward the corners.
				hills.append({"x": 64.0 * sx, "z": 64.0 * sz, "hx": 12.0, "hz": 12.0, "h": 4.0, "ramp": 11.0, "lane_x": 5.0, "lane_z": 5.0})
				hills.append({"x": 138.0 * sx, "z": 138.0 * sz, "hx": 20.0, "hz": 20.0, "h": 7.0, "ramp": 15.0, "lane_x": 6.5, "lane_z": 6.5})
			# Edge hills on the X and Z axes.
			hills.append({"x": 165.0 * sx, "z": 0.0, "hx": 15.0, "hz": 15.0, "h": 5.0, "ramp": 14.0, "lane_x": 6.0, "lane_z": 6.0})
			hills.append({"x": 0.0, "z": 165.0 * sx, "hx": 15.0, "hz": 15.0, "h": 5.0, "ramp": 14.0, "lane_x": 6.0, "lane_z": 6.0})
		# Four sunken frozen basins on the axes.
		basins = []
		for s in [-1.0, 1.0]:
			basins.append({"x": 105.0 * s, "z": 0.0, "flat": 11.0, "rim": 24.0, "depth": 2.4})
			basins.append({"x": 0.0, "z": 105.0 * s, "flat": 11.0, "rim": 24.0, "depth": 2.4})
		seed_value = [20261226, 7727, 99131][theme_id - 1]
	interior_hills = []
	for f in hills:
		interior_hills.append(Vector2(float(f["x"]), float(f["z"])))
	GameConfig.ARENA_HALF = half
	GameConfig.PLAYER_BOUND = bound
	GameConfig.ENEMY_BOUND = bound
	GameConfig.SPAWN_LOWLAND_LIMIT = low
	if theme_id >= 4:
		GameConfig.SPAWN_RING_PHASE1 = Vector2(15.0, 24.0) * (half / 75.0)
		GameConfig.SPAWN_RING_PHASE2 = Vector2(17.0, 28.0) * (half / 75.0)
	else:
		# Keep enemy spawns near the camera view, not stretched across the 600 m map.
		GameConfig.SPAWN_RING_PHASE1 = Vector2(30.0, 48.0)
		GameConfig.SPAWN_RING_PHASE2 = Vector2(34.0, 56.0)

var _rng := RandomNumberGenerator.new()
## Solid round obstacles (x, z, radius). Filled by _build_decor() in _ready()
## and used by the static movement helpers, so the hero and enemies bump into
## trees, ice crystals, boulders, snowdrifts and obelisks on the arena.
static var colliders: Array = []
## Frozen ice patches (x, z, radius). On them the hero and enemies slide.
static var ice_patches: Array = []
## Subset of `colliders`: low snowdrifts and their tiny crystal shards (lower
## than the hero). Projectile ricochet ignores them; only walls, cliffs and
## tall obstacles bounce fish.
static var low_colliders: Array = []
## Walkable snowdrift tops: [x, z, radius_x, radius_z, top_height].
static var drift_platforms: Array = []
static var _drift_grid: Dictionary = {}
const _DRIFT_CELL := 8.0
## Uniform grid over `colliders` (4 m cells). Each obstacle is stored in every
## cell its radius plus _COL_PAD reaches, so a body at any point only checks
## the obstacles in the single cell it stands in (usually none on the lowland).
## This keeps move_step() cheap even with hundreds of enemies per frame.
const _COL_CELL := 4.0
const _COL_PAD := 2.2
static var _col_grid: Dictionary = {}


static func _rebuild_collider_grid() -> void:
	_col_grid.clear()
	for c in colliders:
		var ccx := float(c.x)
		var ccz := float(c.y)
		var cr := float(c.z) + _COL_PAD
		var x0 := int(floor((ccx - cr) / _COL_CELL))
		var x1 := int(floor((ccx + cr) / _COL_CELL))
		var z0 := int(floor((ccz - cr) / _COL_CELL))
		var z1 := int(floor((ccz + cr) / _COL_CELL))
		for gx in range(x0, x1 + 1):
			for gz in range(z0, z1 + 1):
				var k := Vector2i(gx, gz)
				var arr: Array = _col_grid.get(k, [])
				arr.append(c)
				_col_grid[k] = arr


static func _col_cell(x: float, z: float) -> Array:
	return _col_grid.get(Vector2i(int(floor(x / _COL_CELL)), int(floor(z / _COL_CELL))), [])


# ===========================================================================
# Height field
# ===========================================================================

## True when coordinate `along` (|z| or |x| on the long edge) falls into a
## side ramp lane.
static func in_ramp_lane(along: float) -> bool:
	for off in side_ramp_offsets:
		if absf(along - float(off)) <= side_ramp_half_width:
			return true
	return false


## One rectangular hill or mesa with ramps centered on all four sides.
## The plateau is hx x hz half-extents; every side has a ramp strip of the
## given length (along its normal) and lane width (across it).
static func _single_hill_height(x: float, z: float, cx: float, cz: float, hx: float, hz: float, height: float, ramp: float, lane_x: float, lane_z: float) -> float:
	var dx := absf(x - cx)
	var dz := absf(z - cz)
	if dx <= hx and dz <= hz:
		return height
	if dz <= lane_z and dx <= hx + ramp:
		return height * clampf((hx + ramp - dx) / ramp, 0.0, 1.0)
	if dx <= lane_x and dz <= hz + ramp:
		return height * clampf((hz + ramp - dz) / ramp, 0.0, 1.0)
	return 0.0


static func _basin_depth_at(d: float) -> float:
	if d <= 11.0:
		return -2.4
	if d >= 24.0:
		return 0.0
	var u := (24.0 - d) / 13.0
	return -2.4 * u * u * (3.0 - 2.0 * u)


## Lowland relief of normal maps: symmetric hills, mesas and ice basins.
## Pattern checks keep the hot height_at path fast: most flat cells leave
## after a few comparisons.
static func _normal_relief(x: float, z: float) -> float:
	var ax := absf(x)
	var az := absf(z)
	var sx := 1.0 if x >= 0.0 else -1.0
	var sz := 1.0 if z >= 0.0 else -1.0
	# Small hills near the start: centres (+-64, +-64), 4 m high.
	if ax >= 41.0 and ax <= 87.0 and az >= 41.0 and az <= 87.0:
		return _single_hill_height(x, z, 64.0 * sx, 64.0 * sz, 12.0, 12.0, 4.0, 11.0, 5.0, 5.0)
	# Edge hills: centres (+-165, 0) and (0, +-165), 5 m high.
	if ax >= 136.0 and ax <= 194.0 and az <= 29.0:
		var h := _single_hill_height(x, z, 165.0 * sx, 0.0, 15.0, 15.0, 5.0, 14.0, 6.0, 6.0)
		if h > 0.0:
			return h
	if az >= 136.0 and az <= 194.0 and ax <= 29.0:
		var hz := _single_hill_height(x, z, 0.0, 165.0 * sz, 15.0, 15.0, 5.0, 14.0, 6.0, 6.0)
		if hz > 0.0:
			return hz
	# Corner mesas: centres (+-138, +-138), 7 m high.
	if ax >= 103.0 and ax <= 173.0 and az >= 103.0 and az <= 173.0:
		return _single_hill_height(x, z, 138.0 * sx, 138.0 * sz, 20.0, 20.0, 7.0, 15.0, 6.5, 6.5)
	# Sunken ice basins on the axes, 2.4 m deep.
	var dx := ax - 105.0
	var d2 := dx * dx + az * az
	if d2 <= 576.0:
		return _basin_depth_at(sqrt(d2))
	var dz := az - 105.0
	var d2z := dz * dz + ax * ax
	if d2z <= 576.0:
		return _basin_depth_at(sqrt(d2z))
	return 0.0


## Height of all interior hills and basins for generic layouts (boss map).
static func _hill_height(x: float, z: float) -> float:
	for f in hills:
		var h := _single_hill_height(x, z, float(f.x), float(f.z), float(f.hx), float(f.hz), float(f.h), float(f.ramp), float(f.lane_x), float(f.lane_z))
		if h > 0.0:
			return h
	for b in basins:
		var bx := float(b.x)
		var bz := float(b.z)
		var dx := x - bx
		var dz := z - bz
		var rim := float(b.rim)
		var d2 := dx * dx + dz * dz
		if d2 <= rim * rim:
			var flat_r := float(b.flat)
			var d := sqrt(d2)
			if d <= flat_r:
				return -float(b.depth)
			var u := clampf((rim - d) / maxf(0.01, rim - flat_r), 0.0, 1.0)
			return -float(b.depth) * u * u * (3.0 - 2.0 * u)
	return 0.0


static func _lowland_relief(x: float, z: float) -> float:
	if theme_id >= 4:
		return 0.0
	return _normal_relief(x, z)


static func _rebuild_drift_grid() -> void:
	_drift_grid.clear()
	for p in drift_platforms:
		var px := float(p[0])
		var pz := float(p[1])
		var rx := float(p[2])
		var rz := float(p[3])
		for gx in range(int(floor((px - rx) / _DRIFT_CELL)), int(floor((px + rx) / _DRIFT_CELL)) + 1):
			for gz in range(int(floor((pz - rz) / _DRIFT_CELL)), int(floor((pz + rz) / _DRIFT_CELL)) + 1):
				var k := Vector2i(gx, gz)
				var arr: Array = _drift_grid.get(k, [])
				arr.append(p)
				_drift_grid[k] = arr


static func _drift_height(x: float, z: float) -> float:
	var arr: Array = _drift_grid.get(Vector2i(int(floor(x / _DRIFT_CELL)), int(floor(z / _DRIFT_CELL))), [])
	var best := 0.0
	for p in arr:
		var rx := float(p[2])
		var rz := float(p[3])
		var dx := x - float(p[0])
		var dz := z - float(p[1])
		if dx * dx / (rx * rx) + dz * dz / (rz * rz) <= 1.0 and float(p[4]) > best:
			best = float(p[4])
	return best


## Terrain height without snowdrifts.
static func base_height_at(x: float, z: float) -> float:
	var ax := absf(x)
	var az := absf(z)
	if ax < low and az < low:
		return _lowland_relief(x, z)
	if ax >= terrace_start or az >= terrace_start:
		if ax >= terrace_start and az >= terrace_start:
			return corner_h
		return terrace_h
	if ax >= low and az >= low:
		# Corner zone: diagonal corner ramp has priority over side ramps.
		if absf(ax - az) <= corner_ramp_half:
			return corner_h * clampf((minf(ax, az) - low) / ramp_run, 0.0, 1.0)
		if in_ramp_lane(az):
			return terrace_h * clampf((ax - low) / ramp_run, 0.0, 1.0)
		if in_ramp_lane(ax):
			return terrace_h * clampf((az - low) / ramp_run, 0.0, 1.0)
		return 0.0
	if ax >= low and in_ramp_lane(az):
		return terrace_h * clampf((ax - low) / ramp_run, 0.0, 1.0)
	if az >= low and in_ramp_lane(ax):
		return terrace_h * clampf((az - low) / ramp_run, 0.0, 1.0)
	return 0.0


## Walkable height: terrain plus the solid tops of snowdrifts on the lowland.
## Hot path: most calls are on the flat lowland outside hills, basins and ramps.
static func height_at(x: float, z: float) -> float:
	var ax := absf(x)
	var az := absf(z)
	if ax < low and az < low:
		var h := _lowland_relief(x, z)
		if h < 0.01 and not _drift_grid.is_empty():
			var d := _drift_height(x, z)
			# _drift_height returns 0.0 when no drift covers the point; it must not
			# lift the sunken basin floor (negative height) up to zero.
			if d > 0.0 and d > h:
				h = d
		return h
	return base_height_at(x, z)


static func ground_at(x: float, z: float) -> float:
	return height_at(clampf(x, -bound, bound), clampf(z, -bound, bound))


## True if a body can move from `from` to `to` (XZ) without climbing a cliff.
static func can_step(from: Vector3, to: Vector3) -> bool:
	return height_at(to.x, to.z) - height_at(from.x, from.z) <= MAX_STEP


## True when a round body at (x, z) would overlap a solid obstacle.
static func hit_obstacle(x: float, z: float, body_radius: float) -> bool:
	for c in _col_cell(x, z):
		var r: float = float(c.z) + body_radius
		var dx := x - float(c.x)
		var dz := z - float(c.y)
		if dx * dx + dz * dz < r * r:
			return true
	return false


## True when (x, z) lies on a frozen ice patch (rink, pond or boss pool).
static func is_ice(x: float, z: float) -> bool:
	for patch in ice_patches:
		var dx := x - float(patch.x)
		var dz := z - float(patch.y)
		if dx * dx + dz * dz <= float(patch.z) * float(patch.z):
			return true
	return false


static func is_low_collider(c: Vector3) -> bool:
	for l in low_colliders:
		if absf(float(l.x) - float(c.x)) < 0.01 and absf(float(l.y) - float(c.y)) < 0.01:
			return true
	return false


## Push-out normal (XZ) of a TALL solid obstacle touching a projectile, or
## Vector3.ZERO. Low snowdrifts are ignored (they are lower than the hero).
static func tall_obstacle_normal(x: float, z: float, body_radius: float) -> Vector3:
	for c in _col_cell(x, z):
		var r: float = float(c.z) + body_radius
		var dx := x - float(c.x)
		var dz := z - float(c.y)
		if dx * dx + dz * dz < r * r and not is_low_collider(c):
			var d := sqrt(dx * dx + dz * dz)
			if d < 0.001:
				return Vector3(1.0, 0.0, 0.0)
			return Vector3(dx / d, 0.0, dz / d)
	return Vector3.ZERO


## Moves `pos` by `step` on XZ, sliding along cliffs and solid obstacles.
## Y is left untouched. `body_radius` is the round footprint of the mover.
## Conservative check: is the body close to any hill / mesa boundary where a
## cliff could hide under its rim? Basins have gentle walls (no cliffs).
static func _near_hill_cliffs(x: float, z: float, body_radius: float) -> bool:
	if theme_id >= 4 or hills.is_empty():
		return false
	var ax := absf(x)
	var az := absf(z)
	var r := body_radius
	if ax >= 41.0 - r and ax <= 87.0 + r and az >= 41.0 - r and az <= 87.0 + r:
		return true
	if ax >= 136.0 - r and ax <= 194.0 + r and az <= 29.0 + r:
		return true
	if az >= 136.0 - r and az <= 194.0 + r and ax <= 29.0 + r:
		return true
	if ax >= 103.0 - r and ax <= 173.0 + r and az >= 103.0 - r and az <= 173.0 + r:
		return true
	return false


## True when a round body at (x, z) would overlap a cliff: the center OR any
## point on the body rim rises more than MAX_STEP above the current ground.
static func _cliff_blocked(x: float, z: float, body_radius: float, base_h: float, pos_y: float) -> bool:
	var c_h := height_at(x, z)
	if c_h - base_h > MAX_STEP and c_h > pos_y + MAX_STEP:
		return true
	if body_radius <= 0.0:
		return false
	# Fast path: open flat lowland away from hill boundaries and terraces cannot
	# contain a cliff under the body rim, so the 8 rim samples are skipped.
	var ax := absf(x)
	var az := absf(z)
	if ax + body_radius < low - 0.05 and az + body_radius < low - 0.05 and not _near_hill_cliffs(x, z, body_radius):
		return false
	for i in 8:
		var a := TAU * float(i) / 8.0
		var h := height_at(x + cos(a) * body_radius, z + sin(a) * body_radius)
		if h - base_h > MAX_STEP and h > pos_y + MAX_STEP:
			return true
	return false


static func move_step(pos: Vector3, step: Vector3, body_radius: float = 0.42, skip_low: bool = false) -> Vector3:
	var x := pos.x
	var z := pos.z
	var base_h := height_at(x, z)
	var nx := clampf(x + step.x, -bound, bound)
	if not _cliff_blocked(nx, z, body_radius, base_h, pos.y):
		x = nx
	var nz := clampf(z + step.z, -bound, bound)
	if not _cliff_blocked(x, nz, body_radius, base_h, pos.y):
		z = nz
	# Push the body out of every obstacle it overlaps: this blocks walking into
	# it and slides the mover smoothly along the rounded rim.
	var near: Array = _col_cell(x, z)
	for _pass in 2:
		for c in near:
			if skip_low and is_low_collider(c):
				continue
			var r: float = float(c.z) + body_radius
			var dx := x - float(c.x)
			var dz := z - float(c.y)
			if absf(dx) > r or absf(dz) > r:
				continue
			var d2 := dx * dx + dz * dz
			if d2 >= r * r:
				continue
			var d := sqrt(d2)
			if d < 0.0001:
				# Exactly in the centre: step back against the movement direction.
				var back := Vector2(-step.x, -step.z)
				if back.length_squared() < 0.000001:
					back = Vector2(1.0, 0.0)
				back = back.normalized()
				dx = back.x * 0.05
				dz = back.y * 0.05
				d = 0.05
			var tx := float(c.x) + dx / d * r
			var tz := float(c.y) + dz / d * r
			# Only accept the push-out when it does not climb a cliff.
			if height_at(tx, tz) - height_at(pos.x, pos.z) <= MAX_STEP or height_at(tx, tz) <= pos.y + MAX_STEP:
				x = clampf(tx, -bound, bound)
				z = clampf(tz, -bound, bound)
	return Vector3(x, pos.y, z)


static func clamp_position(pos: Vector3) -> Vector3:
	var x := clampf(pos.x, -bound, bound)
	var z := clampf(pos.z, -bound, bound)
	return Vector3(x, height_at(x, z), z)


static func get_bounds() -> Rect2:
	return Rect2(-half, -half, half * 2.0, half * 2.0)


## Random points on the lowland, kept away from `avoid_pos`.
func get_spawn_points(count: int, avoid_pos: Vector3 = Vector3.ZERO, min_dist: float = 12.0) -> Array:
	var result: Array = []
	for _i in count:
		for _attempt in 12:
			var x := _rng.randf_range(-low + 2.0, low - 2.0)
			var z := _rng.randf_range(-low + 2.0, low - 2.0)
			if Vector2(x - avoid_pos.x, z - avoid_pos.z).length() >= min_dist:
				result.append(Vector3(x, height_at(x, z), z))
				break
	return result


# ===========================================================================
# Visual construction
# ===========================================================================

func _ready() -> void:
	_rng.seed = seed_value
	ice_patches.clear()
	_drift_grid.clear()
	if theme_id >= 4:
		_build_boss_arena()
		return
	_build_terrain()
	_build_center_rink()
	_build_decor()
	_build_outer_walls()
	_build_cliff_details()


## Level 4: 100 x 100 m ice lair for the boss. Flat centre, terraces and ramps
## around the edges, a doubled central pool and a ring of glowing spires.
func _build_boss_arena() -> void:
	colliders.clear()
	low_colliders.clear()
	ice_patches.clear()
	drift_platforms.clear()
	_rebuild_drift_grid()
	_build_terrain()

	var pool_mat := StandardMaterial3D.new()
	pool_mat.albedo_color = Color("#3f7fb5")
	pool_mat.roughness = 0.2
	pool_mat.metallic = 0.08
	var pool_mesh := CylinderMesh.new()
	pool_mesh.top_radius = 11.2
	pool_mesh.bottom_radius = 11.2
	pool_mesh.height = 0.04
	pool_mesh.radial_segments = 40
	pool_mesh.rings = 1
	var pool := MeshInstance3D.new()
	pool.mesh = pool_mesh
	pool.material_override = pool_mat
	pool.position = Vector3(0.0, 0.025, 0.0)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color("#e2f5ff")
	ring_mat.roughness = 0.55
	var torus := TorusMesh.new()
	torus.inner_radius = 11.36
	torus.outer_radius = 11.8
	torus.rings = 48
	torus.ring_segments = 6
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = ring_mat
	ring.position = Vector3(0.0, 0.05, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

	# Ring of glowing ice spires around the arena (twice the old count and radius).
	var crystal := StandardMaterial3D.new()
	crystal.albedo_color = Color("#92dfff")
	crystal.roughness = 0.1
	crystal.emission_enabled = true
	crystal.emission = Color("#46c3f5")
	crystal.emission_energy_multiplier = 1.1
	var shard := CylinderMesh.new()
	shard.top_radius = 0.0
	shard.bottom_radius = 0.16
	shard.height = 1.0
	shard.radial_segments = 5
	shard.rings = 1
	var trs: Array = []
	for i in 28:
		var a := TAU * float(i) / 28.0 + 0.2
		for k in 3:
			var aa := a + float(k) * 0.22
			var rr := 42.2 + 0.8 * float(k)
			var h := 3.8 + 1.7 * float((i + k) % 3)
			var tilt := 0.14 * (float(k) - 1.0)
			var b := Basis.from_euler(Vector3(tilt, 0.0, tilt * 0.6)).rotated(Vector3.UP, aa)
			var px := cos(aa) * rr
			var pz := sin(aa) * rr
			var base_h := height_at(px, pz)
			trs.append(Transform3D(b.scaled(Vector3(10.0, h, 10.0)), Vector3(px, base_h + h * 0.45, pz)))
	_add_multimesh(shard, crystal, trs)
	_build_cliff_details()
	_build_outer_walls()
	_rebuild_collider_grid()


func _snow_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.86
	return mat


func _build_terrain() -> void:
	var step := 1.0
	var n := int(round(half * 2.0 / step)) + 1
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	verts.resize(n * n)
	normals.resize(n * n)
	colors.resize(n * n)
	# Palette per level: 1 day snow, 2 lilac twilight, 3 teal aurora, 4 dark boss ice.
	var palettes := [
		[Color(0.80, 0.88, 0.95), Color(0.88, 0.93, 0.98), Color(0.72, 0.84, 0.96), Color(0.52, 0.73, 0.91)],
		[Color(0.60, 0.66, 0.86), Color(0.74, 0.79, 0.95), Color(0.54, 0.60, 0.88), Color(0.38, 0.44, 0.74)],
		[Color(0.62, 0.82, 0.84), Color(0.80, 0.93, 0.93), Color(0.52, 0.80, 0.84), Color(0.34, 0.62, 0.72)],
		[Color(0.42, 0.55, 0.72), Color(0.52, 0.66, 0.84), Color(0.34, 0.50, 0.70), Color(0.24, 0.36, 0.56)],
	]
	var palette: Array = palettes[clampi(theme_id - 1, 0, 3)]
	var snow_low: Color = palette[0]
	var snow_flat: Color = palette[1]
	var snow_ramp: Color = palette[2]
	var ice_wall: Color = palette[3]
	# Sample every height once, then derive normals from the grid. This keeps
	# the 600 x 600 m mesh fast to build.
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for iz in n:
		var z := -half + float(iz) * step
		for ix in n:
			var x := -half + float(ix) * step
			heights[iz * n + ix] = height_at(x, z)
	for iz in n:
		var z := -half + float(iz) * step
		for ix in n:
			var x := -half + float(ix) * step
			var idx := iz * n + ix
			var h := heights[idx]
			verts[idx] = Vector3(x, h, z)
			var hl := heights[idx - 1] if ix > 0 else h
			var hr := heights[idx + 1] if ix < n - 1 else h
			var hd := heights[idx - n] if iz > 0 else h
			var hu := heights[idx + n] if iz < n - 1 else h
			var nrm := Vector3(hl - hr, 2.0 * step, hd - hu)
			if nrm.length_squared() < 0.0001:
				nrm = Vector3.UP
			nrm = nrm.normalized()
			normals[idx] = nrm
			var col := snow_low
			if nrm.y < 0.80:
				col = ice_wall
			elif nrm.y < 0.985 and absf(h) > 0.03:
				# Every climbable slope (ramps, hills, basin walls) gets a ramp tint.
				col = snow_low.lerp(snow_ramp, 0.75)
			elif h >= 2.0:
				col = snow_flat
			colors[idx] = col
	for iz in n - 1:
		for ix in n - 1:
			var a := iz * n + ix
			var b := a + 1
			var c := a + n
			var d := c + 1
			indices.append(a)
			indices.append(b)
			indices.append(c)
			indices.append(b)
			indices.append(d)
			indices.append(c)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ground := MeshInstance3D.new()
	ground.name = "Terrain"
	ground.mesh = mesh
	ground.material_override = _snow_material()
	add_child(ground)


func _build_center_rink() -> void:
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color("#6fbde4")
	ice.roughness = 0.38
	ice.metallic = 0.05
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 6.0
	cyl.bottom_radius = 6.0
	cyl.height = 0.05
	cyl.radial_segments = 36
	cyl.rings = 1
	disc.mesh = cyl
	disc.material_override = ice
	disc.position = Vector3(0.0, 0.025, 0.0)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color("#e2f5ff")
	ring_mat.roughness = 0.6
	var torus := TorusMesh.new()
	torus.inner_radius = 6.08
	torus.outer_radius = 6.24
	torus.rings = 44
	torus.ring_segments = 6
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = ring_mat
	ring.position = Vector3(0.0, 0.05, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var inner := TorusMesh.new()
	inner.inner_radius = 3.46
	inner.outer_radius = 3.56
	inner.rings = 32
	inner.ring_segments = 6
	var ring_in := MeshInstance3D.new()
	ring_in.mesh = inner
	ring_in.material_override = ring_mat
	ring_in.position = Vector3(0.0, 0.05, 0.0)
	ring_in.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring_in)


func _add_multimesh(mesh: Mesh, material: Material, transforms: Array) -> void:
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
	node.material_override = material
	add_child(node)


## True when (x, z) is farther than `pad` from every placed obstacle.
func _clear_of_colliders(x: float, z: float, pad: float) -> bool:
	for c in colliders:
		var r: float = float(c.z) + pad
		var dx := x - float(c.x)
		var dz := z - float(c.y)
		if dx * dx + dz * dz < r * r:
			return false
	return true


## True when (x, z) is inside a ramp corridor, near the rink, on a hill /
## basin or on any slope.
func _lowland_blocked(x: float, z: float, rink: float) -> bool:
	if Vector2(x, z).length() < rink:
		return true
	var lim := low - 7.0
	if absf(x) > lim or absf(z) > lim:
		return true
	if absf(height_at(x, z)) > 0.05:
		return true
	# Keep clear of the side ramp lanes.
	if absf(x) > low - 8.0 and in_ramp_lane(z):
		return true
	if absf(z) > low - 8.0 and in_ramp_lane(x):
		return true
	# Keep hills, mesas and ice basins free of lowland decor that would clip.
	for f in hills:
		if absf(x - float(f.x)) <= float(f.hx) + float(f.ramp) + 2.0 and absf(z - float(f.z)) <= float(f.hz) + float(f.ramp) + 2.0:
			return true
	for b in basins:
		if Vector2(x - float(b.x), z - float(b.z)).length() < float(b.rim) + 2.0:
			return true
	return false


func _build_decor() -> void:
	colliders.clear()
	low_colliders.clear()
	drift_platforms.clear()
	_rebuild_drift_grid()
	var snow_bright := StandardMaterial3D.new()
	snow_bright.albedo_color = Color("#e8f3fc")
	snow_bright.roughness = 0.82
	var snow_blue := StandardMaterial3D.new()
	snow_blue.albedo_color = Color("#a9c9e2")
	snow_blue.roughness = 0.86
	var rock := StandardMaterial3D.new()
	rock.albedo_color = Color("#46586b")
	rock.roughness = 0.9
	var rock_light := StandardMaterial3D.new()
	rock_light.albedo_color = Color("#637589")
	rock_light.roughness = 0.88
	var crystal := StandardMaterial3D.new()
	crystal.albedo_color = Color("#41bce9")
	crystal.roughness = 0.14
	crystal.emission_enabled = true
	crystal.emission = Color("#1689c0")
	crystal.emission_energy_multiplier = 0.7
	var crystal_bright := StandardMaterial3D.new()
	crystal_bright.albedo_color = Color("#92dfff")
	crystal_bright.roughness = 0.1
	crystal_bright.emission_enabled = true
	crystal_bright.emission = Color("#46c3f5")
	crystal_bright.emission_energy_multiplier = 1.0
	var trunk := StandardMaterial3D.new()
	trunk.albedo_color = Color("#4c352c")
	trunk.roughness = 0.9
	var pine := StandardMaterial3D.new()
	pine.albedo_color = Color("#164a54")
	pine.roughness = 0.82
	var pine_snow := StandardMaterial3D.new()
	pine_snow.albedo_color = Color("#e4f1fb")
	pine_snow.roughness = 0.85

	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 7
	cone.rings = 1
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.22
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 6
	trunk_mesh.rings = 1
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 2.0
	rock_mesh.radial_segments = 7
	rock_mesh.rings = 4
	var shard_mesh := CylinderMesh.new()
	shard_mesh.top_radius = 0.0
	shard_mesh.bottom_radius = 0.16
	shard_mesh.height = 1.0
	shard_mesh.radial_segments = 5
	shard_mesh.rings = 1

	var trunks: Array = []
	var pines: Array = []
	var caps: Array = []
	var crystals: Array = []
	var crystals_b: Array = []
	var rocks: Array = []
	var rocks_l: Array = []
	var drifts: Array = []
	var drifts_b: Array = []

	# Frozen pines on the terraces and the corner platforms.
	for i in int([208, 252, 180, 208][clampi(theme_id - 1, 0, 3)]):
		var on_corner := i % 5 == 0
		var tx := 0.0
		var tz := 0.0
		var base_h := terrace_h
		if on_corner:
			var sx := 1.0 if _rng.randf() < 0.5 else -1.0
			var sz := 1.0 if _rng.randf() < 0.5 else -1.0
			tx = sx * _rng.randf_range(terrace_start + 1.5, half - 2.0)
			tz = sz * _rng.randf_range(terrace_start + 1.5, half - 2.0)
			base_h = corner_h
		else:
			var side := _rng.randi_range(0, 3)
			var along := _rng.randf_range(-half + 3.0, half - 3.0)
			var out := _rng.randf_range(terrace_start + 1.5, half - 2.0)
			match side:
				0: tx = -out; tz = along
				1: tx = out; tz = along
				2: tx = along; tz = -out
				_: tx = along; tz = out
			base_h = height_at(tx, tz)
			# Keep side ramp tops clear.
			if absf(tx) >= terrace_start and in_ramp_lane(tz):
				continue
			if absf(tz) >= terrace_start and in_ramp_lane(tx):
				continue
		var s := _rng.randf_range(1.0, 1.65)
		var rot := _rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, rot)
		trunks.append(Transform3D(basis.scaled(Vector3(s, 1.05 * s, s)), Vector3(tx, base_h + 0.5 * s, tz)))
		for tier in 3:
			var rad: float = [1.15, 0.9, 0.62][tier] * s
			var h: float = [1.5, 1.3, 1.15][tier] * s
			var y: float = base_h + [1.5, 2.55, 3.45][tier] * s
			pines.append(Transform3D(Basis(Vector3.UP, rot + float(tier) * 0.5).scaled(Vector3(rad, h, rad)), Vector3(tx, y, tz)))
		caps.append(Transform3D(basis.scaled(Vector3(0.7 * s, 0.75 * s, 0.7 * s)), Vector3(tx, base_h + 4.15 * s, tz)))
		colliders.append(Vector3(tx, tz, 0.85 * s))

	# Crystal clusters on the terraces near the corners.
	for i in int([68, 68, 116, 68][clampi(theme_id - 1, 0, 3)]):
		var pick := _rng.randi_range(0, 3)
		var dx := 1.0 if pick in [0, 3] else -1.0
		var dz := 1.0 if pick in [0, 1] else -1.0
		var cx := dx * _rng.randf_range(terrace_start + 1.0, half - 2.5)
		var cz := dz * _rng.randf_range(terrace_start + 1.0, half - 2.5)
		var base_h := corner_h
		for j in 4:
			var a := _rng.randf_range(0.0, TAU)
			var d := _rng.randf_range(0.0, 0.6)
			var h := _rng.randf_range(1.0, 2.4)
			var tilt := _rng.randf_range(-0.35, 0.35)
			var b := Basis.from_euler(Vector3(tilt, 0.0, tilt * 0.7)).rotated(Vector3.UP, a)
			var target: Array = crystals if _rng.randf() < 0.5 else crystals_b
			target.append(Transform3D(b.scaled(Vector3(1.4, h, 1.4)), Vector3(cx + d * cos(a), base_h + h * 0.48, cz + d * sin(a))))
		colliders.append(Vector3(cx, cz, 1.15))

	# Frozen ponds: flat ice ovals with a snow rim (decor only, no collision).
	var ponds: Array = []
	for _i in 240:
		if ponds.size() >= 16:
			break
		var px := _rng.randf_range(-low + 12.0, low - 12.0)
		var pz := _rng.randf_range(-low + 12.0, low - 12.0)
		var psize := _rng.randf_range(2.8, 4.4)
		if _lowland_blocked(px, pz, 13.0 + psize):
			continue
		if not _clear_of_colliders(px, pz, psize + 1.0):
			continue
		var pond_ok := true
		for other in ponds:
			if Vector2(px - float(other.x), pz - float(other.y)).length() < psize + float(other.z) + 3.0:
				pond_ok = false
				break
		if not pond_ok:
			continue
		ponds.append(Vector3(px, pz, psize))
	var pond_mat := StandardMaterial3D.new()
	pond_mat.albedo_color = Color("#86d0f2")
	pond_mat.roughness = 0.22
	pond_mat.metallic = 0.08
	var pond_mesh := CylinderMesh.new()
	pond_mesh.top_radius = 1.0
	pond_mesh.bottom_radius = 1.0
	pond_mesh.height = 0.05
	pond_mesh.radial_segments = 28
	pond_mesh.rings = 1
	var pond_rim_mesh := TorusMesh.new()
	pond_rim_mesh.inner_radius = 1.0
	pond_rim_mesh.outer_radius = 1.13
	pond_rim_mesh.rings = 30
	pond_rim_mesh.ring_segments = 6
	for pond in ponds:
		var yaw := _rng.randf_range(0.0, PI)
		var squash := _rng.randf_range(0.62, 0.8)
		ice_patches.append(Vector3(pond.x, pond.y, float(pond.z) * 0.78))
		var disc := MeshInstance3D.new()
		disc.mesh = pond_mesh
		disc.material_override = pond_mat
		disc.position = Vector3(pond.x, 0.035, pond.y)
		disc.rotation.y = yaw
		disc.scale = Vector3(pond.z, 1.0, pond.z * squash)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(disc)
		var rim := MeshInstance3D.new()
		rim.mesh = pond_rim_mesh
		rim.material_override = snow_bright
		rim.position = Vector3(pond.x, 0.05, pond.y)
		rim.rotation.y = yaw
		rim.scale = Vector3(pond.z, 1.0, pond.z * squash)
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rim)

	# Frozen lakes at the bottom of the sunken basins.
	for b in basins:
		var lbx := float(b.x)
		var lbz := float(b.z)
		var lbr := float(b.flat) - 0.4
		var lby := -float(b.depth) + 0.04
		ice_patches.append(Vector3(lbx, lbz, lbr))
		var lake := MeshInstance3D.new()
		lake.mesh = pond_mesh
		lake.material_override = pond_mat
		lake.position = Vector3(lbx, lby, lbz)
		lake.scale = Vector3(lbr, 1.0, lbr)
		lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lake)
		var lake_rim := MeshInstance3D.new()
		lake_rim.mesh = pond_rim_mesh
		lake_rim.material_override = snow_bright
		lake_rim.position = Vector3(lbx, lby + 0.015, lbz)
		lake_rim.scale = Vector3(lbr, 1.0, lbr)
		lake_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lake_rim)

	# Lowland pine groves: small clusters of snow-covered pines.
	var low_pines := 0
	for _i in 220:
		if low_pines >= [116, 160, 80, 116][clampi(theme_id - 1, 0, 3)]:
			break
		var gx := _rng.randf_range(-low + 7.0, low - 7.0)
		var gz := _rng.randf_range(-low + 7.0, low - 7.0)
		if _lowland_blocked(gx, gz, 14.0):
			continue
		if not _clear_of_colliders(gx, gz, 2.4):
			continue
		var pond_hit := false
		for pond in ponds:
			if Vector2(gx - float(pond.x), gz - float(pond.y)).length() < float(pond.z) + 2.0:
				pond_hit = true
				break
		if pond_hit:
			continue
		for _j in _rng.randi_range(2, 4):
			var ang := _rng.randf_range(0.0, TAU)
			var dist := _rng.randf_range(0.0, 3.0)
			var tx := gx + cos(ang) * dist
			var tz := gz + sin(ang) * dist
			var s := _rng.randf_range(0.72, 1.05)
			if _lowland_blocked(tx, tz, 12.0) or not _clear_of_colliders(tx, tz, 1.3 * s):
				continue
			var rot := _rng.randf_range(0.0, TAU)
			var pbasis := Basis(Vector3.UP, rot)
			trunks.append(Transform3D(pbasis.scaled(Vector3(s, 1.05 * s, s)), Vector3(tx, 0.5 * s, tz)))
			for tier in 3:
				var rad: float = [1.15, 0.9, 0.62][tier] * s
				var h: float = [1.5, 1.3, 1.15][tier] * s
				var y: float = [1.5, 2.55, 3.45][tier] * s
				pines.append(Transform3D(Basis(Vector3.UP, rot + float(tier) * 0.5).scaled(Vector3(rad, h, rad)), Vector3(tx, y, tz)))
			caps.append(Transform3D(pbasis.scaled(Vector3(0.7 * s, 0.75 * s, 0.7 * s)), Vector3(tx, 4.15 * s, tz)))
			colliders.append(Vector3(tx, tz, 0.8 * s))
			low_pines += 1

	# Tall ice spires: big glowing shards rising from the snow.
	var spire_shards := 0
	for _i in 200:
		if spire_shards >= [100, 72, 152, 100][clampi(theme_id - 1, 0, 3)]:
			break
		var sx := _rng.randf_range(-low + 7.0, low - 7.0)
		var sz := _rng.randf_range(-low + 7.0, low - 7.0)
		if _lowland_blocked(sx, sz, 13.0) or not _clear_of_colliders(sx, sz, 3.4):
			continue
		var pond_hit2 := false
		for pond in ponds:
			if Vector2(sx - float(pond.x), sz - float(pond.y)).length() < float(pond.z) + 2.0:
				pond_hit2 = true
				break
		if pond_hit2:
			continue
		for _k in _rng.randi_range(2, 4):
			var sa := _rng.randf_range(0.0, TAU)
			var sd := _rng.randf_range(0.0, 1.1)
			var sh := _rng.randf_range(1.8, 3.4)
			var stilt := _rng.randf_range(-0.22, 0.22)
			var sbasis := Basis.from_euler(Vector3(stilt, 0.0, stilt * 0.7)).rotated(Vector3.UP, sa)
			crystals_b.append(Transform3D(sbasis.scaled(Vector3(7.5, sh, 7.5)), Vector3(sx + sd * cos(sa), sh * 0.45, sz + sd * sin(sa))))
			spire_shards += 1
		colliders.append(Vector3(sx, sz, 1.5))

	# Boulders and snow drifts across the lowland (decor only, no collision).
	for i in 840:
		var x := _rng.randf_range(-low + 3.0, low - 3.0)
		var z := _rng.randf_range(-low + 3.0, low - 3.0)
		if absf(height_at(x, z)) > 0.05:
			continue
		if Vector2(x, z).length() < 9.0:
			continue
		if absf(x) > low - 5.0 and absf(z) < 8.0 or absf(z) > low - 5.0 and absf(x) < 8.0:
			continue
		# Keep boulders and drifts off frozen ponds and big pieces of decor.
		var in_pond := false
		for pond in ponds:
			if Vector2(x - float(pond.x), z - float(pond.y)).length() < float(pond.z) + 0.8:
				in_pond = true
				break
		if in_pond or not _clear_of_colliders(x, z, 0.9):
			continue
		var kind := _rng.randf()
		var s := _rng.randf_range(0.35, 0.95)
		if kind < 0.45:
			# Snowdrifts: blocked from the side, solid and walkable on top.
			drifts.append(Transform3D(Basis.from_scale(Vector3(s * 2.0, s * 0.26, s * 1.5)), Vector3(x, 0.05, z)))
			colliders.append(Vector3(x, z, s * 1.45))
			low_colliders.append(Vector3(x, z, s * 1.45))
			drift_platforms.append([x, z, s * 2.0, s * 1.5, 0.05 + s * 0.26])
		elif kind < 0.72:
			drifts_b.append(Transform3D(Basis.from_scale(Vector3(s * 1.4, s * 0.18, s * 1.1)), Vector3(x, 0.03, z)))
			colliders.append(Vector3(x, z, s * 1.05))
			low_colliders.append(Vector3(x, z, s * 1.05))
			drift_platforms.append([x, z, s * 1.4, s * 1.1, 0.03 + s * 0.18])
		elif kind < 0.88:
			rocks.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(s * 1.1, s * 0.8, s * 0.95)), Vector3(x, s * 0.35, z)))
			colliders.append(Vector3(x, z, s * 0.92))
		else:
			rocks_l.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(s * 0.7, s * 0.6, s * 0.7)), Vector3(x, s * 0.28, z)))
			colliders.append(Vector3(x, z, s * 0.6))
		var shard_h := _rng.randf_range(0.4, 1.0)
		crystals.append(Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.25, 0.25), 0.0, _rng.randf_range(-0.25, 0.25))).scaled(Vector3(0.9, shard_h, 0.9)), Vector3(x + 0.6, shard_h * 0.45, z - 0.4)))
		colliders.append(Vector3(x + 0.6, z - 0.4, 0.32))
		low_colliders.append(Vector3(x + 0.6, z - 0.4, 0.32))

	_add_multimesh(trunk_mesh, trunk, trunks)
	_add_multimesh(cone, pine, pines)
	_add_multimesh(cone, pine_snow, caps)
	_add_multimesh(shard_mesh, crystal, crystals)
	_add_multimesh(shard_mesh, crystal_bright, crystals_b)
	_add_multimesh(rock_mesh, rock, rocks)
	_add_multimesh(rock_mesh, rock_light, rocks_l)
	_add_multimesh(rock_mesh, snow_bright, drifts)
	_add_multimesh(rock_mesh, snow_blue, drifts_b)

	# Tiny glinting snow crystals on the lowland surface (decor only, no collision).
	var glint_mat := StandardMaterial3D.new()
	glint_mat.albedo_color = Color("#e8f6ff")
	glint_mat.roughness = 0.05
	glint_mat.emission_enabled = true
	glint_mat.emission = Color("#9edcff")
	glint_mat.emission_energy_multiplier = 1.8
	var glint_mesh := CylinderMesh.new()
	glint_mesh.top_radius = 0.0
	glint_mesh.bottom_radius = 0.08
	glint_mesh.height = 0.18
	glint_mesh.radial_segments = 4
	glint_mesh.rings = 1
	var glints: Array = []
	var glint_count := 0
	for _i in 120:
		if glint_count >= 48:
			break
		var gx := _rng.randf_range(-low + 8.0, low - 8.0)
		var gz := _rng.randf_range(-low + 8.0, low - 8.0)
		if absf(height_at(gx, gz)) > 0.05:
			continue
		if Vector2(gx, gz).length() < 10.0:
			continue
		if not _clear_of_colliders(gx, gz, 0.8):
			continue
		var h := _rng.randf_range(0.12, 0.22)
		var tilt := _rng.randf_range(-0.4, 0.4)
		var b := Basis.from_euler(Vector3(tilt, _rng.randf_range(0.0, TAU), tilt * 0.6)).scaled(Vector3(1.0, h * 4.0, 1.0))
		glints.append(Transform3D(b, Vector3(gx, h * 0.5, gz)))
		glint_count += 1
	_add_multimesh(glint_mesh, glint_mat, glints)

	_rebuild_drift_grid()

	# Glowing ice obelisks on the four corner platforms and four edge plateaus.
	var obelisk_mat := StandardMaterial3D.new()
	obelisk_mat.albedo_color = Color("#8fdcff")
	obelisk_mat.roughness = 0.12
	obelisk_mat.emission_enabled = true
	obelisk_mat.emission = Color("#2aa7e0")
	obelisk_mat.emission_energy_multiplier = 1.6
	var obelisk := CylinderMesh.new()
	obelisk.top_radius = 0.0
	obelisk.bottom_radius = 0.62
	obelisk.height = 4.2
	obelisk.radial_segments = 6
	obelisk.rings = 1
	var obelisk_spots: Array = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			obelisk_spots.append(Vector2(sx * (half - 5.5), sz * (half - 5.5)))
	var edge_spot := terrace_start + (half - terrace_start) * 0.5
	for s in [-1.0, 1.0]:
		obelisk_spots.append(Vector2(0.0, s * edge_spot))
		obelisk_spots.append(Vector2(s * edge_spot, 0.0))
	for spot in obelisk_spots:
		var ox := float(spot.x)
		var oz := float(spot.y)
		var oy := height_at(ox, oz)
		var node := MeshInstance3D.new()
		node.mesh = obelisk
		node.material_override = obelisk_mat
		node.position = Vector3(ox, oy + 2.1, oz)
		add_child(node)
		colliders.append(Vector3(ox, oz, 0.92))
		var light := OmniLight3D.new()
		light.light_color = Color("#7fd8ff")
		light.light_energy = 1.3
		light.omni_range = 12.0
		light.position = Vector3(ox, oy + 2.6, oz)
		light.shadow_enabled = false
		add_child(light)
	_rebuild_collider_grid()


func _build_outer_walls() -> void:
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = [Color("#3f5366"), Color("#3a3f66"), Color("#2f5560"), Color("#33364d")][clampi(theme_id - 1, 0, 3)]
	wall_mat.roughness = 0.9
	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color("#e8f3fc")
	snow_mat.roughness = 0.82
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3.ONE
	var walls: Array = []
	var caps: Array = []
	# Solid border: the inner face of every wall block sits exactly on the arena
	# edge (half), so the hero (kept inside PLAYER_BOUND) can never enter a wall.
	var face := half
	var start := -half - 3.2
	var end := half + 3.2
	# Blocks are laid end to end with a small overlap, so the ring around the
	# arena has no gaps between them.
	var overlap := 0.35
	var x := start
	while x < end:
		var w := _rng.randf_range(4.5, 7.5)
		var last := false
		if x + w >= end:
			w = end - x + 0.2
			last = true
		var h := _rng.randf_range(corner_h + 4.0, corner_h + 7.0)
		var d := _rng.randf_range(2.2, 3.2)
		var cx := x + w * 0.5
		# Blocks grow outward from the arena edge: inner face at +-face.
		var edge := face + d * 0.5
		# North / south walls run along X.
		for side in [-1.0, 1.0]:
			walls.append(Transform3D(Basis.from_scale(Vector3(w, h, d)), Vector3(cx, h * 0.5 - 0.6, side * edge)))
			caps.append(Transform3D(Basis.from_scale(Vector3(w * 0.94, 0.35, d * 0.94)), Vector3(cx, h - 0.55, side * edge)))
			# West / east walls run along Z.
			walls.append(Transform3D(Basis.from_scale(Vector3(d, h, w)), Vector3(side * edge, h * 0.5 - 0.6, cx)))
			caps.append(Transform3D(Basis.from_scale(Vector3(d * 0.94, 0.35, w * 0.94)), Vector3(side * edge, h - 0.55, cx)))
		x += w - overlap
		if last:
			break
	# Continuous ice backing behind the blocks: closes every tiny seam and the corners.
	var span := end - start
	var back_h := corner_h + 3.9
	for side in [-1.0, 1.0]:
		walls.append(Transform3D(Basis.from_scale(Vector3(span, back_h, 1.6)), Vector3(0.0, back_h * 0.5 - 0.6, side * (face + 2.3))))
		walls.append(Transform3D(Basis.from_scale(Vector3(1.6, back_h, span)), Vector3(side * (face + 2.3), back_h * 0.5 - 0.6, 0.0)))
	_add_multimesh(wall_mesh, wall_mat, walls)
	_add_multimesh(wall_mesh, snow_mat, caps)


# ===========================================================================
# Cliff and ramp-side dressing
# ===========================================================================

## Quick conservative filter: only cells near a possible cliff need to be
## sampled in _build_cliff_details. On the 600 m map this skips most of the
## flat lowland and the smooth basins.
func _cliff_zone_cell(x: float, z: float) -> bool:
	var ax := absf(x)
	var az := absf(z)
	# Outer terrace boundary and corner plateau steps.
	if absf(ax - terrace_start) <= 2.5 or absf(az - terrace_start) <= 2.5:
		return true
	# Side walls of side ramps along their whole run.
	if ax >= low - 2.5 and ax <= terrace_start + 2.5:
		for off in side_ramp_offsets:
			var d := absf(az - float(off))
			if d >= side_ramp_half_width - 2.5 and d <= side_ramp_half_width + 2.5:
				return true
	if az >= low - 2.5 and az <= terrace_start + 2.5:
		for off in side_ramp_offsets:
			var d := absf(ax - float(off))
			if d >= side_ramp_half_width - 2.5 and d <= side_ramp_half_width + 2.5:
				return true
	# Side walls of the diagonal corner ramps.
	if ax >= low - 2.5 and ax <= terrace_start + 2.5 and az >= low - 2.5 and az <= terrace_start + 2.5 and absf(ax - az) <= corner_ramp_half + 2.5:
		return true
	# Hills and mesas (their ramps also have short side walls).
	for f in hills:
		if absf(x - float(f.x)) <= float(f.hx) + float(f.ramp) + 2.5 and absf(z - float(f.z)) <= float(f.hz) + float(f.ramp) + 2.5:
			return true
	return false


## Finds every vertical face in the height field (terrace walls, corner
## platform steps and the side walls of all ramps) and dresses it with rock
## ribs, ice slabs, snow cornices, snow banks, icicles and a few crystals.
func _build_cliff_details() -> void:
	var rock_dark := StandardMaterial3D.new()
	rock_dark.albedo_color = Color("#3f566e")
	rock_dark.roughness = 0.92
	var rock_mid := StandardMaterial3D.new()
	rock_mid.albedo_color = Color("#5a7590")
	rock_mid.roughness = 0.88
	var ice_slab := StandardMaterial3D.new()
	ice_slab.albedo_color = Color("#8fc4e8")
	ice_slab.roughness = 0.3
	ice_slab.metallic = 0.05
	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color("#eef6fd")
	snow_mat.roughness = 0.84
	var snow_blue := StandardMaterial3D.new()
	snow_blue.albedo_color = Color("#bcd8f0")
	snow_blue.roughness = 0.88
	var icicle_mat := StandardMaterial3D.new()
	icicle_mat.albedo_color = Color("#c9ecff")
	icicle_mat.roughness = 0.12
	icicle_mat.emission_enabled = true
	icicle_mat.emission = Color("#58c4f5")
	icicle_mat.emission_energy_multiplier = 0.55
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = Color("#92dfff")
	crystal_mat.roughness = 0.1
	crystal_mat.emission_enabled = true
	crystal_mat.emission = Color("#46c3f5")
	crystal_mat.emission_energy_multiplier = 1.0

	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 2.0
	rock_mesh.radial_segments = 6
	rock_mesh.rings = 3
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3.ONE
	var snow_mesh := SphereMesh.new()
	snow_mesh.radius = 1.0
	snow_mesh.height = 2.0
	snow_mesh.radial_segments = 8
	snow_mesh.rings = 4
	var icicle_mesh := CylinderMesh.new()
	icicle_mesh.top_radius = 0.11
	icicle_mesh.bottom_radius = 0.0
	icicle_mesh.height = 1.0
	icicle_mesh.radial_segments = 5
	icicle_mesh.rings = 1
	var shard_mesh := CylinderMesh.new()
	shard_mesh.top_radius = 0.0
	shard_mesh.bottom_radius = 0.16
	shard_mesh.height = 1.0
	shard_mesh.radial_segments = 5
	shard_mesh.rings = 1

	var acc := {
		"rocks_d": [], "rocks_l": [], "slabs": [], "snow_caps": [],
		"snow_banks": [], "icicles": [], "crystals": [],
	}
	var lim := int(round(half)) - 1
	for iz in range(-lim, lim + 1):
		for ix in range(-lim, lim + 1):
			var x := float(ix)
			var z := float(iz)
			if not _cliff_zone_cell(x, z):
				continue
			_dress_cliff(acc, x, z, 1.0, 0.0)
			_dress_cliff(acc, x, z, 0.0, 1.0)

	_add_multimesh(rock_mesh, rock_dark, acc["rocks_d"])
	_add_multimesh(rock_mesh, rock_mid, acc["rocks_l"])
	_add_multimesh(slab_mesh, ice_slab, acc["slabs"])
	_add_multimesh(snow_mesh, snow_mat, acc["snow_caps"])
	_add_multimesh(snow_mesh, snow_blue, acc["snow_banks"])
	_add_multimesh(icicle_mesh, icicle_mat, acc["icicles"])
	_add_multimesh(shard_mesh, crystal_mat, acc["crystals"])


## One cliff sample at (x, z), probed along (dx, dz). Adds decor transforms to `acc`.
func _dress_cliff(acc: Dictionary, x: float, z: float, dx: float, dz: float) -> void:
	var eps := 0.25
	var h0 := height_at(x - dx * eps, z - dz * eps)
	var h1 := height_at(x + dx * eps, z + dz * eps)
	var nx := dx
	var nz := dz
	var low_h := h1
	var high_h := h0
	if h1 > h0:
		nx = -dx
		nz = -dz
		low_h = h0
		high_h = h1
	var wall_h := high_h - low_h
	if wall_h < 0.35 or wall_h > 8.5:
		return
	var rng := _rng
	var tx := -nz
	var tz := nx
	# Sloped high side = ramp: keep the climbable top edge and its glow strip clear.
	var high_sloped := absf(height_at(x - nx * 1.2, z - nz * 1.2) - high_h) > 0.2

	# Snow lip / cornice along the rim. Ramp flanks get a thin, tidy lip.
	if rng.randf() < (0.6 if high_sloped else 0.85):
		if high_sloped:
			var g := rng.randf_range(0.24, 0.42)
			var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3(g, rng.randf_range(0.12, 0.2), rng.randf_range(0.22, 0.34)))
			var gn := rng.randf_range(0.14, 0.28)
			acc["snow_caps"].append(Transform3D(b, Vector3(x + nx * gn + tx * rng.randf_range(-0.15, 0.15), high_h - rng.randf_range(0.08, 0.16), z + nz * gn + tz * rng.randf_range(-0.15, 0.15))))
		else:
			var g2 := rng.randf_range(0.5, 0.92)
			var b2 := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3(g2, rng.randf_range(0.2, 0.4), rng.randf_range(0.5, 0.86)))
			var off := -rng.randf_range(0.08, 0.22)
			acc["snow_caps"].append(Transform3D(b2, Vector3(x + nx * off, high_h + 0.04, z + nz * off)))

	# Rock ribs on the face. Ramp flanks keep fewer and smaller ribs.
	if rng.randf() < (0.42 if high_sloped else 0.78):
		var d := rng.randf_range(0.32, 0.56)
		var w := rng.randf_range(0.45, 0.82)
		var sy := 0.0
		var cy := 0.0
		var push := 0.0
		if high_sloped:
			d *= 0.8
			w *= 0.8
			sy = wall_h * rng.randf_range(0.24, 0.4)
			cy = low_h + wall_h * rng.randf_range(0.2, 0.36)
			push = d * 0.5
		else:
			sy = wall_h * rng.randf_range(0.34, 0.62) + 0.18
			cy = low_h + wall_h * rng.randf_range(0.38, 0.56)
			push = d * 0.38
		cy = maxf(cy, low_h + sy * 0.55)
		var along := rng.randf_range(-0.22, 0.22)
		var tilt := rng.randf_range(-0.25, 0.25)
		var b3 := Basis.from_euler(Vector3(tilt, rng.randf_range(0.0, TAU), 0.0)) * Basis.from_scale(Vector3(w, sy, d))
		var p3 := Vector3(x + nx * push + tx * along, cy, z + nz * push + tz * along)
		if rng.randf() < 0.55:
			acc["rocks_d"].append(Transform3D(b3, p3))
		else:
			acc["rocks_l"].append(Transform3D(b3, p3))

	# Angular ice slabs wedged into the wall.
	if rng.randf() < (0.22 if high_sloped else 0.4):
		var sw := rng.randf_range(0.6, 1.25)
		var sh := rng.randf_range(0.35, 0.75) * (0.6 + wall_h * 0.16)
		var sd := rng.randf_range(0.28, 0.5)
		var yaw := atan2(nx, nz) + rng.randf_range(-0.35, 0.35)
		var b4 := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(sw, sh, sd))
		var p4 := Vector3(x + nx * sd * 0.35, low_h + sh * rng.randf_range(0.45, 1.15) + 0.05, z + nz * sd * 0.35)
		acc["slabs"].append(Transform3D(b4, p4))

	# Snow bank drifted against the foot of the wall.
	if rng.randf() < (0.45 if high_sloped else 0.62):
		var bw := rng.randf_range(0.55, 0.95)
		var bh := rng.randf_range(0.15, 0.3)
		var bd := rng.randf_range(0.42, 0.72)
		var b5 := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3(bw, bh, bd))
		var bn := rng.randf_range(0.4, 0.8)
		acc["snow_banks"].append(Transform3D(b5, Vector3(x + nx * bn + tx * rng.randf_range(-0.25, 0.25), low_h + 0.04, z + nz * bn + tz * rng.randf_range(-0.25, 0.25))))

	# Hanging icicles under the upper rim of tall faces (not on ramp flanks).
	if wall_h > 1.3 and not high_sloped and rng.randf() < 0.24:
		var ilen := rng.randf_range(0.35, 0.85)
		var iw := rng.randf_range(0.55, 0.95)
		var in_ := rng.randf_range(0.15, 0.35)
		acc["icicles"].append(Transform3D(Basis.from_scale(Vector3(iw, ilen, iw)), Vector3(x + nx * in_ + tx * rng.randf_range(-0.25, 0.25), high_h - 0.1 - ilen * 0.5, z + nz * in_ + tz * rng.randf_range(-0.25, 0.25))))

	# A few glowing ice crystals grow out of the rock.
	if wall_h > 1.5 and rng.randf() < (0.02 if high_sloped else 0.04):
		for _k in rng.randi_range(1, 3):
			var ch := rng.randf_range(0.7, 1.5)
			var yaw_c := rng.randf_range(0.0, TAU)
			var tilt_c := rng.randf_range(-0.4, 0.4)
			var b6 := Basis.from_euler(Vector3(tilt_c, yaw_c, tilt_c * 0.6)) * Basis.from_scale(Vector3(1.2, ch, 1.2))
			var cp := Vector3(x + nx * rng.randf_range(0.28, 0.5) + tx * rng.randf_range(-0.35, 0.35), low_h + wall_h * rng.randf_range(0.2, 0.5), z + nz * rng.randf_range(0.28, 0.5) + tz * rng.randf_range(-0.35, 0.35))
			acc["crystals"].append(Transform3D(b6, cp))
