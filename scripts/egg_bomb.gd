class_name EggBomb
extends Node3D
## Penguin egg bomb: tossed toward a target, wobbles on the ground for a short
## fuse, then explodes for area damage.

var main
var start := Vector3.ZERO
var end := Vector3.ZERO
var damage := 20.0
var radius := 3.0
var fuse := 1.0
var travel_time := 0.4
var elapsed := 0.0
var visual: Node3D
var _built := false


func setup(p_main, p_start: Vector3, p_end: Vector3, p_damage: float, p_radius: float, p_fuse: float) -> void:
	main = p_main
	start = p_start
	end = Vector3(p_end.x, 0.42, p_end.z)
	damage = p_damage
	radius = p_radius
	fuse = maxf(0.5, p_fuse)
	travel_time = clampf(Vector2(end.x - start.x, end.z - start.z).length() / 11.0, 0.26, 0.55)
	elapsed = 0.0
	global_position = start
	_build_visual()


func _build_visual() -> void:
	if _built:
		return
	_built = true
	visual = Node3D.new()
	add_child(visual)

	var egg := MeshInstance3D.new()
	var egg_mesh := SphereMesh.new()
	egg_mesh.radius = 0.34
	egg_mesh.height = 0.86
	egg_mesh.radial_segments = 12
	egg_mesh.rings = 6
	egg.mesh = egg_mesh
	var egg_mat := StandardMaterial3D.new()
	egg_mat.albedo_color = Color("#fbf6e8")
	egg_mat.roughness = 0.55
	egg.material_override = egg_mat
	visual.add_child(egg)

	var spot_mat := StandardMaterial3D.new()
	spot_mat.albedo_color = Color("#3d5a80")
	spot_mat.roughness = 0.6
	for offset in [Vector3(0.22, 0.15, 0.16), Vector3(-0.2, 0.22, -0.14), Vector3(0.06, -0.2, 0.28)]:
		var spot := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.075
		sm.height = 0.15
		sm.radial_segments = 6
		sm.rings = 3
		spot.mesh = sm
		spot.material_override = spot_mat
		spot.position = offset
		visual.add_child(spot)

	# Little warning glow: starts dim and pulses brighter close to the blast.
	var glow := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.5
	gm.height = 0.14
	gm.radial_segments = 14
	gm.rings = 3
	glow.mesh = gm
	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.albedo_color = Color(1.0, 0.42, 0.14, 0.42)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color("#ff7a1f")
	glow_mat.emission_energy_multiplier = 1.2
	glow.material_override = glow_mat
	glow.position = Vector3(0.0, 0.04, 0.0)
	glow.name = "BombGlow"
	visual.add_child(glow)


func _physics_process(delta: float) -> void:
	if main == null or not main.is_gameplay_running():
		return
	elapsed += delta
	if elapsed <= travel_time:
		var k := elapsed / travel_time
		var p := start.lerp(end, k)
		p.y += sin(k * PI) * 1.5
		global_position = p
		visual.rotation.x += delta * 8.0
		visual.rotation.z += delta * 5.0
	else:
		global_position = end
		var left := clampf(1.0 - (elapsed - travel_time) / maxf(0.05, fuse - travel_time), 0.0, 1.0)
		var urgency := 1.0 - left
		visual.rotation.z = sin(elapsed * (16.0 + urgency * 26.0)) * (0.16 + urgency * 0.22)
		visual.scale = Vector3.ONE * (1.0 + sin(elapsed * (14.0 + urgency * 24.0)) * 0.07 * urgency + urgency * 0.10)
		var glow := visual.get_node_or_null("BombGlow")
		if glow is MeshInstance3D:
			glow.scale = Vector3.ONE * (1.0 + urgency * 2.2 + 0.25 * sin(elapsed * 30.0))
	if elapsed >= fuse:
		var blast_pos := Vector3(end.x, 0.2, end.z)
		main.explode_bomb(blast_pos, damage, radius)
		queue_free()
