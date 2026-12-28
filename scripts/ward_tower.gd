class_name WardTower
extends Node3D
## Small beacon tower on the lowland. A glowing ring on the snow marks its
## zone: stand inside for 5 seconds without leaving and the tower grants one
## random chest-style reward. After that it stays used until the run ends.

const ZONE_RADIUS := 5.0
const CHANNEL_TIME := 5.0
const TOWER_COLLIDER_RADIUS := 1.15
const LABEL_SHOW_DIST := 18.0

const ZONE_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float progress = 0.0;
uniform float active = 0.0;
uniform float dim = 0.0;
uniform vec4 calm_color : source_color = vec4(0.20, 0.66, 1.0, 1.0);
uniform vec4 active_color : source_color = vec4(1.0, 0.78, 0.28, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float edge = smoothstep(0.86, 0.925, r) * (1.0 - smoothstep(0.965, 1.0, r));
	float glow = (1.0 - smoothstep(0.0, 1.0, r)) * (0.10 + 0.07 * active);
	float ang = atan(p.x, p.y) / 6.2831853 + 0.5;
	float sweep = smoothstep(0.0, 0.02, progress - ang) * step(r, 0.9);
	vec3 col = mix(calm_color.rgb, active_color.rgb, active);
	float a = edge * 0.95 + glow * (1.0 - dim * 0.5) + sweep * (0.18 + 0.38 * active);
	ALBEDO = col * (1.0 - dim * 0.5);
	ALPHA = clamp(a * (1.0 - dim * 0.45), 0.0, 1.0);
}
"""

static var _zone_shader: Shader
static var _zone_mesh: PlaneMesh
static var _label_font: Font
static var _mat_cache := {}

var main
var _progress := 0.0
var _used := false
var _inside := false
var _active_vis := 0.0
var _dim_vis := 0.0
var _time := 0.0
var _zone_mat: ShaderMaterial
var _crystal: MeshInstance3D
var _zone: MeshInstance3D
var _light: OmniLight3D
var _label: Label3D


static func _shared_mat(key: String, color: Color, roughness: float, emission: Color = Color(0, 0, 0, 0), emission_energy: float = 0.0) -> StandardMaterial3D:
	if not _mat_cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = roughness
		if emission_energy > 0.0:
			mat.emission_enabled = true
			mat.emission = emission
			mat.emission_energy_multiplier = emission_energy
		_mat_cache[key] = mat
	return _mat_cache[key]


func setup(p_main) -> void:
	main = p_main
	_build()


func _build() -> void:
	var stone_dark := _shared_mat("stone_dark", Color("#5f768e"), 0.9)
	var stone_mid := _shared_mat("stone_mid", Color("#8da6bd"), 0.86)
	var stone_light := _shared_mat("stone_light", Color("#a9c0d4"), 0.84)
	var roof_mat := _shared_mat("roof", Color("#2d6ea9"), 0.5)
	var snow_mat := _shared_mat("snow", Color("#eef6fd"), 0.84)
	var window_mat := _shared_mat("window", Color("#aef0ff"), 0.2, Color("#5fd8ff"), 1.6)
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = Color("#a8f0ff")
	crystal_mat.roughness = 0.1
	crystal_mat.emission_enabled = true
	crystal_mat.emission = Color("#38c8ff")
	crystal_mat.emission_energy_multiplier = 2.2

	# Plinth.
	var plinth_mesh := CylinderMesh.new()
	plinth_mesh.top_radius = 1.05
	plinth_mesh.bottom_radius = 1.3
	plinth_mesh.height = 0.75
	plinth_mesh.radial_segments = 10
	plinth_mesh.rings = 1
	_attach_mesh(plinth_mesh, stone_dark, Vector3(0.0, 0.375, 0.0))

	# Snow collar at the foot of the shaft.
	var collar_mesh := TorusMesh.new()
	collar_mesh.inner_radius = 0.78
	collar_mesh.outer_radius = 1.08
	collar_mesh.rings = 20
	collar_mesh.ring_segments = 6
	_attach_mesh(collar_mesh, snow_mat, Vector3(0.0, 0.8, 0.0))

	# Shaft.
	var shaft_mesh := CylinderMesh.new()
	shaft_mesh.top_radius = 0.68
	shaft_mesh.bottom_radius = 0.84
	shaft_mesh.height = 2.35
	shaft_mesh.radial_segments = 10
	shaft_mesh.rings = 1
	_attach_mesh(shaft_mesh, stone_mid, Vector3(0.0, 1.92, 0.0))

	# Gallery.
	var gallery_mesh := CylinderMesh.new()
	gallery_mesh.top_radius = 0.99
	gallery_mesh.bottom_radius = 0.94
	gallery_mesh.height = 0.34
	gallery_mesh.radial_segments = 10
	gallery_mesh.rings = 1
	_attach_mesh(gallery_mesh, stone_light, Vector3(0.0, 3.18, 0.0))

	# Battlements around the gallery.
	var merlon_mesh := BoxMesh.new()
	merlon_mesh.size = Vector3(0.26, 0.32, 0.2)
	for i in 6:
		var a := TAU * float(i) / 6.0
		var merlon := _attach_mesh(merlon_mesh, stone_dark, Vector3(cos(a) * 0.86, 3.5, sin(a) * 0.86))
		merlon.rotation.y = -a + PI * 0.5

	# Roof cone.
	var roof_mesh := CylinderMesh.new()
	roof_mesh.top_radius = 0.0
	roof_mesh.bottom_radius = 1.05
	roof_mesh.height = 1.25
	roof_mesh.radial_segments = 10
	roof_mesh.rings = 1
	_attach_mesh(roof_mesh, roof_mat, Vector3(0.0, 4.08, 0.0))

	# Snow on the roof rim.
	var rim_snow_mesh := TorusMesh.new()
	rim_snow_mesh.inner_radius = 0.86
	rim_snow_mesh.outer_radius = 1.07
	rim_snow_mesh.rings = 20
	rim_snow_mesh.ring_segments = 6
	_attach_mesh(rim_snow_mesh, snow_mat, Vector3(0.0, 3.46, 0.0))

	# Window slits around the shaft.
	var window_mesh := BoxMesh.new()
	window_mesh.size = Vector3(0.16, 0.44, 0.08)
	for i in 4:
		var wa := TAU * float(i) / 4.0 + 0.4
		var win := _attach_mesh(window_mesh, window_mat, Vector3(cos(wa) * 0.72, 2.15, sin(wa) * 0.72))
		win.rotation.y = -wa + PI * 0.5

	# Floating beacon crystal above the roof.
	var crystal_mesh := SphereMesh.new()
	crystal_mesh.radius = 0.25
	crystal_mesh.height = 0.7
	crystal_mesh.radial_segments = 4
	crystal_mesh.rings = 1
	_crystal = _attach_mesh(crystal_mesh, crystal_mat, Vector3(0.0, 4.98, 0.0))
	_crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_light = OmniLight3D.new()
	_light.light_color = Color("#7fd8ff")
	_light.light_energy = 1.1
	_light.omni_range = 10.0
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, 5.0, 0.0)
	add_child(_light)

	# Ground zone with a soft fill, a bright rim and a sweep that fills up
	# while the hero channels the blessing.
	if _zone_shader == null:
		_zone_shader = Shader.new()
		_zone_shader.code = ZONE_SHADER_CODE
	if _zone_mesh == null:
		_zone_mesh = PlaneMesh.new()
		_zone_mesh.size = Vector2(ZONE_RADIUS * 2.0, ZONE_RADIUS * 2.0)
	_zone_mat = ShaderMaterial.new()
	_zone_mat.shader = _zone_shader
	var zone := MeshInstance3D.new()
	zone.name = "Zone"
	zone.mesh = _zone_mesh
	zone.material_override = _zone_mat
	zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.position = Vector3(0.0, 0.07, 0.0)
	add_child(zone)
	_zone = zone

	# Floating status label (visible only when the hero is near the tower).
	if _label_font == null:
		_label_font = load("res://assets/fonts/RussoOne-Regular.ttf")
	_label = Label3D.new()
	_label.font = _label_font
	_label.font_size = 56
	_label.pixel_size = 0.0068
	_label.outline_size = 12
	_label.outline_modulate = Color(0.02, 0.06, 0.14, 0.95)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 11
	_label.position = Vector3(0.0, 5.85, 0.0)
	_label.visible = false
	add_child(_label)


func _attach_mesh(mesh: Mesh, material: Material, pos: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	add_child(node)
	return node


func reset_state() -> void:
	_progress = 0.0
	_used = false
	if _zone != null and is_instance_valid(_zone):
		_zone.visible = true
	_inside = false
	_active_vis = 0.0
	_dim_vis = 0.0
	if _crystal != null and _crystal.material_override is StandardMaterial3D:
		var cm := _crystal.material_override as StandardMaterial3D
		cm.emission_enabled = true
		cm.emission_energy_multiplier = 2.2
	if _label != null:
		_label.visible = false
	if _zone_mat != null:
		_zone_mat.set_shader_parameter("progress", 0.0)
		_zone_mat.set_shader_parameter("active", 0.0)
		_zone_mat.set_shader_parameter("dim", 0.0)


func is_used() -> bool:
	return _used


func is_channeling() -> bool:
	return _inside and not _used and _progress > 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	if _crystal != null:
		_crystal.rotation.y += delta * 1.6
		_crystal.position.y = 4.98 + sin(_time * 2.2) * 0.09
	if main == null:
		return

	var inside := false
	var player_dist := INF
	if main.is_gameplay_running() and main.player != null and not main.player.is_dead:
		var pp: Vector3 = main.player.global_position
		var dx := pp.x - global_position.x
		var dz := pp.z - global_position.z
		player_dist = sqrt(dx * dx + dz * dz)
		if not _used:
			inside = player_dist <= ZONE_RADIUS and absf(pp.y - global_position.y) < 1.6

	if _used:
		# The progress stays full to the end of the run.
		_progress = CHANNEL_TIME
	elif inside:
		_progress += delta
		if _progress >= CHANNEL_TIME:
			_progress = CHANNEL_TIME
			_used = true
			main.on_tower_blessing(self)
	else:
		_progress = 0.0
	_inside = inside

	# Smooth visual state. A used tower keeps its gold fill.
	if _zone != null and is_instance_valid(_zone):
		_zone.visible = not _used
	var target_active := 1.0 if (inside or _used) else 0.0
	_active_vis = lerpf(_active_vis, target_active, 1.0 - exp(-8.0 * delta))
	var target_dim := 0.3 if _used else 0.0
	_dim_vis = lerpf(_dim_vis, target_dim, 1.0 - exp(-4.0 * delta))
	if _zone_mat != null:
		# Once the reward is given the progress fill disappears.
		_zone_mat.set_shader_parameter("progress", 0.0 if _used else clampf(_progress / CHANNEL_TIME, 0.0, 1.0))
		_zone_mat.set_shader_parameter("active", _active_vis)
		_zone_mat.set_shader_parameter("dim", _dim_vis)
	if _crystal != null and _crystal.material_override is StandardMaterial3D:
		var cm := _crystal.material_override as StandardMaterial3D
		cm.emission_energy_multiplier = lerpf(cm.emission_energy_multiplier, 0.15 if _used else 2.2, 1.0 - exp(-4.0 * delta))
	if _light != null:
		_light.light_energy = 1.05 + 0.35 * sin(_time * 2.4) + 0.9 * _active_vis - 0.5 * _dim_vis
		_light.light_color = Color("#7fd8ff").lerp(Color("#ffd166"), _active_vis)
	if _label != null:
		if _used:
			if player_dist <= LABEL_SHOW_DIST:
				_label.text = "Благословение получено"
				_label.modulate = Color(1.0, 0.88, 0.55)
				_label.visible = true
			else:
				_label.visible = false
		elif inside:
			_label.text = "Стой в зоне: %.1f с" % maxf(0.0, CHANNEL_TIME - _progress)
			_label.modulate = Color("#ffe08a")
			_label.visible = true
		else:
			_label.visible = false
