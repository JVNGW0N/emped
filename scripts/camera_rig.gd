class_name CameraRig
extends Node3D

const IMPACT_SHADER := preload("res://shaders/vfx_impact_frame.gdshader")

@export var follow_speed: float = 10.5
@export var base_offset: Vector3 = Vector3(0.0, 9.6, 13.0)
@export var pitch_degrees: float = -35.5
@export var base_fov: float = 52.0

var targets: Array[Node3D] = []
var target_a: Node3D
var target_b: Node3D
var camera: Camera3D
var boss_scale_hint: float = 1.0
var _boss_hint_smooth: float = 1.0
var _facing_look_smooth: Vector3 = Vector3.ZERO

var _trauma: float = 0.0
var _shake_time: float = 0.0
var _fov_punch: float = 0.0
var _fov_kick_target: float = 0.0
var _fov_kick_current: float = 0.0
var _fov_kick_timer: float = 0.0
var _fov_kick_dur: float = 0.0
var _slowmo_timer: float = 0.0

var _punch_offset: Vector3 = Vector3.ZERO
var _punch_vel: Vector3 = Vector3.ZERO
var _punch_roll: float = 0.0
var _punch_roll_vel: float = 0.0

var _dramatic_target: Vector3 = Vector3.ZERO
var _dramatic_weight: float = 0.0
var _dramatic_timer: float = 0.0
var _dramatic_total_dur: float = 0.0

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
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera = get_node_or_null("Camera3D")
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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
	_impact_mat.set_shader_parameter("focus_uv", Vector2(0.5, 0.5))
	VfxHelper._bind_optional_vfx_tex(_impact_mat, PackedStringArray([
		"res://assets/textures/vfx/manga_speedlines.png",
		"res://assets/textures/vfx/impact_speedlines.png",
	]))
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

func set_boss_scale_hint(scale_hint: float) -> void:
	boss_scale_hint = clampf(scale_hint, 1.0, 3.0)

func add_shake(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)

func add_fov_punch(degrees: float) -> void:
	_fov_punch = maxf(_fov_punch, degrees)

## Applies a directional knock-punch camera impulse along hit_dir with elastic spring recovery.
func punch_impact(hit_dir: Vector3, intensity: float = 1.0) -> void:
	var dir := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.RIGHT
	var power := clampf(intensity, 0.1, 3.0)
	var kick := Vector3(dir.x, dir.y * 0.45, dir.z * 0.72) * (power * 0.44)
	_punch_offset += kick * 0.52
	_punch_vel += kick * 14.5
	_punch_roll += -dir.x * power * 1.45
	_punch_roll_vel += -dir.x * power * 28.0
	add_shake(clampf(power * 0.14, 0.0, 0.36))

## Temporarily kicks camera FOV by delta_fov (negative zooms in on impact, positive widens on dash) and eases back.
func kick_fov(delta_fov: float, duration: float = 0.16) -> void:
	_fov_kick_target = clampf(delta_fov, -18.0, 18.0)
	_fov_kick_dur = maxf(0.04, duration)
	_fov_kick_timer = _fov_kick_dur

## Smoothly biases the camera focus toward target_pos for a dramatic anime beat before releasing.
func set_dramatic_focus(target_pos: Vector3, weight: float = 0.35, duration: float = 0.30) -> void:
	_dramatic_target = _clamped_focus(target_pos)
	_dramatic_weight = clampf(weight, 0.0, 0.92)
	_dramatic_total_dur = maxf(0.04, duration)
	_dramatic_timer = _dramatic_total_dur

func trigger_slowmo(scale_val: float = 0.25, real_duration: float = 0.16) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Engine.time_scale = clampf(scale_val, 0.1, 1.0)
	_slowmo_timer = maxf(_slowmo_timer, real_duration)

## Triggers a coordinated anime boss beat (focus pull + FOV kick + slowmo + shake).
func trigger_boss_dramatic_beat(
	focus_pos: Vector3,
	slow_scale: float = 0.26,
	slow_dur: float = 0.16,
	fov_delta: float = -4.5,
	focus_weight: float = 0.42,
	focus_dur: float = 0.42,
	shake: float = 0.65
) -> void:
	add_shake(shake)
	kick_fov(fov_delta, maxf(0.12, focus_dur * 0.85))
	set_dramatic_focus(focus_pos, focus_weight, focus_dur)
	if slow_dur > 0.0 and slow_scale < 0.99:
		trigger_slowmo(slow_scale, slow_dur)

