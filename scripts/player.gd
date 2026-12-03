class_name PlayerFighter
extends FighterBase

signal net_input_packet(pkt: Dictionary)

const DOUBLE_TAP_WINDOW := 0.28
const XC_CHORD_DEBOUNCE := 0.032
const XC_GUARD_GRACE := 0.08
const NET_INPUT_INTERVAL := 0.033

var input_blocked: bool = false
var _was_input_blocked: bool = false

var _last_tap_action: String = ""
var _last_tap_timer: float = 0.0
var _double_tap_dash_active: bool = false
var _dash_grace_timer: float = 0.0
var _xc_pending_key: String = "" # "", "c", "x"
var _xc_pending_timer: float = 0.0
var _xc_pending_aim: bool = false
var _xc_pending_strong_released: bool = false
var _charge_started_via_input: bool = false
var touch_move_vec: Vector2 = Vector2.ZERO
var touch_dash_held: bool = false
var touch_guard_held: bool = false
var _touch_strong_held: bool = false
var _net_queued_acts: Array[String] = []
var _net_send_accum: float = 0.0

func _ready() -> void:
	mercenary_squad = CharacterStyleData.get_default_mercenary_squad()
	accessory_id = CharacterStyleData.AccessoryId.FLAME_GAUNTLET
	style_id = CharacterStyleData.get_mercenary_native_style(int(accessory_id)) as CharacterStyleData.StyleId
	super._ready()

func request_remote_tag_switch(slot_idx: int) -> void:
	if is_dead_or_respawning or slot_idx < 0 or slot_idx >= 4:
		return
	if mercenary_squad.size() != 4:
		mercenary_squad = CharacterStyleData.get_default_mercenary_squad()
	var acc_val := int(mercenary_squad[slot_idx])
	if net_client_puppet:
		net_input_packet.emit({"k": "tag_merc", "slot": slot_idx, "acc": acc_val})
	else:
		try_tag_switch_mercenary(slot_idx)

func _clear_combat_timers() -> void:
	super._clear_combat_timers()
	_last_tap_action = ""
	_last_tap_timer = 0.0
	_double_tap_dash_active = false
	_dash_grace_timer = 0.0
	_xc_pending_key = ""
	_xc_pending_timer = 0.0
	_xc_pending_aim = false
	_xc_pending_strong_released = false
	_charge_started_via_input = false
	_touch_strong_held = false
	_net_queued_acts.clear()

func touch_release_all() -> void:
	touch_move_vec = Vector2.ZERO
	touch_dash_held = false
	touch_guard_held = false
	if _touch_strong_held:
		_touch_strong_held = false
		if state == State.CHARGING:
			release_charge_strong()
	if state == State.GUARD and not _is_xc_chord_held():
		try_guard(false)

func touch_set_joystick(vec: Vector2, dash_active: bool) -> void:
	touch_move_vec = vec
	var prev_d := touch_dash_held
	touch_dash_held = dash_active and vec.length_squared() > 0.04
	if touch_dash_held and not prev_d and not is_dead_or_respawning and not input_blocked:
		_dash_grace_timer = DASH_RELEASE_GRACE
		if net_client_puppet:
			_queue_net_act("dash")
		else:
			start_dash()

func touch_set_dash(held: bool) -> void:
	var prev_d := touch_dash_held
	touch_dash_held = held
	if held and not prev_d and not is_dead_or_respawning and not input_blocked:
		_dash_grace_timer = DASH_RELEASE_GRACE
		if net_client_puppet:
			_queue_net_act("dash")
		else:
			start_dash()

func touch_press_weak() -> void:
	if is_dead_or_respawning or input_blocked:
		return
	if net_client_puppet:
		_queue_net_act("c")
	else:
		try_weak_attack()

