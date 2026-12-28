class_name EnemyModelFactory
extends RefCounted
## Smooth procedural models for enemies built from rounded primitives.
## Faces +Z and stands on y = 0.

static var _meshes := {}
static var _mats := {}


static func _mat(color: Color, emission: float = 0.0, alpha: float = 1.0, rough: float = 0.5) -> StandardMaterial3D:
	var key := "%s_%.1f_%.2f_%.2f" % [color.to_html(), emission, alpha, rough]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color.r, color.g, color.b, alpha)
		m.roughness = rough
		if emission > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = emission
		if alpha < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[key] = m
	return _mats[key]


static func _sphere(r: float, seg: int = 18, rings: int = 10) -> SphereMesh:
	var key := "s_%.2f_%d_%d" % [r, seg, rings]
	if not _meshes.has(key):
		var s := SphereMesh.new()
		s.radius = r
		s.height = r * 2.0
		s.radial_segments = seg
		s.rings = rings
		_meshes[key] = s
	return _meshes[key]


static func _cyl(top: float, bottom: float, h: float, seg: int = 18) -> CylinderMesh:
	var key := "c_%.2f_%.2f_%.2f_%d" % [top, bottom, h, seg]
	if not _meshes.has(key):
		var c := CylinderMesh.new()
		c.top_radius = top
		c.bottom_radius = bottom
		c.height = h
		c.radial_segments = seg
		c.rings = 2
		_meshes[key] = c
	return _meshes[key]


static func _cone(r: float, h: float, seg: int = 14) -> CylinderMesh:
	return _cyl(0.0, r, h, seg)


static func _torus(inner: float, outer: float, rings: int = 28) -> TorusMesh:
	var key := "t_%.2f_%.2f_%d" % [inner, outer, rings]
	if not _meshes.has(key):
		var t := TorusMesh.new()
		t.inner_radius = inner
		t.outer_radius = outer
		t.rings = rings
		t.ring_segments = 10
		_meshes[key] = t
	return _meshes[key]


static func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func build(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Model"
	match kind:
		GameConfig.ENEMY_SLIME:
			_build_slime(root, false)
		GameConfig.ENEMY_BAT:
			_build_ghost_mouse(root)
		GameConfig.ENEMY_GOLEM:
			_build_golem(root, false, false)
		GameConfig.ENEMY_SLIME_DIVIDER:
			_build_slime(root, true)
		GameConfig.ENEMY_SNOW_SHAMAN:
			_build_snow_shaman(root)
		GameConfig.ENEMY_ICE_GOLEM:
			_build_golem(root, true, false)
		GameConfig.ENEMY_ICE_COLOSS:
			_build_golem(root, true, true)
		GameConfig.ENEMY_SHIELD_BEARER:
			_build_shield_bearer(root)
		GameConfig.ENEMY_ICE_SHAMAN:
			_build_ice_shaman(root)
		GameConfig.ENEMY_CRAB_KING:
			_build_crab_king(root)
		GameConfig.ENEMY_SNOW_QUEEN:
			_build_snow_queen(root)
		GameConfig.ENEMY_ICE_SHARD:
			_build_ice_shard(root)
		GameConfig.ENEMY_POLAR_BEAR:
			_build_polar_bear(root)
		GameConfig.ENEMY_WALRUS_KING:
			_load_glb(root, "res://assets/models/walrus_king.glb", 1.0)
	return root


static func _build_polar_bear(root: Node3D) -> void:
	var snow := _mat(Color("#f7fcff"))
	var dark := _mat(Color("#1a1a2e"))
	var belly := _mat(Color("#ffffff"))
	# Body
	_part(root, _sphere(0.9, 18, 12), snow, Vector3(0.0, 0.6, 0.0), Vector3.ZERO, Vector3(1.0, 1.33, 0.94))
	# Head
	_part(root, _sphere(0.65, 16, 10), snow, Vector3(0.0, 1.35, 0.08), Vector3.ZERO, Vector3(1.0, 0.92, 0.92))
	# Snout
	_part(root, _sphere(0.35, 12, 8), snow, Vector3(0.0, 1.3, 0.35), Vector3.ZERO, Vector3(1.0, 0.71, 0.86))
	# Nose
	_part(root, _sphere(0.12, 8, 6), dark, Vector3(0.0, 1.28, 0.5))
	for sx in [-1.0, 1.0]:
		# Ears
		_part(root, _sphere(0.18, 10, 8), snow, Vector3(sx*0.28, 1.62, 0.05))
		_part(root, _sphere(0.1, 8, 6), dark, Vector3(sx*0.28, 1.62, 0.12))
		# Eyes
		_part(root, _sphere(0.09, 8, 6), _mat(Color("#f8fcff")), Vector3(sx*0.18, 1.42, 0.35))
		_part(root, _sphere(0.05, 6, 4), dark, Vector3(sx*0.18, 1.42, 0.4))
		# Arms
		_part(root, _sphere(0.22, 10, 8), snow, Vector3(sx*0.55, 0.65, 0.05), Vector3.ZERO, Vector3(1.0, 2.27, 1.27))
		# Legs
		_part(root, _sphere(0.2, 10, 8), snow, Vector3(sx*0.3, 0.1, 0.15), Vector3.ZERO, Vector3(1.0, 0.9, 1.75))
	# Belly
	_part(root, _sphere(0.5, 12, 8), belly, Vector3(0.0, 0.55, 0.2), Vector3.ZERO, Vector3(1.0, 1.4, 0.9))

static func _load_glb(root: Node3D, path: String, scale_factor: float) -> void:
	if not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path)
	if scene == null:
		return
	var inst: Node3D = scene.instantiate()
	inst.scale = Vector3.ONE * scale_factor
	for mi in inst.find_children("", "MeshInstance3D", true, false):
		var mesh := mi as MeshInstance3D
		if mesh != null and mesh.mesh != null:
			for i in mesh.mesh.get_surface_count():
				var m3 := mesh.mesh.surface_get_material(i) as StandardMaterial3D
				if m3 != null:
					m3.cull_mode = BaseMaterial3D.CULL_DISABLED
	root.add_child(inst)


