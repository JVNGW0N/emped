class_name EnemyAIFighter
extends FighterBase

enum AIState {
	IDLE,
	CHASE,
	ATTACK,
	GUARD,
	STUNNED,
}

enum BrainMode {
	FIGHT,
	DUMMY_IDLE,
	DUMMY_GUARD,
	DUMMY_ATTACK,
}

var ai_state: AIState = AIState.IDLE
var brain_mode: BrainMode = BrainMode.FIGHT
var custom_display_name: String = ""
var strip_accessory_visuals: bool = false

var _ai_move_dir: Vector3 = Vector3.ZERO
var _ai_guard_timer: float = 0.0
var _ai_attack_cooldown: float = 0.6
var _ai_combo_remaining: int = 0
var _ai_combo_step_timer: float = 0.0
var _ai_react_cooldown: float = 0.0
var _dummy_heal_timer: float = 0.0

func _ready() -> void:
	if style_cfg.is_empty():
		style_id = CharacterStyleData.StyleId.AI_ENEMY
	super._ready()
	if custom_display_name != "":
		fighter_name = custom_display_name
	if strip_accessory_visuals:
		for child in left_hand_attach.get_children():
			if child != held_item_visual:
				child.queue_free()
		for child in right_hand_attach.get_children():
			if child != held_item_visual:
				child.queue_free()

func set_brain_mode(mode: BrainMode) -> void:
	brain_mode = mode
	_ai_combo_remaining = 0
	_ai_move_dir = Vector3.ZERO
	if mode == BrainMode.DUMMY_GUARD:
		ai_state = AIState.GUARD
		try_guard(true)
	else:
		ai_state = AIState.IDLE
		try_guard(false)

func _physics_process(delta: float) -> void:
	if net_client_puppet:
		super._physics_process(delta)
		return
	_update_ai_brain(delta)
	super._physics_process(delta)

func _update_ai_brain(delta: float) -> void:
	if is_dead_or_respawning or state == State.DEAD:
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		return

	# HQ Training Dummy modes: auto-heal after 2.2s out of stun
	if brain_mode != BrainMode.FIGHT:
		if state in [State.STUNNED, State.DOWNED]:
			_dummy_heal_timer = 2.2
			ai_state = AIState.STUNNED
			_ai_move_dir = Vector3.ZERO
			return
		if hp < max_hp:
			_dummy_heal_timer -= delta
			if _dummy_heal_timer <= 0.0:
				hp = max_hp
				stats_changed.emit()

		var tgt := _find_nearest_enemy(16.0)
		if is_instance_valid(tgt):
			var to_t := tgt.global_position - global_position
			to_t.y = 0.0
			if to_t.length_squared() > 0.01:
				facing_dir = to_t.normalized()

		if brain_mode == BrainMode.DUMMY_IDLE:
			ai_state = AIState.IDLE
			_ai_move_dir = Vector3.ZERO
			try_guard(false)
			return
		elif brain_mode == BrainMode.DUMMY_GUARD:
			ai_state = AIState.GUARD
			_ai_move_dir = Vector3.ZERO
			if is_on_floor():
				try_guard(true)
			return
		elif brain_mode == BrainMode.DUMMY_ATTACK:
			_ai_attack_cooldown -= delta
			ai_state = AIState.IDLE
			_ai_move_dir = Vector3.ZERO
			try_guard(false)
			if is_instance_valid(tgt) and global_position.distance_to(tgt.global_position) <= 2.4 and _ai_attack_cooldown <= 0.0:
				_ai_attack_cooldown = 1.45
				try_weak_attack()
			return

	if state in [State.STUNNED, State.DOWNED]:
		ai_state = AIState.STUNNED
		_ai_combo_remaining = 0
		_ai_move_dir = Vector3.ZERO
		return

	if _ai_attack_cooldown > 0.0:
		_ai_attack_cooldown -= delta
	if _ai_react_cooldown > 0.0:
		_ai_react_cooldown -= delta

	# Guard timer handling
	if ai_state == AIState.GUARD:
		_ai_guard_timer -= delta
		_ai_move_dir = Vector3.ZERO
		if _ai_guard_timer <= 0.0:
			ai_state = AIState.IDLE
			try_guard(false)
		else:
			try_guard(true)
		return

	# Edge / Ring-Out avoidance takes highest priority when near open cliff!
	if ArenaBuilder.is_position_near_open_edge(global_position, 2.0):
		ai_state = AIState.CHASE
		var to_center := Vector3(-global_position.x, 0.0, -global_position.z)
		if to_center.length_squared() > 0.01:
			_ai_move_dir = to_center.normalized()
		if not is_on_floor() and global_position.y < 0.2:
			try_jump()
		return

	# Multi-fighter FFA / Team target selection: pick nearest hostile fighter!
	var active_target := _find_nearest_enemy(35.0)
	if not is_instance_valid(active_target):
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		return
	opponent = active_target

	var to_target := active_target.global_position - global_position
	var flat_to_target := Vector3(to_target.x, 0.0, to_target.z)
	var flat_dist := flat_to_target.length()

	# 30% chance to guard when opponent attacks close by
	if _ai_react_cooldown <= 0.0 and flat_dist <= 3.3 and active_target.state in [State.ATTACK, State.CHASE_DASH]:
		_ai_react_cooldown = 0.85
		if randf() < 0.30 and is_on_floor() and state in [State.IDLE, State.MOVE]:
			ai_state = AIState.GUARD
			_ai_guard_timer = randf_range(0.55, 0.85)
			_ai_combo_remaining = 0
			_ai_move_dir = Vector3.ZERO
			try_guard(true)
			return

	# Execute ongoing 3-hit weak combo
	if _ai_combo_remaining > 0:
		ai_state = AIState.ATTACK
		_ai_move_dir = Vector3.ZERO
		_ai_combo_step_timer -= delta
		if _ai_combo_step_timer <= 0.0:
			_ai_combo_remaining -= 1
			_ai_combo_step_timer = 0.25
			try_weak_attack()
		return

	# Within attack range
	if flat_dist <= 2.2 and absf(to_target.y) <= 1.8 and _ai_attack_cooldown <= 0.0 and state in [State.IDLE, State.MOVE, State.DASH]:
		ai_state = AIState.ATTACK
		_ai_move_dir = Vector3.ZERO
		if flat_to_target.length_squared() > 0.001:
			facing_dir = flat_to_target.normalized()
		var roll := randf()
		if roll < 0.18 and mp >= 25.0:
			try_special_skill()
			_ai_attack_cooldown = 1.6
		elif roll < 0.72:
			_ai_combo_remaining = 2
			_ai_combo_step_timer = 0.25
			try_weak_attack()
			_ai_attack_cooldown = 1.15
		else:
			try_strong_attack()
			_ai_attack_cooldown = 1.25
		return

	# Otherwise CHASE target while avoiding open edges
	if flat_dist > 1.65:
		ai_state = AIState.CHASE
		var desired := flat_to_target.normalized()
		var probe := global_position + desired * 1.5
		if ArenaBuilder.is_position_near_open_edge(probe, 1.3):
			desired = Vector3(-global_position.x, 0.0, -global_position.z).normalized()
		_ai_move_dir = desired

		if to_target.y > 1.2 and flat_dist < 5.5 and is_on_floor():
			try_jump()
	else:
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO

func _get_desired_move_vector() -> Vector3:
	return _ai_move_dir

func _is_guard_held() -> bool:
	return ai_state == AIState.GUARD
