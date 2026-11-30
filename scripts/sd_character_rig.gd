class_name SDCharacterRig
extends Node3D

# Articulated SD (Super-Deformed ~2.8-head-tall) blocky arcade brawler rig.
# Accessories and held items attach directly to left_hand_attach / right_hand_attach
# so gauntlets, blades, bats, and bombs swing naturally with every punch and dash.

var body_pivot: Node3D
var torso_pivot: Node3D
var head_pivot: Node3D
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var left_leg_pivot: Node3D
var right_leg_pivot: Node3D
var left_hand_attach: Node3D
var right_hand_attach: Node3D
var accessory_head_attach: Node3D
var accessory_back_attach: Node3D
var style_ornament_root: Node3D

var _primary_mat: StandardMaterial3D
var _secondary_mat: StandardMaterial3D
var _skin_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _shoe_mat: StandardMaterial3D
var _all_mats: Array[StandardMaterial3D] = []

var _anim_time: float = 0.0
var _hit_flash_timer: float = 0.0
var _base_colors: Dictionary = {}

func _init() -> void:
	name = "SDCharacterRig"

func build() -> void:
	if body_pivot != null:
		return

	_primary_mat = _make_mat(Color(0.18, 0.45, 0.96), 0.42)
	_secondary_mat = _make_mat(Color(0.12, 0.14, 0.20), 0.5)
	_skin_mat = _make_mat(Color(0.98, 0.82, 0.70), 0.55)
	_visor_mat = _make_mat(Color(0.85, 0.94, 1.0), 0.25)
	_visor_mat.emission_enabled = true
	_visor_mat.emission_energy_multiplier = 1.4
	_shoe_mat = _make_mat(Color(0.16, 0.18, 0.24), 0.45)

	body_pivot = Node3D.new()
	body_pivot.name = "BodyPivot"
	add_child(body_pivot)

	# Torso & Belt
	torso_pivot = Node3D.new()
	torso_pivot.name = "TorsoPivot"
	torso_pivot.position = Vector3(0.0, 0.62, 0.0)
	body_pivot.add_child(torso_pivot)

	var chest := _add_box(torso_pivot, Vector3(0.56, 0.52, 0.34), Vector3(0.0, 0.24, 0.0), _primary_mat)
	chest.name = "Chest"
	var belt := _add_box(torso_pivot, Vector3(0.58, 0.11, 0.36), Vector3(0.0, 0.01, 0.0), _secondary_mat)
	belt.name = "Belt"
	var buckle := _add_box(torso_pivot, Vector3(0.16, 0.11, 0.05), Vector3(0.0, 0.01, 0.18), _visor_mat)
	buckle.name = "Buckle"

	# Big expressive SD Head
	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, 0.54, 0.0)
	torso_pivot.add_child(head_pivot)

	var head := _add_box(head_pivot, Vector3(0.56, 0.52, 0.52), Vector3(0.0, 0.27, 0.0), _skin_mat)
	head.name = "Head"
	var hair_top := _add_box(head_pivot, Vector3(0.60, 0.18, 0.56), Vector3(0.0, 0.48, -0.02), _secondary_mat)
	hair_top.name = "HairTop"
	var hair_back := _add_box(head_pivot, Vector3(0.58, 0.38, 0.16), Vector3(0.0, 0.30, -0.24), _secondary_mat)
	hair_back.name = "HairBack"

	# Eyes / Visor band
	var visor := _add_box(head_pivot, Vector3(0.46, 0.13, 0.10), Vector3(0.0, 0.27, 0.24), _visor_mat)
	visor.name = "FaceVisor"

	style_ornament_root = Node3D.new()
	style_ornament_root.name = "StyleOrnaments"
	head_pivot.add_child(style_ornament_root)

	accessory_head_attach = Node3D.new()
	accessory_head_attach.name = "AccessoryHeadAttach"
	head_pivot.add_child(accessory_head_attach)

	accessory_back_attach = Node3D.new()
	accessory_back_attach.name = "AccessoryBackAttach"
	accessory_back_attach.position = Vector3(0.0, 0.28, -0.22)
	torso_pivot.add_child(accessory_back_attach)

	# Left Arm & Hand Attach (rounded shoulder pad + arm)
	left_arm_pivot = Node3D.new()
	left_arm_pivot.name = "LeftArmPivot"
	left_arm_pivot.position = Vector3(-0.38, 0.44, 0.0)
	torso_pivot.add_child(left_arm_pivot)
	_add_sphere(left_arm_pivot, 0.145, Vector3(0.0, 0.02, 0.0), _secondary_mat)
	_add_box(left_arm_pivot, Vector3(0.18, 0.34, 0.18), Vector3(0.0, -0.15, 0.0), _primary_mat)
	_add_sphere(left_arm_pivot, 0.12, Vector3(0.0, -0.37, 0.04), _skin_mat)
	left_hand_attach = Node3D.new()
	left_hand_attach.name = "LeftHandAttach"
	left_hand_attach.position = Vector3(0.0, -0.38, 0.08)
	left_arm_pivot.add_child(left_hand_attach)

	# Right Arm & Hand Attach (rounded shoulder pad + arm)
	right_arm_pivot = Node3D.new()
	right_arm_pivot.name = "RightArmPivot"
	right_arm_pivot.position = Vector3(0.38, 0.44, 0.0)
	torso_pivot.add_child(right_arm_pivot)
	_add_sphere(right_arm_pivot, 0.145, Vector3(0.0, 0.02, 0.0), _secondary_mat)
	_add_box(right_arm_pivot, Vector3(0.18, 0.34, 0.18), Vector3(0.0, -0.15, 0.0), _primary_mat)
	_add_sphere(right_arm_pivot, 0.12, Vector3(0.0, -0.37, 0.04), _skin_mat)
	right_hand_attach = Node3D.new()
	right_hand_attach.name = "RightHandAttach"
	right_hand_attach.position = Vector3(0.0, -0.38, 0.08)
	right_arm_pivot.add_child(right_hand_attach)

	# Left Leg
	left_leg_pivot = Node3D.new()
	left_leg_pivot.name = "LeftLegPivot"
	left_leg_pivot.position = Vector3(-0.16, 0.58, 0.0)
	body_pivot.add_child(left_leg_pivot)
	_add_box(left_leg_pivot, Vector3(0.21, 0.34, 0.22), Vector3(0.0, -0.18, 0.0), _secondary_mat)
	_add_box(left_leg_pivot, Vector3(0.24, 0.18, 0.32), Vector3(0.0, -0.44, 0.05), _shoe_mat)

	# Right Leg
	right_leg_pivot = Node3D.new()
	right_leg_pivot.name = "RightLegPivot"
	right_leg_pivot.position = Vector3(0.16, 0.58, 0.0)
	body_pivot.add_child(right_leg_pivot)
	_add_box(right_leg_pivot, Vector3(0.21, 0.34, 0.22), Vector3(0.0, -0.18, 0.0), _secondary_mat)
	_add_box(right_leg_pivot, Vector3(0.24, 0.18, 0.32), Vector3(0.0, -0.44, 0.05), _shoe_mat)

