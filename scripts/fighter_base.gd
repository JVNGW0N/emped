class_name FighterBase
extends CharacterBody3D

signal stats_changed
signal ko_or_ringout(fighter: FighterBase, reason: String)
signal guard_crushed(fighter: FighterBase)

enum State {
	IDLE,
	MOVE,
	ATTACK,
	CHASE_DASH,
	THROW_WINDUP,
	THROW_RECOVERY,
	GUARD,
	HITSTUN,
	AIRBORNE,
	KNOCKDOWN,
	WAKEUP_ROLL,
	DEAD,
}

const BASE_SPEED := 7.2
const DASH_SPEED_MULT := 1.6
const BASE_JUMP := 11.2
const GRAVITY := 22.0
const SOFT_LOCK_RADIUS := 5.0
const THROW_LOCK_RADIUS := 12.0
const CHASE_STOP_DIST := 1.2
const ITEM_PICKUP_RADIUS := 1.5
const THROW_BRAKE_TIME := 0.15
const THROW_RECOVERY_TIME := 0.15
const INVINCIBLE_DURATION := 2.0
const WAKEUP_INVINCIBLE_DURATION := 0.6
const AIRBORNE_CHASE_GRACE := 0.35
const KNOCKDOWN_DURATION := 0.8
const WAKEUP_ROLL_DURATION := 0.28
const WAKEUP_ROLL_SPEED := 12.5
const MAX_GUARD_HP := 100.0
const GUARD_DRAIN_PER_SEC := 15.0
const GUARD_REGEN_PER_SEC := 20.0
const GUARD_CRUSH_STUN := 1.5

var fighter_name: String = "Fighter"
var style_id: CharacterStyleData.StyleId = CharacterStyleData.StyleId.BRAWLER
var style_cfg: Dictionary = {}
var accessory_id: CharacterStyleData.AccessoryId = CharacterStyleData.AccessoryId.FLAME_GAUNTLET
var accessory_cfg: Dictionary = {}

var max_hp: float = 100.0
var hp: float = 100.0
var max_mp: float = 100.0
var mp: float = 50.0
var max_guard_hp: float = MAX_GUARD_HP
var guard_hp: float = MAX_GUARD_HP
var stocks: int = 3

var state: State = State.IDLE
var facing_dir: Vector3 = Vector3.FORWARD
var opponent: FighterBase = null
var projectiles_parent: Node = null
var vfx_parent: Node = null

var is_dead_or_respawning: bool = false
var invincible_timer: float = 0.0
var wakeup_invincible_timer: float = 0.0
var is_dashing: bool = false
var _dash_trail_timer: float = 0.0
var _is_guard_crushed: bool = false

# Held field item
var held_item_type: int = -1 # -1 none, else FieldItem.ItemType
var held_item_durability: int = 0
var _throw_target: FighterBase = null

# Movement & Knockback
var knockback_vel: Vector3 = Vector3.ZERO
var _state_timer: float = 0.0
var _hitstun_timer: float = 0.0
var _airborne_elapsed: float = 0.0
var _airborne_left_floor: bool = false
var _airborne_chase_grace_timer: float = 0.0
var _knockdown_timer: float = 0.0
var _wakeup_roll_timer: float = 0.0
var _wakeup_roll_dir: Vector3 = Vector3.ZERO

# Attack / Combo tracking
var _active_move: Dictionary = {}
var _attack_elapsed: float = 0.0
var _attack_phase: String = "" # "windup", "active", "recovery"
var _attack_hit_done: bool = false
var _multi_hit_stage: int = 0
var _special_mode: String = "" # "", "flame_rush", "cyber_slash", "bat_swing", "air_dive", "esper_air_drop"
var _combo_step: int = 0
var _combo_kind: String = "" # "c", "x"
var _combo_reset_timer: float = 0.0
var _buffered_input: String = "" # "", "c", "x"

# Chase combo tracking
var _chase_target: FighterBase = null
var _chase_window_timer: float = 0.0
var _chase_kind: String = "" # "c", "x"
var _chase_step: int = 0
var _chase_elapsed: float = 0.0
var _chase_afterimage_timer: float = 0.0

# Visual hierarchy (VisualRoot/PlaceholderMesh for easy 3D model swap later)
var collision_shape: CollisionShape3D
var visual_root: Node3D
var placeholder_mesh: Node3D
var body_mesh: MeshInstance3D
var body_material: StandardMaterial3D
var visor_mesh: MeshInstance3D
var left_hand_attach: Node3D
var right_hand_attach: Node3D
var guard_shield: MeshInstance3D
var guard_shield_material: StandardMaterial3D
var held_item_visual: Node3D

func _ready() -> void:
	add_to_group("fighters")
	collision_layer = 2
	collision_mask = 1
	_ensure_hierarchy()
	apply_style(style_id, true)
	equip_accessory(accessory_id)

func _ensure_hierarchy() -> void:
	collision_shape = CollisionShape3D.new()
	var cap_shape := CapsuleShape3D.new()
	cap_shape.radius = 0.42
	cap_shape.height = 1.75
	collision_shape.shape = cap_shape
	collision_shape.position = Vector3(0.0, 0.875, 0.0)
	add_child(collision_shape)

	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	placeholder_mesh = Node3D.new()
	placeholder_mesh.name = "PlaceholderMesh"
	visual_root.add_child(placeholder_mesh)

	body_mesh = MeshInstance3D.new()
	body_mesh.name = "BodyMesh"
	var cap_mesh := CapsuleMesh.new()
	cap_mesh.radius = 0.42
	cap_mesh.height = 1.75
	body_mesh.mesh = cap_mesh
	body_mesh.position = Vector3(0.0, 0.875, 0.0)
	body_material = StandardMaterial3D.new()
	body_material.roughness = 0.45
	body_mesh.material_override = body_material
	placeholder_mesh.add_child(body_mesh)

	visor_mesh = MeshInstance3D.new()
	visor_mesh.name = "FaceVisor"
	var visor_box := BoxMesh.new()
	visor_box.size = Vector3(0.46, 0.16, 0.22)
	visor_mesh.mesh = visor_box
	visor_mesh.position = Vector3(0.0, 1.32, 0.34)
	var vmat := StandardMaterial3D.new()
	vmat.emission_enabled = true
	vmat.emission_energy_multiplier = 1.4
	visor_mesh.material_override = vmat
	placeholder_mesh.add_child(visor_mesh)

	left_hand_attach = Node3D.new()
	left_hand_attach.name = "LeftHandAttach"
	left_hand_attach.position = Vector3(-0.48, 0.92, 0.22)
	visual_root.add_child(left_hand_attach)

	right_hand_attach = Node3D.new()
	right_hand_attach.name = "RightHandAttach"
	right_hand_attach.position = Vector3(0.48, 0.92, 0.22)
	visual_root.add_child(right_hand_attach)

	held_item_visual = Node3D.new()
	held_item_visual.name = "HeldItemVisual"
	right_hand_attach.add_child(held_item_visual)

	guard_shield = MeshInstance3D.new()
	guard_shield.name = "GuardShield"
	var shield_sphere := SphereMesh.new()
	shield_sphere.radius = 1.05
	shield_sphere.height = 2.1
	guard_shield.mesh = shield_sphere
	guard_shield.position = Vector3(0.0, 0.9, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.25, 0.78, 1.0, 0.36)
	smat.emission_enabled = true
	smat.emission = Color(0.2, 0.7, 1.0)
	smat.emission_energy_multiplier = 1.3
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	guard_shield_material = smat
	guard_shield.material_override = smat
	guard_shield.visible = false
	visual_root.add_child(guard_shield)

