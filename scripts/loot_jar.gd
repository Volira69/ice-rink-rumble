class_name LootJar
extends Node3D
## Small clay jug on the map ("Кувшин"). The hero walks up to it, presses E and
## gets either a little gold or a little XP. The jug is solid (the arena
## collider is added by the main script), about 0.6 m tall — three times
## smaller than the hero — and disappears after it is used.

var main
var used := false
var _time := 0.0
var _sparkles: Node3D

static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func _mat(key: String, color: Color, rough: float, emission: Color = Color(0, 0, 0, 0), energy: float = 0.0) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	if energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = energy
	_mat_cache[key] = mat
	return mat


static func _mesh(key: String) -> Mesh:
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mesh: Mesh = null
	match key:
		"foot":
			var m := CylinderMesh.new()
			m.top_radius = 0.14
			m.bottom_radius = 0.165
			m.height = 0.05
			m.radial_segments = 12
			m.rings = 1
			mesh = m
		"body":
			var s := SphereMesh.new()
			s.radius = 0.21
			s.height = 0.42
			s.radial_segments = 14
			s.rings = 8
			mesh = s
		"belt":
			var b := CylinderMesh.new()
			b.top_radius = 0.214
			b.bottom_radius = 0.206
			b.height = 0.035
			b.radial_segments = 14
			b.rings = 1
			mesh = b
		"neck":
			var n := CylinderMesh.new()
			n.top_radius = 0.085
			n.bottom_radius = 0.13
			n.height = 0.15
			n.radial_segments = 12
			n.rings = 1
			mesh = n
		"rim":
			var r := TorusMesh.new()
			r.inner_radius = 0.095
			r.outer_radius = 0.155
			r.rings = 16
			r.ring_segments = 6
			mesh = r
		"handle":
			var h := TorusMesh.new()
			h.inner_radius = 0.085
			h.outer_radius = 0.15
			h.rings = 12
			h.ring_segments = 6
			mesh = h
		"snow":
			var sn := SphereMesh.new()
			sn.radius = 0.09
			sn.height = 0.16
			sn.radial_segments = 8
			sn.rings = 4
			mesh = sn
		"gold_bits":
			var g := SphereMesh.new()
			g.radius = 0.03
			g.height = 0.06
			g.radial_segments = 6
			g.rings = 3
			mesh = g
		"ice_bits":
			var ic := CylinderMesh.new()
			ic.top_radius = 0.0
			ic.bottom_radius = 0.03
			ic.height = 0.075
			ic.radial_segments = 4
			ic.rings = 1
			mesh = ic
	_mesh_cache[key] = mesh
	return mesh


func setup(p_main) -> void:
	main = p_main
	_build()


func _attach(mesh: Mesh, material: Material, pos: Vector3, parent: Node = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	if parent != null:
		parent.add_child(node)
	else:
		add_child(node)
	return node


func _build() -> void:
	# Vessel is about 0.6 m tall: three times smaller than the hero.
	var clay := _mat("clay", Color("#b86f45"), 0.8)
	var clay_dark := _mat("clay_dark", Color("#7c452b"), 0.86)
	var snow := _mat("snow", Color("#eef6fd"), 0.84)
	var gold := _mat("gold", Color("#ffd166"), 0.3, Color("#ffb31f"), 0.75)
	var ice := _mat("ice", Color("#92dfff"), 0.14, Color("#46c3f5"), 1.0)

	_attach(_mesh("foot"), clay_dark, Vector3(0.0, 0.025, 0.0))
	_attach(_mesh("body"), clay, Vector3(0.0, 0.26, 0.0))
	_attach(_mesh("belt"), gold, Vector3(0.0, 0.21, 0.0))
	_attach(_mesh("neck"), clay_dark, Vector3(0.0, 0.50, 0.0))
	_attach(_mesh("rim"), gold, Vector3(0.0, 0.575, 0.0))
	var handle := _attach(_mesh("handle"), clay_dark, Vector3(0.205, 0.36, 0.0))
	handle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	# A small snow cap on the shoulder.
	var cap := _attach(_mesh("snow"), snow, Vector3(-0.09, 0.47, 0.05))
	cap.scale = Vector3(1.0, 0.45, 0.9)

	# Floating gold and ice sparkles above the mouth: the jug holds coins or XP.
	_sparkles = Node3D.new()
	_sparkles.position = Vector3(0.0, 0.59, 0.0)
	add_child(_sparkles)
	var gold_bit := _attach(_mesh("gold_bits"), gold, Vector3(-0.03, 0.0, 0.012), _sparkles)
	gold_bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ice_bit := _attach(_mesh("ice_bits"), ice, Vector3(0.028, 0.01, -0.012), _sparkles)
	ice_bit.rotation_degrees = Vector3(0.0, 0.0, 22.0)
	ice_bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func is_used() -> bool:
	return used


## Marks the jug as used and removes it. Returns false when already used.
func use() -> bool:
	if used:
		return false
	used = true
	queue_free()
	return true


func _process(delta: float) -> void:
	_time += delta
	if _sparkles != null and is_instance_valid(_sparkles):
		_sparkles.position.y = 0.59 + sin(_time * 2.6) * 0.012
		_sparkles.rotation.y += delta * 1.7
