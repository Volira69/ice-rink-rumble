class_name LevelPortal
extends Node3D
## Portal between maps. `kind` picks the look:
##  0 - arrival portal at the very start of a run (ice-blue swirl gate)
##  1 - portal to level 2 (cyan ice ring)
##  2 - portal to level 3 (emerald ice ring)
##  3 - portal to the boss lair (orange-red crystal gate)
##  4 - golden exit portal after the boss (to finish the run)

const STYLES := {
	0: {"accent": Color("#7FD8FF"), "accent2": Color("#FFFFFF"), "inner": Color("#FFD166"), "title": "", "sub": "", "rings": 3},
	1: {"accent": Color("#7FD8FF"), "accent2": Color("#0C1B36"), "title": "УРОВЕНЬ 2", "sub": "ЛУННАЯ ЛОЩИНА", "rings": 2},
	2: {"accent": Color("#7FD8FF"), "accent2": Color("#7DFF9B"), "title": "УРОВЕНЬ 3", "sub": "ЛЕДЯНЫЕ ШПИЛИ", "rings": 3},
	3: {"accent": Color("#FF8A3C"), "accent2": Color("#FFD166"), "title": "УРОВЕНЬ 4", "sub": "ЛОГОВО КОЛОССА", "rings": 4},
	4: {"accent": Color("#FFD166"), "accent2": Color("#F7FCFF"), "title": "ВЫХОД", "sub": "ЗАВЕРШИТЬ ЗАБЕГ", "rings": 2},
}

var kind := 1
var accent := Color("#7FD8FF")
var _rings: Array[MeshInstance3D] = []
var _beam: MeshInstance3D
var _base: MeshInstance3D
var _light: OmniLight3D
var _label: Label3D
var _membrane: MeshInstance3D
var _membrane_mat: StandardMaterial3D
var _swirl_rings: Array[MeshInstance3D] = []
var _intro_open := 1.0
var _intro_flash := 0.0
var _time := 0.0

# Colors from palette: snow_white #F7FCFF, ice_blue #7FD8FF, deep_blue #0C1B36,
# penguin_black #1A1A2E, beak_orange #FF8A3C, gold #FFD166
# Rarity: common #DBE9F7, uncommon #7DFF9B, rare #7FD8FF, epic #C79BFF, legendary #FFD166

static func _glow(color: Color, alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.roughness = 0.6
	return mat

static func _torus(inner: float, outer: float, segments: int = 32) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = segments
	mesh.ring_segments = 6
	return mesh

func setup(p_kind: int) -> void:
	kind = p_kind
	var style: Dictionary = STYLES.get(kind, STYLES[1])
	accent = style["accent"]
	var accent2: Color = style["accent2"]
	var inner_accent: Color = style.get("inner", accent2)
	var ring_count := int(style.get("rings", 2))

	# Ground glow ring.
	_base = MeshInstance3D.new()
	_base.mesh = _torus(1.85, 2.12, 36)
	_base.material_override = _glow(accent, 0.92 if kind == 0 else 0.85)
	_base.position = Vector3(0.0, 0.07, 0.0)
	_base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_base)

	# Upright gate rings, one behind another. Each portal type differs by count
	# and by the tilt of the rings.
	var ring_thick := 0.15 if kind == 0 else 0.105
	for i in ring_count:
		var ring := MeshInstance3D.new()
		var radius := 1.55 - float(i) * 0.22
		ring.mesh = _torus(radius - ring_thick, radius + ring_thick, 32 if kind == 0 else 28)
		ring.material_override = _glow(accent if i % 2 == 0 else accent2, 0.96 if kind == 0 else 0.92)
		ring.position = Vector3(0.0, 1.75, 0.0)
		ring.rotation = Vector3(deg_to_rad(90.0), 0.0, deg_to_rad(float(i) * 28.0))
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		_rings.append(ring)

	# Start portal: a bright glowing membrane with two counter-rotating swirl
	# rings inside the gate so the hero visibly steps out of the vortex.
	if kind == 0:
		_membrane = MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 1.24
		disc.bottom_radius = 1.24
		disc.height = 0.03
		disc.radial_segments = 32
		disc.rings = 1
		_membrane.mesh = disc
		_membrane_mat = _glow(Color("#35B4FF"), 0.34)
		_membrane_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_membrane.material_override = _membrane_mat
		_membrane.position = Vector3(0.0, 1.75, -0.02)
		_membrane.rotation = Vector3(deg_to_rad(90.0), 0.0, 0.0)
		_membrane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_membrane)
		for i in 2:
			var swirl := MeshInstance3D.new()
			var sr := 0.78 - float(i) * 0.34
			swirl.mesh = _torus(sr - 0.065, sr + 0.065, 28)
			swirl.material_override = _glow(accent2 if i == 0 else inner_accent, 0.84 - float(i) * 0.10)
			swirl.position = Vector3(0.0, 1.75, 0.05 + float(i) * 0.06)
			swirl.rotation = Vector3(deg_to_rad(90.0), 0.0, float(i) * 1.3)
			swirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(swirl)
			_swirl_rings.append(swirl)

	# Crystal prongs (boss gate) or golden crown spikes (exit portal).
	if kind == 3 or kind == 4:
		var prong_mesh := CylinderMesh.new()
		prong_mesh.top_radius = 0.0
		prong_mesh.bottom_radius = 0.2
		prong_mesh.height = 1.0
		prong_mesh.radial_segments = 4
		prong_mesh.rings = 1
		var prong_count := 9 if kind == 3 else 7
		var prong_mat := _glow(accent2, 0.9)
		for i in prong_count:
			var a := TAU * float(i) / float(prong_count)
			var prong := MeshInstance3D.new()
			prong.mesh = prong_mesh
			prong.material_override = prong_mat
			var r := 2.25
			prong.position = Vector3(cos(a) * r, 0.9, sin(a) * r)
			prong.scale = Vector3(0.8, 1.8 if kind == 3 else 1.5, 0.8)
			# Lean the spikes outward like a frozen crown.
			prong.rotation = Vector3(0.0, -a, -0.32)
			prong.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(prong)

	# Light column in the middle of the gate.
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.25
	cyl.bottom_radius = 0.62
	cyl.height = 4.2
	cyl.radial_segments = 12
	cyl.rings = 1
	_beam.mesh = cyl
	_beam.material_override = _glow(accent2 if kind == 0 else accent, 0.36 if kind == 0 else 0.3)
	_beam.position = Vector3(0.0, 2.1, 0.0)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)

	_light = OmniLight3D.new()
	_light.light_color = accent
	_light.light_energy = 2.4
	_light.omni_range = 7.5
	_light.position = Vector3(0.0, 2.0, 0.0)
	_light.shadow_enabled = false
	add_child(_light)

	if String(style.get("title", "")) != "":
		_label = Label3D.new()
		_label.font = load("res://assets/fonts/RussoOne-Regular.ttf")
		_label.font_size = 58
		_label.pixel_size = 0.0072
		_label.outline_size = 12
		_label.outline_modulate = Color(0.02, 0.06, 0.14, 0.95)
		_label.modulate = accent
		_label.text = "%s\n%s" % [style["title"], style["sub"]]
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.render_priority = 12
		_label.position = Vector3(0.0, 4.35, 0.0)
		add_child(_label)


