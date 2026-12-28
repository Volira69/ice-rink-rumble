class_name SpatialHash
extends RefCounted
## Uniform grid on the XZ plane. The arena is flat, so distances ignore Y:
## enemies stand at y=0 while fish fly at y~1.0, and a 3D distance would make
## hits and separation checks wrong.
##
## Rebuild once per physics frame (O(n)); queries only touch nearby cells.

var cell_size: float = 4.0
var grid: Dictionary = {}  # Vector2i -> Array[Node3D]


func _init(p_cell_size: float = 4.0) -> void:
	cell_size = maxf(0.5, p_cell_size)


func key(pos: Vector3) -> Vector2i:
	return Vector2i(int(floor(pos.x / cell_size)), int(floor(pos.z / cell_size)))


func clear() -> void:
	grid.clear()


func insert(node: Node3D) -> void:
	var k := key(node.global_position)
	if not grid.has(k):
		grid[k] = []
	grid[k].append(node)


func rebuild(enemies: Array) -> void:
	# Reuse the existing cell arrays instead of allocating a new dictionary and
	# new arrays every physics frame.
	for k in grid:
		grid[k].clear()
	for e in enemies:
		if e != null and is_instance_valid(e):
			var pos: Vector3 = e.global_position
			var k := Vector2i(int(floor(pos.x / cell_size)), int(floor(pos.z / cell_size)))
			var arr = grid.get(k)
			if arr == null:
				arr = []
				grid[k] = arr
			arr.append(e)


static func _d2_xz(pos: Vector3, other: Vector3) -> float:
	var dx := pos.x - other.x
	var dz := pos.z - other.z
	return dx * dx + dz * dz


## Nearest live enemy to `pos` within `max_radius` (or unlimited if <= 0).
## Expands the searched cell span so ranges larger than one cell stay accurate.
func get_nearest(pos: Vector3, max_radius: float = -1.0) -> Node3D:
	var k := key(pos)
	var span := 1
	if max_radius > 0.0:
		span = maxi(1, int(ceil(max_radius / cell_size)))
	var r2 := max_radius * max_radius if max_radius > 0.0 else INF
	var best: Node3D = null
	var best_dist := INF
	for dx in range(-span, span + 1):
		for dz in range(-span, span + 1):
			var cell: Array = grid.get(Vector2i(k.x + dx, k.y + dz), [])
			for e in cell:
				if e == null or not is_instance_valid(e):
					continue
				if not e.alive:
					continue
				var d := _d2_xz(pos, e.global_position)
				if d >= best_dist or d > r2:
					continue
				best_dist = d
				best = e
	return best


## Every live entry currently in the grid (used by the minimap for the full
## 150x150 arena). Cost is O(n); empty cells are never touched.
func get_all() -> Array:
	var result: Array = []
	for cell in grid.values():
		for e in cell:
			if e == null or not is_instance_valid(e):
				continue
			if not e.alive:
				continue
			result.append(e)
	return result


func get_in_radius(pos: Vector3, radius: float) -> Array:
	var k := key(pos)
	var cells := maxi(1, int(ceil(radius / cell_size)))
	var result: Array = []
	var r2 := radius * radius
	for dx in range(-cells, cells + 1):
		for dz in range(-cells, cells + 1):
			var cell: Array = grid.get(Vector2i(k.x + dx, k.y + dz), [])
			for e in cell:
				if e == null or not is_instance_valid(e):
					continue
				if not e.alive:
					continue
				if _d2_xz(pos, e.global_position) <= r2:
					result.append(e)
	return result


## Enemies inside a horizontal cone. `dir` is flattened to the XZ plane.
func get_in_cone(pos: Vector3, dir: Vector3, radius: float, angle_deg: float) -> Array:
	var candidates := get_in_radius(pos, radius)
	var result: Array = []
	var half_angle := deg_to_rad(angle_deg * 0.5)
	var dir_flat := Vector3(dir.x, 0.0, dir.z)
	if dir_flat.length_squared() < 0.0001:
		return candidates
	dir_flat = dir_flat.normalized()
	for e in candidates:
		var to_e: Vector3 = e.global_position - pos
		to_e.y = 0.0
		if to_e.length_squared() < 0.0001:
			result.append(e)
			continue
		if dir_flat.angle_to(to_e.normalized()) <= half_angle:
			result.append(e)
	return result