func touch_set_strong(held: bool) -> void:
	if is_dead_or_respawning or input_blocked:
		_touch_strong_held = false
		return
	if held:
		_touch_strong_held = true
		if net_client_puppet:
			_queue_net_act("x_charge")
			return
		if _guard_counter_timer > 0.0 and _has_enough_mp(_get_guard_counter_cost()) and state in [State.GUARD, State.IDLE, State.MOVE]:
			try_strong_attack()
		elif can_start_charge_strong():
			_charge_started_via_input = false
			start_charge_strong()
		else:
			try_strong_attack()
	else:
		_touch_strong_held = false
		if net_client_puppet:
			_queue_net_act("x_rel")
			return
		if state == State.CHARGING:
			release_charge_strong()

func touch_press_jump() -> void:
	if is_dead_or_respawning or input_blocked:
		return
	if net_client_puppet:
		_queue_net_act("jump")
	else:
		try_jump()

func touch_set_guard(held: bool) -> void:
	touch_guard_held = held
	if is_dead_or_respawning or input_blocked:
		return
	if net_client_puppet:
		if held:
			_queue_net_act("guard_on")
		return
	if held:
		if state == State.GUARD and _guard_counter_timer > 0.0:
			try_guard_counter()
		elif not _is_airborne_now() and state in [State.IDLE, State.MOVE, State.BRAKE]:
			try_guard(true)
	elif state == State.GUARD and not _is_xc_chord_held():
		try_guard(false)

func touch_press_grab() -> void:
	if is_dead_or_respawning or input_blocked:
		return
	if net_client_puppet:
		_queue_net_act("grab")
	else:
		try_grab()

func touch_press_skill(slot: String) -> void:
	if is_dead_or_respawning or input_blocked:
		return
	if net_client_puppet:
		if slot == "zc":
			_queue_net_act("aim_c")
		elif slot == "zx":
			_queue_net_act("aim_x")
		else:
			_queue_net_act("special")
		return
	# Mobile 1-tap skills: gently orient toward nearest enemy (same as tapping Z+C / Z+X / Z+XC on keyboard!)
	var near_t := _find_nearest_enemy(12.0)
	if is_instance_valid(near_t) and not near_t.is_dead_or_respawning:
		var to_n := near_t.global_position - global_position
		to_n.y = 0.0
		if to_n.length_squared() > 0.01:
			facing_dir = to_n.normalized()
			_update_visual_facing()
		_aim_locked_target = near_t
		aim_cursor_pos = near_t.global_position
		_aim_was_active = true
	match slot:
		"zc":
			try_aim_weak()
		"zx":
			try_aim_strong()
		_:
			try_special_skill()

func _is_xc_chord_held() -> bool:
	return Input.is_action_pressed("attack_weak") and Input.is_action_pressed("attack_strong")

func _is_aim_held() -> bool:
	return not input_blocked and Input.is_action_pressed("skill_special")

func _queue_net_act(act_name: String) -> void:
	if _net_queued_acts.size() < 16:
		_net_queued_acts.append(act_name)
	_flush_net_input()

func _flush_net_input() -> void:
	var mv := _get_desired_move_vector()
	var pkt := {
		"k": "in",
		"mx": snappedf(mv.x, 0.05),
		"mz": snappedf(mv.z, 0.05),
		"dash": _is_dash_held(),
		"guard": _is_guard_held(),
		"aim": _is_aim_held(),
		"acts": _net_queued_acts.duplicate(),
	}
	_net_queued_acts.clear()
	_net_send_accum = 0.0
	net_input_packet.emit(pkt)

func _is_client_grounded() -> bool:
	return _has_ground_below(0.45)

