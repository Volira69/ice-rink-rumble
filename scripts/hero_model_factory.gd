class_name HeroModelFactory
extends RefCounted
## Builds the 3D model of every hero. It is used both by the player in a run
## and by the 3D preview in the Heroes menu. Models face +Z and stand on y = 0.
## Every hero follows the same penguin template: layered round body with a
## white belly patch, big head with fat cheeks, big white eye patches with dark
## pupils and two highlights, a distinct nose/beak/mouth, two-part flippers
## (FlipperL/FlipperR pivots) and two-part legs (LegL/LegR pivots), a tail
## and a hero accessory. Same part density for all eleven heroes.

static func build(hero_id: String) -> Node3D:
	var model: Node3D
	match hero_id:
		"penguin":
			model = _build_penguin()
		"polar_bear":
			model = _build_polar_bear()
		"walrus":
			model = _build_walrus()
		"seal":
			model = _build_seal()
		"snow_leopard":
			model = _build_snow_leopard()
		"owl":
			model = _build_owl()
		"hare":
			model = _build_hare()
		"arctic_fox":
			model = _build_arctic_fox()
		"beluga":
			model = _build_beluga()
		"narwhal":
			model = _build_narwhal()
		"yeti":
			model = _build_yeti()
		_:
			model = _build_penguin()
	# Adjust visual size: yeti largest, hare and fox smaller.
	if hero_id == "yeti":
		model.scale = Vector3.ONE * 1.15
	elif hero_id == "hare" or hero_id == "arctic_fox":
		model.scale = Vector3.ONE * 0.85
	return model

static func _mat(color: Color, emission: float = 0.0, roughness: float = 0.55) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

static func _add(root: Node3D, mesh: Mesh, color: Color, pos: Vector3, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO, emission: float = 0.0, roughness: float = 0.55) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color, emission, roughness)
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	root.add_child(mi)
	return mi

static func _sphere(root: Node3D, pos: Vector3, scl: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, emission: float = 0.0, roughness: float = 0.55) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 24
	m.rings = 12
	return _add(root, m, color, pos, scl, rot, emission, roughness)

static func _cone(root: Node3D, pos: Vector3, scl: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, emission: float = 0.0, roughness: float = 0.55) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = 0.5
	m.height = 1.0
	m.radial_segments = 12
	m.rings = 1
	return _add(root, m, color, pos, scl, rot, emission, roughness)

static func _cyl(root: Node3D, pos: Vector3, scl: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, emission: float = 0.0, roughness: float = 0.55) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = 0.5
	m.bottom_radius = 0.5
	m.height = 1.0
	m.radial_segments = 16
	m.rings = 1
	return _add(root, m, color, pos, scl, rot, emission, roughness)

## Small pointed fur tuft / feather / claw: cone scaled and tilted.
static func _tuft(root: Node3D, pos: Vector3, scl: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
	return _cone(root, pos, scl, color, rot, emission)

## Penguin-style eye: big white patch, dark pupil, main highlight and a tiny
## second glint. Used by every hero so the faces share the same cute look.
static func _eye(root: Node3D, sx: float, y: float, spread: float, z: float, size: float, dark: Color = Color("#101820"), patch: Color = Color("#ffffff")) -> void:
	var x := sx * spread
	_sphere(root, Vector3(x, y, z), Vector3(size * 1.55, size * 1.62, size * 0.85), patch)
	_sphere(root, Vector3(x, y, z + size * 0.42), Vector3(size * 0.92, size * 1.0, size * 0.62), dark)
	_sphere(root, Vector3(x - size * 0.22, y + size * 0.28, z + size * 0.72), Vector3(size * 0.34, size * 0.36, size * 0.26), Color("#ffffff"), Vector3.ZERO, 0.25)
	_sphere(root, Vector3(x + size * 0.22, y - size * 0.22, z + size * 0.66), Vector3(size * 0.16, size * 0.16, size * 0.14), Color("#ffffff"))

static func _both_eyes(root: Node3D, y: float, spread: float, z: float, size: float, dark: Color = Color("#101820"), patch: Color = Color("#ffffff")) -> void:
	for sx in [-1.0, 1.0]:
		_eye(root, sx, y, spread, z, size, dark, patch)

## Penguin-style limb pivots. The names are used by the player animation.
static func _flipper_pivot(root: Node3D, sx: float, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = "FlipperR" if sx > 0.0 else "FlipperL"
	node.position = pos
	root.add_child(node)
	return node

static func _leg_pivot(root: Node3D, sx: float, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = "LegR" if sx > 0.0 else "LegL"
	node.position = pos
	root.add_child(node)
	return node

## Standard cheek + muzzle block for mammal faces: two fat cheeks, a muzzle
## bump and a nose. Returns nothing; all parts are added to `r`.
static func _cheeks(root: Node3D, y: float, spread: float, z: float, scl: Vector3, color: Color) -> void:
	for sx in [-1.0, 1.0]:
		_sphere(root, Vector3(sx * spread, y, z), scl, color)


## Small decorative helpers shared by the hero models: collars, gems, fur
## ruffs, brow tufts, claw rows, spot patterns and shiny pendants.
static func _torus(root: Node3D, pos: Vector3, inner: float, outer: float, scl: Vector3, color: Color, emission: float = 0.0, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner
	tm.outer_radius = outer
	tm.rings = 24
	tm.ring_segments = 8
	mi.mesh = tm
	mi.material_override = _mat(color, emission)
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	root.add_child(mi)
	return mi

static func _spots(root: Node3D, points: Array, color: Color, scl: Vector3 = Vector3(0.10, 0.10, 0.05)) -> void:
	for p in points:
		_sphere(root, p, scl, color)

static func _brows(root: Node3D, y: float, spread: float, z: float, color: Color, scl: Vector3 = Vector3(0.20, 0.06, 0.09), tilt: float = 0.24) -> void:
	for sx in [-1.0, 1.0]:
		_sphere(root, Vector3(sx * spread, y, z), scl, color, Vector3(0.0, 0.0, sx * -tilt))

static func _fur_ruff(root: Node3D, y: float, z: float, spread: float, color: Color, scl: Vector3 = Vector3(0.20, 0.26, 0.16), count: int = 5, arc: float = 0.42) -> void:
	for i in count:
		var t := 0.0 if count <= 1 else (float(i) / float(count - 1)) * 2.0 - 1.0
		_sphere(root, Vector3(t * spread, y - absf(t) * 0.07, z + (1.0 - absf(t)) * 0.05), scl, color, Vector3(0.0, 0.0, -t * arc))

static func _gem_pendant(root: Node3D, pos: Vector3, gem: Color, accent: Color, emission: float = 0.45, scl: float = 0.11) -> void:
	_sphere(root, pos, Vector3(scl, scl * 1.15, scl * 0.65), gem, Vector3.ZERO, emission)
	_sphere(root, pos + Vector3(-scl * 0.28, scl * 0.32, scl * 0.30), Vector3(scl * 0.30, scl * 0.30, scl * 0.20), accent)


static func _build_penguin() -> Node3D:
	var r := Node3D.new()
	r.name = "HeroModel"
	var back := Color("#16284c")
	var back_lt := Color("#24406e")
	var white := Color("#f8fcff")
	var orange := Color("#ff9428")
	var orange_dk := Color("#e06f16")
	var dark := Color("#0b1426")
	_sphere(r, Vector3(0, 0.76, 0), Vector3(1.04, 1.28, 0.94), back)
	_sphere(r, Vector3(0, 0.68, 0.17), Vector3(0.80, 1.06, 0.70), white)
	_sphere(r, Vector3(0, 0.52, 0.25), Vector3(0.58, 0.72, 0.54), white)
	_sphere(r, Vector3(0, 1.36, 0.04), Vector3(0.88, 0.86, 0.84), back)
	_sphere(r, Vector3(0, 1.32, 0.16), Vector3(0.74, 0.72, 0.66), white)
	_sphere(r, Vector3(-0.16, 1.26, 0.28), Vector3(0.42, 0.36, 0.30), white)
	_sphere(r, Vector3(0.16, 1.26, 0.28), Vector3(0.42, 0.36, 0.30), white)
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.17, 1.40, 0.43), Vector3(0.19, 0.21, 0.12), white)
		_sphere(r, Vector3(sx * 0.165, 1.40, 0.49), Vector3(0.115, 0.13, 0.08), dark)
		_sphere(r, Vector3(sx * 0.165 - 0.028, 1.44, 0.535), Vector3(0.042, 0.044, 0.03), white, Vector3.ZERO, 0.25)
		_sphere(r, Vector3(sx * 0.19 + 0.028, 1.375, 0.525), Vector3(0.020, 0.020, 0.02), white)
	_sphere(r, Vector3(0, 1.28, 0.56), Vector3(0.26, 0.13, 0.34), orange)
	_sphere(r, Vector3(0, 1.225, 0.53), Vector3(0.21, 0.09, 0.27), orange_dk)
	_sphere(r, Vector3(-0.04, 1.315, 0.60), Vector3(0.08, 0.04, 0.12), Color("#ffc46b"))
	for sx in [-1.0, 1.0]:
		var flip := _flipper_pivot(r, sx, Vector3(sx * 0.48, 1.02, 0.02))
		_sphere(flip, Vector3(sx * 0.03, -0.28, 0.0), Vector3(0.24, 0.82, 0.44), back, Vector3(0.0, 0.0, sx * 0.30))
		_sphere(flip, Vector3(sx * 0.07, -0.50, 0.04), Vector3(0.16, 0.40, 0.32), back_lt, Vector3(0.0, 0.0, sx * 0.30))
		var leg := _leg_pivot(r, sx, Vector3(sx * 0.24, 0.42, 0.12))
		_sphere(leg, Vector3(0.0, -0.35, 0.08), Vector3(0.30, 0.14, 0.50), orange)
		_sphere(leg, Vector3(0.0, -0.32, 0.18), Vector3(0.22, 0.10, 0.30), Color("#ffb04d"))
	_sphere(r, Vector3(0.0, 1.80, 0.0), Vector3(0.16, 0.10, 0.16), back_lt)
	# Warm red scarf with a knot, hanging ends and a gem pin.
	_torus(r, Vector3(0, 1.17, 0.02), 0.39, 0.53, Vector3(1.0, 0.55, 0.92), Color("#e5484d"))
	_torus(r, Vector3(0, 1.235, 0.02), 0.48, 0.535, Vector3(1.0, 0.28, 0.92), Color("#ff8a8f"))
	_sphere(r, Vector3(0.07, 1.13, 0.51), Vector3(0.17, 0.16, 0.13), Color("#e5484d"))
	_sphere(r, Vector3(0.32, 1.02, 0.43), Vector3(0.15, 0.34, 0.11), Color("#e5484d"), Vector3(0.0, 0.0, 0.16))
	_sphere(r, Vector3(0.38, 0.86, 0.44), Vector3(0.12, 0.18, 0.10), Color("#c7353c"), Vector3(0.0, 0.0, 0.16))
	for fx in [-0.045, 0.0, 0.045]:
		_sphere(r, Vector3(0.38 + float(fx), 0.75, 0.44), Vector3(0.03, 0.09, 0.035), Color("#ffd8d8"))
	_gem_pendant(r, Vector3(0.07, 1.26, 0.565), Color("#bff1ff"), Color("#ffffff"), 0.5, 0.075)
	# Soft belly feather chevrons, brow tufts and rosy cheeks.
	for row in 3:
		for sx in [-1.0, 0.0, 1.0]:
			_sphere(r, Vector3(float(sx) * 0.105, 0.58 + float(row) * 0.14, 0.518 - float(row) * 0.010), Vector3(0.16, 0.048, 0.05), Color("#dce9fa"))
	_brows(r, 1.54, 0.17, 0.405, back_lt, Vector3(0.16, 0.055, 0.08), 0.24)
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.275, 1.245, 0.375), Vector3(0.11, 0.06, 0.055), Color("#ff93a8"))
		_sphere(r, Vector3(sx * 0.39, 1.16, 0.20), Vector3(0.09, 0.10, 0.07), Color("#8b9bb8"))
	# Two tail feathers and soft side fluff.
	_tuft(r, Vector3(-0.11, 0.34, -0.46), Vector3(0.17, 0.30, 0.14), back_lt, Vector3(-2.35, 0.0, 0.22))
	_tuft(r, Vector3(0.11, 0.34, -0.46), Vector3(0.17, 0.30, 0.14), back_lt, Vector3(-2.35, 0.0, -0.22))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.16, 0.52, -0.28), Vector3(0.20, 0.14, 0.16), back_lt)
	_sphere(r, Vector3(0.06, 1.275, 0.58), Vector3(0.035, 0.035, 0.025), Color("#ffffff"), Vector3.ZERO, 0.3)

	return r