func apply_style(new_style: CharacterStyleData.StyleId, reset_resources: bool = false) -> void:
	var hp_ratio := 1.0
	if max_hp > 0.0:
		hp_ratio = clampf(hp / max_hp, 0.0, 1.0)

	style_id = new_style
	style_cfg = CharacterStyleData.get_style_config(style_id)
	fighter_name = style_cfg["name"]
	max_hp = style_cfg["max_hp"]
	max_mp = style_cfg["max_mp"]

	if reset_resources:
		hp = max_hp
		mp = max_mp * 0.5
		_clear_combat_timers()
	else:
		hp = maxf(1.0, round(hp_ratio * max_hp)) if hp > 0.0 else 0.0
		mp = minf(mp, max_mp)
		_combo_step = 0
		_combo_kind = ""
		_chase_window_timer = 0.0
		_chase_target = null

	var radius: float = style_cfg["capsule_radius"]
	var height: float = style_cfg["capsule_height"]
	if collision_shape and collision_shape.shape is CapsuleShape3D:
		var cs := collision_shape.shape as CapsuleShape3D
		cs.radius = radius
		cs.height = height
		collision_shape.position.y = height * 0.5

	if body_mesh and body_mesh.mesh is CapsuleMesh:
		var cm := body_mesh.mesh as CapsuleMesh
		cm.radius = radius
		cm.height = height
		body_mesh.position.y = height * 0.5

	if body_material:
		body_material.albedo_color = style_cfg["color"]

	if visor_mesh:
		visor_mesh.position = Vector3(0.0, height * 0.76, radius * 0.82)
		var vmat := visor_mesh.material_override as StandardMaterial3D
		if vmat:
			vmat.albedo_color = style_cfg["visor_color"]
			vmat.emission = style_cfg["visor_color"]

	if left_hand_attach and right_hand_attach:
		left_hand_attach.position = Vector3(-radius - 0.08, height * 0.52, 0.22)
		right_hand_attach.position = Vector3(radius + 0.08, height * 0.52, 0.22)

	stats_changed.emit()

func equip_accessory(new_acc: CharacterStyleData.AccessoryId) -> void:
	accessory_id = new_acc
	accessory_cfg = CharacterStyleData.get_accessory_config(accessory_id)
	_rebuild_accessory_visuals()
	stats_changed.emit()

func _rebuild_accessory_visuals() -> void:
	for child in left_hand_attach.get_children():
		if child != held_item_visual:
			child.queue_free()
	for child in right_hand_attach.get_children():
		if child != held_item_visual:
			child.queue_free()

	var color: Color = accessory_cfg.get("color", Color.RED)
	if accessory_id == CharacterStyleData.AccessoryId.FLAME_GAUNTLET:
		for hand in [left_hand_attach, right_hand_attach]:
			var cube := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.32, 0.32, 0.34)
			cube.mesh = box
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 1.6
			cube.material_override = mat
			hand.add_child(cube)
	elif accessory_id == CharacterStyleData.AccessoryId.CYBER_BLADE:
		var blade_root := Node3D.new()
		var blade := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.09, 0.14, 1.48)
		blade.mesh = box
		blade.position = Vector3(0.0, 0.04, 0.72)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.0
		blade.material_override = mat
		blade_root.add_child(blade)

		var hilt := MeshInstance3D.new()
		var hbox := BoxMesh.new()
		hbox.size = Vector3(0.28, 0.18, 0.14)
		hilt.mesh = hbox
		hilt.position = Vector3(0.0, 0.02, 0.06)
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.15, 0.2, 0.28)
		hilt.material_override = hmat
		blade_root.add_child(hilt)
		right_hand_attach.add_child(blade_root)

func _rebuild_held_item_visual() -> void:
	for c in held_item_visual.get_children():
		c.queue_free()
	if held_item_type == -1:
		return

	if held_item_type == FieldItem.ItemType.POWER_BAT:
		var bat := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.095
		cyl.bottom_radius = 0.055
		cyl.height = 1.15
		bat.mesh = cyl
		bat.rotation_degrees = Vector3(55.0, 0.0, 0.0)
		bat.position = Vector3(0.08, 0.35, 0.42)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.56, 0.30, 0.12)
		bat.material_override = mat
		held_item_visual.add_child(bat)
	elif held_item_type == FieldItem.ItemType.BOMB:
		var bomb := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.28
		sp.height = 0.56
		bomb.mesh = sp
		bomb.position = Vector3(0.0, 0.26, 0.28)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.09, 0.09, 0.11)
		bomb.material_override = mat
		held_item_visual.add_child(bomb)

func reset_for_match(spawn_pos: Vector3, face_dir: Vector3) -> void:
	stocks = 3
	hp = max_hp
	mp = max_mp * 0.5
	guard_hp = max_guard_hp
	held_item_type = -1
	held_item_durability = 0
	_rebuild_held_item_visual()
	_clear_combat_timers()
	is_dead_or_respawning = false
	invincible_timer = 0.0
	wakeup_invincible_timer = 0.0
	global_position = spawn_pos
	velocity = Vector3.ZERO
	knockback_vel = Vector3.ZERO
	facing_dir = face_dir.normalized()
	_update_visual_facing()
	_reset_visual_posture()
	state = State.IDLE
	_set_invincible_visual(false)
	guard_shield.visible = false
	_update_guard_shield_visual()
	stats_changed.emit()

func respawn_at_center(spawn_pos: Vector3) -> void:
	hp = max_hp
	mp = maxf(mp, max_mp * 0.35)
	guard_hp = max_guard_hp
	held_item_type = -1
	held_item_durability = 0
	_rebuild_held_item_visual()
	_clear_combat_timers()
	is_dead_or_respawning = false
	invincible_timer = INVINCIBLE_DURATION
	wakeup_invincible_timer = 0.0
	global_position = spawn_pos
	velocity = Vector3.ZERO
	knockback_vel = Vector3.ZERO
	_reset_visual_posture()
	state = State.IDLE
	_set_invincible_visual(true)
	guard_shield.visible = false
	_update_guard_shield_visual()
	stats_changed.emit()