# --- Ice shard: jagged crystal shard minion of the Ice Coloss -----------------
static func _build_ice_shard(root: Node3D) -> void:
	var ice := _mat(Color("#8fe6ff"), 0.9, 0.82, 0.12)
	var deep := _mat(Color("#4aa8e8"), 0.5, 0.9, 0.15)
	var glow := _mat(Color("#e8fbff"), 2.2, 1.0, 0.2)
	_part(root, _cone(0.42, 1.55, 8), ice, Vector3(0.0, 0.78, 0.0), Vector3(8.0, 0.0, 6.0))
	_part(root, _cone(0.26, 1.05, 8), deep, Vector3(-0.34, 0.5, 0.08), Vector3(-14.0, 0.0, 24.0))
	_part(root, _cone(0.24, 0.95, 8), deep, Vector3(0.34, 0.46, -0.06), Vector3(12.0, 0.0, -26.0))
	_part(root, _cone(0.18, 0.7, 8), ice, Vector3(0.04, 0.34, 0.32), Vector3(-32.0, 0.0, 0.0))
	_part(root, _sphere(0.11, 10, 6), glow, Vector3(0.0, 1.05, 0.24))
	_part(root, _sphere(0.07, 10, 6), glow, Vector3(-0.13, 0.98, 0.2))
	_part(root, _sphere(0.07, 10, 6), glow, Vector3(0.13, 0.98, 0.2))


# --- Slimy glossy slime (and the big divider slime with a dark core) ---------
static func _build_slime(root: Node3D, divider: bool) -> void:
	var body := _mat(Color("#5fe07a"), 0.16, 0.86 if divider else 0.9, 0.12)
	var body_lt := _mat(Color("#b7ffc4"), 0.12, 0.75, 0.1)
	var core_col := Color("#7a3cff") if divider else Color("#2fae55")
	var core := _mat(core_col, 0.5 if divider else 0.2, 0.62, 0.3)
	var glint := _mat(Color("#ffffff"), 0.6, 0.62, 0.05)
	var dark := _mat(Color("#0e2a1e"), 0.0, 1.0, 0.35)
	var k := 1.38 if divider else 1.0
	# Main rounded blob with a soft melting skirt.
	_part(root, _sphere(0.6, 24, 12), body, Vector3(0.0, 0.52 * k, 0.0), Vector3.ZERO, Vector3(1.14 * k, 0.86 * k, 1.06 * k))
	for spec in [[-0.44, 0.24, 0.08, 0.38], [0.44, 0.22, -0.04, 0.36], [0.0, 0.2, 0.22, 0.34], [-0.18, 0.22, -0.3, 0.3], [0.26, 0.2, -0.26, 0.28]]:
		_part(root, _sphere(spec[3], 16, 8), body, Vector3(spec[0] * k, spec[1] * k, spec[2] * k), Vector3.ZERO, Vector3(1.0, 0.62, 1.0))
	# Top drip and a small drop at the side.
	_part(root, _sphere(0.15, 14, 8), body, Vector3(0.05 * k, 0.99 * k, 0.1 * k), Vector3.ZERO, Vector3(0.8, 1.28, 0.8))
	_part(root, _sphere(0.085, 12, 6), body, Vector3(-0.34 * k, 0.78 * k, 0.16 * k), Vector3.ZERO, Vector3(0.85, 1.15, 0.85))
	# Inner core.
	_part(root, _sphere(0.34 * k, 16, 8), core, Vector3(0.0, 0.48 * k, 0.04 * k), Vector3.ZERO, Vector3(0.95, 0.76, 0.82))
	if divider:
		_part(root, _sphere(0.08, 10, 6), core, Vector3(-0.22 * k, 0.68 * k, 0.36 * k))
		_part(root, _sphere(0.065, 10, 6), core, Vector3(0.26 * k, 0.62 * k, 0.34 * k))
	# Glossy highlights.
	_part(root, _sphere(0.17, 14, 8), glint, Vector3(-0.23 * k, 0.79 * k, 0.4 * k), Vector3.ZERO, Vector3(0.95, 0.48, 0.4))
	_part(root, _sphere(0.075, 10, 6), body_lt, Vector3(0.2 * k, 0.86 * k, 0.4 * k), Vector3.ZERO, Vector3(0.9, 0.65, 0.4))
	# Cute face.
	for side in [-1.0, 1.0]:
		_part(root, _sphere(0.09, 12, 6), dark, Vector3(0.2 * side * k, 0.62 * k, 0.515 * k), Vector3.ZERO, Vector3(0.95, 1.18, 0.55))
		_part(root, _sphere(0.03, 8, 4), glint, Vector3((0.2 * side + 0.025) * k, 0.66 * k, 0.565 * k), Vector3.ZERO, Vector3.ONE)
	_part(root, _sphere(0.08, 10, 5), dark, Vector3(0.0, 0.5 * k, 0.565 * k), Vector3.ZERO, Vector3(1.2, 0.45, 0.35))
	# Small bubbles inside the jelly.
	for bub in [Vector3(0.3, 0.4, 0.4), Vector3(-0.32, 0.42, 0.28), Vector3(0.12, 0.34, 0.46)]:
		_part(root, _sphere(0.045, 10, 5), body_lt, bub * k)


