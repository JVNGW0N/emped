class_name PlayerFighter
extends FighterBase

signal net_input_packet(pkt: Dictionary)

const DOUBLE_TAP_WINDOW := 0.28
const XC_GUARD_GRACE := 0.09
const Z_TAP_SPECIAL_MAX := 0.24
const NET_INPUT_INTERVAL := 0.033

var input_blocked: bool = false

var _last_tap_action: String = ""
var _last_tap_timer: float = 0.0
var _double_tap_dash_active: bool = false
var _z_hold_elapsed: float = 0.0
var _z_used_combo: bool = false
var _net_queued_acts: Array[String] = []
var _net_send_accum: float = 0.0

func _ready() -> void:
	style_id = CharacterStyleData.StyleId.BRAWLER
	accessory_id = CharacterStyleData.AccessoryId.FLAME_GAUNTLET
	super._ready()

func _is_xc_chord_held() -> bool:
	return Input.is_action_pressed("attack_weak") and Input.is_action_pressed("attack_strong")

func _is_aim_held() -> bool:
	return not input_blocked and Input.is_action_pressed("skill_special")

func _queue_net_act(act_name: String) -> void:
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

func _unhandled_input(event: InputEvent) -> void:
	if is_dead_or_respawning or input_blocked:
		return

	# Double-tap any movement key (within 0.28s) to start classic GetAmped Dash (disabled while aiming!)
	if not _is_aim_held():
		for move_act in ["move_left", "move_right", "move_up", "move_down"]:
			if event.is_action_pressed(move_act, false):
				if _last_tap_action == move_act and _last_tap_timer > 0.0:
					_double_tap_dash_active = true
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
		if net_client_puppet:
			_queue_net_act("dash")
		else:
			start_dash()

	# Z Aiming press / release (Authentic GetAmped: holding Z enters stationary aiming cursor mode; releasing Z NEVER misfires MP!)
	if event.is_action_pressed("skill_special", false):
		_z_hold_elapsed = 0.0
		_z_used_combo = false
		if _is_xc_chord_held():
			_z_used_combo = true
			if net_client_puppet:
				_queue_net_act("special")
			else:
				try_special_skill()
		return
	elif event.is_action_released("skill_special"):
		_z_hold_elapsed = 0.0
		_z_used_combo = false
		return

	# Classic GetAmped X+C simultaneous chord:
	if (event.is_action_pressed("attack_weak", false) or event.is_action_pressed("attack_strong", false)) and _is_xc_chord_held():
		if net_client_puppet:
			if _is_aim_held() or global_position.y > 0.35 or state in [State.DASH, State.BRAKE]:
				_z_used_combo = true
				_queue_net_act("special")
			else:
				_queue_net_act("guard_on")
			return
		if _is_aim_held():
			_z_used_combo = true
			if state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE:
				_active_move = {}
				_special_mode = ""
				state = State.IDLE
			try_special_skill()
			return
		elif not is_on_floor():
			if state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE:
				_active_move = {}
				_special_mode = ""
				_buffered_input = ""
				state = State.MOVE
			try_special_skill()
			return
		elif state in [State.DASH, State.BRAKE]:
			try_special_skill()
			return
		elif state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE and _special_mode == "dash_attack":
			_active_move = {}
			_special_mode = ""
			_buffered_input = ""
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
				state = State.IDLE
				try_guard(true)
				return
			elif state in [State.IDLE, State.MOVE]:
				try_guard(true)
				return

	if net_client_puppet:
		if event.is_action_pressed("style_brawler"): _queue_net_act("tag_0")
		elif event.is_action_pressed("style_spy"): _queue_net_act("tag_1")
		elif event.is_action_pressed("style_esper"): _queue_net_act("tag_2")
		elif event.is_action_pressed("style_wind"): _queue_net_act("tag_4")
		elif event.is_action_pressed("equip_gauntlet"): _queue_net_act("acc_0")
		elif event.is_action_pressed("equip_blade"): _queue_net_act("acc_1")
		elif event.is_action_pressed("equip_hammer"): _queue_net_act("acc_2")
		elif event.is_action_pressed("equip_lightning"): _queue_net_act("acc_3")
		elif event.is_action_pressed("equip_katana"): _queue_net_act("acc_4")
		elif event.is_action_pressed("equip_rubber"): _queue_net_act("acc_5")
		elif event.is_action_pressed("equip_rasengan"): _queue_net_act("acc_6")
		elif event.is_action_pressed("equip_magma"): _queue_net_act("acc_7")
		elif event.is_action_pressed("equip_ice"): _queue_net_act("acc_8")
		elif event.is_action_pressed("equip_light"): _queue_net_act("acc_9")
		elif event.is_action_pressed("jump"): _queue_net_act("jump")
		elif event.is_action_pressed("grab"): _queue_net_act("grab")
		elif event.is_action_pressed("attack_weak"):
			if _is_aim_held():
				_z_used_combo = true
				_queue_net_act("aim_c")
			else:
				_queue_net_act("c")
		elif event.is_action_pressed("attack_strong"):
			if _is_aim_held():
				_z_used_combo = true
				_queue_net_act("aim_x")
			else:
				_queue_net_act("x_charge")
		elif event.is_action_released("attack_strong"):
			_queue_net_act("x_rel")
		elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
			_queue_net_act("awaken")
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
		try_activate_awakening()
		return
	if event.is_action_pressed("style_brawler"):
		try_tag_style(CharacterStyleData.StyleId.BRAWLER)
	elif event.is_action_pressed("style_spy"):
		try_tag_style(CharacterStyleData.StyleId.SPY)
	elif event.is_action_pressed("style_esper"):
		try_tag_style(CharacterStyleData.StyleId.ESPER)
	elif event.is_action_pressed("style_wind"):
		try_tag_style(CharacterStyleData.StyleId.WIND_SAMURAI)
	elif event.is_action_pressed("equip_gauntlet"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	elif event.is_action_pressed("equip_blade"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.CYBER_BLADE)
	elif event.is_action_pressed("equip_hammer"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.GRAVITY_HAMMER)
	elif event.is_action_pressed("equip_lightning"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.LIGHTNING_CLAW)
	elif event.is_action_pressed("equip_katana"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.WIND_KATANA)
	elif event.is_action_pressed("equip_rubber"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.RUBBER_FIST)
	elif event.is_action_pressed("equip_rasengan"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.RASENGAN_SCROLL)
	elif event.is_action_pressed("equip_magma"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_MAGMA)
	elif event.is_action_pressed("equip_ice"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_ICE)
	elif event.is_action_pressed("equip_light"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_LIGHT)
	elif event.is_action_pressed("jump"):
		try_jump()
	elif event.is_action_pressed("grab"):
		try_grab()
	elif event.is_action_pressed("attack_weak"):
		if _is_aim_held() and is_on_floor():
			_z_used_combo = true
			try_aim_weak()
		else:
			try_weak_attack()
	elif event.is_action_pressed("attack_strong"):
		if _is_aim_held() and is_on_floor():
			_z_used_combo = true
			try_aim_strong()
		elif _guard_counter_timer > 0.0 and mp >= GUARD_COUNTER_MP_COST and state in [State.GUARD, State.IDLE, State.MOVE]:
			try_strong_attack()
		elif can_start_charge_strong():
			start_charge_strong()
		else:
			try_strong_attack()
	elif event.is_action_released("attack_strong"):
		if state == State.CHARGING:
			release_charge_strong()

func _physics_process(delta: float) -> void:
	if _last_tap_timer > 0.0:
		_last_tap_timer -= delta
		if _last_tap_timer <= 0.0:
			_last_tap_action = ""

	if not is_dead_or_respawning and not input_blocked:
		if _is_aim_held():
			_z_hold_elapsed += delta
			if not net_client_puppet:
				update_aim_lock_on(delta)
		else:
			set_aim_visual(false)

		if _get_desired_move_vector().length_squared() <= 0.01:
			_double_tap_dash_active = false

		if net_client_puppet:
			_net_send_accum += delta
			if _net_send_accum >= NET_INPUT_INTERVAL:
				_flush_net_input()
		else:
			if _is_guard_held():
				try_guard(true)
			elif state == State.GUARD:
				try_guard(false)
	else:
		set_aim_visual(false)
	super._physics_process(delta)

func _get_desired_move_vector() -> Vector3:
	if input_blocked:
		return Vector3.ZERO
	var x := Input.get_axis("move_left", "move_right")
	var z := Input.get_axis("move_up", "move_down")
	var dir := Vector3(x, 0.0, z)
	if dir.length_squared() > 1.0:
		dir = dir.normalized()
	return dir

func _is_aiming() -> bool:
	return _is_aim_held()

func _is_dash_held() -> bool:
	if input_blocked or _is_aim_held():
		return false
	var moving := _get_desired_move_vector().length_squared() > 0.01
	return moving and (Input.is_action_pressed("dash") or _double_tap_dash_active)

func _is_guard_held() -> bool:
	if input_blocked:
		return false
	return (is_on_floor() or net_client_puppet) and not _is_aim_held() and not (state in [State.DASH, State.BRAKE]) and _is_xc_chord_held()
