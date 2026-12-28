class_name FrostAltar
extends Node3D
## Violet altar on the lowland, built in the same spirit as the beacon tower:
## stand in its glowing circle to wake it up. It summons a pack of strong
## marked mobs; kill them all and the altar gives one item reward. After that
## the altar disappears and a new one appears at another spot after a while.

const LABEL_SHOW_DIST := 20.0

const ZONE_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float progress = 0.0;
uniform float active = 0.0;
uniform vec4 idle_color : source_color = vec4(0.72, 0.24, 0.92, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.34, 0.40, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float edge = smoothstep(0.86, 0.925, r) * (1.0 - smoothstep(0.965, 1.0, r));
	float glow = (1.0 - smoothstep(0.0, 1.0, r)) * (0.10 + 0.08 * active);
	float ang = atan(p.x, p.y) / 6.2831853 + 0.5;
	float sweep = smoothstep(0.0, 0.02, progress - ang) * step(r, 0.9);
	vec3 col = mix(idle_color.rgb, hot_color.rgb, active);
	float a = edge * 0.95 + glow + sweep * (0.2 + 0.4 * active);
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""

static var _zone_shader: Shader
static var _zone_mesh: PlaneMesh
static var _label_font: Font
static var _mat_cache := {}

var main
var _state := "idle"  # idle -> pack (summoned mobs alive)
var _progress := 0.0
var _inside := false
var _active_vis := 0.0
var _time := 0.0
var _zone_mat: ShaderMaterial
var _orb: MeshInstance3D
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
	var stone_dark := _shared_mat("altar_dark", Color("#3a3550"), 0.9)
	var stone_mid := _shared_mat("altar_mid", Color("#5a5375"), 0.86)
	var stone_light := _shared_mat("altar_light", Color("#7a7198"), 0.84)
	var snow_mat := _shared_mat("altar_snow", Color("#eef6fd"), 0.84)
	var rune_mat := _shared_mat("altar_rune", Color("#ff8ad1"), 0.2, Color("#d04bff"), 2.2)
	var orb_mat := _shared_mat("altar_orb", Color("#f3c4ff"), 0.1, Color("#c93cff"), 2.6)

	# Round stepped base.
	var step_a := CylinderMesh.new()
	step_a.top_radius = 1.9
	step_a.bottom_radius = 2.15
	step_a.height = 0.28
	step_a.radial_segments = 12
	step_a.rings = 1
	_attach_mesh(step_a, stone_dark, Vector3(0.0, 0.14, 0.0))
	var step_b := CylinderMesh.new()
	step_b.top_radius = 1.35
	step_b.bottom_radius = 1.6
	step_b.height = 0.3
	step_b.radial_segments = 12
	step_b.rings = 1
	_attach_mesh(step_b, stone_mid, Vector3(0.0, 0.43, 0.0))
	var collar := TorusMesh.new()
	collar.inner_radius = 1.35
	collar.outer_radius = 1.8
	collar.rings = 24
	collar.ring_segments = 6
	_attach_mesh(collar, snow_mat, Vector3(0.0, 0.3, 0.0))

	# Central slab and four corner stones.
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(1.5, 0.5, 0.9)
	_attach_mesh(slab_mesh, stone_mid, Vector3(0.0, 0.83, 0.0))
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.32, 1.15, 0.32)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_attach_mesh(post_mesh, stone_light, Vector3(sx * 1.0, 0.92, sz * 0.75))

	# Tall rune obelisk behind the slab.
	var obelisk_mesh := CylinderMesh.new()
	obelisk_mesh.top_radius = 0.0
	obelisk_mesh.bottom_radius = 0.42
	obelisk_mesh.height = 2.6
	obelisk_mesh.radial_segments = 6
	obelisk_mesh.rings = 1
	_attach_mesh(obelisk_mesh, stone_dark, Vector3(0.0, 2.3, -0.85))

	# Glowing rune strips on the slab front.
	var rune_mesh := BoxMesh.new()
	rune_mesh.size = Vector3(1.1, 0.1, 0.06)
	_attach_mesh(rune_mesh, rune_mat, Vector3(0.0, 0.9, 0.47))
	var rune_mesh_v := BoxMesh.new()
	rune_mesh_v.size = Vector3(0.1, 0.42, 0.06)
	_attach_mesh(rune_mesh_v, rune_mat, Vector3(0.0, 0.72, 0.47))

	# Floating violet orb above the slab.
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.3
	orb_mesh.height = 0.8
	orb_mesh.radial_segments = 6
	orb_mesh.rings = 2
	_orb = _attach_mesh(orb_mesh, orb_mat, Vector3(0.0, 1.95, 0.05))
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_light = OmniLight3D.new()
	_light.light_color = Color("#c93cff")
	_light.light_energy = 1.2
	_light.omni_range = 10.0
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, 2.2, 0.0)
	add_child(_light)

	# Ground circle: the hero stands inside it to wake the altar.
	if _zone_shader == null:
		_zone_shader = Shader.new()
		_zone_shader.code = ZONE_SHADER_CODE
	if _zone_mesh == null:
		_zone_mesh = PlaneMesh.new()
		_zone_mesh.size = Vector2(GameConfig.ALTAR_ZONE_RADIUS * 2.0, GameConfig.ALTAR_ZONE_RADIUS * 2.0)
	_zone_mat = ShaderMaterial.new()
	_zone_mat.shader = _zone_shader
	var zone := MeshInstance3D.new()
	zone.name = "Zone"
	zone.mesh = _zone_mesh
	zone.material_override = _zone_mat
	zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.position = Vector3(0.0, 0.07, 0.0)
	add_child(zone)

	# Floating status label (visible only when the hero is near).
	if _label_font == null:
		_label_font = load("res://assets/fonts/RussoOne-Regular.ttf")
	_label = Label3D.new()
	_label.font = _label_font
	_label.font_size = 56
	_label.pixel_size = 0.0068
	_label.outline_size = 12
	_label.outline_modulate = Color(0.06, 0.02, 0.12, 0.95)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 11
	_label.position = Vector3(0.0, 4.1, 0.0)
	_label.visible = false
	add_child(_label)