func trigger_impact_frame(frames: int = 2, accent: Color = Color.WHITE, speedline_dur: float = 0.22) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_IMPACT_FRAME_AND_SPEEDLINES", VfxQualityFlags.ENABLE_IMPACT_FRAME_AND_SPEEDLINES):
		return
	if DisplayServer.get_name() == "headless" or _impact_mat == null or _impact_rect == null:
		return
	var clamped_frames := clampi(frames, 0, 2)
	_impact_accent = accent
	if clamped_frames > 0:
		_impact_frames_left = maxi(_impact_frames_left, clamped_frames)
		var target_dur := float(clamped_frames) * 0.017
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
			flash_a = 0.80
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

	var primary := _resolve_primary_player()
	var focus := Vector3.ZERO
	var duel_dist := 0.0
	var engage_alpha := 0.0
	if is_instance_valid(primary):
		var p_raw := _clamped_focus(_get_node_pos(primary))
		var player_anchor := Vector3(p_raw.x, maxf(p_raw.y, 0.0) * 0.72 + 1.05, p_raw.z)

		var raw_face: Variant = primary.get("facing_dir")
		var target_face := Vector3.ZERO
		if raw_face is Vector3 and (raw_face as Vector3).is_finite():
			var fv := Vector3((raw_face as Vector3).x, 0.0, (raw_face as Vector3).z)
			if fv.length_squared() > 0.0001:
				target_face = fv.normalized()
		if _facing_look_smooth.length_squared() < 0.0001 and target_face.length_squared() > 0.0001:
			_facing_look_smooth = target_face
		elif target_face.length_squared() > 0.0001:
			_facing_look_smooth = _facing_look_smooth.lerp(target_face, clampf(real_dt * 6.5, 0.0, 1.0))
		else:
			_facing_look_smooth = _facing_look_smooth.lerp(Vector3.ZERO, clampf(real_dt * 6.5, 0.0, 1.0))

		var enemy_info := _find_focus_enemy(primary, p_raw)
		var enemy: Node3D = enemy_info.get("node", null)
		var enemy_dist: float = float(enemy_info.get("dist", 0.0))
		var is_z_locked: bool = bool(enemy_info.get("locked", false))

		var enemy_lead := Vector3.ZERO
		if is_instance_valid(enemy):
			var e_raw := _clamped_focus(_get_node_pos(enemy))
			var lead_vec := Vector3(e_raw.x - p_raw.x, (e_raw.y - p_raw.y) * 0.35, e_raw.z - p_raw.z)
			if is_z_locked and enemy_dist <= 16.0:
				engage_alpha = 1.0
			elif enemy_dist <= 14.0:
				engage_alpha = 1.0
			elif enemy_dist < 16.0:
				engage_alpha = 1.0 - (enemy_dist - 14.0) * 0.5
			else:
				engage_alpha = 0.0

			var lead_weight := 0.22 if (is_z_locked or enemy_dist <= 9.0) else 0.15
			var max_lead := 2.8 if is_z_locked else 2.4
			var lead_xz := Vector2(lead_vec.x, lead_vec.z) * lead_weight
			if lead_xz.length() > max_lead:
				lead_xz = lead_xz.normalized() * max_lead
			var lead_y := clampf(lead_vec.y * lead_weight, -1.2, 1.8)
			enemy_lead = Vector3(lead_xz.x, lead_y, lead_xz.y)
			duel_dist = minf(enemy_dist, 14.0)

		var idle_lead := _facing_look_smooth * 0.65
		var tactical_lead := idle_lead.lerp(enemy_lead, engage_alpha)
		focus = _clamped_focus(player_anchor + tactical_lead)

	var dramatic_pull := 0.0
	if _dramatic_timer > 0.0:
		_dramatic_timer = maxf(0.0, _dramatic_timer - real_dt)
		var d_frac := clampf(_dramatic_timer / maxf(_dramatic_total_dur, 0.001), 0.0, 1.0)
		var eff_w := _dramatic_weight * minf(1.0, d_frac / 0.35)
		focus = focus.lerp(_dramatic_target, eff_w)
		dramatic_pull = eff_w

	_boss_hint_smooth = lerpf(_boss_hint_smooth, boss_scale_hint, clampf(real_dt * 4.5, 0.0, 1.0))
	var boss_zoom_extra := clampf((_boss_hint_smooth - 1.0) * 1.6, 0.0, 2.8)
	var boss_y_lift := clampf((_boss_hint_smooth - 1.0) * 0.45, 0.0, 0.85)
	var boss_fov_bonus := clampf((_boss_hint_smooth - 1.0) * 2.1, 0.0, 3.8)
	focus.y += boss_y_lift

	var zoom_extra := clampf((duel_dist - 5.5) * 0.24, 0.0, 4.2) * engage_alpha
	var desired_pos := focus + base_offset + Vector3(
		0.0,
		zoom_extra * 0.78 + boss_zoom_extra * 0.72 - dramatic_pull * 1.35,
		zoom_extra * 0.88 + boss_zoom_extra * 0.94 - dramatic_pull * 1.45
	)
	var eff_follow := follow_speed * (1.45 if dramatic_pull > 0.01 else 1.0)
	if desired_pos.is_finite():
		global_position = global_position.lerp(desired_pos, clampf(eff_follow * real_dt, 0.0, 1.0))

	# Combine legacy add_fov_punch + bidirectional kick_fov + giant boss wide framing
	var fov_kick_target_here := 0.0
	if _fov_kick_timer > 0.0:
		_fov_kick_timer = maxf(0.0, _fov_kick_timer - real_dt)
		var k_frac := clampf(_fov_kick_timer / maxf(_fov_kick_dur, 0.001), 0.0, 1.0)
		var env := 1.0 if k_frac > 0.72 else pow(k_frac / 0.72, 1.6)
		fov_kick_target_here = _fov_kick_target * env
	_fov_kick_current = lerpf(_fov_kick_current, fov_kick_target_here, clampf(real_dt * 34.0, 0.0, 1.0))

	var eff_base_fov := base_fov + boss_fov_bonus
	var target_fov := clampf(eff_base_fov - _fov_punch + _fov_kick_current, 24.0, 74.0)
	if _fov_punch > 0.01 or absf(_fov_kick_current) > 0.01 or _fov_kick_timer > 0.0:
		camera.fov = lerpf(camera.fov, target_fov, clampf(real_dt * 28.0, 0.0, 1.0))
		_fov_punch = move_toward(_fov_punch, 0.0, real_dt * 28.0)
	else:
		camera.fov = lerpf(camera.fov, eff_base_fov, clampf(real_dt * 12.0, 0.0, 1.0))

	# Critically damped spring for directional punch offset & roll
	if _punch_offset.length_squared() > 0.00001 or _punch_vel.length_squared() > 0.0001:
		var spring_dt := minf(real_dt, 0.033)
		var accel := -_punch_offset * 240.0 - _punch_vel * 22.0
		_punch_vel += accel * spring_dt
		_punch_offset += _punch_vel * spring_dt
	else:
		_punch_offset = Vector3.ZERO
		_punch_vel = Vector3.ZERO

	if absf(_punch_roll) > 0.005 or absf(_punch_roll_vel) > 0.01:
		var roll_dt := minf(real_dt, 0.033)
		var r_acc := -_punch_roll * 260.0 - _punch_roll_vel * 24.0
		_punch_roll_vel += r_acc * roll_dt
		_punch_roll += _punch_roll_vel * roll_dt
	else:
		_punch_roll = 0.0
		_punch_roll_vel = 0.0

	var shake_pos := Vector3.ZERO
	var shake_pitch := 0.0
	var shake_roll := 0.0
	if _trauma > 0.0:
		_shake_time += real_dt * 58.0
		var shake := _trauma * _trauma
		shake_pos = Vector3(
			sin(_shake_time * 1.7) * 0.52 * shake,
			cos(_shake_time * 2.3) * 0.42 * shake,
			0.0
		)
		shake_pitch = sin(_shake_time * 1.9) * 1.6 * shake
		shake_roll = cos(_shake_time * 2.1) * 2.1 * shake
		_trauma = maxf(0.0, _trauma - real_dt * 2.8)

	var desired_cam_pos := _punch_offset + shake_pos
	if _trauma > 0.0 or _punch_offset.length_squared() > 0.00001:
		camera.position = desired_cam_pos
		camera.rotation_degrees = Vector3(pitch_degrees + shake_pitch, 0.0, shake_roll + _punch_roll)
	else:
		camera.position = camera.position.lerp(Vector3.ZERO, clampf(real_dt * 18.0, 0.0, 1.0))
		camera.rotation_degrees = Vector3(pitch_degrees, 0.0, 0.0)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _get_node_pos(node: Node3D) -> Vector3:
	var pos: Vector3 = node.get_global_transform_interpolated().origin if (node.is_inside_tree() and node.has_method("get_global_transform_interpolated")) else node.global_position
	return pos if pos.is_finite() else node.global_position