# --- Purple vampire mouse (the old "bat" enemy) -------------------------------
static func _build_ghost_mouse(root: Node3D) -> void:
	var fur := _mat(Color("#8b52e6"), 0.16, 1.0, 0.55)
	var fur_dark := _mat(Color("#5b2da6"), 0.12, 1.0, 0.6)
	var belly := _mat(Color("#c9a5ff"), 0.14, 1.0, 0.55)
	var pink := _mat(Color("#ff9fe0"), 0.18, 1.0, 0.5)
	var wing_mat := _mat(Color("#6c3bc4"), 0.25, 0.95, 0.55)
	var wing_dark := _mat(Color("#4a2594"), 0.2, 0.95, 0.6)
	var eye_glow := _mat(Color("#fff3c4"), 0.9, 1.0, 0.3)
	var pupil := _mat(Color("#2a1240"), 0.0, 1.0, 0.3)
	var white := _mat(Color("#fff8ff"), 0.25, 1.0, 0.4)
	var dark := _mat(Color("#2a1240"), 0.0, 1.0, 0.45)
	# Body and belly.
	_part(root, _sphere(0.36, 20, 10), fur, Vector3(0.0, 0.72, 0.0), Vector3.ZERO, Vector3(0.96, 1.0, 1.12))
	_part(root, _sphere(0.25, 16, 8), belly, Vector3(0.0, 0.66, 0.2), Vector3.ZERO, Vector3(0.82, 0.92, 0.6))
	# Head with soft cheeks and snout.
	_part(root, _sphere(0.35, 20, 10), fur, Vector3(0.0, 1.05, 0.2), Vector3.ZERO, Vector3(1.02, 0.95, 0.98))
	_part(root, _sphere(0.21, 16, 8), belly, Vector3(0.0, 0.96, 0.44), Vector3.ZERO, Vector3(1.12, 0.75, 0.86))
	_part(root, _sphere(0.05, 10, 5), pink, Vector3(0.0, 1.0, 0.62))
	# Big round mouse ears.
	for side in [-1.0, 1.0]:
		_part(root, _sphere(0.22, 16, 8), fur, Vector3(0.26 * side, 1.4, 0.06), Vector3(0.0, 0.0, -18.0 * side), Vector3(1.0, 1.14, 0.36))
		_part(root, _sphere(0.145, 14, 7), pink, Vector3(0.27 * side, 1.4, 0.12), Vector3(0.0, 0.0, -18.0 * side), Vector3(1.0, 1.1, 0.24))
		# Eyes.
		_part(root, _sphere(0.09, 12, 6), eye_glow, Vector3(0.13 * side, 1.09, 0.47), Vector3.ZERO, Vector3(0.95, 1.1, 0.5))
		_part(root, _sphere(0.052, 10, 5), pupil, Vector3(0.13 * side, 1.09, 0.525), Vector3.ZERO, Vector3(0.9, 1.05, 0.5))
		_part(root, _sphere(0.02, 8, 4), white, Vector3((0.13 * side + 0.026), 1.125, 0.55))
		# Tiny fangs.
		_part(root, _cone(0.032, 0.12, 8), white, Vector3(0.055 * side, 0.885, 0.56), Vector3(180.0, 0.0, 0.0))
		# Little paws and feet.
		_part(root, _sphere(0.09, 10, 6), fur, Vector3(0.3 * side, 0.68, 0.26), Vector3.ZERO, Vector3(0.8, 1.0, 0.9))
		_part(root, _sphere(0.13, 10, 6), fur_dark, Vector3(0.17 * side, 0.33, 0.2), Vector3.ZERO, Vector3(1.0, 0.65, 1.65))
	# Tail: soft curling chain of spheres.
	var tail_pts := [Vector3(0.0, 0.58, -0.36), Vector3(0.1, 0.44, -0.56), Vector3(0.24, 0.42, -0.72), Vector3(0.34, 0.54, -0.82), Vector3(0.33, 0.7, -0.84)]
	for i in tail_pts.size():
		_part(root, _sphere(0.07 - 0.008 * float(i), 9, 5), fur_dark, tail_pts[i])
	# Bat wings on flapping pivots.
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "WingL" if side < 0.0 else "WingR"
		wing.position = Vector3(0.27 * side, 0.86, -0.04)
		root.add_child(wing)
		_part(wing, _sphere(0.44, 16, 8), wing_mat, Vector3(0.36 * side, 0.04, -0.08), Vector3(0.0, 0.0, -12.0 * side), Vector3(1.0, 0.075, 0.62))
		_part(wing, _sphere(0.28, 14, 7), wing_mat, Vector3(0.3 * side, -0.02, -0.05), Vector3(0.0, 0.0, -20.0 * side), Vector3(0.9, 0.07, 0.8))
		_part(wing, _sphere(0.2, 12, 6), wing_dark, Vector3(0.62 * side, 0.01, -0.12), Vector3(0.0, 0.0, -15.0 * side), Vector3(0.9, 0.06, 0.6))
		_part(wing, _cone(0.06, 0.3, 8), wing_dark, Vector3(0.52 * side, 0.12, -0.1), Vector3(0.0, 0.0, -72.0 * side))


