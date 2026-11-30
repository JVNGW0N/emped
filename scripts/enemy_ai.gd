class_name EnemyAIFighter
extends FighterBase

enum AIState {
	IDLE,
	CHASE,
	ATTACK,
	GUARD,
	STUNNED,
}

var ai_state: AIState = AIState.IDLE
var _ai_move_dir: Vector3 = Vector3.ZERO
var _ai_guard_timer: float = 0.0
var _ai_attack_cooldown: float = 0.6
var _ai_combo_remaining: int = 0
var _ai_combo_step_timer: float = 0.0
var _ai_react_cooldown: float = 0.0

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
		return

	if state == State.STUNNED:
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

	if not is_instance_valid(opponent) or opponent.is_dead_or_respawning:
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		return

	var to_player := opponent.global_position - global_position
	var flat_to_player := Vector3(to_player.x, 0.0, to_player.z)
	var flat_dist := flat_to_player.length()

	# 30% chance to guard when player attacks close by
	if _ai_react_cooldown <= 0.0 and flat_dist <= 3.3 and opponent.state in [State.ATTACK, State.CHASE_DASH]:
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
	if flat_dist <= 2.15 and absf(to_player.y) <= 1.8 and _ai_attack_cooldown <= 0.0 and state in [State.IDLE, State.MOVE]:
		ai_state = AIState.ATTACK
		_ai_move_dir = Vector3.ZERO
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

	# Otherwise CHASE player while avoiding open edges
	if flat_dist > 1.65:
		ai_state = AIState.CHASE
		var desired := flat_to_player.normalized()
		# Check if stepping toward player walks off an open Ring-Out edge
		var probe := global_position + desired * 1.5
		if ArenaBuilder.is_position_near_open_edge(probe, 1.3):
			# Steer safely inward toward center instead of walking off cliff
			desired = Vector3(-global_position.x, 0.0, -global_position.z).normalized()
		_ai_move_dir = desired

		# Jump onto platform if player is higher up
		if to_player.y > 1.2 and flat_dist < 5.5 and is_on_floor():
			try_jump()
	else:
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO

func _get_desired_move_vector() -> Vector3:
	return _ai_move_dir

func _is_guard_held() -> bool:
	return ai_state == AIState.GUARD
