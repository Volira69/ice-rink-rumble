class_name SnowballProjectile
extends Node3D
## Lobbed snowball: flies along a parabola and explodes on landing.

static var _mesh_cache := {}
static var _material_cache := {}

var main
var hostile := false
var start := Vector3.ZERO
var end := Vector3.ZERO
var damage := 10.0
var explosion_radius := 1.7
var slow_factor := 0.65
var slow_time := 1.2
var duration := 0.6
var elapsed := 0.0
var visual: MeshInstance3D


func setup(p_main, p_start: Vector3, p_end: Vector3, p_damage: float, p_radius: float, p_slow: float, p_slow_time: float) -> void:
	main = p_main
	start = p_start
	end = p_end
	damage = p_damage
	explosion_radius = p_radius
	slow_factor = p_slow
	slow_time = p_slow_time
	var flat_dist := Vector2(end.x - start.x, end.z - start.z).length()
	duration = clampf(flat_dist / 9.0, 0.32, 0.9)
	elapsed = 0.0
	global_position = start
	_build_visual()


func _build_visual() -> void:
	if visual != null:
		return
	visual = MeshInstance3D.new()
	if not _mesh_cache.has("ball"):
		var sphere := SphereMesh.new()
		sphere.radius = 0.3
		sphere.height = 0.6
		sphere.radial_segments = 12
		sphere.rings = 6
		_mesh_cache["ball"] = sphere
	if not _material_cache.has("snow"):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#f2fbff")
		mat.roughness = 0.5
		mat.emission_enabled = true
		mat.emission = Color("#9adfff")
		mat.emission_energy_multiplier = 0.85
		_material_cache["snow"] = mat
	visual.mesh = _mesh_cache["ball"]
	visual.material_override = _material_cache["snow"]
	add_child(visual)


func _physics_process(delta: float) -> void:
	if main == null or not main.is_gameplay_running():
		return
	elapsed += delta
	var k := clampf(elapsed / duration, 0.0, 1.0)
	var p := start.lerp(end, k)
	p.y = lerpf(start.y, end.y, k) + sin(k * PI) * 2.3
	global_position = p
	if visual:
		visual.rotation.x += delta * 7.0
		visual.rotation.z += delta * 4.0
	if k >= 1.0:
		if hostile:
			main.on_hostile_snowball_landed(global_position, damage, explosion_radius, slow_factor, slow_time)
		else:
			main.on_snowball_landed(global_position, damage, explosion_radius, slow_factor, slow_time)
		queue_free()