## Opening/closing control for the start portal: 0 = closed (tiny, hidden),
## 1 = fully open. Flash adds an extra bright burst. Regular level portals
## keep the default 1.0 and are not changed by this.
func set_intro_visual(open: float, flash: float = 0.0) -> void:
	_intro_open = clampf(open, 0.0, 1.0)
	_intro_flash = clampf(flash, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - _intro_open, 3.0)
	var s := 0.06 + 0.94 * eased
	var base_s := 1.24 if kind == 0 else 1.0
	scale = Vector3.ONE * (base_s * s)
	visible = _intro_open > 0.012


func _process(delta: float) -> void:
	_time += delta
	var boost := 1.0 + (1.0 - _intro_open) * 5.0 + _intro_flash * 2.5
	var glow_k := 0.35 + 0.65 * _intro_open + _intro_flash * 0.45
	for i in _rings.size():
		var ring := _rings[i]
		if ring == null or not is_instance_valid(ring):
			continue
		ring.rotation.z += delta * (1.1 + 0.5 * float(i)) * (1.0 if i % 2 == 0 else -1.0) * boost
		ring.position.y = 1.75 + sin(_time * 2.0 + float(i)) * 0.09
	for i in _swirl_rings.size():
		var swirl := _swirl_rings[i]
		if swirl == null or not is_instance_valid(swirl):
			continue
		swirl.rotation.z += delta * (3.4 if i == 0 else -4.6) * boost
		var sw := 1.0 + 0.07 * sin(_time * (4.2 + float(i)) + float(i))
		swirl.scale = Vector3(sw, 1.0, sw)
	if _membrane != null and _membrane_mat != null:
		var mp := 0.5 + 0.5 * sin(_time * 4.6)
		_membrane_mat.albedo_color.a = clampf((0.26 + 0.14 * mp) * glow_k + 0.32 * _intro_flash, 0.0, 1.0)
		var ms := 1.0 + 0.03 * sin(_time * 3.8) + 0.08 * _intro_flash
		_membrane.scale = Vector3(ms, 1.0, ms)
	if _beam != null:
		var p := (0.92 + 0.1 * sin(_time * 5.0)) * (0.55 + 0.45 * glow_k) + 0.18 * _intro_flash
		_beam.scale = Vector3(p, 1.0, p)
		_beam.rotation.y += delta * 1.3 * boost
	if _base != null:
		var p2 := (1.0 + 0.06 * sin(_time * 4.0)) * (0.55 + 0.45 * _intro_open)
		_base.scale = Vector3(p2, 1.0, p2)
	if _light != null:
		_light.light_energy = (2.3 + 0.5 * sin(_time * 3.4)) * glow_k + _intro_flash * 2.2
	if _label != null:
		_label.position.y = 4.35 + sin(_time * 1.8) * 0.07