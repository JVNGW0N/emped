class_name RemotePlayerFighter
extends FighterBase

# Host-side authoritative fighter driven by a remote client's network inputs,
# and Client-side smoothed puppet with lag-tolerant dead-reckoning interpolation.

const REMOTE_XC_GRACE := 0.12
const REMOTE_INPUT_STALE_SEC := 0.38
const REMOTE_DASH_BURST_GRACE := 0.16
const REMOTE_DASH_BUFFER_SEC := 0.18
const REMOTE_AWAKEN_BUFFER_SEC := 0.90
const PUPPET_MAX_EXTRAP_SEC := 0.10
const PUPPET_MAX_EST_SPEED := 24.0
const PUPPET_SNAP_TELEPORT_DIST := 4.8

# Host-side remote input state
var _rem_move: Vector3 = Vector3.ZERO
var _rem_dash_held: bool = false
var _rem_guard_held: bool = false
var _rem_aim_held: bool = false
var _rem_last_input_age: float = 0.0
var _rem_last_seq: int = -1
var _rem_dash_burst_timer: float = 0.0
var _rem_dash_buffer_timer: float = 0.0
var _rem_awaken_buffer_timer: float = 0.0
var _rem_awaken_target_stage: int = 0 # 0 = auto (stage 1 -> stage 2), 1 = stage 1 only, 2 = stage 2

# Client-side puppet smoothing & velocity dead-reckoning state
var _puppet_est_vel: Vector3 = Vector3.ZERO
var _puppet_last_snap_ms: int = 0
var _puppet_time_since_snap: float = 0.0
var _puppet_snap_interval: float = 0.033

func _ready() -> void:
	super._ready()

func _clear_combat_timers() -> void:
	super._clear_combat_timers()
	_rem_move = Vector3.ZERO
	_rem_dash_held = false
	_rem_guard_held = false
	_rem_aim_held = false
	_rem_dash_burst_timer = 0.0
	_rem_dash_buffer_timer = 0.0
	_rem_awaken_buffer_timer = 0.0
	_rem_awaken_target_stage = 0

func apply_net_snapshot(d: Dictionary) -> void:
	var had_prev := _net_has_snap
	var prev_target := _net_target_pos
	var now_ms := Time.get_ticks_msec()

	super.apply_net_snapshot(d)

	if had_prev and _puppet_last_snap_ms > 0:
		var dt := clampf(float(now_ms - _puppet_last_snap_ms) / 1000.0, 0.016, 0.25)
		var delta_pos := _net_target_pos - prev_target
		if delta_pos.length() <= PUPPET_SNAP_TELEPORT_DIST:
			var raw_vel := delta_pos / dt
			if raw_vel.length() > PUPPET_MAX_EST_SPEED:
				raw_vel = raw_vel.normalized() * PUPPET_MAX_EST_SPEED
			_puppet_est_vel = _puppet_est_vel.lerp(raw_vel, 0.55)
			_puppet_snap_interval = lerpf(_puppet_snap_interval, dt, 0.25)
		else:
			_puppet_est_vel = Vector3.ZERO
	else:
		_puppet_est_vel = Vector3.ZERO

	_puppet_last_snap_ms = now_ms
	_puppet_time_since_snap = 0.0

func apply_remote_input(pkt: Dictionary) -> void:
	if net_client_puppet or is_dead_or_respawning:
		return

	# Drop strictly older out-of-order packets when sequence numbers are supplied
	if pkt.has("seq"):
		var seq := int(pkt.get("seq", -1))
		if seq >= 0 and _rem_last_seq >= 0 and seq < _rem_last_seq:
			return
		if seq >= 0:
			_rem_last_seq = seq

	_rem_last_input_age = 0.0

	var mx := float(pkt.get("mx", 0.0))
	var mz := float(pkt.get("mz", 0.0))
	_rem_move = Vector3(mx, 0.0, mz)
	if _rem_move.length_squared() > 1.0:
		_rem_move = _rem_move.normalized()
	_rem_dash_held = bool(pkt.get("dash", false))
	_rem_guard_held = bool(pkt.get("guard", false))
	_rem_aim_held = bool(pkt.get("aim", false))

	var acts: Array = pkt.get("acts", [])
	for act_raw in acts:
		_dispatch_remote_action(str(act_raw))