func _clear_combat_timers() -> void:
	_state_timer = 0.0
	_hitstun_timer = 0.0
	_airborne_elapsed = 0.0
	_airborne_left_floor = false
	_airborne_chase_grace_timer = 0.0
	_knockdown_timer = 0.0
	_wakeup_roll_timer = 0.0
	_wakeup_roll_dir = Vector3.ZERO
	is_dashing = false
	_dash_trail_timer = 0.0
	_is_guard_crushed = false
	_active_move = {}
	_attack_elapsed = 0.0
	_attack_phase = ""
	_attack_hit_done = false
	_special_mode = ""
	_combo_step = 0
	_combo_kind = ""
	_combo_reset_timer = 0.0
	_buffered_input = ""
	_chase_target = null
	_chase_window_timer = 0.0
	_chase_kind = ""
	_chase_step = 0

func _physics_process(delta: float) -> void:
	if is_dead_or_respawning or state == State.DEAD:
		return

	# Ring-Out detection
	if global_position.y < ArenaBuilder.RING_OUT_Y:
		_trigger_death("RING OUT!")
		return

	# Invincibility blink (respawn or wakeup invincibility)
	if invincible_timer > 0.0:
		invincible_timer = maxf(0.0, invincible_timer - delta)
	if wakeup_invincible_timer > 0.0:
		wakeup_invincible_timer = maxf(0.0, wakeup_invincible_timer - delta)
	_set_invincible_visual(is_invincible())

	# Combo & chase windows decay
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0
			_combo_kind = ""

	if _chase_window_timer > 0.0:
		_chase_window_timer -= delta
		if _chase_window_timer <= 0.0:
			_chase_target = null
			_chase_kind = ""
			_chase_step = 0

	# Knockback horizontal friction
	var kb_fric: float = CharacterStyleData.KNOCKBACK_FRICTION if (is_on_floor() or state == State.KNOCKDOWN) else 5.0
	knockback_vel.x = move_toward(knockback_vel.x, 0.0, kb_fric * delta)
	knockback_vel.z = move_toward(knockback_vel.z, 0.0, kb_fric * delta)

	# Guard gauge drain (15/s while guarding) & auto-recovery (20/s when guard released)
	if state == State.GUARD:
		guard_hp = maxf(0.0, guard_hp - GUARD_DRAIN_PER_SEC * delta)
		_update_guard_shield_visual()
		stats_changed.emit()
		if guard_hp <= 0.0:
			_trigger_guard_crush(Vector3.ZERO, 0.0)
	elif not _is_guard_crushed and guard_hp < max_guard_hp:
		guard_hp = minf(max_guard_hp, guard_hp + GUARD_REGEN_PER_SEC * delta)
		_update_guard_shield_visual()
		stats_changed.emit()

	# Gravity (suspended during chase dash or hover; softened during airborne chase grace)
	if state == State.CHASE_DASH:
		pass
	elif state == State.ATTACK and _special_mode == "esper_air_c":
		velocity.y = maxf(velocity.y - GRAVITY * 0.2 * delta, -1.5)
	elif state == State.AIRBORNE and _airborne_chase_grace_timer > 0.0:
		velocity.y -= GRAVITY * 0.45 * delta
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	_process_state(delta)
	_update_visual_facing()
	_update_visual_posture(delta)

func _process_state(delta: float) -> void:
	guard_shield.visible = (state == State.GUARD)

	match state:
		State.IDLE, State.MOVE:
			var move_vec := _get_desired_move_vector()
			if move_vec.length_squared() <= 0.01:
				is_dashing = false
			var move_speed: float = BASE_SPEED * style_cfg["speed_mult"] * (DASH_SPEED_MULT if is_dashing else 1.0)
			velocity.x = move_vec.x * move_speed + knockback_vel.x
			velocity.z = move_vec.z * move_speed + knockback_vel.z
			if move_vec.length_squared() > 0.01:
				facing_dir = move_vec.normalized()
				state = State.MOVE
				if is_dashing:
					_dash_trail_timer -= delta
					if _dash_trail_timer <= 0.0:
						_dash_trail_timer = 0.055
						VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), style_cfg.get("visor_color", Color(0.88, 0.92, 1.0)))
			else:
				state = State.IDLE
			move_and_slide()

		State.GUARD:
			is_dashing = false
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			if not _is_guard_held():
				state = State.IDLE

		State.HITSTUN:
			is_dashing = false
			_hitstun_timer -= delta
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			if _hitstun_timer <= 0.0:
				_is_guard_crushed = false
				state = State.IDLE

		State.AIRBORNE:
			is_dashing = false
			_airborne_elapsed += delta
			if _airborne_chase_grace_timer > 0.0:
				_airborne_chase_grace_timer = maxf(0.0, _airborne_chase_grace_timer - delta)
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			if not is_on_floor():
				_airborne_left_floor = true
			if _airborne_chase_grace_timer <= 0.0 and is_on_floor() and (_airborne_left_floor or _airborne_elapsed >= 0.08):
				state = State.KNOCKDOWN
				_knockdown_timer = KNOCKDOWN_DURATION
				velocity.y = 0.0
				_chase_window_timer = 0.0
				_chase_target = null
				VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), Color(0.85, 0.85, 0.9))

		State.KNOCKDOWN:
			is_dashing = false
			_knockdown_timer -= delta
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			if _knockdown_timer <= 0.0:
				_begin_wakeup()

		State.WAKEUP_ROLL:
			is_dashing = false
			_wakeup_roll_timer -= delta
			var roll_ratio := clampf(_wakeup_roll_timer / WAKEUP_ROLL_DURATION, 0.0, 1.0)
			var roll_spd := WAKEUP_ROLL_SPEED * (0.35 + 0.65 * roll_ratio)
			velocity.x = _wakeup_roll_dir.x * roll_spd
			velocity.z = _wakeup_roll_dir.z * roll_spd
			move_and_slide()
			_dash_trail_timer -= delta
			if _dash_trail_timer <= 0.0:
				_dash_trail_timer = 0.06
				VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), Color(0.75, 0.90, 1.0))
			if _wakeup_roll_timer <= 0.0:
				state = State.IDLE

		State.THROW_WINDUP:
			_state_timer -= delta
			# Rapid brake deceleration over 0.15s
			velocity.x = move_toward(velocity.x, 0.0, 55.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 55.0 * delta)
			# Align body toward nearest target within 12.0m
			_throw_target = _find_nearest_enemy(THROW_LOCK_RADIUS)
			if is_instance_valid(_throw_target):
				var to_t := _throw_target.global_position - global_position
				to_t.y = 0.0
				if to_t.length_squared() > 0.001:
					facing_dir = to_t.normalized()
			move_and_slide()
			if _state_timer <= 0.0:
				_release_held_item_throw()
				state = State.THROW_RECOVERY
				_state_timer = THROW_RECOVERY_TIME

		State.THROW_RECOVERY:
			_state_timer -= delta
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			if _state_timer <= 0.0:
				state = State.IDLE

		State.CHASE_DASH:
			_process_chase_dash(delta)

		State.ATTACK:
			_process_attack(delta)

