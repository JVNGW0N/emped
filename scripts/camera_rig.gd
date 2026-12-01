class_name CameraRig
extends Node3D

const IMPACT_SHADER := preload("res://shaders/vfx_impact_frame.gdshader")

@export var follow_speed: float = 7.0
@export var base_offset: Vector3 = Vector3(0.0, 12.6, 13.5)
@export var pitch_degrees: float = -42.5
@export var base_fov: float = 46.0

var targets: Array[Node3D] = []
var target_a: Node3D
var target_b: Node3D
var camera: Camera3D

var _trauma: float = 0.0
var _shake_time: float = 0.0
var _fov_punch: float = 0.0
var _slowmo_timer: float = 0.0

var _impact_layer: CanvasLayer = null
var _impact_rect: ColorRect = null
var _impact_mat: ShaderMaterial = null
var _impact_frames_left: int = 0
var _impact_timer: float = 0.0
var _impact_total_dur: float = 0.0
var _speedline_timer: float = 0.0
var _speedline_total_dur: float = 0.0
var _impact_accent: Color = Color.WHITE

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
	_setup_impact_overlay()

func _setup_impact_overlay() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_impact_layer = CanvasLayer.new()
	_impact_layer.name = "ImpactFrameLayer"
	_impact_layer.layer = 90
	add_child(_impact_layer)

	_impact_rect = ColorRect.new()
	_impact_rect.name = "ImpactFrameRect"
	_impact_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_impact_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	_impact_rect.visible = false

	_impact_mat = ShaderMaterial.new()
	_impact_mat.shader = IMPACT_SHADER
	_impact_mat.set_shader_parameter("flash_alpha", 0.0)
	_impact_mat.set_shader_parameter("impact_mode", 0)
	_impact_mat.set_shader_parameter("speedline_alpha", 0.0)
	_impact_mat.set_shader_parameter("accent_color", Color.WHITE)
	_impact_rect.material = _impact_mat
	_impact_layer.add_child(_impact_rect)

func set_targets(a: Node3D, b: Node3D) -> void:
	target_a = a
	target_b = b
	targets.clear()
	if is_instance_valid(a):
		targets.append(a)
	if is_instance_valid(b):
		targets.append(b)

func set_fighters(fighter_list: Array) -> void:
	targets.clear()
	for f in fighter_list:
		if is_instance_valid(f) and f is Node3D:
			targets.append(f)
	target_a = targets[0] if targets.size() > 0 else null
	target_b = targets[1] if targets.size() > 1 else null

func add_shake(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)

func add_fov_punch(degrees: float) -> void:
	_fov_punch = maxf(_fov_punch, degrees)

func trigger_slowmo(scale_val: float = 0.25, real_duration: float = 0.16) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Engine.time_scale = clampf(scale_val, 0.1, 1.0)
	_slowmo_timer = maxf(_slowmo_timer, real_duration)

func trigger_impact_frame(frames: int = 2, accent: Color = Color.WHITE, speedline_dur: float = 0.22) -> void:
	if DisplayServer.get_name() == "headless" or _impact_mat == null or _impact_rect == null:
		return
	var clamped_frames := maxi(0, frames)
	_impact_accent = accent
	if clamped_frames > 0:
		_impact_frames_left = maxi(_impact_frames_left, clamped_frames)
		var target_dur := float(clamped_frames) * 0.020
		_impact_timer = maxf(_impact_timer, target_dur)
		_impact_total_dur = maxf(_impact_total_dur, target_dur)
	if speedline_dur > 0.0:
		_speedline_timer = maxf(_speedline_timer, speedline_dur)
		_speedline_total_dur = maxf(_speedline_total_dur, speedline_dur)
	_impact_mat.set_shader_parameter("accent_color", _impact_accent)
	_apply_impact_uniforms()

func _apply_impact_uniforms() -> void:
	if _impact_mat == null or _impact_rect == null:
		return
	var flash_a := 0.0
	var mode := 0
	if _impact_timer > 0.0 or _impact_frames_left > 0:
		var frac := _impact_timer / maxf(_impact_total_dur, 0.001)
		if frac > 0.48:
			mode = 1
			flash_a = 0.92
		else:
			mode = 0
			flash_a = 0.78
	var speed_a := 0.0
	if _speedline_timer > 0.0:
		var sl_frac := clampf(_speedline_timer / maxf(_speedline_total_dur, 0.001), 0.0, 1.0)
		speed_a = pow(sl_frac, 0.65) * 0.88
	_impact_mat.set_shader_parameter("flash_alpha", flash_a)
	_impact_mat.set_shader_parameter("impact_mode", mode)
	_impact_mat.set_shader_parameter("speedline_alpha", speed_a)
	_impact_rect.visible = (flash_a > 0.001 or speed_a > 0.001)

func _process(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.05)
	if _slowmo_timer > 0.0:
		_slowmo_timer -= real_dt
		if _slowmo_timer <= 0.0:
			Engine.time_scale = 1.0

	if _impact_mat != null and _impact_rect != null:
		if _impact_timer > 0.0 or _impact_frames_left > 0:
			_impact_timer = maxf(0.0, _impact_timer - real_dt)
			if _impact_frames_left > 0:
				_impact_frames_left -= 1
			if _impact_timer <= 0.0 and _impact_frames_left <= 0:
				_impact_total_dur = 0.0
		if _speedline_timer > 0.0:
			_speedline_timer = maxf(0.0, _speedline_timer - real_dt)
			if _speedline_timer <= 0.0:
				_speedline_total_dur = 0.0
		if _impact_timer > 0.0 or _impact_frames_left > 0 or _speedline_timer > 0.0 or _impact_rect.visible:
			_apply_impact_uniforms()

	var active_pts: Array[Vector3] = []
	for t in targets:
		if not is_instance_valid(t):
			continue
		if t is FighterBase and (t as FighterBase).is_dead_or_respawning:
			continue
		active_pts.append(_clamped_focus(t.global_position))

	var focus := Vector3.ZERO
	var separation := 0.0
	if active_pts.size() > 0:
		var min_p := active_pts[0]
		var max_p := active_pts[0]
		for p in active_pts:
			min_p = Vector3(minf(min_p.x, p.x), minf(min_p.y, p.y), minf(min_p.z, p.z))
			max_p = Vector3(maxf(max_p.x, p.x), maxf(max_p.y, p.y), maxf(max_p.z, p.z))
		focus = (min_p + max_p) * 0.5
		separation = min_p.distance_to(max_p)

	var zoom_extra := clampf((separation - 7.0) * 0.50, 0.0, 12.5)
	var desired_pos := focus + base_offset + Vector3(0.0, zoom_extra * 0.78, zoom_extra * 0.88)
	global_position = global_position.lerp(desired_pos, clampf(follow_speed * real_dt, 0.0, 1.0))

	if _fov_punch > 0.01:
		camera.fov = lerpf(camera.fov, base_fov - _fov_punch, clampf(real_dt * 26.0, 0.0, 1.0))
		_fov_punch = move_toward(_fov_punch, 0.0, real_dt * 28.0)
	else:
		camera.fov = lerpf(camera.fov, base_fov, clampf(real_dt * 12.0, 0.0, 1.0))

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
		clampf(pos.x, -15.5, 15.5),
		clampf(pos.y, -2.0, 6.0),
		clampf(pos.z, -11.5, 11.5)
	)
