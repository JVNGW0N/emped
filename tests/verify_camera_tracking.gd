extends SceneTree

# Headless Verification Suite for CameraRig Telephoto FOV (40 deg) & Dynamic Movement Tracking
# Verifies:
#   1) Default dynamic_tracking=true settles at ~40.0 deg FOV & telephoto offset;
#      runtime toggle via ProjectSettings("herocraft/camera_dynamic_tracking") -> false settles at ~52.0 deg classic.
#   2) High-speed dash (vel=Vector3(12.5, 0, 0)) expands FOV by +2.0..+4.5 deg + chase spring lag,
#      and impact kick_fov punches cleanly below 40 deg.
#   3) Live velocity look-ahead remains > 0.3m even during combat (engage_alpha == 1.0),
#      while safe-frame clamping keeps both player and opponent (incl. giant boss) inside frustum.
#   4) Lateral tracking + restrained yaw (<= 4.5 deg) & banking roll (<= 1.5 deg),
#      recovering to |yaw| < 0.2 deg and |roll| < 0.1 deg within 1.0s of stopping.
#   5) CLOSED_ARENA 4-wall & corner boundary clamping with 0 wall clipping.
#   6) Settings persistence save/reload via user://emped_camera_settings_headless.json.

class MockActor:
	extends Node3D
	var velocity: Vector3 = Vector3.ZERO
	var facing_dir: Vector3 = Vector3.RIGHT
	var locked_target: Node3D = null

var _failures: Array[String] = []
var _passed: int = 0

func _init() -> void:
	call_deferred("_run")

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		var msg := "[FAIL] %s%s" % [label, (": " + detail) if detail != "" else ""]
		_failures.append(msg)
		printerr(msg)

func _step_rig(rig: CameraRig, seconds: float, dt: float = 1.0 / 60.0) -> void:
	var steps := maxi(1, int(round(seconds / dt)))
	for _i in steps:
		rig._process(dt)

