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

const DASH_CHASE_DIST := 4.0
const LOW_GUARD_THRESHOLD := 30.0

var ai_state: AIState = AIState.IDLE
var brain_mode: BrainMode = BrainMode.FIGHT
var custom_display_name: String = ""
var strip_accessory_visuals: bool = false

var _ai_move_dir: Vector3 = Vector3.ZERO
var _ai_dash_want: bool = false
var _ai_guard_timer: float = 0.0
var _ai_attack_cooldown: float = 0.6
var _ai_combo_remaining: int = 0
var _ai_combo_step_timer: float = 0.0
var _ai_react_cooldown: float = 0.0
var _ai_evade_timer: float = 0.0
var _ai_evade_dir: Vector3 = Vector3.ZERO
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
		_ai_dash_want = false
		return

	# HQ Training Dummy modes: auto-heal after 2.2s out of stun
	if brain_mode != BrainMode.FIGHT:
		_ai_dash_want = false
		if state in [State.STUNNED, State.DOWNED, State.WAKEUP_ROLL]:
			_dummy_heal_timer = 2.2
			ai_state = AIState.STUNNED
			_ai_move_dir = Vector3.ZERO
			return
		if hp < max_hp:
			_dummy_heal_timer -= delta
			if _dummy_heal_timer <= 0.0:
				hp = max_hp
				guard_hp = max_guard_hp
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
			guard_hp = max_guard_hp # Training guard dummy stays ready for guard-break/counter practice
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

	if state in [State.STUNNED, State.DOWNED, State.WAKEUP_ROLL]:
		ai_state = AIState.STUNNED
		_ai_combo_remaining = 0
		_ai_dash_want = false
		if state == State.DOWNED and _hitstun_timer <= 0.14:
			# Pick a safe Wake-up Roll direction (~65% chance) right as AI stands up
			if _ai_move_dir.length_squared() <= 0.01 and randf() < 0.65:
				_ai_move_dir = _compute_safe_evade_dir()
		else:
			_ai_move_dir = Vector3.ZERO
		return

	if _ai_attack_cooldown > 0.0:
		_ai_attack_cooldown -= delta
	if _ai_react_cooldown > 0.0:
		_ai_react_cooldown -= delta

	# Edge / Ring-Out avoidance takes highest priority when near open cliff!
	if ArenaBuilder.is_position_near_open_edge(global_position, 2.0):
		ai_state = AIState.CHASE
		_ai_dash_want = false
		try_guard(false)
		var to_center := Vector3(-global_position.x, 0.0, -global_position.z)
		if to_center.length_squared() > 0.01:
			_ai_move_dir = to_center.normalized()
		if not is_on_floor() and global_position.y < 0.2:
			try_jump()
		return

	# Guard timer & low-guard evasion check
	if ai_state == AIState.GUARD:
		if guard_hp <= LOW_GUARD_THRESHOLD:
			ai_state = AIState.IDLE
			try_guard(false)
			_start_low_guard_evasion()
			return
		_ai_guard_timer -= delta
		_ai_move_dir = Vector3.ZERO
		_ai_dash_want = false
		if _ai_guard_timer <= 0.0:
			ai_state = AIState.IDLE
			try_guard(false)
		else:
			try_guard(true)
		return

	# Multi-fighter FFA / Team target selection: pick nearest hostile fighter!
	var active_target := _find_nearest_enemy(35.0)
	if not is_instance_valid(active_target):
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		_ai_dash_want = false
		return
	opponent = active_target

	var to_target := active_target.global_position - global_position
	var flat_to_target := Vector3(to_target.x, 0.0, to_target.z)
	var flat_dist := flat_to_target.length()

	# Ongoing evasive movement after dropping low guard
	if _ai_evade_timer > 0.0:
		_ai_evade_timer -= delta
		ai_state = AIState.CHASE
		_ai_dash_want = false
		if ArenaBuilder.is_position_near_open_edge(global_position + _ai_evade_dir * 1.4, 1.3):
			_ai_evade_dir = Vector3(-global_position.x, 0.0, -global_position.z).normalized()
		_ai_move_dir = _ai_evade_dir
		return

	# 30% chance to guard when opponent attacks close by (only if guard_hp > 30)
	if _ai_react_cooldown <= 0.0 and flat_dist <= 3.3 and active_target.state in [State.ATTACK, State.CHASE_DASH]:
		_ai_react_cooldown = 0.85
		if randf() < 0.30 and is_on_floor() and state in [State.IDLE, State.MOVE, State.DASH]:
			if guard_hp > LOW_GUARD_THRESHOLD and not _is_guard_crushed:
				ai_state = AIState.GUARD
				_ai_guard_timer = randf_range(0.55, 0.85)
				_ai_combo_remaining = 0
				_ai_move_dir = Vector3.ZERO
				_ai_dash_want = false
				try_guard(true)
				return
			else:
				_start_low_guard_evasion()
				return

	# Execute ongoing 3-hit weak combo
	if _ai_combo_remaining > 0:
		ai_state = AIState.ATTACK
		_ai_move_dir = Vector3.ZERO
		_ai_dash_want = false
		_ai_combo_step_timer -= delta
		if _ai_combo_step_timer <= 0.0:
			_ai_combo_remaining -= 1
			_ai_combo_step_timer = 0.25
			try_weak_attack()
		return

	# While dashing toward opponent, occasionally attempt Dash X or Dash C!
	if state == State.DASH and flat_dist <= 3.4 and flat_dist >= 1.5 and absf(to_target.y) <= 1.8 and _ai_attack_cooldown <= 0.0 and active_target.state != State.DOWNED and not active_target.is_invincible():
		var break_chance := 0.65 if active_target.state == State.GUARD else 0.30
		if randf() < break_chance:
			ai_state = AIState.ATTACK
			_ai_move_dir = Vector3.ZERO
			if flat_to_target.length_squared() > 0.001:
				facing_dir = flat_to_target.normalized()
			try_strong_attack()
			_ai_dash_want = false
			_ai_attack_cooldown = 1.35
			return
		elif randf() < 0.45:
			ai_state = AIState.ATTACK
			_ai_move_dir = Vector3.ZERO
			if flat_to_target.length_squared() > 0.001:
				facing_dir = flat_to_target.normalized()
			try_weak_attack()
			_ai_dash_want = false
			_ai_attack_cooldown = 1.05
			return

	# Within attack range (do not waste swings on downed/invincible opponent)
	if flat_dist <= 2.2 and absf(to_target.y) <= 1.8 and _ai_attack_cooldown <= 0.0 and state in [State.IDLE, State.MOVE, State.DASH] and active_target.state != State.DOWNED and not active_target.is_invincible():
		ai_state = AIState.ATTACK
		_ai_move_dir = Vector3.ZERO
		_ai_dash_want = false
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

	# Otherwise CHASE target (using Dash when >= 4.0m away!) while avoiding open edges
	if flat_dist > 1.65:
		ai_state = AIState.CHASE
		var desired := flat_to_target.normalized()
		var probe := global_position + desired * 1.5
		if ArenaBuilder.is_position_near_open_edge(probe, 1.3):
			desired = Vector3(-global_position.x, 0.0, -global_position.z).normalized()
			_ai_dash_want = false
		elif flat_dist >= DASH_CHASE_DIST and is_on_floor():
			_ai_dash_want = true
		_ai_move_dir = desired

		if to_target.y > 1.2 and flat_dist < 5.5 and is_on_floor():
			try_jump()
	else:
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		_ai_dash_want = false

func _compute_safe_evade_dir() -> Vector3:
	var away := Vector3.BACK
	if is_instance_valid(opponent):
		var delta_vec := global_position - opponent.global_position
		delta_vec.y = 0.0
		if delta_vec.length_squared() > 0.001:
			var side := Vector3(-delta_vec.z, 0.0, delta_vec.x).normalized() * (-1.0 if randf() < 0.5 else 1.0)
			away = (delta_vec.normalized() * 0.7 + side * 0.7).normalized()
	if ArenaBuilder.is_position_near_open_edge(global_position + away * 1.6, 1.4):
		away = Vector3(-global_position.x, 0.0, -global_position.z).normalized()
	return away

func _start_low_guard_evasion() -> void:
	_ai_evade_timer = 0.55
	_ai_dash_want = false
	var away := _compute_safe_evade_dir()
	_ai_evade_dir = away
	_ai_move_dir = away
	if randf() < 0.50 and is_on_floor():
		try_jump()

func _get_desired_move_vector() -> Vector3:
	return _ai_move_dir

func _is_dash_held() -> bool:
	return _ai_dash_want

func _is_guard_held() -> bool:
	return ai_state == AIState.GUARD