func apply_style_visuals(style_id: CharacterStyleData.StyleId, style_cfg: Dictionary) -> void:
	build()
	var main_col: Color = style_cfg.get("color", Color(0.2, 0.45, 0.95))
	var visor_col: Color = style_cfg.get("visor_color", Color(0.85, 0.94, 1.0))

	_primary_mat.albedo_color = main_col
	_secondary_mat.albedo_color = main_col.darkened(0.55)
	_shoe_mat.albedo_color = main_col.darkened(0.38)
	_visor_mat.albedo_color = visor_col
	_visor_mat.emission = visor_col

	_base_colors[_primary_mat] = _primary_mat.albedo_color
	_base_colors[_secondary_mat] = _secondary_mat.albedo_color
	_base_colors[_skin_mat] = _skin_mat.albedo_color
	_base_colors[_shoe_mat] = _shoe_mat.albedo_color

	for c in style_ornament_root.get_children():
		c.queue_free()

	match style_id:
		CharacterStyleData.StyleId.BRAWLER:
			# Hero fighting headband + trailing tails
			var band_mat := _make_ephemeral_mat(Color(0.95, 0.24, 0.22))
			_add_box(style_ornament_root, Vector3(0.61, 0.10, 0.56), Vector3(0.0, 0.39, 0.0), band_mat)
			var tail := _add_box(style_ornament_root, Vector3(0.10, 0.24, 0.08), Vector3(0.12, 0.28, -0.32), band_mat)
			tail.rotation_degrees = Vector3(28.0, 0.0, -14.0)
		CharacterStyleData.StyleId.SPY:
			# Sleek crimson scarf + twin tactical ear antennas
			var scarf_mat := _make_ephemeral_mat(Color(0.92, 0.16, 0.30))
			_add_box(style_ornament_root, Vector3(0.54, 0.12, 0.42), Vector3(0.0, 0.02, -0.02), scarf_mat)
			var scarf_tail := _add_box(style_ornament_root, Vector3(0.16, 0.34, 0.07), Vector3(-0.08, -0.14, -0.28), scarf_mat)
			scarf_tail.rotation_degrees = Vector3(36.0, 0.0, 12.0)
		CharacterStyleData.StyleId.ESPER:
			# Floating glowing psychic halo above head
			var halo := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.22
			torus.outer_radius = 0.29
			halo.mesh = torus
			halo.position = Vector3(0.0, 0.72, 0.0)
			var hmat := StandardMaterial3D.new()
			hmat.albedo_color = Color(0.88, 0.55, 1.0)
			hmat.emission_enabled = true
			hmat.emission = Color(0.75, 0.32, 1.0)
			hmat.emission_energy_multiplier = 2.0
			halo.material_override = hmat
			style_ornament_root.add_child(halo)
		CharacterStyleData.StyleId.WIND_SAMURAI:
			# Flowing wild samurai ponytail + shoulder guard
			var hair_mat := _make_ephemeral_mat(Color(0.14, 0.18, 0.24))
			var pony := _add_box(style_ornament_root, Vector3(0.18, 0.44, 0.22), Vector3(0.0, 0.36, -0.34), hair_mat)
			pony.rotation_degrees = Vector3(32.0, 0.0, 0.0)
			var sash_mat := _make_ephemeral_mat(Color(0.35, 0.92, 0.96))
			_add_box(style_ornament_root, Vector3(0.60, 0.09, 0.56), Vector3(0.0, 0.40, 0.0), sash_mat)
		_:
			# AI Fighter armored crest
			var crest_mat := _make_ephemeral_mat(Color(1.0, 0.82, 0.2))
			_add_box(style_ornament_root, Vector3(0.10, 0.24, 0.42), Vector3(0.0, 0.62, 0.02), crest_mat)