# --- Rounded stone / ice golem (regular, ice variant, huge boss) --------------
static func _build_golem(root: Node3D, icy: bool, boss: bool) -> void:
	var rock := _mat(Color("#a9dff5") if icy else Color("#6f8298"), 0.22 if icy else 0.0, 1.0, 0.55)
	var rock_lt := _mat(Color("#c9eefc") if icy else Color("#93a8bd"), 0.28 if icy else 0.0, 1.0, 0.5)
	var rock_dk := _mat(Color("#5a9cc4") if icy else Color("#44566b"), 0.12 if icy else 0.0, 1.0, 0.6)
	var ice := _mat(Color("#bff4ff"), 1.0, 1.0, 0.12)
	var ice_deep := _mat(Color("#5fd2ff"), 0.55, 1.0, 0.18)
	var glow := _mat(Color("#9ff6ff"), 2.6, 1.0, 0.2)
	var dark := _mat(Color("#172a3c"), 0.0, 1.0, 0.5)
	var s := 1.12 if boss else 1.0
	# Legs and rounded feet.
	for side in [-1.0, 1.0]:
		_part(root, _sphere(0.34, 16, 8), rock_dk, Vector3(0.35 * side, 0.56, 0.0), Vector3.ZERO, Vector3(0.86, 0.95, 0.88) * s)
		_part(root, _sphere(0.34, 16, 8), rock, Vector3(0.38 * side, 0.17, 0.12), Vector3.ZERO, Vector3(1.0, 0.5, 1.3) * s)
	# Pelvis and big rounded torso.
	_part(root, _sphere(0.52, 18, 9), rock_dk, Vector3(0.0, 0.95, 0.0), Vector3.ZERO, Vector3(1.08, 0.7, 0.86) * s)
	_part(root, _sphere(0.74, 20, 10), rock, Vector3(0.0, 1.52, 0.0), Vector3.ZERO, Vector3(1.0, 1.06, 0.84) * s)
	_part(root, _sphere(0.5, 16, 8), rock_lt, Vector3(0.0, 1.56, 0.26), Vector3.ZERO, Vector3(0.86, 0.86, 0.55) * s)
	_part(root, _sphere(0.36, 14, 7), rock_lt, Vector3(0.0, 1.14, 0.24), Vector3.ZERO, Vector3(0.9, 0.62, 0.6) * s)
	# Chest rune core.
	_part(root, _sphere(0.11, 12, 6), glow, Vector3(0.0, 1.58, 0.55) * s)
	_part(root, _sphere(0.18, 12, 6), ice_deep, Vector3(0.0, 1.58, 0.5) * s, Vector3.ZERO, Vector3(1.0, 1.0, 0.35) * s)
	# Head with heavy brow and glowing eyes.
	_part(root, _sphere(0.37, 18, 9), rock, Vector3(0.0, 2.2, 0.06) * s, Vector3.ZERO, Vector3(1.0, 0.9, 0.92) * s)
	_part(root, _sphere(0.33, 16, 8), rock_dk, Vector3(0.0, 2.32, 0.2) * s, Vector3.ZERO, Vector3(1.02, 0.34, 0.6) * s)
	_part(root, _sphere(0.27, 16, 8), rock_dk, Vector3(0.0, 2.04, 0.2) * s, Vector3.ZERO, Vector3(0.95, 0.45, 0.65) * s)
	for side in [-1.0, 1.0]:
		_part(root, _sphere(0.075, 12, 6), glow, Vector3(0.135 * side, 2.21, 0.38) * s, Vector3.ZERO, Vector3(1.0, 0.85, 0.5))
		_part(root, _sphere(0.16, 12, 6), rock_lt, Vector3(0.74 * side, 1.94, 0.0) * s, Vector3.ZERO, Vector3(1.12, 0.94, 0.96) * s)
		# Rounded arms with big stone fists.
		_part(root, _sphere(0.36, 16, 8), rock, Vector3(0.95 * side, 1.42, 0.04) * s, Vector3.ZERO, Vector3(0.82, 1.12, 0.86) * s)
		_part(root, _sphere(0.42, 16, 8), rock_dk, Vector3(1.03 * side, 0.86, 0.14) * s, Vector3.ZERO, Vector3(0.86, 1.04, 0.9) * s)
		_part(root, _sphere(0.46, 18, 9), rock_lt, Vector3(1.05 * side, 0.4, 0.26) * s, Vector3.ZERO, Vector3(0.95, 0.86, 0.96) * s)
		# Ice crystals on shoulders and along the back.
		_part(root, _cone(0.17, 0.82, 8), ice, Vector3(0.82 * side, 2.48, -0.04) * s, Vector3(-12.0, 0.0, -26.0 * side))
		_part(root, _cone(0.13, 0.62, 8), ice_deep, Vector3(0.96 * side, 2.33, -0.12) * s, Vector3(-18.0, 0.0, -44.0 * side))
		_part(root, _cone(0.11, 0.5, 8), ice, Vector3(0.6 * side, 2.42, -0.26) * s, Vector3(-30.0, 0.0, -12.0 * side))
		_part(root, _cone(0.12, 0.46, 8), ice, Vector3(1.18 * side, 1.06, 0.1) * s, Vector3(0.0, 0.0, -78.0 * side))
		if boss:
			_part(root, _cone(0.14, 0.95, 8), ice, Vector3(0.42 * side, 2.72, 0.02) * s, Vector3(-8.0, 0.0, -18.0 * side))
			_part(root, _cone(0.1, 0.6, 8), ice_deep, Vector3(0.3 * side, 2.56, 0.16) * s, Vector3(-10.0, 0.0, -8.0 * side))
	# Spine crystals and mouth shadow.
	for sp in [[0.0, 2.2, -0.42, 0.2, 0.98, -26.0], [0.0, 1.72, -0.52, 0.17, 0.8, -36.0], [0.0, 1.24, -0.48, 0.14, 0.62, -48.0]]:
		_part(root, _cone(sp[3], sp[4], 8), ice if icy else ice_deep, Vector3(sp[0], sp[1], sp[2]) * s, Vector3(sp[5], 0.0, 0.0))
	_part(root, _sphere(0.14, 12, 6), dark, Vector3(0.0, 1.99, 0.36) * s, Vector3.ZERO, Vector3(1.1, 0.25, 0.4))
	if boss:
		# Big crown of ice spikes and a glowing forehead gem.
		for k in 5:
			var a := -0.72 + 0.36 * float(k)
			_part(root, _cone(0.1 + 0.02 * (2 - absi(k - 2)), 0.55 + 0.24 * float(2 - absi(k - 2)), 8), ice, Vector3(sin(a) * 0.34, 2.62 + 0.08, 0.06 + cos(a) * 0.34) * s, Vector3(-10.0, 0.0, -rad_to_deg(a) * 0.45))
		_part(root, _sphere(0.1, 12, 6), glow, Vector3(0.0, 2.34, 0.42) * s)


