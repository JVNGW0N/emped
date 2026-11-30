class_name CameraRig
extends Node3D

@export var follow_speed: float = 7.0
@export var base_offset: Vector3 = Vector3(0.0, 12.6, 13.5)
@export var pitch_degrees: float = -42.5
@export var base_fov: float = 46.0

var target_a: Node3D
var target_b: Node3D
var camera: Camera3D

var _trauma: float = 0.0
var _shake_time: float = 0.0
var _fov_punch: float = 0.0
var _slowmo_timer: float = 0.0

func _ready() -> void:
	camera = get_node_or_null("Camera3D")
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)
	camera.fov = base_fov
	camera.current = true
	camera.rotation_degrees = Vector3(pitch_degrees, 0.0, 0.0)
	position = base_offset

func set_targets(a: Node3D, b: Node3D) -> void:
	target_a = a
	target_b = b

func add_shake(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)

func add_fov_punch(degrees: float) -> void:
	_fov_punch = maxf(_fov_punch, degrees)

func trigger_slowmo(scale_val: float = 0.25, real_duration: float = 0.16) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Engine.time_scale = clampf(scale_val, 0.1, 1.0)
	_slowmo_timer = maxf(_slowmo_timer, real_duration)

func _process(delta: float) -> void:
	# Unscaled real-time recovery for slow-motion bursts
	var real_dt := delta / maxf(Engine.time_scale, 0.05)
	if _slowmo_timer > 0.0:
		_slowmo_timer -= real_dt
		if _slowmo_timer <= 0.0:
			Engine.time_scale = 1.0

	var focus := Vector3.ZERO
	var separation := 0.0

	if is_instance_valid(target_a) and is_instance_valid(target_b):
		var pa := _clamped_focus(target_a.global_position)
		var pb := _clamped_focus(target_b.global_position)
		focus = (pa + pb) * 0.5
		separation = pa.distance_to(pb)
	elif is_instance_valid(target_a):
		focus = _clamped_focus(target_a.global_position)
	elif is_instance_valid(target_b):
		focus = _clamped_focus(target_b.global_position)

	var zoom_extra := clampf((separation - 6.0) * 0.45, 0.0, 6.5)
	var desired_pos := focus + base_offset + Vector3(0.0, zoom_extra * 0.75, zoom_extra * 0.85)
	global_position = global_position.lerp(desired_pos, clampf(follow_speed * real_dt, 0.0, 1.0))

	# FOV punch spring-back for heavy hits, counters, and guard breaks
	if _fov_punch > 0.01:
		camera.fov = lerpf(camera.fov, base_fov - _fov_punch, clampf(real_dt * 26.0, 0.0, 1.0))
		_fov_punch = move_toward(_fov_punch, 0.0, real_dt * 28.0)
	else:
		camera.fov = lerpf(camera.fov, base_fov, clampf(real_dt * 12.0, 0.0, 1.0))

	# Trauma-squared camera shake on camera child node
	if _trauma > 0.0:
		_shake_time += real_dt * 58.0
		var shake := _trauma * _trauma
		camera.position = Vector3(
			sin(_shake_time * 1.7) * 0.52 * shake,
			cos(_shake_time * 2.3) * 0.42 * shake,
			0.0
		)
		camera.rotation_degrees = Vector3(
			pitch_degrees + sin(_shake_time * 1.9) * 1.6 * shake,
			0.0,
			cos(_shake_time * 2.1) * 2.1 * shake
		)
		_trauma = maxf(0.0, _trauma - real_dt * 2.8)
	else:
		camera.position = camera.position.lerp(Vector3.ZERO, clampf(real_dt * 18.0, 0.0, 1.0))
		camera.rotation_degrees = Vector3(pitch_degrees, 0.0, 0.0)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _clamped_focus(pos: Vector3) -> Vector3:
	return Vector3(
		clampf(pos.x, -11.0, 11.0),
		clampf(pos.y, -2.0, 5.0),
		clampf(pos.z, -8.0, 8.0)
	)