func _get_desired_move_vector() -> Vector3:
	return Vector3.ZERO

func _is_guard_held() -> bool:
	return false

func try_jump() -> void:
	if state in [State.IDLE, State.MOVE, State.GUARD] and is_on_floor():
		is_dashing = false
		state = State.MOVE
		guard_shield.visible = false
		velocity.y = BASE_JUMP * style_cfg["jump_mult"]

func try_guard(pressed: bool) -> void:
	if pressed and is_on_floor() and state in [State.IDLE, State.MOVE] and guard_hp > 0.0 and not _is_guard_crushed:
		is_dashing = false
		state = State.GUARD
		_update_guard_shield_visual()
		guard_shield.visible = true
	elif not pressed and state == State.GUARD:
		state = State.IDLE
		guard_shield.visible = false

func try_weak_attack() -> void:
	if is_dead_or_respawning:
		return
	if state == State.ATTACK:
		_buffered_input = "c"
		return
	if not (state in [State.IDLE, State.MOVE, State.GUARD]):
		return

	var was_dashing := is_dashing
	is_dashing = false

	# 1) Held Bomb throws on C or X
	if held_item_type == FieldItem.ItemType.BOMB:
		_start_throw_windup()
		return

	# 2) Held Power Bat swings on C
	if held_item_type == FieldItem.ItemType.POWER_BAT:
		_soft_lock_on()
		_start_bat_swing()
		return

	# 3) Dash Weak Attack (Dash C)
	if was_dashing and is_on_floor():
		_soft_lock_on()
		_start_dash_weak()
		return

	# 4) Pickup nearby field item (within 1.5m) if hands empty
	if held_item_type == -1:
		var item := _find_nearest_field_item(ITEM_PICKUP_RADIUS)
		if item != null:
			_pickup_item(item)
			return

	# 5) Chase follow-up if chase window is active!
	if _chase_window_timer > 0.0 and is_instance_valid(_chase_target) and not _chase_target.is_dead_or_respawning:
		_execute_chase_followup()
		return

	# 6) Normal Air or Ground C combo
	_soft_lock_on()
	if not is_on_floor():
		_start_move(style_cfg["air_c"], "air_c")
		return

	var c_list: Array = style_cfg["c_combo"]
	if _combo_kind != "c" or _combo_reset_timer <= 0.0:
		_combo_step = 0
	_combo_kind = "c"
	var move: Dictionary = c_list[_combo_step]
	_combo_step = (_combo_step + 1) % c_list.size()
	_combo_reset_timer = 0.72
	_start_move(move, "ground_c")

func try_strong_attack() -> void:
	if is_dead_or_respawning:
		return
	if state == State.ATTACK:
		_buffered_input = "x"
		return
	if not (state in [State.IDLE, State.MOVE, State.GUARD]):
		return

	var was_dashing := is_dashing
	is_dashing = false

	# Held item throws on X (both Power Bat & Bomb)
	if held_item_type != -1:
		_start_throw_windup()
		return

	# Dash Strong Attack (Dash X - Guard Break!)
	if was_dashing:
		_soft_lock_on()
		_start_dash_strong()
		return

	_soft_lock_on()
	if not is_on_floor():
		_start_move(style_cfg["air_x"], "air_x")
		return

	var x_list: Array = style_cfg["x_combo"]
	if _combo_kind != "x" or _combo_reset_timer <= 0.0:
		_combo_step = 0
	_combo_kind = "x"
	var move: Dictionary = x_list[_combo_step]
	_combo_step = (_combo_step + 1) % x_list.size()
	_combo_reset_timer = 0.78
	_start_move(move, "ground_x")

func try_special_skill() -> void:
	if is_dead_or_respawning:
		return
	if not (state in [State.IDLE, State.MOVE, State.GUARD]):
		return
	var cost: float = accessory_cfg.get("mp_cost", 25.0)
	if mp < cost:
		return
	is_dashing = false
	mp -= cost
	stats_changed.emit()
	_soft_lock_on(7.5)

	if accessory_id == CharacterStyleData.AccessoryId.FLAME_GAUNTLET:
		_special_mode = "flame_rush"
		_active_move = {
			"id": "z_flame",
			"label": "화염 돌진 연타",
			"damage": 6.5,
			"windup": 0.10,
			"active": 0.36,
			"recovery": 0.25,
			"kb_horiz": 17.5,
			"kb_vert": 5.5,
			"hitstun": 0.75,
			"radius": 2.1,
			"is_strong_mp": false,
			"opens_chase": false,
			"spawns_projectile": false,
			"fx_color": Color(1.0, 0.35, 0.08),
		}
		_begin_attack_state()
	else:
		_special_mode = "cyber_slash"
		_active_move = {
			"id": "z_cyber",
			"label": "사이버 검기 참격",
			"damage": 14.0,
			"windup": 0.14,
			"active": 0.20,
			"recovery": 0.28,
			"kb_horiz": 16.5,
			"kb_vert": 4.2,
			"hitstun": 0.70,
			"radius": 2.9,
			"is_strong_mp": false,
			"opens_chase": false,
			"spawns_projectile": true,
			"fx_color": Color(0.20, 0.88, 1.0),
		}
		_begin_attack_state()

func _start_bat_swing() -> void:
	_special_mode = "bat_swing"
	_active_move = {
		"id": "bat_swing",
		"label": "파워 배트 강타",
		"damage": 20.0,
		"windup": 0.14,
		"active": 0.20,
		"recovery": 0.28,
		"kb_horiz": 15.5,
		"kb_vert": 4.2,
		"hitstun": 0.72,
		"radius": 2.5,
		"is_strong_mp": true,
		"opens_chase": false,
		"spawns_projectile": false,
		"fx_color": Color(0.85, 0.58, 0.24),
	}
	_begin_attack_state()

func _start_dash_weak() -> void:
	_special_mode = "dash_weak"
	_active_move = {
		"id": "dash_weak",
		"label": "대시 약공격",
		"damage": 11.0,
		"windup": 0.07,
		"active": 0.18,
		"recovery": 0.22,
		"kb_horiz": 7.0,
		"kb_vert": 0.0,
		"hitstun": 0.45,
		"radius": 2.1,
		"is_strong_mp": false,
		"opens_chase": false,
		"spawns_projectile": false,
		"guard_break": false,
		"fx_color": Color(0.45, 0.90, 1.0),
	}
	_begin_attack_state()

func _start_dash_strong() -> void:
	_special_mode = "dash_strong"
	_active_move = {
		"id": "dash_strong",
		"label": "대시 강공격 (가드 브레이크)",
		"damage": 16.0,
		"windup": 0.11,
		"active": 0.26,
		"recovery": 0.30,
		"kb_horiz": 13.8,
		"kb_vert": 4.5,
		"hitstun": 0.65,
		"radius": 2.3,
		"is_strong_mp": true,
		"opens_chase": false,
		"spawns_projectile": false,
		"guard_break": true,
		"fx_color": Color(1.0, 0.42, 0.12),
	}
	if is_on_floor():
		velocity.y = 3.2
	_begin_attack_state()