func _flush_xc_pending(was_released: bool = false) -> void:
	if _xc_pending_key == "":
		return
	var key := _xc_pending_key
	var use_aim := _xc_pending_aim or _is_aim_held()
	var strong_rel := _xc_pending_strong_released or was_released
	_xc_pending_key = ""
	_xc_pending_timer = 0.0
	_xc_pending_aim = false
	_xc_pending_strong_released = false
	if is_dead_or_respawning or input_blocked:
		return
	if net_client_puppet:
		if key == "c":
			_queue_net_act("aim_c" if use_aim else "c")
		elif key == "x":
			if use_aim:
				_queue_net_act("aim_x")
			else:
				_queue_net_act("x_charge")
				if strong_rel:
					_queue_net_act("x_rel")
		return
	if key == "c":
		if use_aim and is_on_floor():
			try_aim_weak()
		else:
			try_weak_attack()
	elif key == "x":
		if use_aim and is_on_floor():
			try_aim_strong()
		elif _guard_counter_timer > 0.0 and _has_enough_mp(_get_guard_counter_cost()) and state in [State.GUARD, State.IDLE, State.MOVE]:
			try_strong_attack()
		elif not strong_rel and can_start_charge_strong():
			_charge_started_via_input = true
			start_charge_strong()
		else:
			try_strong_attack()

func _trigger_xc_chord() -> void:
	_xc_pending_key = ""
	_xc_pending_timer = 0.0
	_xc_pending_aim = false
	_xc_pending_strong_released = false
	if net_client_puppet:
		if _is_aim_held() or not _is_client_grounded() or state in [State.DASH, State.BRAKE]:
			_queue_net_act("special")
		else:
			_queue_net_act("guard_on")
		return
	if _is_aim_held():
		if state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE:
			refund_recent_skew_mp()
			_active_move = {}
			_special_mode = ""
			_buffered_input = ""
			_combo_step = 0
			_combo_kind = ""
			state = State.AIMING if is_on_floor() else State.IDLE
		try_special_skill()
		return
	elif not is_on_floor():
		if state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE:
			refund_recent_skew_mp()
			_active_move = {}
			_special_mode = ""
			_buffered_input = ""
			_combo_step = 0
			_combo_kind = ""
			state = State.MOVE
		try_special_skill()
		return
	elif state in [State.DASH, State.BRAKE]:
		try_special_skill()
		return
	elif state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE and _special_mode == "dash_attack":
		refund_recent_skew_mp()
		_active_move = {}
		_special_mode = ""
		_buffered_input = ""
		_combo_step = 0
		_combo_kind = ""
		state = State.DASH
		try_special_skill()
		return
	else:
		if state == State.CHARGING and _charge_elapsed <= XC_GUARD_GRACE:
			state = State.IDLE
			try_guard(true)
			return
		elif state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE:
			_active_move = {}
			_special_mode = ""
			_buffered_input = ""
			if _combo_step > 0:
				_combo_step = 0
				_combo_kind = ""
			state = State.IDLE
			try_guard(true)
			return
		elif state == State.ATTACK:
			# Mid-combo fast C+X overlap: never swallow the input into thin air! Route to C->X branch/combo cleanly.
			try_strong_attack()
			return
		elif state in [State.IDLE, State.MOVE]:
			try_guard(true)
			return