# --- Snow shaman: robed penguin with a staff and snow orb -------------------
static func _build_snow_shaman(root: Node3D) -> void:
	var robe := _mat(Color("#2d4f7a"), 0.0, 1.0, 0.55)
	var trim := _mat(Color("#bfe9ff"), 0.35, 1.0, 0.35)
	var head := _mat(Color("#24405f"), 0.0, 1.0, 0.5)
	var belly := _mat(Color("#f0f7ff"), 0.0, 1.0, 0.5)
	var beak := _mat(Color("#ff9a3d"), 0.1, 1.0, 0.4)
	var dark := _mat(Color("#0d1a2c"), 0.0, 1.0, 0.4)
	var orb := _mat(Color("#9fe8ff"), 1.4, 1.0, 0.2)
	var wood := _mat(Color("#8a5a3a"), 0.0, 1.0, 0.65)
	_part(root, _cyl(0.24, 0.48, 0.95, 20), robe, Vector3(0.0, 0.48, 0.0))
	_part(root, _torus(0.42, 0.5, 24), trim, Vector3(0.0, 0.08, 0.0))
	_part(root, _sphere(0.34, 18, 9), robe, Vector3(0.0, 1.08, -0.04), Vector3.ZERO, Vector3(1.05, 1.0, 1.0))
	_part(root, _sphere(0.25, 16, 8), head, Vector3(0.0, 1.06, 0.16))
	_part(root, _sphere(0.19, 14, 7), belly, Vector3(0.0, 1.03, 0.3), Vector3.ZERO, Vector3(1.0, 0.9, 0.7))
	_part(root, _cone(0.1, 0.3, 10), beak, Vector3(0.0, 1.03, 0.56), Vector3(90.0, 0.0, 0.0))
	_part(root, _cone(0.36, 0.4, 14), robe, Vector3(0.0, 1.46, -0.05), Vector3(-10.0, 0.0, 0.0))
	_part(root, _sphere(0.1, 12, 6), trim, Vector3(0.0, 1.62, -0.06))
	for side in [-1.0, 1.0]:
		_part(root, _sphere(0.05, 10, 5), dark, Vector3(0.12 * side, 1.12, 0.36))
		_part(root, _sphere(0.17, 12, 6), robe, Vector3(0.42 * side, 0.78, 0.02), Vector3(0.0, 0.0, 16.0 * side), Vector3(0.62, 1.5, 0.72))
	_part(root, _cyl(0.035, 0.045, 1.75, 10), wood, Vector3(0.56, 0.88, 0.18))
	_part(root, _sphere(0.15, 14, 7), orb, Vector3(0.56, 1.86, 0.18))
	_part(root, _torus(0.13, 0.19, 18), trim, Vector3(0.56, 1.7, 0.18), Vector3(90.0, 0.0, 0.0))