## Resolves the local player fighter to anchor the camera on (never abandoning them for distant bots/peers).
func _resolve_primary_player() -> Node3D:
	var eliminated_primary: Node3D = null
	for t in targets:
		if not is_instance_valid(t):
			continue
		if t is FighterBase:
			var ipc: Variant = t.get("is_player_controlled")
			if ipc is bool and ipc:
				var fb := t as FighterBase
				if not fb.is_dead_or_respawning or fb.stocks > 0:
					return t
				if eliminated_primary == null:
					eliminated_primary = t
	for t in targets:
		if not is_instance_valid(t):
			continue
		if t is PlayerFighter:
			var pf := t as PlayerFighter
			if not pf.is_dead_or_respawning or pf.stocks > 0:
				return t
			if eliminated_primary == null:
				eliminated_primary = t
	if is_instance_valid(target_a):
		if not (target_a is FighterBase and (target_a as FighterBase).is_dead_or_respawning):
			return target_a
	for t in targets:
		if not is_instance_valid(t):
			continue
		if not (t is FighterBase and (t as FighterBase).is_dead_or_respawning):
			return t
	if is_instance_valid(eliminated_primary):
		return eliminated_primary
	if is_instance_valid(target_a):
		return target_a
	for t in targets:
		if is_instance_valid(t):
			return t
	return null

