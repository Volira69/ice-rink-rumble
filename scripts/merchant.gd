class_name Merchant
extends Node3D
## Trader NPC on the arena. Press E near him to open the shop: three random
## passive items for run coins. The game is paused while the shop is open.

var main
var offers: Array = []
var _time := 0.0
var _body_root: Node3D
var _glow_ring: MeshInstance3D
var _light: OmniLight3D
var _sign: Label3D
var _orb_node: MeshInstance3D
var _sparkles: Array = []


func setup(p_main, p_offers: Array) -> void:
	main = p_main
	offers = p_offers
	_build_stall()
	scale = Vector3(0.02, 0.02, 0.02)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _mat(color: Color, rough: float = 0.55, emission: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	if energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = energy
	return mat


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _mesh(parent, bm, mat, pos, rot)


func _sphere(parent: Node3D, radius: float, mat: Material, pos: Vector3, p_scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 24
	sm.rings = 12
	var mi := _mesh(parent, sm, mat, pos)
	mi.scale = p_scale
	return mi


## Smooth ellipsoid: `radii` are the three half-axes in metres.
func _ball(parent: Node3D, mat: Material, pos: Vector3, radii: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _ball_raw(parent, mat, pos, radii, rot)


func _ball_raw(parent: Node3D, mat: Material, pos: Vector3, radii: Vector3, rot: Vector3) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 24
	sm.rings = 12
	var mi := _mesh(parent, sm, mat, pos, rot)
	mi.scale = radii * 2.0
	return mi


func _cylinder(parent: Node3D, top_r: float, bottom_r: float, height: float, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bottom_r
	cm.height = height
	cm.radial_segments = 22
	cm.rings = 2
	return _mesh(parent, cm, mat, pos, rot)


func _cone(parent: Node3D, r: float, height: float, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = r
	cm.height = height
	cm.radial_segments = 12
	cm.rings = 1
	return _mesh(parent, cm, mat, pos, rot)


func _torus(parent: Node3D, inner: float, outer: float, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = inner
	tm.outer_radius = outer
	tm.rings = 32
	tm.ring_segments = 10
	var mi := _mesh(parent, tm, mat, pos, rot)
	mi.scale = scl
	return mi


func _build_stall() -> void:
	var wood := _mat(Color("#7a5638"), 0.72)
	var wood_dk := _mat(Color("#4a2f1e"), 0.78)
	var gold := _mat(Color("#ffd166"), 0.3, Color("#ffb31f"), 0.6)
	var gold_lt := _mat(Color("#ffe9a8"), 0.25, Color("#ffd166"), 0.9)
	var blue := _mat(Color("#1d4f8f"), 0.55)
	var blue_lt := _mat(Color("#3f8fd8"), 0.45)
	var cream := _mat(Color("#f7efe0"), 0.6)
	var frost := _mat(Color("#c9f2ff"), 0.25, Color("#8fe6ff"), 0.45)
	var ice := _mat(Color("#aef3ff"), 0.15, Color("#5fd6ff"), 0.7)
	var white := _mat(Color("#ffffff"), 0.35)
	var dark := _mat(Color("#14243d"), 0.45)
	# --- Counter with an ice-blue runner and gold trim ---------------------
	_box(self, Vector3(2.55, 0.85, 0.95), wood, Vector3(0.0, 0.45, 0.35))
	_box(self, Vector3(2.75, 0.1, 1.08), wood_dk, Vector3(0.0, 0.92, 0.35))
	_box(self, Vector3(2.78, 0.06, 1.11), gold, Vector3(0.0, 0.87, 0.35))
	_box(self, Vector3(1.15, 0.66, 0.05), blue_lt, Vector3(0.0, 0.46, 0.84))
	_box(self, Vector3(1.24, 0.07, 0.07), gold_lt, Vector3(0.0, 0.79, 0.85))
	_box(self, Vector3(1.24, 0.07, 0.07), gold_lt, Vector3(0.0, 0.13, 0.85))
	for sx in [-1.0, 1.0]:
		_box(self, Vector3(0.07, 0.66, 0.06), gold, Vector3(0.6 * sx, 0.46, 0.85))
	# --- Tall carved posts with gold rings and an arch ---------------------
	for sx in [-1.0, 1.0]:
		_cylinder(self, 0.085, 0.10, 3.05, wood_dk, Vector3(1.28 * sx, 1.53, 0.12))
		_torus(self, 0.09, 0.15, gold, Vector3(1.28 * sx, 2.78, 0.12))
		_torus(self, 0.09, 0.15, gold, Vector3(1.28 * sx, 0.28, 0.12))
		_sphere(self, 0.13, gold, Vector3(1.28 * sx, 3.08, 0.12))
		# Hanging glowing lantern on each post.
		_box(self, Vector3(0.03, 0.42, 0.03), gold, Vector3(1.05 * sx, 2.62, 0.72))
		_cylinder(self, 0.06, 0.11, 0.14, gold, Vector3(1.05 * sx, 2.42, 0.72))
		_sphere(self, 0.11, gold_lt, Vector3(1.05 * sx, 2.29, 0.72))
		_cylinder(self, 0.1, 0.06, 0.1, gold, Vector3(1.05 * sx, 2.16, 0.72))
	_cylinder(self, 0.075, 0.075, 2.72, wood_dk, Vector3(0.0, 3.06, 0.12), Vector3(0.0, 0.0, 90.0))
	_torus(self, 0.08, 0.13, gold, Vector3(0.0, 3.06, 0.12), Vector3(0.0, 0.0, 90.0))
	# --- Striped awning with scalloped valance -----------------------------
	for i in 7:
		var x := -1.2 + 0.4 * float(i)
		var stripe := blue if i % 2 == 0 else cream
		_box(self, Vector3(0.41, 0.09, 1.85), stripe, Vector3(x, 3.12, 0.22), Vector3(-11.0, 0.0, 0.0))
	for i in 8:
		var x2 := -1.4 + 0.4 * float(i)
		_sphere(self, 0.1, gold if i % 2 == 0 else frost, Vector3(x2, 2.9, 1.07))
		if i % 2 == 0:
			_cone(self, 0.07, 0.24, ice, Vector3(x2, 2.72, 1.07), Vector3(180.0, 0.0, 0.0))
	# Snowflake/star ornaments under the arch.
	for x3 in [-0.85, 0.85]:
		_box(self, Vector3(0.025, 0.3, 0.025), gold, Vector3(x3, 2.86, 0.86))
		_sphere(self, 0.08, frost, Vector3(x3, 2.68, 0.86))
		_sphere(self, 0.05, gold_lt, Vector3(x3, 2.68, 0.88))
	# --- Goods on the counter ----------------------------------------------
	# Coin stacks.
	for k in 4:
		_cylinder(self, 0.095, 0.095, 0.035, gold, Vector3(0.82, 0.985 + 0.036 * float(k), 0.48))
		_cylinder(self, 0.085, 0.085, 0.03, gold_lt, Vector3(0.82, 0.99 + 0.036 * float(k), 0.48))
	_cylinder(self, 0.095, 0.095, 0.035, gold, Vector3(0.6, 0.985, 0.62))
	_cylinder(self, 0.095, 0.095, 0.035, gold, Vector3(0.6, 1.02, 0.62))
	# Potion bottles (left side).
	var potion_cols := [Color("#b86bff"), Color("#5fe08a"), Color("#ff7f9f")]
	for k in 3:
		var bx := -0.92 + 0.24 * float(k)
		var pc: Color = potion_cols[k]
		var pm := _mat(pc, 0.12, pc, 0.55)
		_ball_raw(self, pm, Vector3(bx, 1.10, 0.44 + 0.06 * float(k)), Vector3(0.09, 0.11, 0.09), Vector3.ZERO)
		_cylinder(self, 0.035, 0.045, 0.1, frost, Vector3(bx, 1.23, 0.44 + 0.06 * float(k)))
		_cylinder(self, 0.04, 0.04, 0.035, wood, Vector3(bx, 1.30, 0.44 + 0.06 * float(k)))
	# Ice crystal cluster on the counter.
	_cone(self, 0.1, 0.55, ice, Vector3(-0.16, 1.22, 0.56), Vector3(0.0, 0.0, -12.0))
	_cone(self, 0.075, 0.4, frost, Vector3(-0.02, 1.14, 0.5), Vector3(10.0, 0.0, 16.0))
	_cone(self, 0.065, 0.34, ice, Vector3(-0.28, 1.1, 0.5), Vector3(-12.0, 0.0, -30.0))
	# Golden bell near the coins.
	_ball_raw(self, gold, Vector3(0.32, 1.02, 0.66), Vector3(0.11, 0.12, 0.11), Vector3.ZERO)
	_sphere(self, 0.045, gold_lt, Vector3(0.32, 0.9, 0.66))

	# --- Trader: elegant frost sorceress behind the counter -----------------
	_body_root = Node3D.new()
	_body_root.name = "Trader"
	_body_root.position = Vector3(0.0, 0.0, -0.22)
	add_child(_body_root)
	var b := _body_root
	var gown := _mat(Color("#17547d"), 0.35)
	var gown_lt := _mat(Color("#3d9bd6"), 0.3)
	var gown_ice := _mat(Color("#9fe4ff"), 0.25, Color("#6fd6ff"), 0.35)
	var lavender := _mat(Color("#b7a4ff"), 0.3, Color("#8f7bff"), 0.25)
	var skin := _mat(Color("#ffe2d2"), 0.5)
	var skin_shade := _mat(Color("#f4bfa8"), 0.55)
	var hair := _mat(Color("#eef8ff"), 0.28, Color("#bfe9ff"), 0.22)
	var hair_dk := _mat(Color("#c6e6f7"), 0.3, Color("#8fd0f0"), 0.15)
	var pink := _mat(Color("#ff9ec4"), 0.4)
	var lip := _mat(Color("#e0668a"), 0.35)
	var eye_white := _mat(Color("#ffffff"), 0.25)
	var eye_iris := _mat(Color("#55ccff"), 0.2, Color("#45c2ff"), 0.7)
	var pupil := _mat(Color("#14243d"), 0.25)
	# Flowing layered gown: smooth cone skirt + soft overskirt petals.
	_cylinder(b, 0.25, 0.66, 1.15, gown, Vector3(0.0, 0.72, 0.0))
	_torus(b, 0.56, 0.68, gown_lt, Vector3(0.0, 0.19, 0.0))
	_torus(b, 0.57, 0.65, gold_lt, Vector3(0.0, 0.16, 0.0), Vector3.ZERO, Vector3(0.99, 0.6, 0.99))
	for k in 6:
		var a := TAU * float(k) / 6.0 + 0.26
		var pm2: StandardMaterial3D = gown_ice if k % 2 == 0 else lavender
		_ball_raw(b, pm2, Vector3(cos(a) * 0.36, 0.82, sin(a) * 0.36), Vector3(0.2, 0.42, 0.13), Vector3(0.0, -rad_to_deg(a), 12.0))
		_ball_raw(b, pm2, Vector3(cos(a) * 0.47, 0.42, sin(a) * 0.47), Vector3(0.17, 0.34, 0.1), Vector3(0.0, -rad_to_deg(a), 16.0))
	# Slender torso, waist belt and soft chest.
	_ball_raw(b, gown, Vector3(0.0, 1.36, 0.0), Vector3(0.23, 0.32, 0.17), Vector3.ZERO)
	_ball_raw(b, gown_lt, Vector3(0.0, 1.56, 0.06), Vector3(0.25, 0.18, 0.19), Vector3.ZERO)
	_torus(b, 0.17, 0.235, gold_lt, Vector3(0.0, 1.20, 0.0), Vector3.ZERO, Vector3(1.0, 0.9, 0.78))
	_sphere(b, 0.075, frost, Vector3(0.0, 1.20, 0.19))
	# Fur collar and flowing ice cape behind the shoulders.
	_torus(b, 0.2, 0.42, white, Vector3(0.0, 1.76, 0.0), Vector3.ZERO, Vector3(1.05, 0.85, 0.9))
	_ball_raw(b, gown_ice, Vector3(0.0, 1.18, -0.24), Vector3(0.46, 0.78, 0.12), Vector3.ONE * 0.0)
	_ball_raw(b, gown_lt, Vector3(-0.28, 1.02, -0.2), Vector3(0.24, 0.62, 0.1), Vector3(0.0, 0.0, 12.0))
	_ball_raw(b, gown_lt, Vector3(0.28, 1.02, -0.2), Vector3(0.24, 0.62, 0.1), Vector3(0.0, 0.0, -12.0))
	# Slender neck and graceful head.
	_cylinder(b, 0.065, 0.08, 0.22, skin, Vector3(0.0, 1.86, 0.02))
	_ball_raw(b, skin, Vector3(0.0, 2.1, 0.04), Vector3(0.245, 0.28, 0.25), Vector3.ZERO)
	_ball_raw(b, skin, Vector3(0.0, 1.99, 0.12), Vector3(0.15, 0.13, 0.15), Vector3.ZERO)
	# Big bright eyes with eyelashes.
	for sx in [-1.0, 1.0]:
		_ball_raw(b, eye_white, Vector3(0.095 * sx, 2.13, 0.225), Vector3(0.072, 0.082, 0.045), Vector3.ZERO)
		_sphere(b, 0.048, eye_iris, Vector3(0.095 * sx, 2.13, 0.262))
		_sphere(b, 0.03, pupil, Vector3(0.095 * sx, 2.13, 0.288))
		_sphere(b, 0.015, white, Vector3(0.095 * sx - 0.02, 2.15, 0.305))
		# Eyelash line and soft brow.
		_ball_raw(b, pupil, Vector3(0.1 * sx, 2.2, 0.255), Vector3(0.075, 0.012, 0.02), Vector3(0.0, 0.0, -8.0 * sx))
		_ball_raw(b, hair_dk, Vector3(0.1 * sx, 2.27, 0.235), Vector3(0.075, 0.014, 0.02), Vector3(0.0, 0.0, -12.0 * sx))
		# Rosy cheeks and ear.
		_ball_raw(b, pink, Vector3(0.155 * sx, 2.04, 0.19), Vector3(0.045, 0.028, 0.025), Vector3.ZERO)
		_sphere(b, 0.045, skin_shade, Vector3(0.235 * sx, 2.09, 0.03))
		_torus(b, 0.02, 0.035, gold_lt, Vector3(0.245 * sx, 2.02, 0.04), Vector3(90.0, 0.0, 0.0))
	# Small nose, gentle smile and lips.
	_sphere(b, 0.022, skin_shade, Vector3(0.0, 2.075, 0.29))
	_ball_raw(b, lip, Vector3(0.0, 2.0, 0.27), Vector3(0.05, 0.022, 0.02), Vector3.ZERO)
	_ball_raw(b, pink, Vector3(0.0, 1.985, 0.263), Vector3(0.038, 0.016, 0.018), Vector3.ZERO)
	# Long silver hair: crown cap, side strands and a flowing back cascade.
	_ball_raw(b, hair, Vector3(0.0, 2.16, -0.02), Vector3(0.275, 0.28, 0.275), Vector3.ZERO)
	_ball_raw(b, hair, Vector3(0.0, 2.32, 0.1), Vector3(0.24, 0.13, 0.19), Vector3(-14.0, 0.0, 0.0))
	for sx in [-1.0, 1.0]:
		_ball_raw(b, hair, Vector3(0.235 * sx, 2.08, -0.01), Vector3(0.085, 0.3, 0.11), Vector3(0.0, 0.0, 8.0 * sx))
		_ball_raw(b, hair, Vector3(0.26 * sx, 1.74, -0.08), Vector3(0.08, 0.36, 0.09), Vector3(0.0, 0.0, 5.0 * sx))
		_ball_raw(b, hair_dk, Vector3(0.11 * sx, 2.29, 0.17), Vector3(0.12, 0.075, 0.08), Vector3(0.0, 0.0, -24.0 * sx))
	_ball_raw(b, hair, Vector3(0.0, 1.92, -0.25), Vector3(0.25, 0.36, 0.11), Vector3.ZERO)
	_ball_raw(b, hair, Vector3(0.0, 1.5, -0.31), Vector3(0.21, 0.42, 0.085), Vector3.ZERO)
	_ball_raw(b, hair_dk, Vector3(0.0, 1.2, -0.34), Vector3(0.16, 0.28, 0.07), Vector3.ZERO)
	# Ice tiara: gold band, glowing crystals and a snowflake halo behind the head.
	_torus(b, 0.245, 0.285, gold_lt, Vector3(0.0, 2.33, -0.01), Vector3.ZERO, Vector3(0.95, 0.7, 0.95))
	for k in 5:
		var a2 := -0.62 + 0.31 * float(k)
		var hh: float = 0.34 + 0.14 * float(2 - absi(k - 2))
		_cone(b, 0.055, hh, ice, Vector3(sin(a2) * 0.2, 2.42 + hh * 0.35, 0.08 + cos(a2) * 0.17), Vector3(-10.0, 0.0, -rad_to_deg(a2) * 0.4))
		_sphere(b, 0.03, frost, Vector3(sin(a2) * 0.2, 2.42 + hh * 0.12, 0.08 + cos(a2) * 0.17))
	_sphere(b, 0.055, eye_iris, Vector3(0.0, 2.46, 0.26))
	for k in 6:
		var a3 := TAU * float(k) / 6.0
		_cone(b, 0.045, 0.3, frost, Vector3(cos(a3) * 0.34, 2.16 + sin(a3) * 0.34, -0.3), Vector3(0.0, 0.0, -rad_to_deg(a3) + 90.0))
		_sphere(b, 0.035, gold_lt, Vector3(cos(a3) * 0.5, 2.16 + sin(a3) * 0.5, -0.3))
	# Graceful arms holding a glowing gift orb.
	for sx in [-1.0, 1.0]:
		_ball_raw(b, gown_lt, Vector3(0.33 * sx, 1.56, 0.05), Vector3(0.085, 0.24, 0.085), Vector3(0.0, 0.0, 24.0 * sx))
		_ball_raw(b, skin, Vector3(0.36 * sx, 1.36, 0.22), Vector3(0.062, 0.21, 0.062), Vector3(38.0, 0.0, 12.0 * sx))
		_ball_raw(b, gown_ice, Vector3(0.4 * sx, 1.45, 0.12), Vector3(0.1, 0.1, 0.1), Vector3.ZERO)
		_sphere(b, 0.06, skin, Vector3(0.18 * sx, 1.54, 0.42))
		_torus(b, 0.035, 0.06, gold_lt, Vector3(0.36 * sx, 1.45, 0.12), Vector3(90.0, 0.0, 0.0))
	_orb_node = _sphere(b, 0.16, frost, Vector3(0.0, 1.72, 0.46))
	_torus(b, 0.17, 0.215, gold_lt, Vector3(0.0, 1.72, 0.46), Vector3(72.0, 0.0, 0.0))
	_torus(b, 0.19, 0.23, gold, Vector3(0.0, 1.72, 0.46), Vector3(18.0, 0.6, 0.0))
	# Floating sparkles around the sorceress.
	for k in 8:
		var sa := TAU * float(k) / 8.0 + 0.3
		var sp := _sphere(b, 0.035 + 0.012 * float(k % 2), gold_lt if k % 2 == 0 else frost, Vector3(cos(sa) * 0.68, 1.55 + sin(sa * 2.0) * 0.45, sin(sa) * 0.45 - 0.05))
		sparkles_meta(sp)
		_sparkles.append({"node": sp, "base": sp.position, "phase": float(k) * 1.3})

	
# Collision: the hero bumps into the merchant.
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.8, 1.5, 3.0)
	shape.shape = box
	shape.position = Vector3(0.0, 0.75, 0.0)
	body.add_child(shape)

	# Register in the arena collider grid so the hero bumps into it.
	Arena.colliders.append(Vector3(global_position.x, global_position.z, 1.0))
	Arena._rebuild_collider_grid()
	# --- Golden magic ring on the ground and warm/cool lights ---------------

	_glow_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.72
	torus.outer_radius = 1.98
	torus.rings = 40
	torus.ring_segments = 8
	_glow_ring.mesh = torus
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(1.0, 0.82, 0.35, 0.88)
	_glow_ring.material_override = ring_mat
	_glow_ring.position = Vector3(0.0, 0.07, 0.0)
	_glow_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow_ring)
	# Inner icy ring of snowflakes around the stall.
	var frost_ring := MeshInstance3D.new()
	var torus2 := TorusMesh.new()
	torus2.inner_radius = 1.45
	torus2.outer_radius = 1.55
	torus2.rings = 40
	torus2.ring_segments = 6
	frost_ring.mesh = torus2
	frost_ring.material_override = _mat(Color("#9fe8ff"), 0.2, Color("#7fdcff"), 0.8)
	frost_ring.position = Vector3(0.0, 0.06, 0.0)
	frost_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(frost_ring)

	_light = OmniLight3D.new()
	_light.light_color = Color("#ffd166")
	_light.light_energy = 1.7
	_light.omni_range = 6.0
	_light.position = Vector3(0.0, 2.15, 0.45)
	_light.shadow_enabled = false
	add_child(_light)

	_sign = Label3D.new()
	_sign.font = load("res://assets/fonts/RussoOne-Regular.ttf")
	_sign.font_size = 46
	_sign.pixel_size = 0.0056
	_sign.outline_size = 12
	_sign.outline_modulate = Color(0.02, 0.06, 0.14, 0.95)
	_sign.modulate = Color("#ffe08a")
	_sign.text = "ЛАВКА"
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.no_depth_test = true
	_sign.render_priority = 12
	_sign.position = Vector3(0.0, 3.72, 0.05)
	add_child(_sign)


func sparkles_meta(node: MeshInstance3D) -> void:
	node.set_meta("merchant_sparkle", true)


func _process(delta: float) -> void:
	_time += delta
	if _body_root != null:
		_body_root.position.y = sin(_time * 2.0) * 0.045
		_body_root.rotation.y = sin(_time * 0.85) * 0.16
	if _orb_node != null:
		_orb_node.position.y = 1.72 + sin(_time * 2.6) * 0.035
	if _glow_ring != null:
		var p := 1.0 + 0.05 * sin(_time * 3.0)
		_glow_ring.scale = Vector3(p, 1.0, p)
	if _light != null:
		_light.light_energy = 1.55 + 0.35 * sin(_time * 2.8)
	if _sign != null:
		_sign.position.y = 3.72 + sin(_time * 1.7) * 0.06
	for s in _sparkles:
		var node: MeshInstance3D = s["node"]
		if node != null and is_instance_valid(node):
			var base: Vector3 = s["base"]
			var ph: float = s["phase"]
			node.position = base + Vector3(0.0, sin(_time * 1.8 + ph) * 0.16, cos(_time * 1.4 + ph) * 0.08)