# --- Shield bearer: stocky penguin with a big round ice shield --------------
static func _build_shield_bearer(root: Node3D) -> void:
	var coat := _mat(Color("#35527e"), 0.0, 1.0, 0.5)
	var belly := _mat(Color("#f2f8ff"), 0.0, 1.0, 0.5)
	var beak := _mat(Color("#ff9a3d"), 0.1, 1.0, 0.4)
	var dark := _mat(Color("#0d1a2c"), 0.0, 1.0, 0.4)
	var steel := _mat(Color("#9fb4c8"), 0.2, 1.0, 0.3)
	var shield_mat := _mat(Color("#7fe3ff"), 0.3, 1.0, 0.2)
	var ice := _mat(Color("#e6fbff"), 0.4, 1.0, 0.15)
	_part(root, _sphere(0.46, 18, 9), coat, Vector3(0.0, 0.62, 0.0), Vector3.ZERO, Vector3(1.0, 1.15, 0.92))
	_part(root, _sphere(0.36, 16, 8), belly, Vector3(0.0, 0.56, 0.16), Vector3.ZERO, Vector3(1.0, 1.1, 0.8))
	_part(root, _sphere(0.3, 18, 9), coat, Vector3(0.0, 1.28, 0.04))
	_part(root, _sphere(0.22, 14, 7), belly, Vector3(0.0, 1.24, 0.18), Vector3.ZERO, Vector3(1.0, 0.95, 0.75))
	_part(root, _cone(0.09, 0.28, 10), beak, Vector3(0.0, 1.24, 0.42), Vector3(90.0, 0.0, 0.0))
	_part(root, _sphere(0.32, 16, 8), steel, Vector3(0.0, 1.36, 0.02), Vector3.ZERO, Vector3(1.02, 0.72, 1.02))
	_part(root, _cone(0.09, 0.3, 10), ice, Vector3(0.0, 1.64, 0.0))
	for side in [-1.0, 1.0]:
		_part(root, _sphere(0.05, 10, 5), dark, Vector3(0.12 * side, 1.32, 0.28))
		_part(root, _sphere(0.15, 12, 6), coat, Vector3(0.46 * side, 0.72, 0.04), Vector3(0.0, 0.0, 16.0 * side), Vector3(0.55, 1.5, 0.75))
		_part(root, _sphere(0.14, 12, 6), beak, Vector3(0.17 * side, 0.06, 0.22), Vector3.ZERO, Vector3(1.05, 0.5, 1.4))
	var shield_parts: Array = []
	shield_parts.append(_part(root, _cyl(0.56, 0.56, 0.12, 24), shield_mat, Vector3(-0.12, 0.78, 0.62), Vector3(90.0, 0.0, 0.0)))
	shield_parts.append(_part(root, _torus(0.52, 0.64, 26), steel, Vector3(-0.12, 0.78, 0.62), Vector3(90.0, 0.0, 0.0)))
	shield_parts.append(_part(root, _sphere(0.13, 12, 6), ice, Vector3(-0.12, 0.78, 0.7), Vector3.ZERO, Vector3(1.0, 1.0, 0.6)))
	for k in 4:
		var ang := TAU * float(k) / 4.0 + 0.4
		shield_parts.append(_part(root, _sphere(0.075, 10, 5), ice, Vector3(-0.12 + cos(ang) * 0.62, 0.78 + sin(ang) * 0.62, 0.62), Vector3.ZERO, Vector3(1.0, 1.0, 0.5)))
	for sp in shield_parts:
		sp.set_meta("shield_part", true)