func _cleanup_settings_file() -> void:
	var path := CameraRig._get_settings_path()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _run() -> void:
	Engine.time_scale = 1.0
	ArenaBuilder.current_stage = ArenaBuilder.StageId.SKY_ARENA
	_cleanup_settings_file()
	ProjectSettings.set_setting(CameraRig.DYNAMIC_TRACKING_SETTING_KEY, true)

	var root_node := Node3D.new()
	root.add_child(root_node)

	var rig := CameraRig.new()
	root_node.add_child(rig)
	await process_frame

	var player := MockActor.new()
	player.position = Vector3.ZERO
	player.facing_dir = Vector3.RIGHT
	root_node.add_child(player)

	var enemy := MockActor.new()
	enemy.position = Vector3(30.0, 0.0, 0.0) # out of combat initially
	enemy.facing_dir = Vector3.LEFT
	root_node.add_child(enemy)

	rig.set_targets(player, enemy)
	rig.reset_tracking_state()

	# ------------------------------------------------------------------
	# 1. Default Telephoto (40 deg) & Runtime Toggle to Classic (52 deg)
	# ------------------------------------------------------------------
	_step_rig(rig, 1.0)
	var snap_default := rig.get_tracking_snapshot()
	_assert(
		CameraRig.is_dynamic_tracking_enabled() == true
		and is_equal_approx(rig.base_fov, CameraRig.TELEPHOTO_FOV)
		and absf(float(snap_default["fov"]) - 40.0) < 0.25,
		"default_dynamic_tracking_telephoto_40deg",
		"enabled=%s base_fov=%.2f fov=%.2f" % [str(CameraRig.is_dynamic_tracking_enabled()), rig.base_fov, float(snap_default["fov"])]
	)
	_assert(
		absf(float(snap_default["yaw_deg"])) < 0.05 and absf(float(snap_default["roll_deg"])) < 0.05,
		"stationary_default_zero_yaw_roll",
		"yaw=%.3f roll=%.3f" % [float(snap_default["yaw_deg"]), float(snap_default["roll_deg"])]
	)

	# Toggle via shared ProjectSettings key (decoupled ui.gd contract)
	ProjectSettings.set_setting(CameraRig.DYNAMIC_TRACKING_SETTING_KEY, false)
	player.velocity = Vector3(12.5, 0.0, 0.0)
	_step_rig(rig, 1.2)
	var snap_classic := rig.get_tracking_snapshot()
	_assert(
		absf(float(snap_classic["fov"]) - 52.0) < 0.25
		and absf(float(snap_classic["speed_fov"])) < 0.05
		and absf(float(snap_classic["yaw_deg"])) < 0.05
		and absf(float(snap_classic["roll_deg"])) < 0.05
		and (snap_classic["move_lead"] as Vector3).length() < 0.01,
		"classic_toggle_52deg_fixed_no_tracking",
		"fov=%.2f speed_fov=%.2f yaw=%.3f roll=%.3f lead=%.3f" % [
			float(snap_classic["fov"]), float(snap_classic["speed_fov"]),
			float(snap_classic["yaw_deg"]), float(snap_classic["roll_deg"]),
			(snap_classic["move_lead"] as Vector3).length()
		]
	)

	# Restore dynamic tracking ON
	player.velocity = Vector3.ZERO
	ProjectSettings.set_setting(CameraRig.DYNAMIC_TRACKING_SETTING_KEY, true)
	_step_rig(rig, 1.2)
	_assert(
		absf(rig.camera.fov - 40.0) < 0.25,
		"toggle_back_to_telephoto_40deg",
		"fov=%.2f" % rig.camera.fov
	)

	# ------------------------------------------------------------------
	# 2. High-Speed Dash Dynamic FOV (+2.0..+4.5 deg) & Chase Spring Lag
	# ------------------------------------------------------------------
	player.velocity = Vector3(12.5, 0.0, 0.0)
	_step_rig(rig, 0.8)
	var snap_dash := rig.get_tracking_snapshot()
	var dash_fov_delta := float(snap_dash["fov"]) - 40.0
	var lag_vec: Vector3 = snap_dash["chase_lag"]
	_assert(
		dash_fov_delta >= 2.0 and dash_fov_delta <= 4.5,
		"dash_high_speed_fov_expansion",
		"fov=%.2f delta=+%.2f speed_fov=+%.2f" % [float(snap_dash["fov"]), dash_fov_delta, float(snap_dash["speed_fov"])]
	)
	_assert(
		lag_vec.x < -0.25 and lag_vec.length() <= CameraRig.DASH_SPRING_LAG_MAX * 1.26,
		"dash_chase_spring_lag_behind_velocity",
		"chase_lag=%s" % str(lag_vec)
	)

	# Impact kick_fov zooms firmly below 40 deg telephoto baseline
	rig.kick_fov(-5.0, 0.20)
	_step_rig(rig, 0.08)
	var impact_fov := rig.camera.fov
	_assert(
		impact_fov < 37.5,
		"impact_kick_fov_telephoto_punch",
		"impact_fov=%.2f" % impact_fov
	)
	_step_rig(rig, 0.45)

	# ------------------------------------------------------------------
	# 3. Restrained Yaw (<= 4.5 deg) & Roll (<= 1.5 deg) + Stop Recovery (< 0.2 deg in 1.0s)
	# ------------------------------------------------------------------
	player.velocity = Vector3(12.5, 0.0, 0.0)
	_step_rig(rig, 0.8)
	var yaw_r := rig.camera.rotation_degrees.y
	var roll_r := rig.camera.rotation_degrees.z
	var lat_r := float(rig.get_tracking_snapshot()["lateral_offset"])
	_assert(
		yaw_r < -1.5 and absf(yaw_r) <= 4.5
		and roll_r < -0.4 and absf(roll_r) <= 1.5
		and lat_r > 0.35 and lat_r <= 0.86,
		"dash_right_restrained_yaw_roll_lateral",
		"yaw=%.2f roll=%.2f lat=%.3f" % [yaw_r, roll_r, lat_r]
	)

	player.velocity = Vector3(-12.5, 0.0, 0.0)
	_step_rig(rig, 0.9)
	var yaw_l := rig.camera.rotation_degrees.y
	var roll_l := rig.camera.rotation_degrees.z
	var lat_l := float(rig.get_tracking_snapshot()["lateral_offset"])
	_assert(
		yaw_l > 1.5 and absf(yaw_l) <= 4.5
		and roll_l > 0.4 and absf(roll_l) <= 1.5
		and lat_l < -0.35 and lat_l >= -0.86,
		"dash_left_restrained_yaw_roll_lateral",
		"yaw=%.2f roll=%.2f lat=%.3f" % [yaw_l, roll_l, lat_l]
	)

	# Stop -> must smoothly and quickly recover to center within 1.0s
	player.velocity = Vector3.ZERO
	_step_rig(rig, 1.0)
	var snap_stop := rig.get_tracking_snapshot()
	_assert(
		absf(float(snap_stop["yaw_deg"])) < 0.2
		and absf(float(snap_stop["roll_deg"])) < 0.1
		and absf(float(snap_stop["fov"]) - 40.0) < 0.25
		and (snap_stop["chase_lag"] as Vector3).length() < 0.05,
		"stop_recovery_within_1s",
		"yaw=%.3f roll=%.3f fov=%.2f lag=%.3f" % [
			float(snap_stop["yaw_deg"]), float(snap_stop["roll_deg"]),
			float(snap_stop["fov"]), (snap_stop["chase_lag"] as Vector3).length()
		]
	)

	# ------------------------------------------------------------------
	# 4. Combat (engage_alpha == 1.0) Live Velocity Look-Ahead + Safe-Frame Clamp
	# ------------------------------------------------------------------
	player.position = Vector3.ZERO
	enemy.position = Vector3(5.0, 0.0, 0.0) # 5.0m <= 14.0m => engage_alpha == 1.0
	player.velocity = Vector3.ZERO
	_step_rig(rig, 0.8)
	var snap_combat_idle := rig.get_tracking_snapshot()
	var base_combat_focus: Vector3 = snap_combat_idle["focus"]

	player.velocity = Vector3(12.5, 0.0, 0.0)
	_step_rig(rig, 0.8)
	var snap_combat_dash := rig.get_tracking_snapshot()
	var dash_combat_focus: Vector3 = snap_combat_dash["focus"]
	var combat_move_lead: Vector3 = snap_combat_dash["move_lead"]
	var combat_focus_shift := dash_combat_focus.x - base_combat_focus.x
	_assert(
		float(snap_combat_dash["engage_alpha"]) >= 0.99
		and combat_move_lead.length() > 0.30
		and combat_focus_shift > 0.30,
		"combat_engage_velocity_lookahead_alive",
		"engage=%.2f move_lead=%.3f focus_shift=%.3f" % [
			float(snap_combat_dash["engage_alpha"]), combat_move_lead.length(), combat_focus_shift
		]
	)

	# Safe-frame protection: distant engaged opponent (13.6m right) while player dashes hard LEFT
	player.position = Vector3.ZERO
	enemy.position = Vector3(13.6, 0.0, 0.0)
	player.velocity = Vector3(-12.5, 0.0, 0.0)
	_step_rig(rig, 0.9)
	var snap_safe := rig.get_tracking_snapshot()
	var safe_focus: Vector3 = snap_safe["focus"]
	var enemy_offset_from_focus := absf(enemy.position.x - safe_focus.x)
	var player_offset_from_focus := absf(player.position.x - safe_focus.x)
	_assert(
		enemy_offset_from_focus <= 12.0 and player_offset_from_focus <= 12.0,
		"combat_safe_frame_protects_both_fighters",
		"focus_x=%.2f enemy_dx=%.2f player_dx=%.2f" % [safe_focus.x, enemy_offset_from_focus, player_offset_from_focus]
	)

	# Giant boss framing (boss_scale_hint = 2.65)
	rig.set_boss_scale_hint(2.65)
	enemy.position = Vector3(10.0, 0.0, 0.0)
	player.velocity = Vector3(-9.0, 0.0, 0.0)
	_step_rig(rig, 0.9)
	var snap_boss := rig.get_tracking_snapshot()
	var boss_focus: Vector3 = snap_boss["focus"]
	_assert(
		float(snap_boss["fov"]) > 43.0
		and absf(enemy.position.x - boss_focus.x) <= 11.5
		and rig.global_position.is_finite(),
		"giant_boss_telephoto_wide_safe_framing",
		"fov=%.2f boss_dx=%.2f pos=%s" % [float(snap_boss["fov"]), absf(enemy.position.x - boss_focus.x), str(rig.global_position)]
	)
	rig.set_boss_scale_hint(1.0)

	# ------------------------------------------------------------------
	# 5. CLOSED_ARENA 4-Wall & Corner Zero Clipping Verification
	# ------------------------------------------------------------------
	ArenaBuilder.current_stage = ArenaBuilder.StageId.CLOSED_ARENA
	var closed_corners: Array[Dictionary] = [
		{"pos": Vector3(17.2, 0.0, -13.2), "vel": Vector3(12.5, 0.0, -12.5), "tag": "NE"},
		{"pos": Vector3(-17.2, 0.0, -13.2), "vel": Vector3(-12.5, 0.0, -12.5), "tag": "NW"},
		{"pos": Vector3(17.2, 0.0, 13.2), "vel": Vector3(12.5, 0.0, 12.5), "tag": "SE"},
		{"pos": Vector3(-17.2, 0.0, 13.2), "vel": Vector3(-12.5, 0.0, 12.5), "tag": "SW"},
	]
	var clip_violations: Array[String] = []
	var closed_lim_x := ArenaBuilder.CLOSED_HALF_X - 2.5
	var closed_lim_z := ArenaBuilder.CLOSED_HALF_Z - 2.0
	for c in closed_corners:
		player.position = c["pos"]
		enemy.position = (c["pos"] as Vector3) * 0.75
		player.velocity = c["vel"]
		_step_rig(rig, 0.9)
		var sn := rig.get_tracking_snapshot()
		var fpos: Vector3 = sn["focus"]
		var cpos: Vector3 = rig.global_position
		if (
			not cpos.is_finite()
			or absf(fpos.x) > closed_lim_x + 0.05
			or absf(fpos.z) > closed_lim_z + 0.05
			or absf(cpos.x) > ArenaBuilder.CLOSED_HALF_X - 0.80
			or cpos.y < 8.4
			or cpos.z < -ArenaBuilder.CLOSED_HALF_Z + 3.4
		):
			clip_violations.append("%s(f=%s c=%s)" % [str(c["tag"]), str(fpos), str(cpos)])
	_assert(
		clip_violations.is_empty(),
		"closed_arena_4corners_zero_clipping",
		"violations=%s" % str(clip_violations)
	)
	ArenaBuilder.current_stage = ArenaBuilder.StageId.SKY_ARENA

	# ------------------------------------------------------------------
	# 6. Settings Persistence Save & Reload Verification
	# ------------------------------------------------------------------
	CameraRig.set_dynamic_tracking_enabled(false, true)
	var settings_path := CameraRig._get_settings_path()
	var file_saved := FileAccess.file_exists(settings_path)
	var rig_reloaded_off := CameraRig.new()
	root_node.add_child(rig_reloaded_off)
	await process_frame
	var reloaded_off_ok := (
		file_saved
		and CameraRig.is_dynamic_tracking_enabled() == false
		and absf(rig_reloaded_off.camera.fov - CameraRig.CLASSIC_FOV) < 0.05
	)
	_assert(
		reloaded_off_ok,
		"settings_persist_save_reload_false",
		"file=%s enabled=%s fov=%.2f" % [str(file_saved), str(CameraRig.is_dynamic_tracking_enabled()), rig_reloaded_off.camera.fov]
	)
	rig_reloaded_off.queue_free()

	CameraRig.set_dynamic_tracking_enabled(true, true)
	var rig_reloaded_on := CameraRig.new()
	root_node.add_child(rig_reloaded_on)
	await process_frame
	var reloaded_on_ok := (
		CameraRig.is_dynamic_tracking_enabled() == true
		and absf(rig_reloaded_on.camera.fov - CameraRig.TELEPHOTO_FOV) < 0.05
	)
	_assert(
		reloaded_on_ok,
		"settings_persist_save_reload_true",
		"enabled=%s fov=%.2f" % [str(CameraRig.is_dynamic_tracking_enabled()), rig_reloaded_on.camera.fov]
	)
	rig_reloaded_on.queue_free()

	_cleanup_settings_file()
	ProjectSettings.set_setting(CameraRig.DYNAMIC_TRACKING_SETTING_KEY, true)
	root_node.queue_free()
	await process_frame

	if _failures.is_empty():
		print("VERIFY_CAMERA_TRACKING_PASS (%d checks)" % _passed)
		quit(0)
	else:
		printerr("VERIFY_CAMERA_TRACKING_FAIL (%d failures, %d passed)" % [_failures.size(), _passed])
		quit(1)
