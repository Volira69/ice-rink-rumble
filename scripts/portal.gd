class_name SpawnPortal
extends Node3D
## Visible spawn portal for phase-2 elites and minibosses. The portal itself is
## only a countdown visual; GameMain spawns the enemy when its timer ends.

static var _mesh_cache := {}
static var _material_cache := {}

var is_boss := false
var modifier := ""
var accent := Color("#7FD8FF")  # ice_blue
var _tilt_ring: MeshInstance3D
var _beam: MeshInstance3D
var _base_ring: MeshInstance3D
var _time := 0.0

# Colors from palette: snow_white #F7FCFF, ice_blue #7FD8FF, deep_blue #0C1B36,
# penguin_black #1A1A2E, beak_orange #FF8A3C, gold #FFD166
# Rarity: common #DBE9F7, uncommon #7DFF9B, rare #7FD8FF, epic #C79BFF, legendary #FFD166

static func _ring_mesh(inner_radius: float, thickness: float) -> TorusMesh:
	var key := "%.2f_%.2f" % [inner_radius, thickness]
	if not _mesh_cache.has(key):
		var torus := TorusMesh.new()
		torus.inner_radius = inner_radius
		torus.outer_radius = inner_radius + thickness
		torus.rings = 28
		torus.ring_segments = 6
		_mesh_cache[key] = torus
	return _mesh_cache[key]

static func _glow_material(key: String, alpha: float) -> StandardMaterial3D:
	var color_map := {
		"snow_white": Color("#F7FCFF"),
		"ice_blue": Color("#7FD8FF"),
		"deep_blue": Color("#0C1B36"),
		"penguin_black": Color("#1A1A2E"),
		"beak_orange": Color("#FF8A3C"),
		"gold": Color("#FFD166"),
		"rarity_common": Color("#DBE9F7"),
		"rarity_uncommon": Color("#7DFF9B"),
		"rarity_rare": Color("#7FD8FF"),
		"rarity_epic": Color("#C79BFF"),
		"rarity_legendary": Color("#FFD166"),
	}
	var color: Color = color_map.get(key, Color.WHITE)
	var mat_key := "%s_%.2f" % [color.to_html(false), alpha]
	if not _material_cache.has(mat_key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(color.r, color.g, color.b, alpha)
		mat.roughness = 0.6
		_material_cache[mat_key] = mat
	return _material_cache[mat_key]

func setup(p_boss: bool, p_modifier: String = "") -> void:
	is_boss = p_boss
	modifier = p_modifier
	accent = Color("#FF8A3C") if is_boss else Color("#7FD8FF")
	_build()

func _build() -> void:
	_base_ring = MeshInstance3D.new()
	_base_ring.mesh = _ring_mesh(0.82, 0.11)
	_base_ring.material_override = _glow_material("ice_blue", 0.92)
	_base_ring.position = Vector3(0.0, 0.06, 0.0)
	_base_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_base_ring)

	_tilt_ring = MeshInstance3D.new()
	_tilt_ring.mesh = _ring_mesh(0.62, 0.075)
	_tilt_ring.material_override = _glow_material("ice_blue", 0.9)
	_tilt_ring.position = Vector3(0.0, 0.92, 0.0)
	_tilt_ring.rotation = Vector3(deg_to_rad(68.0), 0.0, 0.0)
	_tilt_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tilt_ring)

	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.2
	cyl.bottom_radius = 0.36
	cyl.height = 2.5
	cyl.radial_segments = 12
	cyl.rings = 1
	_beam.mesh = cyl
	_beam.material_override = _glow_material("ice_blue", 0.34)
	_beam.position = Vector3(0.0, 1.25, 0.0)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)

	var light := OmniLight3D.new()
	light.light_color = accent
	light.light_energy = 2.2 if is_boss else 1.5
	light.omni_range = 4.2 if is_boss else 3.2
	light.position = Vector3(0.0, 1.0, 0.0)
	light.shadow_enabled = false
	add_child(light)

	if is_boss:
		scale = Vector3.ONE * 1.25

func _process(delta: float) -> void:
	_time += delta
	if _tilt_ring:
		_tilt_ring.rotation.y += delta * 2.8
		_tilt_ring.rotation.z = sin(_time * 4.0) * 0.25
	if _beam:
		var p := 0.9 + 0.14 * sin(_time * 6.5)
		_beam.scale = Vector3(p, 1.0, p)
		_beam.rotation.y += delta * 1.4
	if _base_ring:
		var p2 := 1.0 + 0.08 * sin(_time * 5.2)
		_base_ring.scale = Vector3(p2, 1.0, p2)