static func _build_polar_bear() -> Node3D:
	var r := Node3D.new()
	r.name = "HeroModel"
	var snow := Color("#f2f7fc")
	var shade := Color("#cfdfee")
	var white := Color("#ffffff")
	var dark := Color("#1b2533")
	var nose := Color("#15181f")
	var pink := Color("#ffb6c6")
	var blue := Color("#6fb8f0")
	var blue_dk := Color("#3f8ed0")
	# Body: round barrel, white belly and chest patch.
	_sphere(r, Vector3(0, 0.80, 0), Vector3(1.24, 1.36, 1.12), snow)
	_sphere(r, Vector3(0, 0.48, -0.02), Vector3(1.10, 0.62, 0.98), shade)
	_sphere(r, Vector3(0, 0.72, 0.22), Vector3(0.88, 1.02, 0.78), white)
	_sphere(r, Vector3(0, 0.50, 0.30), Vector3(0.64, 0.64, 0.56), white)
	# Head with fat cheeks and muzzle.
	_sphere(r, Vector3(0, 1.62, 0.08), Vector3(0.92, 0.86, 0.86), snow)
	_sphere(r, Vector3(0, 1.52, 0.26), Vector3(0.70, 0.62, 0.64), white)
	_cheeks(r, 1.44, 0.22, 0.38, Vector3(0.44, 0.36, 0.32), snow)
	_sphere(r, Vector3(0, 1.42, 0.56), Vector3(0.34, 0.26, 0.34), white)
	_sphere(r, Vector3(0, 1.48, 0.74), Vector3(0.16, 0.12, 0.14), nose)
	_sphere(r, Vector3(-0.045, 1.505, 0.79), Vector3(0.05, 0.035, 0.04), Color("#5b6470"))
	# Smile line and small teeth.
	_sphere(r, Vector3(0, 1.33, 0.66), Vector3(0.22, 0.05, 0.10), dark)
	_sphere(r, Vector3(0, 1.31, 0.70), Vector3(0.10, 0.05, 0.06), white)
	_both_eyes(r, 1.66, 0.21, 0.46, 0.105, dark, white)
	# Round ears with pink inner ear.
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.38, 2.00, 0.02), Vector3(0.32, 0.32, 0.24), snow)
		_sphere(r, Vector3(sx * 0.38, 2.00, 0.11), Vector3(0.19, 0.19, 0.12), pink)
		_sphere(r, Vector3(sx * 0.38, 1.99, 0.16), Vector3(0.09, 0.09, 0.06), Color("#ffe1e8"))
	# Blue scarf around the neck with a hanging tail.
	var scarf := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.40
	torus.outer_radius = 0.56
	torus.rings = 24
	torus.ring_segments = 8
	scarf.mesh = torus
	scarf.material_override = _mat(blue)
	scarf.position = Vector3(0, 1.26, 0.02)
	scarf.scale = Vector3(1.0, 0.62, 0.95)
	r.add_child(scarf)
	_sphere(r, Vector3(0.34, 1.12, 0.34), Vector3(0.18, 0.42, 0.12), blue)
	_sphere(r, Vector3(0.36, 0.92, 0.36), Vector3(0.16, 0.20, 0.11), blue_dk)
	# Arms: two-part flippers with round paws and claws.
	for sx in [-1.0, 1.0]:
		var flip := _flipper_pivot(r, sx, Vector3(sx * 0.56, 1.12, 0.04))
		_sphere(flip, Vector3(sx * 0.06, -0.30, 0.0), Vector3(0.34, 0.78, 0.44), snow, Vector3(0.0, 0.0, sx * 0.26))
		_sphere(flip, Vector3(sx * 0.10, -0.60, 0.08), Vector3(0.28, 0.36, 0.36), shade, Vector3(0.0, 0.0, sx * 0.26))
		_sphere(flip, Vector3(sx * 0.12, -0.74, 0.20), Vector3(0.24, 0.20, 0.26), white)
		for c in [-0.07, 0.07]:
			_sphere(flip, Vector3(sx * 0.12 + float(c), -0.80, 0.30), Vector3(0.05, 0.05, 0.08), Color("#e8f0f8"))
		# Legs with big soft feet and paw pads.
		var leg := _leg_pivot(r, sx, Vector3(sx * 0.32, 0.42, 0.10))
		_sphere(leg, Vector3(0.0, -0.16, 0.0), Vector3(0.34, 0.46, 0.40), shade)
		_sphere(leg, Vector3(0.0, -0.35, 0.12), Vector3(0.36, 0.16, 0.56), snow)
		_sphere(leg, Vector3(sx * 0.06, -0.33, 0.26), Vector3(0.14, 0.08, 0.18), pink)
		for t in [-0.11, 0.0, 0.11]:
			_sphere(leg, Vector3(float(t), -0.35, 0.38), Vector3(0.06, 0.06, 0.07), pink)
	# Fluffy tail.
	_sphere(r, Vector3(0, 0.54, -0.62), Vector3(0.36, 0.34, 0.42), snow)
	_sphere(r, Vector3(0, 0.50, -0.82), Vector3(0.24, 0.22, 0.28), shade)
	_sphere(r, Vector3(0, 0.66, -0.74), Vector3(0.18, 0.16, 0.20), white)
	# Forehead fur, thick white brows and freckles.
	_sphere(r, Vector3(0, 2.01, 0.20), Vector3(0.26, 0.17, 0.20), snow)
	_sphere(r, Vector3(-0.11, 2.00, 0.19), Vector3(0.14, 0.12, 0.14), shade, Vector3(0.0, 0.0, 0.32))
	_sphere(r, Vector3(0.11, 2.00, 0.19), Vector3(0.14, 0.12, 0.14), shade, Vector3(0.0, 0.0, -0.32))
	_brows(r, 1.82, 0.21, 0.42, snow, Vector3(0.22, 0.075, 0.10), 0.22)
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.30, 1.44, 0.58), Vector3(0.05, 0.045, 0.04), Color("#b7c9db"))
		_sphere(r, Vector3(sx * 0.37, 1.38, 0.52), Vector3(0.045, 0.04, 0.035), Color("#b7c9db"))
		_sphere(r, Vector3(sx * 0.25, 1.37, 0.62), Vector3(0.04, 0.035, 0.03), Color("#b7c9db"))
		_sphere(r, Vector3(sx * 0.38, 2.00, 0.15), Vector3(0.11, 0.13, 0.05), white)
		_sphere(r, Vector3(sx * 0.235, 1.62, 0.50), Vector3(0.09, 0.07, 0.05), Color("#8fa6bf"))
	# Fluffy chest ruff and belly fur rows.
	_fur_ruff(r, 1.06, 0.44, 0.32, white, Vector3(0.24, 0.30, 0.17), 5, 0.42)
	_fur_ruff(r, 0.86, 0.49, 0.22, shade, Vector3(0.18, 0.24, 0.14), 4, 0.30)
	_fur_ruff(r, 1.24, 0.40, 0.28, shade, Vector3(0.18, 0.20, 0.12), 5, 0.34)
	# Scarf stripes, knot wrap and snowflake brooch.
	_torus(r, Vector3(0, 1.30, 0.02), 0.49, 0.56, Vector3(1.0, 0.20, 0.95), white)
	_torus(r, Vector3(0, 1.20, 0.02), 0.49, 0.555, Vector3(1.0, 0.16, 0.96), blue_dk)
	_sphere(r, Vector3(0.34, 1.14, 0.37), Vector3(0.20, 0.16, 0.10), blue_dk)
	_gem_pendant(r, Vector3(0.45, 1.23, 0.50), Color("#c9f2ff"), Color("#ffffff"), 0.5, 0.095)
	for fx in [-0.06, 0.0, 0.06]:
		_sphere(r, Vector3(0.36 + float(fx), 0.80, 0.38), Vector3(0.035, 0.11, 0.04), white)
	# Extra tail fluff.
	_sphere(r, Vector3(0, 0.62, -0.88), Vector3(0.17, 0.16, 0.19), white)
	_sphere(r, Vector3(-0.15, 0.48, -0.78), Vector3(0.14, 0.13, 0.15), shade)
	_sphere(r, Vector3(0.15, 0.46, -0.78), Vector3(0.14, 0.13, 0.15), shade)

	return r


