class_name RemotePlayerFighter
extends FighterBase

# Host-side authoritative fighter driven by a remote client's network inputs.
# On clients, FighterBase.net_client_puppet = true mirrors Host snapshots cleanly.

var _rem_move: Vector3 = Vector3.ZERO
var _rem_dash_held: bool = false
var _rem_guard_held: bool = false
var _rem_aim_held: bool = false

func _ready() -> void:
	super._ready()

func apply_remote_input(pkt: Dictionary) -> void:
	if net_client_puppet or is_dead_or_respawning:
		return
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
		var act := str(act_raw)
		match act:
			"dash":
				start_dash()
			"jump":
				try_jump()
			"grab":
				try_grab()
			"c":
				try_weak_attack()
			"x":
				try_strong_attack()
			"x_charge":
				if can_start_charge_strong():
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
				try_special_skill()
			"guard_on":
				try_guard(true)
			"tag_0":
				try_tag_style(CharacterStyleData.StyleId.BRAWLER)
			"tag_1":
				try_tag_style(CharacterStyleData.StyleId.SPY)
			"tag_2":
				try_tag_style(CharacterStyleData.StyleId.ESPER)
			"tag_4":
				try_tag_style(CharacterStyleData.StyleId.WIND_SAMURAI)
			"acc_0":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
			"acc_1":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.CYBER_BLADE)
			"acc_2":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.GRAVITY_HAMMER)
			"acc_3":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.LIGHTNING_CLAW)
			"acc_4":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.WIND_KATANA)
			"acc_5":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.RUBBER_FIST)
			"acc_6":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.RASENGAN_SCROLL)
			"acc_7":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_MAGMA)
			"acc_8":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_ICE)
			"acc_9":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_LIGHT)
			"acc_10":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.OP_LAW)
			"acc_11":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.OP_SHANKS)
			"acc_12":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.NARUTO_ITACHI)
			"acc_13":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.NARUTO_PAIN)
			"acc_14":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.LOL_YASUO)
			"acc_15":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.LOL_LEESIN)
			"acc_16":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.LOL_ZED)
			"acc_17":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.LOL_LUX)
			"acc_18":
				if can_swap_loadout():
					equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
			"awaken":
				try_activate_awakening()

func _physics_process(delta: float) -> void:
	if not net_client_puppet and not is_dead_or_respawning:
		if _rem_aim_held:
			update_aim_lock_on(delta)
		else:
			set_aim_visual(false)
		if _rem_guard_held:
			try_guard(true)
		elif state == State.GUARD:
			try_guard(false)
	super._physics_process(delta)

func _get_desired_move_vector() -> Vector3:
	return _rem_move

func _is_aiming() -> bool:
	return _rem_aim_held

func _is_dash_held() -> bool:
	return not _rem_aim_held and _rem_move.length_squared() > 0.01 and _rem_dash_held

func _is_guard_held() -> bool:
	return is_on_floor() and not _rem_aim_held and not (state in [State.DASH, State.BRAKE]) and _rem_guard_held
