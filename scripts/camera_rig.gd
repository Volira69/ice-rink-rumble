class_name CameraRig
extends Node3D
## Third-person orbit camera: mouse motion rotates the yaw around the hero
## (freely, or only while RMB is held — see the camera setting), the mouse
## wheel zooms, and the rig follows the target with lerp smoothing.
## No motion blur is used anywhere (camera attributes and post effects are off).

const DIST_DEFAULT := 20.0
const DIST_MIN := 12.0
const DIST_MAX := 34.0
const ZOOM_STEP := 2.0
const YAW_SENSITIVITY := 0.25
const PITCH_DEFAULT := 55.0  # camera sits above the hero, looking down at it
const PITCH_MIN := 7.0       # almost at ground level, looking forward
const PITCH_MAX := 74.0      # almost straight top-down
const PITCH_SENSITIVITY := 0.16
const PITCH_LERP := 10.0
const FOLLOW_LERP := 8.0
const YAW_LERP := 10.0
const ZOOM_LERP := 8.0

var target: Node3D
var camera: Camera3D
var yaw := 0.0
var target_yaw := 0.0
var pitch_deg := PITCH_DEFAULT
var target_pitch_deg := PITCH_DEFAULT
var distance := DIST_DEFAULT
var target_distance := DIST_DEFAULT
var is_rotating := false
var free_look := true  # true: mouse motion always turns the camera; false: only with RMB held
var look_height := 1.2
var menu_mode := false
var shake_time := 0.0
var shake_strength := 0.0
var roll_tilt := 0.0
var target_roll_tilt := 0.0
var _roll_tilt_timer := 0.0
var _rng := RandomNumberGenerator.new()


func setup(p_target: Node3D, fov: float = 40.0, far: float = 220.0) -> void:
	target = p_target
	_rng.randomize()
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = fov
	camera.near = 0.2
	camera.far = far
	camera.current = true
	add_child(camera)
	# Clear picture: no depth-of-field, no glow blur on the camera. Motion blur
	# does not exist in this project; keep camera attributes disabled explicitly.
	camera.attributes = null
	reset()
	snap()


func reset() -> void:
	yaw = 0.0
	target_yaw = 0.0
	pitch_deg = PITCH_DEFAULT
	target_pitch_deg = PITCH_DEFAULT
	distance = DIST_DEFAULT
	target_distance = DIST_DEFAULT
	is_rotating = false


func set_target(node: Node3D) -> void:
	target = node


## Places the rig right on the target (no lerp) and applies the camera offset.
func snap() -> void:
	if target == null or not is_instance_valid(target):
		return
	global_position = target.global_position + Vector3(0.0, look_height, 0.0)
	if camera != null:
		camera.position = _clamp_offset(_offset(yaw, pitch_deg, distance))
		camera.look_at(global_position, Vector3.UP)


func add_shake(strength: float, time: float = 0.22) -> void:
	shake_strength = maxf(shake_strength if shake_time > 0.0 else 0.0, strength)
	shake_time = maxf(shake_time, time)


## Called when the hero rolls: tilts the camera slightly toward the roll
## direction, then returns to 0 over ~0.2 s.
func on_roll(direction: Vector3) -> void:
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var sign := 1.0 if right.dot(direction) >= 0.0 else -1.0
	target_roll_tilt = sign * 5.0
	_roll_tilt_timer = 0.2


## Near the map border the camera behaves exactly like in the center: it does
## not slide toward the hero or change its field of view. Only when the camera
## would dip under the terrain inside the arena, it is lifted a little.
func _clamp_offset(offset: Vector3) -> Vector3:
	if Arena.half <= 0.0:
		return offset
	var base := global_position
	var cam_x := base.x + offset.x
	var cam_z := base.z + offset.z
	if absf(cam_x) <= Arena.half and absf(cam_z) <= Arena.half:
		var min_y := Arena.height_at(cam_x, cam_z) + 0.8
		if base.y + offset.y < min_y:
			offset.y = min_y - base.y
	return offset


func _offset(p_yaw: float, pitch_deg: float, dist: float) -> Vector3:
	var pitch := deg_to_rad(pitch_deg)
	return Vector3(sin(p_yaw) * cos(pitch), sin(pitch), cos(p_yaw) * cos(pitch)) * dist


func _unhandled_input(event: InputEvent) -> void:
	if menu_mode:
		return
	# The mouse is captured during the run: only then does it turn the camera.
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			is_rotating = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_distance = clampf(target_distance - ZOOM_STEP, DIST_MIN, DIST_MAX)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_distance = clampf(target_distance + ZOOM_STEP, DIST_MIN, DIST_MAX)
	elif event is InputEventMouseMotion and (free_look or is_rotating):
		var mm := event as InputEventMouseMotion
		target_yaw -= mm.relative.x * YAW_SENSITIVITY
		# Mouse down raises the camera to a top-down view, mouse up lowers it
		# to ground level.
		target_pitch_deg = clampf(target_pitch_deg + mm.relative.y * PITCH_SENSITIVITY, PITCH_MIN, PITCH_MAX)


func _process(delta: float) -> void:
	if menu_mode or camera == null:
		return
	yaw = lerp_angle(yaw, deg_to_rad(target_yaw), 1.0 - exp(-YAW_LERP * delta))
	pitch_deg = lerpf(pitch_deg, target_pitch_deg, 1.0 - exp(-PITCH_LERP * delta))
	distance = lerpf(distance, target_distance, 1.0 - exp(-ZOOM_LERP * delta))
	if _roll_tilt_timer > 0.0:
		_roll_tilt_timer = maxf(0.0, _roll_tilt_timer - delta)
	else:
		target_roll_tilt = lerpf(target_roll_tilt, 0.0, 1.0 - exp(-6.0 * delta))
	roll_tilt = lerpf(roll_tilt, target_roll_tilt, 1.0 - exp(-10.0 * delta))
	if target != null and is_instance_valid(target):
		var desired: Vector3 = target.global_position + Vector3(0.0, look_height, 0.0)
		# Rigid follow: the camera never lags behind the hero, so no motion smear.
		global_position = desired
	var shake := Vector3.ZERO
	if shake_time > 0.0:
		shake_time = maxf(0.0, shake_time - delta)
		var s := shake_strength * (shake_time / 0.45)
		shake = Vector3(_rng.randf_range(-s, s), _rng.randf_range(-s, s) * 0.6, _rng.randf_range(-s, s) * 0.4)
	camera.position = _clamp_offset(_offset(yaw, pitch_deg, distance) + shake)
	camera.look_at(global_position + Vector3(shake.x * 0.35, 0.0, 0.0), Vector3.UP)
	camera.rotation.z = deg_to_rad(roll_tilt)