static func _build_walrus() -> Node3D:
	var r := Node3D.new()
	r.name = "HeroModel"
	var body := Color("#8a7055")
	var belly := Color("#c0a184")
	var dark := Color("#4a3826")
	var ivory := Color("#f8f2df")
	var pink := Color("#e8a79a")
	var gold := Color("#ffd166")
	var gold_dk := Color("#d99a2b")
	# Body: heavy barrel, pale belly, chest rolls.
	_sphere(r, Vector3(0, 0.78, 0), Vector3(1.26, 1.34, 1.08), body)
	_sphere(r, Vector3(0, 0.66, 0.22), Vector3(0.92, 1.06, 0.78), belly)
	_sphere(r, Vector3(0, 0.46, 0.28), Vector3(0.68, 0.62, 0.56), belly)
	_sphere(r, Vector3(0, 0.96, 0.34), Vector3(0.58, 0.18, 0.24), Color("#a98c6d"))
	# Head with fat jowls.
	_sphere(r, Vector3(0, 1.58, 0.10), Vector3(0.94, 0.80, 0.86), body)
	_sphere(r, Vector3(0, 1.50, 0.30), Vector3(0.62, 0.48, 0.55), Color("#a58a6c"))
	_cheeks(r, 1.44, 0.24, 0.36, Vector3(0.46, 0.34, 0.32), body)
	_sphere(r, Vector3(0, 1.44, 0.50), Vector3(0.46, 0.32, 0.38), belly)
	_sphere(r, Vector3(0, 1.52, 0.72), Vector3(0.18, 0.13, 0.14), dark)
	_sphere(r, Vector3(-0.05, 1.555, 0.77), Vector3(0.055, 0.04, 0.04), Color("#7b6a58"))
	# Smile and pink tongue.
	_sphere(r, Vector3(0, 1.34, 0.68), Vector3(0.22, 0.06, 0.12), dark)
	_sphere(r, Vector3(0, 1.31, 0.72), Vector3(0.12, 0.05, 0.08), pink)
	_both_eyes(r, 1.64, 0.22, 0.46, 0.10, dark, Color("#f4e9df"))
	_sphere(r, Vector3(-0.10, 1.48, 0.52), Vector3(0.14, 0.09, 0.12), pink)
	_sphere(r, Vector3(0.10, 1.48, 0.52), Vector3(0.14, 0.09, 0.12), pink)
	# Long ivory tusks, two per side, with a soft tip.
	for sx in [-1.0, 1.0]:
		_cone(r, Vector3(sx * 0.19, 1.22, 0.54), Vector3(0.14, 0.62, 0.14), ivory, Vector3(0.22, 0.0, sx * -0.06))
		_cone(r, Vector3(sx * 0.27, 1.22, 0.54), Vector3(0.10, 0.44, 0.10), ivory, Vector3(0.28, 0.0, sx * -0.12))
		_sphere(r, Vector3(sx * 0.19, 1.54, 0.63), Vector3(0.11, 0.07, 0.09), Color("#fffaf0"))
	# Whiskers: three thin strands per side.
	for sx in [-1.0, 1.0]:
		for w in [-0.06, 0.0, 0.06]:
			_cyl(r, Vector3(sx * 0.38, 1.38 + float(w), 0.50), Vector3(0.012, 0.012, 0.34), Color("#e8ddc4"), Vector3(0.0, 0.0, sx * (0.9 + float(w) * 2.0)))
	# Flippers: broad two-part arms with lighter tips.
	for sx in [-1.0, 1.0]:
		var flip := _flipper_pivot(r, sx, Vector3(sx * 0.56, 1.08, 0.04))
		_sphere(flip, Vector3(sx * 0.08, -0.26, 0.0), Vector3(0.32, 0.72, 0.42), body, Vector3(0.0, 0.0, sx * 0.28))
		_sphere(flip, Vector3(sx * 0.12, -0.56, 0.08), Vector3(0.26, 0.32, 0.34), belly, Vector3(0.0, 0.0, sx * 0.28))
		_sphere(flip, Vector3(sx * 0.14, -0.70, 0.18), Vector3(0.18, 0.14, 0.20), body)
		var leg := _leg_pivot(r, sx, Vector3(sx * 0.32, 0.42, 0.10))
		_sphere(leg, Vector3(0.0, -0.16, 0.0), Vector3(0.32, 0.44, 0.38), body)
		_sphere(leg, Vector3(0.0, -0.35, 0.10), Vector3(0.36, 0.16, 0.52), Color("#a88c6c"))
		_sphere(leg, Vector3(0.0, -0.33, 0.28), Vector3(0.22, 0.08, 0.24), Color("#c7ab8a"))
	# Small tail fin.
	_sphere(r, Vector3(0, 0.42, -0.60), Vector3(0.36, 0.26, 0.46), body, Vector3(0.4, 0.0, 0.0))
	_sphere(r, Vector3(0, 0.32, -0.80), Vector3(0.28, 0.16, 0.32), Color("#a58a6c"), Vector3(0.4, 0.0, 0.0))
	# Gold crown with three points and a red gem.
	_cyl(r, Vector3(0, 2.00, 0.02), Vector3(0.48, 0.16, 0.48), gold, Vector3.ZERO, 0.3)
	for i in 3:
		var a := TAU * float(i) / 3.0
		_cone(r, Vector3(cos(a) * 0.14, 2.14, sin(a) * 0.14 + 0.02), Vector3(0.14, 0.24, 0.14), gold_dk, Vector3.ZERO, 0.2)
	_sphere(r, Vector3(0, 2.02, 0.22), Vector3(0.12, 0.12, 0.08), Color("#ff5c7a"), Vector3.ZERO, 0.4)
	_sphere(r, Vector3(-0.04, 2.05, 0.25), Vector3(0.04, 0.04, 0.03), Color("#ffd0d8"))
	# Thick brows, forehead wrinkles and small ear flaps.
	_brows(r, 1.76, 0.22, 0.44, dark, Vector3(0.20, 0.06, 0.09), 0.22)
	_sphere(r, Vector3(0, 1.80, 0.38), Vector3(0.32, 0.05, 0.07), Color("#755c42"))
	_sphere(r, Vector3(0, 1.73, 0.45), Vector3(0.25, 0.04, 0.06), Color("#755c42"))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.44, 1.72, 0.06), Vector3(0.11, 0.15, 0.09), body)
		_sphere(r, Vector3(sx * 0.45, 1.72, 0.11), Vector3(0.055, 0.085, 0.04), dark)
		_sphere(r, Vector3(sx * 0.36, 1.86, 0.28), Vector3(0.12, 0.10, 0.06), Color("#9a7f63"))
	# Ivory ridge rings on the tusks.
	for sx in [-1.0, 1.0]:
		_torus(r, Vector3(sx * 0.195, 1.26, 0.575), 0.05, 0.086, Vector3(1.0, 0.50, 1.0), Color("#ded4b8"), 0.0, Vector3(0.22, 0.0, sx * -0.06))
		_torus(r, Vector3(sx * 0.20, 1.36, 0.605), 0.04, 0.07, Vector3(1.0, 0.50, 1.0), Color("#ded4b8"), 0.0, Vector3(0.22, 0.0, sx * -0.06))
		_torus(r, Vector3(sx * 0.205, 1.45, 0.63), 0.032, 0.055, Vector3(1.0, 0.50, 1.0), Color("#e8dfc6"), 0.0, Vector3(0.22, 0.0, sx * -0.06))
	# Belly rolls and side spots.
	_sphere(r, Vector3(0, 0.78, 0.43), Vector3(0.40, 0.04, 0.08), Color("#b09475"))
	_sphere(r, Vector3(0, 0.60, 0.39), Vector3(0.32, 0.035, 0.07), Color("#b09475"))
	_spots(r, [Vector3(0.43, 1.04, 0.24), Vector3(-0.42, 0.94, 0.25), Vector3(0.36, 0.66, 0.31), Vector3(-0.35, 0.58, 0.30), Vector3(0.30, 1.22, 0.34), Vector3(-0.30, 1.18, 0.34)], Color("#6f5840"), Vector3(0.11, 0.08, 0.055))
	# Crown band, front point, pearls and extra gem sparkle.
	_torus(r, Vector3(0, 2.08, 0.02), 0.36, 0.46, Vector3(1.0, 0.30, 1.0), gold_dk, 0.25)
	_cone(r, Vector3(0, 2.16, 0.24), Vector3(0.14, 0.24, 0.14), gold_dk, Vector3.ZERO, 0.2)
	_spots(r, [Vector3(-0.25, 2.06, 0.28), Vector3(-0.10, 2.03, 0.37), Vector3(0.10, 2.03, 0.37), Vector3(0.25, 2.06, 0.28)], ivory, Vector3(0.055, 0.055, 0.045))
	_sphere(r, Vector3(0.02, 2.10, 0.30), Vector3(0.055, 0.055, 0.045), Color("#ffe9ef"), Vector3.ZERO, 0.4)
	_sphere(r, Vector3(-0.04, 2.04, 0.27), Vector3(0.025, 0.025, 0.02), Color("#ffffff"))
	# Tail tufts.
	_sphere(r, Vector3(0, 0.24, -0.88), Vector3(0.20, 0.12, 0.22), Color("#a58a6c"), Vector3(0.4, 0.0, 0.0))
	_sphere(r, Vector3(0, 0.48, -0.52), Vector3(0.28, 0.18, 0.20), Color("#9a7f63"), Vector3(0.4, 0.0, 0.0))

	return r


static func _build_seal() -> Node3D:
	var r := Node3D.new()
	r.name = "HeroModel"
	var body := Color("#93aec3")
	var back := Color("#7a98b0")
	var belly := Color("#eef5fa")
	var dark := Color("#1f2a38")
	var nose := Color("#18202b")
	var pink := Color("#ffb6c6")
	var spot := Color("#5d7c96")
	# Body: plump teardrop, pale belly, darker back.
	_sphere(r, Vector3(0, 0.74, 0), Vector3(1.06, 1.34, 0.98), body)
	_sphere(r, Vector3(0, 0.80, -0.14), Vector3(0.94, 1.08, 0.80), back)
	_sphere(r, Vector3(0, 0.66, 0.20), Vector3(0.78, 1.02, 0.70), belly)
	_sphere(r, Vector3(0, 0.48, 0.26), Vector3(0.54, 0.62, 0.50), belly)
	# Head with cheeks and shiny muzzle.
	_sphere(r, Vector3(0, 1.52, 0.10), Vector3(0.84, 0.78, 0.80), body)
	_sphere(r, Vector3(0, 1.42, 0.28), Vector3(0.64, 0.56, 0.60), belly)
	_cheeks(r, 1.42, 0.22, 0.36, Vector3(0.40, 0.32, 0.30), body)
	_sphere(r, Vector3(0, 1.36, 0.50), Vector3(0.32, 0.26, 0.30), belly)
	_sphere(r, Vector3(0, 1.40, 0.66), Vector3(0.17, 0.12, 0.13), nose)
	_sphere(r, Vector3(-0.05, 1.435, 0.71), Vector3(0.05, 0.035, 0.04), Color("#68788a"))
	_sphere(r, Vector3(-0.13, 1.36, 0.44), Vector3(0.12, 0.08, 0.10), pink)
	_sphere(r, Vector3(0.13, 1.36, 0.44), Vector3(0.12, 0.08, 0.10), pink)
	# Big glossy eyes on pale patches.
	_both_eyes(r, 1.58, 0.21, 0.42, 0.105, dark, Color("#f6fbff"))
	# Whiskers.
	for sx in [-1.0, 1.0]:
		for w in [-0.05, 0.05]:
			_cyl(r, Vector3(sx * 0.34, 1.34 + float(w), 0.46), Vector3(0.011, 0.011, 0.28), Color("#f4fbff"), Vector3(0.0, 0.0, sx * 0.75))
	# Small smile.
	_sphere(r, Vector3(0, 1.28, 0.56), Vector3(0.16, 0.045, 0.09), dark)
	# Flippers with pale underside and three little claws.
	for sx in [-1.0, 1.0]:
		var flip := _flipper_pivot(r, sx, Vector3(sx * 0.50, 1.04, 0.04))
		_sphere(flip, Vector3(sx * 0.06, -0.26, 0.0), Vector3(0.26, 0.76, 0.42), body, Vector3(0.0, 0.0, sx * 0.34))
		_sphere(flip, Vector3(sx * 0.10, -0.56, 0.06), Vector3(0.20, 0.34, 0.30), belly, Vector3(0.0, 0.0, sx * 0.34))
		for c in [-0.07, 0.0, 0.07]:
			_sphere(flip, Vector3(sx * 0.11 + float(c), -0.72, 0.16), Vector3(0.045, 0.06, 0.06), Color("#3d5368"))
		var leg := _leg_pivot(r, sx, Vector3(sx * 0.28, 0.40, 0.10))
		_sphere(leg, Vector3(0.0, -0.16, 0.0), Vector3(0.28, 0.40, 0.34), body)
		_sphere(leg, Vector3(0.0, -0.32, 0.10), Vector3(0.34, 0.16, 0.52), belly)
		_sphere(leg, Vector3(0.0, -0.30, 0.28), Vector3(0.20, 0.08, 0.22), Color("#d6e6f2"))
	# Tail: two flukes and a small stub.
	_sphere(r, Vector3(0, 0.26, -0.44), Vector3(0.36, 0.24, 0.44), body, Vector3(0.5, 0.0, 0.0))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.22, 0.22, -0.74), Vector3(0.34, 0.14, 0.44), back, Vector3(0.85, 0.0, sx * -0.35))
	# Spots on the back and sides.
	for sp in [Vector3(0.24, 1.02, 0.42), Vector3(-0.26, 0.88, 0.38), Vector3(0.18, 0.62, 0.40), Vector3(-0.14, 0.52, 0.38), Vector3(0.36, 1.28, 0.24), Vector3(-0.38, 1.16, 0.20), Vector3(0.42, 0.70, -0.24), Vector3(-0.42, 0.76, -0.26)]:
		_sphere(r, sp, Vector3(0.11, 0.11, 0.06), spot)
	# Forehead tuft.
	_sphere(r, Vector3(0, 1.88, 0.06), Vector3(0.16, 0.10, 0.16), body)
	_sphere(r, Vector3(-0.06, 1.91, 0.03), Vector3(0.08, 0.08, 0.08), back)
	# Pale blue collar with a pearl pendant.
	_torus(r, Vector3(0, 1.19, 0.04), 0.39, 0.53, Vector3(1.0, 0.48, 0.93), Color("#5fc4f2"))
	_torus(r, Vector3(0, 1.245, 0.04), 0.48, 0.535, Vector3(1.0, 0.24, 0.93), Color("#d6f4ff"))
	_gem_pendant(r, Vector3(0, 1.06, 0.555), Color("#eaffff"), Color("#ffffff"), 0.5, 0.11)
	# Brows, forehead fluff and extra whiskers.
	_brows(r, 1.76, 0.21, 0.38, Color("#5d7c96"), Vector3(0.18, 0.055, 0.08), 0.22)
	_sphere(r, Vector3(0, 1.94, 0.20), Vector3(0.22, 0.14, 0.18), body)
	_sphere(r, Vector3(-0.10, 1.93, 0.19), Vector3(0.12, 0.11, 0.12), back, Vector3(0.0, 0.0, 0.3))
	_sphere(r, Vector3(0.10, 1.93, 0.19), Vector3(0.12, 0.11, 0.12), body, Vector3(0.0, 0.0, -0.3))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.22, 1.33, 0.55), Vector3(0.14, 0.09, 0.08), Color("#f6fbff"))
		for w in [-0.09, 0.0, 0.09]:
			_cyl(r, Vector3(sx * 0.35, 1.33 + float(w), 0.47), Vector3(0.010, 0.010, 0.27), Color("#f4fbff"), Vector3(0.0, 0.0, sx * (0.75 + float(w) * 2.6)))
		_sphere(r, Vector3(sx * 0.32, 1.50, 0.34), Vector3(0.10, 0.07, 0.06), Color("#ffb6c6"))
	# Extra body spots, chest fluff and tail edge highlights.
	_spots(r, [Vector3(0.30, 1.36, 0.40), Vector3(-0.31, 1.30, 0.39), Vector3(0.42, 1.04, 0.33), Vector3(-0.44, 0.98, 0.31), Vector3(0.25, 1.74, 0.30), Vector3(-0.26, 1.72, 0.29)], spot, Vector3(0.085, 0.085, 0.045))
	_fur_ruff(r, 1.02, 0.46, 0.24, Color("#d8e8f4"), Vector3(0.19, 0.24, 0.13), 5, 0.34)
	_spots(r, [Vector3(0.14, 0.42, 0.44), Vector3(-0.15, 0.38, 0.42), Vector3(0.20, 0.76, 0.40), Vector3(-0.22, 0.64, 0.38)], Color("#cfe0ee"), Vector3(0.055, 0.05, 0.035))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.34, 0.20, -0.86), Vector3(0.14, 0.05, 0.18), belly, Vector3(0.85, 0.0, sx * -0.35))

	return r


static func _build_snow_leopard() -> Node3D:
	var r := Node3D.new()
	r.name = "HeroModel"
	var fur := Color("#eef4fa")
	var fur_dk := Color("#cfdcea")
	var white := Color("#ffffff")
	var spot := Color("#3c4b5e")
	var dark := Color("#151d29")
	var pink := Color("#ffb6c9")
	var nose := Color("#2a2f3a")
	# Body: long fluffy cat body, white belly, grey-blue back.
	_sphere(r, Vector3(0, 0.82, -0.04), Vector3(1.04, 1.18, 1.22), fur)
	_sphere(r, Vector3(0, 0.92, -0.12), Vector3(0.92, 0.98, 1.04), fur_dk)
	_sphere(r, Vector3(0, 0.72, 0.20), Vector3(0.76, 0.90, 0.80), white)
	_sphere(r, Vector3(0, 0.52, 0.28), Vector3(0.54, 0.56, 0.56), white)
	# Head with cheeks, muzzle and pink nose.
	_sphere(r, Vector3(0, 1.54, 0.34), Vector3(0.86, 0.78, 0.80), fur)
	_sphere(r, Vector3(0, 1.52, 0.44), Vector3(0.72, 0.64, 0.70), fur_dk)
	_cheeks(r, 1.44, 0.24, 0.58, Vector3(0.40, 0.34, 0.32), white)
	_sphere(r, Vector3(0, 1.44, 0.72), Vector3(0.30, 0.24, 0.28), white)
	_sphere(r, Vector3(0, 1.50, 0.86), Vector3(0.15, 0.11, 0.12), nose)
	_sphere(r, Vector3(-0.04, 1.53, 0.90), Vector3(0.045, 0.03, 0.035), Color("#6b7482"))
	_sphere(r, Vector3(0, 1.36, 0.78), Vector3(0.18, 0.045, 0.09), dark)
	_sphere(r, Vector3(0, 1.335, 0.82), Vector3(0.09, 0.045, 0.05), pink)
	_both_eyes(r, 1.62, 0.21, 0.58, 0.10, dark, white)
	# Round ears with pink inner ear and white tuft.
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.34, 1.94, 0.22), Vector3(0.28, 0.28, 0.20), fur_dk)
		_sphere(r, Vector3(sx * 0.34, 1.94, 0.30), Vector3(0.17, 0.17, 0.10), pink)
		_sphere(r, Vector3(sx * 0.34, 1.93, 0.34), Vector3(0.08, 0.08, 0.05), Color("#ffe3ea"))
		_cyl(r, Vector3(sx * 0.40, 1.56, 0.62), Vector3(0.012, 0.012, 0.28), Color("#f4f9ff"), Vector3(0.0, 0.0, sx * 1.15))
	# Flipper arms with big fluffy paws.
	for sx in [-1.0, 1.0]:
		var flip := _flipper_pivot(r, sx, Vector3(sx * 0.50, 1.02, 0.16))
		_sphere(flip, Vector3(sx * 0.06, -0.26, 0.0), Vector3(0.30, 0.72, 0.42), fur, Vector3(0.0, 0.0, sx * 0.26))
		_sphere(flip, Vector3(sx * 0.10, -0.54, 0.08), Vector3(0.26, 0.34, 0.34), fur_dk, Vector3(0.0, 0.0, sx * 0.26))
		_sphere(flip, Vector3(sx * 0.12, -0.68, 0.20), Vector3(0.26, 0.20, 0.30), white)
		for c in [-0.08, 0.0, 0.08]:
			_sphere(flip, Vector3(sx * 0.12 + float(c), -0.74, 0.34), Vector3(0.05, 0.05, 0.06), pink)
		var leg := _leg_pivot(r, sx, Vector3(sx * 0.32, 0.44, 0.10))
		_sphere(leg, Vector3(0.0, -0.18, 0.0), Vector3(0.32, 0.48, 0.42), fur)
		_sphere(leg, Vector3(0.0, -0.36, 0.14), Vector3(0.36, 0.16, 0.56), white)
		_sphere(leg, Vector3(0.0, -0.34, 0.30), Vector3(0.20, 0.08, 0.22), pink)
	# Long fluffy tail: three segments, darker rings and a white tip.
	_sphere(r, Vector3(0, 0.74, -0.70), Vector3(0.30, 0.30, 0.56), fur, Vector3(0.55, 0.0, 0.0))
	_sphere(r, Vector3(0, 0.62, -1.04), Vector3(0.28, 0.28, 0.46), fur_dk, Vector3(0.45, 0.0, 0.0))
	_sphere(r, Vector3(0, 0.60, -1.30), Vector3(0.34, 0.34, 0.40), fur, Vector3(0.30, 0.0, 0.0))
	_sphere(r, Vector3(0, 0.64, -1.46), Vector3(0.24, 0.24, 0.28), white, Vector3(0.30, 0.0, 0.0))
	# Spots all over the back, head and legs.
	for sp in [Vector3(0.30, 1.20, 0.62), Vector3(-0.32, 1.10, 0.58), Vector3(0.34, 0.78, 0.64), Vector3(-0.28, 0.68, 0.62), Vector3(0.0, 1.42, 0.72), Vector3(0.40, 1.62, 0.50), Vector3(-0.40, 1.62, 0.50), Vector3(0.50, 0.96, -0.40), Vector3(-0.50, 1.00, -0.44), Vector3(0.34, 0.50, -0.50), Vector3(-0.34, 0.54, -0.50), Vector3(0.0, 1.02, -0.66), Vector3(0.16, 0.80, -0.78), Vector3(-0.16, 0.86, -0.80), Vector3(0.42, 1.36, 0.30), Vector3(-0.42, 1.32, 0.30)]:
		_sphere(r, sp, Vector3(0.12, 0.12, 0.06), spot)
	# Top fur tuft.
	_sphere(r, Vector3(0, 1.98, 0.20), Vector3(0.16, 0.10, 0.16), fur)
	_sphere(r, Vector3(-0.07, 2.01, 0.17), Vector3(0.08, 0.07, 0.08), fur_dk)
	# White ear tufts, whisker pads and three whiskers per side.
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.34, 2.05, 0.24), Vector3(0.10, 0.18, 0.08), white, Vector3(0.0, 0.0, sx * -0.2))
		_sphere(r, Vector3(sx * 0.20, 1.41, 0.80), Vector3(0.13, 0.09, 0.08), white)
		for w in [-0.07, 0.0, 0.07]:
			_cyl(r, Vector3(sx * 0.38, 1.42 + float(w), 0.62), Vector3(0.011, 0.011, 0.27), Color("#f4f9ff"), Vector3(0.0, 0.0, sx * (1.1 + float(w) * 2.5)))
	_brows(r, 1.80, 0.21, 0.50, spot, Vector3(0.15, 0.055, 0.08), 0.24)
	# Forehead tuft, chest ruff and extra rosettes.
	_sphere(r, Vector3(0, 1.99, 0.26), Vector3(0.24, 0.16, 0.20), fur)
	for tx in [-0.10, 0.0, 0.10]:
		_sphere(r, Vector3(float(tx), 2.02 - absf(float(tx)) * 0.25, 0.24), Vector3(0.13, 0.14, 0.13), fur_dk if float(tx) == 0.0 else fur, Vector3(0.0, 0.0, -float(tx) * 1.6))
	_fur_ruff(r, 1.08, 0.48, 0.27, white, Vector3(0.21, 0.27, 0.15), 5, 0.40)
	_fur_ruff(r, 0.90, 0.54, 0.19, fur, Vector3(0.16, 0.21, 0.12), 4, 0.28)
	_spots(r, [Vector3(0.28, 1.58, 0.68), Vector3(-0.29, 1.56, 0.66), Vector3(0.44, 1.16, 0.34), Vector3(-0.44, 1.12, 0.34), Vector3(0.46, 0.84, 0.18), Vector3(-0.46, 0.88, 0.18), Vector3(0.32, 1.86, 0.28), Vector3(-0.32, 1.84, 0.28), Vector3(0.24, 0.52, -0.86), Vector3(-0.24, 0.56, -0.86), Vector3(0.16, 0.88, 0.74), Vector3(-0.16, 0.84, 0.74)], spot, Vector3(0.105, 0.10, 0.05))
	# Fuzzy white tail tip and more spots on the tail.
	_spots(r, [Vector3(0.0, 0.68, -0.94), Vector3(0.12, 0.72, -1.14), Vector3(-0.12, 0.70, -1.14), Vector3(0.0, 0.70, -1.42)], fur_dk, Vector3(0.24, 0.12, 0.20))
	_sphere(r, Vector3(0, 0.72, -1.54), Vector3(0.20, 0.20, 0.24), white)

	return r


static func _build_owl() -> Node3D:
	var r := Node3D.new()
	r.name = "HeroModel"
	var body := Color("#f4f8fc")
	var shade := Color("#c9daeb")
	var white := Color("#ffffff")
	var gold := Color("#ffd166")
	var gold_dk := Color("#e0a93a")
	var beak := Color("#ff9a3c")
	var beak_dk := Color("#d9731c")
	var dark := Color("#141b26")
	var pink := Color("#ffb6c6")
	# Body: egg shape with pale belly and wing-shadow back.
	_sphere(r, Vector3(0, 0.84, 0), Vector3(1.08, 1.44, 0.98), body)
	_sphere(r, Vector3(0, 0.90, -0.14), Vector3(0.92, 1.14, 0.78), shade)
	_sphere(r, Vector3(0, 0.76, 0.22), Vector3(0.76, 1.02, 0.68), white)
	_sphere(r, Vector3(0, 0.50, 0.28), Vector3(0.56, 0.58, 0.52), white)
	# Belly feather rows.
	for i in 3:
		for sx in [-1.0, 0.0, 1.0]:
			_sphere(r, Vector3(float(sx) * 0.16, 0.56 + float(i) * 0.18, 0.44 + float(i) * -0.04), Vector3(0.16, 0.10, 0.08), Color("#dbe8f4"))
	# Head and facial disc.
	_sphere(r, Vector3(0, 1.56, 0.10), Vector3(0.94, 0.84, 0.84), body)
	_sphere(r, Vector3(0, 1.56, 0.20), Vector3(0.86, 0.74, 0.74), white)
	# Ear tufts.
	for sx in [-1.0, 1.0]:
		_cone(r, Vector3(sx * 0.32, 2.04, 0.04), Vector3(0.26, 0.36, 0.24), shade, Vector3(0.0, 0.0, sx * -0.25))
		_cone(r, Vector3(sx * 0.36, 2.10, 0.06), Vector3(0.14, 0.22, 0.14), body, Vector3(0.0, 0.0, sx * -0.35))
	# Big golden eye rings with dark pupils and highlights.
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.21, 1.62, 0.44), Vector3(0.40, 0.40, 0.20), gold, Vector3.ZERO, 0.12)
		_sphere(r, Vector3(sx * 0.21, 1.62, 0.50), Vector3(0.30, 0.30, 0.16), gold_dk)
		_sphere(r, Vector3(sx * 0.21, 1.62, 0.55), Vector3(0.19, 0.19, 0.12), dark)
		_sphere(r, Vector3(sx * 0.21 - 0.06, 1.66, 0.63), Vector3(0.07, 0.07, 0.05), white, Vector3.ZERO, 0.25)
		_sphere(r, Vector3(sx * 0.21 + 0.05, 1.57, 0.61), Vector3(0.028, 0.028, 0.02), white)
	# Eyebrow ridge.
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.21, 1.82, 0.36), Vector3(0.36, 0.10, 0.16), body, Vector3(0.0, 0.0, sx * -0.30))
	# Beak: upper and lower parts with a small shine.
	_cone(r, Vector3(0, 1.48, 0.58), Vector3(0.24, 0.34, 0.22), beak_dk, Vector3(PI * 0.5, 0.0, 0.0))
	_cone(r, Vector3(0, 1.50, 0.62), Vector3(0.18, 0.26, 0.18), beak, Vector3(PI * 0.5, 0.0, 0.0))
	_sphere(r, Vector3(-0.04, 1.54, 0.72), Vector3(0.05, 0.04, 0.08), Color("#ffc46b"))
	# Wings (two-part flippers) with feather tips.
	for sx in [-1.0, 1.0]:
		var flip := _flipper_pivot(r, sx, Vector3(sx * 0.52, 1.06, 0.02))
		_sphere(flip, Vector3(sx * 0.05, -0.30, 0.0), Vector3(0.26, 0.82, 0.46), body, Vector3(0.0, 0.0, sx * 0.24))
		_sphere(flip, Vector3(sx * 0.10, -0.64, 0.04), Vector3(0.20, 0.44, 0.36), shade, Vector3(0.0, 0.0, sx * 0.24))
		for f in 3:
			_sphere(flip, Vector3(sx * 0.12, -0.80 - float(f) * 0.08, 0.12 + float(f) * -0.04), Vector3(0.12, 0.22, 0.14), Color("#dfeaf5"), Vector3(0.0, 0.0, sx * 0.30))
	# Talons as leg pivots, three toes each.
	for sx in [-1.0, 1.0]:
		var leg := _leg_pivot(r, sx, Vector3(sx * 0.24, 0.38, 0.14))
		_cyl(leg, Vector3(0.0, -0.14, 0.0), Vector3(0.10, 0.18, 0.10), gold_dk)
		_sphere(leg, Vector3(0.0, -0.32, 0.10), Vector3(0.26, 0.12, 0.34), beak)
		for t in [-0.09, 0.0, 0.09]:
			_sphere(leg, Vector3(float(t), -0.32, 0.28), Vector3(0.09, 0.09, 0.18), gold)
	# Tail fan: four feathers.
	for i in 4:
		var a := (float(i) - 1.5) * 0.36
		_sphere(r, Vector3(sin(a) * 0.30, 0.44, -0.48 - cos(a) * 0.18), Vector3(0.20, 0.42, 0.26), shade, Vector3(0.55, 0.0, -a * 0.7))
		_sphere(r, Vector3(sin(a) * 0.30, 0.38, -0.56 - cos(a) * 0.20), Vector3(0.12, 0.26, 0.16), white, Vector3(0.55, 0.0, -a * 0.7))
	# Top head tuft.
	_sphere(r, Vector3(0, 2.00, 0.02), Vector3(0.18, 0.10, 0.18), shade)
	_sphere(r, Vector3(0.07, 2.03, 0.0), Vector3(0.09, 0.08, 0.09), pink)
	# Layered facial disc scallops around the eyes and gold forehead dots.
	for i in 12:
		var fa := TAU * float(i) / 12.0
		_sphere(r, Vector3(cos(fa) * 0.40, 1.57 + sin(fa) * 0.35, 0.47 - absf(cos(fa)) * 0.07), Vector3(0.115, 0.115, 0.075), Color("#e1edf8") if i % 2 == 0 else Color("#ffffff"))
	_spots(r, [Vector3(-0.10, 1.93, 0.26), Vector3(0.0, 1.96, 0.27), Vector3(0.10, 1.93, 0.26)], gold, Vector3(0.065, 0.065, 0.045))
	# Fuller chest ruff with pale feather tips and gold speckles.
	_fur_ruff(r, 1.22, 0.43, 0.25, white, Vector3(0.19, 0.25, 0.13), 5, 0.38)
	_fur_ruff(r, 1.40, 0.40, 0.18, Color("#eef6fd"), Vector3(0.15, 0.20, 0.11), 4, 0.30)
	_spots(r, [Vector3(0.14, 0.92, 0.46), Vector3(-0.15, 1.04, 0.44), Vector3(0.17, 1.22, 0.41), Vector3(-0.12, 1.34, 0.42)], gold, Vector3(0.055, 0.075, 0.045))
	# Collar with a little gold moon pendant.
	_torus(r, Vector3(0, 1.15, 0.06), 0.43, 0.56, Vector3(1.0, 0.42, 0.92), Color("#5fb4e8"))
	_torus(r, Vector3(0, 1.20, 0.06), 0.51, 0.565, Vector3(1.0, 0.22, 0.92), Color("#d6f4ff"))
	_gem_pendant(r, Vector3(0, 1.03, 0.56), Color("#ffe08a"), Color("#fff7d6"), 0.45, 0.095)
	# Extra tail feathers with dark spots and wing shoulder patches.
	for i in 2:
		var extra_a := (float(i) - 0.5) * 0.26
		_sphere(r, Vector3(sin(extra_a) * 0.22, 0.46, -0.66 - cos(extra_a) * 0.12), Vector3(0.16, 0.34, 0.20), gold_dk, Vector3(0.62, 0.0, -extra_a * 0.7))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.43, 1.24, 0.25), Vector3(0.20, 0.16, 0.10), Color("#dbe8f4"))

	return r


static func _build_hare() -> Node3D:
	var r := Node3D.new()
	r.name = "HeroModel"
	var fur := Color("#f6f9fd")
	var fur_dk := Color("#d7e4f0")
	var white := Color("#ffffff")
	var pink := Color("#ffb8c8")
	var pink_lt := Color("#ffe0e7")
	var dark := Color("#141b26")
	var nose := Color("#ff7f9f")
	# Body with fluffy chest and pale belly.
	_sphere(r, Vector3(0, 0.74, 0), Vector3(0.92, 1.10, 0.96), fur)
	_sphere(r, Vector3(0, 0.82, -0.12), Vector3(0.82, 0.90, 0.80), fur_dk)
	_sphere(r, Vector3(0, 0.66, 0.18), Vector3(0.64, 0.84, 0.68), white)
	_sphere(r, Vector3(0, 0.46, 0.24), Vector3(0.48, 0.52, 0.50), white)
	# Head with big cheeks.
	_sphere(r, Vector3(0, 1.46, 0.22), Vector3(0.78, 0.72, 0.76), fur)
	_sphere(r, Vector3(0, 1.42, 0.30), Vector3(0.66, 0.60, 0.64), fur_dk)
	_cheeks(r, 1.38, 0.24, 0.42, Vector3(0.38, 0.32, 0.30), white)
	_sphere(r, Vector3(0, 1.36, 0.58), Vector3(0.26, 0.20, 0.24), white)
	_sphere(r, Vector3(0, 1.42, 0.68), Vector3(0.12, 0.09, 0.10), nose)
	_sphere(r, Vector3(0, 1.445, 0.72), Vector3(0.04, 0.03, 0.03), Color("#ffd3de"))
	# Buck teeth and smile.
	_sphere(r, Vector3(0, 1.30, 0.64), Vector3(0.14, 0.04, 0.08), dark)
	_sphere(r, Vector3(-0.035, 1.265, 0.66), Vector3(0.055, 0.08, 0.04), white)
	_sphere(r, Vector3(0.035, 1.265, 0.66), Vector3(0.055, 0.08, 0.04), white)
	_sphere(r, Vector3(-0.13, 1.36, 0.46), Vector3(0.11, 0.075, 0.09), pink)
	_sphere(r, Vector3(0.13, 1.36, 0.46), Vector3(0.11, 0.075, 0.09), pink)
	_both_eyes(r, 1.53, 0.21, 0.48, 0.10, dark, white)
	# Long upright ears: outer, inner pink, inner light line, base fluff.
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.20, 1.92, 0.10), Vector3(0.22, 0.86, 0.16), fur, Vector3(0.10, 0.0, sx * -0.12))
		_sphere(r, Vector3(sx * 0.20, 1.92, 0.17), Vector3(0.13, 0.68, 0.10), pink, Vector3(0.10, 0.0, sx * -0.12))
		_sphere(r, Vector3(sx * 0.20, 1.90, 0.21), Vector3(0.05, 0.50, 0.06), pink_lt, Vector3(0.10, 0.0, sx * -0.12))
		_sphere(r, Vector3(sx * 0.29, 1.62, 0.08), Vector3(0.11, 0.16, 0.10), white, Vector3(0.0, 0.0, sx * -0.25))
		for w in [-0.04, 0.04]:
			_cyl(r, Vector3(sx * 0.34, 1.34 + float(w), 0.46), Vector3(0.011, 0.011, 0.26), Color("#f4fbff"), Vector3(0.0, 0.0, sx * (1.15 + float(w) * 3.0)))
	# Arm flippers: two parts with tiny paws.
	for sx in [-1.0, 1.0]:
		var flip := _flipper_pivot(r, sx, Vector3(sx * 0.44, 1.00, 0.12))
		_sphere(flip, Vector3(sx * 0.05, -0.24, 0.0), Vector3(0.24, 0.62, 0.36), fur, Vector3(0.0, 0.0, sx * 0.28))
		_sphere(flip, Vector3(sx * 0.08, -0.48, 0.06), Vector3(0.20, 0.30, 0.28), fur_dk, Vector3(0.0, 0.0, sx * 0.28))
		_sphere(flip, Vector3(sx * 0.10, -0.60, 0.16), Vector3(0.18, 0.16, 0.22), white)
		_sphere(flip, Vector3(sx * 0.10, -0.64, 0.26), Vector3(0.07, 0.07, 0.07), pink)
		# Big hind legs with long feet.
		var leg := _leg_pivot(r, sx, Vector3(sx * 0.30, 0.42, 0.10))
		_sphere(leg, Vector3(0.0, -0.12, 0.0), Vector3(0.32, 0.44, 0.40), fur)
		_sphere(leg, Vector3(0.0, -0.32, 0.18), Vector3(0.32, 0.16, 0.68), white)
		_sphere(leg, Vector3(0.0, -0.30, 0.44), Vector3(0.20, 0.08, 0.18), pink)
		for t in [-0.10, 0.0, 0.10]:
			_sphere(leg, Vector3(float(t), -0.32, 0.52), Vector3(0.06, 0.05, 0.07), pink_lt)
	# Round cotton tail with fluff.
	_sphere(r, Vector3(0, 0.52, -0.50), Vector3(0.38, 0.36, 0.36), white)
	_sphere(r, Vector3(0, 0.62, -0.62), Vector3(0.20, 0.18, 0.18), fur)
	_sphere(r, Vector3(0.14, 0.46, -0.58), Vector3(0.14, 0.12, 0.12), fur_dk)
	# Blue bow tie with a tiny snow bead.
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.12, 1.13, 0.38), Vector3(0.17, 0.12, 0.08), Color("#7fd8ff"), Vector3(0.0, 0.0, sx * 0.28))
	_sphere(r, Vector3(0, 1.13, 0.44), Vector3(0.095, 0.095, 0.08), Color("#4fb2e8"))
	_sphere(r, Vector3(0, 1.15, 0.485), Vector3(0.045, 0.045, 0.03), Color("#eaffff"), Vector3.ZERO, 0.5)
	# Forehead tuft, brows, cheek fluff, ear tips and extra whiskers.
	_sphere(r, Vector3(0, 1.80, 0.26), Vector3(0.24, 0.16, 0.20), fur)
	for tx in [-0.09, 0.0, 0.09]:
		_sphere(r, Vector3(float(tx), 1.83 - absf(float(tx)) * 0.2, 0.25), Vector3(0.12, 0.13, 0.12), fur_dk if float(tx) == 0.0 else fur, Vector3(0.0, 0.0, -float(tx) * 1.7))
	_brows(r, 1.67, 0.21, 0.42, fur_dk, Vector3(0.16, 0.05, 0.075), 0.22)
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.33, 1.31, 0.35), Vector3(0.14, 0.12, 0.11), white)
		_sphere(r, Vector3(sx * 0.20, 2.35, 0.10), Vector3(0.11, 0.12, 0.08), fur, Vector3(0.10, 0.0, sx * -0.12))
		_sphere(r, Vector3(sx * 0.20, 2.25, 0.16), Vector3(0.06, 0.13, 0.06), pink_lt, Vector3(0.10, 0.0, sx * -0.12))
		for w in [-0.07, 0.0, 0.07]:
			_cyl(r, Vector3(sx * 0.35, 1.33 + float(w), 0.46), Vector3(0.010, 0.010, 0.25), Color("#f4fbff"), Vector3(0.0, 0.0, sx * (1.15 + float(w) * 2.6)))
	# Fluffy chest ruff and tail tufts.
	_fur_ruff(r, 1.04, 0.44, 0.25, white, Vector3(0.19, 0.25, 0.13), 5, 0.38)
	_fur_ruff(r, 0.86, 0.49, 0.17, fur, Vector3(0.15, 0.20, 0.11), 4, 0.26)
	_sphere(r, Vector3(0, 0.66, -0.56), Vector3(0.20, 0.17, 0.17), white)
	_sphere(r, Vector3(-0.16, 0.44, -0.54), Vector3(0.14, 0.12, 0.12), fur)
	_sphere(r, Vector3(0.16, 0.42, -0.54), Vector3(0.14, 0.12, 0.12), fur_dk)

	return r


static func _build_arctic_fox() -> Node3D:
	var r := Node3D.new()
	r.name = "HeroModel"
	var fur := Color("#f7fafd")
	var fur_dk := Color("#d8e6f2")
	var white := Color("#ffffff")
	var orange := Color("#ff9a4d")
	var orange_lt := Color("#ffc28a")
	var dark := Color("#2a303c")
	var nose := Color("#1c212b")
	var pink := Color("#ffb6c6")
	# Body: sleek with fluffy chest and grey-blue back.
	_sphere(r, Vector3(0, 0.80, 0), Vector3(0.90, 1.08, 1.00), fur)
	_sphere(r, Vector3(0, 0.90, -0.12), Vector3(0.80, 0.90, 0.84), fur_dk)
	_sphere(r, Vector3(0, 0.70, 0.20), Vector3(0.62, 0.80, 0.66), white)
	_sphere(r, Vector3(0, 0.46, 0.26), Vector3(0.44, 0.46, 0.46), white)
	# Head with fluffy cheeks and pointed snout.
	_sphere(r, Vector3(0, 1.50, 0.30), Vector3(0.76, 0.68, 0.72), fur)
	_cheeks(r, 1.42, 0.26, 0.42, Vector3(0.36, 0.30, 0.30), fur)
	_sphere(r, Vector3(-0.36, 1.38, 0.34), Vector3(0.18, 0.18, 0.20), fur_dk)
	_sphere(r, Vector3(0.36, 1.38, 0.34), Vector3(0.18, 0.18, 0.20), fur_dk)
	_sphere(r, Vector3(0, 1.38, 0.64), Vector3(0.28, 0.22, 0.40), white)
	_cone(r, Vector3(0, 1.36, 0.80), Vector3(0.20, 0.24, 0.20), white, Vector3(PI * 0.5, 0.0, 0.0))
	_sphere(r, Vector3(0, 1.40, 0.96), Vector3(0.12, 0.09, 0.10), nose)
	_sphere(r, Vector3(-0.035, 1.425, 1.00), Vector3(0.04, 0.03, 0.03), Color("#6b7482"))
	_sphere(r, Vector3(0, 1.30, 0.82), Vector3(0.14, 0.035, 0.09), dark)
	_sphere(r, Vector3(0, 1.34, 0.66), Vector3(0.12, 0.06, 0.08), orange_lt)
	_both_eyes(r, 1.57, 0.20, 0.52, 0.10, dark, white)
	# Big pointed ears with orange-pink inner and dark tips.
	for sx in [-1.0, 1.0]:
		_cone(r, Vector3(sx * 0.28, 1.94, 0.16), Vector3(0.30, 0.54, 0.24), fur_dk, Vector3(0.05, 0.0, sx * -0.18))
		_cone(r, Vector3(sx * 0.28, 1.92, 0.22), Vector3(0.18, 0.40, 0.14), pink, Vector3(0.05, 0.0, sx * -0.18))
		_sphere(r, Vector3(sx * 0.30, 2.16, 0.14), Vector3(0.07, 0.09, 0.07), dark)
		for w in [-0.04, 0.04]:
			_cyl(r, Vector3(sx * 0.28, 1.32 + float(w), 0.62), Vector3(0.010, 0.010, 0.24), Color("#f4fbff"), Vector3(0.0, 0.0, sx * (1.0 + float(w) * 3.0)))
	# Arm flippers with dark socks and white paws.
	for sx in [-1.0, 1.0]:
		var flip := _flipper_pivot(r, sx, Vector3(sx * 0.44, 1.02, 0.10))
		_sphere(flip, Vector3(sx * 0.05, -0.26, 0.0), Vector3(0.24, 0.64, 0.36), fur, Vector3(0.0, 0.0, sx * 0.26))
		_sphere(flip, Vector3(sx * 0.09, -0.50, 0.06), Vector3(0.20, 0.30, 0.28), fur_dk, Vector3(0.0, 0.0, sx * 0.26))
		_sphere(flip, Vector3(sx * 0.11, -0.64, 0.16), Vector3(0.20, 0.16, 0.24), white)
		for c in [-0.06, 0.06]:
			_sphere(flip, Vector3(sx * 0.11 + float(c), -0.68, 0.28), Vector3(0.045, 0.05, 0.06), dark)
		# Legs: dark "socks" and white paws.
		var leg := _leg_pivot(r, sx, Vector3(sx * 0.28, 0.42, 0.10))
		_sphere(leg, Vector3(0.0, -0.16, 0.0), Vector3(0.28, 0.44, 0.36), fur)
		_sphere(leg, Vector3(0.0, -0.28, 0.04), Vector3(0.26, 0.24, 0.30), dark)
		_sphere(leg, Vector3(0.0, -0.36, 0.18), Vector3(0.32, 0.15, 0.52), white)
		_sphere(leg, Vector3(0.0, -0.34, 0.34), Vector3(0.18, 0.07, 0.18), fur_dk)
	# Big fluffy tail: three segments with an orange tip.
	_sphere(r, Vector3(0, 0.74, -0.68), Vector3(0.34, 0.34, 0.56), fur_dk, Vector3(0.55, 0.0, 0.0))
	_sphere(r, Vector3(0, 0.86, -1.04), Vector3(0.40, 0.40, 0.52), fur, Vector3(0.50, 0.0, 0.0))
	_sphere(r, Vector3(0, 1.04, -1.38), Vector3(0.38, 0.38, 0.46), fur, Vector3(0.42, 0.0, 0.0))
	_sphere(r, Vector3(0, 1.20, -1.62), Vector3(0.30, 0.30, 0.38), orange, Vector3(0.35, 0.0, 0.0))
	_sphere(r, Vector3(0, 1.30, -1.76), Vector3(0.20, 0.20, 0.26), orange_lt, Vector3(0.35, 0.0, 0.0))
	# Top head tuft.
	_sphere(r, Vector3(0, 1.84, 0.30), Vector3(0.16, 0.10, 0.16), fur)
	_sphere(r, Vector3(-0.07, 1.87, 0.27), Vector3(0.08, 0.07, 0.08), fur_dk)
	# Dark collar with a glowing ember pendant.
	_torus(r, Vector3(0, 1.17, 0.04), 0.30, 0.42, Vector3(1.0, 0.46, 0.95), Color("#3a4252"))
	_torus(r, Vector3(0, 1.22, 0.04), 0.375, 0.425, Vector3(1.0, 0.24, 0.95), Color("#7f8ca3"))
	_gem_pendant(r, Vector3(0, 1.04, 0.52), Color("#ffb35c"), Color("#fff1cf"), 0.55, 0.11)
	# Fluffy brows, forehead tufts, inner-ear fluff and extra whiskers.
	_brows(r, 1.74, 0.20, 0.43, fur_dk, Vector3(0.16, 0.055, 0.08), 0.22)
	_sphere(r, Vector3(0, 1.84, 0.30), Vector3(0.22, 0.15, 0.18), fur)
	_sphere(r, Vector3(-0.10, 1.86, 0.27), Vector3(0.12, 0.12, 0.12), orange_lt, Vector3(0.0, 0.0, 0.3))
	_sphere(r, Vector3(0.10, 1.86, 0.27), Vector3(0.12, 0.12, 0.12), fur, Vector3(0.0, 0.0, -0.3))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.28, 1.79, 0.22), Vector3(0.10, 0.13, 0.07), white, Vector3(0.05, 0.0, sx * -0.18))
		_sphere(r, Vector3(sx * 0.40, 1.34, 0.34), Vector3(0.17, 0.15, 0.14), white)
		_sphere(r, Vector3(sx * 0.43, 1.24, 0.27), Vector3(0.13, 0.12, 0.11), fur_dk)
		_sphere(r, Vector3(sx * 0.20, 1.70, 0.50), Vector3(0.10, 0.04, 0.06), orange_lt)
		for w in [-0.07, 0.0, 0.07]:
			_cyl(r, Vector3(sx * 0.30, 1.31 + float(w), 0.64), Vector3(0.010, 0.010, 0.24), Color("#f4fbff"), Vector3(0.0, 0.0, sx * (1.0 + float(w) * 2.6)))
	# Chest ruff, warm orange patches and a fuller tail.
	_fur_ruff(r, 1.04, 0.45, 0.23, white, Vector3(0.19, 0.25, 0.13), 5, 0.38)
	_fur_ruff(r, 0.86, 0.50, 0.15, orange_lt, Vector3(0.13, 0.18, 0.10), 4, 0.26)
	_spots(r, [Vector3(0.36, 1.16, 0.28), Vector3(-0.36, 1.14, 0.28), Vector3(0.42, 0.88, 0.20), Vector3(-0.42, 0.90, 0.20)], orange_lt, Vector3(0.14, 0.10, 0.06))
	_sphere(r, Vector3(0, 0.84, -0.88), Vector3(0.30, 0.30, 0.34), fur, Vector3(0.5, 0.0, 0.0))
	_sphere(r, Vector3(-0.18, 0.96, -1.14), Vector3(0.18, 0.20, 0.22), fur_dk, Vector3(0.48, 0.0, 0.0))
	_sphere(r, Vector3(0.18, 0.96, -1.14), Vector3(0.18, 0.20, 0.22), fur, Vector3(0.48, 0.0, 0.0))
	_sphere(r, Vector3(0, 1.34, -1.84), Vector3(0.18, 0.18, 0.24), white, Vector3(0.35, 0.0, 0.0))

	return r