func _dispatch_remote_action(act: String) -> void:
	match act:
		"dash":
			_rem_dash_burst_timer = REMOTE_DASH_BURST_GRACE
			if not _try_remote_dash():
				_rem_dash_buffer_timer = REMOTE_DASH_BUFFER_SEC
		"jump":
			try_jump()
		"aim_jump":
			if body_morph_id != "":
				try_aqua_rising_launch()
			else:
				try_jump()
		"grab":
			try_grab()
		"c":
			try_weak_attack()
		"x":
			try_strong_attack()
		"x_charge":
			# Match local player.gd priority: Guard Counter first, then Charge Strong, else Strong Attack
			if _guard_counter_timer > 0.0 and mp >= GUARD_COUNTER_MP_COST and state in [State.GUARD, State.IDLE, State.MOVE]:
				try_strong_attack()
			elif can_start_charge_strong():
				start_charge_strong()
			else:
				try_strong_attack()
		"x_rel":
			if state == State.CHARGING:
				release_charge_strong()
		"aim_c":
			try_aim_weak()
		"aim_x":
			try_aim_strong()
		"special":
			_cancel_early_for_xc_chord(true)
			try_special_skill()
		"guard_on":
			_cancel_early_for_xc_chord(false)
			_rem_guard_held = true
			try_guard(true)
		"guard_off":
			_rem_guard_held = false
			if state == State.GUARD:
				try_guard(false)
		"awaken":
			_handle_remote_awaken(0)
		"awaken_1", "awaken_stage1":
			_handle_remote_awaken(1)
		"awaken_2", "awaken_stage2":
			_handle_remote_awaken(2)
		_:
			if act.begins_with("tag_"):
				var idx_str := act.substr(4)
				if idx_str.is_valid_int():
					var s_val := int(idx_str)
					if s_val in CharacterStyleData.StyleId.values():
						try_tag_style(s_val as CharacterStyleData.StyleId)
			elif act.begins_with("acc_"):
				var idx_str := act.substr(4)
				if idx_str.is_valid_int() and can_swap_loadout():
					var a_val := int(idx_str)
					if a_val in CharacterStyleData.AccessoryId.values():
						equip_accessory(a_val as CharacterStyleData.AccessoryId)

func _try_remote_dash() -> bool:
	if is_dead_or_respawning or not is_on_floor() or _is_aiming():
		return false
	if state == State.DASH:
		_dash_release_grace = DASH_RELEASE_GRACE
		if _rem_move.length_squared() > 0.01:
			var target_dir := _rem_move.normalized()
			if facing_dir.dot(target_dir) < -0.5:
				_dash_turn_timer = DASH_TURN_LAG_TIME
			facing_dir = target_dir
		return true
	if not (state in [State.IDLE, State.MOVE, State.BRAKE]):
		return false
	start_dash()
	return state == State.DASH

func _cancel_early_for_xc_chord(for_special: bool) -> void:
	# Mirrors player.gd X+C simultaneous chord grace so 1-frame network split doesn't drop guard/special
	if state == State.CHARGING and _charge_elapsed <= REMOTE_XC_GRACE:
		state = State.IDLE
		return
	if state == State.ATTACK and _attack_elapsed <= REMOTE_XC_GRACE:
		var was_dash_atk := (_special_mode == "dash_attack")
		_active_move = {}
		_special_mode = ""
		_buffered_input = ""
		if for_special and was_dash_atk:
			state = State.DASH
		elif for_special and not is_on_floor():
			state = State.MOVE
		else:
			state = State.IDLE

func _handle_remote_awaken(target_stage: int) -> void:
	if is_dead_or_respawning:
		return
	if target_stage == 1 and is_awakened:
		return
	if target_stage == 2:
		if is_awakened and awakening_stage >= 2:
			return
		# If not yet awakened at all, trigger Stage 1 first and buffer Stage 2 right after stage lock expires
		if not is_awakened:
			if try_activate_awakening():
				_rem_awaken_target_stage = 2
				_rem_awaken_buffer_timer = maxf(REMOTE_AWAKEN_BUFFER_SEC, _awakening_stage_lock + 0.25)
			elif awakening_gauge >= 100.0 or training_infinite_mp:
				_rem_awaken_target_stage = 2
				_rem_awaken_buffer_timer = REMOTE_AWAKEN_BUFFER_SEC
			return

	var activated := try_activate_awakening()
	if activated:
		_rem_awaken_buffer_timer = 0.0
		_rem_awaken_target_stage = 0
		return

	# Buffer Q press across transient attack recovery or Stage 1->2 _awakening_stage_lock window
	var can_eventually_stage1 := (not is_awakened) and (awakening_gauge >= 100.0 or training_infinite_mp)
	var can_eventually_stage2 := (
		is_awakened
		and awakening_stage < 2
		and not RIG_DISPATCHER.get_stage2_awakening_info(int(accessory_id)).is_empty()
	)
	if (target_stage != 2 and can_eventually_stage1) or (target_stage != 1 and can_eventually_stage2):
		_rem_awaken_target_stage = target_stage
		_rem_awaken_buffer_timer = maxf(REMOTE_AWAKEN_BUFFER_SEC, _awakening_stage_lock + 0.20)

