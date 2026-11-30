class_name PlayerFighter
extends FighterBase

const DOUBLE_TAP_WINDOW := 0.25
const MOVE_ACTIONS := ["move_left", "move_right", "move_up", "move_down"]

var _last_tap_action: String = ""
var _tap_elapsed: float = 1.0

func _ready() -> void:
	style_id = CharacterStyleData.StyleId.BRAWLER
	accessory_id = CharacterStyleData.AccessoryId.FLAME_GAUNTLET
	super._ready()

func reset_for_match(spawn_pos: Vector3, face_dir: Vector3) -> void:
	_last_tap_action = ""
	_tap_elapsed = 1.0
	super.reset_for_match(spawn_pos, face_dir)

func _unhandled_input(event: InputEvent) -> void:
	if is_dead_or_respawning:
		return

	if not event.is_echo():
		for act in MOVE_ACTIONS:
			if event.is_action_pressed(act):
				_handle_direction_tap(act)
				break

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

func _handle_direction_tap(action_name: String) -> void:
	if _last_tap_action == action_name and _tap_elapsed <= DOUBLE_TAP_WINDOW:
		if state in [State.IDLE, State.MOVE]:
			is_dashing = true
			_dash_trail_timer = 0.0
			VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), style_cfg.get("visor_color", Color(0.88, 0.92, 1.0)))
		_last_tap_action = ""
		_tap_elapsed = 1.0
	else:
		_last_tap_action = action_name
		_tap_elapsed = 0.0

func _physics_process(delta: float) -> void:
	_tap_elapsed += delta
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