func trigger_hit_flash(duration: float = 0.08) -> void:
	_hit_flash_timer = duration
	_apply_flash_state(true)

func set_invincible_alpha(alpha: float) -> void:
	var translucent := alpha < 0.99
	for m in _all_mats:
		if translucent:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = alpha
		else:
			m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			m.albedo_color.a = 1.0

func update_pose(
	delta: float,
	state: int,
	is_on_floor: bool,
	move_speed_ratio: float,
	attack_phase: String,
	attack_id: String,
	attack_progress: float
) -> void:
	if body_pivot == null:
		return
	_anim_time += delta

	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0:
			_apply_flash_state(false)

	var target_body_pos := Vector3.ZERO
	var target_body_rot := Vector3.ZERO
	var target_body_scale := Vector3.ONE
	var target_torso_rot := Vector3.ZERO
	var target_head_rot := Vector3.ZERO
	var l_arm := Vector3(-0.35, 0.0, 0.14)
	var r_arm := Vector3(-0.35, 0.0, -0.14)
	var l_leg := Vector3.ZERO
	var r_leg := Vector3.ZERO

	# State enum values match FighterBase.State:
	# 0 IDLE, 1 MOVE, 2 DASH, 3 BRAKE, 4 ATTACK, 5 CHASE_DASH, 6 THROW_WINDUP, 7 THROW_RECOVERY, 8 GUARD, 9 STUNNED, 10 DOWNED, 11 CHARGING, 12 GRAB_HOLD, 13 DEAD
	match state:
		0: # IDLE
			var bob := sin(_anim_time * 5.2)
			target_body_pos.y = bob * 0.035
			target_torso_rot.y = sin(_anim_time * 2.6) * 0.08
			l_arm = Vector3(-0.95 + bob * 0.08, 0.25, 0.18)
			r_arm = Vector3(-1.10 - bob * 0.08, -0.25, -0.18)
		1: # MOVE
			if not is_on_floor:
				l_arm = Vector3(-1.2, 0.0, 0.45)
				r_arm = Vector3(-1.2, 0.0, -0.45)
				l_leg = Vector3(0.55, 0.0, 0.0)
				r_leg = Vector3(-0.45, 0.0, 0.0)
			else:
				var s := sin(_anim_time * 13.5) * clampf(move_speed_ratio, 0.4, 1.2)
				target_body_pos.y = absf(s) * 0.08
				target_body_rot.x = 0.16
				target_torso_rot.y = -s * 0.16
				l_arm = Vector3(-0.6 - s * 0.85, 0.0, 0.12)
				r_arm = Vector3(-0.6 + s * 0.85, 0.0, -0.12)
				l_leg = Vector3(s * 0.95, 0.0, 0.0)
				r_leg = Vector3(-s * 0.95, 0.0, 0.0)
		2, 5: # DASH or CHASE_DASH
			var ds := sin(_anim_time * 22.0)
			target_body_pos.y = 0.04 + absf(ds) * 0.07
			target_body_rot.x = 0.48 if state == 2 else 0.62
			target_body_scale = Vector3(0.94, 0.96, 1.12)
			target_head_rot.x = -0.35
			l_arm = Vector3(0.95 + ds * 0.25, 0.0, 0.35)
			r_arm = Vector3(0.95 - ds * 0.25, 0.0, -0.35)
			l_leg = Vector3(ds * 1.25, 0.0, 0.0)
			r_leg = Vector3(-ds * 1.25, 0.0, 0.0)
		3: # BRAKE
			target_body_rot.x = -0.26
			target_body_pos.y = -0.05
			l_arm = Vector3(-0.5, 0.0, 0.55)
			r_arm = Vector3(-0.5, 0.0, -0.55)
			l_leg = Vector3(-0.55, 0.0, 0.0)
			r_leg = Vector3(0.45, 0.0, 0.0)
		8: # GUARD
			target_body_pos.y = -0.08
			target_body_rot.x = 0.08
			l_arm = Vector3(-1.65, 0.65, 0.35)
			r_arm = Vector3(-1.65, -0.65, -0.35)
			l_leg = Vector3(-0.22, 0.0, 0.14)
			r_leg = Vector3(0.22, 0.0, -0.14)
		9: # STUNNED
			var jitter := sin(_anim_time * 48.0) * 0.09
			target_body_pos.x = jitter
			target_body_rot.x = -0.48
			target_body_scale = Vector3(1.12, 0.88, 1.12)
			target_head_rot.x = -0.35
			l_arm = Vector3(-1.9, 0.0, 0.75)
			r_arm = Vector3(-1.9, 0.0, -0.75)
			l_leg = Vector3(-0.35, 0.0, 0.1)
			r_leg = Vector3(-0.20, 0.0, -0.1)
		10: # DOWNED (flat on floor!)
			target_body_pos.y = 0.24
			target_body_rot.x = -1.48
			target_body_scale = Vector3(1.06, 0.94, 1.0)
			l_arm = Vector3(-0.3, 0.0, 0.85)
			r_arm = Vector3(-0.3, 0.0, -0.85)
			l_leg = Vector3(0.15, 0.0, 0.18)
			r_leg = Vector3(-0.15, 0.0, -0.18)
		11: # CHARGING (coiled power-up stance!)
			var pulse := sin(_anim_time * 32.0) * 0.05
			target_body_pos.y = -0.14
			target_body_rot.x = 0.18
			target_body_scale = Vector3(1.10 + pulse, 0.86 - pulse, 1.10 + pulse)
			target_torso_rot.y = -0.85
			l_arm = Vector3(-1.1, 0.35, 0.45)
			r_arm = Vector3(0.65, -0.3, -0.55)
			l_leg = Vector3(-0.32, 0.0, 0.2)
			r_leg = Vector3(0.32, 0.0, -0.2)
		12: # GRAB_HOLD (lifting opponent overhead!)
			target_body_pos.y = -0.05
			target_body_scale = Vector3(1.08, 0.94, 1.08)
			l_arm = Vector3(-2.75, 0.15, 0.22)
			r_arm = Vector3(-2.75, -0.15, -0.22)
			l_leg = Vector3(-0.22, 0.0, 0.18)
			r_leg = Vector3(0.22, 0.0, -0.18)
		6: # THROW_WINDUP
			target_torso_rot.y = -0.75
			r_arm = Vector3(-2.4, -0.2, -0.3)
			l_arm = Vector3(-0.9, 0.4, 0.2)
		7: # THROW_RECOVERY
			target_torso_rot.y = 0.65
			target_body_rot.x = 0.22
			r_arm = Vector3(-1.1, 0.4, -0.1)
		4: # ATTACK
			var punch_left := attack_id.ends_with("2") or attack_id == "c2"
			var is_kick := attack_id.contains("x") or attack_id.contains("kick") or attack_id == "d_x" or attack_id == "air_c"
			var is_counter := attack_id == "guard_counter"
			if attack_phase == "windup":
				target_torso_rot.y = 0.65 if punch_left else -0.65
				target_body_rot.x = -0.12
				target_body_scale = Vector3(1.06, 0.92, 1.04)
				l_arm = Vector3(-0.7, 0.0, 0.5)
				r_arm = Vector3(-0.7, 0.0, -0.5)
			elif attack_phase == "active":
				if is_counter:
					target_body_scale = Vector3(1.16, 0.92, 1.16)
					l_arm = Vector3(-1.55, 0.0, 1.15)
					r_arm = Vector3(-1.55, 0.0, -1.15)
				elif is_kick:
					target_body_rot.x = -0.22 if attack_id != "air_x" else 0.58
					target_torso_rot.y = 0.75
					r_leg = Vector3(-1.45, 0.0, -0.15)
					l_arm = Vector3(-0.8, 0.0, 0.65)
					r_arm = Vector3(0.5, 0.0, -0.65)
				elif punch_left:
					target_body_rot.x = 0.22
					target_torso_rot.y = -0.75
					l_arm = Vector3(-1.62, -0.15, 0.05)
					r_arm = Vector3(0.45, 0.0, -0.35)
				else:
					target_body_rot.x = 0.26
					target_torso_rot.y = 0.78
					r_arm = Vector3(-1.68, 0.15, -0.05)
					l_arm = Vector3(0.45, 0.0, 0.35)
					if attack_id == "z_flame":
						var flurry := sin(_anim_time * 38.0)
						l_arm = Vector3(-1.65 + flurry * 0.45, 0.0, 0.12)
						r_arm = Vector3(-1.65 - flurry * 0.45, 0.0, -0.12)
			else: # recovery
				var rec := clampf(attack_progress, 0.0, 1.0)
				target_torso_rot.y = lerpf(0.35, 0.0, rec)
				l_arm = Vector3(-0.8, 0.2, 0.2)
				r_arm = Vector3(-0.8, -0.2, -0.2)
		14: # WAKEUP_ROLL
			target_body_pos.y = -0.24
			target_body_rot.x = 1.15
			target_body_scale = Vector3(1.08, 0.82, 1.08)
			l_arm = Vector3(-1.35, 0.3, 0.4)
			r_arm = Vector3(-1.35, -0.3, -0.4)
			l_leg = Vector3(-0.9, 0.0, 0.0)
			r_leg = Vector3(-0.9, 0.0, 0.0)
		15: # AIMING (Authentic GetAmped focused stationary lock-on stance!)
			var breathe := sin(_anim_time * 9.0) * 0.03
			target_body_pos.y = -0.10 + breathe
			target_body_rot.x = 0.14
			target_torso_rot.y = 0.35
			head_pivot.rotation.y = lerpf(head_pivot.rotation.y, -0.28, clampf(delta * 20.0, 0.0, 1.0))
			r_arm = Vector3(-1.58, 0.08, -0.05) # Right hand/weapon pointed straight at aim cursor!
			l_arm = Vector3(-1.10, 0.55, 0.30)  # Left arm raised in balanced combat guard
			l_leg = Vector3(0.28, 0.0, 0.14)
			r_leg = Vector3(-0.34, 0.0, -0.14)

	var blend := clampf(delta * 20.0, 0.0, 1.0)
	body_pivot.position = body_pivot.position.lerp(target_body_pos, blend)
	body_pivot.rotation = body_pivot.rotation.lerp(target_body_rot, blend)
	body_pivot.scale = body_pivot.scale.lerp(target_body_scale, blend)
	torso_pivot.rotation = torso_pivot.rotation.lerp(target_torso_rot, blend)
	head_pivot.rotation = head_pivot.rotation.lerp(target_head_rot, blend)
	left_arm_pivot.rotation = left_arm_pivot.rotation.lerp(l_arm, blend)
	right_arm_pivot.rotation = right_arm_pivot.rotation.lerp(r_arm, blend)
	left_leg_pivot.rotation = left_leg_pivot.rotation.lerp(l_leg, blend)
	right_leg_pivot.rotation = right_leg_pivot.rotation.lerp(r_leg, blend)

func _apply_flash_state(active: bool) -> void:
	for m in [_primary_mat, _secondary_mat, _skin_mat, _shoe_mat]:
		if m == null:
			continue
		if active:
			m.emission_enabled = true
			m.emission = Color(1.0, 0.98, 0.92)
			m.emission_energy_multiplier = 2.4
		else:
			m.emission_enabled = false
			m.emission_energy_multiplier = 0.0

func _make_mat(col: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	_all_mats.append(m)
	return m

func _make_ephemeral_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.42
	return m

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, rad: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi

