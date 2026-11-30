class_name EnemyAIFighter
extends FighterBase

enum AIState {
	IDLE,
	CHASE,
	ATTACK,
	GUARD,
	STUNNED,
}

const DASH_CHASE_DIST := 4.0
const LOW_GUARD_THRESHOLD := 30.0

var ai_state: AIState = AIState.IDLE
var _ai_move_dir: Vector3 = Vector3.ZERO
var _ai_guard_timer: float = 0.0
var _ai_attack_cooldown: float = 0.6
var _ai_combo_remaining: int = 0
var _ai_combo_step_timer: float = 0.0
var _ai_react_cooldown: float = 0.0
var _ai_evade_timer: float = 0.0
var _ai_evade_dir: Vector3 = Vector3.ZERO

func _ready() -> void:
	style_id = CharacterStyleData.StyleId.AI_ENEMY
	accessory_id = CharacterStyleData.AccessoryId.FLAME_GAUNTLET
	super._ready()
	# Remove fusion accessory visuals on AI enemy so it remains a distinct clean red capsule
	for child in left_hand_attach.get_children():
		if child != held_item_visual:
			child.queue_free()
	for child in right_hand_attach.get_children():
		if child != held_item_visual:
			child.queue_free()

func _physics_process(delta: float) -> void:
	_update_ai_brain(delta)
	super._physics_process(delta)

func _update_ai_brain(delta: float) -> void:
	if is_dead_or_respawning or state == State.DEAD:
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		is_dashing = false
		return

	if state in [State.HITSTUN, State.AIRBORNE, State.KNOCKDOWN, State.WAKEUP_ROLL]:
		ai_state = AIState.STUNNED
		_ai_combo_remaining = 0
		is_dashing = false
		if state == State.KNOCKDOWN and _knockdown_timer <= 0.12:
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
		is_dashing = false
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
			# Guard gauge low (<= 30): drop guard and evade via jump or movement!
			ai_state = AIState.IDLE
			try_guard(false)
			_start_low_guard_evasion()
			return
		_ai_guard_timer -= delta
		_ai_move_dir = Vector3.ZERO
		if _ai_guard_timer <= 0.0:
			ai_state = AIState.IDLE
			try_guard(false)
		else:
			try_guard(true)
		return

	if not is_instance_valid(opponent) or opponent.is_dead_or_respawning:
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		is_dashing = false
		return

	var to_player := opponent.global_position - global_position
	var flat_to_player := Vector3(to_player.x, 0.0, to_player.z)
	var flat_dist := flat_to_player.length()

	# Ongoing evasive movement after dropping low guard
	if _ai_evade_timer > 0.0:
		_ai_evade_timer -= delta
		ai_state = AIState.CHASE
		if ArenaBuilder.is_position_near_open_edge(global_position + _ai_evade_dir * 1.4, 1.3):
			_ai_evade_dir = Vector3(-global_position.x, 0.0, -global_position.z).normalized()
		_ai_move_dir = _ai_evade_dir
		return

	# 30% chance to guard when player attacks close by (only if guard_hp > 30)
	if _ai_react_cooldown <= 0.0 and flat_dist <= 3.3 and opponent.state in [State.ATTACK, State.CHASE_DASH]:
		_ai_react_cooldown = 0.85
		if randf() < 0.30 and is_on_floor() and state in [State.IDLE, State.MOVE]:
			if guard_hp > LOW_GUARD_THRESHOLD and not _is_guard_crushed:
				ai_state = AIState.GUARD
				_ai_guard_timer = randf_range(0.55, 0.85)
				_ai_combo_remaining = 0
				_ai_move_dir = Vector3.ZERO
				is_dashing = false
				try_guard(true)
				return
			else:
				_start_low_guard_evasion()
				return

	# Execute ongoing 3-hit weak combo
	if _ai_combo_remaining > 0:
		ai_state = AIState.ATTACK
		_ai_move_dir = Vector3.ZERO
		is_dashing = false
		_ai_combo_step_timer -= delta
		if _ai_combo_step_timer <= 0.0:
			_ai_combo_remaining -= 1
			_ai_combo_step_timer = 0.25
			try_weak_attack()
		return

	# While dashing toward player, occasionally attempt Dash X (Guard Break) or Dash C!
	if is_dashing and flat_dist <= 3.4 and flat_dist >= 1.5 and absf(to_player.y) <= 1.8 and _ai_attack_cooldown <= 0.0 and state in [State.IDLE, State.MOVE]:
		var break_chance := 0.70 if opponent.state == State.GUARD else 0.35
		if randf() < break_chance:
			ai_state = AIState.ATTACK
			_ai_move_dir = Vector3.ZERO
			if flat_to_player.length_squared() > 0.001:
				facing_dir = flat_to_player.normalized()
			try_strong_attack() # Triggers dash_strong (Guard Break) since is_dashing == true!
			_ai_attack_cooldown = 1.35
			return
		elif randf() < 0.45:
			ai_state = AIState.ATTACK
			_ai_move_dir = Vector3.ZERO
			if flat_to_player.length_squared() > 0.001:
				facing_dir = flat_to_player.normalized()
			try_weak_attack() # Triggers dash_weak
			_ai_attack_cooldown = 1.05
			return

	# Within normal melee attack range (do not waste swings on downed/invincible opponent)
	if flat_dist <= 2.15 and absf(to_player.y) <= 1.8 and _ai_attack_cooldown <= 0.0 and state in [State.IDLE, State.MOVE] and opponent.state != State.KNOCKDOWN and not opponent.is_invincible():
		ai_state = AIState.ATTACK
		_ai_move_dir = Vector3.ZERO
		is_dashing = false
		if flat_to_player.length_squared() > 0.001:
			facing_dir = flat_to_player.normalized()
		if randf() < 0.68:
			# 3-hit weak combo
			_ai_combo_remaining = 2
			_ai_combo_step_timer = 0.25
			try_weak_attack()
			_ai_attack_cooldown = 1.15
		else:
			# Strong attack
			try_strong_attack()
			_ai_attack_cooldown = 1.25
		return

	# Otherwise CHASE player (using Dash when >= 4.0m away!) while avoiding open edges
	if flat_dist > 1.65:
		ai_state = AIState.CHASE
		var desired := flat_to_player.normalized()
		var probe := global_position + desired * 1.5
		if ArenaBuilder.is_position_near_open_edge(probe, 1.3):
			desired = Vector3(-global_position.x, 0.0, -global_position.z).normalized()
			is_dashing = false
		elif flat_dist >= DASH_CHASE_DIST and is_on_floor():
			is_dashing = true
		_ai_move_dir = desired

		# Jump onto platform if player is higher up
		if to_player.y > 1.2 and flat_dist < 5.5 and is_on_floor():
			try_jump()
	else:
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		is_dashing = false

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
	var away := _compute_safe_evade_dir()
	_ai_evade_dir = away
	_ai_move_dir = away
	if randf() < 0.50 and is_on_floor():
		try_jump()

func _get_desired_move_vector() -> Vector3:
	return _ai_move_dir

func _is_guard_held() -> bool:
	return ai_state == AIState.GUARD