func _start_move(move: Dictionary, kind_tag: String) -> void:
	_active_move = move
	_special_mode = ""
	if kind_tag == "air_x" and (style_id == CharacterStyleData.StyleId.BRAWLER or style_id == CharacterStyleData.StyleId.SPY or style_id == CharacterStyleData.StyleId.AI_ENEMY):
		_special_mode = "air_dive"
	elif kind_tag == "air_x" and style_id == CharacterStyleData.StyleId.ESPER:
		_special_mode = "esper_air_drop"
	elif kind_tag == "air_c" and style_id == CharacterStyleData.StyleId.ESPER:
		_special_mode = "esper_air_c"
	elif kind_tag == "air_c" and style_id == CharacterStyleData.StyleId.BRAWLER:
		_special_mode = "brawler_air_c"
	_begin_attack_state()

func _begin_attack_state() -> void:
	state = State.ATTACK
	_attack_elapsed = 0.0
	_attack_phase = "windup"
	_attack_hit_done = false
	_multi_hit_stage = 0
	_buffered_input = ""
	guard_shield.visible = false

func _execute_chase_followup() -> void:
	var target := _chase_target
	var c_kind := _chase_kind
	var c_step := _chase_step
	_chase_window_timer = 0.0

	# Esper C chase stays IN PLACE and shoots long-range shockwave locked onto enemy!
	if style_id == CharacterStyleData.StyleId.ESPER and c_kind == "c":
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			facing_dir = to_t.normalized()
		_start_move(style_cfg["c_chase"], "c_chase")
		return

	# Brawler / Spy chase dashes rapidly right to 1.2m in front of target's live 3D coords!
	state = State.CHASE_DASH
	_chase_elapsed = 0.0
	_chase_afterimage_timer = 0.0
	_chase_target = target
	_chase_kind = c_kind
	_chase_step = c_step
	_combo_reset_timer = 0.0

func _process_chase_dash(delta: float) -> void:
	_chase_elapsed += delta
	_chase_afterimage_timer -= delta

	if not is_instance_valid(_chase_target) or _chase_target.is_dead_or_respawning or _chase_elapsed > 0.40:
		state = State.IDLE
		return

	var target_pos := _chase_target.global_position
	var away_dir := global_position - target_pos
	var flat_away := Vector3(away_dir.x, 0.0, away_dir.z)
	if flat_away.length_squared() < 0.001:
		flat_away = -facing_dir
	flat_away = flat_away.normalized()

	var dest := target_pos + flat_away * CHASE_STOP_DIST
	var to_dest := dest - global_position
	var dist_to_dest := to_dest.length()
	var chase_spd: float = style_cfg.get("chase_speed", 30.0)

	var to_enemy := target_pos - global_position
	to_enemy.y = 0.0
	if to_enemy.length_squared() > 0.001:
		facing_dir = to_enemy.normalized()

	if _chase_afterimage_timer <= 0.0:
		_chase_afterimage_timer = 0.035
		VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, style_cfg["capsule_height"] * 0.5, 0.0), style_cfg["capsule_radius"], style_cfg["capsule_height"], style_cfg["color"])

	if dist_to_dest <= 0.55 or _chase_elapsed >= 0.36:
		# Arrived at 1.2m in front of live 3D coordinates! Snap & strike immediately.
		velocity = Vector3(0.0, 2.2 if not is_on_floor() else 0.0, 0.0)
		knockback_vel = Vector3.ZERO
		if _chase_kind == "c":
			_start_move(style_cfg["c_chase"], "c_chase")
		else:
			var x_chases: Array = style_cfg["x_chase"]
			if _chase_step < x_chases.size():
				var mv: Dictionary = x_chases[_chase_step]
				_chase_step += 1
				_start_move(mv, "x_chase")
			else:
				state = State.IDLE
		return

	velocity = to_dest.normalized() * chase_spd
	move_and_slide()

func _process_attack(delta: float) -> void:
	var spd_mult: float = style_cfg["atk_speed_mult"]
	var windup: float = _active_move["windup"] / spd_mult
	var active: float = _active_move["active"] / spd_mult
	var recovery: float = _active_move["recovery"] / spd_mult

	_attack_elapsed += delta

	# Movement during special attack types
	if _special_mode == "flame_rush":
		if _attack_elapsed >= windup and _attack_elapsed < windup + active:
			velocity.x = facing_dir.x * 16.5
			velocity.z = facing_dir.z * 16.5
		else:
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
	elif _special_mode == "dash_weak":
		if _attack_elapsed < windup + active:
			velocity.x = facing_dir.x * 14.5
			velocity.z = facing_dir.z * 14.5
		else:
			velocity.x = move_toward(velocity.x, 0.0, 42.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 42.0 * delta)
	elif _special_mode == "dash_strong":
		if _attack_elapsed < windup + active:
			velocity.x = facing_dir.x * 18.0
			velocity.z = facing_dir.z * 18.0
		else:
			velocity.x = move_toward(velocity.x, 0.0, 38.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 38.0 * delta)
	elif _special_mode == "air_dive":
		if _attack_elapsed >= windup:
			var horiz_dive := 12.5 if style_id == CharacterStyleData.StyleId.SPY else 3.5
			velocity.x = facing_dir.x * horiz_dive
			velocity.z = facing_dir.z * horiz_dive
			velocity.y = -18.5
	else:
		velocity.x = facing_dir.x * 1.4 + knockback_vel.x if _attack_phase == "active" else knockback_vel.x
		velocity.z = facing_dir.z * 1.4 + knockback_vel.z if _attack_phase == "active" else knockback_vel.z

	move_and_slide()

	# Phase transitions
	if _attack_elapsed < windup:
		_attack_phase = "windup"
	elif _attack_elapsed < windup + active:
		_attack_phase = "active"
		_handle_active_frames(windup, active)
	elif _attack_elapsed < windup + active + recovery:
		_attack_phase = "recovery"
		if _buffered_input != "" and _attack_elapsed >= windup + active + recovery * 0.18:
			var next_in := _buffered_input
			_buffered_input = ""
			state = State.IDLE
			if next_in == "c":
				try_weak_attack()
			elif next_in == "x":
				try_strong_attack()
			return
	else:
		state = State.IDLE
		if _buffered_input != "":
			var next_in := _buffered_input
			_buffered_input = ""
			if next_in == "c":
				try_weak_attack()
			elif next_in == "x":
				try_strong_attack()