static func _build_beluga() -> Node3D:
	var r := Node3D.new()
	r.name = "HeroModel"
	var body := Color("#dff3ff")
	var shade := Color("#9ed6f3")
	var belly := Color("#ffffff")
	var dark := Color("#101a26")
	var blue := Color("#5fb4e6")
	var pink := Color("#ffb6c6")
	var ice := Color("#c9f2ff")
	# Body: smooth whale body with pale belly and blue back.
	_sphere(r, Vector3(0, 0.90, 0), Vector3(1.04, 1.56, 1.02), body)
	_sphere(r, Vector3(0, 1.02, -0.12), Vector3(0.94, 1.24, 0.86), shade)
	_sphere(r, Vector3(0, 0.76, 0.22), Vector3(0.76, 1.04, 0.72), belly)
	_sphere(r, Vector3(0, 0.48, 0.26), Vector3(0.54, 0.56, 0.52), belly)
	# Head: round melon with cheeks and a big friendly smile.
	_sphere(r, Vector3(0, 1.72, 0.12), Vector3(0.88, 0.76, 0.82), body)
	_sphere(r, Vector3(0, 1.92, 0.04), Vector3(0.62, 0.42, 0.58), shade)
	_sphere(r, Vector3(0, 1.80, 0.36), Vector3(0.64, 0.42, 0.50), body)
	_cheeks(r, 1.62, 0.24, 0.40, Vector3(0.40, 0.32, 0.30), body)
	_sphere(r, Vector3(0, 1.56, 0.48), Vector3(0.48, 0.26, 0.34), belly)
	_sphere(r, Vector3(0, 1.50, 0.58), Vector3(0.30, 0.07, 0.12), dark)
	_sphere(r, Vector3(0, 1.47, 0.61), Vector3(0.18, 0.05, 0.08), pink)
	_both_eyes(r, 1.74, 0.24, 0.46, 0.105, dark, Color("#ffffff"))
	# Blush cheeks and freckles.
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.34, 1.56, 0.34), Vector3(0.13, 0.08, 0.10), pink)
		for f in [-0.03, 0.03]:
			_sphere(r, Vector3(sx * 0.30 + float(f), 1.64, 0.44), Vector3(0.025, 0.025, 0.02), blue)
	# Blowhole with a tiny frozen spout.
	_sphere(r, Vector3(0, 2.16, 0.0), Vector3(0.13, 0.06, 0.13), shade)
	_sphere(r, Vector3(0, 2.26, 0.0), Vector3(0.08, 0.16, 0.08), ice, Vector3(0.0, 0.0, 0.0), 0.5)
	_sphere(r, Vector3(0.07, 2.36, 0.02), Vector3(0.05, 0.10, 0.05), ice, Vector3.ZERO, 0.5)
	_sphere(r, Vector3(-0.06, 2.34, -0.02), Vector3(0.045, 0.09, 0.045), ice, Vector3.ZERO, 0.5)
	# Side flippers: two-part flippers with white edge.
	for sx in [-1.0, 1.0]:
		var flip := _flipper_pivot(r, sx, Vector3(sx * 0.52, 1.04, 0.06))
		_sphere(flip, Vector3(sx * 0.10, -0.26, 0.0), Vector3(0.26, 0.66, 0.40), body, Vector3(0.0, 0.0, sx * 0.55))
		_sphere(flip, Vector3(sx * 0.20, -0.52, 0.04), Vector3(0.20, 0.30, 0.30), belly, Vector3(0.0, 0.0, sx * 0.55))
	# Leg-like lower flippers so the run animation reads well.
	for sx in [-1.0, 1.0]:
		var leg := _leg_pivot(r, sx, Vector3(sx * 0.30, 0.42, 0.08))
		_sphere(leg, Vector3(0.0, -0.22, 0.06), Vector3(0.24, 0.34, 0.38), belly)
		_sphere(leg, Vector3(0.0, -0.32, 0.20), Vector3(0.20, 0.10, 0.26), shade)
	# Tail stock and flukes.
	_sphere(r, Vector3(0, 0.42, -0.60), Vector3(0.44, 0.50, 0.56), body, Vector3(0.30, 0.0, 0.0))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.30, 0.36, -1.00), Vector3(0.44, 0.14, 0.56), body, Vector3(0.20, 0.0, sx * 0.45))
		_sphere(r, Vector3(sx * 0.34, 0.34, -1.12), Vector3(0.28, 0.08, 0.36), belly, Vector3(0.20, 0.0, sx * 0.45))
	# Belly grooves and back highlight.
	for i in 3:
		_sphere(r, Vector3(0, 0.52 + float(i) * 0.16, 0.46 - float(i) * 0.03), Vector3(0.34 - float(i) * 0.06, 0.035, 0.10), shade)
	_sphere(r, Vector3(0, 1.30, -0.36), Vector3(0.50, 0.50, 0.22), Color("#d6eefc"), Vector3(0.3, 0.0, 0.0))
	# Blue pearl collar with an ice pendant.
	_torus(r, Vector3(0, 1.33, 0.04), 0.41, 0.56, Vector3(1.0, 0.40, 0.93), Color("#5fc4f2"))
	_torus(r, Vector3(0, 1.38, 0.04), 0.50, 0.565, Vector3(1.0, 0.22, 0.93), Color("#eaffff"), 0.18)
	_gem_pendant(r, Vector3(0, 1.23, 0.555), Color("#9fe8ff"), Color("#ffffff"), 0.5, 0.10)
	# Soft brows, melon shine and smile dimples.
	_brows(r, 1.92, 0.24, 0.36, shade, Vector3(0.15, 0.05, 0.07), 0.22)
	_sphere(r, Vector3(0, 1.99, 0.30), Vector3(0.24, 0.11, 0.11), Color("#f2fbff"), Vector3.ZERO, 0.0, 0.3)
	_sphere(r, Vector3(-0.08, 2.01, 0.33), Vector3(0.08, 0.05, 0.05), Color("#ffffff"))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.15, 1.53, 0.58), Vector3(0.045, 0.04, 0.035), dark)
		_sphere(r, Vector3(sx * 0.30, 1.98, 0.22), Vector3(0.09, 0.06, 0.05), Color("#bfe6fb"))
		_sphere(r, Vector3(sx * 0.42, 1.06, 0.16), Vector3(0.14, 0.10, 0.06), shade)
		_sphere(r, Vector3(sx * 0.34, 0.70, 0.32), Vector3(0.10, 0.07, 0.05), blue)
	# More belly grooves, back bumps and fluke notches.
	for i in 2:
		_sphere(r, Vector3(0, 1.00 + float(i) * 0.12, 0.38 - float(i) * 0.04), Vector3(0.22 - float(i) * 0.04, 0.03, 0.08), shade)
	_spots(r, [Vector3(0, 1.44, -0.42), Vector3(0, 1.28, -0.46), Vector3(0, 1.10, -0.48)], Color("#b9e2f8"), Vector3(0.18, 0.12, 0.12))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.46, 0.34, -1.18), Vector3(0.12, 0.05, 0.16), shade, Vector3(0.20, 0.0, sx * 0.45))
	# Extra spout droplets and sparkles.
	_sphere(r, Vector3(0.11, 2.42, 0.03), Vector3(0.04, 0.075, 0.04), ice, Vector3.ZERO, 0.5)
	_sphere(r, Vector3(-0.11, 2.40, -0.03), Vector3(0.035, 0.07, 0.035), ice, Vector3.ZERO, 0.5)
	_sphere(r, Vector3(0, 2.50, 0.0), Vector3(0.05, 0.05, 0.05), Color("#ffffff"), Vector3.ZERO, 0.6)
	_sphere(r, Vector3(0, 2.38, 0.06), Vector3(0.03, 0.06, 0.03), ice, Vector3.ZERO, 0.5)
	_fur_ruff(r, 1.02, 0.44, 0.23, belly, Vector3(0.20, 0.24, 0.12), 5, 0.32)

	return r


static func _build_narwhal() -> Node3D:
	var r := Node3D.new()
	r.name = "HeroModel"
	var body := Color("#9fc4dd")
	var shade := Color("#7da8c8")
	var belly := Color("#e3f2fb")
	var dark := Color("#1a2635")
	var tusk := Color("#f4fbff")
	var tusk_dk := Color("#c9e8f7")
	var pink := Color("#ffb6c6")
	var spot := Color("#6f9dbf")
	# Body: plump whale body with a pale belly.
	_sphere(r, Vector3(0, 0.92, 0), Vector3(1.0, 1.58, 0.96), body)
	_sphere(r, Vector3(0, 1.04, -0.12), Vector3(0.90, 1.24, 0.82), shade)
	_sphere(r, Vector3(0, 0.78, 0.22), Vector3(0.74, 1.04, 0.70), belly)
	_sphere(r, Vector3(0, 0.50, 0.26), Vector3(0.52, 0.56, 0.50), belly)
	# Head with cheeks and shiny forehead.
	_sphere(r, Vector3(0, 1.70, 0.12), Vector3(0.84, 0.72, 0.80), body)
	_sphere(r, Vector3(0, 1.86, 0.06), Vector3(0.56, 0.36, 0.52), shade)
	_cheeks(r, 1.62, 0.22, 0.38, Vector3(0.38, 0.30, 0.28), body)
	_sphere(r, Vector3(0, 1.58, 0.46), Vector3(0.44, 0.26, 0.32), belly)
	_sphere(r, Vector3(0, 1.53, 0.56), Vector3(0.26, 0.06, 0.11), dark)
	_sphere(r, Vector3(0, 1.50, 0.59), Vector3(0.14, 0.04, 0.07), pink)
	_both_eyes(r, 1.72, 0.23, 0.44, 0.10, dark, Color("#ffffff"))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.32, 1.54, 0.32), Vector3(0.12, 0.075, 0.09), pink)
	# Spiral tusk with a bright tip and ring ridges.
	_cone(r, Vector3(0, 1.98, 0.64), Vector3(0.24, 1.18, 0.24), tusk, Vector3(PI * 0.5 - 0.30, 0.0, 0.0), 0.25)
	_sphere(r, Vector3(0, 1.88, 0.50), Vector3(0.16, 0.14, 0.14), tusk_dk)
	for i in 3:
		_cyl(r, Vector3(0, 1.86 + float(i) * 0.16, 0.40 + float(i) * 0.14), Vector3(0.18 - float(i) * 0.03, 0.05, 0.18 - float(i) * 0.03), tusk_dk, Vector3(PI * 0.5 - 0.30, 0.0, 0.0))
	_sphere(r, Vector3(0, 2.40, 0.98), Vector3(0.07, 0.07, 0.07), Color("#ffffff"), Vector3.ZERO, 0.4)
	# Side flippers.
	for sx in [-1.0, 1.0]:
		var flip := _flipper_pivot(r, sx, Vector3(sx * 0.50, 1.02, 0.06))
		_sphere(flip, Vector3(sx * 0.10, -0.26, 0.0), Vector3(0.24, 0.62, 0.38), body, Vector3(0.0, 0.0, sx * 0.55))
		_sphere(flip, Vector3(sx * 0.20, -0.50, 0.04), Vector3(0.18, 0.28, 0.28), belly, Vector3(0.0, 0.0, sx * 0.55))
		var leg := _leg_pivot(r, sx, Vector3(sx * 0.28, 0.42, 0.08))
		_sphere(leg, Vector3(0.0, -0.22, 0.06), Vector3(0.22, 0.32, 0.36), belly)
		_sphere(leg, Vector3(0.0, -0.32, 0.20), Vector3(0.18, 0.10, 0.24), shade)
	# Tail stock and flukes.
	_sphere(r, Vector3(0, 0.42, -0.58), Vector3(0.42, 0.48, 0.54), body, Vector3(0.30, 0.0, 0.0))
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.28, 0.36, -0.96), Vector3(0.42, 0.13, 0.54), body, Vector3(0.20, 0.0, sx * 0.45))
		_sphere(r, Vector3(sx * 0.32, 0.34, -1.08), Vector3(0.26, 0.08, 0.34), belly, Vector3(0.20, 0.0, sx * 0.45))
	# Back ridge (three small fins) and spots.
	for i in 3:
		_sphere(r, Vector3(0, 1.50 - float(i) * 0.34, -0.26 - float(i) * 0.12), Vector3(0.22 - float(i) * 0.04, 0.26 - float(i) * 0.04, 0.28), spot, Vector3(0.4, 0.0, 0.0))
	for sp in [Vector3(0.34, 1.28, 0.34), Vector3(-0.36, 1.16, 0.30), Vector3(0.40, 0.92, 0.24), Vector3(-0.38, 0.84, 0.22), Vector3(0.30, 1.62, -0.16), Vector3(-0.32, 1.58, -0.18), Vector3(0.0, 1.06, -0.50)]:
		_sphere(r, sp, Vector3(0.13, 0.13, 0.06), spot)
	# Forehead ice crystal tiara and glowing gem.
	for sx in [-1.0, 0.0, 1.0]:
		_cone(r, Vector3(float(sx) * 0.15, 1.94 + (0.06 if float(sx) == 0.0 else 0.0), 0.40), Vector3(0.13, 0.26 if float(sx) == 0.0 else 0.18, 0.13), tusk, Vector3(0.35, 0.0, -float(sx) * 0.25), 0.35)
	_sphere(r, Vector3(0, 1.91, 0.46), Vector3(0.085, 0.085, 0.06), Color("#bff1ff"), Vector3.ZERO, 0.5)
	_sphere(r, Vector3(-0.025, 1.935, 0.49), Vector3(0.028, 0.028, 0.02), Color("#ffffff"), Vector3.ZERO, 0.3)
	# Brows, ear dots, more spots and smile corners.
	_brows(r, 1.87, 0.23, 0.39, shade, Vector3(0.15, 0.05, 0.075), 0.22)
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.33, 1.76, 0.24), Vector3(0.05, 0.06, 0.035), dark)
		_sphere(r, Vector3(sx * 0.33, 1.56, 0.33), Vector3(0.105, 0.065, 0.08), pink)
		_sphere(r, Vector3(sx * 0.13, 1.505, 0.60), Vector3(0.05, 0.035, 0.04), dark)
		_sphere(r, Vector3(sx * 0.44, 1.04, 0.20), Vector3(0.13, 0.09, 0.06), shade)
		_sphere(r, Vector3(sx * 0.34, 0.68, 0.34), Vector3(0.10, 0.07, 0.05), spot)
	_spots(r, [Vector3(0.18, 1.84, 0.34), Vector3(-0.19, 1.80, 0.32), Vector3(0.22, 1.44, 0.46), Vector3(-0.24, 1.34, 0.44), Vector3(0.16, 1.16, -0.40), Vector3(-0.17, 1.08, -0.42), Vector3(0.0, 0.72, -0.52)], spot, Vector3(0.10, 0.10, 0.05))
	# Belly grooves, chest fluff, fluke edges and tusk tip sparkle.
	_fur_ruff(r, 1.02, 0.44, 0.22, belly, Vector3(0.19, 0.24, 0.12), 5, 0.32)
	for i in 3:
		_sphere(r, Vector3(0, 0.84 + float(i) * 0.13, 0.40 - float(i) * 0.035), Vector3(0.24 - float(i) * 0.05, 0.03, 0.08), shade)
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.40, 0.34, -1.16), Vector3(0.11, 0.045, 0.15), shade, Vector3(0.20, 0.0, sx * 0.45))
	_sphere(r, Vector3(0, 2.44, 1.04), Vector3(0.045, 0.045, 0.045), Color("#ffffff"), Vector3.ZERO, 0.5)

	return r