func _physics_process(delta: float) -> void:
	if net_client_puppet:
		_process_client_puppet(delta)
		return

	if not is_dead_or_respawning:
		_rem_last_input_age += delta
		if _rem_dash_burst_timer > 0.0:
			_rem_dash_burst_timer = maxf(0.0, _rem_dash_burst_timer - delta)

		# Smoothly decay stale movement if a lag spike stalls incoming packets (prevents runaway ring-outs)
		if _rem_last_input_age > REMOTE_INPUT_STALE_SEC:
			_rem_move = _rem_move.move_toward(Vector3.ZERO, delta * 5.0)
			_rem_dash_held = false
			if _rem_last_input_age > REMOTE_INPUT_STALE_SEC + 0.25:
				_rem_guard_held = false

		# Flush buffered dash input once transient attack/landing clears
		if _rem_dash_buffer_timer > 0.0:
			_rem_dash_buffer_timer = maxf(0.0, _rem_dash_buffer_timer - delta)
			if _try_remote_dash():
				_rem_dash_buffer_timer = 0.0

		# Flush buffered awakening input (supports both Q Stage 1 and Q Stage 2 right after stage lock)
		if _rem_awaken_buffer_timer > 0.0:
			_rem_awaken_buffer_timer = maxf(0.0, _rem_awaken_buffer_timer - delta)
			var want_s := _rem_awaken_target_stage
			if want_s == 1 and is_awakened:
				_rem_awaken_buffer_timer = 0.0
				_rem_awaken_target_stage = 0
			elif want_s == 2 and is_awakened and awakening_stage >= 2:
				_rem_awaken_buffer_timer = 0.0
				_rem_awaken_target_stage = 0
			elif try_activate_awakening():
				if want_s == 2 and awakening_stage < 2:
					_rem_awaken_buffer_timer = maxf(REMOTE_AWAKEN_BUFFER_SEC, _awakening_stage_lock + 0.25)
				else:
					_rem_awaken_buffer_timer = 0.0
					_rem_awaken_target_stage = 0

		if _rem_aim_held:
			update_aim_lock_on(delta)
		else:
			set_aim_visual(false)
		if _rem_guard_held:
			try_guard(true)
		elif state == State.GUARD:
			try_guard(false)
	else:
		_rem_dash_buffer_timer = 0.0
		_rem_awaken_buffer_timer = 0.0
		_rem_awaken_target_stage = 0
	super._physics_process(delta)

func _process_client_puppet(delta: float) -> void:
	if _net_has_snap:
		_puppet_time_since_snap += delta
		var predicted_pos := _net_target_pos
		var stationary := is_dead_or_respawning or (state in [State.IDLE, State.GUARD, State.DEAD, State.DOWNED, State.AIMING])
		if not stationary and _puppet_est_vel.length_squared() > 0.04:
			var extrap_t := minf(_puppet_time_since_snap, PUPPET_MAX_EXTRAP_SEC)
			predicted_pos = _net_target_pos + _puppet_est_vel * (extrap_t * 0.65)

		var dist := global_position.distance_to(predicted_pos)
		if dist > PUPPET_SNAP_TELEPORT_DIST:
			global_position = _net_target_pos
		else:
			var smooth_rate := clampf(16.0 + dist * 4.5, 14.0, 28.0)
			var alpha := 1.0 - exp(-smooth_rate * delta)
			global_position = global_position.lerp(predicted_pos, alpha)

		if _net_target_facing.length_squared() > 0.001:
			facing_dir = _turn_dir_toward(facing_dir, _net_target_facing, TAU * 6.0 * delta)

	visible = not is_dead_or_respawning
	guard_shield.visible = (state == State.GUARD)
	_set_invincible_visual(invincible_timer > 0.0)
	_update_visual_facing()
	if sd_rig:
		var move_ratio := clampf(_puppet_est_vel.length() / BASE_SPEED, 0.0, 1.4)
		if state != State.MOVE and state != State.DASH:
			move_ratio = 0.0
		elif move_ratio < 0.15:
			move_ratio = 1.0
		sd_rig.update_pose(
			delta,
			int(state),
			global_position.y <= 0.28 and absf(velocity.y) < 1.2,
			move_ratio,
			_attack_phase,
			str(_active_move.get("id", "")),
			0.5,
			get_weapon_archetype(),
			0.35
		)

func _get_desired_move_vector() -> Vector3:
	return _rem_move

func _is_aiming() -> bool:
	return _rem_aim_held

func _is_dash_held() -> bool:
	if _rem_aim_held:
		return false
	if _rem_dash_burst_timer > 0.0:
		return true
	if _rem_move.length_squared() > 0.01:
		return _rem_dash_held
	return state == State.DASH and _rem_dash_held and _dash_release_grace > 0.0

func _is_guard_held() -> bool:
	return is_on_floor() and not _rem_aim_held and not (state in [State.DASH, State.BRAKE]) and _rem_guard_held
