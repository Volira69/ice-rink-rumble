class_name TreasureChest
extends Node3D
## Treasure chest on the arena. Opens by the E key for run coins (the price
## grows with every opened chest); GameMain handles the key and the price.

## Chest types: common (brown wood, standard pool), rare (gold, glowing,
## guarantees a rare / epic / legendary item and may add a bonus) and free
## (icy blue, opens without coins; one per level and from chest-carrier mobs).
var main
var chest_id := 0
var rare := false
var free := false
var auto_open := false
var opened := false
var model: Node3D
var anim_player: AnimationPlayer
var _time := 0.0
var _base_y := 0.0
var _rare_overlay: StandardMaterial3D
var _rare_meshes: Array[MeshInstance3D] = []
var _spark_ring: MeshInstance3D


func setup(p_main, p_id: int, p_rare: bool = false, p_free: bool = false) -> void:
	main = p_main
	chest_id = p_id
	rare = p_rare
	free = p_free and not p_rare
	_base_y = global_position.y
	model = load("res://assets/models/chest.glb").instantiate()
	add_child(model)
	anim_player = _find_animation_player(model)
	if anim_player and anim_player.has_animation("closed"):
		anim_player.play("closed")
	_build_glow()
	if rare or free:
		_build_rare_visuals()
	scale = Vector3(0.02, 0.02, 0.02)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Collision: the hero bumps into the chest.
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 1.0, 0.9)
	shape.shape = box
	shape.position = Vector3(0.0, 0.5, 0.0)
	body.add_child(shape)

	# Register in the arena collider grid so the hero bumps into it.
	Arena.colliders.append(Vector3(global_position.x, global_position.z, 1.0))
	Arena._rebuild_collider_grid()


func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null


func _build_glow() -> void:
	var ring := MeshInstance3D.new()
	ring.name = "GlowRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.72
	torus.rings = 24
	torus.ring_segments = 6
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if free:
		# Solid alpha-blended ice-blue ring for the free chest.
		mat.albedo_color = Color(0.32, 0.86, 1.0, 0.95)
	elif rare:
		# Solid alpha-blended gold ring reads clearly on white snow.
		mat.albedo_color = Color(1.0, 0.80, 0.22, 0.95)
	else:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(1.0, 0.76, 0.42, 0.55)
	mat.emission_enabled = true
	if free:
		mat.emission = Color("#3fd0ff")
	elif rare:
		mat.emission = Color("#ffb31f")
	else:
		mat.emission = Color("#ffc24a")
	mat.emission_energy_multiplier = 2.2 if (rare or free) else 1.2
	ring.material_override = mat
	ring.position = Vector3(0.0, 0.06, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if free:
		ring.scale = Vector3.ONE * 1.12
	elif rare:
		ring.scale = Vector3.ONE * 1.18
	add_child(ring)

	var light := OmniLight3D.new()
	if free:
		light.light_color = Color("#7fe4ff")
	elif rare:
		light.light_color = Color("#ffc93c")
	else:
		light.light_color = Color("#ffd166")
	light.light_energy = 2.2 if free else (2.6 if rare else 1.3)
	light.omni_range = 3.8 if free else (4.6 if rare else 2.6)
	light.position = Vector3(0.0, 0.95, 0.0)
	light.shadow_enabled = false
	add_child(light)


## Rare chests get a golden emission sheen, a tilting halo ring and faster
## sparkle motion, so they stand out from common brown chests at a glance.
func _build_rare_visuals() -> void:
	_rare_overlay = StandardMaterial3D.new()
	_rare_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rare_overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_rare_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rare_overlay.albedo_color = Color(0.28, 0.74, 1.0, 0.46) if free else Color(1.0, 0.76, 0.20, 0.42)
	_collect_rare_meshes(model)
	for mesh in _rare_meshes:
		mesh.material_overlay = _rare_overlay
	_spark_ring = MeshInstance3D.new()
	_spark_ring.name = "RareHalo"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.78
	torus.outer_radius = 0.86
	torus.rings = 28
	torus.ring_segments = 6
	_spark_ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.62, 0.92, 1.0, 0.88) if free else Color(1.0, 0.90, 0.45, 0.85)
	mat.emission_enabled = true
	mat.emission = Color("#4fd8ff") if free else Color("#ffd25e")
	mat.emission_energy_multiplier = 1.9 if free else 1.8
	_spark_ring.material_override = mat
	_spark_ring.position = Vector3(0.0, 0.95, 0.0)
	_spark_ring.rotation = Vector3(deg_to_rad(62.0), 0.0, 0.0)
	_spark_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spark_ring)


func _collect_rare_meshes(root: Node) -> void:
	if root is MeshInstance3D:
		_rare_meshes.append(root)
	for child in root.get_children():
		_collect_rare_meshes(child)


func _physics_process(delta: float) -> void:
	if opened or main == null:
		return
	_time += delta
	if not main.is_gameplay_running():
		return
	var fancy := rare or free
	# No rotation: the chest stands still.
	var glow := get_node_or_null("GlowRing")
	if glow is MeshInstance3D:
		var p := 1.0 + (0.14 if rare else (0.12 if free else 0.08)) * sin(_time * (7.0 if rare else (5.8 if free else 4.5)))
		var base_s := 1.18 if rare else (1.12 if free else 1.0)
		glow.scale = Vector3(p * base_s, 1.0, p * base_s)
	if fancy:
		if _spark_ring != null:
			_spark_ring.rotation.y += delta * (2.6 if rare else 2.0)
			_spark_ring.rotation.x = deg_to_rad(62.0) + sin(_time * 3.0) * 0.25
			_spark_ring.position.y = 0.95 + sin(_time * 4.0) * 0.12
		if _rare_overlay != null:
			var k := 0.5 + 0.5 * sin(_time * 5.6)
			if free:
				_rare_overlay.albedo_color = Color(0.26, 0.72, 1.0, 0.26 + 0.34 * k)
			else:
				_rare_overlay.albedo_color = Color(1.0, 0.74, 0.22, 0.28 + 0.34 * k)
	# The chest opens only by the E key: main.gd checks the distance and coins.


func _exit_tree() -> void:
	Arena.colliders.erase(Vector3(global_position.x, global_position.z, 1.0))
	Arena._rebuild_collider_grid()


func open() -> void:
	if opened:
		return
	opened = true
	# Remove from arena collider grid so hero can walk through immediately.
	Arena.colliders.erase(Vector3(global_position.x, global_position.z, 1.0))
	Arena._rebuild_collider_grid()
	if anim_player:
		if anim_player.has_animation("open"):
			anim_player.play("open")
		elif anim_player.has_animation("closed"):
			anim_player.stop()
	# Face the hero as it opens.
	var player = main.player if main != null else null
	if player != null:
		var to_p: Vector3 = player.global_position - global_position
		if to_p.length_squared() > 0.01:
			var target_yaw := atan2(to_p.x, to_p.z)
			create_tween().tween_property(self, "rotation:y", target_yaw, 0.18)
	main.on_chest_opened(self)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", _base_y + 0.55, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector3.ONE * 1.12, 0.2)
	tw.chain().tween_property(self, "scale", Vector3.ONE * 0.01, 0.28).set_delay(0.25)
	tw.chain().tween_callback(queue_free)
