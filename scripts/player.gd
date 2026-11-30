class_name PlayerFighter
extends FighterBase

const DOUBLE_TAP_WINDOW := 0.28
const XC_GUARD_GRACE := 0.09

var _last_tap_action: String = ""
var _last_tap_timer: float = 0.0
var _double_tap_dash_active: bool = false

func _ready() -> void:
	style_id = CharacterStyleData.StyleId.BRAWLER
	accessory_id = CharacterStyleData.AccessoryId.FLAME_GAUNTLET
	super._ready()

func _is_xc_chord_held() -> bool:
	return Input.is_action_pressed("attack_weak") and Input.is_action_pressed("attack_strong")

func _unhandled_input(event: InputEvent) -> void:
	if is_dead_or_respawning:
		return

	# Double-tap any movement key (within 0.28s) to start classic GetAmped Dash!
	for move_act in ["move_left", "move_right", "move_up", "move_down"]:
		if event.is_action_pressed(move_act, false):
			if _last_tap_action == move_act and _last_tap_timer > 0.0:
				_double_tap_dash_active = true
				_last_tap_timer = 0.0
				start_dash()
			else:
				_last_tap_action = move_act
				_last_tap_timer = DOUBLE_TAP_WINDOW
			break

	if event.is_action_pressed("dash", false):
		start_dash()

	# Classic GetAmped X+C simultaneous chord:
	# - In Air (V+XC) or Dashing (D+XC): trigger context Special!
	# - Standing/Walking: Guard! (Even if one key arrived 1-5 frames early, convert smoothly.)
	if (event.is_action_pressed("attack_weak", false) or event.is_action_pressed("attack_strong", false)) and _is_xc_chord_held():
		if not is_on_floor():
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

	if event.is_action_pressed("style_brawler"):
		try_tag_style(CharacterStyleData.StyleId.BRAWLER)
	elif event.is_action_pressed("style_spy"):
		try_tag_style(CharacterStyleData.StyleId.SPY)
	elif event.is_action_pressed("style_esper"):
		try_tag_style(CharacterStyleData.StyleId.ESPER)
	elif event.is_action_pressed("equip_gauntlet"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	elif event.is_action_pressed("equip_blade"):
		if can_swap_loadout():
			equip_accessory(CharacterStyleData.AccessoryId.CYBER_BLADE)
	elif event.is_action_pressed("jump"):
		try_jump()
	elif event.is_action_pressed("grab"):
		try_grab()
	elif event.is_action_pressed("attack_weak"):
		try_weak_attack()
	elif event.is_action_pressed("attack_strong"):
		if _guard_counter_timer > 0.0 and mp >= GUARD_COUNTER_MP_COST and state in [State.GUARD, State.IDLE, State.MOVE]:
			try_strong_attack()
		elif can_start_charge_strong():
			start_charge_strong()
		else:
			try_strong_attack()
	elif event.is_action_released("attack_strong"):
		if state == State.CHARGING:
			release_charge_strong()
	elif event.is_action_pressed("skill_special"):
		try_special_skill()

func _physics_process(delta: float) -> void:
	if _last_tap_timer > 0.0:
		_last_tap_timer -= delta
		if _last_tap_timer <= 0.0:
			_last_tap_action = ""

	if not is_dead_or_respawning:
		if _get_desired_move_vector().length_squared() <= 0.01:
			_double_tap_dash_active = false
		if _is_guard_held():
			try_guard(true)
		elif state == State.GUARD:
			try_guard(false)
	super._physics_process(delta)

func _get_desired_move_vector() -> Vector3:
	var x := Input.get_axis("move_left", "move_right")
	var z := Input.get_axis("move_up", "move_down")
	var dir := Vector3(x, 0.0, z)
	if dir.length_squared() > 1.0:
		dir = dir.normalized()
	return dir

func _is_dash_held() -> bool:
	var moving := _get_desired_move_vector().length_squared() > 0.01
	return moving and (Input.is_action_pressed("dash") or _double_tap_dash_active)

func _is_guard_held() -> bool:
	return is_on_floor() and not (state in [State.DASH, State.BRAKE]) and _is_xc_chord_held()
