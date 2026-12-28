class_name CursedSnowman
extends Node3D
## Cursed snowman on the lowland. The hero touches it and it gives a damage curse for 60 s in exchange for a guaranteed epic/legendary item.

const TOUCH_RADIUS := 1.8
const LABEL_SHOW_DIST := 11.0

var main
var _time := 0.0
var _triggered := false
var _ring: MeshInstance3D
var _label: Label3D
var _light: OmniLight3D

# 4 materials max: snow, epic purple, penguin black, beak orange
static var _mat_colors: Dictionary = {
	"snow_white": Color("#F7FCFF"),
	"epic_purple": Color("#C79BFF"),
	"penguin_black": Color("#1A1A2E"),
	"nose_orange": Color("#FF8A3C"),
}
static var _mats: Dictionary = {}
static var _mesh_cache: Dictionary = {}
static var _font: Font

static func _mat(key: String, emission: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var cache_key := "%s_%.1f_%.2f" % [key, emission, alpha]
	if not _mats.has(cache_key):
		var color: Color = _mat_colors.get(key, Color.WHITE)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color.r, color.g, color.b, alpha)
		m.roughness = 0.6
		if emission > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = emission
		if alpha < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[cache_key] = m
	return _mats[cache_key]

static func _sphere_mesh(r: float) -> SphereMesh:
	var key := "s_%.2f" % r
	if not _mesh_cache.has(key):
		var s := SphereMesh.new()
		s.radius = r
		s.height = r * 2.0
		s.radial_segments = 20
		s.rings = 10
		_mesh_cache[key] = s
	return _mesh_cache[key]