func _unhandled_input(event: InputEvent) -> void:
	if is_dead_or_respawning or input_blocked:
		return

	# Double-tap any movement key (within 0.28s) to start classic GetAmped Dash (disabled while aiming!)
	if not _is_aim_held():
		for move_act in ["move_left", "move_right", "move_up", "move_down"]:
			if event.is_action_pressed(move_act, false):
				if _last_tap_action == move_act and _last_tap_timer > 0.0:
					_double_tap_dash_active = true
					_dash_grace_timer = DASH_RELEASE_GRACE
					_last_tap_timer = 0.0
					if net_client_puppet:
						_queue_net_act("dash")
					else:
						start_dash()
				else:
					_last_tap_action = move_act
					_last_tap_timer = DOUBLE_TAP_WINDOW
				break

	if event.is_action_pressed("dash", false):
		_dash_grace_timer = DASH_RELEASE_GRACE
		if net_client_puppet:
			_queue_net_act("dash")
		else:
			start_dash()

	# Z Aiming press / release (holding Z enters stationary aiming cursor mode; Z in Counter window performs Guard Counter)
	if event.is_action_pressed("skill_special", false):
		if _is_xc_chord_held() or _xc_pending_key != "":
			if _is_xc_chord_held():
				_xc_pending_aim = true
				_trigger_xc_chord()
			else:
				_xc_pending_aim = true
		elif not net_client_puppet and state == State.GUARD and _guard_counter_timer > 0.0:
			try_guard_counter()
		return
	elif event.is_action_released("skill_special"):
		return

	# Classic GetAmped X+C simultaneous chord (catches physical simultaneous press OR 1..2 frame skew via debounce!)
	if (event.is_action_pressed("attack_weak", false) or event.is_action_pressed("attack_strong", false)) and _is_xc_chord_held():
		_trigger_xc_chord()
		return

	if net_client_puppet:
		if body_morph_id == "" and event.is_action_pressed("style_brawler"): request_remote_tag_switch(0)
		elif body_morph_id == "" and event.is_action_pressed("style_spy"): request_remote_tag_switch(1)
		elif body_morph_id == "" and event.is_action_pressed("style_esper"): request_remote_tag_switch(2)
		elif body_morph_id == "" and event.is_action_pressed("style_wind"): request_remote_tag_switch(3)
		elif training_infinite_mp and body_morph_id == "" and event.is_action_pressed("equip_gauntlet"): _queue_net_act("acc_0")
		elif training_infinite_mp and body_morph_id == "" and event.is_action_pressed("equip_blade"): _queue_net_act("acc_1")
		elif training_infinite_mp and body_morph_id == "" and event.is_action_pressed("equip_hammer"): _queue_net_act("acc_2")
		elif training_infinite_mp and body_morph_id == "" and event.is_action_pressed("equip_lightning"): _queue_net_act("acc_3")
		elif training_infinite_mp and body_morph_id == "" and event.is_action_pressed("equip_katana"): _queue_net_act("acc_4")
		elif training_infinite_mp and body_morph_id == "" and event.is_action_pressed("equip_rubber"): _queue_net_act("acc_5")
		elif training_infinite_mp and body_morph_id == "" and event.is_action_pressed("equip_rasengan"): _queue_net_act("acc_6")
		elif training_infinite_mp and body_morph_id == "" and event.is_action_pressed("equip_magma"): _queue_net_act("acc_7")
		elif training_infinite_mp and body_morph_id == "" and event.is_action_pressed("equip_ice"): _queue_net_act("acc_8")
		elif training_infinite_mp and body_morph_id == "" and event.is_action_pressed("equip_light"): _queue_net_act("acc_9")
		elif event.is_action_pressed("jump"): _queue_net_act("aim_jump" if _is_aim_held() else "jump")
		elif event.is_action_pressed("grab"): _queue_net_act("grab")
		elif event.is_action_pressed("attack_weak"):
			if _xc_pending_key == "x":
				_trigger_xc_chord()
			else:
				if _xc_pending_key == "c":
					_flush_xc_pending(false)
				_xc_pending_key = "c"
				_xc_pending_timer = XC_CHORD_DEBOUNCE
				_xc_pending_aim = _is_aim_held()
				_xc_pending_strong_released = false
		elif event.is_action_released("attack_weak"):
			if _xc_pending_key == "c":
				_flush_xc_pending(true)
		elif event.is_action_pressed("attack_strong"):
			if _xc_pending_key == "c":
				_trigger_xc_chord()
			else:
				if _xc_pending_key == "x":
					_flush_xc_pending(false)
				_xc_pending_key = "x"
				_xc_pending_timer = XC_CHORD_DEBOUNCE
				_xc_pending_aim = _is_aim_held()
				_xc_pending_strong_released = false
		elif event.is_action_released("attack_strong"):
			if _xc_pending_key == "x":
				_xc_pending_strong_released = true
				_flush_xc_pending(true)
			else:
				_queue_net_act("x_rel")
		elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
			_queue_net_act("awaken")
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
		try_activate_awakening()
		return
	if body_morph_id == "" and event.is_action_pressed("style_brawler"):
		try_tag_switch_mercenary(0)
	elif body_morph_id == "" and event.is_action_pressed("style_spy"):
		try_tag_switch_mercenary(1)
	elif body_morph_id == "" and event.is_action_pressed("style_esper"):
		try_tag_switch_mercenary(2)
	elif body_morph_id == "" and event.is_action_pressed("style_wind"):
		try_tag_switch_mercenary(3)
	elif body_morph_id == "" and event.is_action_pressed("equip_gauntlet"):
		if training_infinite_mp and can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	elif body_morph_id == "" and event.is_action_pressed("equip_blade"):
		if training_infinite_mp and can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.CYBER_BLADE)
	elif body_morph_id == "" and event.is_action_pressed("equip_hammer"):
		if training_infinite_mp and can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.GRAVITY_HAMMER)
	elif body_morph_id == "" and event.is_action_pressed("equip_lightning"):
		if training_infinite_mp and can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.LIGHTNING_CLAW)
	elif body_morph_id == "" and event.is_action_pressed("equip_katana"):
		if training_infinite_mp and can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.WIND_KATANA)
	elif body_morph_id == "" and event.is_action_pressed("equip_rubber"):
		if training_infinite_mp and can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.RUBBER_FIST)
	elif body_morph_id == "" and event.is_action_pressed("equip_rasengan"):
		if training_infinite_mp and can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.RASENGAN_SCROLL)
	elif body_morph_id == "" and event.is_action_pressed("equip_magma"):
		if training_infinite_mp and can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_MAGMA)
	elif body_morph_id == "" and event.is_action_pressed("equip_ice"):
		if training_infinite_mp and can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_ICE)
	elif body_morph_id == "" and event.is_action_pressed("equip_light"):
		if training_infinite_mp and can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_LIGHT)
	elif event.is_action_pressed("jump"):
		if _is_aim_held() and body_morph_id != "":
			try_aqua_rising_launch()
		else:
			try_jump()
	elif event.is_action_pressed("grab"):
		try_grab()
	elif event.is_action_pressed("attack_weak"):
		if state == State.ATTACK and not _is_airborne_now() and not _is_aim_held() and _attack_elapsed > XC_GUARD_GRACE:
			# Mid-combo ground C tap: fire/buffer immediately with 0ms debounce for snappy Lost Saga rapid combo feel!
			_xc_pending_key = ""
			_xc_pending_timer = 0.0
			try_weak_attack()
		elif _xc_pending_key == "x":
			_trigger_xc_chord()
		elif state == State.CHARGING and _charge_elapsed <= XC_GUARD_GRACE and Input.is_action_pressed("attack_strong"):
			_trigger_xc_chord()
		else:
			if _xc_pending_key == "c":
				_flush_xc_pending(false)
			_xc_pending_key = "c"
			_xc_pending_timer = XC_CHORD_DEBOUNCE
			_xc_pending_aim = _is_aim_held()
			_xc_pending_strong_released = false
	elif event.is_action_released("attack_weak"):
		if _xc_pending_key == "c":
			_flush_xc_pending(true)
	elif event.is_action_pressed("attack_strong"):
		if state == State.ATTACK and not _is_airborne_now() and not _is_aim_held() and _attack_elapsed > XC_GUARD_GRACE:
			# Mid-combo ground X tap (e.g. fast C->X branch): fire/buffer immediately with 0ms debounce!
			_xc_pending_key = ""
			_xc_pending_timer = 0.0
			try_strong_attack()
		elif _xc_pending_key == "c":
			_trigger_xc_chord()
		else:
			if _xc_pending_key == "x":
				_flush_xc_pending(false)
			_xc_pending_key = "x"
			_xc_pending_timer = XC_CHORD_DEBOUNCE
			_xc_pending_aim = _is_aim_held()
			_xc_pending_strong_released = false
	elif event.is_action_released("attack_strong"):
		if _xc_pending_key == "x":
			_xc_pending_strong_released = true
			_flush_xc_pending(true)
		elif state == State.CHARGING:
			_charge_started_via_input = false
			release_charge_strong()

func _physics_process(delta: float) -> void:
	if _last_tap_timer > 0.0:
		_last_tap_timer -= delta
		if _last_tap_timer <= 0.0:
			_last_tap_action = ""

	if not is_dead_or_respawning and not input_blocked:
		if _xc_pending_key != "":
			if _is_xc_chord_held():
				_trigger_xc_chord()
			else:
				_xc_pending_timer -= delta
				if _xc_pending_timer <= 0.0:
					_flush_xc_pending(false)
		if _is_aim_held():
			if not net_client_puppet and state in [State.IDLE, State.MOVE, State.AIMING]:
				update_aim_lock_on(delta)
		else:
			set_aim_visual(false)

		var mv_len_sq := _get_desired_move_vector().length_squared()
		if _is_aim_held() or state in [State.STUNNED, State.DOWNED, State.DEAD, State.AIMING]:
			_double_tap_dash_active = false
			_dash_grace_timer = 0.0
		elif mv_len_sq > 0.01:
			_dash_grace_timer = DASH_RELEASE_GRACE
		elif _dash_grace_timer > 0.0:
			_dash_grace_timer = maxf(0.0, _dash_grace_timer - delta)
			if _dash_grace_timer <= 0.0:
				_double_tap_dash_active = false
		else:
			_double_tap_dash_active = false

		if net_client_puppet:
			_net_send_accum += delta
			if _net_send_accum >= NET_INPUT_INTERVAL:
				_flush_net_input()
		else:
			if state != State.CHARGING:
				_charge_started_via_input = false
			elif _charge_started_via_input and not Input.is_action_pressed("attack_strong") and not _is_xc_chord_held() and not _touch_strong_held:
				_charge_started_via_input = false
				release_charge_strong()
			if _is_guard_held():
				try_guard(true)
			elif state == State.GUARD:
				try_guard(false)
	else:
		_xc_pending_key = ""
		_xc_pending_timer = 0.0
		_xc_pending_aim = false
		_xc_pending_strong_released = false
		_double_tap_dash_active = false
		_dash_grace_timer = 0.0
		_last_tap_action = ""
		_last_tap_timer = 0.0
		if (is_dead_or_respawning or (input_blocked and not _was_input_blocked)) and state == State.CHARGING:
			state = State.IDLE
		set_aim_visual(false)
	_was_input_blocked = input_blocked
	super._physics_process(delta)

func _get_desired_move_vector() -> Vector3:
	if input_blocked:
		return Vector3.ZERO
	var x := Input.get_axis("move_left", "move_right") + touch_move_vec.x
	var z := Input.get_axis("move_up", "move_down") + touch_move_vec.y
	if not (is_finite(x) and is_finite(z)):
		return Vector3.ZERO
	var dir := Vector3(x, 0.0, z)
	if dir.length_squared() > 1.0:
		dir = dir.normalized()
	return dir

func _is_aiming() -> bool:
	return _is_aim_held()

func _is_dash_held() -> bool:
	if input_blocked or _is_aim_held():
		return false
	var dash_intent := Input.is_action_pressed("dash") or _double_tap_dash_active or touch_dash_held
	if not dash_intent:
		return false
	if _get_desired_move_vector().length_squared() > 0.01:
		return true
	var in_dash_grace := (state == State.DASH or (net_client_puppet and _double_tap_dash_active))
	return in_dash_grace and _dash_grace_timer > 0.0

func _is_guard_held() -> bool:
	if input_blocked:
		return false
	var grounded := _is_client_grounded() if net_client_puppet else (not _is_airborne_now())
	return grounded and not _is_aim_held() and not (state in [State.DASH, State.BRAKE]) and (_is_xc_chord_held() or touch_guard_held)