func _handle_active_frames(windup: float, active: float) -> void:
	var active_progress := (_attack_elapsed - windup) / maxf(active, 0.01)

	if _special_mode == "flame_rush":
		# 4 rapid hits during rush: stages 0,1,2 light flame punches, stage 3 explosive finisher
		var target_stage := int(floor(active_progress * 4.0))
		if target_stage > _multi_hit_stage and _multi_hit_stage < 4:
			var is_finisher := (_multi_hit_stage == 3)
			_multi_hit_stage += 1
			var hit_pos := global_position + Vector3(0.0, 0.9, 0.0) + facing_dir * 1.15
			VfxHelper.spawn_burst(vfx_parent, hit_pos, Color(1.0, 0.35, 0.08), 0.32, 2.8 if is_finisher else 1.8, 0.2)
			var dmg := 10.0 if is_finisher else 6.0
			var kbh := 17.5 if is_finisher else 2.2
			var kbv := 5.5 if is_finisher else 0.0
			_perform_melee_check(2.15, dmg, kbh, kbv, 0.65 if is_finisher else 0.45, false, false, Color(1.0, 0.35, 0.08))
		return

	if _special_mode == "brawler_air_c":
		# 2 spinning kicks in air
		if _multi_hit_stage == 0:
			_multi_hit_stage = 1
			_spawn_attack_vfx()
			_perform_melee_check(_active_move["radius"], 7.0, 2.5, 2.2, 0.35, false, false, _active_move["fx_color"])
		elif _multi_hit_stage == 1 and active_progress >= 0.5:
			_multi_hit_stage = 2
			_spawn_attack_vfx()
			_perform_melee_check(_active_move["radius"], 9.0, 11.0, 3.0, 0.48, false, false, _active_move["fx_color"])
		return

	if _special_mode == "air_dive":
		if not _attack_hit_done:
			var hit_landed := _perform_melee_check(_active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], _active_move["is_strong_mp"], false, _active_move["fx_color"])
			if hit_landed or is_on_floor():
				_attack_hit_done = true
				_spawn_attack_vfx()
				if is_on_floor() and not hit_landed:
					_perform_melee_check(_active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], _active_move["is_strong_mp"], false, _active_move["fx_color"])
				_attack_elapsed = windup + active # skip to recovery
		return

	if _attack_hit_done:
		return
	_attack_hit_done = true

	if _special_mode == "esper_air_drop":
		# Raycast down to floor/platform for AoE telekinetic blast drop
		var drop_pos := global_position + facing_dir * 1.4
		var space_state := get_world_3d().direct_space_state
		if space_state:
			var q := PhysicsRayQueryParameters3D.create(drop_pos + Vector3(0.0, 0.5, 0.0), drop_pos + Vector3(0.0, -18.0, 0.0))
			q.collision_mask = 1
			var res := space_state.intersect_ray(q)
			if not res.is_empty():
				drop_pos = res["position"]
		VfxHelper.spawn_burst(vfx_parent, drop_pos + Vector3(0.0, 0.3, 0.0), _active_move["fx_color"], 0.65, 4.2, 0.32)
		_perform_aoe_at(drop_pos, _active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], _active_move["is_strong_mp"], _active_move["fx_color"])
		return

	_spawn_attack_vfx()

	if _active_move.get("spawns_projectile", false):
		_spawn_move_projectile()
		if _special_mode == "cyber_slash":
			# Cyber blade also slashes right in front
			_perform_melee_check(_active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, false, _active_move["fx_color"])
		return

	# Standard melee hit
	var reach_mult: float = style_cfg["reach_mult"]
	var rad: float = _active_move["radius"] * (reach_mult if _special_mode != "bat_swing" else 1.0)
	var landed := _perform_melee_check(
		rad,
		_active_move["damage"],
		_active_move["kb_horiz"],
		_active_move["kb_vert"],
		_active_move["hitstun"],
		_active_move["is_strong_mp"],
		_active_move["opens_chase"],
		_active_move["fx_color"]
	)

	if _special_mode == "bat_swing" and landed:
		held_item_durability -= 1
		if held_item_durability <= 0:
			held_item_type = -1
			_rebuild_held_item_visual()
		stats_changed.emit()

func _spawn_attack_vfx() -> void:
	var reach_mult: float = style_cfg["reach_mult"]
	var vfx_pos := global_position + Vector3(0.0, 0.95, 0.0) + facing_dir * (1.05 * reach_mult)
	VfxHelper.spawn_slash_arc(vfx_parent, vfx_pos, facing_dir, _active_move["fx_color"], Vector3(1.5 * reach_mult, 0.25, 0.8), 0.16)

func _perform_melee_check(
	radius: float,
	damage: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	is_strong_mp: bool,
	opens_chase: bool,
	fx_color: Color
) -> bool:
	var hit_origin := global_position + Vector3(0.0, 0.9, 0.0) + facing_dir * (radius * 0.55)
	var hit_any := false

	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node):
			continue
		var target := node as FighterBase
		if target == null or target.is_dead_or_respawning:
			continue
		var target_center := target.global_position + Vector3(0.0, 0.9, 0.0)
		if hit_origin.distance_to(target_center) <= radius * 0.72 + 0.5:
			var kb_dir := (target.global_position - global_position)
			kb_dir.y = 0.0
			if kb_dir.length_squared() < 0.001:
				kb_dir = facing_dir
			kb_dir = kb_dir.normalized()
			var is_guard_break: bool = _active_move.get("guard_break", false)
			var landed := target.receive_hit(self, damage, kb_dir, kb_horiz, kb_vert, hitstun, fx_color, is_guard_break, opens_chase)
			if landed:
				hit_any = true
				on_attack_landed(is_strong_mp, target, opens_chase)
	return hit_any

func _perform_aoe_at(
	center: Vector3,
	radius: float,
	damage: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	is_strong_mp: bool,
	fx_color: Color
) -> void:
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node):
			continue
		var target := node as FighterBase
		if target == null or target.is_dead_or_respawning:
			continue
		if center.distance_to(target.global_position + Vector3(0.0, 0.8, 0.0)) <= radius:
			var kb_dir := target.global_position - center
			kb_dir.y = 0.0
			if kb_dir.length_squared() < 0.001:
				kb_dir = facing_dir
			var landed := target.receive_hit(self, damage, kb_dir.normalized(), kb_horiz, kb_vert, hitstun, fx_color)
			if landed:
				on_attack_landed(is_strong_mp, target, false)

