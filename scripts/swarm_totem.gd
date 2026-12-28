class_name SwarmTotem
extends Node3D
## Totem of onslaught ("Тотем натиска"). The hero presses E next to it and it
## applies at once, without a window: every totem adds +1 enemy per second to
## the spawn rate for the rest of the run and the HUD shows the difficulty
## percent. A limited number of totems stands on each level.

const USE_RADIUS := 2.9
const LABEL_SHOW_DIST := 15.0

static var _label_font: Font

var main
var _used := false
var _time := 0.0
var _gem: MeshInstance3D
var _ring_node: MeshInstance3D
var _light: OmniLight3D
var _label: Label3D
var _gem_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
var _gem_base_y := 2.98


static func _make_mat(color: Color, roughness: float, emission: Color = Color(0, 0, 0, 0), energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	if energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = energy
	return mat


func setup(p_main) -> void:
	main = p_main
	_build()


func _build() -> void:
	var stone_dark := _make_mat(Color("#3d2a3a"), 0.9)
	var stone_mid := _make_mat(Color("#6d4d63"), 0.84)
	var stone_light := _make_mat(Color("#8a647e"), 0.8)
	_gem_mat = _make_mat(Color("#ff6a55"), 0.12, Color("#ff4433"), 2.4)
	_ring_mat = _make_mat(Color("#ff5c4a"), 0.2, Color("#ff4433"), 1.7)

	# Plinth.
	var plinth := CylinderMesh.new()
	plinth.top_radius = 0.82
	plinth.bottom_radius = 1.02
	plinth.height = 0.5
	plinth.radial_segments = 8
	plinth.rings = 1
	_attach(plinth, stone_dark, Vector3(0.0, 0.25, 0.0))

	# Shaft: a hex obelisk that tapers upward.
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.3
	shaft.bottom_radius = 0.56
	shaft.height = 2.05
	shaft.radial_segments = 6
	shaft.rings = 1
	_attach(shaft, stone_mid, Vector3(0.0, 1.52, 0.0))

	# Collar under the gem.
	var collar := TorusMesh.new()
	collar.inner_radius = 0.3
	collar.outer_radius = 0.46
	collar.rings = 16
	collar.ring_segments = 6
	_attach(collar, stone_light, Vector3(0.0, 2.56, 0.0))

	# Glowing spikes around the top.
	var spike_mesh := CylinderMesh.new()
	spike_mesh.top_radius = 0.0
	spike_mesh.bottom_radius = 0.1
	spike_mesh.height = 0.5
	spike_mesh.radial_segments = 4
	spike_mesh.rings = 1
	for i in 3:
		var a := TAU * float(i) / 3.0
		var spike := _attach(spike_mesh, _ring_mat, Vector3(cos(a) * 0.34, 2.78, sin(a) * 0.34))
		spike.rotation = Vector3(sin(a) * 0.45, 0.0, -cos(a) * 0.45)
		spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Floating crystal gem.
	var gem_mesh := SphereMesh.new()
	gem_mesh.radius = 0.27
	gem_mesh.height = 0.76
	gem_mesh.radial_segments = 4
	gem_mesh.rings = 1
	_gem = _attach(gem_mesh, _gem_mat, Vector3(0.0, _gem_base_y, 0.0))
	_gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Red ring on the snow: marks the totem from far away.
	var ring := TorusMesh.new()
	ring.inner_radius = 1.05
	ring.outer_radius = 1.24
	ring.rings = 28
	ring.ring_segments = 6
	_ring_node = _attach(ring, _ring_mat, Vector3(0.0, 0.07, 0.0))
	_ring_node.scale = Vector3(1.0, 0.35, 1.0)
	_ring_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_light = OmniLight3D.new()
	_light.light_color = Color("#ff6a55")
	_light.light_energy = 1.0
	_light.omni_range = 7.5
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, _gem_base_y, 0.0)
	add_child(_light)

	if _label_font == null:
		_label_font = load("res://assets/fonts/RussoOne-Regular.ttf")
	_label = Label3D.new()
	_label.font = _label_font
	_label.font_size = 52
	_label.pixel_size = 0.0066
	_label.outline_size = 12
	_label.outline_modulate = Color(0.1, 0.02, 0.03, 0.95)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 11
	_label.text = "ТОТЕМ НАТИСКА"
	_label.modulate = Color("#ff9a7a")
	_label.position = Vector3(0.0, 3.95, 0.0)
	_label.visible = false
	add_child(_label)


func _attach(mesh: Mesh, material: Material, pos: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	add_child(node)
	return node


func is_used() -> bool:
	return _used


## Applies the totem at once. Returns false when it was already used.
func use() -> bool:
	if _used:
		return false
	_used = true
	_gem_mat.albedo_color = Color("#6b5a5e")
	_gem_mat.emission = Color("#7a4a44")
	_gem_mat.emission_energy_multiplier = 0.35
	_ring_mat.albedo_color = Color("#6b5a5e")
	_ring_mat.emission = Color("#7a4a44")
	_ring_mat.emission_energy_multiplier = 0.4
	if _ring_node != null and is_instance_valid(_ring_node):
		_ring_node.visible = false
	if _light != null:
		_light.light_energy = 0.2
	if _label != null:
		_label.text = "Тотем погашен"
		_label.modulate = Color(0.72, 0.68, 0.7)
	return true


func _physics_process(delta: float) -> void:
	_time += delta
	if _gem != null:
		_gem.rotation.y += delta * 1.8
		_gem.position.y = _gem_base_y + sin(_time * 2.4) * 0.08
	if _light != null and not _used:
		_light.light_energy = 0.95 + 0.3 * sin(_time * 3.1)
	if _label == null or main == null:
		return
	var dist := INF
	if main.is_gameplay_running() and main.player != null and not main.player.is_dead:
		var pp: Vector3 = main.player.global_position
		dist = Vector2(pp.x - global_position.x, pp.z - global_position.z).length()
	_label.visible = dist <= LABEL_SHOW_DIST
