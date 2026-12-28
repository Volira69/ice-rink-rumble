class_name XpOrb
extends Node3D
## Glowing experience core dropped by defeated enemies. It is bright blue on
## the white snow: emissive gem + pulsing blue halo, spinning and bobbing. Once
## the hero's pickup radius reaches it (or the magnet pulls it) the core is
## sucked toward the hero and leaves a short glowing tail behind it.

static var _mesh_cache := {}
static var _material_cache := {}

var main
var value := 5
var base_y := 0.44
var phase := 0.0
var age := 0.0
var magnetized := false
var magnet_speed := 0.0
var visual: MeshInstance3D
var _halo: MeshInstance3D
var _trail: MeshInstance3D
var _collected := false


func setup(p_main, spawn_position: Vector3, p_value: int) -> void:
	main = p_main
	value = p_value
	global_position = spawn_position
	phase = float(p_value) * 1.7 + spawn_position.x * 0.31 + spawn_position.z * 0.23


func _ready() -> void:
	visual = MeshInstance3D.new()
	visual.mesh = _get_gem_mesh()
	visual.material_override = _get_gem_material(value >= 20)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	var big := value >= 20
	visual.scale = Vector3.ONE * (1.45 if big else (1.15 if value >= 8 else 1.0))

	# Blue halo: alpha-blended (not additive) so it stays visible on white snow.
	_halo = MeshInstance3D.new()
	_halo.mesh = _get_halo_mesh()
	_halo.material_override = _get_halo_material(big)
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.position = Vector3(0.0, base_y, 0.0)
	add_child(_halo)

	# Suction tail: sits behind the core while it flies to the hero.
	_trail = MeshInstance3D.new()
	_trail.mesh = _get_gem_mesh()
	_trail.material_override = _get_trail_material()
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.scale = Vector3.ONE * 0.62
	_trail.position = Vector3(0.0, base_y, 0.0)
	_trail.visible = false
	add_child(_trail)


func _get_gem_mesh() -> Mesh:
	if not _mesh_cache.has("gem"):
		var sphere := SphereMesh.new()
		sphere.radius = 0.19
		sphere.height = 0.58
		sphere.radial_segments = 4
		sphere.rings = 1
		_mesh_cache["gem"] = sphere
	return _mesh_cache["gem"]


func _get_halo_mesh() -> Mesh:
	if not _mesh_cache.has("halo"):
		var sphere := SphereMesh.new()
		sphere.radius = 0.46
		sphere.height = 0.92
		sphere.radial_segments = 10
		sphere.rings = 5
		_mesh_cache["halo"] = sphere
	return _mesh_cache["halo"]


func _get_gem_material(big: bool) -> StandardMaterial3D:
	var key := "big" if big else "small"
	if not _material_cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#ffe07a") if big else Color("#7beaff")
		mat.emission_enabled = true
		mat.emission = Color("#ffb52e") if big else Color("#27c9ff")
		mat.emission_energy_multiplier = 3.4
		mat.roughness = 0.12
		mat.metallic = 0.15
		mat.rim_enabled = true
		mat.rim = 0.6
		_material_cache[key] = mat
	return _material_cache[key]


func _get_halo_material(big: bool) -> StandardMaterial3D:
	var key := "halo_big" if big else "halo_small"
	if not _material_cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.10, 0.47, 1.0, 0.42) if big else Color(0.12, 0.52, 1.0, 0.34)
		_material_cache[key] = mat
	return _material_cache[key]


func _get_trail_material() -> StandardMaterial3D:
	if not _material_cache.has("trail"):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.45, 0.86, 1.0, 0.55)
		_material_cache["trail"] = mat
	return _material_cache["trail"]


func _process(delta: float) -> void:
	if _collected:
		return
	age += delta
	# Stay on the local ground height (ramps, terraces).
	global_position.y = Arena.height_at(global_position.x, global_position.z)
	var pulse := 1.0 + 0.16 * sin(age * 5.2 + phase)
	if visual:
		visual.position.y = base_y + sin(age * 3.8 + phase) * 0.11
		visual.rotation.y += delta * (5.2 if magnetized else 2.8)
		visual.rotation.z = sin(age * 2.1 + phase) * 0.20
	if _halo:
		_halo.position.y = base_y + sin(age * 3.8 + phase) * 0.05
		var hs := pulse * (1.25 if magnetized else 1.0)
		_halo.scale = Vector3(hs, hs, hs)
	if _trail:
		_trail.visible = magnetized
		if magnetized:
			# The tail node trails in world space behind the core.
			var target := global_position + Vector3(0.0, base_y, 0.0)
			_trail.global_position = _trail.global_position.lerp(target, 1.0 - exp(-14.0 * delta))
			_trail.global_position.y = Arena.height_at(_trail.global_position.x, _trail.global_position.z) + base_y
			var stretch := clampf(1.0 + _trail.global_position.distance_to(target) * 0.55, 1.0, 2.6)
			_trail.scale = Vector3(0.55, 0.55 * stretch, 0.55)