func _add_sphere(pos: Vector3, r: float, mat_key: String, scale_v: Vector3 = Vector3.ONE, emission: float = 0.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _sphere_mesh(r)
	mi.material_override = _mat(mat_key, emission)
	mi.position = pos
	mi.scale = scale_v
	add_child(mi)

func setup(p_main) -> void:
	main = p_main

func _ready() -> void:
	_build()

## Rounded, cute cursed snowman in the same soft style as the hero models:
## smooth snowballs, a face with big eyes and a carrot nose, a purple scarf,
## a little ice crown and twig arms.
func _build() -> void:
	# Three smooth snowballs: big base, middle, head. Slightly squashed so the
	# figure reads as soft and friendly rather than a stack of perfect balls.
	_add_sphere(Vector3(0.0, 0.56, 0.0), 0.62, "snow_white", Vector3(1.06, 0.90, 1.02))
	_add_sphere(Vector3(0.02, 1.30, 0.0), 0.44, "snow_white", Vector3(1.02, 0.94, 0.98))
	_add_sphere(Vector3(0.0, 1.88, 0.03), 0.33, "snow_white", Vector3(1.02, 0.96, 0.98))

	# Soft snow cheeks and a small tuft on top (same style as the hero faces).
	_add_sphere(Vector3(-0.20, 1.80, 0.20), 0.17, "snow_white", Vector3(0.95, 0.80, 0.85))
	_add_sphere(Vector3(0.20, 1.80, 0.20), 0.17, "snow_white", Vector3(0.95, 0.80, 0.85))
	_add_sphere(Vector3(0.0, 2.20, 0.0), 0.10, "snow_white", Vector3(0.9, 1.1, 0.9))
	_add_sphere(Vector3(-0.07, 2.24, -0.02), 0.06, "snow_white")
	_add_sphere(Vector3(0.08, 2.23, 0.01), 0.055, "snow_white")

	# Big dark eye sockets with glowing purple pupils and white highlights.
	for sx in [-1.0, 1.0]:
		_add_sphere(Vector3(sx * 0.125, 1.97, 0.275), 0.085, "penguin_black", Vector3(1.0, 1.05, 0.65))
		_add_sphere(Vector3(sx * 0.125, 1.97, 0.315), 0.055, "epic_purple", Vector3.ONE, 3.2)
		_add_sphere(Vector3(sx * 0.125 - 0.018, 2.00, 0.345), 0.020, "snow_white", Vector3.ONE, 0.6)

	# Carrot nose: cone with a tiny rounded base so it sits softly on the face.
	var nose := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = 0.070
	cm.height = 0.36
	cm.radial_segments = 12
	cm.rings = 2
	nose.mesh = cm
	nose.material_override = _mat("nose_orange", 0.35)
	nose.position = Vector3(0.0, 1.88, 0.47)
	nose.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	add_child(nose)
	_add_sphere(Vector3(0.0, 1.88, 0.355), 0.068, "nose_orange", Vector3(1.0, 1.0, 0.7))

	# Cozy epic purple scarf around the neck and its hanging tail.
	var scarf := MeshInstance3D.new()
	var torus_scarf := TorusMesh.new()
	torus_scarf.inner_radius = 0.27
	torus_scarf.outer_radius = 0.40
	torus_scarf.rings = 24
	torus_scarf.ring_segments = 8
	scarf.mesh = torus_scarf
	scarf.material_override = _mat("epic_purple")
	scarf.position = Vector3(0.0, 1.58, 0.0)
	scarf.scale = Vector3(1.0, 0.55, 0.92)
	add_child(scarf)
	_add_sphere(Vector3(0.25, 1.42, 0.27), 0.11, "epic_purple", Vector3(0.75, 1.55, 0.55))
	_add_sphere(Vector3(0.28, 1.22, 0.30), 0.075, "epic_purple", Vector3(0.7, 1.1, 0.5))

	# Small ice crown on the head: three purple crystals in a ring.
	for i in 3:
		var ang := TAU * float(i) / 3.0 + 0.52
		var cx := cos(ang) * 0.13
		var cz := sin(ang) * 0.12
		var spike := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.0
		sm.bottom_radius = 0.045
		sm.height = 0.20
		sm.radial_segments = 8
		spike.mesh = sm
		spike.material_override = _mat("epic_purple", 1.6)
		spike.position = Vector3(cx, 2.22, cz + 0.02)
		spike.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		add_child(spike)

	# Coal buttons down the belly in penguin black.
	_add_sphere(Vector3(0.0, 1.20, 0.425), 0.062, "penguin_black", Vector3(1.0, 1.0, 0.7))
	_add_sphere(Vector3(0.0, 0.84, 0.565), 0.068, "penguin_black", Vector3(1.0, 1.0, 0.7))
	_add_sphere(Vector3(0.0, 0.44, 0.60), 0.074, "penguin_black", Vector3(1.0, 1.0, 0.7))

	# Twig arms in penguin black with a little fork at the end.
	var arm := BoxMesh.new()
	arm.size = Vector3(0.82, 0.065, 0.065)
	var twig := BoxMesh.new()
	twig.size = Vector3(0.26, 0.05, 0.05)
	for side in [-1.0, 1.0]:
		var holder := Node3D.new()
		holder.position = Vector3(0.56 * side, 1.32, 0.0)
		holder.rotation_degrees = Vector3(0.0, 0.0, -30.0 * side)
		add_child(holder)
		var mi := MeshInstance3D.new()
		mi.mesh = arm
		mi.material_override = _mat("penguin_black")
		mi.position = Vector3(0.38 * side, 0.0, 0.0)
		holder.add_child(mi)
		var tw := MeshInstance3D.new()
		tw.mesh = twig
		tw.material_override = _mat("penguin_black")
		tw.position = Vector3(0.80 * side, 0.09, 0.0)
		tw.rotation_degrees = Vector3(0.0, 0.0, 42.0 * side)
		holder.add_child(tw)
		var tw2 := MeshInstance3D.new()
		tw2.mesh = twig
		tw2.material_override = _mat("penguin_black")
		tw2.position = Vector3(0.80 * side, -0.08, 0.0)
		tw2.rotation_degrees = Vector3(0.0, 0.0, -38.0 * side)
		holder.add_child(tw2)

	# Cursed ring on the ground in epic purple (#C79BFF) with glow
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.38
	torus.outer_radius = 1.56
	torus.rings = 26
	torus.ring_segments = 6
	_ring.mesh = torus
	_ring.material_override = _mat("epic_purple", 2.4, 0.85)
	_ring.position = Vector3(0.0, 0.08, 0.0)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	_light = OmniLight3D.new()
	_light.light_color = Color("#C79BFF")
	_light.light_energy = 1.4
	_light.omni_range = 5.5
	_light.position = Vector3(0.0, 1.6, 0.0)
	add_child(_light)

	if _font == null:
		_font = load("res://assets/fonts/RussoOne-Regular.ttf")
	_label = Label3D.new()
	_label.font = _font
	_label.font_size = 48
	_label.pixel_size = 0.0062
	_label.outline_size = 10
	_label.outline_modulate = Color(0.08, 0.02, 0.12, 0.95)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.text = "ПРОКЛЯТЫЙ СНЕГОВИК"
	_label.modulate = Color("#C79BFF")
	_label.position = Vector3(0.0, 2.95, 0.0)
	_label.visible = false
	add_child(_label)

func _physics_process(delta: float) -> void:
	if _triggered:
		return
	_time += delta
	if _ring != null:
		var s := 1.0 + 0.04 * sin(_time * 3.4)
		_ring.scale = Vector3(s, 1.0, s)
		_ring.rotation.y += delta * 0.5
	if _light != null:
		_light.light_energy = 1.2 + 0.4 * sin(_time * 3.0)
	if main == null:
		return
	if not main.is_gameplay_running() or main.player == null or main.player.is_dead:
		if _label != null:
			_label.visible = false
		return
	var pp: Vector3 = main.player.global_position
	var dx := pp.x - global_position.x
	var dz := pp.z - global_position.z
	var d := sqrt(dx * dx + dz * dz)
	if _label != null:
		_label.visible = d <= LABEL_SHOW_DIST
	if d <= TOUCH_RADIUS and absf(pp.y - global_position.y) < 1.6:
		_triggered = true
		main.on_cursed_snowman_touched(self)