func _attach_mesh(mesh: Mesh, material: Material, pos: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	add_child(node)
	return node


func is_pack_active() -> bool:
	return _state == "pack"


func _physics_process(delta: float) -> void:
	_time += delta
	if _orb != null:
		_orb.rotation.y += delta * 1.8
		_orb.position.y = 1.95 + sin(_time * 2.4) * 0.08
	if main == null:
		return

	var inside := false
	var player_dist := INF
	if main.is_gameplay_running() and main.player != null and not main.player.is_dead:
		var pp: Vector3 = main.player.global_position
		var dx := pp.x - global_position.x
		var dz := pp.z - global_position.z
		player_dist = sqrt(dx * dx + dz * dz)
		if _state == "idle":
			inside = player_dist <= GameConfig.ALTAR_ZONE_RADIUS and absf(pp.y - global_position.y) < 1.6

	if _state == "idle":
		if inside:
			_progress += delta
			if _progress >= GameConfig.ALTAR_CHANNEL_TIME:
				_progress = 0.0
				if main.on_altar_activated(self):
					_state = "pack"
					_inside = false
		else:
			_progress = 0.0
		_inside = inside and _state == "idle"

	var target_active := 1.0 if (_state == "pack" or _inside) else 0.0
	_active_vis = lerpf(_active_vis, target_active, 1.0 - exp(-8.0 * delta))
	if _zone_mat != null:
		_zone_mat.set_shader_parameter("progress", clampf(_progress / maxf(0.01, GameConfig.ALTAR_CHANNEL_TIME), 0.0, 1.0))
		_zone_mat.set_shader_parameter("active", _active_vis)
	if _light != null:
		_light.light_energy = 1.15 + 0.35 * sin(_time * 2.6) + 1.1 * _active_vis
		_light.light_color = Color("#c93cff").lerp(Color("#ff4a5c"), _active_vis)
	if _label != null:
		if _state == "pack":
			if player_dist <= LABEL_SHOW_DIST:
				_label.text = "Избранников осталось: %d" % main.altar_pack_alive()
				_label.modulate = Color("#ff9ad6")
				_label.visible = true
			else:
				_label.visible = false
		elif _inside:
			_label.text = "Пробуждение: %.1f с" % maxf(0.0, GameConfig.ALTAR_CHANNEL_TIME - _progress)
			_label.modulate = Color("#ffd0f0")
			_label.visible = true
		elif player_dist <= LABEL_SHOW_DIST:
			_label.text = "Алтарь: войди в круг"
			_label.modulate = Color("#d9b3ff")
			_label.visible = true
		else:
			_label.visible = false