func _spawn_move_projectile() -> void:
	if projectiles_parent == null:
		return
	var proj := CombatProjectile.new()
	var spawn_pos := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * 0.95
	var dir := facing_dir

	# Lock onto target 3D direction if available (especially for Esper CC C ranged chase!)
	if is_instance_valid(_chase_target) and not _chase_target.is_dead_or_respawning:
		dir = ((_chase_target.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()
	elif is_instance_valid(opponent) and not opponent.is_dead_or_respawning and global_position.distance_to(opponent.global_position) <= 12.0:
		var flat_dot := facing_dir.dot((opponent.global_position - global_position).normalized())
		if flat_dot > 0.45:
			dir = ((opponent.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()

	var kind := CombatProjectile.ProjKind.ESPER_WAVE
	var speed := 24.0
	var hit_rad := 1.05
	if _special_mode == "cyber_slash":
		kind = CombatProjectile.ProjKind.CYBER_WAVE
		speed = 22.0
		hit_rad = 1.65
		dir = Vector3(facing_dir.x, 0.0, facing_dir.z).normalized()
	elif style_id == CharacterStyleData.StyleId.SPY:
		kind = CombatProjectile.ProjKind.SPY_KUNAI
		speed = 26.0
		hit_rad = 0.85

	projectiles_parent.add_child(proj)
	proj.global_position = spawn_pos
	proj.setup({
		"kind": kind,
		"owner": self,
		"velocity": dir * speed,
		"gravity": 0.0,
		"damage": _active_move["damage"],
		"kb_horiz": _active_move["kb_horiz"],
		"kb_vert": _active_move["kb_vert"],
		"hitstun": _active_move["hitstun"],
		"hit_radius": hit_rad,
		"is_strong_mp": _active_move["is_strong_mp"],
		"color": _active_move["fx_color"],
		"lifetime": 1.4,
	})

func on_attack_landed(is_strong_mp: bool, target: FighterBase, opens_chase: bool) -> void:
	# MP recovery: +3 for weak attack, +6 for strong attack
	var gain := 6.0 if is_strong_mp else 3.0
	mp = minf(max_mp, mp + gain)

	if opens_chase and is_instance_valid(target) and not target.is_dead_or_respawning:
		_chase_target = target
		_chase_window_timer = 0.90
		if _active_move.get("id", "").begins_with("x"):
			_chase_kind = "x"
			if _active_move.get("id", "") == "x_chase_1":
				_chase_step = 1
			else:
				_chase_step = 0
		else:
			_chase_kind = "c"
			_chase_step = 0

	stats_changed.emit()

func receive_hit(
	attacker: FighterBase,
	damage: float,
	kb_dir: Vector3,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	fx_color: Color,
	guard_break: bool = false,
	opens_chase: bool = false
) -> bool:
	if is_dead_or_respawning or is_invincible() or state == State.KNOCKDOWN:
		return false

	var flat_dir := Vector3(kb_dir.x, 0.0, kb_dir.z).normalized()
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD

	var is_guarding := (state == State.GUARD)
	if is_guarding:
		if guard_break:
			# Guard Break (e.g., Dash X) shatters guard immediately!
			hp = maxf(0.0, hp - damage * 0.4)
			_trigger_guard_crush(flat_dir, kb_horiz * 0.35, attacker)
			if hp <= 0.0:
				_trigger_death("K.O.!")
			return true
		else:
			guard_hp = maxf(0.0, guard_hp - damage)
			_update_guard_shield_visual()
			if guard_hp <= 0.0:
				hp = maxf(0.0, hp - damage * 0.25)
				_trigger_guard_crush(flat_dir, kb_horiz * 0.25, attacker)
				if hp <= 0.0:
					_trigger_death("K.O.!")
				return true

	var final_dmg := damage * (0.2 if is_guarding else 1.0)
	var final_kbh := kb_horiz * (0.15 if is_guarding else 1.0)
	var final_kbv := kb_vert * (0.1 if is_guarding else 1.0)

	hp = maxf(0.0, hp - final_dmg)
	knockback_vel = flat_dir * final_kbh

	VfxHelper.spawn_burst(
		vfx_parent,
		global_position + Vector3(0.0, 1.0, 0.0),
		Color(0.3, 0.85, 1.0) if is_guarding else fx_color,
		0.25,
		1.8 if is_guarding else 2.2,
		0.18
	)

	if is_guarding:
		if final_kbv > 0.0:
			velocity.y = final_kbv
	else:
		is_dashing = false
		_active_move = {}
		_special_mode = ""
		_chase_window_timer = 0.0
		_chase_target = null
		# Face attacker when hit
		if is_instance_valid(attacker):
			var to_atk := attacker.global_position - global_position
			to_atk.y = 0.0
			if to_atk.length_squared() > 0.001:
				facing_dir = to_atk.normalized()

		var launches_airborne := (
			final_kbv > 0.5
			or final_kbh >= 10.0
			or not is_on_floor()
			or state == State.AIRBORNE
		)
		if launches_airborne:
			state = State.AIRBORNE
			_airborne_elapsed = 0.0
			_airborne_left_floor = not is_on_floor()
			# Chase-opening hits (CCC, CCCC, X, XX) grant 0.35s hang-time grace; chase finishers clear it immediately
			_airborne_chase_grace_timer = AIRBORNE_CHASE_GRACE if opens_chase else 0.0
			if final_kbv > 0.0:
				velocity.y = final_kbv
			elif final_kbv < 0.0:
				velocity.y = final_kbv
			elif is_on_floor():
				velocity.y = 2.4
			else:
				velocity.y = maxf(velocity.y, 1.8)
		else:
			state = State.HITSTUN
			_hitstun_timer = hitstun

	stats_changed.emit()

	if hp <= 0.0:
		_trigger_death("K.O.!")

	return true

func _begin_wakeup() -> void:
	_is_guard_crushed = false
	wakeup_invincible_timer = WAKEUP_INVINCIBLE_DURATION
	_set_invincible_visual(true)
	_reset_visual_posture()
	var roll_vec := _get_desired_move_vector()
	if roll_vec.length_squared() > 0.01:
		state = State.WAKEUP_ROLL
		_wakeup_roll_dir = roll_vec.normalized()
		facing_dir = _wakeup_roll_dir
		_wakeup_roll_timer = WAKEUP_ROLL_DURATION
		_dash_trail_timer = 0.0
		VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), Color(0.75, 0.90, 1.0))
	else:
		state = State.IDLE

func is_invincible() -> bool:
	return invincible_timer > 0.0 or wakeup_invincible_timer > 0.0

func _trigger_guard_crush(kb_dir: Vector3, kb_horiz: float, attacker: FighterBase = null) -> void:
	guard_hp = 0.0
	is_dashing = false
	_is_guard_crushed = true
	guard_shield.visible = false
	state = State.HITSTUN
	_hitstun_timer = GUARD_CRUSH_STUN
	_active_move = {}
	_special_mode = ""
	_chase_window_timer = 0.0
	_chase_target = null
	knockback_vel = kb_dir * kb_horiz
	if is_instance_valid(attacker):
		var to_atk := attacker.global_position - global_position
		to_atk.y = 0.0
		if to_atk.length_squared() > 0.001:
			facing_dir = to_atk.normalized()
	_update_guard_shield_visual()
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.25, 0.15), 0.65, 3.6, 0.35)
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), Color(0.5, 0.9, 1.0), 0.45, 2.8, 0.24)
	VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.3, 0.0), "GUARD CRUSH!", Color(1.0, 0.32, 0.18), 1.45)
	guard_crushed.emit(self)
	stats_changed.emit()