static func _build_yeti() -> Node3D:
	var r := Node3D.new()
	r.name = "HeroModel"
	var fur := Color("#f3f8fd")
	var fur_dk := Color("#d5e5f4")
	var belly := Color("#ffffff")
	var blue := Color("#8fd3ff")
	var blue_dk := Color("#4fa8e0")
	var dark := Color("#1a2635")
	var pink := Color("#ffb6c6")
	var ice := Color("#c9f2ff")
	var white := Color("#ffffff")
	# Big furry body with pale belly and shaggy lower fur.
	_sphere(r, Vector3(0, 0.96, 0), Vector3(1.26, 1.66, 1.10), fur)
	_sphere(r, Vector3(0, 1.04, -0.14), Vector3(1.10, 1.36, 0.90), fur_dk)
	_sphere(r, Vector3(0, 0.86, 0.22), Vector3(0.86, 1.10, 0.74), belly)
	_sphere(r, Vector3(0, 0.56, 0.28), Vector3(0.62, 0.62, 0.56), belly)
	# Shaggy fur tufts around the belly and hips.
	for i in 5:
		var a := -0.9 + float(i) * 0.45
		_sphere(r, Vector3(sin(a) * 0.62, 0.30, cos(a) * 0.44 + 0.10), Vector3(0.24, 0.26, 0.22), fur, Vector3(0.3, 0.0, -a * 0.5))
	# Head with big brow, muzzle and fluffy cheeks.
	_sphere(r, Vector3(0, 1.74, 0.06), Vector3(0.96, 0.82, 0.88), fur)
	_sphere(r, Vector3(0, 1.82, -0.10), Vector3(0.86, 0.66, 0.70), fur_dk)
	_cheeks(r, 1.56, 0.26, 0.36, Vector3(0.44, 0.38, 0.34), fur)
	_sphere(r, Vector3(0, 1.62, 0.44), Vector3(0.58, 0.40, 0.36), fur_dk)
	_sphere(r, Vector3(0, 1.68, 0.54), Vector3(0.38, 0.26, 0.28), Color("#c7e0f4"))
	_sphere(r, Vector3(0, 1.74, 0.66), Vector3(0.15, 0.11, 0.12), dark)
	_sphere(r, Vector3(-0.045, 1.775, 0.71), Vector3(0.05, 0.035, 0.04), Color("#6b7482"))
	_sphere(r, Vector3(0, 1.52, 0.62), Vector3(0.26, 0.07, 0.12), dark)
	for t in [-0.10, 0.10]:
		_sphere(r, Vector3(float(t), 1.49, 0.64), Vector3(0.08, 0.10, 0.06), white)
	_both_eyes(r, 1.82, 0.23, 0.46, 0.10, dark, fur_dk)
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.23, 1.96, 0.40), Vector3(0.34, 0.11, 0.18), fur, Vector3(0.0, 0.0, sx * -0.26))
		_sphere(r, Vector3(sx * 0.36, 1.66, 0.34), Vector3(0.13, 0.08, 0.09), pink)
	# Curved blue horns with light tips.
	for sx in [-1.0, 1.0]:
		_cone(r, Vector3(sx * 0.34, 2.16, 0.02), Vector3(0.26, 0.46, 0.24), blue, Vector3(0.0, 0.0, sx * -0.28), 0.2)
		_cone(r, Vector3(sx * 0.44, 2.34, 0.0), Vector3(0.16, 0.34, 0.16), blue_dk, Vector3(0.0, 0.0, sx * -0.52), 0.2)
		_sphere(r, Vector3(sx * 0.50, 2.48, -0.02), Vector3(0.12, 0.12, 0.12), ice, Vector3.ZERO, 0.35)
	# Top fur tuft.
	_sphere(r, Vector3(0, 2.16, 0.06), Vector3(0.30, 0.18, 0.28), fur)
	_sphere(r, Vector3(-0.12, 2.22, 0.02), Vector3(0.16, 0.14, 0.16), fur_dk)
	_sphere(r, Vector3(0.10, 2.21, 0.04), Vector3(0.14, 0.12, 0.14), fur)
	# Huge arms: two-part flippers with blue ice fists and white claws.
	for sx in [-1.0, 1.0]:
		var flip := _flipper_pivot(r, sx, Vector3(sx * 0.66, 1.16, 0.06))
		_sphere(flip, Vector3(sx * 0.08, -0.34, 0.0), Vector3(0.40, 0.96, 0.50), fur, Vector3(0.0, 0.0, sx * 0.24))
		_sphere(flip, Vector3(sx * 0.14, -0.70, 0.06), Vector3(0.42, 0.52, 0.48), fur_dk, Vector3(0.0, 0.0, sx * 0.24))
		_sphere(flip, Vector3(sx * 0.16, -0.90, 0.16), Vector3(0.44, 0.38, 0.46), blue, Vector3.ZERO, 0.15)
		_sphere(flip, Vector3(sx * 0.16, -0.86, 0.30), Vector3(0.34, 0.24, 0.28), ice, Vector3.ZERO, 0.25)
		for c in [-0.12, 0.0, 0.12]:
			_sphere(flip, Vector3(sx * 0.16 + float(c), -0.94, 0.42), Vector3(0.07, 0.07, 0.09), white)
		# Legs with big feet and blue ice toes.
		var leg := _leg_pivot(r, sx, Vector3(sx * 0.34, 0.44, 0.10))
		_sphere(leg, Vector3(0.0, -0.16, 0.0), Vector3(0.38, 0.50, 0.44), fur_dk)
		_sphere(leg, Vector3(0.0, -0.36, 0.14), Vector3(0.42, 0.18, 0.62), fur)
		_sphere(leg, Vector3(0.0, -0.34, 0.32), Vector3(0.30, 0.10, 0.26), blue, Vector3.ZERO, 0.12)
		for t in [-0.12, 0.0, 0.12]:
			_sphere(leg, Vector3(float(t), -0.36, 0.44), Vector3(0.075, 0.07, 0.09), white)
	# Fluffy tail with fur tufts.
	_sphere(r, Vector3(0, 0.48, -0.62), Vector3(0.44, 0.40, 0.50), fur)
	_sphere(r, Vector3(0, 0.42, -0.86), Vector3(0.32, 0.28, 0.34), fur_dk)
	_sphere(r, Vector3(0, 0.58, -0.84), Vector3(0.24, 0.20, 0.24), belly)
	# Thick snowy brows, extra forehead tufts and cheek fur.
	_brows(r, 1.94, 0.23, 0.43, white, Vector3(0.22, 0.08, 0.10), 0.24)
	_sphere(r, Vector3(0.20, 2.14, 0.04), Vector3(0.15, 0.13, 0.15), fur_dk, Vector3(0.0, 0.0, -0.35))
	_sphere(r, Vector3(0.0, 2.20, 0.02), Vector3(0.14, 0.12, 0.14), white)
	for sx in [-1.0, 1.0]:
		_sphere(r, Vector3(sx * 0.43, 1.48, 0.30), Vector3(0.18, 0.20, 0.15), fur)
		_sphere(r, Vector3(sx * 0.38, 1.36, 0.36), Vector3(0.14, 0.16, 0.12), white)
		_sphere(r, Vector3(sx * 0.42, 1.28, 0.32), Vector3(0.12, 0.13, 0.10), fur_dk)
	# Shaggy chest ruff and belly fur patches.
	_fur_ruff(r, 1.22, 0.45, 0.31, white, Vector3(0.23, 0.29, 0.16), 5, 0.42)
	_fur_ruff(r, 1.02, 0.51, 0.21, fur, Vector3(0.18, 0.23, 0.13), 4, 0.30)
	_fur_ruff(r, 0.82, 0.47, 0.16, fur_dk, Vector3(0.15, 0.19, 0.11), 4, 0.24)
	# Blue ice crystals growing from the shoulders and back.
	for sx in [-1.0, 1.0]:
		_cone(r, Vector3(sx * 0.52, 1.60, 0.02), Vector3(0.20, 0.44, 0.20), blue, Vector3(0.0, 0.0, sx * 0.55), 0.35)
		_cone(r, Vector3(sx * 0.58, 1.56, -0.08), Vector3(0.13, 0.28, 0.13), ice, Vector3(0.25, 0.0, sx * 0.85), 0.45)
		_sphere(r, Vector3(sx * 0.48, 1.44, 0.18), Vector3(0.16, 0.11, 0.07), ice, Vector3.ZERO, 0.3)
	_spots(r, [Vector3(-0.14, 1.56, -0.52), Vector3(0.12, 1.34, -0.56), Vector3(-0.10, 1.10, -0.58), Vector3(0.10, 0.86, -0.56)], blue, Vector3(0.16, 0.24, 0.14))
	# Horn base rings and tail fluff.
	for sx in [-1.0, 1.0]:
		_torus(r, Vector3(sx * 0.36, 2.06, 0.015), 0.095, 0.145, Vector3(1.0, 0.35, 1.0), blue_dk, 0.2, Vector3(0.0, 0.0, sx * -0.28))
		_torus(r, Vector3(sx * 0.40, 2.20, 0.01), 0.075, 0.115, Vector3(1.0, 0.35, 1.0), blue_dk, 0.2, Vector3(0.0, 0.0, sx * -0.38))
	_sphere(r, Vector3(0, 0.50, -0.92), Vector3(0.20, 0.18, 0.20), white)
	_sphere(r, Vector3(-0.16, 0.46, -0.78), Vector3(0.16, 0.14, 0.16), fur)
	_sphere(r, Vector3(0.16, 0.46, -0.78), Vector3(0.16, 0.14, 0.16), fur_dk)

	return r
