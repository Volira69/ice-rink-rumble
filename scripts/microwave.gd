class_name Microwave
extends Node3D
## Old microwave on the arena. Press E near it to trade one of your passive
## items for the microwave's fixed item for this run. After MICROWAVE_EXCHANGES
## trades it breaks: it looks different and can no longer be used.

var main
var offer_id := ""
var exchanges_left := 0
var broken := false
var _time := 0.0
var _body_mat: StandardMaterial3D
var _door_pivot: Node3D
var _glow_ring: MeshInstance3D
var _light: OmniLight3D
var _sign: Label3D
var _offer_sign: Label3D


func setup(p_main, p_offer_id: String, p_exchanges_left: int) -> void:
	main = p_main
	offer_id = p_offer_id
	exchanges_left = p_exchanges_left
	_build()
	_refresh_texts()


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


func _build() -> void:
	_body_mat = _mat(Color("#c9d4e2"), 0.45)
	var dark := _mat(Color("#1a2333"), 0.35)
	var window := _mat(Color("#0c1322"), 0.2, Color("#3aa0ff"), 0.25)
	var panel := _mat(Color("#2b3648"), 0.5)
	var knob := _mat(Color("#8b97a8"), 0.35)
	var plate := _mat(Color("#e6eef7"), 0.3)
	var red := _mat(Color("#ff5a4f"), 0.4, Color("#ff2a1f"), 0.6)
	var gold := _mat(Color("#ffd166"), 0.35, Color("#ffb31f"), 0.45)

	# Appliances sit on a small wooden stand so the box is easy to see.
	var wood := _mat(Color("#7a5236"), 0.8)
	_box(self, Vector3(1.7, 0.5, 1.2), wood, Vector3(0.0, 0.25, 0.0))
	_box(self, Vector3(1.8, 0.08, 1.3), _mat(Color("#5f3d27"), 0.85), Vector3(0.0, 0.52, 0.0))

	# Microwave body.
	var body := Node3D.new()
	body.position = Vector3(0.0, 0.56, 0.0)
	add_child(body)
	_box(body, Vector3(1.35, 0.82, 0.85), _body_mat, Vector3(0.0, 0.41, 0.0))
	# Door with a dark window and a handle.
	_door_pivot = Node3D.new()
	_door_pivot.position = Vector3(-0.62, 0.41, 0.44)
	body.add_child(_door_pivot)
	_box(_door_pivot, Vector3(0.92, 0.7, 0.05), dark, Vector3(0.46, 0.0, 0.0))
	_box(_door_pivot, Vector3(0.66, 0.48, 0.06), window, Vector3(0.44, 0.0, 0.005))
	_box(_door_pivot, Vector3(0.06, 0.42, 0.08), knob, Vector3(0.86, 0.0, 0.05))
	# Control panel on the right.
	_box(body, Vector3(0.3, 0.82, 0.87), panel, Vector3(0.52, 0.41, 0.0))
	_box(body, Vector3(0.2, 0.12, 0.04), window, Vector3(0.52, 0.66, 0.43))
	for i in 3:
		_box(body, Vector3(0.07, 0.07, 0.04), knob, Vector3(0.45 + 0.07 * float(i), 0.5, 0.43))
	_box(body, Vector3(0.14, 0.14, 0.05), red, Vector3(0.52, 0.3, 0.44))

	# Turn plate inside, visible when the door is open.
	var cm := CylinderMesh.new()
	cm.top_radius = 0.26
	cm.bottom_radius = 0.26
	cm.height = 0.04
	cm.radial_segments = 16
	var plate_mesh := _mesh(body, cm, plate, Vector3(-0.06, 0.12, 0.15))
	plate_mesh.visible = false

	# Ground ring and warm light.
	_glow_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.35
	torus.outer_radius = 1.55
	torus.rings = 28
	torus.ring_segments = 6
	_glow_ring.mesh = torus
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color("#ffb347")
	_glow_ring.material_override = ring_mat
	_glow_ring.position = Vector3(0.0, 0.06, 0.0)
	_glow_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow_ring)

	_light = OmniLight3D.new()
	_light.light_color = Color("#ffb347")
	_light.light_energy = 1.4
	_light.omni_range = 5.0
	_light.position = Vector3(0.0, 1.6, 0.4)
	_light.shadow_enabled = false
	add_child(_light)

	_sign = Label3D.new()
	_sign.font = load("res://assets/fonts/RussoOne-Regular.ttf")
	_sign.font_size = 44
	_sign.pixel_size = 0.0056
	_sign.outline_size = 12
	_sign.outline_modulate = Color(0.02, 0.06, 0.14, 0.95)
	_sign.modulate = Color("#ffb347")
	_sign.text = "МИКРОВОЛОЧКА"
	_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign.no_depth_test = true
	_sign.render_priority = 12
	_sign.position = Vector3(0.0, 2.35, 0.0)
	add_child(_sign)

	_offer_sign = Label3D.new()
	_offer_sign.font = load("res://assets/fonts/RussoOne-Regular.ttf")
	_offer_sign.font_size = 30
	_offer_sign.pixel_size = 0.0052
	_offer_sign.outline_size = 10
	_offer_sign.outline_modulate = Color(0.02, 0.06, 0.14, 0.95)
	_offer_sign.modulate = Color("#ffe9a8")
	_offer_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_offer_sign.no_depth_test = true
	_offer_sign.render_priority = 12
	_offer_sign.position = Vector3(0.0, 1.95, 0.0)
	add_child(_offer_sign)


func _refresh_texts() -> void:
	if _sign == null or _offer_sign == null:
		return
	if broken:
		_sign.text = "СЛОМАНА"
		_sign.modulate = Color("#8a95a6")
		_offer_sign.text = ""
		return
	var def: Dictionary = GameConfig.find_item(offer_id)
	_sign.modulate = Color("#ffb347")
	_offer_sign.modulate = Color("#ffe9a8")
	_offer_sign.text = "Обмен: %s  •  осталось %d" % [String(def.get("title", "?")), exchanges_left]


func set_state(p_offer_id: String, p_exchanges_left: int) -> void:
	offer_id = p_offer_id
	exchanges_left = p_exchanges_left
	_refresh_texts()


func set_broken(p_broken: bool) -> void:
	broken = p_broken
	if broken:
		if _body_mat != null:
			_body_mat.albedo_color = Color("#5a6270")
			_body_mat.roughness = 0.85
		if _door_pivot != null:
			_door_pivot.rotation_degrees.y = -68.0
		if _glow_ring != null:
			_glow_ring.visible = false
		if _light != null:
			_light.light_color = Color("#8a95a6")
			_light.light_energy = 0.35
	_refresh_texts()


func is_broken() -> bool:
	return broken


func _process(delta: float) -> void:
	_time += delta
	if _glow_ring != null and _glow_ring.visible:
		var p := 1.0 + 0.06 * sin(_time * 3.0)
		_glow_ring.scale = Vector3(p, 1.0, p)
	if _light != null and not broken:
		_light.light_energy = 1.3 + 0.35 * sin(_time * 2.8)
	if _sign != null:
		_sign.position.y = 2.35 + sin(_time * 1.7) * 0.06