# --- Ice shaman: big penguin in a horned mask with a long staff --------------
static func _build_ice_shaman(root: Node3D) -> void:
	var robe := _mat(Color("#253f66"), 0.0, 1.0, 0.55)
	var trim := _mat(Color("#bfe9ff"), 0.4, 1.0, 0.35)
	var belly := _mat(Color("#eef7ff"), 0.0, 1.0, 0.5)
	var beak := _mat(Color("#ffb347"), 0.1, 1.0, 0.4)
	var mask := _mat(Color("#e9f4ff"), 0.2, 1.0, 0.4)
	var horn := _mat(Color("#7fe3ff"), 0.5, 1.0, 0.3)
	var wood := _mat(Color("#6b4a30"), 0.0, 1.0, 0.65)
	var crys := _mat(Color("#aef3ff"), 1.6, 1.0, 0.2)
	_part(root, _sphere(0.92, 22, 11), robe, Vector3(0.0, 1.05, 0.0), Vector3.ZERO, Vector3(1.0, 1.25, 0.95))
	_part(root, _sphere(0.72, 18, 9), belly, Vector3(0.0, 0.98, 0.36), Vector3.ZERO, Vector3(0.95, 1.15, 0.7))
	_part(root, _torus(0.56, 0.68, 28), trim, Vector3(0.0, 0.16, 0.0))
	_part(root, _sphere(0.52, 20, 10), robe, Vector3(0.0, 2.24, 0.05))
	_part(root, _sphere(0.4, 18, 9), mask, Vector3(0.0, 2.2, 0.34), Vector3.ZERO, Vector3(1.0, 1.05, 0.6))
	_part(root, _cone(0.16, 0.48, 10), beak, Vector3(0.0, 2.14, 0.78), Vector3(90.0, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		_part(root, _sphere(0.08, 10, 5), _mat(Color("#3df0ff"), 1.6, 1.0, 0.2), Vector3(0.17 * side, 2.3, 0.62))
		_part(root, _cone(0.13, 0.5, 10), horn, Vector3(0.42 * side, 2.72, 0.14), Vector3(-15.0, 0.0, -38.0 * side))
		_part(root, _cone(0.08, 0.34, 10), horn, Vector3(0.56 * side, 2.96, 0.1), Vector3(-15.0, 0.0, -75.0 * side))
		_part(root, _cone(0.24, 0.62, 10), horn, Vector3(0.92 * side, 1.75, 0.0), Vector3(0.0, 0.0, -52.0 * side))
		_part(root, _sphere(0.2, 14, 7), robe, Vector3(1.0 * side, 1.22, 0.06), Vector3(0.0, 0.0, 14.0 * side), Vector3(0.6, 1.65, 0.85))
		_part(root, _sphere(0.17, 12, 6), trim, Vector3(1.06 * side, 0.78, 0.1), Vector3.ZERO, Vector3(0.9, 0.55, 1.05))
	_part(root, _cyl(0.055, 0.075, 2.7, 10), wood, Vector3(1.22, 1.35, 0.32), Vector3(0.0, 0.0, -8.0))
	_part(root, _cyl(0.09, 0.09, 0.18, 10), trim, Vector3(1.06, 2.64, 0.32), Vector3(0.0, 0.0, -8.0))
	_part(root, _sphere(0.24, 16, 8), crys, Vector3(0.94, 2.8, 0.32))
	for k in 3:
		var ang := TAU * float(k) / 3.0
		_part(root, _cone(0.1, 0.4, 8), crys, Vector3(0.94 + cos(ang) * 0.2, 2.94 + sin(ang) * 0.2, 0.32), Vector3(0.0, 0.0, -90.0 + rad_to_deg(ang)))


# --- Crab king: huge crab with an ice shell, claws and a crown ---------------
static func _build_crab_king(root: Node3D) -> void:
	var shell := _mat(Color("#ff7a4a"), 0.05, 1.0, 0.45)
	var belly := _mat(Color("#ffc29a"), 0.0, 1.0, 0.5)
	var red := _mat(Color("#e0522f"), 0.0, 1.0, 0.5)
	var ice := _mat(Color("#bfeaff"), 0.3, 0.92, 0.18)
	var ice_deep := _mat(Color("#7fd0f0"), 0.2, 1.0, 0.22)
	var dark := _mat(Color("#1a1210"), 0.0, 1.0, 0.4)
	var white := _mat(Color("#f7fbff"), 0.0, 1.0, 0.4)
	var gold := _mat(Color("#ffd166"), 0.5, 1.0, 0.3)
	_part(root, _sphere(0.8, 20, 10), shell, Vector3(0.0, 0.72, 0.0), Vector3.ZERO, Vector3(1.15, 0.56, 0.92))
	_part(root, _sphere(0.62, 18, 9), belly, Vector3(0.0, 0.58, 0.24), Vector3.ZERO, Vector3(1.05, 0.45, 0.7))
	_part(root, _sphere(0.78, 20, 10), ice, Vector3(0.0, 0.92, -0.05), Vector3.ZERO, Vector3(1.1, 0.66, 0.95))
	for k in 5:
		var ang := -0.9 + 0.45 * float(k)
		_part(root, _cone(0.13 + 0.02 * float(k % 2), 0.5 + 0.12 * float(k % 3), 8), ice, Vector3(sin(ang) * 0.62, 1.36 + 0.05 * float(k % 2), -0.16 - cos(ang) * 0.42), Vector3(-10.0, 0.0, -rad_to_deg(ang) * 0.6))
	_part(root, _torus(0.3, 0.42, 22), ice_deep, Vector3(0.0, 1.02, -0.05), Vector3.ZERO, Vector3(1.15, 1.0, 0.95))
	for side in [-1.0, 1.0]:
		_part(root, _cyl(0.06, 0.07, 0.34, 10), shell, Vector3(0.28 * side, 1.04, 0.5))
		_part(root, _sphere(0.13, 12, 6), white, Vector3(0.28 * side, 1.24, 0.52))
		_part(root, _sphere(0.065, 10, 5), dark, Vector3(0.28 * side, 1.26, 0.61))
		_part(root, _sphere(0.3, 16, 8), red, Vector3(1.1 * side, 0.72, 0.34), Vector3.ZERO, Vector3(1.0, 0.9, 1.0))
		_part(root, _sphere(0.28, 16, 8), shell, Vector3(1.16 * side, 0.88, 0.68), Vector3(-8.0, 12.0 * side, 0.0), Vector3(0.95, 0.55, 1.35))
		_part(root, _sphere(0.24, 16, 8), shell, Vector3(1.08 * side, 0.63, 0.68), Vector3(8.0, -10.0 * side, 0.0), Vector3(0.95, 0.52, 1.25))
		_part(root, _sphere(0.16, 12, 6), red, Vector3(0.86 * side, 0.56, 0.24), Vector3(0.0, 0.0, -25.0 * side), Vector3(0.7, 1.65, 0.8))
		for k in 3:
			var lz := -0.42 + 0.36 * float(k)
			_part(root, _cyl(0.07, 0.035, 0.85, 10), red, Vector3(0.95 * side, 0.42, lz), Vector3(0.0, 0.0, 62.0 * side))
			_part(root, _cone(0.07, 0.22, 8), dark, Vector3(1.32 * side, 0.1, lz), Vector3(0.0, 0.0, 108.0 * side))
	_part(root, _cyl(0.24, 0.26, 0.12, 16), gold, Vector3(0.0, 1.5, -0.1))
	for k in 5:
		var ang2 := TAU * float(k) / 5.0
		_part(root, _cone(0.075, 0.26, 8), gold, Vector3(cos(ang2) * 0.19, 1.68, -0.1 + sin(ang2) * 0.19))


# --- Snow queen: tall figure in an ice mantle with a spiked crown -----------
static func _build_snow_queen(root: Node3D) -> void:
	var dress := _mat(Color("#cfeaff"), 0.35, 1.0, 0.4)
	var deep := _mat(Color("#8fc9ef"), 0.25, 1.0, 0.35)
	var skin := _mat(Color("#f2f8ff"), 0.15, 1.0, 0.45)
	var hair := _mat(Color("#dff6ff"), 0.4, 1.0, 0.35)
	var crown := _mat(Color("#9fe8ff"), 1.2, 1.0, 0.2)
	var dark := _mat(Color("#27405f"), 0.0, 1.0, 0.35)
	var orb := _mat(Color("#d9fbff"), 1.6, 1.0, 0.2)
	var wood := _mat(Color("#a8d8f0"), 0.3, 1.0, 0.3)
	_part(root, _cyl(0.26, 0.72, 2.1, 24), dress, Vector3(0.0, 1.05, 0.0))
	_part(root, _torus(0.68, 0.78, 28), deep, Vector3(0.0, 0.08, 0.0))
	_part(root, _cyl(0.2, 0.28, 0.62, 20), dress, Vector3(0.0, 2.36, 0.0))
	_part(root, _sphere(0.26, 16, 8), deep, Vector3(0.0, 2.06, 0.02), Vector3.ZERO, Vector3(1.3, 0.6, 1.0))
	_part(root, _torus(0.38, 0.62, 28), deep, Vector3(0.0, 2.6, 0.0))
	_part(root, _cyl(0.26, 0.6, 0.42, 20), dress, Vector3(0.0, 2.86, 0.0))
	for k in 6:
		var ang := TAU * float(k) / 6.0
		_part(root, _cone(0.11, 0.46, 8), crown, Vector3(cos(ang) * 0.42, 2.98, sin(ang) * 0.42))
	_part(root, _sphere(0.25, 18, 9), skin, Vector3(0.0, 3.14, 0.04), Vector3.ZERO, Vector3(0.95, 1.05, 0.95))
	_part(root, _sphere(0.27, 18, 9), hair, Vector3(0.0, 3.2, -0.06), Vector3.ZERO, Vector3(1.0, 1.0, 0.9))
	for side in [-1.0, 1.0]:
		_part(root, _sphere(0.045, 10, 5), dark, Vector3(0.1 * side, 3.16, 0.26))
		_part(root, _cyl(0.07, 0.09, 0.7, 12), dress, Vector3(0.46 * side, 2.36, 0.02), Vector3(0.0, 0.0, 28.0 * side))
		_part(root, _sphere(0.08, 10, 5), deep, Vector3(0.64 * side, 2.0, 0.04))
	for k in 5:
		var ang2 := -1.0 + 0.5 * float(k)
		_part(root, _cone(0.075, 0.46 + 0.1 * (2 - absi(k - 2)), 8), crown, Vector3(sin(ang2) * 0.2, 3.46, 0.02 + cos(ang2) * 0.18 - 0.1))
	_part(root, _cyl(0.04, 0.055, 2.5, 10), wood, Vector3(0.72, 1.75, 0.2), Vector3(0.0, 0.0, -6.0))
	_part(root, _sphere(0.18, 16, 8), orb, Vector3(0.6, 3.08, 0.2))
	_part(root, _torus(0.16, 0.23, 20), crown, Vector3(0.6, 2.9, 0.2), Vector3(90.0, 0.0, 0.0))
