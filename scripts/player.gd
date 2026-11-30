class_name PlayerFighter
extends FighterBase

func _ready() -> void:
	style_id = CharacterStyleData.StyleId.BRAWLER
	accessory_id = CharacterStyleData.AccessoryId.FLAME_GAUNTLET
	super._ready()

func _unhandled_input(event: InputEvent) -> void:
	if is_dead_or_respawning:
		return

	if event.is_action_pressed("style_brawler"):
		apply_style(CharacterStyleData.StyleId.BRAWLER, false)
	elif event.is_action_pressed("style_spy"):
		apply_style(CharacterStyleData.StyleId.SPY, false)
	elif event.is_action_pressed("style_esper"):
		apply_style(CharacterStyleData.StyleId.ESPER, false)
	elif event.is_action_pressed("equip_gauntlet"):
		equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	elif event.is_action_pressed("equip_blade"):
		equip_accessory(CharacterStyleData.AccessoryId.CYBER_BLADE)
	elif event.is_action_pressed("jump"):
		try_jump()
	elif event.is_action_pressed("attack_weak"):
		try_weak_attack()
	elif event.is_action_pressed("attack_strong"):
		try_strong_attack()
	elif event.is_action_pressed("skill_special"):
		try_special_skill()

func _physics_process(delta: float) -> void:
	if not is_dead_or_respawning:
		if Input.is_action_pressed("guard"):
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

func _is_guard_held() -> bool:
	return Input.is_action_pressed("guard")