func _resolve_locked_enemy(primary: Node3D) -> Node3D:
	if not is_instance_valid(primary):
		return null
	for prop in ["locked_target", "aim_target", "_aim_locked_target"]:
		var cand: Variant = primary.get(prop)
		if cand is Node3D and is_instance_valid(cand) and cand != primary:
			if cand is FighterBase and (cand as FighterBase).is_dead_or_respawning:
				continue
			if primary is FighterBase and (primary as FighterBase).is_allied_with(cand):
				continue
			return cand as Node3D
	return null

func _find_focus_enemy(primary: Node3D, primary_pos: Vector3) -> Dictionary:
	var locked := _resolve_locked_enemy(primary)
	if is_instance_valid(locked):
		var l_pos := _clamped_focus(_get_node_pos(locked))
		return {"node": locked, "dist": primary_pos.distance_to(l_pos), "locked": true}
	var best_enemy: Node3D = null
	var best_dist := INF
	for t in targets:
		if not is_instance_valid(t) or t == primary:
			continue
		if t is FighterBase and (t as FighterBase).is_dead_or_respawning:
			continue
		if primary is FighterBase and (primary as FighterBase).is_allied_with(t):
			continue
		var d := primary_pos.distance_to(_clamped_focus(_get_node_pos(t)))
		if d < best_dist:
			best_dist = d
			best_enemy = t
	if is_instance_valid(best_enemy):
		return {"node": best_enemy, "dist": best_dist, "locked": false}
	return {"node": null, "dist": 0.0, "locked": false}

func _clamped_focus(pos: Vector3) -> Vector3:
	var is_roof := ArenaBuilder.current_stage == ArenaBuilder.StageId.ROOFTOP_RING
	var stage_x: float = ArenaBuilder.ROOFTOP_HALF_X if is_roof else ArenaBuilder.ARENA_HALF_X
	var stage_z: float = ArenaBuilder.ROOFTOP_HALF_Z if is_roof else ArenaBuilder.ARENA_HALF_Z
	var lim_x: float = maxf(26.0, stage_x + 3.0)
	var lim_z: float = maxf(26.0, stage_z + 3.0)
	return Vector3(
		clampf(pos.x, -lim_x, lim_x),
		clampf(pos.y, -2.0, 12.0),
		clampf(pos.z, -lim_z, lim_z)
	)