func _update_guard_shield_visual() -> void:
	if guard_shield_material == null:
		return
	var ratio := clampf(guard_hp / max_guard_hp, 0.0, 1.0)
	var col: Color
	if ratio >= 0.70:
		# Sky Blue (>= 70%)
		col = Color(0.25, 0.78, 1.0, 0.36)
	elif ratio >= 0.30:
		# Yellow (30% ~ 70%)
		col = Color(1.0, 0.85, 0.15, 0.42)
	else:
		# Red (< 30%)
		col = Color(1.0, 0.22, 0.18, 0.48)
	guard_shield_material.albedo_color = col
	guard_shield_material.emission = Color(col.r, col.g, col.b)

func _trigger_death(reason: String) -> void:
	if is_dead_or_respawning:
		return
	is_dead_or_respawning = true
	state = State.DEAD
	stocks = maxi(0, stocks - 1)
	guard_shield.visible = false
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.75, 0.25), 0.5, 4.0, 0.45)
	stats_changed.emit()
	ko_or_ringout.emit(self, reason)

func _soft_lock_on(radius: float = SOFT_LOCK_RADIUS) -> void:
	var target := _find_nearest_enemy(radius)
	if is_instance_valid(target):
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			facing_dir = to_t.normalized()
			_update_visual_facing()

func _find_nearest_enemy(max_dist: float) -> FighterBase:
	var best: FighterBase = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node):
			continue
		var f := node as FighterBase
		if f == null or f.is_dead_or_respawning:
			continue
		var d := global_position.distance_to(f.global_position)
		if d <= best_d:
			best_d = d
			best = f
	return best

func _find_nearest_field_item(max_dist: float) -> FieldItem:
	var best: FieldItem = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("field_items"):
		if not is_instance_valid(node):
			continue
		var item := node as FieldItem
		if item == null:
			continue
		var d := Vector2(global_position.x - item.global_position.x, global_position.z - item.global_position.z).length()
		if d <= best_d and absf(global_position.y - item.global_position.y) <= 1.8:
			best_d = d
			best = item
	return best

func _pickup_item(item: FieldItem) -> void:
	held_item_type = item.item_type
	held_item_durability = item.durability
	item.queue_free()
	_rebuild_held_item_visual()
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.92, 0.4), 0.25, 1.6, 0.16)
	stats_changed.emit()

func _start_throw_windup() -> void:
	state = State.THROW_WINDUP
	_state_timer = THROW_BRAKE_TIME
	_throw_target = _find_nearest_enemy(THROW_LOCK_RADIUS)
	if is_instance_valid(_throw_target):
		var to_t := _throw_target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			facing_dir = to_t.normalized()
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 0.2, 0.0), Color(0.9, 0.9, 0.9), 0.2, 1.5, 0.14)

func _release_held_item_throw() -> void:
	if held_item_type == -1 or projectiles_parent == null:
		return

	var item_type_copy := held_item_type
	held_item_type = -1
	held_item_durability = 0
	_rebuild_held_item_visual()
	stats_changed.emit()

	var spawn_pos := global_position + Vector3(0.0, 1.1, 0.0) + facing_dir * 0.75
	var target_node := _throw_target if is_instance_valid(_throw_target) and not _throw_target.is_dead_or_respawning else _find_nearest_enemy(THROW_LOCK_RADIUS)

	var proj := CombatProjectile.new()
	projectiles_parent.add_child(proj)
	proj.global_position = spawn_pos

	if item_type_copy == FieldItem.ItemType.POWER_BAT:
		# Fast straight-line throw toward enemy chest
		var dir := facing_dir
		if is_instance_valid(target_node):
			dir = ((target_node.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()
		proj.setup({
			"kind": CombatProjectile.ProjKind.BAT_THROWN,
			"owner": self,
			"velocity": dir * 24.0,
			"gravity": 0.0,
			"damage": 22.0,
			"kb_horiz": 15.5,
			"kb_vert": 4.2,
			"hitstun": 0.75,
			"hit_radius": 0.95,
			"is_strong_mp": true,
			"color": Color(0.6, 0.35, 0.15),
			"lifetime": 1.6,
		})
	else:
		# Bomb: exact parabolic trajectory landing on target position!
		var land_pos := global_position + facing_dir * 7.0
		if is_instance_valid(target_node):
			land_pos = target_node.global_position + Vector3(0.0, 0.25, 0.0)
		var g := 22.0
		var horiz_dist := Vector2(land_pos.x - spawn_pos.x, land_pos.z - spawn_pos.z).length()
		var flight_t := clampf(horiz_dist / 13.5, 0.42, 0.85)
		var v_xz := Vector3(land_pos.x - spawn_pos.x, 0.0, land_pos.z - spawn_pos.z) / flight_t
		var v_y := (land_pos.y - spawn_pos.y + 0.5 * g * flight_t * flight_t) / flight_t
		proj.setup({
			"kind": CombatProjectile.ProjKind.BOMB_THROWN,
			"owner": self,
			"velocity": Vector3(v_xz.x, v_y, v_xz.z),
			"gravity": g,
			"damage": 26.0,
			"kb_horiz": 17.5,
			"kb_vert": 6.2,
			"hitstun": 0.85,
			"hit_radius": 0.75,
			"explode_radius": 3.8,
			"is_strong_mp": true,
			"color": Color(1.0, 0.4, 0.1),
			"lifetime": 2.2,
		})

func _update_visual_facing() -> void:
	if visual_root and facing_dir.length_squared() > 0.001:
		visual_root.rotation.y = atan2(facing_dir.x, facing_dir.z)

func _update_visual_posture(delta: float) -> void:
	if visual_root == null:
		return
	if state == State.KNOCKDOWN:
		var cap_r: float = style_cfg.get("capsule_radius", 0.42)
		visual_root.rotation.x = lerpf(visual_root.rotation.x, -PI * 0.5, clampf(22.0 * delta, 0.0, 1.0))
		visual_root.position.y = lerpf(visual_root.position.y, cap_r, clampf(22.0 * delta, 0.0, 1.0))
	else:
		visual_root.rotation.x = lerpf(visual_root.rotation.x, 0.0, clampf(24.0 * delta, 0.0, 1.0))
		visual_root.position.y = lerpf(visual_root.position.y, 0.0, clampf(24.0 * delta, 0.0, 1.0))

func _reset_visual_posture() -> void:
	if visual_root:
		visual_root.rotation.x = 0.0
		visual_root.position.y = 0.0

func _set_invincible_visual(active: bool) -> void:
	if body_material == null:
		return
	if active:
		var t_val := maxf(invincible_timer, wakeup_invincible_timer)
		var pulse := 0.35 + 0.30 * absf(sin(t_val * 18.0))
		body_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		body_material.albedo_color.a = pulse
	else:
		body_material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		body_material.albedo_color.a = 1.0
